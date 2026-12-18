#define Z121_GRIP_SINGLE 0
#define Z121_GRIP_DOUBLE -1

/datum/z121_ai_fight
	var/obj/item/rogueweapon/gripped_weapon
	var/gripped_hand
	/// 常规握法用单手/双手标记，特殊握法保存武器实际使用的 datum。
	var/original_grip
	var/last_applied_grip
	var/grip_distance
	var/grip_distance_since
	var/last_grip_sample
	var/next_grip_check = 0
	var/next_wield_check = 0

/datum/z121_ai_fight/proc/current_grip(obj/item/rogueweapon/weapon)
	return weapon.current_alt_grip || (weapon.wielded ? Z121_GRIP_DOUBLE : Z121_GRIP_SINGLE)

// 读取原生基础属性和候选握法的覆盖值，即使当前握法已经修改了武器也能公平比较。
/datum/z121_ai_fight/proc/grip_score(obj/item/rogueweapon/weapon, grip, distance, special_bonus)
	var/datum/alt_grip/mode = istype(grip, /datum/alt_grip) ? grip : null
	var/list/overrides = mode?.get_var_overrides(weapon)
	var/two_handed = mode ? mode.is_two_handed(weapon) : grip == Z121_GRIP_DOUBLE
	var/list/intents = mode?.get_grip_intents(weapon)
	if(!length(intents))
		intents = (!mode && two_handed) ? weapon.gripped_intents : weapon.possible_item_intents
	var/power = weapon.get_altgrip_force(mode, overrides)
	var/protection = weapon.get_altgrip_defense(mode, overrides)
	if(two_handed)
		power = weapon.get_altgrip_value(overrides, "force_wielded", weapon.get_altgrip_base_value("force_wielded", weapon.force_wielded)) || power
		protection += weapon.get_altgrip_value(overrides, "wdefense_wbonus", weapon.get_altgrip_base_value("wdefense_wbonus", weapon.wdefense_wbonus))
	var/best_attack = 0
	for(var/datum/intent/candidate as anything in intents)
		if(!ispath(candidate, /datum/intent) || initial(candidate.no_attack) || initial(candidate.tranged) || initial(candidate.tshield))
			continue
		if(dummy_level?.basic && ispath(candidate, /datum/intent/effect))
			continue
		if(!initial(candidate.allow_offhand) && (fighter.get_inactive_held_item() || fighter.get_num_arms(FALSE) < 2))
			continue
		var/delay = estimate_attack_clickcd(initial(candidate.clickcd), fighter.rmb_intent?.type) + initial(candidate.chargetime)
		if(initial(candidate.swingdelay_type))
			delay += initial(candidate.swingdelay)
		var/attack = power * initial(candidate.damfactor) * CLICK_CD_MELEE / max(CLICK_CD_FAST, delay)
		var/gap = max(0, distance - initial(candidate.reach))
		attack /= 1 + 2 * gap
		var/optimal = initial(candidate.effective_range)
		if(optimal && (enemy.mobility_flags & MOBILITY_STAND))
			var/rule = initial(candidate.effective_range_type)
			if((rule == EFF_RANGE_EXACT && distance != optimal) || (rule == EFF_RANGE_ABOVE && distance < optimal) || (rule == EFF_RANGE_BELOW && distance > optimal))
				attack *= 0.5
		best_attack = max(best_attack, attack)
	if(!best_attack)
		return 0
	return best_attack + protection + ((special_bonus && two_handed) ? power * 0.25 : 0)

