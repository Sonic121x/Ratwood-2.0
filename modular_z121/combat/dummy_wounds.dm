// 逐件记录人偶实际施加的伤口。旧伤留在原肢体上，继续接受凝血、缝合和治疗。
/datum/z121_dummy_safety
	var/list/training_wounds
	var/list/aggravated = list()
	var/list/old_grievous = list()
	var/list/detached_wounds = list()
	var/obj/item/bodypart/detaching_part
	var/processing_blood = FALSE
	var/training_blood_loss = 0
	var/blood_ceiling
	var/other_bleeding = 0
	var/training_bleed_share = 0

/datum/z121_dummy_safety/proc/capture_wounds()
	training_wounds = list()
	blood_ceiling = max(BLOOD_VOLUME_NORMAL, body.get_blood_volume())
	RegisterSignal(body, COMSIG_LIVING_BLOOD_VOLUME_CHANGED, PROC_REF(on_blood_gain))

/datum/z121_dummy_safety/proc/before_wound(datum/wound/wound, obj/item/bodypart/part)
	if(restoring || part?.owner != body || !before_injury())
		return
	if(istype(wound, /datum/wound/grievous) && !(part in old_grievous))
		old_grievous[part] = part.dismemberable
	training_wounds[wound] = part

// 已有动态创伤会被直接升级。让原生完成叠加，仅记录受影响的旧伤，不另造伤口。
/obj/item/bodypart/manage_dynamic_wound(bclass, dam, armor, pen_info)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record || !record.training_damage())
		return ..()
	var/list/new_limits
	for(var/datum/wound/dynamic/wound in wounds)
		if(!(wound in record.training_wounds))
			if(!(wound in record.aggravated))
				LAZYADD(new_limits, wound)
			record.note_old_wound(wound)
	. = ..()
	// 原生只升级返回的那一处伤，其他类型的旧伤仍按自身进度发展。
	if(!QDELETED(record))
		for(var/datum/wound/dynamic/other as anything in new_limits)
			if(other != .)
				record.aggravated -= other

// 原生断肢会按类型删除原伤。仍从肢体移除，但借用原生持久伤口机制保留旧伤在原主身上的效果。
/obj/item/bodypart/remove_wound(datum/wound/wound)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(record?.detaching_part != src || !ispath(wound) || !(src in record.severed))
		return ..()
	var/datum/wound/old = has_wound(wound)
	if(!old || (old in record.training_wounds) || !record.training_damage())
		return ..()
	var/was_persistent = old.should_persist_effects
	var/rate = old.bleed_rate
	old.should_persist_effects = TRUE
	. = old.remove_from_bodypart()
	old.should_persist_effects = was_persistent
	if(.)
		record.detached_wounds[old] = list("part" = src, "rate" = rate)

/datum/z121_dummy_safety/proc/return_detached_wounds()
	for(var/datum/wound/wound as anything in detached_wounds)
		var/list/entry = detached_wounds[wound]
		var/obj/item/bodypart/part = entry["part"]
		if(QDELETED(wound) || QDELETED(part) || part.owner != body || wound.owner || wound.bodypart_owner || wound.persisted_on?.resolve() != body)
			continue
		// 同一具身体、同一原肢。不要再触发通用 on_gain 的致死、麻痹或绷带脱落效果。
		LAZYADD(part.wounds, wound)
		sortTim(part.wounds, GLOBAL_PROC_REF(cmp_wound_severity_dsc))
		wound.bodypart_owner = part
		wound.owner = body
		wound.persisted_on = null
		wound.set_bleed_rate(entry["rate"])
		// 只恢复随原肢移除的常驻限制，不重新计算创伤的短暂麻痹。
		if(istype(wound, /datum/wound/dislocation))
			ADD_TRAIT(part, TRAIT_FINGERLESS, "[wound.type]")
			ADD_TRAIT(part, TRAIT_BRITTLE, "[wound.type]")
			if(part.body_zone == BODY_ZONE_R_LEG)
				body.add_movespeed_modifier(MOVESPEED_ID_DISLOCATION_RIGHT_LEG, multiplicative_slowdown = DISLOCATED_ADD_SLOWDOWN)
			else if(part.body_zone == BODY_ZONE_L_LEG)
				body.add_movespeed_modifier(MOVESPEED_ID_DISLOCATION_LEFT_LEG, multiplicative_slowdown = DISLOCATED_ADD_SLOWDOWN)
		else if(istype(wound, /datum/wound/slime))
			body.add_movespeed_modifier(MOVESPEED_ID_DAMAGE_SLOWDOWN, multiplicative_slowdown = 1.3)
		part.update_disabled()
		part.consider_processing()

