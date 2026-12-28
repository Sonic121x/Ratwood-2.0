// fastprocess 仍是保底轮次。每个会话只补一个最近的唤醒，不轮询所有玩家。
/datum/z121_ai_fight
	var/retreat_search_at
	var/retreat_search_nodes = 0
	var/next_regular_at = 0
	var/extra_turn_timer
	var/extra_turn_revision = 0
	var/move_requested = FALSE
	var/pending_move_at
	var/turf/turn_origin
	var/turf/turn_goal
	var/mob/living/turn_target
	var/turn_revision
	var/turn_facing
	var/turn_fov
	var/turn_standing
	var/turn_hand
	var/list/cached_view
	var/list/cached_ratings
	var/aim_evaluations = 0
	var/aim_reuses = 0
	var/mode_reuses = 0
	var/list/cached_impacts
	var/impacts_checked = FALSE
	var/cached_reach
	var/datum/intent/cached_reach_intent
	var/list/step_candidates
	var/list/step_risks
	var/datum/intent/spacing_intent
	var/datum/intent/spacing_active
	var/spacing_opponent
	var/spacing_stamina
	var/path_searches = 0
	var/repeated_searches = 0
	var/blocked_search_skips = 0
	var/turf/last_path_start
	var/turf/last_path_target
	var/last_path_revision
	var/step_checks = 0
	var/step_reuses = 0
	var/list/step_rejections = list()
	var/list/movement_phases = list()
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
	if(!pilot_can_act() || knockout_pending())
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
		// 近战冷却和耗尽追击都不要求上一击已经造成实伤。较低难度仍服从自身决策间隔。
		var/close_exchange = !dummy_level && !is_searching() && (!recovering_stamina || rest_reply_opening()) && get_dist(fighter, enemy) <= pressure_reach()
		if((close_exchange || pursuit_time_left()) && !pressed_intent && !releasing && !fighter.doing)
			for(var/hand in 1 to 2)
				var/ready = counter_hand_ready_at(hand)
				if(ready > world.time && ready < due && (hand == fighter.active_hand_index || fighter.get_item_for_held_index(hand)))
					due = ready
		var/follow_at = followup_ready_at()
		if(follow_at && follow_at < due)
			due = follow_at
			reason = "followup"
	if(rhythm_wake_at > world.time && !recovering_stamina && !is_searching())
		due = min(due, max(rhythm_wake_at, dummy_level?.next_decision_at))
	if(!dummy_level && !is_searching() && length(bind_contacts) >= 2 && rhythm_expected_at > world.time + 0.3 SECONDS)
		due = min(due, rhythm_expected_at - 0.3 SECONDS)
	if(early_bind && !is_searching())
		// 借用现有补拍，在预计起手前两刻复查。不会为预选推迟步行或改变全局节奏。
		var/prepare_at = bind_window_at - 3 * world.tick_lag
		if(prepare_at > world.time)
			due = min(due, prepare_at)
		else if(!early_bind_prepared && world.time < bind_window_at - world.tick_lag)
			due = min(due, world.time + world.tick_lag)
		else
			due = min(due, bind_window_at + world.tick_lag)
	if(!isnull(pending_move_at) && pending_move_at <= due)
		due = pending_move_at
		reason = "move"
	if(dummy_level && !dummy_level.basic && !pressed_intent)
		due = max(due, dummy_level.next_decision_at)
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

/datum/z121_ai_fight/proc/begin_turn(reason, fresh)
	close_tempo_sample()
	sample_attack_clock()
	guard_recheck_due = FALSE
	if(isnull(first_turn_at))
		first_turn_at = world.time
	last_combat_turn_at = world.time
	rhythm_wake_at = null
	turn_origin = fighter.loc
	turn_goal = is_searching() ? search_anchor : enemy.loc
	turn_target = enemy
	turn_revision = vision_revision
	if(uses_pawn_vision())
		turn_facing = fighter.dir
		turn_fov = fighter.fovangle
		turn_standing = fighter.mobility_flags & MOBILITY_STAND
	turn_hand = fighter.active_hand_index
	if(fresh && group_view_origin == turn_origin && group_view_time == world.time)
		cached_view = group_view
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
	sample_pace_phase()
	note_turn_delay()
	watch_exchange_progress()
	if(!is_searching() && move_requested && movement_ready_at() > world.time && !evading && !warned_turfs[fighter.loc])
		pending_move_at = world.time + CEILING(movement_ready_at() - world.time, world.tick_lag)
	// 架势解除时若仍在移动或原生挥击中，第一次唤醒可能赶不上，当前轮结束后再抢下一拍。
	schedule_extra_turn(urgent = guard_recheck_due)
	clear_turn_cache()

