// 估计目标在本波预警期间变向的余地。连续脚步用于预测落点，周围可走格用于估计该预测有多可靠。
/datum/z121_ai_fight/proc/wave_coverage(turf/predicted, list/tiles, impact, list/escape_exits, list/visible)
	if(!(enemy.mobility_flags & MOBILITY_MOVE) || impact < world.tick_lag)
		return 1
	var/list/exits = escape_exits[predicted]
	if(!exits)
		exits = list()
		for(var/direction in GLOB.alldirs)
			var/turf/step = get_step(predicted, direction)
			if(!step)
				continue
			if(!step.alpha || step.invisibility > fighter.see_invisible || !chase_tile_visible(step, visible))
				exits[step] = FALSE // 未见地格按可能脱离处理，不探查障碍。
			else if(predicted.Adjacent(step, null, enemy) && predicted.z121_walk_edge(enemy, step) && !step.is_blocked_turf(source_atom = enemy))
				exits[step] = TRUE
		escape_exits[predicted] = exits
	var/covered = 0
	for(var/turf/step as anything in exits)
		if(exits[step] && (step in tiles))
			covered++
	// 目标也可能维持原脚步。预警越短，改变走向的机会越少；窄门和墙角则只计实际出口。
	var/step_interval = observed_step_interval || SSfastprocess.wait
	var/time_to_react = clamp(impact / max(world.tick_lag, step_interval), 0, 1)
	return 1 - 0.85 * time_to_react * (length(exits) - covered) / (1 + length(exits))

// 这是与一次普通武器攻击比较的收益估值。只读实际装备数据，不运行战技或预支其命中效果。
/datum/special_intent/proc/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return max(1, weapon ? weapon.force_dynamic : user.get_punch_dmg())

// 固定打击部位的战技没有普攻的选区评分。护甲挡住本体伤害时，按普攻同样的比例保留损耗护甲的价值。
/datum/special_intent/proc/z121_fixed_power(mob/living/user, mob/living/carbon/human/target, power, zone, damage_type)
	var/datum/z121_ai_fight/session = user.z121_combat_ai
	if(!session || session.enemy != target)
		return power
	return power / (1 + 2 * session.armor_rating(target, zone, damage_type))

// 原生固定部位战技大多按零穿甲结算。磨损护甲有普通进攻价值，但不因此放弃防守。
/datum/z121_ai_fight/proc/counter_special_blocked(datum/special_intent/special, impact, list/aim, obj/item/weapon, feint_setup = FALSE)
	if(!ishuman(enemy))
		return FALSE
	// iparent 到 deploy 时才赋值。预选时按候选手里的武器判断能否走通用伤害结算。
	if(!istype(weapon, /obj/item/rogueweapon))
		return TRUE
	if(istype(special, /datum/special_intent/piercing_lunge) || istype(special, /datum/special_intent/drakkyrmaw_bite))
		return !(enemy.mobility_flags & MOBILITY_STAND)
	if(istype(special, /datum/special_intent/upper_cut) || istype(special, /datum/special_intent/arcyne_descent))
		if(special.z121_finisher_open(enemy, impact, feint_setup))
			return armor_rating(enemy, BODY_ZONE_HEAD, "blunt") > 0
	if(aim["zone"])
		return aim["armor_stops"]
	var/dull = weapon.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD
	if(istype(special, /datum/special_intent/shin_swipe) || istype(special, /datum/special_intent/axe_swing))
		var/damage_type = istype(special, /datum/special_intent/shin_swipe) ? "stab" : "slash"
		return dull || (armor_rating(enemy, BODY_ZONE_L_LEG, damage_type) && armor_rating(enemy, BODY_ZONE_R_LEG, damage_type))
	if(istype(special, /datum/special_intent/whip_coil))
		return dull || (armor_rating(enemy, BODY_ZONE_PRECISE_L_FOOT, "slash") && armor_rating(enemy, BODY_ZONE_PRECISE_R_FOOT, "slash"))
	if(istype(special, /datum/special_intent/greatsword_swing) || istype(special, /datum/special_intent/martyr_dendor_vine_reap) || istype(special, /datum/special_intent/graggar_break_the_ranks))
		return !(enemy.mobility_flags & MOBILITY_STAND) || dull || armor_rating(enemy, BODY_ZONE_CHEST, "slash") > 0
	if(istype(special, /datum/special_intent/martyr_volcano_slam) || istype(special, /datum/special_intent/martyr_blazing_sweep) || istype(special, /datum/special_intent/martyr_blazing_sweep_sword) || istype(special, /datum/special_intent/martyr_blazing_trident))
		return !(enemy.mobility_flags & MOBILITY_STAND) || armor_rating(enemy, BODY_ZONE_CHEST, "fire") > 0
	return armor_rating(enemy, BODY_ZONE_CHEST, "blunt") > 0

