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
			else if(predicted.Adjacent(step, null, enemy) && predicted.reachableTurftest(enemy, step, null) && !step.is_blocked_turf(source_atom = enemy))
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
/datum/special_intent/proc/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	return max(1, weapon ? weapon.force_dynamic : user.get_punch_dmg())

/datum/special_intent/ground_smash/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	return ishuman(target) ? dam : ..()

/datum/special_intent/whip_coil/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	return ishuman(target) ? dam : ..()

/datum/special_intent/upper_cut/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	// 上挑可借已露出的破绽击倒目标。空手时仍能击退，但原生通用武器伤害要求持械。
	var/power = (weapon && ishuman(target)) ? initial(dam) : ..()
	if(target.has_status_effect(/datum/status_effect/debuff/exposed) || target.has_status_effect(/datum/status_effect/debuff/vulnerable))
		power *= 2
	return power

/datum/special_intent/axe_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	if(ishuman(target) && weapon && (target.mobility_flags & MOBILITY_STAND))
		return weapon.force_dynamic * user.STASTR / 10 + 50
	return ..()

/datum/special_intent/proc/z121_ring_power(mob/living/target, damage, weapon_power, wave_number)
	if(!(target.mobility_flags & MOBILITY_STAND))
		return 0
	if(!ishuman(target))
		return weapon_power
	return damage * (1 + 0.5 * clamp(wave_number - 1, 0, 2))

/datum/special_intent/greatsword_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	return z121_ring_power(target, dam, ..(), wave_number)

/datum/special_intent/greatflail_swing/z121_wave_power(mob/living/user, mob/living/target, obj/item/weapon, wave_number)
	return z121_ring_power(target, dam, ..(), wave_number)

// 只计算施放者自身被定身、易伤或锁住点击的时间。战技图标的长冷却不会妨碍普攻。
/datum/special_intent/proc/z121_self_commit()
	return 0

/datum/special_intent/greatsword_swing/z121_self_commit()
	return max(self_immob, self_vuln, self_clickcd)

/datum/special_intent/greatflail_swing/z121_self_commit()
	return max(self_immob, self_vuln, self_clickcd)

/datum/special_intent/ground_smash/z121_self_commit()
	return self_immob_dur

/datum/special_intent/upper_cut/z121_self_commit()
	return self_immob_dur

/datum/special_intent/arcyne_descent/z121_self_commit()
	return self_immob_dur

/datum/special_intent/martyr_volcano_slam/z121_self_commit()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep/z121_self_commit()
	return self_immob_dur

/datum/special_intent/martyr_blazing_sweep_sword/z121_self_commit()
	return self_immob_dur

/datum/special_intent/martyr_blazing_trident/z121_self_commit()
	return self_immob_dur

/datum/special_intent/martyr_dendor_vine_reap/z121_self_commit()
	return self_commit

/datum/special_intent/graggar_break_the_ranks/z121_self_commit()
	return self_immob_dur

/datum/special_intent/drakkyrmaw_bite/z121_self_commit()
	return 0.9 SECONDS