/datum/z121_dummy_safety/proc/note_old_wound(datum/wound/dynamic/wound)
	var/list/limits = aggravated[wound]
	if(!limits)
		limits = list("bleed" = wound.bleed_rate, "pain" = wound.woundpain, "hp" = wound.whp,
			"clot" = wound.clotting_rate, "threshold" = wound.clotting_threshold,
			"max" = wound.is_maxed, "armor" = wound.is_armor_maxed)
		aggravated[wound] = limits
	else
		limits["bleed"] = min(wound.bleed_rate, limits["bleed"])
		limits["pain"] = min(wound.woundpain, limits["pain"])
		limits["hp"] = min(wound.whp, limits["hp"])

/datum/z121_dummy_safety/proc/restore_old_wounds()
	for(var/datum/wound/dynamic/wound as anything in aggravated)
		if(QDELETED(wound) || wound.owner != body || wound.bodypart_owner?.owner != body)
			continue
		var/list/limits = aggravated[wound]
		if(wound.bleed_rate > limits["bleed"])
			wound.set_bleed_rate(limits["bleed"])
		wound.whp = min(wound.whp, limits["hp"])
		wound.woundpain = min(wound.woundpain, limits["pain"])
		if(wound.clotting_threshold > limits["threshold"] || (wound.is_maxed && !limits["max"]))
			wound.clotting_rate = limits["clot"]
			wound.clotting_threshold = limits["threshold"]
		wound.is_maxed = limits["max"]
		wound.is_armor_maxed = limits["armor"]
		wound.update_stage()
	aggravated.Cut()

/datum/z121_dummy_safety/proc/training_hypoxia()
	if(!processing_blood || !training_blood_loss || QDELETED(body))
		return FALSE
	var/volume = body.get_blood_volume()
	return volume <= BLOOD_VOLUME_BAD && volume + training_blood_loss > BLOOD_VOLUME_BAD

/datum/z121_dummy_safety/proc/training_bleeding(obj/item/bodypart/part)
	var/rate = 0
	for(var/datum/wound/wound as anything in part.wounds)
		if(!QDELETED(wound) && training_wounds[wound] == part)
			rate += wound.bleed_rate
		else if(wound in aggravated)
			rate += max(0, wound.bleed_rate - aggravated[wound]["bleed"])
	return rate

// 对照 get_bleed_rate 计算没有人偶新伤时应有的出血。不能再调用一次该接口，
// 它会治疗伤口、消耗药物与绷带，且护理可能在本次结算中途就移除一个伤口。物资损耗照常保留。
/datum/z121_dummy_safety/proc/other_bleed_rate()
	var/total = 0
	for(var/obj/item/bodypart/part as anything in body.bodyparts)
		var/rate = max(0, part.bleeding - training_bleeding(part))
		var/obj/item/natural/cloth/cloth = part.bandage
		if(istype(cloth) && !HAS_BLOOD_DNA(cloth))
			rate *= cloth.bandage_effectiveness
			if(rate > 1)
				total += rate
			continue
		if(part.is_organic_limb())
			for(var/obj/item/embedded as anything in part.embedded_objects)
				rate += embedded.embedding?.embedded_bloodloss
		for(var/obj/item/grabbing/grab in SANITIZE_LIST(part.grabbedby))
			rate *= grab.bleed_suppressing
		rate = max(round(rate, 0.1), 0)
		if(part.get_surgery_flags() & SURGERY_CLAMPED)
			rate = min(rate, 0.5)
		total += rate
	return total

/mob/living/carbon/human/handle_blood()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || safety.restoring)
		return ..()
	safety.processing_blood = TRUE
	safety.other_bleeding = safety.other_bleed_rate()
	. = ..()
	if(!QDELETED(safety))
		safety.processing_blood = FALSE

