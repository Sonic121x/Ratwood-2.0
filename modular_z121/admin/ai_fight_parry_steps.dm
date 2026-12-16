// 两次实际出手之间只允许一次主动调整。过渡步与侧面落点共用这次机会。
/datum/z121_ai_fight
	var/turf/parry_step_tile
	var/turf/parry_target_tile
	var/feint_step_until
	var/recap_feint_steps = 0
	var/recap_step_feints = 0
	var/recap_parry_steps = 0
	var/recap_contact_shifts = 0
	var/parry_shift = FALSE
	var/contact_shift = FALSE
	var/shift_obstacle
	var/list/recap_shift_skips = list()
	var/turf/parry_hold_tile
	var/parry_hold_at
	var/shift_revision
	var/datum/weakref/last_shift_weapon
	var/last_shift_parry
	var/shift_pause_until = 0
	var/recap_shift_pauses = 0

/datum/z121_ai_fight/proc/parry_step_used()
	return !isnull(parry_step_tile)

// 留守只阻止本拍再次尝试普通绕位。新的脚步、预警和实际挥击仍可立即改变决策。
/datum/z121_ai_fight/proc/parry_hold_this_turn()
	return !isnull(parry_hold_at) && parry_hold_at == world.time

// 出手前只保留仍有用的落点。敌人已经换格时不沿用旧的攻击线。
/datum/z121_ai_fight/proc/keep_shift_position()
	if(!parry_step_tile || fighter.loc != parry_step_tile || enemy.loc != parry_target_tile || enemy_attack_pending() || pursuit_time_left())
		return FALSE
	if(stationary_shift_ready && !stationary_attack_window())
		return FALSE
	return counter_lane_clear(fighter.loc, enemy.loc, fighter.possible_a_intents)

// 只学习原落点发起的真实首击，双持追加、取消蓄力和预选均不产生换角反馈。
/datum/z121_ai_fight/proc/learn_parry_shift(datum/z121_melee_attempt/attempt, kind)
	if(dummy_level?.basic || (!(parry_shift_strikes in attempt.strike_context) && !(angle_strikes in attempt.strike_context)))
		return
	if(kind != "parry")
		last_shift_parry = null
		return
	if(shift_revision != vision_revision || last_shift_weapon != attempt.weapon_ref)
		shift_revision = vision_revision
		last_shift_weapon = attempt.weapon_ref
		shift_pause_until = 0
	else if(!isnull(last_shift_parry) && world.time < last_shift_parry + 8 SECONDS)
		if(world.time >= shift_pause_until)
			recap_shift_pauses++
		shift_pause_until = world.time + 4 SECONDS
	last_shift_parry = world.time

/datum/z121_ai_fight/proc/reset_parry_step()
	angle_finish = null
	angle_return = null
	stationary_shift_ready = FALSE
	if(shift_obstacle)
		recap_shift_skips[shift_obstacle]++
		shift_obstacle = null
	parry_step_tile = null
	parry_target_tile = null
	parry_hold_tile = null
	parry_hold_at = null
	feint_step_until = null
	parry_shift = FALSE
	contact_shift = FALSE

// 同一次攻击冷却可反复评估，只保留最终阻碍；若后来实际侧移，不再计为放弃。
/datum/z121_ai_fight/proc/parry_step_metrics()
	var/list/reasons = recap_shift_skips.Copy()
	if(shift_obstacle)
		reasons[shift_obstacle]++
	var/opportunities = recap_parry_steps
	for(var/reason in reasons)
		opportunities += reasons[reason]
	return list(
		"冷却中评估" = opportunities, "实际换角" = recap_parry_steps, "未侧移" = reasons,
		"主动留守" = (reasons["原地收益不低"] || 0) + (reasons["暂停重复换角"] || 0),
		"连续换角被挡后暂停" = recap_shift_pauses,
		"换角后出招" = parry_shift_strikes.dummy_record_totals(),
		"留守后出招" = parry_hold_strikes.dummy_record_totals(),
	)