/datum/special_intent/side_sweep/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	return ishuman(target) ? weapon.force * max(user.STASTR, user.STASPD, user.STAPER) / 10 : ..()

/datum/special_intent/proc/z121_lunge_power(mob/living/user, obj/item/weapon)
	return weapon.force_dynamic * max(1 + ((user.STASPD - 10) + (user.STAPER - 10)) / 10, 0.1)

/datum/special_intent/shin_swipe/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	if(!ishuman(target))
		return ..()
	// 原生随机命中一条腿，预选取两侧护甲下的平均值。
	var/power = z121_lunge_power(user, weapon)
	return (z121_fixed_power(user, target, power, BODY_ZONE_L_LEG, "stab") + z121_fixed_power(user, target, power, BODY_ZONE_R_LEG, "stab")) / 2

/datum/special_intent/piercing_lunge/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 人形原生 full_pen 忽略胸甲；非人形走 attacked_by，仅按本身武器威力估算。
	if(!ishuman(target))
		return ..()
	return z121_lunge_power(user, weapon)

// 控制效果与护甲伤害独立。只估计本手能安全接上的普通攻击，不递归预选战技。
/datum/z121_ai_fight/proc/control_followup_value(datum/special_intent/special, obj/item/weapon, turf/origin, list/expected, cost, reserve, impact, ready_after)
	var/turf/target = expected[1]
	if(!weapon || !ishuman(enemy) || !target || !origin || enemy_attack_pending() || stable_target_time() > impact)
		return 0
	var/coil = istype(special, /datum/special_intent/whip_coil)
	var/shin = istype(special, /datum/special_intent/shin_swipe)
	var/datum/special_intent/axe_swing/axe = special
	var/sweeping = istype(axe)
	var/window = 2.5 SECONDS
	var/control = 0
	var/has_opening = FALSE
	if(coil)
		var/datum/special_intent/whip_coil/snare = special
		if(!(enemy.mobility_flags & MOBILITY_MOVE))
			return 0
		window = snare.immob_dur
	else if(sweeping)
		// 横扫按命中波次计算定身和暴露，不能把已经受控的目标再算一次破防。
		if(!(enemy.mobility_flags & MOBILITY_MOVE) || pursuit_marker(/datum/status_effect/debuff/exposed))
			return 0
		window = min(axe.immob_dur, axe.exposed_dur)
	else if(shin)
		// 胫部突刺的减速和易伤独立于腿甲判定。已有破绽时仅为阻止后撤考虑重复施放。
		window = 3 SECONDS
		has_opening = pursuit_marker(/datum/status_effect/debuff/vulnerable) || pursuit_marker(/datum/status_effect/debuff/exposed)
		var/retreating = retreating_enemy()
		if((enemy.mobility_flags & MOBILITY_MOVE) && !hobble_confirmed() && !shin_hobble?.resolve())
			control = weapon.force_dynamic * (retreating ? 0.45 : 0.1)
		if(has_opening && (!control || !retreating))
			return 0
	else
		// 撼地重击只会把目标抛向垂直于来向的两侧。越容易被抛出近战范围，后招折价越大。
		var/datum/status_effect/balance = enemy.has_status_effect(STATUS_EFFECT_OFFBALANCED)
		var/atom/marker = balance?.mob_effect
		var/topple = marker?.alpha && marker.invisibility <= fighter.see_invisible && (marker in enemy.vis_contents)
		control = weapon.force_dynamic * (topple ? 0.6 : 0.25)
	var/swapping = weapon != fighter.get_active_held_item()
	var/list/intents = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/best = 0
	var/list/ratings = turn_ratings()
	for(var/datum/intent/follow as anything in intents)
		if(protected_swing(follow) || !usable_attack_intent(follow, weapon, swapping, FALSE))
			continue
		var/delay = max(world.tick_lag, ready_after - impact)
		var/turf/from = origin
		if(shin || sweeping)
			// 横扫在命中格定身，胫部突刺只有减速，后者还要核对下次合法出手时的落点。
			if(attack_windup(follow) || !covers_followup(origin, expected, follow))
				continue
			if(shin && strike_coverage(follow, impact + delay, position = origin) != 1)
				continue
			var/datum/intent/paired = planned_paired_intent(weapon, swapping, impact + delay)
			if(paired && !pair_fits(follow, paired, swapping, impact + delay, position = origin))
				continue
		else if(!counter_lane_clear(origin, target, list(follow)))
			if(!can_walk_for_combat() || fighter.pulledby || fighter.pulling || get_dist(origin, target) > follow.reach + 1)
				continue
			var/step_delay = INFINITY
			for(var/direction in GLOB.cardinals)
				var/turf/step = get_step(origin, direction)
				if(!clear_chase_step(origin, step, turn_view()) || !counter_lane_clear(step, target, list(follow)))
					continue
				var/interval = evasion_step_interval(origin, direction)
				if(interval < step_delay)
					from = step
					step_delay = interval
			if(step_delay == INFINITY)
				continue
			delay = max(delay, movement_ready_at() - world.time - impact) + step_delay
		var/first = delay + attack_windup(follow)
		var/cost_each = next_attack_cost(follow, weapon, swapping, /datum/rmb_intent/feint, impact + first)
		if(first + world.tick_lag > window || !can_spend_stamina(cost + cost_each, reserve))
			continue
		var/list/aim = list()
		var/weight = best_aim_weight(follow, ratings, follow.penfactor, first, 0, aim, mode = /datum/rmb_intent/feint, feint_setup = sweeping, distance = get_dist(from, target))
		if(weight <= 0 || ((shin || sweeping) && aim["armor_stops"] && !aim["wear"]))
			continue
		if(shin || sweeping)
			// 只给能负担的第一击计一次收益，保留已确认的装备损耗价值。
			var/follow_power = strike_power(follow, /datum/rmb_intent/feint) * weight
			var/confidence = has_opening ? 0.2 : 0.65
			if(sweeping && can_pressure_parry())
				confidence = 1
			best = max(best, follow_power * confidence / (1 + delay / CLICK_CD_MELEE))
			continue
		var/cycle = attack_windup(follow) + max(0, estimate_action_cooldown(follow.clickcd) - (has_swing_delay(follow) ? follow.swingdelay : 0))
		var/hits = 1
		while(coil && hits < 3 && first + hits * cycle + world.tick_lag <= window && can_spend_stamina(cost + (hits + 1) * cost_each, reserve))
			hits++
		// 缠足前两秒另有易伤。后续每击都需再选招，不能预支整套攻击的实伤。
		var/value = strike_power(follow, /datum/rmb_intent/feint) * weight * (1 + (hits - 1) * 0.5)
		if(coil)
			value *= first < 2 SECONDS ? 0.75 : 0.5
		else
			value *= smash_followup_coverage(from, target, follow)
		best = max(best, value / (1 + delay / CLICK_CD_MELEE))
	return best > 0 ? best + control : 0

