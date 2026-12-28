// 盾牌只作一次性副手出招。部位防护期间不能用持盾的手攻击，否则原生会自行收盾。
/datum/z121_ai_fight/proc/shield_strike_ready(start_after = 0)
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || !pressure_hand_ready(shield, start_after))
		return FALSE
	return shield_attack_safe(shield, 0)

// 定身未必能阻止敌人还手。慢招只利用已经观察到的收招、耗尽定身或实际硬控。
/datum/z121_ai_fight/proc/shield_attack_safe(obj/item/rogueweapon/shield/shield, remaining, breakout = FALSE)
	if(QDELETED(shield) || shield.obj_broken || shield.wielded || weapon_before_shield || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	if(fighter.doing || fighter.notransform || !fighter.cmode)
		return FALSE
	if(fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.pulledby || fighter.pulling || (recovering_stamina && !breakout) || evading || warned_turfs[fighter.loc] || enemy_attack_pending() || enemy_hand_may_answer())
		return FALSE
	if(!remaining)
		return TRUE
	var/safe = strong_reply_window()
	if(control_until > world.time && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE))
		safe = max(safe, control_until - world.time)
	return safe >= remaining + world.tick_lag

// 普通盾击没有击退效果。只按本场亲自命中的猛砸避开重复击退冷却，不读取敌人隐藏状态。
/datum/z121_ai_fight/proc/rest_smash_landing(obj/item/rogueweapon/shield/shield, delay)
	if(fighter.STASTR < 10 || !shield_attack_safe(shield, delay, TRUE))
		return
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		if(attempt.recorded_enemy?.resolve() == enemy && attempt.result == "hit" && ispath(attempt.intent_type, /datum/intent/mace/smash) && world.time < attempt.started_at + 5 SECONDS)
			return
	return rest_push_landing(clamp(fighter.STASTR - 10, 1, 4))

// 只考虑已在手里的盾或空手。选定后才临时换手，副手结束时走原有的还原流程。
/datum/z121_ai_fight/proc/rest_hand_control(smash)
	if(known_enemy_guard())
		return
	var/obj/item/main = fighter.get_active_held_item()
	for(var/swapping in list(FALSE, TRUE))
		var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
		var/obj/item/weapon = fighter.get_item_for_held_index(hand)
		if(counter_hand_ready_at(hand) > world.time || !fighter.has_hand_for_held_index(hand, !!weapon) || fighter.check_arm_grabbed(hand) || dual_finisher_due(weapon, swapping))
			continue
		if(swapping && main?.wielded)
			continue
		if(smash)
			if(!istype(weapon, /obj/item/rogueweapon/shield) || (swapping && !pressure_hand_ready(weapon)))
				continue
		else if(weapon)
			continue
		var/list/choices = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
		var/mode = fighter.rmb_intent?.type
		if((mode in fighter.possible_rmb_intents) && (/datum/rmb_intent/feint in fighter.possible_rmb_intents))
			mode = /datum/rmb_intent/feint
		for(var/datum/intent/intent as anything in choices)
			if(smash ? (!istype(intent, /datum/intent/mace/smash/shield) || !usable_attack_intent(intent, weapon, swapping)) : intent.type != INTENT_DISARM)
				continue
			var/payment = next_attack_cost(intent, weapon, swapping, mode, per_payment = TRUE)
			var/delay = attack_windup(intent)
			if(fighter.max_stamina - fighter.stamina < payment + rest_control_budget(delay))
				continue
			var/turf/landing = smash ? rest_smash_landing(weapon, delay) : rest_push_landing(1)
			if(!landing)
				continue
			return list("intent" = intent, "index" = choices.Find(intent), "weapon" = weapon, "mode" = mode, "offhand" = swapping, "landing" = landing, "control_followup" = TRUE, "reason" = smash ? "盾牌猛砸突围" : "空手推搡突围")

// 仅允许这一次已选控制动用储备。最终释放和换手后的检查都按实际姿态重算，禁止双持追加。
/datum/z121_ai_fight/proc/rest_control_affordable(mode, preparing = FALSE)
	var/list/plan = rest_control_plan
	if(!plan || plan["kick"] || !rest_control_ready(plan, verify_route = !preparing) || !hand_ready() || known_enemy_guard())
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/intent = fighter.a_intent
	if(QDELETED(intent) || intent != plan["intent"] || fighter.used_intent != intent || weapon != plan["weapon"] || dual_finisher_due(weapon, FALSE))
		return FALSE
	if(pressed_intent && (pressed_intent != intent || fighter.rmb_intent?.type != plan["mode"]))
		return FALSE
	if((mode || fighter.rmb_intent?.type) != plan["mode"] || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!weapon) || fighter.check_arm_grabbed(fighter.active_hand_index))
		return FALSE
	var/delay = pressed_intent ? remaining_press_windup() : attack_windup(intent)
	if(!fighter.CanReach(enemy, weapon) || fighter.max_stamina - fighter.stamina < next_attack_cost(intent, weapon, mode = plan["mode"], per_payment = TRUE) + rest_control_budget(delay))
		return FALSE
	if(!weapon)
		return intent.type == INTENT_DISARM && rest_push_landing(1) == plan["landing"]
	if(!istype(weapon, /obj/item/rogueweapon/shield) || !istype(intent, /datum/intent/mace/smash/shield) || !usable_attack_intent(intent, weapon))
		return FALSE
	return rest_smash_landing(weapon, delay) == plan["landing"]

