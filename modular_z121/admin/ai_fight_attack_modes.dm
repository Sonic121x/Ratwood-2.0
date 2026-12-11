/datum/z121_ai_fight
	var/pre_attack_mode
	var/datum/rmb_intent/applied_attack_mode
	var/cooldown_sample_at
	var/cooldown_adjust
	var/cooldown_modifier

/datum/z121_ai_fight/proc/normal_attack_modes()
	var/current = fighter.rmb_intent?.type
	var/list/modes = list(current)
	// 原姿态无法从菜单恢复时，沿用角色当前的特殊姿态。
	if(current && (current in fighter.possible_rmb_intents))
		if(/datum/rmb_intent/aimed in fighter.possible_rmb_intents)
			modes |= /datum/rmb_intent/aimed
		if(/datum/rmb_intent/swift in fighter.possible_rmb_intents)
			modes |= /datum/rmb_intent/swift
	return modes

// changeNext_move 对普通攻击及佯攻的共享冷却使用相同的本体与状态修正。
/datum/z121_ai_fight/proc/estimate_action_cooldown(base_cd)
	if(isnull(cooldown_sample_at) || cooldown_sample_at != world.time)
		cooldown_sample_at = world.time
		cooldown_adjust = fighter.next_move_adjust
		cooldown_modifier = fighter.next_move_modifier
		for(var/datum/status_effect/effect as anything in fighter.status_effects)
			cooldown_adjust += effect.nextmove_adjust()
			cooldown_modifier *= effect.nextmove_modifier()
	return max(0, (base_cd + cooldown_adjust) * cooldown_modifier)

/datum/z121_ai_fight/proc/estimate_attack_clickcd(base_cd, mode)
	if(mode == fighter.rmb_intent?.type)
		base_cd = fighter.get_rmb_clickcd(base_cd)
	else if(ispath(mode, /datum/rmb_intent/aimed))
		base_cd = round(base_cd * CLICK_CD_MOD_AIMED)
	else if(ispath(mode, /datum/rmb_intent/swift))
		base_cd = min(base_cd, max(round(base_cd * CLICK_CD_MOD_SWIFT), CLICK_CD_INTENTCAP))
	return estimate_action_cooldown(base_cd)

// 一手收招、另一手可能还击时，只允许能赶上窗口、收势不慢于常规近战的出手。
/datum/z121_ai_fight/proc/quick_reply_fits(datum/intent/intent, mode, windup, opening, swapping = FALSE, start_after = 0)
	var/datum/intent/paired = planned_paired_intent(intent.masteritem, swapping, start_after)
	if(paired)
		if(paired.swingdelay_type)
			windup += paired.swingdelay
		if(estimate_attack_clickcd(paired.clickcd, mode) > CLICK_CD_MELEE)
			return FALSE
	return windup < min(opening, 0.5 SECONDS) && estimate_attack_clickcd(intent.clickcd, mode) <= CLICK_CD_MELEE

// 一起比较本招的姿态、恢复、实际可负担的双手耗费和最佳瞄准部位。预选时不操作 HUD。
/datum/z121_ai_fight/proc/score_attack_modes(datum/intent/intent, distance, windup, opening, reserve, list/modes, list/armor_by_type, list/choice, other_hand_ready, swapping = FALSE, start_after = 0)
	var/obj/item/weapon = intent.masteritem
	var/aiming = distance <= intent.reach && ishuman(enemy)
	var/penetration = range_penalty(intent, distance) ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	var/best_score
	var/datum/intent/paired = opening ? planned_paired_intent(weapon, swapping, start_after) : null
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	for(var/mode in modes)
		if(other_hand_ready && !quick_reply_fits(intent, mode, windup, opening, swapping, start_after))
			continue
		var/cost = next_attack_cost(intent, weapon, swapping, mode, start_after)
		if(!can_spend_stamina(cost, reserve))
			continue
		var/recovery = estimate_attack_clickcd(intent.clickcd, mode)
		if(paired)
			recovery = max(recovery, follow_delay + estimate_attack_clickcd(paired.clickcd, mode))
		var/power = intent.damfactor
		if(weapon)
			if(ispath(mode, /datum/rmb_intent/strong))
				power += STRONG_STANCE_DMG_BONUS
			power = clamp(weapon.force_dynamic * power, intent.min_intent_damage, intent.max_intent_damage)
		var/score = power * CLICK_CD_MELEE / max(1, recovery + windup)
		if(opening)
			// 两手都能赶上时仍略偏向早命中、早收招；超出短空当的恢复另计暴露时间。
			var/overrun = max(0, recovery + windup - opening)
			var/exposure = opening <= 0.7 SECONDS ? windup + overrun * 0.5 : windup * 0.25 + overrun * 0.25
			score = power / (1 + (exposure + recovery * 0.1) / opening)
		if(fighter.stamina > fighter.max_stamina * 0.45)
			score /= max(1, cost)
		if(aiming)
			score *= best_aim_weight(intent, armor_by_type, penetration, windup, opening, aim, mode = mode)
		else if(!ishuman(enemy))
			score *= armor_feedback_weight(intent, null, weapon ? weapon.armor_penetration : intent.penfactor)
		if(isnull(best_score) || score > best_score)
			best_score = score
			choice["mode"] = mode
			choice["zone"] = aim["zone"]
	return best_score

/datum/z121_ai_fight/proc/apply_attack_mode(mode)
	if(!mode || fighter.rmb_intent?.type == mode)
		return TRUE
	if(!fighter.rmb_intent || !(fighter.rmb_intent.type in fighter.possible_rmb_intents) || !(mode in fighter.possible_rmb_intents))
		return FALSE
	var/previous = fighter.rmb_intent.type
	fighter.swap_rmb_intent(mode)
	if(fighter.rmb_intent?.type != mode)
		return FALSE
	pre_attack_mode = previous
	applied_attack_mode = fighter.rmb_intent
	return TRUE

/datum/z121_ai_fight/proc/restore_attack_mode()
	if(applied_attack_mode && !QDELETED(fighter) && fighter.rmb_intent == applied_attack_mode)
		fighter.swap_rmb_intent(pre_attack_mode)
	applied_attack_mode = null
	pre_attack_mode = null
