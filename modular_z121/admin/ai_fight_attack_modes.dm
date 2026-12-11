/datum/z121_ai_fight
	var/pre_attack_mode
	var/datum/rmb_intent/applied_attack_mode
	var/confirmed_strong_attack = FALSE
	var/cooldown_sample_at
	var/cooldown_adjust
	var/cooldown_modifier

/datum/z121_ai_fight/proc/normal_attack_modes()
	var/current = fighter.rmb_intent?.type
	var/list/modes = list(current)
	var/can_switch = current && (current in fighter.possible_rmb_intents)
	// 原姿态无法从菜单恢复时，沿用角色当前的特殊姿态。
	if(can_switch)
		if(/datum/rmb_intent/aimed in fighter.possible_rmb_intents)
			modes |= /datum/rmb_intent/aimed
		if(/datum/rmb_intent/swift in fighter.possible_rmb_intents)
			modes |= /datum/rmb_intent/swift
	// 同轮主手或副手的各个武器意图共用这次观察。原本就是强力时保留无窗口的兜底选项。
	var/strong_mode = ispath(current, /datum/rmb_intent/strong) ? current : /datum/rmb_intent/strong
	if(strong_mode == current || (can_switch && (strong_mode in fighter.possible_rmb_intents)))
		var/opening = strong_reply_window()
		if(opening > 0.7 SECONDS)
			modes[strong_mode] = opening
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

// 只认已观察到的收招或已经生效的佯攻。预选佯攻、挣脱时传入的时间预算不能制造破绽。
/datum/z121_ai_fight/proc/strong_reply_window()
	// 架反命中后的挥击状态会多留两拍，原生 swing_state 已清零，实际破绽已生效。
	if(!fighter.pulledby && !enemy.swing_state && guard_reply_available())
		return opening_time_left(FALSE)
	if(world.time >= enemy_opening_until || fighter.pulledby || enemy.atkswinging || enemy.is_swinging() || enemy_hand_may_answer())
		return 0
	return opening_time_left(FALSE)

/datum/z121_ai_fight/proc/strong_reply_reaches(datum/intent/intent, time_to_hit)
	var/turf/expected = time_to_hit ? forecast_enemy_tile(time_to_hit) : get_turf(enemy)
	return expected && (expected == fighter.loc || attack_lane_clear(fighter.loc, expected, intent))

/datum/z121_ai_fight/proc/strong_reply_fits(datum/intent/intent, datum/intent/paired, windup, opening, start_after = 0)
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	if(windup + follow_delay >= opening || !strong_reply_reaches(intent, start_after + windup))
		return FALSE
	return !paired || strong_reply_reaches(paired, start_after + windup + follow_delay)

// 主手和换手反击共用释放入口。蓄力期间若对手换武器、再次起手或走出预计落点，收起这次强力攻击。
/datum/z121_ai_fight/proc/strong_charge_still_fits()
	if(!confirmed_strong_attack)
		return TRUE
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong) || (applied_attack_mode && applied_attack_mode != fighter.rmb_intent) || pressed_intent != fighter.a_intent || pressed_intent.masteritem != weapon)
		return FALSE
	if(weapon?.obj_broken || fighter.check_arm_grabbed(fighter.active_hand_index) || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!weapon))
		return FALSE
	var/remaining = pressed_intent.swingdelay_type ? pressed_intent.swingdelay : 0
	if(player.charging)
		remaining += max(0, pressed_intent.get_chargetime() - (world.time - player.charge_start_time))
	return strong_reply_fits(pressed_intent, planned_paired_intent(weapon, FALSE), remaining, strong_reply_window())