/datum/z121_ai_fight/proc/perform_rest_control(list/plan, datum/intent/intent)
	if(!plan || plan != rest_control_plan || QDELETED(intent))
		return FALSE
	// swap_hand 重建意图后，use_offhand_counter 已核对原类型和手位。
	plan["intent"] = intent
	var/deadline = world.time + attack_windup(intent) + 0.5 SECONDS
	while(world.time <= deadline && validate() && !react_to_warnings() && rest_control_affordable(plan["mode"], preparing = TRUE))
		attack(BODY_ZONE_CHEST, plan["mode"], plan = plan)
		if(QDELETED(src) || !pressed_intent)
			return TRUE
		sleep(world.tick_lag)
		if(QDELETED(src) || pressed_intent != intent)
			return TRUE
	if(!QDELETED(src) && pressed_intent == intent)
		cancel_press()
	return FALSE

// 换手会重建意图。看主武器现在能覆盖的落点，不把盾牌自身射程当作后招。
/datum/z121_ai_fight/proc/shield_followup_reaches(turf/origin, turf/landing, obj/item/partner)
	if(QDELETED(partner) || partner.obj_broken)
		return FALSE
	var/list/intents
	if(partner == fighter.get_active_held_item())
		intents = fighter.possible_a_intents
	else if(partner == fighter.get_inactive_held_item())
		intents = fighter.possible_offhand_intents
	else
		return FALSE
	for(var/datum/intent/intent as anything in intents)
		if(usable_attack_intent(intent, partner, swapping = partner == fighter.get_inactive_held_item(), check_cleave = FALSE) && !attack_windup(intent) && counter_lane_clear(origin, landing, list(intent)))
			return TRUE
	return FALSE

// 猛砸只按可见落点估算，不能把看不清的格子、其他角色或临时堵路当成压墙机会。
/datum/z121_ai_fight/proc/shield_push_useful(turf/origin, datum/intent/main, require_ward_exit = FALSE)
	if(require_ward_exit && (enemy.buckled || enemy.anchored || !known_star_ward(origin) || !known_star_ward(enemy.loc)))
		return FALSE
	if(fighter.STASTR < 10 || enemy.throwing || !(enemy.mobility_flags & MOBILITY_STAND) || pursuit_time_left() || retreating_enemy())
		return FALSE
	var/reach = visible_enemy_reach()
	var/direction = get_dir(origin, enemy)
	if(!reach || !direction)
		return FALSE
	var/turf/landing = enemy.loc
	var/pinned = FALSE
	var/steps = clamp(fighter.STASTR - 10, 1, 4)
	for(var/index in 1 to steps)
		var/turf/tile = get_step(landing, direction)
		if(!tile || !sees(tile) || (locate(/mob/living) in tile))
			return FALSE
		if(!landing.z121_walk_edge(enemy, tile))
			pinned = tile.density
			for(var/obj/obstacle in tile)
				if(obstacle.anchored && obstacle.density && obstacle.alpha && sees(obstacle))
					pinned = TRUE
					break
			if(!pinned)
				return FALSE
			break
		landing = tile
	var/separation = get_dist(origin, landing)
	if(require_ward_exit)
		return !known_star_ward(landing) && (separation > reach || shield_followup_reaches(origin, landing, main?.masteritem))
	if(shield_followup_reaches(origin, landing, main?.masteritem))
		return TRUE
	// 无法接招时，绝不帮长兵退回只有对方能打到的位置。
	if(separation <= reach)
		return FALSE
	return pinned || fighter.stamina > fighter.max_stamina * 0.45 || sustained_shield_pressure()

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

/datum/z121_ai_fight/proc/shield_strike_plans(distance, reserve, list/ratings, threatened, opening = 0, start_after = 0, turf/position, feint_setup = FALSE)
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || threatened || distance > 1)
		return
	var/delay = opening ? max(start_after, counter_hand_ready_at(fighter.get_inactive_hand_index()) - world.time) : 0
	if((opening && delay >= opening) || !shield_strike_ready(delay))
		return
	var/turf/origin = position || fighter.loc
	var/list/options = rank_attack_intents(fighter.possible_offhand_intents, shield, distance, FALSE, opening - delay, reserve, FALSE, ratings || list(), TRUE, delay, require_contact = TRUE, feint_setup = feint_setup, position = origin)
	var/list/result = list()
	for(var/list/plan as anything in options)
		if(feint_setup && !istype(plan["intent"], /datum/intent/shield/bash))
			continue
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
	if(!validate() || evading || react_to_warnings() || !shield_strike_ready() || guard_stops_preparation())
		return
	var/index = plan["index"]
	if(!index || index > length(fighter.possible_offhand_intents) || fighter.possible_offhand_intents[index] != plan["intent"] || fighter.get_active_held_item() != plan["shield_partner"])
		return
	if(plan["shield_counter"])
		if(!counter_window || counter_window == last_offhand_opening || !opening_time_left())
			return
		last_offhand_opening = counter_window
	use_offhand_counter(index, allow_wear = plan["quick_wear"], fallback_plan = plan)
