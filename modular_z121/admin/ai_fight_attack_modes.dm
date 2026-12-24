/datum/z121_ai_fight
	var/pre_attack_mode
	var/datum/rmb_intent/applied_attack_mode
	var/confirmed_strong_attack = FALSE
	var/cooldown_sample_at
	var/cooldown_adjust
	var/cooldown_modifier
	var/early_guard_until = 0
	var/early_guard_revision
	var/datum/weakref/failed_guard_intent
	var/failed_guard_until = 0
	var/recap_early_guards = 0
	var/recap_early_parries = 0
	var/recap_early_failures = 0

/datum/z121_ai_fight/proc/normal_attack_modes()
	var/current = fighter.rmb_intent?.type
	if(!current || !(current in fighter.possible_rmb_intents))
		return list(current)
	// 防御与佯攻的普攻威力、选区精度及耗耐相同。保留原有防御，或在来招期间保留刚切入的招架姿态。
	var/base = /datum/rmb_intent/feint
	if(!(base in fighter.possible_rmb_intents) || pre_attack_mode == /datum/rmb_intent/riposte || (current == /datum/rmb_intent/riposte && (!applied_attack_mode || enemy_attack_pending() || early_guard_active())))
		base = /datum/rmb_intent/riposte
	// 只在亲眼见到防御姿态的反击提示后短暂偏向防御，不推断对手的下一次招架冷却。
	if(world.time < defensive_parry_until && (/datum/rmb_intent/riposte in fighter.possible_rmb_intents) && fighter.mob_can_parry && !HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) && defense_available() && fighter.can_see_cone(enemy))
		base = /datum/rmb_intent/riposte
	var/list/modes = list(base, /datum/rmb_intent/aimed, /datum/rmb_intent/swift) & fighter.possible_rmb_intents
	if(/datum/rmb_intent/strong in fighter.possible_rmb_intents)
		var/opening = strong_reply_window()
		if(opening > 0.7 SECONDS)
			modes[/datum/rmb_intent/strong] = opening
	return length(modes) ? modes : list(current)

// 原生用上次招架时刻加间隔，胜利辉光则直接存储下次可用时刻。
/datum/z121_ai_fight/proc/early_guard_active()
	return early_guard_revision == vision_revision && world.time < early_guard_until

// 只认当前对手在普通招架尚未恢复、仍维持提前准备的姿态时触发的原生回执。
/datum/z121_ai_fight/proc/observe_early_parry(mob/living/attacker, datum/intent/incoming, succeeded)
	if(attacker != enemy || !early_guard_active() || fighter.rmb_intent != applied_attack_mode || !istype(fighter.rmb_intent, /datum/rmb_intent/riposte) || !incoming?.parriable_intent)
		return
	early_guard_until = 0
	if(succeeded)
		recap_early_parries++
		failed_guard_intent = null
		return
	recap_early_failures++
	if(!QDELETED(incoming) && can_observe_enemy())
		failed_guard_intent = WEAKREF(incoming)
		failed_guard_until = world.time + 2 SECONDS