// 在同一条时间轴上记录手部就绪和回气停留。移动冷却、原生行动限制不算可走却没走。
/datum/z121_ai_fight
	var/list/distance_attacks = list()
	var/list/rest_idle_times = list()
	var/list/attack_delay_times = list()
	var/rest_started_at
	var/rest_duration = 0
	var/rest_walks = 0
	var/rest_idle_reason
	var/rest_hold_reason
	var/rest_hold_at
	var/tempo_sample_at
	var/turf/tempo_sample_tile
	var/attack_delay_reason
	var/ready_hand
	var/tempo_ready_at
	var/ready_samples = 0
	var/ready_delay = 0
	var/ready_longest = 0
	var/eligible_opportunities = 0
	var/held_opportunity = FALSE
	var/last_commit_at

/datum/z121_ai_fight/proc/note_recovery_clock()
	if(recovering_stamina && isnull(rest_started_at))
		rest_started_at = world.time
		sample_rest_observation()
	else if(!recovering_stamina && !isnull(rest_started_at))
		close_rest_observation()
		rest_duration += world.time - rest_started_at
		rest_started_at = null

/datum/z121_ai_fight/proc/sample_attack_clock()
	if(is_searching())
		tempo_ready_at = null
		held_opportunity = FALSE
		return
	var/hand = fighter.active_hand_index
	var/available = counter_hand_ready_at(hand)
	if(ready_hand != hand || isnull(tempo_ready_at) || available > world.time)
		tempo_ready_at = available
		ready_hand = hand
		held_opportunity = FALSE

/datum/z121_ai_fight/proc/note_actual_commit(at)
	if(last_commit_at == at)
		return
	attack_progress()
	close_tempo_sample()
	last_commit_at = at
	if(ready_hand == fighter.active_hand_index && !isnull(tempo_ready_at) && at >= tempo_ready_at)
		var/elapsed = at - tempo_ready_at
		ready_samples++
		ready_delay += elapsed
		ready_longest = max(ready_longest, elapsed)
	tempo_ready_at = null
	held_opportunity = FALSE

/datum/z121_ai_fight/proc/close_tempo_sample()
	if(isnull(tempo_sample_at))
		return
	var/elapsed = world.time - tempo_sample_at
	if(elapsed > 0)
		if(rest_idle_reason && fighter?.loc == tempo_sample_tile)
			rest_idle_times[rest_idle_reason] += elapsed
			if(dummy_record?.track_rest_footwork)
				dummy_record.rest_hold_sample(rest_idle_reason, tempo_sample_at)
		if(attack_delay_reason)
			attack_delay_times[attack_delay_reason] += elapsed
	tempo_sample_at = null
	tempo_sample_tile = null
	rest_idle_reason = null
	attack_delay_reason = null

// 同一会话在同一拍可能被移动、预警及常规决策分别唤醒。留出一部分预算给正在结算的危险。
/datum/z121_ai_fight/proc/retreat_search_available(emergency = FALSE)
	if(isnull(retreat_search_at) || retreat_search_at != world.time)
		retreat_search_at = world.time
		retreat_search_nodes = 0
	if(retreat_search_nodes >= (emergency ? 512 : 416) || TICK_CHECK)
		return FALSE
	retreat_search_nodes++
	return TRUE

// 路线判断可能发生在最近一轮来招的统计窗口外，仅供本拍结束时的可移动留步采样使用。
/datum/z121_ai_fight/proc/note_rest_hold(reason)
	rest_hold_at = world.time
	rest_hold_reason = reason

