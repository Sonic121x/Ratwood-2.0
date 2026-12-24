#include "ai_fight_defensive_step.dm"

// 站桩以双方同时处在可交锋位置为准。只计算实际可走而未走的时间，
// 不把回气、移动冷却或防守受限当成需要强制绕位的依据。
/datum/z121_ai_fight
	var/turf/trade_origin
	var/turf/trade_target
	var/trade_revision
	var/trade_sample_at
	var/trade_since
	var/trade_movable = 0
	var/trade_active = FALSE
	var/trade_hit_round
	var/last_angle_exit
	var/trade_total = 0
	var/trade_idle = 0
	var/trade_longest = 0
	var/trade_episodes = 0
	var/trade_received = 0
	var/trade_hurt = 0
	var/datum/z121_intent_recap/trade_strikes = new
	var/datum/z121_intent_recap/angle_strikes = new
	var/turf/angle_finish
	var/turf/angle_landing
	var/turf/angle_return
	var/angle_return_at
	var/forecast_shifted = FALSE
	var/angle_exits = 0
	var/angle_returns = 0
	var/angle_guard_steps = 0
	var/datum/weakref/angle_intent
	var/angle_incoming_at
	var/angle_checked_at
	var/angle_transitions = 0
	var/angle_completed = 0
	var/angle_covers = 0
	var/angle_single = 0
	var/flank_facing
	var/flank_retry_at = 0
	var/flank_approaches = 0
	var/flank_steps = 0
	var/flank_arrivals = 0
	var/turf/flank_landing
	var/datum/z121_intent_recap/flank_strikes = new

/datum/z121_ai_fight/proc/reset_angle_plan(keep_landing = FALSE, keep_interval = FALSE)
	if(!keep_landing)
		flank_facing = null
		flank_landing = null
		angle_finish = null
		angle_landing = null
		angle_return = null
		angle_intent = null
		trade_target = null
	trade_origin = null
	if(!keep_interval)
		trade_sample_at = null
	trade_active = FALSE
	trade_movable = 0
	trade_hit_round = null

/datum/z121_ai_fight/proc/same_trade()
	return trade_origin && trade_origin == fighter.loc && trade_target == enemy.loc && trade_revision == vision_revision

// 倒地时仍可能有匍匐移动资格。出手和受击回执可能早于下一次姿态采样，须同时核对实际姿态。
/datum/z121_ai_fight/proc/standing_for_exchange()
	return isnull(grounded_at) && isnull(rising_hand) && !fighter.resting && !fighter.lying && (fighter.mobility_flags & MOBILITY_STAND)

/datum/z121_ai_fight/proc/sample_angle_exchange()
	if(dummy_level?.basic)
		return
	if(!standing_for_exchange() || recovering_stamina || evading || is_searching() || warned_turfs[fighter.loc] || !can_walk_for_combat() || fighter.pulledby || fighter.pulling || !can_read_melee_cues() || targeting_disabled())
		reset_angle_plan()
		return
	var/distance = get_dist(fighter, enemy)
	var/landed = fighter.loc == parry_step_tile && enemy.loc == parry_target_tile && trade_revision == vision_revision
	if(!distance || distance > min(entry_own_reach, entry_enemy_reach) || !enemy_lane_to(fighter.loc) || (distance > 1 && !exchange_reach(TRUE)))
		// 走入自己的射程优势区后不再计互攻时间，但仍可追溯落点首击。
		reset_angle_plan(landed && angle_landing == fighter.loc)
		return
	// 两次采样均仍在射程内时，实际换位的时间也属于交锋。仅对攻计时要求位置不变。
	var/continuous = !isnull(trade_sample_at) && trade_revision == vision_revision && world.time - trade_sample_at <= 0.5 SECONDS
	if(continuous)
		trade_total += world.time - trade_sample_at
	if(!continuous || !same_trade())
		reset_angle_plan(landed)
		trade_origin = fighter.loc
		trade_target = enemy.loc
		trade_revision = vision_revision
		trade_sample_at = world.time
		trade_since = world.time
	var/free = max(0, world.time - max(trade_sample_at, movement_ready_at()))
	trade_sample_at = world.time
	if(pressed_intent || releasing || fighter.is_swinging() || fighter.doing || world.time < special_recovery_until || committed_threat())
		return
	trade_movable += free
	if(!trade_active && trade_movable >= 1.5 SECONDS && (last_commit_at >= trade_since || last_direct_swing >= trade_since))
		trade_active = TRUE
		trade_episodes++
		trade_idle += trade_movable
		dummy_record?.event("原地交锋", "双方位置不变，可走未走 [z121_dummy_record_seconds(trade_movable)] 秒")
	else if(trade_active)
		trade_idle += free
	if(trade_active)
		trade_longest = max(trade_longest, trade_movable)