// 切姿态不发动右键举架。未看见挥击时仅看自己尚未恢复的招架和对手可见的装备射程。
/datum/z121_ai_fight/proc/prepare_parry_mode(datum/intent/incoming, distance, reserve)
	if(pressed_intent || releasing || cast_pending || world.time < special_recovery_until)
		return
	if(incoming ? (!incoming.parriable_intent || distance > incoming.reach) : !!dummy_level)
		return
	if(!fighter.mob_can_parry || !length(fighter.held_items) || HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || !fighter.can_see_cone(enemy))
		return
	if(!(/datum/rmb_intent/riposte in fighter.possible_rmb_intents))
		return
	var/cooling_until
	if(!incoming)
		if(fighter.z121_victory_glow_active())
			// COOLDOWN_FINISHED 严格小于当前时刻，到期当拍仍在冷却。
			cooling_until = world.time + FLOOR(fighter.last_parry - world.time, world.tick_lag) + world.tick_lag
		else
			cooling_until = fighter.dualwield_twoswing ? 0 : fighter.last_parry + fighter.parrydelay
		if(cooling_until <= world.time || !distance || targeting_disabled() || !(enemy.mobility_flags & MOBILITY_USE) || read_enemy_reach(require_lane = TRUE) < distance || (distance == 1 && !enemy.Adjacent(fighter)))
			return
	// 上次防守未奏效时，按已经结算的来招重新比较轻装闪避，不预测对方下一次输入。
	var/datum/intent/failed = early_guard_revision == vision_revision && world.time < failed_guard_until ? failed_guard_intent?.resolve() : null
	if(failed?.dodgeable_intent && (!incoming || incoming == failed) && applied_attack_mode == fighter.rmb_intent && istype(applied_attack_mode, /datum/rmb_intent/riposte) && pre_attack_mode != /datum/rmb_intent/riposte && !fighter.is_swinging() && can_dodge_incoming(failed, TRUE))
		restore_attack_mode()
		failed_guard_intent = null
	if(istype(fighter.rmb_intent, /datum/rmb_intent/riposte) || (prefer_light_dodge(reserve) && can_dodge_incoming(incoming || failed, TRUE)))
		return
	if(apply_attack_mode(/datum/rmb_intent/riposte))
		if(incoming)
			recap_parry_switches++
		else if(!early_guard_active())
			if(early_guard_revision != vision_revision)
				failed_guard_intent = null
			early_guard_until = cooling_until
			early_guard_revision = vision_revision
			recap_early_guards++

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
	if(!fighter.pulledby && !enemy_attack_pending() && !enemy_hand_may_answer() && is_fatigue_pursuit())
		var/steady = stable_target_time()
		if(steady)
			return max(steady, opening_time_left(FALSE))
	// 架反命中后的挥击状态会多留两拍，原生 swing_state 已清零，实际破绽已生效。
	if(!fighter.pulledby && !enemy.swing_state && guard_reply_available())
		return opening_time_left(FALSE)
	if(world.time >= enemy_opening_until || fighter.pulledby || enemy_attack_pending() || enemy_hand_may_answer())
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
/datum/z121_ai_fight/proc/attack_stamina_weight(cost, reserve, preview_balance)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return 1
	var/spent = isnull(preview_balance) ? fighter.stamina : fighter.max_stamina - preview_balance
	var/available = max(1, fighter.max_stamina - spent - reserve)
	var/pressure = dummy_level?.basic ? 0 : clamp((spent / max(1, fighter.max_stamina) - 0.3) / 0.2, 0, 1)
	return available / (available + cost * (1 + pressure))

// 原生 try_crit 对相应伤害类型有额外判定。这里只给可穿透的本体伤害有限权重，不预掷重创。
/datum/z121_ai_fight/proc/stance_wound_weight(datum/intent/intent, mode, generic = FALSE)
	var/artery_bonus = generic ? 1 : species_artery_value()
	var/crit_value = generic ? 1 : species_crit_value()
	if(!generic && recognized_silver && intent.masteritem?.is_silver)
		var/datum/component/silverbless/blessing = intent.masteritem.GetComponent(/datum/component/silverbless)
		if(blessing?.is_blessed)
			return 1
	if(ispath(mode, /datum/rmb_intent/aimed) && (intent.blade_class in GLOB.artery_bclasses))
		return 1 + 0.1 * artery_bonus * crit_value
	if(ispath(mode, /datum/rmb_intent/strong) && (intent.blade_class in GLOB.fracture_bclasses))
		return 1 + 0.1 * crit_value
	if(ispath(mode, /datum/rmb_intent/strong) && (intent.blade_class in GLOB.artery_strong_bclasses))
		return 1 + 0.1 * artery_bonus * crit_value
	return 1

// 同一轮两手共用对手的实际防守记录。首击可利用已生效的破绽，追加击不能预支同一破绽。
/datum/z121_ai_fight/proc/expect_dodge(list/cache, distance, impact, feint_setup = FALSE, followup = FALSE)
	if(!distance || enemy.pulledby || enemy.pulling || !(enemy.mobility_flags & MOBILITY_STAND))
		return FALSE
	if(!impact && (!enemy.cmode || !(enemy.mobility_flags & MOBILITY_MOVE) || enemy.stat))
		return FALSE
	// 只在亲手造成、仍在生效且预计能覆盖命中时刻的硬控中忽略闪避。
	if(control_until > world.time + impact && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE))
		return FALSE
	if(isnull(cache["frequent_dodge"]))
		cache["frequent_dodge"] = !!frequent_defense_intent("dodge")
	if(!cache["frequent_dodge"])
		return FALSE
	if(followup)
		return TRUE
	if(feint_setup)
		return FALSE
	return !observed_opening_covers(impact)

