// 一次来招可经历移动冷却、重新选招和多个防御回执。按首击编号去重，
// 不把每拍评估、双持第二击或同一次招架的多个通知当成新的移动机会。
/datum/z121_defensive_steps
	var/free_round = 0
	var/exit_round = 0
	var/stepped_round = 0
	var/list/counts = list("可行动轮次" = 0, "有安全出口" = 0, "实际避击步" = 0, "确认挥空" = 0, "移后仍中" = 0, "移后防住" = 0)
	var/list/held = list()
	var/datum/z121_intent_recap/replies = new
	var/reply_delay = 0

/datum/z121_defensive_steps/proc/metrics()
	var/list/data = counts.Copy()
	data["结果不明"] = counts["实际避击步"] - counts["确认挥空"] - counts["移后仍中"] - counts["移后防住"]
	data["留守原因"] = held.Copy()
	data["避击后首击"] = replies.dummy_record_totals()
	if(replies.attempts)
		data["平均衔接秒数"] = z121_dummy_record_seconds(reply_delay / replies.attempts)
	return data

/datum/z121_ai_fight
	var/datum/z121_defensive_steps/normal_steps = new
	var/datum/z121_defensive_steps/recovery_steps = new
	var/defensive_cutoff
	var/defensive_check_at
	var/defensive_hold
	var/defensive_sample_at
	var/datum/z121_defensive_steps/defensive_sample
	var/datum/z121_defensive_steps/last_exit
	var/turf/exit_landing
	var/turf/exit_home
	var/turf/exit_target
	var/exit_time
	var/exit_until
	var/exit_against
	var/exit_result
	var/exit_replied = FALSE

/datum/z121_ai_fight/proc/defensive_step_metrics()
	return list("正常交锋" = normal_steps.metrics(), "交锋回气" = recovery_steps.metrics(), "来招" = incoming_round_metrics())

/datum/z121_ai_fight/proc/reset_defensive_step()
	// 失联、换敌不能补发本轮回气的断线步。只有实际接招或重新进入正常交锋才重判。
	if(!recovering_stamina)
		defensive_cutoff = null
	last_exit = null
	exit_landing = null
	exit_home = null
	exit_target = null
	exit_against = null
	defensive_sample = null
	defensive_hold = null
	defensive_check_at = null

/datum/z121_ai_fight/proc/on_melee_threat(round_id, paired_risk)
	if(dummy_level?.basic)
		return
	defensive_sample = null
	defensive_hold = null
	if(paired_risk)
		dummy_record?.event("连段复核", "第[round_id]轮，已观察到同一对武器连续两次交替出手")
	// 主动避击针对离开后紧随的第一轮，后来的命中不追溯至旧落点。
	if(last_exit && !exit_against)
		if(fighter.loc == exit_landing && world.time <= exit_time + 1.5 SECONDS)
			exit_against = round_id
		else
			// 撤离后已经换位，不能回到该格再把后续攻击算到这里。
			exit_landing = null
			exit_home = null

/datum/z121_ai_fight/proc/on_melee_round(mob/living/attacker, round_id, result)
	if(dummy_level?.basic)
		return
	if(attacker == enemy && round_id == exit_against && last_exit && (fighter.loc == exit_landing || result == "闪避"))
		var/contact = result == "命中" || result == "护甲吸收"
		if(!exit_result || (contact && exit_result == "移后防住"))
			if(exit_result)
				last_exit.counts[exit_result]--
			exit_result = contact ? "移后仍中" : "移后防住"
			last_exit.counts[exit_result]++
			dummy_record?.event("避击结果", "第[round_id]轮，[result]")
	// 换角与断线各按实际落地时记下的来招编号判断。起手、追上和同轮追加都不补发。
	if(recovering_stamina && rest_shifted && round_id > rest_shift_round && uses_rest_footwork())
		rest_shifted = FALSE
		recovery_steps.counts["再次获得换角"]++
	if(isnull(defensive_cutoff) || round_id <= defensive_cutoff)
		return
	// 接招不等于主动放弃未走完的退路。下一步按最新位置、来招期限和地形复核。
	if(recovering_stamina && rest_step_used && length(rest_escape_path) && fighter.loc == rest_escape_from && vision_revision == rest_escape_revision && !is_searching() && pilot_can_act())
		defensive_cutoff = round_id
		rest_route_recheck = TRUE
		return
	defensive_cutoff = null
	if(recovering_stamina)
		reset_rest_escape()
		rest_step_used = FALSE
		rest_retreat_target = null
		rest_last_retreat = null
		recovery_steps.counts["再次获得防守步"]++
		dummy_record?.event("回气防守", "第[round_id]轮[result]，可再次断线")

