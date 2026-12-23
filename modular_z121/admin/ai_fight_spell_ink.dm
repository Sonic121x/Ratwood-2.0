// 转化会就地改变同一滩颜料，类型、来源和初始名称均不足以判断眼前效果。
/obj/effect/ink_trail/proc/z121_paint_mode()
	if(icon_state == "paint_color")
		return "普通"
	if(icon_state != "paint_gray" || !istext(color))
		return
	switch(lowertext(color))
		if("#b6e6b6")
			return "疗愈"
		if("#3a86ff")
			return "振奋"
		if("#580000")
			return "尖刺"

/obj/effect/ink_trail/proc/z121_ink_attuned(mob/living/walker)
	return HAS_TRAIT(walker, TRAIT_INK_AFFINITY) || caster_ref?.resolve() == walker

/datum/z121_ai_fight
	var/ink_need_at
	var/ink_heal_need

// 仅在看见疗愈墨汁时评估本人可治的伤势。同一次扫描可能包含数十格颜料。
/datum/z121_ai_fight/proc/ink_healing_value()
	if(ink_need_at == world.time)
		return ink_heal_need
	ink_need_at = world.time
	ink_heal_need = 0
	if(HAS_TRAIT(fighter, TRAIT_PSYDONITE))
		return 0
	var/datum/status_effect/buff/umbral_recovery/healing = fighter.has_status_effect(/datum/status_effect/buff/umbral_recovery)
	if(healing && healing.stacks >= 6)
		return 0
	var/missing = fighter.getBruteLoss() + fighter.getFireLoss() + fighter.getOxyLoss() + fighter.getToxLoss() + fighter.getCloneLoss() + fighter.getOrganLoss(ORGAN_SLOT_BRAIN)
	if(!(NOBLOOD in fighter.dna?.species?.species_traits) && !HAS_TRAIT(fighter, TRAIT_BLOODLOSS_IMMUNE) && !HAS_TRAIT(fighter, TRAIT_NO_BLOODLOSS_EFFECTS))
		missing += max(0, BLOOD_VOLUME_NORMAL - fighter.get_blood_volume()) * 0.25
	if(missing < 10)
		for(var/datum/wound/wound as anything in fighter.get_wounds())
			if(istype(wound, /datum/wound/slash) || istype(wound, /datum/wound/puncture) || istype(wound, /datum/wound/bite) || istype(wound, /datum/wound/bruise) || istype(wound, /datum/wound/dynamic))
				missing += 5
				break
	if(missing > 0)
		ink_heal_need = clamp(1 + missing / 5 - (healing?.stacks || 0), 1, 10)
	return ink_heal_need

// 由战场区域观察者先检查实际视野。只给自己确实能取得的效果估值。
/datum/z121_ai_fight/proc/ink_benefit(obj/effect/ink_trail/ink)
	if(dummy_level?.basic || QDELETED(ink) || fighter.throwing || !isturf(ink.loc) || fighter.loc == ink.loc)
		return 0
	var/mob/living/dragged = fighter.pulling
	if(ink.apply_to_pulled && istype(dragged) && dragged.stat != DEAD)
		return 0
	switch(ink.z121_paint_mode())
		if("疗愈")
			return ink_healing_value()
		if("振奋")
			// 原生振奋补充精力，不会直接恢复耐力。同 ID 的已有增益只会刷新。
			if(fighter.energy >= fighter.max_energy || fighter.max_energy <= 0 || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_ENERGY) || fighter.has_status_effect(/datum/status_effect/buff/invigoration))
				return 0
			return clamp(10 * (1 - fighter.energy / fighter.max_energy), 1, 8)
		if("普通")
			// 疾行只持续 1.5 秒且墨迹不消耗。仅顺着追击方向取用，避免反复回踩。
			if(!ink.z121_ink_attuned(fighter) || fighter.has_status_effect(/datum/status_effect/buff/ink_surge) || is_searching() || !last_seen_tile || last_seen_tile.z != ink.z)
				return 0
			if(get_dist(fighter, ink) == 1 && get_dist(ink, last_seen_tile) < get_dist(fighter, last_seen_tile))
				return 2
	return 0

// Crossed 已在原生流程选出实际受益者。墨迹被消耗本身不能证明获得效果。
/obj/effect/ink_trail/trigger_ink_effect(mob/living/target)
	var/datum/z121_ai_fight/session = target?.z121_combat_ai
	if(!session || !session.pilot_can_act())
		return ..()
	var/effect_type = z121_ink_attuned(target) ? buff_payload : debuff_payload
	if(!ispath(effect_type, /datum/status_effect/buff))
		return ..()
	// 原生可能在本次调用中消耗并删除墨迹，回执不再读取已消耗的物件。
	var/mode = z121_paint_mode()
	var/datum/status_effect/before = target.has_status_effect(effect_type)
	var/previous_end = before?.duration
	var/datum/status_effect/buff/umbral_recovery/healing = before
	var/old_stacks = istype(healing) ? healing.stacks : 0
	var/old_decay = istype(healing) ? healing.next_decay_time : null
	. = ..()
	if(QDELETED(target) || QDELETED(session) || target.z121_combat_ai != session || !session.pilot_can_act())
		return
	var/datum/status_effect/after = target.has_status_effect(effect_type)
	if(!after)
		return
	if(after != before || after.duration > previous_end || (istype(healing) && (healing.stacks > old_stacks || healing.next_decay_time > old_decay)))
		session.ink_need_at = null
		session.received_ink(mode)