/datum/z121_ai_fight/proc/note_turn_delay()
	note_recovery_clock()
	sample_attack_clock()
	if(is_searching() || last_commit_at == world.time)
		return
	var/idle = recovering_stamina && movement_ready_at() <= world.time && can_walk_for_combat() && !fighter.doing && !fighter.pulledby && !fighter.incapacitated() && (fighter.mobility_flags & MOBILITY_STAND)
	if(idle && uses_rest_footwork() && (moving || opening_door || fighter.pulling || world.time < special_recovery_until || attack_unresolved()))
		idle = FALSE
	var/ready = tempo_ready_at <= world.time && hand_ready()
	if(!idle && !ready)
		return
	tempo_sample_at = world.time
	tempo_sample_tile = fighter.loc
	var/reason
	if(evading || warned_turfs[fighter.loc] || enemy_attack_pending() || watched_guard)
		reason = "来招或防守"
	else if(pressed_intent || fighter.doing)
		reason = "蓄力或动作中"
	else if(dummy_level && !dummy_level.attack_ready())
		reason = "难度间隔"
	else if(fighter.pulledby || !isnull(grounded_at) || fighter.incapacitated())
		reason = "受控或起身"
	else if(recovering_stamina && !dummy_level?.basic)
		reason = pace_phase
	else if(special_wait && special_wait.checked_at == last_combat_turn_at)
		reason = "为战技留耐"
	else if(mobility_reason)
		reason = mobility_reason
	else if(rejection_at == world.time)
		reason = rejection_reason
	else if(world.time < movement_ready_at() && get_dist(fighter, enemy) > 1)
		reason = "移动冷却"
	else if(get_dist(fighter, enemy) > 1)
		reason = move_requested ? "接近或路线受阻" : (pace_hold_at == world.time ? "保持距离" : "未发起接近")
	else
		reason = recovering_stamina ? "贴身回气" : "等待出手机会"
	if(idle)
		rest_idle_reason = reason
		if(rest_hold_at == world.time && rest_hold_reason && !evading && !warned_turfs[fighter.loc])
			rest_idle_reason = rest_hold_reason
		else if(!dummy_level?.basic && !evading && !warned_turfs[fighter.loc] && !enemy_attack_pending())
			if(defense_hold_at == world.time)
				rest_idle_reason = "主动防守或等回耐"
			else if(defensive_sample_at == world.time && defensive_hold)
				rest_idle_reason = defensive_hold == "等待新交锋" ? "有出口，等待新交锋" : defensive_hold
			else if(!enemy_lane_to(fighter.loc) && !has_secondary_threat())
				rest_idle_reason = "已在攻击线外"
	if(ready)
		attack_delay_reason = recovering_stamina ? "耐力恢复" : reason

/datum/z121_ai_fight/proc/tempo_seconds(list/durations)
	var/list/seconds = list()
	for(var/key in durations)
		seconds[key] = round(durations[key] / (1 SECONDS), 0.01)
	return seconds

/datum/z121_ai_fight/proc/contact_ratio()
	var/duration = recap_contact_time + (isnull(contact_at) ? 0 : world.time - contact_at)
	return round(100 * duration / max(world.tick_lag, world.time - recap_clock_start), 0.1)

/datum/z121_ai_fight/proc/tempo_metrics()
	close_tempo_sample()
	var/idle_time = 0
	for(var/reason in rest_idle_times)
		idle_time += rest_idle_times[reason]
	return list(
		"一格交战占比（%）" = contact_ratio(), "各距离普攻" = z121_dummy_record_breakdown(distance_attacks),
		"回气秒数" = z121_dummy_record_seconds(rest_duration, rest_started_at), "回气步行跟进" = rest_walks,
		"回气可移动时留步秒数" = z121_dummy_record_seconds(idle_time), "留步原因及秒数" = tempo_seconds(rest_idle_times), "回气快攻" = rest_replies.dummy_record_totals(),
		"可靠攻击机会" = eligible_opportunities, "就绪至出手样本" = ready_samples,
		"普攻选区计算" = aim_evaluations, "同轮选区复用" = aim_reuses, "同轮招式复用" = mode_reuses,
		"平均就绪至出手秒数" = ready_samples ? round(ready_delay / ready_samples / (1 SECONDS), 0.01) : null,
		"最长就绪至出手秒数" = z121_dummy_record_seconds(ready_longest), "就绪停留秒数" = tempo_seconds(attack_delay_times),
	)

// 只在这次选招和走位的同步计算中复用。移动、寻路让出执行权和预警回调都可能改变战况。
/datum/z121_ai_fight/proc/turn_cache_valid()
	if(turn_facing && (turn_facing != fighter.dir || turn_fov != fighter.fovangle || turn_standing != (fighter.mobility_flags & MOBILITY_STAND)))
		return FALSE
	return busy && last_combat_turn_at == world.time && turn_origin == fighter.loc && turn_target == enemy && turn_revision == vision_revision && turn_hand == fighter.active_hand_index && turn_goal == (is_searching() ? search_anchor : enemy.loc)

/datum/z121_ai_fight/proc/clear_turn_cache()
	SIGNAL_HANDLER
	profile_turn_allowed = null
	turn_facing = null
	turn_origin = null
	turn_goal = null
	turn_target = null
	cached_view = null
	cached_ratings = null
	cached_impacts = null
	impacts_checked = FALSE
	cached_reach = null
	cached_reach_intent = null
	step_candidates = null
	step_risks = null
	spacing_active = null
	spacing_intent = null
	cached_charge = null
	cached_contact_distance = null
	contact_intent = null

