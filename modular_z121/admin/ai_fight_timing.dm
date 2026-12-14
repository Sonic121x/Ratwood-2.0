// fastprocess 仍是保底轮次。每个会话只补一个最近的唤醒，不轮询所有玩家。
/datum/z121_ai_fight
	var/next_regular_at = 0
	var/extra_turn_timer
	var/extra_turn_revision = 0
	var/move_requested = FALSE
	var/pending_move_at
	var/turf/turn_origin
	var/turf/turn_goal
	var/list/cached_view
	var/list/cached_ratings
	var/list/cached_impacts
	var/impacts_checked = FALSE
	var/cached_reach
	var/first_turn_at
	var/regular_turns = 0
	var/extra_turns = 0
	var/reaction_turns = 0
	var/load_skips = 0
	var/move_wakes = 0
	var/move_wait = 0
	var/walked_steps = 0
	var/ran_steps = 0
	var/failed_routes = 0

/datum/z121_ai_fight/proc/cancel_extra_turn()
	extra_turn_revision++
	if(extra_turn_timer)
		deltimer(extra_turn_timer)
		extra_turn_timer = null

/datum/z121_ai_fight/proc/fast_fight()
	if(!isnull(pre_chase_intent) || pursuit_time_left() || (move_requested && can_follow_footsteps(TRUE)))
		return TRUE
	var/reach = max(1, fighter.a_intent?.reach, visible_enemy_reach())
	for(var/hand in 1 to 2)
		var/obj/item/weapon = fighter.get_item_for_held_index(hand)
		var/list/options = hand == fighter.active_hand_index ? fighter.possible_a_intents : fighter.possible_offhand_intents
		for(var/datum/intent/intent as anything in options)
			if(intent.reach > reach && melee_intent(intent, weapon))
				reach = intent.reach
	return get_dist(fighter, enemy) <= reach + 2

