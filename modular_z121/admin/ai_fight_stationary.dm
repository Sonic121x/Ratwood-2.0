// 只观察对方实际停留的地格。主动走位、换握和攻击冷却均不构成对手移动的证据。
#define Z121_STILL_START (1.5 SECONDS)
#define Z121_STILL_FULL (3 SECONDS)

/datum/z121_ai_fight
	var/turf/stationary_tile
	var/stationary_since
	var/stationary_paused_at
	var/stationary_active = FALSE
	var/stationary_episodes = 0
	var/total_stationary_time = 0
	var/longest_stationary_time = 0
	var/stationary_shift_count = 0
	var/stationary_shift_ready = FALSE
	var/next_stationary_check = 0
	var/turf/stationary_cast_tile

/datum/z121_ai_fight/proc/stationary_target_mobile()
	return (enemy.mobility_flags & MOBILITY_MOVE) && (enemy.mobility_flags & MOBILITY_STAND) && !enemy.resting && !enemy.pulledby && !enemy.buckled && !enemy.throwing && !enemy.force_moving && !enemy.incapacitated() && !is_fatigue_pursuit()

/datum/z121_ai_fight/proc/stationary_duration()
	if(isnull(stationary_since))
		return 0
	return (isnull(stationary_paused_at) ? world.time : stationary_paused_at) - stationary_since

/datum/z121_ai_fight/proc/reset_stationary_target()
	if(!stationary_tile)
		return
	if(stationary_active)
		var/duration = stationary_duration()
		total_stationary_time += duration
		longest_stationary_time = max(longest_stationary_time, duration)
		dummy_record?.event("站桩结束", "本次交战范围内停留 [round(duration / (1 SECONDS), 0.01)] 秒")
		end_stationary_options()
	stationary_tile = null
	stationary_since = null
	stationary_paused_at = null
	stationary_active = FALSE
	stationary_shift_ready = FALSE
	next_stationary_check = 0
	stationary_cast_tile = null

// 直线战技可能够到普攻以外的第二、三格。这里只取图形的最远距离，选招时再验证方向、地格和通路。
/datum/z121_ai_fight/proc/stationary_special_reaches(distance)
	var/obj/item/rogueweapon/weapon = fighter.get_active_held_item()
	if(!istype(weapon) || weapon.obj_broken || !weapon.special)
		return FALSE
	var/datum/special_intent/special = weapon.special
	if(special.requires_wielding && !weapon.wielded)
		return FALSE
	if(special.use_clickloc)
		return distance <= special.range
	for(var/list/offset as anything in special.tile_coordinates)
		if(max(abs(offset[1]), abs(1 + offset[2])) >= distance)
			return TRUE
	return FALSE

// sample_contact 只在同层可见时调用。自己暂时撤出交战范围只暂停计时，不把远处等待算作站桩。
/datum/z121_ai_fight/proc/sample_stationary_target(distance, own_reach, their_reach)
	if(stationary_shift_ready && fighter.loc != parry_step_tile)
		stationary_shift_ready = FALSE
	if(stationary_tile && stationary_tile != enemy.loc)
		reset_stationary_target()
	if(!stationary_target_mobile())
		reset_stationary_target()
		return
	if((distance > max(own_reach, their_reach) && !stationary_special_reaches(distance)) || telegraph_path_blocked(fighter.loc, enemy.loc))
		if(stationary_tile && isnull(stationary_paused_at))
			stationary_paused_at = world.time
		return
	if(!stationary_tile)
		stationary_tile = enemy.loc
		stationary_since = world.time
	else if(!isnull(stationary_paused_at))
		stationary_since += world.time - stationary_paused_at
		stationary_paused_at = null
	if(!stationary_active && stationary_duration() >= Z121_STILL_START)
		stationary_active = TRUE
		stationary_episodes++
		dummy_record?.event("发现站桩", "持续 [round(stationary_duration() / (1 SECONDS), 0.01)] 秒，距离 [distance]")

// 返回对移动折价的减免比例，不能用来延长真实的定身、暴露或反击窗口。
/datum/z121_ai_fight/proc/stationary_pressure()
	if(!stationary_active || !isnull(stationary_paused_at) || stationary_tile != enemy?.loc)
		return 0
	var/progress = clamp((stationary_duration() - Z121_STILL_START) / (Z121_STILL_FULL - Z121_STILL_START), 0, 1)
	return 0.4 + 0.35 * progress

/datum/z121_ai_fight/proc/stationary_unanswered()
	return stationary_pressure() >= 0.75 && (isnull(last_incoming_at) || world.time >= last_incoming_at + Z121_STILL_FULL) && !enemy_attack_pending()

// 真正的破防、追击和来招均沿用原判断。普通收招仍有可能招架，可用范围技施压。
/datum/z121_ai_fight/proc/stationary_attack_window()
	return stationary_pressure() && !recovering_stamina && !evading && !warned_turfs[fighter.loc] && !enemy_attack_pending() && !enemy_hand_may_answer() && !pursuit_time_left() && !observed_opening_covers(0) && !guard_reply_available() && !own_feint_active() && !pursuit_marker(/datum/status_effect/debuff/riposted)

// 站桩修正波次覆盖率。普通出招、反击和收招风险复算都以本轮仍可用的招式为基准。
// 只够磨甲的战技不能挤掉可靠实伤；能接实伤的控制和有效范围攻击可以近分优先。
/datum/z121_ai_fight/proc/valuable_art(list/plan)
	if(!plan?["special"] || plan["utility"] || plan["uncertain"] || plan["rhythm_risk"] || plan["gap"] || plan["score"] <= 0)
		return FALSE
	return secure_strike(plan) || plan["area_value"] || (plan["control_followup"] && !plan["follow_wear_only"])