/datum/z121_ai_fight/proc/turn_view()
	if(!turn_cache_valid())
		return view(combat_view(), fighter)
	if(!cached_view)
		cached_view = view(combat_view(), fighter)
	return cached_view

/datum/z121_ai_fight/proc/turn_ratings()
	if(!turn_cache_valid())
		return list()
	if(!cached_ratings)
		cached_ratings = list()
	return cached_ratings

/datum/z121_ai_fight/proc/rest_footwork_recap_lines(subject = "")
	var/list/lines = list()
	if(!dummy_record?.track_rest_footwork && !uses_rest_footwork() && !pilot_choices)
		return lines
	close_tempo_sample()
	var/summary = pace_detail_text(rest_escape_metrics())
	if(summary)
		lines += "[subject]连续避击　[summary]。"
	if(!dummy_level)
		var/changed = pace_detail_text(learning_metrics())
		if(changed)
			lines += "[subject]根据对手调整出招　[changed]。"
		var/wait_stats = special_wait_recap()
		if(wait_stats)
			lines += "[subject][wait_stats]"
		lines += "[subject]回气还击预算　[pace_detail_text(rest_reply_metrics())]。"
	if(length(rest_idle_times))
		lines += "[subject]回气时可移动但留步（秒）　[pace_detail_text(tempo_seconds(rest_idle_times))]。"
	if(length(dummy_record?.rest_decisions))
		var/list/stats = rest_exposure_metrics()
		var/rate = stats["近战暴露率（%）"]
		lines += "[subject]回气期间可判定 [stats["可判定秒数"]] 秒，处于敌方近战攻击范围 [stats["近战暴露秒数"]] 秒，暴露率 [isnum(rate) ? "[rate]%" : rate]，主动重返射程 [rest_followup_entries] 次。"
		lines += "[subject]回气决策及原因　[pace_detail_text(dummy_record.rest_decisions)]。"
	return lines

/datum/z121_ai_fight/proc/timing_recap_lines()
	var/turns = regular_turns + extra_turns + reaction_turns
	var/average = turns > 1 ? "[round((last_combat_turn_at - first_turn_at) / (turns - 1) / (1 SECONDS), 0.001)] 秒" : "样本不足"
	var/list/lines = list(
		"决策　常规 [regular_turns] 次，补充 [extra_turns] 次，反击或波次唤醒 [reaction_turns] 次，平均间隔 [average]，负载降频 [load_skips] 次。",
		"移动　步行 [walked_steps] 格，短跑 [ran_steps] 格，调整出手距离 [contact_steps] 次，移动就绪提前唤醒 [move_wakes] 次，就绪后累计等待 [round(move_wait / (1 SECONDS), 0.01)] 秒，寻路失败 [failed_routes] 次。",
		"反击可行性　观察 [recap_counter_windows] 次，找到可行攻击 [recap_counter_feasible] 次，转入普通追击 [recap_counter_chases] 次。",
	)
	if(!dummy_level?.basic)
		lines += pacing_recap_lines()
		lines += rest_footwork_recap_lines()
		lines += angle_recap()
		lines += "走位　[format_recap_counts(movement_phases)]。候选检查 [step_checks] 次，同轮复用 [step_reuses] 次。排除原因　[format_recap_counts(step_rejections)]。接敌寻路 [path_searches] 次，连续同起终点 [repeated_searches] 次，复用受阻结论 [blocked_search_skips] 次。"
	var/charge_summary = charge_avoidance_recap()
	if(charge_summary)
		lines += charge_summary
	if(followup_wakes)
		lines += "连攻就绪提前唤醒 [followup_wakes] 次。"
	if(dual_forecasts || dual_recoveries)
		lines += "双持同招节奏预测 [dual_forecasts] 次，换手后复核收招 [dual_recoveries] 次，追加击不另计间隔。"
	if(recap_stopped_steps || recap_vault_attempts)
		lines += "障碍处理　实际撞停 [recap_stopped_steps] 次，尝试翻越护栏 [recap_vault_attempts] 次，成功落地 [recap_vaults] 次。"
	if(recap_bench_blocks || recap_bench_bumps || recap_bench_exits || recap_bench_vaults_skipped)
		lines += "长凳避障　发现阻挡 [recap_bench_blocks] 次，改走其他方向 [recap_bench_avoids] 次，绕行进入射程 [recap_bench_detours] 次，无路等待 [recap_bench_waits] 次，放弃翻栏 [recap_bench_vaults_skipped] 次，实际碰撞 [recap_bench_bumps] 次，撤离受限 [recap_bench_exits] 轮。"
	lines += obstacle_recap_lines()
	lines += chase_recap_line()
	lines += contact_recap_lines()
	lines += shield_recap_lines()
	return lines