/datum/z121_ai_fight/proc/schedule_extra_turn(urgent = FALSE)
	if(knockout_pending())
		return
	// 先让原生攻击、耗尽和控制效果完成结算，再用同一个补充计时器复查。
	if(urgent)
		cancel_extra_turn()
	if(extra_turn_timer || evading || moving || QDELETED(src) || QDELETED(fighter) || QDELETED(enemy) || warned_turfs[fighter.loc] || (is_searching() && !urgent))
		return
	var/due = urgent ? world.time + world.tick_lag : next_regular_at
	var/reason = "extra"
	// 敌人可能在两轮之间进入近战。以最后一次决策为准，不能从每个新脚步重新计时。
	var/last_turn = isnull(last_combat_turn_at) ? world.time : last_combat_turn_at
	var/fast_due = max(world.time + world.tick_lag, last_turn + 0.1 SECONDS)
	if(fast_due < due && fast_fight())
		due = fast_due
	// 同一个计时器取就绪时间的最小值。仅比下轮更早时才补一拍，不另开轮询。
	if(due > world.time + world.tick_lag)
		// 耗尽或控制已经提供了追击依据，无需等上一击造成实伤。
		if(pursuit_time_left() && !pressed_intent && !releasing && !fighter.doing)
			for(var/hand in 1 to 2)
				var/ready = counter_hand_ready_at(hand)
				if(ready > world.time && ready < due && (hand == fighter.active_hand_index || fighter.get_item_for_held_index(hand)))
					due = ready
		var/follow_at = followup_ready_at()
		if(follow_at && follow_at < due)
			due = follow_at
			reason = "followup"
	if(!isnull(pending_move_at) && pending_move_at <= due)
		due = pending_move_at
		reason = "move"
	var/delay = max(world.tick_lag, CEILING(due - world.time, world.tick_lag))
	if(world.time + delay >= next_regular_at)
		return
	extra_turn_timer = addtimer(CALLBACK(src, PROC_REF(extra_turn), extra_turn_revision, reason), delay, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/extra_turn(revision, reason)
	if(QDELETED(src) || revision != extra_turn_revision)
		return
	extra_turn_timer = null
	if(last_combat_turn_at == world.time || world.time >= next_regular_at || busy || moving || evading)
		return
	// 只让出额外轮次。原生预警信号、撤离和反击计时器仍然独立生效。
	if(TICK_CHECK)
		load_skips++
		return
	poll_fight(reason)

/datum/z121_ai_fight/proc/begin_turn(reason)
	guard_recheck_due = FALSE
	if(isnull(first_turn_at))
		first_turn_at = world.time
	last_combat_turn_at = world.time
	turn_origin = fighter.loc
	turn_goal = is_searching() ? search_anchor : enemy.loc
	switch(reason)
		if("regular")
			regular_turns++
		if("extra", "move", "followup")
			extra_turns++
			if(reason == "move")
				move_wakes++
			if(reason == "followup")
				followup_wakes++
		else
			reaction_turns++
	// 统计上一轮有移动需求时，原生移动恢复到本轮获得决策机会之间的延迟。
	if(!isnull(pending_move_at))
		move_wait += max(0, world.time - max(pending_move_at, movement_ready_at()))
	pending_move_at = null
	move_requested = FALSE

/datum/z121_ai_fight/proc/end_turn()
	if(!is_searching() && move_requested && movement_ready_at() > world.time && !evading && !warned_turfs[fighter.loc])
		pending_move_at = world.time + CEILING(movement_ready_at() - world.time, world.tick_lag)
	// 架势解除时若仍在移动或原生挥击中，第一次唤醒可能赶不上，当前轮结束后再抢下一拍。
	schedule_extra_turn(urgent = guard_recheck_due)
	clear_turn_cache()

// 只在这次选招和走位的同步计算中复用。移动、寻路让出执行权和预警回调都可能改变战况。
/datum/z121_ai_fight/proc/turn_cache_valid()
	return busy && last_combat_turn_at == world.time && turn_origin == fighter.loc && turn_goal == (is_searching() ? search_anchor : enemy.loc)

/datum/z121_ai_fight/proc/clear_turn_cache()
	turn_origin = null
	turn_goal = null
	cached_view = null
	cached_ratings = null
	cached_impacts = null
	impacts_checked = FALSE
	cached_reach = null
	cached_charge = null

/datum/z121_ai_fight/proc/turn_view()
	if(!turn_cache_valid())
		return view(combat_view(), fighter)
	if(!cached_view)
		cached_view = (group_view && group_view_origin == fighter.loc && group_view_time == world.time) ? group_view : view(combat_view(), fighter)
	return cached_view

/datum/z121_ai_fight/proc/turn_ratings()
	if(!turn_cache_valid())
		return list()
	if(!cached_ratings)
		cached_ratings = list()
	return cached_ratings

/datum/z121_ai_fight/proc/timing_recap_lines()
	var/turns = regular_turns + extra_turns + reaction_turns
	var/average = turns > 1 ? "[round((last_combat_turn_at - first_turn_at) / (turns - 1) / (1 SECONDS), 0.001)] 秒" : "样本不足"
	var/list/lines = list(
		"决策　常规 [regular_turns] 次，补充 [extra_turns] 次，反击或波次唤醒 [reaction_turns] 次，平均间隔 [average]，负载降频 [load_skips] 次。",
		"移动　步行 [walked_steps] 格，短跑 [ran_steps] 格，调整出手距离 [contact_steps] 次，移动就绪提前唤醒 [move_wakes] 次，就绪后累计等待 [round(move_wait / (1 SECONDS), 0.01)] 秒，寻路失败 [failed_routes] 次。",
		"反击可行性　观察 [recap_counter_windows] 次，找到可行攻击 [recap_counter_feasible] 次，转入普通追击 [recap_counter_chases] 次。",
	)
	if(rhythm_forecasts || followup_wakes)
		lines += "交手节奏　预测下次出手 [rhythm_forecasts] 次，观察到按时出招 [rhythm_matches] 次，诱招走位 [rhythm_steps] 次，连攻就绪提前唤醒 [followup_wakes] 次。"
	if(recap_stopped_steps || recap_vault_attempts)
		lines += "障碍处理　实际撞停 [recap_stopped_steps] 次，尝试翻越护栏 [recap_vault_attempts] 次，成功落地 [recap_vaults] 次。"
	if(recap_bench_blocks || recap_bench_bumps || recap_bench_exits || recap_bench_vaults_skipped)
		lines += "长凳避障　发现阻挡 [recap_bench_blocks] 次，改走其他方向 [recap_bench_avoids] 次，绕行进入射程 [recap_bench_detours] 次，无路等待 [recap_bench_waits] 次，放弃翻栏 [recap_bench_vaults_skipped] 次，实际碰撞 [recap_bench_bumps] 次，撤离受限 [recap_bench_exits] 轮。"
	lines += chase_recap_line()
	lines += contact_recap_lines()
	lines += shield_recap_lines()
	return lines
