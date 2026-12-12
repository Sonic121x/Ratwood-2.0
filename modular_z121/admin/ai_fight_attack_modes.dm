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
/datum/z121_ai_fight/proc/quick_reply_fits(datum/intent/intent, mode, windup, opening, swapping = FALSE, start_after = 0, datum/intent/paired)
	if(!paired)
		paired = planned_paired_intent(intent.masteritem, swapping, start_after + windup)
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

/datum/z121_ai_fight/proc/strong_reply_reaches(datum/intent/intent, time_to_hit, turf/position)
	if(position)
		return strike_coverage(intent, time_to_hit, position = position) == 1
	var/list/tiles = impact_tiles(time_to_hit)
	for(var/turf/expected as anything in tiles)
		if(expected != fighter.loc && !attack_lane_clear(fighter.loc, expected, intent))
			return FALSE
	return length(tiles) > 0

/datum/z121_ai_fight/proc/strong_reply_fits(datum/intent/intent, datum/intent/paired, windup, opening, start_after = 0, turf/position)
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	if(windup + follow_delay >= opening || !strong_reply_reaches(intent, start_after + windup, position))
		return FALSE
	return !paired || strong_reply_reaches(paired, start_after + windup + follow_delay, position)

// 同一轮进攻的普攻和战技共用耐力折价。储备已在入选前单独核对。
/datum/z121_ai_fight/proc/attack_stamina_weight(cost, reserve)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return 1
	var/available = max(1, fighter.max_stamina - fighter.stamina - reserve)
	var/weight = available / (available + cost)
	if(fighter.stamina > fighter.max_stamina * 0.45)
		weight /= max(1, cost)
	return weight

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
	if(is_charging())
		remaining += max(0, pressed_intent.get_chargetime() - (world.time - charge_started_at()))
	return strong_reply_fits(pressed_intent, planned_paired_intent(weapon, FALSE, remaining), remaining, strong_reply_window())

// 原生 get_complex_damage 会播放提示、掷骰并损耗装备，预选只估计能确定的威力修正。
/datum/z121_ai_fight/proc/strike_power(datum/intent/intent, mode)
	var/obj/item/weapon = intent.masteritem
	var/strong = ispath(mode, /datum/rmb_intent/strong)
	if(!weapon)
		return intent.damfactor * max(1, fighter.get_punch_dmg()) * (strong && ishuman(enemy) ? 1 + STRONG_STANCE_DMG_BONUS : 1)
	var/hand = weapon == fighter.get_active_held_item() ? fighter.active_hand_index : fighter.get_inactive_hand_index()
	var/strength = fighter.get_str_arms(hand) - (ispath(mode, /datum/rmb_intent/weak) ? 1 : 0)
	var/sharpness = weapon.sharpness && weapon.max_blade_int ? weapon.blade_int / weapon.max_blade_int : 1
	var/edge = clamp((sharpness - SHARPNESS_TIER1_FLOOR) / (SHARPNESS_TIER1_THRESHOLD - SHARPNESS_TIER1_FLOOR), 0, 1)
	var/strength_bonus = (strength - 10) * STRENGTH_MULT
	if(strength > STRENGTH_SOFTCAP && !HAS_TRAIT(fighter, TRAIT_STRENGTH_UNCAPPED))
		strength_bonus -= (strength - STRENGTH_SOFTCAP) * (STRENGTH_MULT - STRENGTH_CAPPEDMULT)
	var/power = weapon.force_dynamic * (1 + (strength_bonus > 0 ? strength_bonus * edge : strength_bonus))
	var/required_strength = weapon.wielded ? weapon.minstr / 2 : weapon.minstr
	if(required_strength > fighter.STASTR)
		power = max(power * 0.3, 1)
	power += weapon.force_dynamic * (intent.damfactor - 1) * (intent.damfactor > 1 ? edge : 1)
	if(!(fighter.mobility_flags & MOBILITY_STAND))
		power *= 0.5
	if(sharpness && sharpness < SHARPNESS_TIER2_THRESHOLD)
		power *= sharpness * 2
	if(strong)
		power += weapon.force_dynamic * STRONG_STANCE_DMG_BONUS
	return clamp(max(power, 1), intent.min_intent_damage, intent.max_intent_damage)