// 一起比较本招的姿态、恢复、实际可负担的双手耗费和最佳瞄准部位。预选时不操作 HUD。
/datum/z121_ai_fight/proc/score_attack_modes(datum/intent/intent, distance, windup, opening, reserve, list/modes, list/armor_by_type, list/choice, other_hand_ready, swapping = FALSE, start_after = 0)
	var/obj/item/weapon = intent.masteritem
	var/aiming = distance <= intent.reach && ishuman(enemy)
	var/penetration = range_penalty(intent, distance) ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	var/best_score
	var/best_is_fallback = FALSE
	var/datum/intent/paired = planned_paired_intent(weapon, swapping, start_after)
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	for(var/mode in modes)
		if(other_hand_ready && !quick_reply_fits(intent, mode, windup, opening, swapping, start_after))
			continue
		var/cost = next_attack_cost(intent, weapon, swapping, mode, start_after)
		if(!can_spend_stamina(cost, reserve))
			continue
		var/strong = ispath(mode, /datum/rmb_intent/strong)
		var/fallback = FALSE
		if(strong)
			var/real_window = min(opening, modes[mode] - start_after)
			var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
			if(other_hand_ready || real_window <= 0.7 SECONDS || distance > intent.reach || weapon?.obj_broken || fighter.check_arm_grabbed(hand) || !fighter.has_hand_for_held_index(hand, !!weapon) || !strong_reply_fits(intent, paired, windup, real_window, start_after))
				if(mode != fighter.rmb_intent?.type)
					continue
				// 若角色原本就是强力且没有可用替代，仍可沿用原姿态。
				fallback = TRUE
		var/recovery = estimate_attack_clickcd(intent.clickcd, mode)
		if(opening && paired)
			recovery = max(recovery, follow_delay + estimate_attack_clickcd(paired.clickcd, mode))
		var/power = intent.damfactor
		if(weapon)
			if(strong)
				power += STRONG_STANCE_DMG_BONUS
			power = clamp(weapon.force_dynamic * power, intent.min_intent_damage, intent.max_intent_damage)
		else if(strong && ishuman(enemy))
			power *= 1 + STRONG_STANCE_DMG_BONUS
		var/score = attack_timing_value(power, windup, recovery, opening)
		if(fighter.stamina > fighter.max_stamina * 0.45)
			score /= max(1, cost)
		if(aiming)
			var/aim_weight = best_aim_weight(intent, armor_by_type, penetration, windup, opening, aim, mode = mode, paired = paired)
			if(!aim_weight)
				continue
			score *= aim_weight
		else if(!ishuman(enemy))
			score *= armor_feedback_weight(intent, null, weapon ? weapon.armor_penetration : intent.penfactor)
		if(isnull(best_score) || fallback < best_is_fallback || (fallback == best_is_fallback && score > best_score))
			best_score = score
			best_is_fallback = fallback
			choice["mode"] = mode
			choice["zone"] = aim["zone"]
			choice["strong_reply"] = strong && !fallback
	return best_score

// 普攻和战技按相同的时间尺度比较。短破绽中，迟命中及过长的收招代价更大。
/datum/z121_ai_fight/proc/attack_timing_value(power, windup, recovery, opening)
	if(!opening)
		return power * CLICK_CD_MELEE / max(1, recovery + windup)
	var/overrun = max(0, recovery + windup - opening)
	var/exposure = opening <= 0.7 SECONDS ? windup + overrun * 0.5 : windup * 0.25 + overrun * 0.25
	return power / (1 + (exposure + recovery * 0.1) / opening)

/datum/z121_ai_fight/proc/apply_attack_mode(mode, strong_reply = FALSE)
	if(mode && fighter.rmb_intent?.type != mode)
		if(!fighter.rmb_intent || !(fighter.rmb_intent.type in fighter.possible_rmb_intents) || !(mode in fighter.possible_rmb_intents))
			return FALSE
		var/previous = fighter.rmb_intent.type
		fighter.swap_rmb_intent(mode)
		if(fighter.rmb_intent?.type != mode)
			return FALSE
		pre_attack_mode = previous
		applied_attack_mode = fighter.rmb_intent
	confirmed_strong_attack = strong_reply
	return TRUE

/datum/z121_ai_fight/proc/restore_attack_mode()
	confirmed_strong_attack = FALSE
	if(applied_attack_mode && !QDELETED(fighter) && fighter.rmb_intent == applied_attack_mode)
		fighter.swap_rmb_intent(pre_attack_mode)
	applied_attack_mode = null
	pre_attack_mode = null
