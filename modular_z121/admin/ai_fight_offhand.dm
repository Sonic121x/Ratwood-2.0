/datum/z121_ai_fight
	var/datum/z121_counter_window/last_offhand_opening

// rog_intent_change 会停止当前攻击，必须在按键前落实第二击。实际追加与自动换手仍由原生处理。
/datum/z121_ai_fight/proc/apply_paired_intent(list/plan, datum/intent/first)
	var/datum/intent/second = plan["paired"]
	if(!second || second == fighter.o_intent)
		return TRUE
	if(pressed_intent || releasing || !validate() || evading || warned_turfs[fighter.loc] || fighter.a_intent != first || QDELETED(second))
		return FALSE
	var/index = fighter.possible_offhand_intents.Find(second)
	if(!index)
		return FALSE
	var/impact = attack_windup(first)
	var/datum/intent/current = planned_paired_intent(first.masteritem, FALSE, impact)
	if(!current || (current != second && !has_swing_delay(current)) || current.masteritem != second.masteritem || !pair_fits(first, second, FALSE, impact))
		return FALSE
	hands_changed = TRUE
	fighter.rog_intent_change(index, TRUE)
	return validate() && !evading && !warned_turfs[fighter.loc] && fighter.o_intent == second && fighter.a_intent == first && fighter.used_intent == first

// 主动换手与一次性副手反击分开。没有双持特质也可以操作另一只手，额外攻击完全由原生判断。
/datum/z121_ai_fight/proc/pressure_hand_ready(obj/item/rogueweapon/shield/side_shield, start_after = 0)
	if(pressed_intent || releasing || fighter.doing || fighter.is_swinging() || !fighter.cmode || fighter.pulledby || fighter.restrained() || fighter.incapacitated() || fighter.notransform)
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	var/hand = fighter.get_inactive_hand_index()
	if(counter_hand_ready_at(hand) > world.time + start_after || !usable_melee_index(hand) || !usable_melee_index(fighter.active_hand_index))
		return FALSE
	if(HAS_TRAIT(fighter, TRAIT_PACIFISM) || HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || HAS_TRAIT(fighter, TRAIT_WEAPONLESS))
		return FALSE
	for(var/obj/item/weapon as anything in list(fighter.get_active_held_item(), fighter.get_inactive_held_item()))
		if(!weapon || weapon.wielded || (istype(weapon, /obj/item/rogueweapon/shield) && weapon != side_shield))
			return FALSE
		if(HAS_TRAIT(fighter, TRAIT_GNARLYDIGITS) && !istype(weapon, /obj/item/rogueweapon/werewolf_claw) && !istype(weapon, /obj/item/rogueweapon/surgery/cautery/branding))
			return FALSE
	return TRUE

// 撤步后移动冷却不影响另一手出招。这里只核对当前格能否抢到一击，仍交由正常选招和原生点击执行。
/datum/z121_ai_fight/proc/immediate_offhand_reply(reserve)
	if(dummy_level && !dummy_level.attack_ready())
		return FALSE
	var/obj/item/weapon = fighter.get_inactive_held_item()
	if(!weapon || weapon.obj_broken || weapon.wielded)
		return FALSE
	var/distance = get_dist(fighter, enemy)
	if(istype(weapon, /obj/item/rogueweapon/shield))
		if(distance > 1 || !shield_strike_ready())
			return FALSE
	else if(!pressure_hand_ready())
		return FALSE
	return !!footwork_reply_intent(reserve, offhand = TRUE)