/datum/z121_ai_fight/proc/stationary_cast(list/plans, list/ordinary)
	if(construct_policy == /datum/species/construct/metal)
		plans = filter_head_gambles(plans)
	var/list/best
	var/peak = 0
	var/secure = FALSE
	for(var/list/plan as anything in plans)
		if(plan["score"] <= 0 || plan["uncertain"] || plan["rhythm_risk"] || plan["gap"])
			continue
		peak = max(peak, plan["score"])
		if(!plan["special"] && !plan["feint"] && secure_strike(plan))
			secure = TRUE
	for(var/list/option as anything in ordinary)
		if(option["gap"] || option["uncertain"] || option["rhythm_risk"])
			continue
		peak = max(peak, option["score"])
		if(secure_strike(option))
			secure = TRUE
	for(var/list/plan as anything in plans)
		if(!plan["stationary_special"] || plan["score"] <= 0 || plan["uncertain"] || plan["rhythm_risk"] || plan["gap"] || plan["score"] < peak * 0.9)
			continue
		if(secure && !valuable_art(plan))
			continue
		if(!best || plan["score"] > best["score"] || (plan["score"] == best["score"] && plan["stationary_coverage"] > best["stationary_coverage"]))
			best = plan
	return best

/datum/z121_ai_fight/proc/note_stationary_decision(list/choice, list/options)
	if(!stationary_pressure())
		return
	if(choice?["special"] && !choice["utility"])
		note_stationary_option(null)
		return
	for(var/list/option as anything in options)
		if(option["special"] && !option["utility"] && !option["start_delay"] && option["score"] > 0)
			note_stationary_option(null)
			break
	var/reason = current_special_skip()
	if(reason)
		note_stationary_option(reason)

// 只在手部尚未恢复且原格无法覆盖时预演。落地后重新选招，不把预览留到下一拍。
/datum/z121_ai_fight/proc/try_stationary_shift(reserve)
	if(!stationary_active || parry_step_used() || moving || world.time < movement_ready_at() || TICK_CHECK)
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN || fighter.is_swinging() || !chase_available() || !stationary_attack_window())
		return FALSE
	var/delay = counter_hand_ready_at(fighter.active_hand_index) - world.time
	if(delay < world.tick_lag)
		return FALSE
	var/obj/item/rogueweapon/weapon = fighter.get_active_held_item()
	if(!istype(weapon) || !weapon.special || istype(weapon.special, /datum/special_intent/polearm_backstep) || istype(weapon.special, /datum/special_intent/limbguard) || istype(weapon.special, /datum/special_intent/dagger_dash))
		return FALSE
	if(isnull(ready_special_cost(weapon.special, weapon, reserve, delay)))
		return FALSE
	var/turf/origin = fighter.loc
	// 下一步可能错过已经覆盖目标的战技时，保留原位到重新选招。只缓存位置，不缓存攻击方案。
	var/preserve_cast = delay <= SSfastprocess.wait && !rhythm_wake_at
	if(world.time < next_stationary_check)
		return preserve_cast && stationary_cast_tile == origin
	next_stationary_check = world.time + SSfastprocess.wait
	stationary_cast_tile = null
	var/turf/target = enemy.loc
	var/list/here = weapon_special_plans(reserve, 0, delay, counter_position = origin)
	var/list/local_cast = choose_safe_attack(here, preview = TRUE, position = origin)
	// 同轮只算一次原格的下一击。可用战技不足以胜过原地进攻时，不为其占用换角机会。
	var/has_melee = counter_lane_clear(origin, target, fighter.possible_a_intents)
	var/list/ordinary
	if(has_melee)
		ordinary = rank_attack_intents(fighter.possible_a_intents, weapon, get_dist(origin, target), FALSE, 0, reserve, FALSE, turn_ratings(), start_after = delay, require_contact = TRUE, position = origin)
	if(local_cast?["stationary_special"] && stationary_cast(list(local_cast), ordinary))
		stationary_cast_tile = origin
		return preserve_cast
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!engagement_step(origin, step, target, visible))
			continue
		if(has_melee && !counter_lane_clear(step, target, fighter.possible_a_intents))
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= 12)
			continue
		var/list/options = weapon_special_plans(reserve, 0, delay, counter_position = step)
		if(!length(options))
			continue
		var/list/choice = choose_safe_attack(options, preview = TRUE, position = step)
		if(!choice?["stationary_special"] || !stationary_cast(list(choice), ordinary))
			continue
		var/score = choice["score"] * (1 + choice["stationary_coverage"]) / (1 + risk / 12)
		if(get_dist(step, target) == preferred_contact_distance())
			score += abs(score) * 0.1
		if(score > best_score)
			best_score = score
			best = step
	if(!best)
		return FALSE
	if(!validate() || react_to_warnings() || fighter.loc != origin || enemy.loc != target || known_enemy_guard() || !stationary_attack_window())
		return TRUE
	if(!move_one(best, purpose = "站桩战技抢位") || QDELETED(src) || fighter.loc != best)
		return TRUE
	stationary_shift_count++
	path = null
	repath_at = 0
	next_footwork = world.time + SSfastprocess.wait
	if(validate() && enemy.loc == target && stationary_pressure())
		parry_step_tile = best
		parry_target_tile = target
		stationary_shift_ready = TRUE
	return TRUE

#undef Z121_STILL_START
#undef Z121_STILL_FULL