/datum/z121_ai_fight/proc/smash_followup_coverage(turf/from, turf/target, datum/intent/follow)
	var/covered = 0
	var/axis = get_dir(target, from)
	for(var/angle in list(-90, 90))
		var/turf/landing = target
		for(var/i in 1 to 3)
			var/turf/next = get_step(landing, turn(axis, angle))
			if(!next || !chase_tile_visible(next, turn_view()))
				break
			if(!next.density && landing.Adjacent(next, null, enemy) && !next.is_blocked_turf(source_atom = enemy))
				landing = next
			if(counter_lane_clear(from, landing, list(follow)))
				covered++
	// 即使抛出射程，减速期间仍可能重新贴近。
	return 0.15 + 0.6 * covered / 6

/datum/special_intent/ground_smash/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return ishuman(target) ? z121_fixed_power(user, target, dam, BODY_ZONE_CHEST, "blunt") : ..()

/datum/special_intent/flail_sweep/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 施放前排除了旁人，原生 victim_count 按一人估算。
	return ishuman(target) ? z121_fixed_power(user, target, dam, BODY_ZONE_CHEST, "blunt") : ..()

/datum/special_intent/whip_coil/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!ishuman(target))
		return ..()
	return (z121_fixed_power(user, target, dam, BODY_ZONE_PRECISE_L_FOOT, "slash") + z121_fixed_power(user, target, dam, BODY_ZONE_PRECISE_R_FOOT, "slash")) / 2