/datum/z121_ai_fight/proc/perform_pressure_switch(list/plan)
	if(!validate() || evading || react_to_warnings() || !pressure_hand_ready() || (opening_time_left() && !counter_window?.pursuing && (!pursuit_time_left() || pending_counter())) || guard_stops_preparation())
		return
	var/hand = fighter.get_inactive_hand_index()
	var/obj/item/weapon = fighter.get_inactive_held_item()
	var/obj/item/other = fighter.get_active_held_item()
	var/datum/intent/selected = plan["intent"]
	var/selected_type = selected?.type
	var/datum/intent/paired = plan["paired"]
	var/paired_type = paired?.type
	var/index = plan["index"]
	if(weapon != (selected ? selected.masteritem : plan["weapon"]))
		return
	// swap_hand 会重建意图列表。只在换手成功后重取同一武器的候选，不沿用旧意图实例。
	hands_changed = TRUE
	var/revision = vision_revision
	if(!fighter.swap_hand(hand))
		reject_attack("换手失败", plan)
		return
	if(!validate() || revision != vision_revision || evading || react_to_warnings())
		return
	if(fighter.active_hand_index != hand || fighter.get_active_held_item() != weapon || fighter.get_inactive_held_item() != other || !usable_melee_index(hand) || !hand_ready())
		return
	if(!fighter.cmode || fighter.doing || fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.pulledby || fighter.has_status_effect(/datum/status_effect/buff/clash) || guard_stops_preparation())
		return
	var/reserve = defense_reserve(0)
	if(plan["special"])
		var/list/rechecked = weapon_special_plans(reserve, 0)
		if(!length(rechecked))
			return
		// 换手重建意图后，战技还得胜过新主手当前可安全打出的普攻。
		rechecked += rank_attack_intents(fighter.possible_a_intents, weapon, get_dist(fighter, enemy), enemy_attack_pending(), 0, reserve, FALSE, turn_ratings(), require_contact = TRUE)
		var/list/cast = choose_safe_attack(rechecked, preview = TRUE)
		if(cast?["special"] != plan["special"] || cast["weapon"] != weapon)
			return
		switched_cast = TRUE
		if(!try_weapon_special(reserve, 0, cast))
			reject_attack("战技未发动", cast)
		if(!QDELETED(src))
			switched_cast = FALSE
		return
	var/datum/intent/current = length(fighter.possible_a_intents) >= index ? fighter.possible_a_intents[index] : null
	if(!current || current.type != selected_type || !usable_attack_intent(current, weapon))
		return
	var/distance = get_dist(fighter, enemy)
	if(distance > current.reach || (distance && !attack_lane_clear(fighter.loc, enemy.loc, current)) || !strike_coverage(current, attack_windup(current)))
		return
	var/list/options = score_attack_modes(current, distance, attack_windup(current), 0, reserve, normal_attack_modes(), list(), FALSE)
	for(var/list/option as anything in options)
		var/datum/intent/follow = option["paired"]
		if(option["mode"] != plan["mode"] || follow?.type != paired_type)
			continue
		option["intent"] = current
		option["index"] = index
		option["switch_hand"] = TRUE
		if(!apply_attack_intent(option))
			reject_attack("意图失效", option)
			return
		if(validate() && !evading && !react_to_warnings() && fighter.CanReach(enemy, weapon) && can_afford_attack(option["mode"]))
			attack(option["zone"], option["mode"], option["strong_reply"], option)
		return