// 同拍双持命中只构成一次受击证据，复盘仍保留每击的实际战果。
/datum/z121_ai_fight/proc/note_angle_incoming(damaged)
	if(!same_trade() || recovering_stamina || !standing_for_exchange())
		return
	if(trade_active)
		trade_received++
		if(damaged)
			trade_hurt++
	trade_hit_round = recap_incoming_swings

/datum/z121_ai_fight/proc/note_angle_strike(datum/z121_melee_attempt/attempt, list/stats)
	if(dummy_level?.basic)
		return
	if(!standing_for_exchange())
		reset_angle_plan()
		return
	if(trade_active && same_trade() && !recovering_stamina)
		stats += trade_strikes
	if(angle_landing && fighter.loc == angle_landing && enemy.loc == trade_target && trade_revision == vision_revision && attempt.started_at >= trade_since)
		stats += angle_strikes
		if(flank_landing == angle_landing && flank_landing.InCone(enemy, turn(enemy.dir, 180)))
			stats += flank_strikes
	flank_landing = null
	angle_landing = null
	angle_finish = null
	angle_return = null

/datum/z121_ai_fight/proc/needs_angle_change()
	if(!same_trade())
		return FALSE
	// 已经在同一站位交换过攻击，趁本手冷却就可换线，不必先白挨第二下。
	if(trade_active || (!isnull(trade_hit_round) && trade_hit_round == recap_incoming_swings))
		return TRUE
	var/count = length(recent_attack_intents)
	if(!count)
		return FALSE
	var/datum/z121_melee_attempt/last = recent_attack_intents[count]
	if(last.started_at < trade_since || !last.result)
		return FALSE
	if(last_direct_swing >= trade_since && world.time - last_direct_swing <= 2 SECONDS)
		return TRUE
	return isnull(last.damage_confirmed_at) && (last.result == "parry" || stationary_pressure())

/datum/z121_ai_fight/proc/angle_interval(turf/origin, turf/step)
	return max(evasion_step_interval(origin, get_dir(origin, step)), dummy_level?.decision_interval || world.tick_lag)

// 普通玩家正侧面仍可能看到来招。只按可见朝向找背扇，不读对手的视野设置。
// 从正面两格起步，绕到侧面前必有一步保持八方向夹角而缩短格距。只允许这样补近一次，
// 其余各步必须增大夹角。每格都能接招，只提交第一步，下一拍从实际落点重新核对。
/datum/z121_ai_fight/proc/rear_approach_step(turf/origin, list/replies, list/impacts, risk, time_left, steps_left)
	var/angle = parry_angle(get_dir(enemy, origin))
	var/distance = get_dist(origin, enemy)
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!step || step == enemy.loc)
			continue
		var/next_angle = parry_angle(get_dir(enemy, step))
		var/separation = get_dist(step, enemy)
		if(separation > distance || next_angle < angle || (next_angle == angle && separation == distance))
			continue
		if(separation < distance && !enemy_lane_to(origin) && enemy_lane_to(step))
			continue
		if(!tactical_step(origin, step) || !counter_lane_clear(step, enemy.loc, replies))
			continue
		var/exposure = step_exposure(origin, step, impacts)
		if(exposure > risk || phalanx_front[step] || group_exposure(step))
			continue
		var/rear = step.InCone(enemy, turn(enemy.dir, 180))
		if(!rear)
			var/remaining = time_left - angle_interval(origin, step)
			if(steps_left <= 1 || remaining < 0 || !rear_approach_step(step, replies, impacts, risk, remaining, steps_left - 1))
				continue
		var/score = (rear ? 12 : 0) - exposure - (step == last_footwork_origin ? 3 : 0)
		if(score > best_score)
			best_score = score
			best = step
	return best