/datum/z121_ai_fight/proc/parry_adjustment_recap()
	var/list/stats = parry_step_metrics()
	var/summary = "反招架走位　冷却中评估 [stats["冷却中评估"]] 次，侧移 [recap_parry_steps] 次，落点接招[parry_shift_strikes.attack_summary()]。未侧移　[format_recap_counts(stats["未侧移"])]"
	if(!dummy_level && stats["冷却中评估"])
		summary += "。连续换角被挡后暂停 [recap_shift_pauses] 次，主动留守 [stats["主动留守"]] 次，留守接招[parry_hold_strikes.attack_summary()]。"
	return summary

// 佯攻必须能在落脚后对所有可信位置发动。后招另按共享冷却、手部冷却和实际攻击线预估。
/datum/z121_ai_fight/proc/feint_step_value(turf/step, list/expected, reserve)
	if(feint_blocker(step))
		return 0
	for(var/turf/tile as anything in expected)
		if(step == tile || !step.Adjacent(tile, enemy, fighter) || !(enemy.dir & get_dir(tile, step)))
			return 0
	var/list/reply = feint_followup(reserve, step, TRUE)
	return reply?["score"] * 1.5

// 可见朝向只提供相对夹角。每偏离正面 45 度加一分，不推断玩家视锥或招架结果。
/datum/z121_ai_fight/proc/parry_angle(bearing)
	var/degrees = abs(dir2angle(enemy.dir) - dir2angle(bearing))
	return min(degrees, 360 - degrees) / 45