// 仅在佯攻后招预选时假定成功；真正出手前要重新看目标仍显示的破绽能否持续到落点。
/datum/special_intent/proc/z121_finisher_open(mob/living/target, time_to_hit, feint_setup = FALSE)
	if(feint_setup)
		return TRUE
	var/impact_at = world.time + (isnull(time_to_hit) ? delay : time_to_hit)
	for(var/effect_type in list(/datum/status_effect/debuff/exposed, /datum/status_effect/debuff/vulnerable))
		var/datum/status_effect/effect = target.has_status_effect(effect_type)
		var/atom/marker = effect?.mob_effect
		if(marker?.alpha && (marker in target.vis_contents) && (effect.duration == -1 || effect.duration > impact_at))
			return TRUE
	return FALSE

/datum/special_intent/upper_cut/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	var/opened = z121_finisher_open(target, time_to_hit, feint_setup)
	// 空手上挑的原生通用武器伤害直接返回，只估计击退和趁破绽击倒的收益。
	if(!weapon || !ishuman(target))
		return ..() * (opened ? 2 : 1)
	return z121_fixed_power(user, target, opened ? 200 : initial(dam), opened ? BODY_ZONE_HEAD : BODY_ZONE_CHEST, "blunt")

/datum/special_intent/arcyne_descent/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!ishuman(target))
		return ..()
	// 无破绽时沿用瞄准评分；有破绽时原生先消耗效果，改为固定击头。
	if(z121_finisher_open(target, time_to_hit, feint_setup))
		return z121_fixed_power(user, target, 200, BODY_ZONE_HEAD, "blunt")
	return initial(dam)

/datum/special_intent/axe_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	if(!weapon || !(target.mobility_flags & MOBILITY_STAND))
		return 0
	if(!ishuman(target))
		return ..()
	var/power = weapon.force_dynamic * user.STASTR / 10 + 50
	return (z121_fixed_power(user, target, power, BODY_ZONE_L_LEG, "slash") + z121_fixed_power(user, target, power, BODY_ZONE_R_LEG, "slash")) / 2

/datum/special_intent/proc/z121_ring_power(mob/living/user, mob/living/target, damage, weapon_power, wave_number, damage_type)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	// 第三波另有一次不穿甲的攻击，非人形会再次进入 attacked_by。
	if(!ishuman(target))
		return weapon_power * (wave_number == 3 ? 2 : 1)
	var/multiplier = 1 + 0.5 * clamp(wave_number - 1, 0, 2)
	if(wave_number == 3)
		multiplier += 0.8
	return z121_fixed_power(user, target, damage * multiplier, BODY_ZONE_CHEST, damage_type)

/datum/special_intent/greatsword_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return z121_ring_power(user, target, dam, ..(), wave_number, "slash")

/datum/special_intent/greatflail_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number, time_to_hit = null, feint_setup = FALSE)
	return z121_ring_power(user, target, dam, ..(), wave_number, "blunt")

// 三种限制从起手时并行生效。估计总时长取最长一项，判断何时可移动时仅把定身计入移动限制。
/datum/special_intent/proc/z121_self_commit()
	return max(z121_movement_lock(), z121_vulnerability(), z121_click_lock())

/datum/special_intent/proc/z121_movement_lock()
	return 0

/datum/special_intent/proc/z121_vulnerability()
	return 0

// clickcd 调用 changeNext_move。这里返回原生基础时长，角色的共享冷却修正留给选招时估算。
/datum/special_intent/proc/z121_click_lock()
	return 0

/datum/special_intent/greatsword_swing/z121_movement_lock()
	return self_immob

/datum/special_intent/greatsword_swing/z121_vulnerability()
	return self_vuln

/datum/special_intent/greatsword_swing/z121_click_lock()
	return self_clickcd

/datum/special_intent/greatflail_swing/z121_movement_lock()
	return self_immob

/datum/special_intent/greatflail_swing/z121_vulnerability()
	return self_vuln

/datum/special_intent/greatflail_swing/z121_click_lock()
	return self_clickcd

/datum/special_intent/ground_smash/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/upper_cut/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/arcyne_descent/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_volcano_slam/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep_sword/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_blazing_trident/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/martyr_dendor_vine_reap/z121_movement_lock()
	return self_commit

/datum/special_intent/graggar_break_the_ranks/z121_movement_lock()
	return self_immob_dur

/datum/special_intent/drakkyrmaw_bite/z121_movement_lock()
	return 0.9 SECONDS

/datum/special_intent/drakkyrmaw_bite/z121_click_lock()
	return 0.9 SECONDS