/datum/z121_ai_fight/proc/watch_grip()
	var/obj/item/rogueweapon/weapon = fighter.get_active_held_item() || fighter.get_inactive_held_item()
	if(!istype(weapon) || istype(weapon, /obj/item/rogueweapon/shield) || weapon.obj_broken || !weapon.force || (weapon.item_flags & (ABSTRACT|NOBLUDGEON)))
		return
	if(weapon.twohands_required || (!length(weapon.gripped_intents) && !length(weapon.alt_grips)))
		return
	gripped_weapon = weapon
	gripped_hand = fighter.get_held_index_of_item(weapon)
	original_grip = current_grip(weapon)
	last_applied_grip = original_grip
	RegisterSignal(weapon, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING), PROC_REF(forget_starting_grip))
	grip_distance = max(1, get_dist(fighter, enemy))
	grip_distance_since = world.time
	last_grip_sample = world.time
	next_grip_check = 0
	next_wield_check = 0

// 常规双手持握不需要战术换握的距离窗口。被控、拾取或冷却中均保留原状态，解禁后再试。
/datum/z121_ai_fight/proc/try_wield_weapon()
	// 只为能安全取回的装备留手，远处的掉落物不能一直阻止换握。
	if(save_hand_for_recovery())
		return FALSE
	if(!gripped_weapon)
		watch_grip()
	var/obj/item/rogueweapon/weapon = gripped_weapon
	if(!weapon || weapon.wielded || !length(weapon.gripped_intents) || world.time < next_wield_check)
		return FALSE
	if(!has_spare_grip_hand() || !grip_hands_ready() || enemy_attack_pending())
		return FALSE
	if(fighter.active_hand_index != gripped_hand)
		hands_changed = TRUE
		if(!fighter.swap_hand(gripped_hand))
			return FALSE
		if(!validate() || gripped_weapon != weapon || fighter.get_active_held_item() != weapon || !has_spare_grip_hand() || !grip_hands_ready() || enemy_attack_pending())
			return TRUE
	next_wield_check = world.time + 1 SECONDS
	var/distance = max(1, get_dist(fighter, enemy))
	var/score = grip_score(weapon, Z121_GRIP_DOUBLE, distance, grip_unlocks_special(weapon))
	// 大剑等武器的双手招式前摇较长。有可用近战招式且威力提升时，即使贴身也先双手准备。
	if(!score)
		return FALSE
	var/power = weapon.get_altgrip_base_value("force_wielded", weapon.force_wielded)
	if(power <= weapon.force && score <= grip_score(weapon, current_grip(weapon), distance, FALSE))
		return FALSE
	return apply_combat_grip(weapon, Z121_GRIP_DOUBLE)

/datum/z121_ai_fight/proc/grip_unlocks_special(obj/item/rogueweapon/weapon)
	var/datum/special_intent/special = weapon.special
	var/skill = special?.custom_skill || weapon.associated_skill
	return !dummy_level?.basic && special?.requires_wielding && (/datum/rmb_intent/strong in fighter.possible_rmb_intents) && (!skill || fighter.get_skill_level(skill) >= SKILL_LEVEL_JOURNEYMAN)

/datum/z121_ai_fight/proc/grip_hands_ready()
	if(!gripped_weapon || gripped_weapon.obj_broken || fighter.get_item_for_held_index(gripped_hand) != gripped_weapon)
		return FALSE
	// 不覆盖接管中手动更改的握法，也不占用等待拾回原武器或盾牌的手。
	if(current_grip(gripped_weapon) != last_applied_grip || save_hand_for_recovery())
		return FALSE
	if(!isnull(grounded_at) || fighter.incapacitated() || fighter.restrained() || fighter.notransform || recovering_from_clash())
		return FALSE
	if(attack_unresolved() || is_charging() || fighter.is_swinging() || offhand_reply_active || evading || warned_turfs[fighter.loc])
		return FALSE
	if(world.time < dummy_level?.open_until || counter_hand_ready_at(1) > world.time || counter_hand_ready_at(2) > world.time)
		return FALSE
	return fighter.has_hand_for_held_index(gripped_hand, TRUE) && !fighter.check_arm_grabbed(gripped_hand) && !fighter.pulledby && !fighter.pulling && !fighter.doing && !fighter.has_status_effect(/datum/status_effect/buff/clash)

