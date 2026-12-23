// 简单生物的近战在 attack_animal 内等待，既没有人形挥击状态，也不一定按普通点击间隔攻击。
/datum/z121_fight_foe
	var/animal_finished_at
	var/animal_interval
	var/animal_action

/datum/z121_ai_fight
	var/animal_windups = 0
	var/animal_steps = 0
	var/animal_outside = 0
	var/animal_windows = 0
	var/animal_spacing_steps = 0

/datum/z121_ai_fight/proc/animal_strike_started(datum/z121_fight_foe/entry)
	var/datum/intent/strike = entry.swing?.resolve()
	if(!strike)
		return
	if(entry.animal_action != strike.type || isnull(entry.animal_finished_at) || world.time > entry.animal_finished_at + 3 SECONDS)
		entry.animal_interval = null
	else
		entry.animal_interval = world.time - entry.animal_finished_at
	entry.animal_action = strike.type
	entry.animal_finished_at = null
	if(entry != primary_foe)
		return
	observe_new_attack()
	last_direct_swing = world.time
	if(strike.swingdelay > 0)
		animal_windups++
		schedule_extra_turn(urgent = TRUE)

// 原生先结束 swinging，再复核距离、受控和防守。记录结算时的距离，不能将返回 FALSE 一律当成躲开。
/datum/z121_ai_fight/proc/animal_strike_ended(datum/z121_fight_foe/entry, mob/living/simple_animal/attacker)
	var/datum/intent/strike = entry.swing?.resolve()
	if(!strike || attacker.swinging || attacker.a_intent != strike || entry.retired || !group_can_see(attacker) || attacker.incapacitated())
		return
	entry.animal_finished_at = world.time
	if(entry != primary_foe || is_searching())
		return
	if(get_dist(fighter, attacker) > strike.reach)
		animal_outside++
	// 首击结束即唤醒。见过同招的连续两次出手，才用上次两击间的实测空档估一次短反击。
	if(entry.animal_interval <= world.tick_lag || opening_time_left() || guard_reply_available())
		schedule_extra_turn(urgent = TRUE)
		return
	recovery_intent = WEAKREF(strike)
	enemy_opening_until = world.time + min(entry.animal_interval, 0.4 SECONDS)
	animal_windows++
	record_counter_window(melee_resolved = TRUE)

/datum/z121_ai_fight/proc/try_animal_defense(datum/z121_exchange_state/state)
	if(!isanimal(enemy) || !state.threatened || state.disabled)
		return FALSE
	var/datum/intent/strike = primary_foe.live_swing()
	if(!strike || releasing || moving || evading || fighter.is_swinging() || fighter.doing || world.time < special_recovery_until)
		return FALSE
	if(!attack_lane_clear(enemy.loc, fighter.loc, strike, enemy, fighter))
		return !recovering_stamina
	var/deadline = primary_foe.swing_ends - world.tick_lag
	var/turf/exit = step_out_of_strike(strike, deadline)
	if(!exit)
		// 无路可避时沿用原生招架或闪避。动物攻击不经过武器架反检查。
		return !recovering_stamina
	cancel_press()
	if(QDELETED(src) || !validate() || !primary_foe.live_swing())
		return TRUE
	move_requested = TRUE
	if(world.time >= movement_ready_at() && world.time <= deadline && move_one(exit, purpose = "避开兽击", urgent = TRUE) && !QDELETED(src) && fighter.loc == exit)
		animal_steps++
	return TRUE

// 用有全效招式的一格射程优势接敌，不因拿着长武器就认定能隔格攻击。
/datum/z121_ai_fight/proc/animal_spacing(base)
	if(recovering_stamina || is_searching() || targeting_disabled() || !fighter.a_intent)
		return base
	var/reach = visible_enemy_reach()
	if(!reach)
		return base
	var/datum/intent/option = spacing_attack_intent(reach)
	var/desired = reach + 1
	if(!option || option.reach < desired || protected_swing(option) || range_penalty(option, desired))
		return base
	if(!usable_attack_intent(option, fighter.get_active_held_item()) || !can_spend_stamina(next_attack_cost(option, option.masteritem), defense_reserve(0)))
		return base
	return max(base, desired)

