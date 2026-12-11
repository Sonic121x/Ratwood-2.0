/datum/z121_ai_fight
	var/last_offhand_opening = 0

// 两手都持有武器时，原手可用于检验另一手的占用限制。这里只比较招式，不改角色的意图。
/datum/z121_ai_fight/proc/counter_intent_index(list/intents, obj/item/weapon, time_left, reserve, swapping)
	var/best_index = 0
	var/best_time = time_left
	var/best_damage = 0
	var/list/modes = normal_attack_modes()
	var/other_hand_ready = enemy_hand_may_answer()
	for(var/index in 1 to length(intents))
		var/datum/intent/candidate = intents[index]
		if(!usable_attack_intent(candidate, weapon))
			continue
		var/windup = attack_windup(candidate)
		if(windup >= time_left || windup > best_time || (windup == best_time && candidate.damfactor <= best_damage))
			continue
		if(fighter.loc != enemy.loc && !attack_lane_clear(fighter.loc, enemy.loc, candidate))
			continue
		var/payable = FALSE
		for(var/mode in modes)
			if(other_hand_ready && !quick_reply_fits(candidate, mode, windup, time_left, swapping))
				continue
			if(can_spend_stamina(next_attack_cost(candidate, weapon, swapping, mode), reserve))
				payable = TRUE
				break
		if(!payable)
			continue
		best_index = index
		best_time = windup
		best_damage = candidate.damfactor
	return best_index

// 原生 swap_hand 在正常持械时可立即完成；双手握持禁止换手，架势中换手会触发 bad_guard。
/datum/z121_ai_fight/proc/try_offhand_counter(opening, reserve)
	if(!opening || last_offhand_opening == enemy_opening_until || releasing || fighter.is_swinging() || fighter.doing)
		return FALSE
	if(fighter.next_move > world.time || fighter.next_click >= world.time || special_recovery_until > world.time || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/main_hand = fighter.active_hand_index
	var/other_hand = fighter.get_inactive_hand_index()
	var/obj/item/main_weapon = fighter.get_active_held_item()
	var/obj/item/side_weapon = fighter.get_inactive_held_item()
	if(!main_weapon || !side_weapon || main_weapon.wielded || side_weapon.wielded || side_weapon.obj_broken || fighter.check_arm_grabbed(other_hand))
		return FALSE
	if(istype(main_weapon, /obj/item/rogueweapon/shield) || istype(side_weapon, /obj/item/rogueweapon/shield))
		return FALSE
	var/main_ready_at = main_hand == 1 ? fighter.next_lmove : fighter.next_rmove
	var/other_ready_at = other_hand == 1 ? fighter.next_lmove : fighter.next_rmove
	if(other_ready_at > world.time)
		return FALSE
	var/main_window = opening - max(0, main_ready_at - world.time)
	if(main_window > 0 && !main_weapon.obj_broken && !fighter.check_arm_grabbed(main_hand) && counter_intent_index(fighter.possible_a_intents, main_weapon, main_window, reserve, FALSE))
		return FALSE
	var/index = counter_intent_index(fighter.possible_offhand_intents, side_weapon, opening, reserve, TRUE)
	if(!index)
		return FALSE
	var/datum/intent/candidate = fighter.possible_offhand_intents[index]
	var/chosen_type = candidate.type
	var/main_index = main_hand == 1 ? fighter.l_index : fighter.r_index
	var/main_unarmed_index = main_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/side_index = other_hand == 1 ? fighter.l_index : fighter.r_index
	var/side_unarmed_index = other_hand == 1 ? fighter.l_ua_index : fighter.r_ua_index
	var/previous_offhand_active = fighter.oactive
	last_offhand_opening = enemy_opening_until
	hands_changed = TRUE
	if(!fighter.swap_hand(other_hand) || !validate())
		return TRUE
	// 换手会重建两个意图列表。重新取得新主手的招式再走普通攻击入口。
	candidate = length(fighter.possible_a_intents) >= index ? fighter.possible_a_intents[index] : null
	if(fighter.active_hand_index == other_hand && fighter.get_active_held_item() == side_weapon && candidate?.type == chosen_type)
		if(candidate != fighter.a_intent)
			fighter.rog_intent_change(index)
		perform_offhand_counter(candidate, side_weapon)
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
	return TRUE

/datum/z121_ai_fight/proc/perform_offhand_counter(datum/intent/intent, obj/item/weapon)
	var/list/aim = list()
	var/opening = opening_time_left()
	if(isnull(score_attack_modes(intent, get_dist(fighter, enemy), attack_windup(intent), opening, defense_reserve(opening), normal_attack_modes(), list(), aim, enemy_hand_may_answer())))
		return
	while(validate() && !evading && !react_to_warnings())
		if(!fighter.cmode || fighter.get_active_held_item() != weapon || QDELETED(intent) || fighter.a_intent != intent || fighter.incapacitated() || fighter.restrained() || fighter.check_arm_grabbed(fighter.active_hand_index))
			return
		if(world.time < special_recovery_until || !hand_ready() || !can_afford_attack(pressed_intent ? fighter.rmb_intent?.type : aim["mode"]) || get_dist(fighter, enemy) > intent.reach || !fighter.CanReach(enemy, weapon))
			return
		var/remaining = intent.swingdelay_type ? intent.swingdelay : 0
		if(pressed_intent)
			if(pressed_intent != intent || !player.charging)
				return
			remaining += max(0, intent.get_chargetime() - (world.time - player.charge_start_time))
		else
			remaining = attack_windup(intent)
		if(enemy_opening_until != last_offhand_opening || remaining >= opening_time_left())
			return
		if(enemy_hand_may_answer() && !quick_reply_fits(intent, aim["mode"], remaining, opening_time_left()))
			return
		attack(aim["zone"], aim["mode"])
		if(QDELETED(src) || !pressed_intent)
			return
		sleep(min(SSfastprocess.wait, max(world.tick_lag, opening_time_left())))
		if(!pressed_intent) // 预警或手动接管已经取消了这次蓄力。
			return