/datum/z121_ai_fight/proc/has_spare_grip_hand()
	var/other = 3 - gripped_hand
	return !fighter.get_item_for_held_index(other) && fighter.has_hand_for_held_index(other, TRUE) && !fighter.check_arm_grabbed(other)

// 路线一度被堵时 AI 可能改为双手持握。只撤回本场 AI 自行作出的双握，
// 不解除原本的双手装备、接管后的手动握法，或强制要求双手的物品。
/datum/z121_ai_fight/proc/can_free_grip_for_pickup(obj/item/weapon)
	if(weapon != gripped_weapon || weapon.twohands_required || !weapon.wielded || fighter.active_hand_index != gripped_hand)
		return FALSE
	if(original_grip == Z121_GRIP_DOUBLE || current_grip(gripped_weapon) != last_applied_grip || original_grip == last_applied_grip)
		return FALSE
	var/datum/alt_grip/previous = original_grip
	return (!istype(previous) || !previous.is_two_handed(gripped_weapon)) && has_spare_grip_hand()

/datum/z121_ai_fight/proc/free_grip_for_pickup(obj/item/weapon, datum/z121_weapon_drop/loss)
	if(!can_free_grip_for_pickup(weapon) || !grip_hands_ready())
		pickup_deferred(loss, "换握暂不可用")
		return FALSE
	if(!apply_combat_grip(gripped_weapon, Z121_GRIP_SINGLE))
		pickup_deferred(loss, "换握失败")
		return FALSE
	if(!QDELETED(src) && (loss in weapon_losses))
		loss.detail["为拾取解除双握"] = TRUE
		next_wield_check = world.time + 1 SECONDS
		dummy_record?.weapon_change("腾出拾取手", weapon, "解除临时双握")
	return TRUE

// 原生滚轮跳过不满足技能/特性的握法，但会在需要空手的档位受阻。保留实际能滚到各档的方向。
/datum/z121_ai_fight/proc/reachable_alt_grips(obj/item/rogueweapon/weapon, spare_hand)
	var/list/directions = list()
	var/count = length(weapon.alt_grips)
	for(var/direction in list(1, -1))
		var/index = weapon.altgripped ? weapon.current_alt_grip_index + direction : (direction == 1 ? 1 : count)
		while(index >= 1 && index <= count)
			var/datum/alt_grip/mode = weapon.get_altgrip_state(index)
			if(mode?.usable_by(weapon, fighter))
				// 原生每次只滚一档，连途经的握法也必须保持双手。
				if(mode.is_two_handed(weapon) ? !spare_hand : weapon.wielded)
					break
				if(!directions[mode] || (!weapon.altgripped && direction == -1 && index > (count + 1) / 2))
					directions[mode] = direction
			index += direction
	return directions

/datum/z121_ai_fight/proc/try_combat_grip(distance, opening, other_hand_ready, threatened)
	if(dummy_level?.basic || !gripped_weapon || fighter.get_active_held_item() != gripped_weapon)
		return FALSE
	distance = max(1, distance)
	var/sample_gap = world.time - last_grip_sample
	last_grip_sample = world.time
	if(distance != grip_distance || sample_gap > max(1 SECONDS, 2 * SSfastprocess.wait))
		grip_distance = distance
		grip_distance_since = world.time
		return FALSE
	if(world.time < max(next_grip_check, grip_distance_since + 1 SECONDS))
		return FALSE
	if(threatened || other_hand_ready || !grip_hands_ready())
		return FALSE
	// 近身换握至少要留出一次原生滚轮动作及下一次决策的时间。远处只按看得见的武器射程判断。
	var/needed = estimate_action_cooldown(CLICK_CD_RAPID) + SSfastprocess.wait
	if(opening <= needed)
		var/reach = visible_enemy_reach()
		if(!reach || distance <= reach + 1)
			return FALSE
	return choose_combat_grip(distance)