/datum/z121_ai_fight/proc/try_animal_spacing(datum/z121_exchange_state/state)
	if(!isanimal(enemy) || state.disabled || state.opening || recovering_stamina || fighter.m_intent == MOVE_INTENT_RUN || !chase_available())
		return FALSE
	var/reach = visible_enemy_reach()
	if(!reach || state.distance != reach || !retreat_ready() || preferred_contact_distance() <= reach || world.time < movement_ready_at())
		return FALSE
	var/datum/intent/reply = spacing_attack_intent(reach)
	if(!reply || reply.reach <= reach)
		return FALSE
	var/turf/origin = fighter.loc
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!step || get_dist(enemy, step) <= reach || !tactical_step(origin, step) || !counter_lane_clear(step, enemy.loc, list(reply)))
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk < 12 && -risk > best_score)
			best_score = -risk
			best = step
	if(!best)
		return FALSE
	if(move_one(best, purpose = "保持长兵射程") && !QDELETED(src) && fighter.loc == best)
		animal_spacing_steps++
		return TRUE
	return step_consumed_turn(origin)

// 动物只有一件护具。持械命中按武器本身穿甲判定，徒手才用意图穿甲。
// 不调用会消耗耐久的 getarmor，也不按人形选区或假定的物种弱点加分。
/datum/z121_ai_fight/proc/animal_strike_weight(datum/intent/strike, list/aim, second = FALSE, datum/z121_npc_matchup/npc)
	var/obj/item/weapon = strike.masteritem
	var/kind = weapon ? strike.blade_class : strike.item_d_type
	var/pen = weapon ? weapon.armor_penetration : strike.penfactor
	var/rating = animal_armor_rating(kind)
	var/through = 1
	var/wear = rating > 0
	if(weapon && (weapon.damtype == STAMINA || !weapon.force_dynamic))
		through = 0
		wear = 0
	else if(weapon?.sharpness && weapon.max_blade_int && !(kind in ARMOR_DR_TYPES) && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
		through = 0
	else if(rating > 0)
		if(kind in ARMOR_DR_PIERCE_TYPES)
			through = 1 / (1 + 0.2 * rating)
		else if((kind in ARMOR_DR_TYPES) || pen < rating)
			through = 0
		else if(kind == "piercing")
			through = pen == rating ? PEN_PASSTHROUGH_PROJ_EQUAL : PEN_PASSTHROUGH_PROJ_MORE
		else
			through = PEN_PASSTHROUGH_MINIMUM + pen * PEN_PASSTHROUGH_RATIO
	var/ward = construct_policy == /mob/living/simple_animal/hostile/boss/lich
	var/protected_body = spell_direct_protected(enemy)
	var/weight = protected_body ? 0 : through
	if(npc)
		weight *= npc.animal_factor(weapon, weapon?.force_dynamic, ward)
		if(npc.immune || (weapon && !npc.animal_can_hit(weapon, weapon.force_dynamic)))
			wear = 0
		if(ward && weight)
			aim["npc_ward"] = TRUE
	aim[second ? "second_chance" : "first_chance"] = weight > 0 && !(npc && ward) ? 100 : 0
	aim["body_chance"] = aim["first_chance"] || aim["second_chance"]
	aim["armor_stops"] = !aim["body_chance"]
	aim[second ? "second_wear" : "first_wear"] = wear
	aim["wear_value"] = aim["first_wear"] + aim["second_wear"]
	aim["wear"] = 100 * aim["wear_value"]
	// 骸骨壁垒按白银来源加倍消耗，效果仅适用于穿过装备之后的那部分威胁。
	if(weight && ward && !npc)
		weight *= species_attack_factor(weapon, kind, null)
	var/value = (weight || wear * 0.1) * armor_feedback_weight(strike, null, pen, rating)
	if(targeting_disabled())
		aim["zone"] = z121_downed_undead(enemy) ? BODY_ZONE_PRECISE_SKULL : BODY_ZONE_CHEST
		value *= finisher_penalty(weapon, strike.type, aim["zone"])
	return value

/datum/z121_ai_fight/proc/animal_metrics()
	return list("目击前摇" = animal_windups, "主动规避步数" = animal_steps, "结算时已脱距" = animal_outside, "观察到反击空档" = animal_windows, "长兵控距" = animal_spacing_steps)