/datum/z121_ai_fight/proc/try_defense_flank(datum/z121_exchange_state/state, learned_guard = FALSE)
	if(dummy_level?.basic || state.disabled || state.threatened || state.other_hand_ready || state.pressing || recovering_stamina || state.distance > 2 || !state.distance)
		return FALSE
	if(moving || world.time < max(movement_ready_at(), flank_retry_at) || fighter.m_intent == MOVE_INTENT_RUN || fighter.is_swinging() || !chase_available() || TICK_CHECK)
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/continuing = parry_step_used()
	if(continuing && (!flank_facing || enemy.dir != flank_facing || parry_step_tile != origin || parry_target_tile != target || last_incoming_at != angle_incoming_at))
		flank_facing = null
		return FALSE
	if(origin.InCone(enemy, turn(enemy.dir, 180)) || !(learned_guard ? origin.InCone(enemy, enemy.dir) : high_defense_target()) || retreating_enemy() || known_enemy_guard() || attack_unresolved())
		return FALSE
	var/delay = max(counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at) - world.time
	var/datum/intent/reply = footwork_reply_intent(state.reserve, delay)
	if(!reply || (world.time < shift_pause_until && shift_revision == vision_revision && last_shift_weapon == (reply.masteritem ? WEAKREF(reply.masteritem) : null)))
		return FALSE
	var/list/impacts = possible_weapon_impacts()
	var/risk = max(6, step_exposure(origin, origin, impacts))
	var/facing = enemy.dir
	var/available = delay + 0.3 SECONDS - max(world.tick_lag, dummy_level?.decision_interval)
	var/turf/step = rear_approach_step(origin, list(reply), impacts, risk, available, 2 + state.distance - parry_angle(get_dir(target, origin)))
	if(!step)
		flank_facing = null
		flank_retry_at = world.time + 0.3 SECONDS
		return FALSE
	if(!validate() || evading || react_to_warnings() || fighter.loc != origin || enemy.loc != target || enemy.dir != facing || enemy_attack_pending())
		return TRUE
	var/rear = step.InCone(enemy, turn(facing, 180))
	if(!move_one(step, purpose = rear ? "切入背侧" : "绕开正面") || QDELETED(src) || fighter.loc != step)
		if(!QDELETED(src))
			flank_retry_at = world.time + 0.5 SECONDS
			flank_facing = null
		return step_consumed_turn(origin)
	if(!continuing)
		flank_approaches++
	flank_steps++
	path = null
	repath_at = 0
	shift_obstacle = null
	parry_hold_tile = null
	parry_step_tile = step
	parry_target_tile = target
	angle_landing = step
	angle_incoming_at = last_incoming_at
	if(rear)
		flank_facing = null
		flank_landing = step
		flank_arrivals++
		schedule_extra_turn(urgent = TRUE)
	else
		flank_facing = facing
		move_requested = TRUE
	return TRUE

/datum/z121_ai_fight/proc/flank_metrics()
	return list("绕后尝试" = flank_approaches, "实际步数" = flank_steps, "到达背侧" = flank_arrivals, "背侧首击" = flank_strikes.dummy_record_totals())

// 先找一步可用的攻击线和掩体。只有正面横移只能达到 45° 时，才试算能切入侧面的第二步。
/datum/z121_ai_fight/proc/angle_transition(list/pivots, datum/intent/intent, list/impacts, risk)
	var/turf/best
	var/best_score = -INFINITY
	for(var/turf/pivot as anything in pivots)
		for(var/direction in GLOB.cardinals)
			if(TICK_CHECK)
				break
			var/turf/finish = get_step(pivot, direction)
			if(!finish || finish == fighter.loc || finish == enemy.loc || parry_angle(get_dir(enemy, finish)) < 2 || get_dist(enemy, finish) > get_dist(enemy, pivot))
				continue
			if(!tactical_step(pivot, finish) || !counter_lane_clear(finish, enemy.loc, list(intent)))
				continue
			var/exposure = step_exposure(pivot, finish, impacts)
			if(exposure > risk)
				continue
			var/score = -exposure - (pivot == last_footwork_origin ? 3 : 0)
			if(score > best_score)
				best = pivot
				best_score = score
				angle_finish = finish
				angle_intent = WEAKREF(intent)
				angle_incoming_at = last_incoming_at
	return best

