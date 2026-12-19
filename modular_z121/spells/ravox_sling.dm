// 与原版入场条件保持一致。无效挑战交给原版退还施法，雷罚则消耗施法并跳过传送。
/obj/effect/proc_holder/spell/invoked/challenge/cast(list/targets, mob/living/user)
	if(user && length(GLOB.arenafolks) < 2 && length(targets) && isliving(targets[1]))
		var/mob/living/target = targets[1]
		if(target != user && user.z == target.z && judge_sling_passengers(user, target))
			return TRUE
	return ..()

// 解带会销毁绑定记录，须先记下施法者夹带的第三人。应战者本人不算第三人。
/obj/effect/proc_holder/spell/invoked/challenge/proc/judge_sling_passengers(mob/living/user, mob/living/target)
	if(ishuman(user))
		var/mob/living/carbon/human/challenger = user
		var/datum/component/riding/human/carry_sling/rack = challenger.sling_rack
		if(rack)
			var/list/passengers = list()
			for(var/datum/carry_sling_link/trip in rack.links)
				if(trip.is_current() && trip.passenger != target)
					passengers |= trip.passenger
			rack.release_all()
			if(length(passengers))
				var/turf/strike = get_turf(challenger)
				new /obj/effect/temp_visual/lightning(strike)
				playsound(strike, 'sound/magic/lightning.ogg', 80, TRUE)
				challenger.visible_message(span_boldwarning("一道雷霆劈落，击中了[challenger]和束带上的乘客！"))
				to_chat(target, span_warning("拉沃克斯驳回了这场不公的挑战。"))
				strike_sling_offender(challenger)
				for(var/mob/living/carbon/human/passenger as anything in passengers)
					strike_sling_offender(passenger)
				return TRUE
		challenger.sling_passage?.release()

	// 应战者不能拒绝挑战。只解除与参战者有关的绑定，其他人留在原地。
	if(ishuman(target))
		var/mob/living/carbon/human/challenged = target
		challenged.sling_passage?.release()
		challenged.sling_rack?.release_all()
	return FALSE

/obj/effect/proc_holder/spell/invoked/challenge/proc/strike_sling_offender(mob/living/carbon/human/offender)
	if(QDELETED(offender) || offender.stat == DEAD)
		return
	to_chat(offender, span_userdanger("你们触怒了拉沃克斯！"))
	z121_burn_to_half_health(offender)

// 人偶判罚和束带雷罚共用单体伤害计算。特效、通知和适用对象由各自场景决定。
/proc/z121_burn_to_half_health(mob/living/carbon/human/offender)
	if(QDELETED(offender) || offender.stat == DEAD)
		return
	var/half_health = offender.maxHealth * 0.5
	if(offender.health <= half_health || (offender.status_flags & GODMODE))
		return

	// carbon/updatehealth 取头胸烧伤比例、毒伤与缺氧中的最大值。只补足胸部烧伤至半血，
	// 抵消 receive_damage 使用的全局伤害倍率，不引燃、不连锁电击同格角色。
	var/obj/item/bodypart/chest = offender.get_bodypart(BODY_ZONE_CHEST)
	var/multiplier = CONFIG_GET(number/damage_multiplier)
	if(!chest || multiplier <= 0)
		return
	chest.update_HP()
	var/burn_scale = offender.mind ? FIRE_HARDCRIT_DIVISOR : FIRE_HARDCRIT_DIVISOR_MINDLESS
	var/burn = chest.max_damage * half_health / burn_scale - chest.burn_dam
	if(burn > 0 && chest.receive_damage(burn = burn / multiplier))
		offender.update_damage_overlays()