/datum/z121_ai_fight/proc/note_defensive_whiff(round_id)
	if(!last_exit || exit_result || round_id != exit_against || fighter.loc != exit_landing)
		return
	exit_result = "确认挥空"
	last_exit.counts[exit_result]++
	exit_until = world.time
	dummy_record?.event("避击结果", "第[round_id]轮，确认脱距或断线")
	schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/note_defensive_reply(datum/z121_melee_attempt/attempt, list/stats)
	if(!last_exit || exit_replied)
		return
	var/started = attempt ? attempt.started_at : recap_cast_started_at
	if(started <= exit_time || started > exit_time + 2 SECONDS)
		return
	if(attempt)
		stats += last_exit.replies
	else
		cast_context += last_exit.replies
		if(dummy_record?.cast_event)
			dummy_record.cast_event["避击后首击"] = "是"
	last_exit.reply_delay += started - exit_time
	dummy_record?.event("避击后首击", "[z121_dummy_record_seconds(started - exit_time)] 秒，距离 [get_dist(fighter, enemy)] 格")
	// 大剑退到两格仍可能先反击。首击结果和对方下一刀的结算各自只收一次。
	exit_replied = TRUE
	exit_home = null

// 防守步独立于己方单方面出招也会触发的 finish_exchange。原生移动确实到达才扣额度。
// 截止编号包含此时已经发出的所有来招，延后的追加回执不能重复刷新。
/datum/z121_ai_fight/proc/note_defensive_landing(turf/origin, turf/step, turf/contact, reason, revision)
	var/datum/z121_defensive_steps/sample = (reason == "一步断线" || reason == "连续断线") ? recovery_steps : normal_steps
	sample.counts["实际避击步"]++
	dummy_record?.event("主动避击", "[reason]，距离 [get_dist(origin, contact)] → [get_dist(step, contact)] 格")
	// 绕到掩体后可能在原生移动回调内失去视野。保留实际步数，不恢复过期的回切计划。
	if(revision != vision_revision || is_searching())
		return
	last_exit = sample
	last_exit.stepped_round = incoming_round_id()
	exit_landing = step
	exit_home = origin
	exit_target = contact
	exit_time = world.time
	exit_result = null
	exit_replied = FALSE
	exit_against = null
	exit_until = world.time + 0.3 SECONDS
	defensive_hold = null

// 同一轮每个阶段只记录一个最终留守原因。正常等待步行就绪后走出时撤销先前的阻挡原因。
/datum/z121_ai_fight/proc/defensive_observation(reason, movable = FALSE, safe = FALSE)
	var/id = incoming_round_id()
	if(!id || isnull(last_direct_swing) || world.time - last_direct_swing >= 3 SECONDS)
		return
	var/datum/z121_defensive_steps/sample = recovering_stamina ? recovery_steps : normal_steps
	if(id == sample.stepped_round)
		return
	if(sample != defensive_sample)
		defensive_sample = sample
		defensive_hold = null
	if(movable && sample.free_round != id)
		sample.free_round = id
		sample.counts["可行动轮次"]++
	if(safe && sample.exit_round != id)
		sample.exit_round = id
		sample.counts["有安全出口"]++
	defensive_sample_at = world.time
	if(defensive_hold == reason)
		return
	if(defensive_hold)
		sample.held[defensive_hold]--
		if(!sample.held[defensive_hold])
			sample.held -= defensive_hold
	defensive_hold = reason
	if(reason)
		sample.held[reason]++
		dummy_record?.event("避击留守", "第[id]轮，[reason]")

