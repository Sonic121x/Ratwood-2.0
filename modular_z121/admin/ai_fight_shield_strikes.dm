// 盾牌只作一次性副手出招。部位防护期间不能用持盾的手攻击，否则原生会自行收盾。
/datum/z121_ai_fight/proc/shield_strike_ready(start_after = 0)
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || !pressure_hand_ready(shield, start_after))
		return FALSE
	return shield_attack_safe(shield, 0)

// 定身未必能阻止敌人还手。慢招只利用已经观察到的收招、耗尽定身或实际硬控。
/datum/z121_ai_fight/proc/shield_attack_safe(obj/item/rogueweapon/shield/shield, remaining)
	if(QDELETED(shield) || shield.obj_broken || shield.wielded || weapon_before_shield || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	if(fighter.doing || fighter.notransform || !fighter.cmode)
		return FALSE
	if(fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.pulledby || fighter.pulling || recovering_stamina || evading || warned_turfs[fighter.loc] || enemy_attack_pending() || enemy_hand_may_answer())
		return FALSE
	if(!remaining)
		return TRUE
	var/safe = strong_reply_window()
	if(control_until > world.time && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE))
		safe = max(safe, control_until - world.time)
	return safe >= remaining + world.tick_lag

// 只为保留长兵优势或给自己争取回气距离而击退。推不出敌人射程、会撞上旁人或看不清落点时舍弃。
/datum/z121_ai_fight/proc/shield_push_useful(turf/origin, datum/intent/main)
	if(fighter.STASTR < 10 || !(enemy.mobility_flags & MOBILITY_STAND) || pursuit_time_left() || retreating_enemy())
		return FALSE
	var/reach = visible_enemy_reach()
	var/direction = get_dir(origin, enemy)
	if(!reach || !direction)
		return FALSE
	var/turf/landing = enemy.loc
	var/steps = clamp(fighter.STASTR - 10, 1, 4)
	for(var/index in 1 to steps)
		var/turf/tile = get_step(landing, direction)
		if(!tile || !sees(tile) || (locate(/mob/living) in tile))
			return FALSE
		if(!landing.Adjacent(tile, null, enemy) || landing.z121_rail_blocker(tile, enemy) || tile.is_blocked_turf(source_atom = enemy))
			break
		landing = tile
	var/separation = get_dist(origin, landing)
	return landing != enemy.loc && separation > reach && (fighter.stamina > fighter.max_stamina * 0.45 || (main && counter_lane_clear(origin, landing, list(main))))

// 盾击沿用正常的意图、护甲和手部冷却估值。重盾眩晕只降低属性，不按定身估算追击。
/datum/z121_ai_fight/proc/shield_strike_fits(list/plan, turf/origin, delay)
	var/datum/intent/intent = plan["intent"]
	if(QDELETED(intent) || QDELETED(intent.masteritem) || !istype(intent.masteritem, /obj/item/rogueweapon/shield))
		return FALSE
	if(plan["gap"] || plan["uncertain"] || plan["score"] <= 0 || plan["paired"])
		return FALSE
	if(istype(intent, /datum/intent/shield/bash))
		return !plan["windup"]
	if(!shield_attack_safe(intent.masteritem, delay + plan["windup"]))
		return FALSE
	if(istype(intent, /datum/intent/mace/smash/shield))
		var/datum/intent/main = fighter.get_active_held_item() == intent.masteritem ? fighter.o_intent : fighter.a_intent
		if(!shield_push_useful(origin, main))
			return FALSE
	else if(istype(intent, /datum/intent/effect/daze))
		var/datum/intent/effect/daze/daze = intent
		if(!ishuman(enemy) || !(plan["zone"] in daze.target_parts))
			return FALSE
		var/skill = intent.masteritem.associated_skill
		var/bonus = aim_accuracy_bonus(skill ? fighter.get_skill_level(skill) : SKILL_LEVEL_NONE, intent.masteritem, intent, FALSE, plan["mode"])
		var/chance = aim_hit_chance(plan["zone"], bonus, intent)
		// 大部位首次偏离后还有一次落回该部位的判定。
		chance += (100 - chance) * clamp(chance + fighter.STAPER - 10, 0, 100) / 100
		if(chance < 50)
			return FALSE
		// 同一面盾刚刚打中头部时不为重复减益牺牲一次快攻。
		for(var/datum/z121_melee_attempt/prior as anything in recent_attack_intents)
			if(prior.intent_type == intent.type && prior.result == "hit" && (prior.zone in daze.target_parts) && prior.weapon_ref?.resolve() == intent.masteritem && world.time < prior.started_at + 8 SECONDS)
				return FALSE
	else
		return FALSE
	plan["control_followup"] = TRUE
	return TRUE

/datum/z121_ai_fight/proc/shield_strike_plans(distance, reserve, list/ratings, threatened, opening = 0, start_after = 0, turf/position)
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || threatened || distance > 1)
		return
	var/delay = opening ? max(start_after, counter_hand_ready_at(fighter.get_inactive_hand_index()) - world.time) : 0
	if((opening && delay >= opening) || !shield_strike_ready(delay))
		return
	var/turf/origin = position || fighter.loc
	var/list/options = rank_attack_intents(fighter.possible_offhand_intents, shield, distance, FALSE, opening - delay, reserve, FALSE, ratings || list(), TRUE, delay, require_contact = TRUE, position = origin)
	var/list/result = list()
	for(var/list/plan as anything in options)
		if(!shield_strike_fits(plan, origin, delay))
			continue
		plan["offhand"] = TRUE
		plan["shield_strike"] = TRUE
		plan["shield_counter"] = !!opening
		plan["shield_partner"] = fighter.get_active_held_item()
		plan["start_delay"] = delay
		if(opening)
			plan["score"] *= (opening - delay) / opening
		result += list(plan)
	return result

/datum/z121_ai_fight/proc/use_shield_strike(list/plan)
	if(!validate() || evading || react_to_warnings() || !shield_strike_ready() || visible_enemy_guard(/datum/status_effect/buff/clash))
		return
	var/index = plan["index"]
	if(!index || index > length(fighter.possible_offhand_intents) || fighter.possible_offhand_intents[index] != plan["intent"] || fighter.get_active_held_item() != plan["shield_partner"])
		return
	if(plan["shield_counter"])
		if(!counter_window || counter_window == last_offhand_opening || !opening_time_left())
			return
		last_offhand_opening = counter_window
	use_offhand_counter(index, allow_wear = plan["quick_wear"], fallback_plan = plan)