// 敌人可能临时折返，预测只给能兼顾更多落点的位置加分。冷却中打破对攻时再考虑短暂断线和过渡步。
/datum/z121_ai_fight/proc/parry_shift_tile(turf/origin, turf/target, distance, reserve, ready_at, break_trade = FALSE)
	var/other_reach = visible_enemy_reach()
	var/delay = ready_at - world.time
	var/datum/intent/next_hit = footwork_reply_intent(reserve, delay)
	var/has_lane = !!next_hit
	if(!has_lane)
		// 原地受阻时仍允许靠换位恢复射程或攻击线。
		next_hit = spacing_attack_intent(other_reach)
		if(!next_hit || (!break_trade && protected_swing(next_hit)) || distance > next_hit.reach || !usable_attack_intent(next_hit, fighter.get_active_held_item(), check_cleave = FALSE))
			shift_obstacle = "无合适后招"
			return
		if(!can_spend_stamina(next_attack_cost(next_hit, next_hit.masteritem, delay = delay + attack_windup(next_hit)), reserve))
			shift_obstacle = "耐力储备不足"
			return
		has_lane = counter_lane_clear(origin, target, list(next_hit))
	delay += attack_windup(next_hit)
	var/list/impacts = possible_weapon_impacts()
	var/current_risk = step_exposure(origin, origin, impacts)
	var/list/expected = impact_tiles(delay)
	var/bearing = get_dir(target, origin)
	var/preferred = preferred_contact_distance()
	var/angle = parry_angle(bearing)
	var/shield = pressure_shield()
	var/covered = covers_followup(origin, expected, next_hit)
	var/paused = world.time < shift_pause_until && shift_revision == vision_revision && last_shift_weapon == (next_hit.masteritem ? WEAKREF(next_hit.masteritem) : null)
	var/declined
	var/turf/best
	var/best_score = 0
	var/list/pivots
	var/find_cover = break_trade && uses_tempo_style() && has_lane && enemy_lane_to(origin)
	// 节奏未稳定时也可利用本手冷却短暂脱距，但只针对近期确实朝自己出手的对手。
	var/allow_exit = find_cover && !rhythm_wake_at && world.time >= enemy_opening_until && (bearing & enemy.dir) && !has_secondary_threat() && !retreating_enemy() \
		&& !isnull(last_direct_swing) && world.time - last_direct_swing <= 2 SECONDS \
		&& (isnull(last_angle_exit) || world.time >= last_angle_exit + 1.5 SECONDS)
	shift_obstacle = "没有安全落点"
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!tactical_step(origin, step) || !can_open_distance(origin, step, find_cover ? "掩体换角" : null))
			continue
		var/separation = get_dist(step, target)
		if(separation > next_hit.reach && (!find_cover || (separation > other_reach && !allow_exit)))
			continue
		var/closer = abs(distance - preferred) - abs(separation - preferred)
		if(closer < 0 && !uses_tempo_style())
			continue
		var/risk = step_exposure(origin, step, impacts)
		// 尚未发动的战技只比较风险变化。不能因此走进死角、夹击或真实预警。
		if(risk >= 12)
			if(risk > current_risk || (!break_trade && risk != 24) || isnull(impacts?[step]) || phalanx_front[step] || group_exposure(step) || !footwork_score(step, origin, null, 0))
				continue
		var/can_reply = separation <= next_hit.reach && counter_lane_clear(step, target, list(next_hit))
		// 躲到柱后时要能在出手前重新露头。能直接从安全格接招时无需等待回切。
		if(find_cover && (separation <= other_reach || allow_exit) && risk <= current_risk && !enemy_lane_to(step))
			if(can_reply || (world.time + angle_interval(origin, step) + max(world.tick_lag, dummy_level?.decision_interval) <= ready_at && tactical_step(step, origin)))
				var/cover_score = 20 + (separation <= other_reach ? 8 : 0) + can_reply * 8 + arena_step_bias(origin, step) + (current_risk - risk) / 3
				if(cover_score > best_score)
					best_score = cover_score
					best = step
				continue
		if(!can_reply || telegraph_path_blocked(step, target) || (find_cover && !can_open_distance(origin, step)))
			shift_obstacle = "攻击线或有效距离受限"
			continue
		var/new_bearing = get_dir(target, step)
		var/step_covers = covers_followup(step, expected, next_hit)
		// 原地是比较基准。单纯缩短距离或换到同一正面的另一格不算有效改善。
		var/new_angle = parry_angle(new_bearing)
		var/leaves_front = angle < 2 && new_angle >= 2
		var/better_line = !has_lane || (step_covers && !covered)
		var/safer = risk < current_risk || (distance <= other_reach && separation > other_reach)
		if(break_trade && !paused && new_angle == 1 && angle == 0 && risk <= current_risk && separation <= distance && world.time + angle_interval(origin, step) < ready_at)
			LAZYADD(pivots, step)
		if(!declined)
			declined = "原地收益不低"
		if(!better_line && !safer && !leaves_front)
			if(paused || shield || new_angle <= angle || new_angle < 2)
				if(paused || shield)
					declined = paused ? "暂停重复换角" : "仍在盾牌正面"
				continue
		var/score = new_angle - angle + (current_risk - risk) / 3
		score += (step_covers - covered) * 6 + (has_lane ? 0 : 6) + (leaves_front ? 3 : 0)
		if(safer)
			score += 3
		if(score <= 0)
			continue
		score += closer * 2 + arena_step_bias(origin, step)
		if(step == last_footwork_origin)
			score -= 3
		if(score > best_score)
			best = step
			best_score = score
	if(!best && length(pivots))
		best = angle_transition(pivots, next_hit, impacts, current_risk)
	if(!best && declined)
		shift_obstacle = declined
		parry_hold_tile = origin
	return best

// 两格处只有能完成佯攻和后招才补近。不能佯攻时仍可按本手冷却选侧移。
/datum/z121_ai_fight/proc/parry_feint_tile(turf/origin, turf/target, list/direct, reserve)
	if(fighter.has_status_effect(/datum/status_effect/debuff/feintcd) || fighter.next_move > world.time || fighter.next_click >= world.time)
		return
	var/list/expected = impact_tiles(world.tick_lag)
	if(!length(expected))
		return
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = 0
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!step || get_dist(step, target) != 1 || !engagement_step(origin, step, target, visible) || !safe_footwork_step(step, origin))
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= 12)
			continue
		var/score = feint_step_value(step, expected, reserve) / (1 + risk / 24)
		if(score > best_score)
			best = step
			best_score = score
	if(best && (!direct || direct["gap"] || direct["score"] < best_score * 0.9))
		return best