/datum/z121_dummy_safety/proc/before_bleed(amt)
	training_bleed_share = 0
	if(restoring || amt <= 0)
		return FALSE
	if(processing_blood && amt == other_bleeding)
		return FALSE
	if(processing_blood && amt == body.bleed_rate)
		training_bleed_share = clamp((amt - other_bleeding) / amt, 0, 1)
	else if(training_damage())
		training_bleed_share = 1
	else
		interrupt()
		return FALSE

/datum/z121_dummy_safety/proc/after_bleed(old_volume)
	if(restoring || !training_bleed_share || QDELETED(body))
		return
	var/lost = max(0, old_volume - body.get_blood_volume())
	training_blood_loss += lost * training_bleed_share
	training_bleed_share = 0

// 自然回血、输血等已填补的缺口不可再返还，后续的旧伤失血也不能重新打开额度。
/datum/z121_dummy_safety/proc/on_blood_gain(mob/living/source, new_volume, old_volume)
	SIGNAL_HANDLER
	if(new_volume > old_volume)
		blood_ceiling = max(blood_ceiling, new_volume)
		training_blood_loss = min(training_blood_loss, blood_ceiling - new_volume)

/datum/z121_dummy_safety/proc/restore_wounds()
	if(QDELETED(body) || !training_wounds)
		return
	UnregisterSignal(body, COMSIG_LIVING_BLOOD_VOLUME_CHANGED)
	var/recheck = length(training_wounds) || length(aggravated) || length(detached_wounds)
	return_detached_wounds()
	restore_old_wounds()
	var/removed = 0
	for(var/datum/wound/wound as anything in training_wounds)
		var/obj/item/bodypart/part = training_wounds[wound]
		if(QDELETED(wound) || QDELETED(part) || part.owner != body || wound.bodypart_owner != part || wound.owner != body)
			continue
		if(part.remove_wound(wound))
			removed++
	if(removed)
		recovery += "已消除本场新增的 [removed] 处伤口。"
	for(var/obj/item/bodypart/part as anything in old_grievous)
		if(!QDELETED(part) && part.owner == body && !part.grievously_wounded)
			part.dismemberable = old_grievous[part]
	if(recheck)
		training_wounds.Cut()
		body.bleed_rate = other_bleed_rate()
		if((NOBLOOD in body.dna?.species?.species_traits) || HAS_TRAIT(body, TRAIT_ADRENALINE_RUSH) || HAS_TRAIT(body, TRAIT_NO_BLEEDING))
			body.bleed_rate = 0
	var/old_volume = body.get_blood_volume()
	var/amount = min(training_blood_loss, blood_ceiling - old_volume)
	training_blood_loss = 0
	if(amount <= 0)
		return
	body.adjust_blood_volume(amount)
	var/returned = body.get_blood_volume() - old_volume
	if(returned > 0)
		recovery += "已补回本场流失的 [round(returned, 0.01)] 单位血液。"
		refresh_blood_tier()

// 不额外调用 handle_blood，以免旧伤再流一次血。按补血后的实际区间降级常驻失血效果。
/datum/z121_dummy_safety/proc/refresh_blood_tier()
	if(!body.bleeding_tier || HAS_TRAIT(body, TRAIT_BLOODLOSS_IMMUNE) || HAS_TRAIT(body, TRAIT_NO_BLOODLOSS_EFFECTS))
		return
	var/volume = body.get_blood_volume()
	var/tier = 0
	if(volume < BLOOD_VOLUME_BAD)
		tier = 3
	else if(volume < BLOOD_VOLUME_OKAY)
		tier = 2
	else if(volume < BLOOD_VOLUME_SAFE)
		tier = 1
	if(tier >= body.bleeding_tier)
		return
	var/static/list/ordinary = list(/datum/status_effect/debuff/bleeding, /datum/status_effect/debuff/bleedingworse, /datum/status_effect/debuff/bleedingworst)
	var/static/list/journey = list(/datum/status_effect/buff/journey_ending, /datum/status_effect/buff/journey_end, /datum/status_effect/buff/journey_end_final)
	var/list/effects = HAS_TRAIT(body, TRAIT_JOURNEYS_END) ? journey : ordinary
	body.remove_status_effect(effects[body.bleeding_tier])
	body.bleeding_tier = tier
	if(tier)
		body.apply_status_effect(effects[tier])