// 陌生的破绽标记只保证当前拍。只有亲自制造且仍能确认的状态才可用来估算延迟命中。
/datum/z121_ai_fight/proc/observed_opening_covers(impact)
	if(!impact)
		return !!(pursuit_marker(/datum/status_effect/debuff/exposed) || pursuit_marker(/datum/status_effect/debuff/vulnerable))
	if((guard_reply_available() && enemy_opening_until > world.time + impact) || (own_feint_active() && feint_effect_until > world.time + impact))
		return TRUE
	return skill_effect_time() > impact

// 收招只说明下一次攻击可能较迟，不会关闭原生招架。第二击不预支首击已消耗的破绽。
/datum/z121_ai_fight/proc/confirmed_parry_break(impact = 0, followup = FALSE)
	if(!impact && (!enemy.cmode || enemy.stat || !(enemy.mobility_flags & MOBILITY_MOVE) || enemy.pulledby || enemy.pulling))
		return TRUE
	if(stable_target_time() > impact || (control_until > world.time + impact && !(enemy.mobility_flags & MOBILITY_MOVE)))
		return TRUE
	if(followup)
		return FALSE
	return observed_opening_covers(impact) || (!impact && enemy.has_status_effect(/datum/status_effect/debuff/riposted))

// 可见的高防装备先降低正面可招架攻击的收益，实际连续受阻后再加重折价。
/datum/z121_ai_fight/proc/parry_pressure_weight(datum/intent/intent, last_parried, impact, turf/position, feint_setup, followup = FALSE)
	if(!intent?.parriable_intent || (feint_setup && !followup))
		return 1
	var/bound = !dummy_level && pursuit_marker(/datum/status_effect/buff/weapon_binded)
	var/strong = high_defense_target()
	if((!last_parried && !bound && !strong) || confirmed_parry_break(impact, followup))
		return 1
	position = position || fighter.loc
	// 背扇区是可利用的位置，不读取对方 HUD 或假定偏转已失败。原生仍在命中时判定视锥。
	if(position.InCone(enemy, turn(enemy.dir, 180)))
		return 1
	var/weight = last_parried ? ((intent.type == last_parried) ? 0.315 : 0.35) : (strong ? 0.6 : 1)
	if(!position.InCone(enemy, enemy.dir))
		weight += 0.15
	// 缠械占优使原生招架增强。仅调整风险估值，保留侧面进攻收益。
	return min(1, weight) * (bound ? 0.8 : 1)

/datum/z121_ai_fight/proc/dodge_pressure_weight(datum/intent/intent, mode, windup, failed_mode)
	var/weight = 0.35 / (1 + windup / CLICK_CD_FAST)
	// 迅捷连续被闪避时仍计实际收招时间，但不再预支可能的额外耗耐收益。
	if(mode != failed_mode && ispath(mode, /datum/rmb_intent/swift) && intent.masteritem && intent.masteritem.wbalance != WBALANCE_HEAVY && fighter.mind && ishuman(enemy))
		var/obj/item/held = enemy.get_active_held_item()
		if(held?.alpha && held.invisibility <= fighter.see_invisible)
			weight *= 1.2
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
	return weapon_strike_power(weapon, hand, weapon.force_dynamic, weapon.wielded, intent.damfactor, intent.min_intent_damage, intent.max_intent_damage, mode)

