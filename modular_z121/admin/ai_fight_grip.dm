/datum/z121_ai_fight
	var/obj/item/rogueweapon/gripped_weapon
	var/datum/alt_grip/gripped_mode
	var/gripped_hand

// 比较握法时只读招式定义。在原生握持入口真正切换一次，避免试算重建双手意图或打断蓄力。
/datum/z121_ai_fight/proc/grip_score(list/intents, power, protection, unlocks_special)
	var/best_attack = 0
	for(var/datum/intent/candidate as anything in intents)
		if(!ispath(candidate, /datum/intent) || initial(candidate.no_attack) || initial(candidate.tranged) || initial(candidate.tshield))
			continue
		var/delay = estimate_attack_clickcd(initial(candidate.clickcd), fighter.rmb_intent?.type) + initial(candidate.chargetime)
		if(initial(candidate.swingdelay_type))
			delay += initial(candidate.swingdelay)
		var/attack = power * initial(candidate.damfactor) * CLICK_CD_MELEE / max(CLICK_CD_FAST, delay)
		if(get_dist(fighter, enemy) > 1 && initial(candidate.reach) > 1)
			attack *= 1.25
		best_attack = max(best_attack, attack)
	if(!best_attack)
		return 0
	return best_attack + protection + (unlocks_special ? power * 0.25 : 0)

/datum/z121_ai_fight/proc/prepare_starting_grip()
	var/obj/item/active = fighter.get_active_held_item()
	var/obj/item/inactive = fighter.get_inactive_held_item()
	if((active && inactive) || fighter.get_num_arms() < 2 || fighter.incapacitated() || fighter.restrained() || fighter.doing || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return
	var/obj/item/rogueweapon/weapon = active || inactive
	if(!istype(weapon) || istype(weapon, /obj/item/rogueweapon/shield) || weapon.obj_broken || !weapon.force || (weapon.item_flags & (ABSTRACT|NOBLUDGEON)))
		return
	// 管理员自己备好的双手、半剑、反握等均沿用。只为仍以常规单手持握的武器选择新握法。
	if(weapon.wielded || weapon.altgripped || weapon.twohands_required || fighter.check_arm_grabbed(fighter.active_hand_index) || fighter.check_arm_grabbed(fighter.get_inactive_hand_index()))
		return
	var/datum/special_intent/special = weapon.special
	var/skill = special?.custom_skill || weapon.associated_skill
	var/unlocks_special = special?.requires_wielding && (/datum/rmb_intent/strong in fighter.possible_rmb_intents) && (!skill || fighter.get_skill_level(skill) >= SKILL_LEVEL_JOURNEYMAN)
	var/best_score = grip_score(weapon.possible_item_intents, weapon.force, weapon.wdefense, FALSE)
	var/chosen = FALSE
	var/direction = 0
	var/datum/alt_grip/chosen_mode
	var/wield_score = grip_score(weapon.gripped_intents, weapon.force_wielded || weapon.force, weapon.wdefense + weapon.wdefense_wbonus, unlocks_special)
	if(wield_score > best_score)
		best_score = wield_score
		chosen = TRUE
	// 滚轮的两个方向各只考虑一次原生切换能到达的第一个合法握法。
	for(var/step_dir in list(1, -1))
		var/count = length(weapon.alt_grips)
		for(var/offset in 1 to count)
			var/index = step_dir == 1 ? offset : count - offset + 1
			var/datum/alt_grip/mode = weapon.get_altgrip_state(index)
			if(!mode?.usable_by(weapon, fighter))
				continue
			if(mode.is_two_handed(weapon))
				var/list/overrides = mode.get_var_overrides(weapon)
				var/power = weapon.get_altgrip_value(overrides, "force_wielded", weapon.force_wielded)
				var/protection = weapon.get_altgrip_defense(mode, overrides) + weapon.get_altgrip_value(overrides, "wdefense_wbonus", weapon.wdefense_wbonus)
				var/list/moves = mode.get_grip_intents(weapon)
				var/score = grip_score(length(moves) ? moves : weapon.possible_item_intents, power, protection, unlocks_special)
				if(score > best_score)
					best_score = score
					chosen = TRUE
					direction = step_dir
					chosen_mode = mode
			break
	if(!chosen)
		return
	if(!active)
		hands_changed = TRUE
		if(!fighter.swap_hand() || !validate())
			return
	if(fighter.get_active_held_item() != weapon || !weapon.can_wield_two_handed(fighter))
		return
	hands_changed = TRUE
	gripped_weapon = weapon
	gripped_hand = fighter.active_hand_index
	gripped_mode = chosen_mode
	RegisterSignal(weapon, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING), PROC_REF(forget_starting_grip))
	if(direction)
		weapon.cycle_altgrip(fighter, direction)
	else
		weapon.wield(fighter)
	if(!QDELETED(src) && gripped_weapon == weapon)
		if(weapon.wielded)
			// 个别长剑会在原生切换时按角色特性刷新握法列表，保存实际选中的模式。
			gripped_mode = weapon.current_alt_grip
		else
			forget_starting_grip()

/datum/z121_ai_fight/proc/forget_starting_grip()
	SIGNAL_HANDLER
	if(gripped_weapon)
		UnregisterSignal(gripped_weapon, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING))
	gripped_weapon = null
	gripped_mode = null

/datum/z121_ai_fight/proc/restore_starting_grip()
	var/obj/item/rogueweapon/weapon = gripped_weapon
	var/datum/alt_grip/mode = gripped_mode
	forget_starting_grip()
	if(!QDELETED(weapon) && fighter.get_item_for_held_index(gripped_hand) == weapon && weapon.wielded && weapon.current_alt_grip == mode)
		weapon.ungrip(fighter, FALSE)