// 只在亲眼见到同盾连续招架时估算再次被挡的收益。盾牌护位另在瞄准阶段排除。
/datum/z121_ai_fight/proc/shield_wear(datum/intent/intent, obj/item/rogueweapon/shield/shield, power, mode)
	if(!intent.parriable_intent || !power || (shield.resistance_flags & INDESTRUCTIBLE))
		return 0
	if(!intent.masteritem)
		return INTEG_PARRY_DECAY_UNARMED * intent.intent_intdamage_factor
	var/loss = shield.max_blade_int && shield != enemy.get_inactive_held_item() ? INTEG_PARRY_DECAY : INTEG_PARRY_DECAY_NOSHARP
	if(intent.blade_class == BCLASS_CHOP)
		loss = round(power / 3, 1)
	if(ispath(mode, /datum/rmb_intent/strong))
		loss += STRONG_INTG_BONUS
	return loss * max(intent.demolition_mod, intent.intent_intdamage_factor)

// 追加击没有第二次按键蓄力，但仍有自身前摇和顺势劈范围。两击均检查预测落点。
/datum/z121_ai_fight/proc/pair_fits(datum/intent/first, datum/intent/second, swapping, delay, feint_setup = FALSE, turf/position)
	var/obj/item/other = swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item()
	if(other?.obj_broken || !usable_attack_intent(second, other, !swapping, check_cleave = !position))
		return FALSE
	// 有前摇的首击会留下两拍 swingdelay，零前摇的追加击不能重置 swing_state。
	if(other && first.swingdelay_type && first.swingdelay && !(second.swingdelay_type && second.swingdelay))
		return FALSE
	var/turf/origin = position || fighter.loc
	var/follow = delay + (second.swingdelay_type ? second.swingdelay : 0)
	if(!slow_swing_fits(second, follow, feint_setup, origin))
		return FALSE
	return strike_coverage(first, delay, feint_setup, origin) == 1 && strike_coverage(second, follow, feint_setup, origin) == 1

// 原生第三击会直接沿用另一只手的意图。仅在原来的慢招无法接上时，重算另一手的快招。
// 预选不操作 HUD，换手会重建意图，因此实际换手后要重新选择。
/datum/z121_ai_fight/proc/score_attack_modes(datum/intent/intent, distance, windup, opening, reserve, list/modes, list/armor_by_type, other_hand_ready, swapping = FALSE, start_after = 0, feint_setup = FALSE, turf/position)
	var/first_impact = start_after + windup
	// 先排除不可靠的慢招，避免仅它能穿甲时 pressure_choice 提前剔除全部快攻。
	if(!slow_swing_fits(intent, first_impact, feint_setup, position))
		return null
	var/datum/intent/paired = planned_paired_intent(intent.masteritem, swapping, first_impact)
	var/list/plans = score_attack_pair(intent, paired, distance, windup, opening, reserve, modes, armor_by_type, other_hand_ready, swapping, start_after, feint_setup, position)
	if(length(plans) || distance > intent.reach || !paired?.masteritem || !interruptible_swing(paired))
		return plans
	var/list/alternatives = swapping ? fighter.possible_a_intents : fighter.possible_offhand_intents
	plans = list()
	for(var/datum/intent/other as anything in alternatives)
		if(other == paired || !melee_intent(other, paired.masteritem) || other.noaa || interruptible_swing(other))
			continue
		if(other.get_chargetime() || (other.swingdelay_type && other.swingdelay > 0.5 SECONDS))
			continue
		var/list/choices = score_attack_pair(intent, other, distance, windup, opening, reserve, modes, armor_by_type, other_hand_ready, swapping, start_after, feint_setup, position)
		if(length(choices))
			plans += choices
	return plans