// 腰背预选和实际手持使用同一套估值，不为预选临时装备物品或改变握法。
/datum/z121_ai_fight/proc/weapon_strike_power(obj/item/weapon, hand, force, wielded, factor, minimum, maximum, mode)
	var/strength = fighter.get_str_arms(hand) - (ispath(mode, /datum/rmb_intent/weak) ? 1 : 0)
	var/sharpness = weapon.sharpness && weapon.max_blade_int ? weapon.blade_int / weapon.max_blade_int : 1
	var/edge = clamp((sharpness - SHARPNESS_TIER1_FLOOR) / (SHARPNESS_TIER1_THRESHOLD - SHARPNESS_TIER1_FLOOR), 0, 1)
	var/strength_bonus = (strength - 10) * STRENGTH_MULT
	if(strength > STRENGTH_SOFTCAP && !HAS_TRAIT(fighter, TRAIT_STRENGTH_UNCAPPED))
		strength_bonus -= (strength - STRENGTH_SOFTCAP) * (STRENGTH_MULT - STRENGTH_CAPPEDMULT)
	var/power = force * (1 + (strength_bonus > 0 ? strength_bonus * edge : strength_bonus))
	var/required_strength = wielded ? weapon.minstr / 2 : weapon.minstr
	if(required_strength > fighter.STASTR)
		power = max(power * 0.3, 1)
	power += force * (factor - 1) * (factor > 1 ? edge : 1)
	if(!(fighter.mobility_flags & MOBILITY_STAND))
		power *= 0.5
	if(sharpness && sharpness < SHARPNESS_TIER2_THRESHOLD)
		power *= sharpness * 2
	if(ispath(mode, /datum/rmb_intent/strong))
		power += force * STRONG_STANCE_DMG_BONUS
	return clamp(max(power, 1), minimum, maximum)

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
	if(!slow_swing_fits(second, follow, feint_setup, origin, followup = TRUE))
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
	if(length(plans) || distance > intent.reach || !paired?.masteritem || !has_swing_delay(paired))
		return plans
	var/list/alternatives = swapping ? fighter.possible_a_intents : fighter.possible_offhand_intents
	plans = list()
	for(var/datum/intent/other as anything in alternatives)
		if(other == paired || !melee_intent(other, paired.masteritem) || other.noaa || protected_swing(other))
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
	var/penalized = range_penalty(intent, distance)
	var/penetration = penalized ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	var/list/plans = list()
	var/list/fallback_plan
	var/first_impact = start_after + windup
	var/swing = intent.swingdelay_type ? intent.swingdelay : 0
	var/follow_delay = paired?.swingdelay_type ? paired.swingdelay : 0
	if(paired && distance <= intent.reach)
		if((opening && windup + follow_delay >= opening) || !pair_fits(intent, paired, swapping, first_impact, feint_setup, position))
			return null
	var/swing_weight = min(slow_swing_weight(intent), slow_swing_weight(paired))
	var/late_weight = min(late_guard_weight(intent, first_impact), late_guard_weight(paired, first_impact + follow_delay, TRUE))
	var/high_dodge = expect_dodge(armor_by_type, distance, first_impact, feint_setup)
	var/dodge_first = intent.dodgeable_intent && high_dodge
	var/dodge_second = paired?.dodgeable_intent && expect_dodge(armor_by_type, distance, first_impact + follow_delay, feint_setup, TRUE)
	var/failed_first = dodge_first ? failed_dodge_mode(intent) : null
	var/failed_second = dodge_second ? failed_dodge_mode(paired) : null
	var/obj/item/rogueweapon/shield/shield
	if(distance <= intent.reach && (intent.parriable_intent || paired?.parriable_intent))
		if(isnull(armor_by_type["shield"]))
			armor_by_type["shield"] = pressure_shield() || FALSE
		shield = armor_by_type["shield"]
	if(isnull(armor_by_type["parried_intent"]))
		armor_by_type["parried_intent"] = frequent_defense_intent("parry") || FALSE
	var/last_parried = armor_by_type["parried_intent"] || !!shield
	var/first_weight = parry_pressure_weight(intent, last_parried, first_impact, position, feint_setup)
	var/second_weight = parry_pressure_weight(paired, last_parried, first_impact + follow_delay, position, feint_setup, TRUE)
	var/economize = saving_stamina()
	// 失准消耗只在实际落空时支付。按近期结果估值，资格检查仍预留全部消耗。
	var/expected_saving = 0
	if(!dummy_level?.basic && fighter.stamina > fighter.max_stamina * 0.3)
		var/miss_risk = high_dodge || frequent_defense_intent("range")
		expected_saving = (intent.misscost + paired?.misscost) * (miss_risk ? 0.25 : 0.75)
	for(var/mode in modes)
		if(other_hand_ready && !quick_reply_fits(intent, mode, windup, opening, swapping, start_after, paired))
			continue
		var/cost = next_attack_cost(intent, weapon, swapping, mode, first_impact, paired)
		if(!can_spend_stamina(cost, reserve))
			continue
		var/strong = ispath(mode, /datum/rmb_intent/strong)
		var/press_strong = strong && modes[mode] == "stationary"
		var/fallback = FALSE
		if(press_strong)
			// 目标仍能随时还击。只打无前摇的单击，预留同等开销，且不享受破绽内的耗耐折价。
			if(!aiming || penalized || paired || windup || weapon?.obj_broken || fighter.check_arm_grabbed(fighter.active_hand_index) || !fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) || !can_spend_stamina(cost * 2, reserve))
				continue
		else if(strong)
			var/real_window = min(opening || stable_target_time(), modes[mode] - start_after)
			var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
			if(other_hand_ready || real_window <= 0.7 SECONDS || distance > intent.reach || weapon?.obj_broken || fighter.check_arm_grabbed(hand) || !fighter.has_hand_for_held_index(hand, !!weapon) || !strong_reply_fits(intent, paired, windup, real_window, start_after, position))
				if(mode != fighter.rmb_intent?.type)
					continue
				// 若角色原本就是强力且没有可用替代，仍可沿用原姿态。
				fallback = TRUE
		// 原生 attackby 在挥击前就设置冷却。追加击从第一击落下时独立计算。
		var/recovery = max(swing ? 2 : 0, estimate_attack_clickcd(intent.clickcd, mode) - swing)
		if(paired)
			recovery = max(recovery, follow_delay ? follow_delay + 2 : 0, estimate_attack_clickcd(paired.clickcd, mode))
		var/swift_gain = 0
		// 追加击和冷却下限可能抵消迅捷的收益。两击合计至少提前一拍才主动采用。
		if(ispath(mode, /datum/rmb_intent/swift) && length(modes) > 1)
			var/ordinary = max(swing ? 2 : 0, estimate_action_cooldown(intent.clickcd) - swing)
			if(paired)
				ordinary = max(ordinary, follow_delay ? follow_delay + 2 : 0, estimate_action_cooldown(paired.clickcd))
			if(CEILING(recovery, world.tick_lag) >= CEILING(ordinary, world.tick_lag))
				continue
			if(!penalized && !feint_setup && !paired && !other_hand_ready && !enemy_attack_pending())
				swift_gain = swift_followup_gain(intent, cost, reserve, first_impact, recovery, ordinary, position)
		var/power = strike_power(intent, mode)
		if(aiming && penalized)
			power *= 0.5
		var/resource = attack_stamina_weight(max(0, cost - expected_saving), reserve)
		if(economize && !feint_setup && !opening && !stable_target_time())
			if(windup || follow_delay)
				resource *= 0.7
			if(last_parried && first_weight < 1)
				resource *= 0.65
		if(first_weight < 1 && !feint_setup && high_defense_front(position))
			// 留出第二次低耗出手和撤离的余量，特别抑制高耗强力与双持追加的重复试探。
			resource *= resource
		// 按两击之后的余量平滑减轻强力折价，不在某条耐力线上突然改变排序。
		if(strong && !press_strong && !fallback && can_spend_stamina(cost * 2, reserve))
			var/spare = fighter.max_stamina - fighter.stamina - reserve - cost * 2
			resource += (1 - resource) * 0.5 * clamp(spare / max(1, fighter.max_stamina * 0.2), 0, 1)
		var/score = attack_timing_value(power, windup, recovery, opening) * resource
		var/follow_score = 0
		var/follow_power = 0
		if(paired)
			follow_power = strike_power(paired, mode)
			if(paired.get_chargetime())
				follow_power *= 0.5
			follow_score = attack_timing_value(follow_power, windup + follow_delay, recovery - follow_delay, opening) * resource
		var/base_score = score + follow_score
		if(dodge_first)
			score *= dodge_pressure_weight(intent, mode, windup, failed_first)
		if(dodge_second)
			follow_score *= dodge_pressure_weight(paired, mode, windup + follow_delay, failed_second)
		// 招架和耗盾共用一次折价。先分手折价，再按各自贡献比较共同瞄点。
		score *= first_weight
		follow_score *= second_weight
		var/shield_score = 0
		if(shield)
			if(first_weight < 1)
				shield_score = attack_timing_value(shield_wear(intent, shield, power, mode), windup, recovery, opening)
			if(second_weight < 1)
				shield_score += attack_timing_value(shield_wear(paired, shield, follow_power, mode), windup + follow_delay, recovery - follow_delay, opening)
		var/before_aim
		if(aiming)
			// 反击和普通出招可共享相同选区。追加击的相对伤害随出手顺序变化，仍独立评分。
			var/key = !paired && turn_cache_valid() ? "aim_[REF(intent)]_[distance]_[penetration]_[windup]_[opening]_[mode]_[feint_setup]" : null
			var/list/cached = key ? armor_by_type[key] : null
			var/aim_weight
			if(cached)
				aim = cached
				aim_weight = cached["weight"]
				aim_reuses++
			else
				aim = list()
				aim_weight = best_aim_weight(intent, armor_by_type, penetration, windup, opening, aim, mode = mode, paired = paired, feint_setup = feint_setup, paired_scale = follow_score / max(0.001, score), distance = distance, keep_alternative = TRUE)
				aim_evaluations++
				if(key)
					aim["weight"] = aim_weight
					armor_by_type[key] = aim
			if(!aim_weight)
				continue
			// 普通收招只确保出手机会。纯磨甲仍按完整攻击周期计算，避免高单击损耗掩盖长冷却。
			if(opening && aim["armor_stops"] && !aim["hobble_value"] && !follow_delay)
				score *= attack_timing_value(1, windup, recovery, 0) / attack_timing_value(1, windup, recovery, opening)
			before_aim = score
			score *= aim_weight
		else if(isanimal(enemy))
			var/datum/z121_npc_matchup/npc = npc_matchup(armor_by_type)
			score *= animal_strike_weight(intent, aim, FALSE, npc)
			if(paired)
				score += follow_score * animal_strike_weight(paired, aim, TRUE, npc)
		else if(iscarbon(enemy) && !ishuman(enemy) && can_profile_npc())
			aim = list()
			score = (score + follow_score) * npc_carbon_aim(intent, paired, mode, aim, armor_by_type)
		else
			score += follow_score
		var/shield_gain = shield_score * resource * (!dummy_level && last_parried && !feint_setup ? 0.5 : 0.35)
		var/overall = swing_weight * late_weight
		if(world.time + first_impact < defensive_parry_until && ispath(mode, /datum/rmb_intent/riposte))
			overall *= 1.08
		if(istype(intent, /datum/intent/mace/smash) && aiming)
			overall *= smash_spacing_weight(distance)
		score = (score + shield_gain) * overall
		var/list/plan = list("score" = score, "base_score" = base_score, "mode" = mode, "zone" = aim["zone"], "strong_reply" = strong && !press_strong && !fallback, "cost" = cost, "windup" = windup)
		if(stationary_active && aiming && weapon && !paired && !opening && !swapping && !position && !start_after)
			plan["contact_power"] = power * aim["body_value"]
			plan["contact_wear"] = power * aim["first_wear"]
		plan["paired"] = paired
		plan["parry_risk"] = late_weight < 1 || first_weight < 1 || second_weight < 1
		apply_attack_aim(plan, aim)
		plan["swift_gain"] = swift_gain
		plan["quick_wear"] = aim["armor_stops"] && aim["wear"] > 0 && !windup && !follow_delay
		plan["shield_pressure"] = shield_score > 0
		if(construct_policy && aiming)
			var/generic_peak = (before_aim * aim["generic_peak"] + shield_gain) * overall
			set_species_scores(plan, aim, (before_aim * aim["generic_score"] + shield_gain) * overall, generic_peak)
			// 同招的稳定落点保留到跨招比较，避免暂定的冒险瞄点在反击/佯攻筛选中挤掉可靠方案。
			var/list/weak = aim["weak_alternative"]
			if(weak && !fallback)
				var/list/alternative = plan.Copy()
				alternative["score"] = (before_aim * weak["species_score"] + shield_gain) * overall
				apply_attack_aim(alternative, weak)
				set_species_scores(alternative, weak, (before_aim * weak["generic_score"] + shield_gain) * overall, generic_peak)
				alternative["extra_head_option"] = TRUE
				if(high_dodge && !opening && mode && (mode == failed_first || mode == failed_second))
					alternative["dodge_priority"] = -1
				if(stronger_head_choice(alternative, plan))
					plans += list(alternative)
		// 不可闪避的那一击本身也必须能穿透。两手各自的连续失效不累计扣分。
		if(high_dodge && !opening && aiming && !aim["armor_stops"])
			if(aim["undodgeable_hit"])
				plan["dodge_priority"] = 1
			else if(mode && (mode == failed_first || mode == failed_second))
				plan["dodge_priority"] = -1
		if(fallback)
			fallback_plan = plan
		else
			plans += list(plan)
	if(!length(plans) && fallback_plan)
		plans += list(fallback_plan)
	return plans