// 有效攻击仍由原来的选招与提交途径处理。未见双击连段也会防普通换手，
// 但不把长时间持有两件武器当作正在出招，更不从对方的点击冷却推时限。
/datum/z121_ai_fight/proc/defensive_cue(datum/z121_exchange_state/state)
	if(dummy_level?.basic || state.disabled || state.pressing || state.threatened || recovering_stamina || rhythm_origin || is_searching())
		return
	if(!incoming_round_id() || isnull(last_direct_swing) || last_direct_swing != last_incoming_at || !can_read_melee_cues() || known_enemy_guard() || confirmed_parry_break())
		return
	var/soon = world.time < rhythm_expected_at && rhythm_expected_at <= world.time + 0.3 SECONDS && expected_enemy_strike()
	if(observed_pair && observed_pair.unchanged(enemy, fighter))
		if(paired_round_due() && (soon || world.time - last_direct_swing <= 1 SECONDS))
			return "预防双重打击"
		if(!both_hands_committed && (state.other_hand_ready || world.time - last_direct_swing <= 0.5 SECONDS))
			return "预防副手"
	if(soon)
		return "预判避击"

// 一步不能断线时只在可见的反应窗口内绕开。中间格不记作已避击，下一拍仍要看到原有征兆。
/datum/z121_ai_fight/proc/defensive_transition(turf/origin, turf/target, cue, ready_at, datum/intent/reply, list/shooters, list/visible, shots, list/impacts)
	var/deadline = ready_at + 0.3 SECONDS
	if(cue != "预判避击")
		deadline = min(deadline, last_direct_swing + (cue == "预防双重打击" ? 1 SECONDS : 0.5 SECONDS))
	if(rhythm_expected_at > world.time)
		deadline = min(deadline, rhythm_expected_at - world.tick_lag)
	if(deadline < world.time + world.tick_lag)
		return
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/z121_evasion/start = new(origin, null, world.time, 0, 0)
	frontier.Insert(start)
	var/list/earliest = list()
	earliest[origin] = world.time
	var/turf/best
	var/best_score = -INFINITY
	while(length(frontier.L))
		var/datum/PathNode/z121_evasion/node = frontier.Pop()
		if(node.g > deadline)
			break
		if(node.g != earliest[node.source])
			continue
		if(!retreat_search_available())
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(node.source, direction)
			if(!tile || (!isnull(earliest[tile]) && earliest[tile] <= node.g) || (!node.first_step && tile == last_footwork_origin))
				continue
			if(!tactical_step(node.source, tile) || !rest_walk_edge(node.source, tile) || group_exposure(tile) || phalanx_front[tile] || ranged_exposure(tile, shooters, visible) > shots)
				continue
			var/ready = node.g + angle_interval(node.source, tile)
			if(!enemy_lane_to(tile))
				if(!node.first_step)
					continue
				var/keep = reply && counter_lane_clear(tile, target, list(reply))
				if(!keep && (!reversible_exit(node.source, tile) || ready > ready_at + 0.3 SECONDS))
					continue
				var/score = (keep ? 16 : 0) - step_exposure(node.source, tile, impacts) - get_dist(tile, target)
				if(score > best_score)
					best_score = score
					best = node.first_step
					deadline = node.g
				continue
			if(ready > deadline || (!isnull(earliest[tile]) && earliest[tile] <= ready) || !chase_tile_visible(tile, visible) || step_exposure(node.source, tile, impacts) >= 12)
				continue
			earliest[tile] = ready
			var/datum/PathNode/z121_evasion/next = new(tile, null, ready, 0, 0)
			next.first_step = node.first_step || tile
			frontier.Insert(next)
	return best