// opening 与 start_after 均从现在算起。分手冷却、共享冷却和前摇必须都能放进同一个窗口。
/datum/z121_ai_fight/proc/counter_plans(opening, reserve, swapping = FALSE, list/armor_by_type, start_after = 0, other_hand_ready = FALSE, grabbed = FALSE, require_contact = FALSE, feint_setup = FALSE, turf/position, lowering_shield = FALSE, allow_shield_strike = FALSE)
	if(!opening || fighter.doing || releasing || fighter.is_swinging() || fighter.incapacitated() || fighter.restrained() || fighter.notransform || HAS_TRAIT(fighter, TRAIT_PACIFISM))
		return
	var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
	var/obj/item/weapon = fighter.get_item_for_held_index(hand)
	if(weapon?.obj_broken || !fighter.has_hand_for_held_index(hand, !!weapon) || fighter.check_arm_grabbed(hand))
		return
	if(weapon && HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS))
		return
	if(istype(weapon, /obj/item/rogueweapon))
		if(HAS_TRAIT(fighter, TRAIT_WEAPONLESS))
			return
		if(HAS_TRAIT(fighter, TRAIT_GNARLYDIGITS) && !istype(weapon, /obj/item/rogueweapon/werewolf_claw) && !istype(weapon, /obj/item/rogueweapon/surgery/cautery/branding))
			return
	if(fighter.has_status_effect(/datum/status_effect/buff/clash))
		return
	if(swapping)
		var/obj/item/current = fighter.get_active_held_item()
		if(istype(weapon, /obj/item/rogueweapon/shield))
			if(allow_shield_strike && !other_hand_ready)
				return shield_strike_plans(get_dist(position || fighter, enemy), reserve, armor_by_type, FALSE, opening, start_after, position, feint_setup)
			return
		if(weapon?.wielded || current?.wielded)
			return
		if(!grabbed && (!weapon || !current || (!lowering_shield && istype(current, /obj/item/rogueweapon/shield))))
			return
	var/start_delay = max(start_after, counter_hand_ready_at(hand) - world.time)
	if(start_delay >= opening)
		return
	if(!armor_by_type)
		armor_by_type = list()
	var/list/intents = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/list/choices = rank_attack_intents(intents, weapon, get_dist(position || fighter, enemy), FALSE, opening - start_delay, reserve, other_hand_ready, armor_by_type, swapping, start_delay, require_contact, feint_setup, position)
	for(var/list/choice as anything in choices)
		choice["offhand"] = swapping
		choice["start_delay"] = start_delay
		choice["score"] *= (opening - start_delay) / opening
	return choices

// 此入口只比较反击。窗口外的盾击单独参选，换手留到获选后。
/datum/z121_ai_fight/proc/offhand_counter_plans(opening, reserve, other_hand_ready, list/ratings)
	if(!opening || !counter_window || last_offhand_opening == counter_window || releasing || fighter.is_swinging() || fighter.doing)
		return
	var/hand_ready_at = fighter.active_hand_index == 1 ? fighter.next_rmove : fighter.next_lmove
	if(world.time < max(hand_ready_at, fighter.next_move, special_recovery_until) || fighter.next_click >= world.time)
		return
	return counter_plans(opening, reserve, TRUE, ratings, other_hand_ready = other_hand_ready, require_contact = TRUE, allow_shield_strike = TRUE)