/datum/z121_ai_fight/proc/apply_attack_aim(list/plan, list/aim)
	if(aim["terminal"] || plan["terminal"])
		plan["terminal"] = aim["terminal"]
	if(aim["npc_effect"] || aim["npc_ward"] || plan["npc_effect"] || plan["npc_ward"])
		plan["npc_effect"] = aim["npc_effect"]
		plan["npc_ward"] = aim["npc_ward"]
	plan["zone"] = aim["zone"]
	plan["armor_stops"] = aim["armor_stops"]
	plan["weak_point"] = aim["weak_point"]
	plan["body_chance"] = aim["body_chance"]
	plan["first_chance"] = aim["first_chance"]
	plan["second_chance"] = aim["second_chance"]
	plan["first_wear"] = aim["first_wear"]
	plan["second_wear"] = aim["second_wear"]
	plan["wear_value"] = aim["wear_value"]
	plan["hobble_value"] = aim["hobble_value"]
	plan["hobble_chance"] = aim["hobble_chance"]
	plan["focus"] = aim["focus"]

// 普攻和战技按相同的时间尺度比较。短破绽中，迟命中及过长的收招代价更大。
/datum/z121_ai_fight/proc/attack_timing_value(power, windup, recovery, opening)
	if(!opening)
		return power * CLICK_CD_MELEE / max(1, recovery + windup)
	var/overrun = max(0, recovery + windup - opening)
	var/exposure = opening <= 0.7 SECONDS ? windup + overrun * 0.5 : windup * 0.25 + overrun * 0.25
	return power / (1 + (exposure + recovery * 0.1) / opening)

