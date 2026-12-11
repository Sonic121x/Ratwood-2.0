/datum/z121_ai_fight
	var/last_offhand_opening = 0

// opening 与 start_after 均从现在算起。分手冷却、共享冷却和前摇必须都能放进同一个窗口。
/datum/z121_ai_fight/proc/counter_plan(opening, reserve, swapping = FALSE, list/armor_by_type, start_after = 0, other_hand_ready = FALSE, grabbed = FALSE, require_contact = FALSE)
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
	var/guarding = fighter.has_status_effect(/datum/status_effect/buff/clash)
	if(guarding && !enemy.has_status_effect(/datum/status_effect/buff/clash))
		return
	if(swapping)
		var/obj/item/current = fighter.get_active_held_item()
		if(weapon?.wielded || current?.wielded || guarding || istype(weapon, /obj/item/rogueweapon/shield))
			return
		if(!grabbed && (!weapon || !current || istype(current, /obj/item/rogueweapon/shield)))
			return
	var/hand_ready_at = hand == 1 ? fighter.next_lmove : fighter.next_rmove
	var/start_delay = max(0, start_after, max(hand_ready_at, fighter.next_move, special_recovery_until) - world.time)
	if(fighter.next_click >= world.time)
		start_delay = max(start_delay, FLOOR(fighter.next_click - world.time, world.tick_lag) + world.tick_lag)
	if(start_delay >= opening)
		return
	if(!armor_by_type)
		armor_by_type = list()
	var/list/choice = list()
	var/list/intents = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/index = rank_attack_intents(intents, weapon, get_dist(fighter, enemy), FALSE, opening - start_delay, reserve, choice, other_hand_ready, armor_by_type, swapping, start_delay, require_contact)
	if(!index)
		return
	choice["index"] = index
	choice["start_delay"] = start_delay
	choice["score"] *= (opening - start_delay) / opening
	return choice

