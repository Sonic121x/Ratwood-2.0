// 两次实际出手之间只允许一次主动调整。只记落脚点，不保留预计使用的招式。
/datum/z121_ai_fight
	var/turf/parry_step_tile
	var/feint_step_until
	var/recap_feint_steps = 0
	var/recap_step_feints = 0
	var/recap_parry_steps = 0
	var/recap_contact_shifts = 0
	var/contact_shift = FALSE

/datum/z121_ai_fight/proc/parry_step_used()
	return !isnull(parry_step_tile)

/datum/z121_ai_fight/proc/reset_parry_step()
	parry_step_tile = null
	feint_step_until = null
	contact_shift = FALSE

// 佯攻必须能在落脚后对所有可信位置发动。后招另按共享冷却、手部冷却和实际攻击线预估。
/datum/z121_ai_fight/proc/feint_step_value(turf/step, list/expected, reserve)
	if(feint_blocker(step))
		return 0
	for(var/turf/tile as anything in expected)
		if(step == tile || !step.Adjacent(tile, enemy, fighter) || !(enemy.dir & get_dir(tile, step)))
			return 0
	var/list/reply = feint_followup(reserve, step, TRUE)
	return reply?["score"] * 1.5

// 已经贴身时，佯攻缺少后招或因其他条件无法发动，也可借主手冷却换线。
/datum/z121_ai_fight/proc/try_parry_adjustment(list/direct, reserve, datum/z121_counter_window/window, opening)
	if(parry_step_used() || world.time < max(movement_ready_at(), next_footwork) || moving || recovering_stamina || fighter.m_intent == MOVE_INTENT_RUN)
		return FALSE
	if(window && (window != counter_window || window.setup_spent || window.wait_until || opening <= world.tick_lag))
		return FALSE
	if(direct && (direct["feint"] || direct["step"] || direct["start_delay"] || direct["try_sidestep"] || direct["control_followup"] || (counter_strike_reliable(direct) && !direct["parry_risk"])))
		return FALSE
	if(!frequent_defense_intent("parry") || !chase_available() || pursuit_time_left() || enemy_hand_may_answer() || !safe_chase_surface(fighter.loc))
		return FALSE
	if(!(enemy.mobility_flags & MOBILITY_MOVE) || !enemy.cmode || enemy.incapacitated() || enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable))
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/distance = get_dist(origin, target)
	var/bearing = get_dir(target, origin)
	var/side_step = distance == 1 || fighter.has_status_effect(/datum/status_effect/debuff/feintcd)
	var/datum/intent/next_hit
	var/delay = world.tick_lag
	if(side_step)
		if((direct && !direct["preparing"]) || hand_ready() || pressure_hand_ready() || !(enemy.dir & bearing))
			return FALSE
		// 有合法佯攻时保留当前接触点。选择阶段已比较过的后招不再重复计算。
		if(distance == 1 && can_attempt_feint())
			if(feint_evaluated_at == world.time ? !feint_rejection : feint_plan(null, reserve))
				return FALSE
		next_hit = spacing_attack_intent(visible_enemy_reach())
		if(!next_hit || protected_swing(next_hit) || distance > next_hit.reach || !usable_attack_intent(next_hit, fighter.get_active_held_item(), check_cleave = FALSE))
			return FALSE
		delay = counter_hand_ready_at(fighter.active_hand_index) - world.time + attack_windup(next_hit)
		if(!can_spend_stamina(next_attack_cost(next_hit, next_hit.masteritem, delay = delay), reserve))
			return FALSE
	else if(distance != 2)
		return FALSE
	var/list/expected = impact_tiles(delay)
	if(!length(expected))
		return FALSE
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = 0
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!clear_chase_step(origin, step, visible) || !safe_footwork_step(step, origin) || telegraph_path_blocked(step, target))
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= 12)
			continue
		var/score
		if(side_step)
			if(get_dist(step, target) != distance || get_dir(target, step) == bearing || step == last_footwork_origin)
				continue
			if(!counter_lane_clear(step, target, list(next_hit)) || !covers_followup(step, expected, next_hit))
				continue
			var/new_bearing = get_dir(target, step)
			if(distance == 1 && (enemy.dir & new_bearing) && (ISDIAGONALDIR(bearing) || !ISDIAGONALDIR(new_bearing)))
				continue
			score = (enemy.dir & new_bearing) ? 1 : 2
		else
			if(get_dist(step, target) != 1)
				continue
			score = feint_step_value(step, expected, reserve)
		score /= 1 + risk / 24
		if(score > best_score)
			best = step
			best_score = score
	// 原地有收益相近的出手机会时，不额外付出补步成本。
	if(!best || (!side_step && !direct?["gap"] && direct?["score"] >= best_score * 0.9))
		return FALSE
	if(!validate() || evading || react_to_warnings() || fighter.loc != origin || enemy.loc != target || enemy_attack_pending())
		return TRUE
	if(window)
		window.setup_spent = TRUE
		cancel_counter_wake()
	if(!move_one(best) || fighter.loc != best)
		return TRUE
	path = null
	repath_at = 0
	next_footwork = world.time + SSfastprocess.wait
	if(side_step)
		recap_parry_steps++
		if(distance == 1)
			recap_contact_shifts++
	else
		recap_feint_steps++
	if(!validate())
		return TRUE
	parry_step_tile = best
	contact_shift = side_step && distance == 1
	if(react_to_warnings() || enemy_attack_pending())
		return TRUE
	if(!side_step)
		feint_step_until = world.time + SSfastprocess.wait + world.tick_lag
	if(window && window == pending_counter())
		prepare_counter_turn("补步", world.time + world.tick_lag)
	else if(!side_step)
		schedule_extra_turn(urgent = TRUE)
	return TRUE