/datum/z121_ai_fight/proc/apply_attack_mode(mode, strong_reply = FALSE)
	if(player && !pilot_can_act())
		return FALSE
	if(mode && fighter.rmb_intent?.type != mode)
		if(!fighter.rmb_intent || !(fighter.rmb_intent.type in fighter.possible_rmb_intents) || !(mode in fighter.possible_rmb_intents))
			return FALSE
		// 原生切姿态会新建实例。若外部已接手切换，下一次以该姿态为新的恢复点。
		var/previous = fighter.rmb_intent == applied_attack_mode ? pre_attack_mode : fighter.rmb_intent.type
		fighter.swap_rmb_intent(mode)
		if(fighter.rmb_intent?.type != mode)
			return FALSE
		pre_attack_mode = previous
		applied_attack_mode = fighter.rmb_intent
	confirmed_strong_attack = strong_reply
	return TRUE

/datum/z121_ai_fight/proc/restore_attack_mode()
	confirmed_strong_attack = FALSE
	if(applied_attack_mode && !QDELETED(fighter) && fighter.rmb_intent == applied_attack_mode && fighter.rmb_intent.type != pre_attack_mode)
		fighter.swap_rmb_intent(pre_attack_mode)
	applied_attack_mode = null
	pre_attack_mode = null