/datum/z121_ai_fight/proc/choose_combat_grip(distance)
	var/obj/item/rogueweapon/weapon = gripped_weapon
	var/current = current_grip(weapon)
	next_grip_check = world.time + 1 SECONDS
	var/unlocks_special = grip_unlocks_special(weapon)
	var/best = current
	var/best_score = grip_score(weapon, current, distance, unlocks_special) * 1.20
	var/spare_hand = has_spare_grip_hand()
	var/list/directions = reachable_alt_grips(weapon, spare_hand)
	var/list/candidates = list()
	if(!weapon.wielded)
		candidates += Z121_GRIP_SINGLE
	if(spare_hand && length(weapon.gripped_intents))
		candidates += Z121_GRIP_DOUBLE
	for(var/datum/alt_grip/mode as anything in directions)
		candidates += mode
	for(var/candidate in candidates)
		if(candidate == current)
			continue
		var/score = grip_score(weapon, candidate, distance, unlocks_special)
		if(score > best_score)
			best_score = score
			best = candidate
	if(best == current)
		return FALSE
	return apply_combat_grip(weapon, best, istype(best, /datum/alt_grip) ? directions[best] : 0)

/datum/z121_ai_fight/proc/apply_combat_grip(obj/item/rogueweapon/weapon, chosen, direction = 0)
	if(!pilot_can_act())
		return FALSE
	var/current = current_grip(weapon)
	if(chosen == Z121_GRIP_SINGLE)
		weapon.ungrip(fighter)
	else if(chosen == Z121_GRIP_DOUBLE)
		weapon.wield(fighter)
	else
		// 每次只滚一档，原生会跳过不具资格的档位并付出冷却。中途有预警时可随时改做规避。
		if(!direction)
			return FALSE
		weapon.cycle_altgrip(fighter, direction)
	if(QDELETED(src) || gripped_weapon != weapon)
		return TRUE
	last_applied_grip = current_grip(weapon)
	if(last_applied_grip == current)
		return FALSE
	clear_turn_cache()
	hands_changed = TRUE
	next_grip_check = world.time + 2 SECONDS
	return TRUE

/datum/z121_ai_fight/proc/forget_starting_grip()
	SIGNAL_HANDLER
	if(gripped_weapon)
		UnregisterSignal(gripped_weapon, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING))
	gripped_weapon = null
	original_grip = null
	last_applied_grip = null

/datum/z121_ai_fight/proc/restore_starting_grip()
	var/obj/item/rogueweapon/weapon = gripped_weapon
	var/saved = original_grip
	var/applied = last_applied_grip
	forget_starting_grip()
	if(QDELETED(weapon) || saved == applied || weapon.obj_broken || (fighter.client && fighter.client != player) || fighter.get_item_for_held_index(gripped_hand) != weapon || current_grip(weapon) != applied)
		return
	if(saved == Z121_GRIP_SINGLE)
		weapon.ungrip(fighter, FALSE)
		return
	var/datum/alt_grip/mode = istype(saved, /datum/alt_grip) ? saved : null
	var/two_handed = !mode || mode.is_two_handed(weapon)
	var/spare_hand = has_spare_grip_hand()
	if(two_handed && (!spare_hand || fighter.check_arm_grabbed(gripped_hand)))
		return
	if(saved == Z121_GRIP_DOUBLE)
		if(weapon.altgripped)
			weapon.ungrip(fighter, FALSE)
		weapon.wield(fighter, FALSE)
		return
	var/index = weapon.alt_grips?.Find(mode)
	if(!index || !mode.usable_by(weapon, fighter))
		return
	// 只还原入场时已有的设置。重新执行滚轮操作会增加共享冷却，吞掉用来接管的那次点击。
	if(weapon.set_altgrip_state(index))
		weapon.altgripped = TRUE
		weapon.update_transform()
		fighter.update_inv_hands()
		fighter.update_a_intents()

#undef Z121_GRIP_SINGLE
#undef Z121_GRIP_DOUBLE