/datum/z121_ai_fight/proc/try_parry_adjustment(list/direct, reserve, datum/z121_counter_window/window, opening)
	if(parry_step_used() || moving || recovering_stamina || fighter.m_intent == MOVE_INTENT_RUN)
		return FALSE
	if(window && (window != counter_window || window.setup_spent || window.wait_until || opening <= world.tick_lag))
		return FALSE
	if(direct && (direct["feint"] || direct["step"] || direct["start_delay"] || direct["try_sidestep"] || direct["stationary_special"] || direct["control_followup"] || secure_strike(direct)))
		return FALSE
	if(!can_pressure_parry() || !chase_available() || pursuit_time_left() || enemy_hand_may_answer() || !safe_chase_surface(fighter.loc) || enemy.incapacitated())
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/distance = get_dist(origin, target)
	var/ready_at = max(counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at)
	var/can_shift = ready_at > world.time && distance > 0 && distance <= pressure_reach()
	if(!can_shift && distance != 2)
		return FALSE
	// 专门侧移以实际移动冷却和上次出手为界，不再额外等待普通绕位的节流时间。
	if(world.time < movement_ready_at() || (!can_shift && world.time < next_footwork))
		if(can_shift && !parry_hold_tile)
			shift_obstacle = "移动冷却"
		return FALSE
	var/turf/best
	if(distance == 2 && !dummy_level)
		best = parry_feint_tile(origin, target, direct, reserve)
	var/side_step = !best
	if(side_step)
		if(!can_shift || angle_checked_at == world.time)
			return FALSE
		parry_hold_tile = null
		// 主、副手与盾击已在同轮选招中比较。副手冷却结束不等于已有可用招式。
		if(direct && !direct["preparing"] && !direct["gap"])
			shift_obstacle = "已有可用攻击"
			return FALSE
		if(distance == 1 && can_attempt_feint() && (feint_evaluated_at == world.time ? !feint_rejection : feint_plan(null, reserve)))
			shift_obstacle = "保留佯攻位置"
			parry_hold_at = world.time
			return FALSE
		best = parry_shift_tile(origin, target, distance, reserve, ready_at)
		if(!best)
			parry_hold_at = world.time
			return FALSE
		shift_obstacle = "来招或预警"
	if(!validate() || evading || react_to_warnings() || fighter.loc != origin || enemy.loc != target || enemy_attack_pending() || known_enemy_guard())
		return TRUE
	if(window)
		window.setup_spent = TRUE
		cancel_counter_wake()
	if(side_step)
		shift_obstacle = "实际移动受阻"
	if(!move_one(best, purpose = side_step ? "反招架换角" : "佯攻贴近") || fighter.loc != best)
		return window || step_consumed_turn(origin)
	path = null
	repath_at = 0
	next_footwork = world.time + SSfastprocess.wait
	shift_obstacle = null
	parry_hold_tile = null
	if(side_step)
		recap_parry_steps++
		if(distance == 1 && get_dist(best, target) == 1)
			recap_contact_shifts++
	else
		recap_feint_steps++
	if(!validate())
		return TRUE
	parry_step_tile = best
	parry_target_tile = target
	parry_shift = side_step
	contact_shift = side_step && distance == 1 && get_dist(best, target) == 1
	if(react_to_warnings() || enemy_attack_pending() || known_enemy_guard())
		return TRUE
	if(!side_step)
		feint_step_until = world.time + SSfastprocess.wait + world.tick_lag
	if(window && window == pending_counter())
		prepare_counter_turn("补步", world.time + world.tick_lag)
	else if(!side_step)
		schedule_extra_turn(urgent = TRUE)
	return TRUE