/datum/z121_ai_fight/proc/use_offhand_counter(index, grab_deadline, allow_wear = FALSE, list/fallback_plan)
	if(!pilot_can_act() || guard_stops_preparation() || recovering_from_clash())
		return FALSE
	var/main_hand = fighter.active_hand_index
	var/other_hand = fighter.get_inactive_hand_index()
	var/obj/item/main_weapon = fighter.get_active_held_item()
	var/obj/item/side_weapon = fighter.get_inactive_held_item()
	if(!index || index > length(fighter.possible_offhand_intents) || (fallback_plan && fallback_plan["intent"] != fighter.possible_offhand_intents[index]))
		if(fallback_plan)
			reject_attack("意图失效", fallback_plan)
		return FALSE
	var/datum/intent/candidate = fighter.possible_offhand_intents[index]
	var/chosen_type = candidate.type
	var/main_unarmed_index = main_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/side_index = other_hand == 1 ? fighter.l_index : fighter.r_index
	var/side_unarmed_index = other_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/previous_offhand_active = fighter.oactive
	var/revision = vision_revision
	hands_changed = TRUE
	if(!fighter.swap_hand(other_hand))
		if(fallback_plan)
			reject_attack("换手失败", fallback_plan)
		return !grab_deadline
	if(!session_valid())
		return TRUE
	// 换手会重建两个意图列表。重新取得新主手的招式再走普通攻击入口。
	candidate = length(fighter.possible_a_intents) >= index ? fighter.possible_a_intents[index] : null
	var/attempted = FALSE
	if(revision == vision_revision && validate() && !guard_stops_preparation() && fighter.active_hand_index == other_hand && fighter.get_active_held_item() == side_weapon && candidate?.type == chosen_type)
		if(candidate != fighter.a_intent)
			fighter.rog_intent_change(index)
		if(!pilot_can_act())
			return TRUE
		offhand_reply_active = TRUE
		attempted = perform_offhand_counter(candidate, side_weapon, grab_deadline, allow_wear, fallback_plan)
		offhand_reply_active = FALSE
	// 反击失效后仍可收回临时副手。手动接管、换身时不能再改动装备。
	if(!session_valid())
		return TRUE
	if(pressed_intent)
		cancel_press()
	// 原生连击有时已经自行换回；反击途中被缴械也能回到原手。
	var/obj/item/held = fighter.get_active_held_item()
	if(fallback_plan?["shield_strike"] && (QDELETED(main_weapon) || fighter.get_item_for_held_index(main_hand) != main_weapon || (held && held != side_weapon)))
		return TRUE
	if(fighter.active_hand_index == other_hand && !held?.wielded && !fighter.has_status_effect(/datum/status_effect/buff/clash))
		fighter.swap_hand(main_hand)
	if(!session_valid() || fighter.active_hand_index != main_hand)
		return TRUE
	// update_a_intents 会把当前武器意图写入空手意图。追加击可能已替换了原来的慢招。
	if(fighter.get_active_held_item() == main_weapon && (main_hand == 1 ? fighter.l_ua_index == fighter.l_index : fighter.r_ua_index == fighter.r_index))
		if(main_hand == 1)
			fighter.l_ua_index = main_unarmed_index
		else
			fighter.r_ua_index = main_unarmed_index
	if(fighter.get_inactive_held_item() != side_weapon)
		return TRUE
	if(fighter.o_intent?.type == chosen_type && (other_hand == 1 ? fighter.l_index : fighter.r_index) == index)
		if(index != side_index && side_index <= length(fighter.possible_offhand_intents))
			fighter.rog_intent_change(side_index, TRUE)
			if(!pilot_can_act())
				return TRUE
		if(other_hand == 1 && fighter.l_ua_index == index)
			fighter.l_ua_index = side_unarmed_index
		else if(other_hand == 2 && fighter.r_ua_index == index)
			fighter.r_ua_index = side_unarmed_index
	if(fighter.oactive != previous_offhand_active)
		fighter.oactive = previous_offhand_active
		fighter.hud_used?.action_intent?.switch_intent(fighter.r_index, fighter.l_index, fighter.oactive)
	return !grab_deadline || attempted