// 原生 swap_hand 在正常持械时可立即完成；双手握持禁止换手，架势中换手会触发 bad_guard。
/datum/z121_ai_fight/proc/try_offhand_counter(opening, reserve)
	if(!opening || last_offhand_opening == enemy_opening_until || releasing || fighter.is_swinging() || fighter.doing)
		return FALSE
	if(fighter.next_move > world.time || fighter.next_click >= world.time || special_recovery_until > world.time || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/list/armor_by_type = list()
	var/other_hand_ready = enemy_hand_may_answer()
	var/list/side_plan = counter_plan(opening, reserve, TRUE, armor_by_type, other_hand_ready = other_hand_ready)
	if(!side_plan || side_plan["start_delay"])
		return FALSE
	var/list/main_plan = counter_plan(opening, reserve, FALSE, armor_by_type, other_hand_ready = other_hand_ready)
	// 两手都有机会时，副手至少胜出一成才换手。
	if(main_plan && !main_plan["start_delay"] && side_plan["score"] <= main_plan["score"] * 1.10)
		return FALSE
	last_offhand_opening = enemy_opening_until
	return use_offhand_counter(side_plan["index"])

/datum/z121_ai_fight/proc/use_offhand_counter(index, grab_deadline)
	var/main_hand = fighter.active_hand_index
	var/other_hand = fighter.get_inactive_hand_index()
	var/obj/item/main_weapon = fighter.get_active_held_item()
	var/obj/item/side_weapon = fighter.get_inactive_held_item()
	var/datum/intent/candidate = fighter.possible_offhand_intents[index]
	var/chosen_type = candidate.type
	var/main_index = main_hand == 1 ? fighter.l_index : fighter.r_index
	var/main_unarmed_index = main_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/side_index = other_hand == 1 ? fighter.l_index : fighter.r_index
	var/side_unarmed_index = other_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/previous_offhand_active = fighter.oactive
	hands_changed = TRUE
	if(!fighter.swap_hand(other_hand))
		return !grab_deadline
	if(!validate())
		return TRUE
	// 换手会重建两个意图列表。重新取得新主手的招式再走普通攻击入口。
	candidate = length(fighter.possible_a_intents) >= index ? fighter.possible_a_intents[index] : null
	var/attempted = FALSE
	if(fighter.active_hand_index == other_hand && fighter.get_active_held_item() == side_weapon && candidate?.type == chosen_type)
		if(candidate != fighter.a_intent)
			fighter.rog_intent_change(index)
		attempted = perform_offhand_counter(candidate, side_weapon, grab_deadline)
	if(!validate())
		return TRUE
	if(pressed_intent)
		cancel_press()
	// 原生连击有时已经自行换回；反击途中被缴械也能回到原手。
	var/obj/item/held = fighter.get_active_held_item()
	if(fighter.active_hand_index == other_hand && !held?.wielded && !fighter.has_status_effect(/datum/status_effect/buff/clash))
		fighter.swap_hand(main_hand)
	if(!validate() || fighter.active_hand_index != main_hand)
		return TRUE
	// update_a_intents 会在切换时把新主手的武器意图编号写入空手意图。
	if(fighter.get_active_held_item() == main_weapon && (main_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index) == main_index)
		if(main_hand == 1)
			fighter.l_ua_index = main_unarmed_index
		else
			fighter.r_ua_index = main_unarmed_index
	if(fighter.get_inactive_held_item() != side_weapon)
		return TRUE
	if(fighter.o_intent?.type == chosen_type && (other_hand == 1 ? fighter.l_index : fighter.r_index) == index)
		if(index != side_index && side_index <= length(fighter.possible_offhand_intents))
			fighter.rog_intent_change(side_index, TRUE)
		if(other_hand == 1 && fighter.l_ua_index == index)
			fighter.l_ua_index = side_unarmed_index
		else if(other_hand == 2 && fighter.r_ua_index == index)
			fighter.r_ua_index = side_unarmed_index
	if(fighter.oactive != previous_offhand_active)
		fighter.oactive = previous_offhand_active
		fighter.hud_used?.action_intent?.switch_intent(fighter.r_index, fighter.l_index, fighter.oactive)
	return !grab_deadline || attempted

/datum/z121_ai_fight/proc/perform_offhand_counter(datum/intent/intent, obj/item/weapon, grab_deadline)
	var/list/aim = list()
	var/opening = opening_time_left()
	if(isnull(score_attack_modes(intent, get_dist(fighter, enemy), attack_windup(intent), opening, defense_reserve(opening), normal_attack_modes(), list(), aim, enemy_hand_may_answer())))
		return
	while(validate() && !evading && !react_to_warnings())
		if(!fighter.cmode || fighter.get_active_held_item() != weapon || QDELETED(intent) || fighter.a_intent != intent || fighter.incapacitated() || fighter.restrained() || fighter.check_arm_grabbed(fighter.active_hand_index))
			return
		if(world.time < special_recovery_until || !hand_ready() || !can_afford_attack(pressed_intent ? fighter.rmb_intent?.type : aim["mode"]))
			return
		var/remaining = intent.swingdelay_type ? intent.swingdelay : 0
		if(pressed_intent)
			if(pressed_intent != intent || !player.charging)
				return
			remaining += max(0, intent.get_chargetime() - (world.time - player.charge_start_time))
		else
			remaining = attack_windup(intent)
		var/time_left = grab_deadline ? grab_deadline - world.time : opening_time_left()
		if(grab_deadline ? (fighter.pulledby != enemy || grab_threatens_breathing()) : enemy_opening_until != last_offhand_opening)
			return
		if(remaining >= time_left)
			return
		if(enemy_hand_may_answer() && !quick_reply_fits(intent, aim["mode"], remaining, opening_time_left()))
			return
		if(get_dist(fighter, enemy) > intent.reach || !fighter.CanReach(enemy, weapon))
			if(grab_deadline || enemy.atkswinging || enemy.is_swinging() || enemy_hand_may_answer() || !follow_charged_attack(world.time + time_left))
				return
		else
			attack(aim["zone"], aim["mode"], aim["strong_reply"])
		if(QDELETED(src) || !pressed_intent)
			return TRUE
		sleep(min(SSfastprocess.wait, max(world.tick_lag, time_left)))
		if(!pressed_intent) // 预警或手动接管已经取消了这次蓄力。
			return