/datum/z121_ai_fight/proc/angle_second_valid(turf/origin, turf/step, reserve)
	var/datum/intent/intent = angle_intent?.resolve()
	if(origin != parry_step_tile || enemy.loc != parry_target_tile || last_incoming_at != angle_incoming_at || !intent || !(intent in fighter.possible_a_intents))
		return FALSE
	var/angle = parry_angle(get_dir(enemy, step))
	if(angle < 2 || angle <= parry_angle(get_dir(enemy, origin)) || !tactical_step(origin, step))
		return FALSE
	if(!usable_attack_intent(intent, fighter.get_active_held_item(), check_cleave = FALSE) || !can_spend_stamina(next_attack_cost(intent, intent.masteritem), reserve) || !counter_lane_clear(step, enemy.loc, list(intent)))
		return FALSE
	var/list/impacts = possible_weapon_impacts()
	return step_exposure(origin, step, impacts) <= step_exposure(origin, origin, impacts)

// 只记住一格可逆路线。敌人走动或实际落点变化后交还追击逻辑，绝不沿旧线盲走。
/datum/z121_ai_fight/proc/rejoin_angle(datum/z121_exchange_state/state)
	var/turf/step = angle_return
	if(!step)
		return FALSE
	var/turf/origin = fighter.loc
	if(origin != angle_landing || enemy.loc != trade_target || state.threatened || state.disabled || state.other_hand_ready || known_enemy_guard() || !chase_available() || counter_lane_clear(origin, trade_target, fighter.possible_a_intents) || immediate_offhand_reply(state.reserve))
		angle_return = null
		return FALSE
	if(world.time < movement_ready_at())
		move_requested = TRUE
		return TRUE
	// 趁本手仍在冷却保留刚取得的安全格。遇到真实破绽立即回切。
	if(world.time < angle_return_at && !state.opening && !state.pressing && !has_secondary_threat() && counter_hand_ready_at(fighter.active_hand_index) > world.time)
		rhythm_wake_at = angle_return_at
		return TRUE
	angle_return = null
	if(!tactical_step(origin, step) || !counter_lane_clear(step, trade_target, fighter.possible_a_intents))
		return FALSE
	var/rejoined_position = move_one(step, purpose = "冷却回切")
	if(QDELETED(src))
		return TRUE
	if(!rejoined_position || fighter.loc != step)
		return step_consumed_turn(origin)
	angle_returns++
	parry_step_tile = step
	angle_landing = step
	path = null
	repath_at = 0
	entry_wait_until = world.time
	schedule_extra_turn(urgent = TRUE)
	return TRUE