/datum/z121_ai_fight/proc/perform_offhand_counter(datum/intent/intent, obj/item/weapon, grab_deadline, allow_wear, list/fallback_plan)
	if(rest_control_plan && fallback_plan == rest_control_plan)
		return perform_rest_control(fallback_plan, intent)
	if(rest_reply_active && !isnull(fallback_plan?["rest_budget"]))
		return submit_rest_strike(fallback_plan, intent)
	var/revision = vision_revision
	var/shield_strike = fallback_plan?["shield_strike"]
	var/ordinary_bash = shield_strike && !fallback_plan["shield_counter"]
	var/opening = ordinary_bash ? 0 : opening_time_left()
	if(!ordinary_bash && !grab_deadline && (!opening || !last_offhand_opening || last_offhand_opening != counter_window))
		return
	var/list/modes = score_attack_modes(intent, get_dist(fighter, enemy), attack_windup(intent), opening, defense_reserve(opening), normal_attack_modes(), list(), enemy_hand_may_answer(), position = grab_deadline ? null : fighter.loc)
	// 换手后允许改选稳定直伤。其余只接受预选时已有的收益，避免绊足失效后仍按同一招磨甲。
	var/list/aim
	if(shield_strike)
		// 换手已重建意图。按这次选择的姿态重新核对护位、落点和耐力，不把失效的控制变成盲目磨甲。
		if(!usable_attack_intent(intent, weapon) || fighter.used_intent != intent)
			return
		var/list/strikes = list()
		for(var/list/option as anything in modes)
			if(option["mode"] != fallback_plan["mode"])
				continue
			option["intent"] = intent
			if(shield_strike_fits(option, fighter.loc, 0))
				strikes += list(option)
		// 同一姿态可能有稳定落点和低概率头部弱点，换手后的选择也要通过同一收益门槛。
		if(length(strikes))
			aim = length(strikes) == 1 ? strikes[1] : pressure_choice(strikes)
	else if(grab_deadline)
		aim = pressure_choice(modes)
	else
		var/list/options = list()
		var/list/wear = list()
		for(var/list/option as anything in modes)
			if(counter_strike_reliable(option))
				options += list(option)
			else if(counter_backup(option) && ((fallback_plan?["weak_point"] && option["weak_point"]) || (fallback_plan?["hobble_value"] > 0 && option["hobble_value"] > 0)))
				options += list(option)
			else if(allow_wear && option["quick_wear"] && !enemy_attack_pending())
				wear += list(option)
		aim = length(options) ? counter_choice(options, preview = TRUE) : pressure_choice(wear)
	if(!aim)
		return
	aim["intent"] = intent
	aim["offhand"] = TRUE
	if(!apply_paired_intent(aim, intent))
		reject_attack("意图失效", aim)
		return
	while(revision == vision_revision && validate() && !evading && !react_to_warnings() && !guard_stops_preparation())
		if(!fighter.cmode || fighter.get_active_held_item() != weapon || QDELETED(intent) || fighter.a_intent != intent || fighter.incapacitated() || fighter.restrained() || fighter.check_arm_grabbed(fighter.active_hand_index))
			return
		if(world.time < special_recovery_until || !hand_ready() || !can_afford_attack(pressed_intent ? fighter.rmb_intent?.type : aim["mode"]))
			return
		var/remaining = intent.swingdelay_type ? intent.swingdelay : 0
		if(pressed_intent)
			if(pressed_intent != intent || !is_charging())
				return
			remaining += max(0, intent.get_chargetime() - (world.time - charge_started_at()))
		else
			remaining = attack_windup(intent)
		var/time_left = grab_deadline ? grab_deadline - world.time : (ordinary_bash ? INFINITY : opening_time_left())
		if(!ordinary_bash && (grab_deadline ? (fighter.pulledby != enemy || grab_threatens_breathing()) : counter_window != last_offhand_opening))
			return
		if(shield_strike)
			var/obj/item/partner = fallback_plan["shield_partner"]
			if(!shield_attack_safe(weapon, remaining) || QDELETED(partner) || fighter.get_inactive_held_item() != partner || !usable_melee_index(fighter.get_inactive_hand_index()))
				return
			if(pressed_intent && istype(intent, /datum/intent/mace/smash/shield) && !shield_push_useful(fighter.loc, fighter.o_intent))
				return
		if(remaining >= time_left)
			return
		if(enemy_hand_may_answer() && !quick_reply_fits(intent, aim["mode"], remaining, opening_time_left()))
			return
		var/distance = get_dist(fighter, enemy)
		var/correcting = !grab_deadline && pressed_intent && distance <= intent.reach && range_penalty(intent, distance)
		if(correcting || distance > intent.reach || !fighter.CanReach(enemy, weapon))
			if(shield_strike || grab_deadline || enemy_attack_pending() || enemy_hand_may_answer() || !follow_charged_attack(world.time + time_left, correcting))
				if(correcting)
					recap_range_cancels++
				return
		else
			if(!grab_deadline && (strike_coverage(intent, remaining, position = fighter.loc) != 1 || (aim["quick_wear"] && enemy_attack_pending())))
				return
			attack(aim["zone"], aim["mode"], aim["strong_reply"], aim)
		if(QDELETED(src) || !pressed_intent)
			return TRUE
		sleep(min(SSfastprocess.wait, max(world.tick_lag, time_left)))
		if(!pressed_intent) // 预警或手动接管已经取消了这次蓄力。
			return

#include "ai_fight_shield_strikes.dm"