// 贴身快攻时优先一步断线。视野、危险与原路返回通行沿用换角试算。
// 不为低收益先手无限等出手；自己短兵时最多让出就绪后的 0.3 秒。
/datum/z121_ai_fight/proc/try_defensive_step(datum/z121_exchange_state/state, bind_window = FALSE)
	if(defensive_check_at == world.time)
		return FALSE
	var/cue = defensive_cue(state)
	if(!cue)
		return FALSE
	defensive_check_at = world.time
	if(!retreat_ready())
		defensive_observation("等待新交锋")
		return FALSE
	if(attack_unresolved() || prepared_guard || fighter.doing || world.time < special_recovery_until)
		defensive_observation("己方动作未结束")
		return FALSE
	if(!chase_available() || moving || has_secondary_threat() || retreating_enemy())
		defensive_observation("受控、夹击或目标远离")
		return FALSE
	if(world.time < movement_ready_at())
		move_requested = TRUE
		defensive_observation("移动冷却")
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/reach = visible_enemy_reach()
	if(!reach || !enemy_lane_to(origin))
		return FALSE
	var/ready_at = max(world.time, counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at)
	var/datum/intent/reply = spacing_attack_intent(reach)
	var/list/impacts = possible_weapon_impacts()
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	var/shots = ranged_exposure(origin, shooters, visible)
	var/turf/best
	var/best_score = -INFINITY
	var/declined = "受阻或仍在对手射程内"
	for(var/direction in (is_admin_pilot() ? GLOB.alldirs : GLOB.cardinals))
		var/turf/step = get_step(origin, direction)
		if(!tactical_step(origin, step) || enemy_lane_to(step) || !rest_walk_edge(origin, step))
			continue
		if(ISDIAGONALDIR(direction) && !rest_diagonal_safe(origin, step, shooters, visible, shots))
			continue
		if(group_exposure(step) || phalanx_front[step] || ranged_exposure(step, shooters, visible) > shots)
			declined = "落点有其他威胁"
			continue
		var/keep = reply && counter_lane_clear(step, target, list(reply))
		if(!keep && (!reversible_exit(origin, step) || world.time + angle_interval(origin, step) > ready_at + 0.3 SECONDS))
			declined = "无法及时回切"
			continue
		var/risk = step_exposure(origin, step, impacts)
		var/score = (keep ? 16 : 0) - risk - get_dist(step, target)
		if(score > best_score)
			best = step
			best_score = score
	var/transition = FALSE
	if(!best && uses_full_rest_tactics())
		best = defensive_transition(origin, target, cue, ready_at, reply, shooters, visible, shots, impacts)
		transition = !!best
	if(!best)
		defensive_observation(declined, TRUE)
		return FALSE
	if(bind_window && conserve_by_binding() && prefer_bind_now())
		defensive_observation("省耐争取交缠", TRUE, TRUE)
		defense_hold_at = world.time
		return TRUE
	defensive_observation(null, TRUE, TRUE)
	var/id = incoming_round_id()
	var/revision = vision_revision
	if(!switch_to_walk() || !validate() || evading || react_to_warnings() || is_searching() || vision_revision != revision || fighter.loc != origin || enemy.loc != target || incoming_round_id() != id || enemy_attack_pending())
		return TRUE
	if(!move_one(best, purpose = transition ? "预判避击过渡" : "预防下一击") || QDELETED(src) || fighter.loc != best)
		if(!QDELETED(src))
			defensive_observation("移动未完成", TRUE, TRUE)
		return step_consumed_turn(origin)
	if(is_searching() || enemy?.loc != target || incoming_round_id() != id)
		return TRUE
	path = null
	repath_at = 0
	reset_angle_plan()
	interrupt_counter_setup("主动断线")
	end_ready_opportunity(TRUE)
	if(transition)
		dummy_record?.event("预判避击过渡", "第[id]轮后仍在射程内，按落点复核")
		move_requested = TRUE
		return TRUE
	normal_steps.counts[cue]++
	dummy_record?.event(cue, "第[id]轮后，下一拍从实际落点重选")
	if(rhythm_expected_at > world.time)
		exit_until = min(ready_at + 0.3 SECONDS, rhythm_expected_at + world.tick_lag)
	move_requested = TRUE
	return TRUE

// 一旦追上、变招或出现新危险，放弃旧回切格。取得射程优势时留给选招流程就地反击。
/datum/z121_ai_fight/proc/resume_after_exit(datum/z121_exchange_state/state)
	if(!exit_home)
		return FALSE
	if(fighter.loc != exit_landing || enemy.loc != exit_target || state.threatened || state.disabled || attack_unresolved() || has_secondary_threat() || !chase_available() || world.time > exit_time + 1.5 SECONDS)
		exit_home = null
		return FALSE
	if(exchange_reach(TRUE))
		return FALSE
	if(world.time < movement_ready_at())
		move_requested = TRUE
		return TRUE
	if(world.time < exit_until && !state.pressing && !exit_against && !rest_reply_opening())
		rhythm_wake_at = exit_until
		return TRUE
	var/turf/home = exit_home
	exit_home = null
	if(!tactical_step(fighter.loc, home) || !counter_lane_clear(home, exit_target, fighter.possible_a_intents) || known_enemy_guard())
		return FALSE
	if(!move_one(home, purpose = "避击回切") || QDELETED(src) || fighter.loc != home)
		return step_consumed_turn(exit_landing)
	path = null
	repath_at = 0
	entry_wait_until = world.time
	dummy_record?.event("避击回切", "[z121_dummy_record_seconds(world.time - exit_time)] 秒")
	schedule_extra_turn(urgent = TRUE)
	return TRUE