/datum/z121_ai_fight/proc/try_angle_step(datum/z121_exchange_state/state, guarding = FALSE)
	if(recovering_stamina || fighter.is_swinging() || !chase_available())
		angle_finish = null
		return FALSE
	if(moving || fighter.m_intent == MOVE_INTENT_RUN || world.time < movement_ready_at() || TICK_CHECK)
		return FALSE
	if(!angle_finish && (guarding ? forecast_shifted : (parry_step_used() || !needs_angle_change())))
		return FALSE
	var/ready_at = guarding ? forecast_guard.duration : max(counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at)
	if(ready_at <= world.time || angle_checked_at == world.time)
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/turf/step = angle_finish
	var/second = !!step
	var/under_parries = second ? parry_shift : can_pressure_parry()
	angle_checked_at = world.time
	if(second)
		angle_finish = null
		if(!angle_second_valid(origin, step, state.reserve))
			return FALSE
	else
		var/old_reason = shift_obstacle
		var/turf/old_tile = parry_hold_tile
		step = parry_shift_tile(origin, target, state.distance, state.reserve, ready_at, TRUE)
		if(!under_parries)
			shift_obstacle = old_reason
			parry_hold_tile = old_tile
		if(!step)
			return FALSE
	if(state.other_hand_ready)
		var/list/impacts = possible_weapon_impacts()
		if(group_exposure(step) || phalanx_front[step] || step_exposure(origin, step, impacts) > step_exposure(origin, origin, impacts) || !counter_lane_clear(step, target, fighter.possible_a_intents) || (!enemy_lane_to(origin) && enemy_lane_to(step)))
			angle_finish = null
			return FALSE
	var/exit_line = !second && !angle_finish && enemy_lane_to(origin) && !enemy_lane_to(step)
	var/cover = exit_line && get_dist(step, target) <= visible_enemy_reach()
	var/purpose = exit_line ? (cover ? "掩体换角" : "冷却脱距") : (angle_finish ? "侧移过渡" : "进攻换角")
	if(!validate() || evading || react_to_warnings() || fighter.loc != origin || enemy.loc != target || enemy_attack_pending())
		angle_finish = null
		return TRUE
	var/moved = move_one(step, purpose = purpose)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(!moved || fighter.loc != step)
		angle_finish = null
		return step_consumed_turn(origin)
	path = null
	repath_at = 0
	parry_hold_tile = null
	shift_obstacle = null
	parry_step_tile = step
	parry_target_tile = target
	parry_shift = under_parries && !exit_line
	contact_shift = parry_shift && state.distance == 1 && get_dist(step, target) == 1
	if(guarding)
		forecast_shifted = TRUE
		angle_guard_steps++
	if(!second && parry_shift)
		recap_parry_steps++
		if(contact_shift)
			recap_contact_shifts++
	if(angle_finish)
		angle_transitions++
		move_requested = TRUE
	else
		angle_landing = step
		if(exit_line && !guarding && !counter_lane_clear(step, target, fighter.possible_a_intents))
			angle_return = origin
			angle_return_at = min(movement_ready_at() + 0.3 SECONDS, ready_at - max(world.tick_lag, dummy_level?.decision_interval))
			move_requested = TRUE
		if(second)
			angle_completed++
		else if(cover)
			angle_covers++
		else if(exit_line)
			last_angle_exit = world.time
			angle_exits++
		else
			angle_single++
	return TRUE

/datum/z121_ai_fight/proc/angle_metrics()
	return list(
		"双方射程交锋秒数" = z121_dummy_record_seconds(trade_total), "可移动但原地互攻秒数" = z121_dummy_record_seconds(trade_idle),
		"原地交锋次数" = trade_episodes, "最长原地交锋秒数" = z121_dummy_record_seconds(trade_longest),
		"原地交锋普攻" = trade_strikes.dummy_record_totals(), "原地被命中" = trade_received, "原地承受实伤" = trade_hurt,
		"掩体换角" = angle_covers, "一步调整" = angle_single, "过渡步" = angle_transitions, "完成两步换角" = angle_completed,
		"冷却脱距" = angle_exits, "冷却回切" = angle_returns, "举架中走位" = angle_guard_steps,
		"落点首击" = angle_strikes.dummy_record_totals(),
	)

/datum/z121_ai_fight/proc/angle_recap()
	. = "双方射程内交锋 [z121_dummy_record_seconds(trade_total)] 秒，原地互攻 [trade_episodes] 段，共 [z121_dummy_record_seconds(trade_idle)] 秒，最长 [z121_dummy_record_seconds(trade_longest)] 秒。期间[trade_strikes.attack_summary()]，承受 [trade_received] 击，实伤 [trade_hurt] 次。掩体换角 [angle_covers] 次，冷却脱距 [angle_exits] 次，回切 [angle_returns] 次，举架中走位 [angle_guard_steps] 次。一步调整 [angle_single] 次，过渡 [angle_transitions] 次，完成两步换角 [angle_completed] 次。落点首击[angle_strikes.attack_summary()]。"
	if(flank_approaches)
		. += "<br>高防绕后　尝试 [flank_approaches] 次，移动 [flank_steps] 步，抵达背侧 [flank_arrivals] 次，仍处背侧时首击[flank_strikes.attack_summary()]。"