// 两击共用姿态和瞄点。副手换招后按新组合重查耐力、攻击线、护位和误伤。
/datum/z121_ai_fight/proc/score_attack_pair(datum/intent/intent, datum/intent/paired, distance, windup, opening, reserve, list/modes, list/armor_by_type, other_hand_ready, swapping, start_after, feint_setup, turf/position)
	var/obj/item/weapon = intent.masteritem
	var/aiming = distance <= intent.reach && ishuman(enemy)
	var/penetration = range_penalty(intent, distance) ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	var/list/plans = list()
	var/list/fallback_plan
	var/first_impact = start_after + windup
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	if(paired && distance <= intent.reach)
		if((opening && windup + follow_delay >= opening) || !pair_fits(intent, paired, swapping, first_impact, feint_setup, position))
			return null
	var/swing_weight = min(slow_swing_weight(intent), slow_swing_weight(paired))
	var/obj/item/rogueweapon/shield/shield
	if(!opening && !feint_setup && distance <= intent.reach && (intent.parriable_intent || paired?.parriable_intent) && !enemy.has_status_effect(/datum/status_effect/debuff/exposed) && !enemy.has_status_effect(/datum/status_effect/debuff/vulnerable))
		if(isnull(armor_by_type["shield"]))
			armor_by_type["shield"] = pressure_shield() || FALSE
		shield = armor_by_type["shield"]
	for(var/mode in modes)
		if(other_hand_ready && !quick_reply_fits(intent, mode, windup, opening, swapping, start_after, paired))
			continue
		var/cost = next_attack_cost(intent, weapon, swapping, mode, first_impact, paired)
		if(!can_spend_stamina(cost, reserve))
			continue
		var/strong = ispath(mode, /datum/rmb_intent/strong)
		var/fallback = FALSE
		if(strong)
			var/real_window = min(opening, modes[mode] - start_after)
			var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
			if(other_hand_ready || real_window <= 0.7 SECONDS || distance > intent.reach || weapon?.obj_broken || fighter.check_arm_grabbed(hand) || !fighter.has_hand_for_held_index(hand, !!weapon) || !strong_reply_fits(intent, paired, windup, real_window, start_after, position))
				if(mode != fighter.rmb_intent?.type)
					continue
				// 若角色原本就是强力且没有可用替代，仍可沿用原姿态。
				fallback = TRUE
		var/recovery = estimate_attack_clickcd(intent.clickcd, mode)
		if(paired)
			recovery = max(recovery, follow_delay + estimate_attack_clickcd(paired.clickcd, mode))
		var/power = strike_power(intent, mode)
		var/resource = attack_stamina_weight(cost, reserve)
		var/score = attack_timing_value(power, windup, recovery, opening) * resource
		var/follow_score = 0
		var/follow_power = 0
		if(paired)
			follow_power = strike_power(paired, mode)
			if(paired.get_chargetime())
				follow_power *= 0.5
			follow_score = attack_timing_value(follow_power, windup + follow_delay, recovery - follow_delay, opening) * resource
		var/base_score = score + follow_score
		// 只有可招架的那一击按连续被挡折价，另一击仍可正常穿过这道防守。
		var/shield_score = 0
		if(shield)
			if(intent.parriable_intent)
				score *= 0.35
				shield_score = attack_timing_value(shield_wear(intent, shield, power, mode), windup, recovery, opening)
			if(paired?.parriable_intent)
				follow_score *= 0.35
				shield_score += attack_timing_value(shield_wear(paired, shield, follow_power, mode), windup + follow_delay, recovery - follow_delay, opening)
		if(aiming)
			var/aim_weight = best_aim_weight(intent, armor_by_type, penetration, windup, opening, aim, mode = mode, paired = paired, feint_setup = feint_setup, paired_scale = follow_score / max(0.001, score), distance = distance)
			if(!aim_weight)
				continue
			score *= aim_weight
		else if(isanimal(enemy))
			var/rating = animal_armor_rating(weapon ? intent.blade_class : intent.item_d_type)
			score *= armor_feedback_weight(intent, null, weapon ? weapon.armor_penetration : intent.penfactor, rating)
			if(paired)
				var/other_rating = animal_armor_rating(paired.masteritem ? paired.blade_class : paired.item_d_type)
				score += follow_score * armor_feedback_weight(paired, null, paired.masteritem ? paired.masteritem.armor_penetration : paired.penfactor, other_rating)
		else
			score = base_score
		score += shield_score * resource * 0.35
		score *= swing_weight
		var/list/plan = list("score" = score, "base_score" = base_score, "mode" = mode, "zone" = aim["zone"], "strong_reply" = strong && !fallback, "cost" = cost, "windup" = windup)
		plan["paired"] = paired
		plan["armor_stops"] = aim["armor_stops"]
		plan["focus"] = aim["focus"]
		plan["shield_pressure"] = shield_score > 0
		if(fallback)
			fallback_plan = plan
		else
			plans += list(plan)
	if(!length(plans) && fallback_plan)
		plans += list(fallback_plan)
	return plans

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
