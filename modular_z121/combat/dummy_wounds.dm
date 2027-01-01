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
	// null 表示不在 bleed 内，0 表示此次失血完全来自其他来源。
	var/training_bleed_share

/datum/z121_dummy_safety/proc/capture_wounds()
	training_wounds = list()
	blood_ceiling = body.get_blood_volume()
	RegisterSignal(body, COMSIG_LIVING_BLOOD_VOLUME_CHANGED, PROC_REF(on_blood_gain))

/datum/z121_dummy_safety/proc/before_wound(datum/wound/wound, obj/item/bodypart/part)
	if(restoring || part?.owner != body)
		return
	// 转移、重新附着的旧伤不能沿用之前的删除资格。
	if(wound.owner || wound.bodypart_owner || !training_damage())
		training_wounds -= wound
		aggravated -= wound
		return
	if(istype(wound, /datum/wound/grievous) && !(part in old_grievous))
		old_grievous[part] = part.dismemberable
	training_wounds[wound] = part

// 同类创伤共用一个实例。只用原生返回的那一处伤口的实际变化量，避免把旁人的追加伤算给人偶。
/obj/item/bodypart/manage_dynamic_wound(bclass, dam, armor, pen_info)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record || record.restoring)
		return ..()
	var/training = record.training_damage()
	var/list/previous
	for(var/datum/wound/dynamic/wound in wounds)
		if(training || (wound in record.training_wounds) || (wound in record.aggravated))
			LAZYSET(previous, wound, record.wound_snapshot(wound))
	. = ..()
	var/datum/wound/dynamic/changed = .
	if(!QDELETED(record) && changed && previous?[changed])
		record.note_wound_change(changed, previous[changed], training)

// 火焰法术直接升级烧伤，不经过 manage_dynamic_wound。
/datum/wound/dynamic/burn/upgrade(dam, armor, exposed)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	var/training = record?.training_damage()
	var/list/previous = record?.wound_snapshot(src)
	. = ..()
	if(previous && !QDELETED(record))
		record.note_wound_change(src, previous, training)

// 原生断肢会按类型删除原伤。仍从肢体移除，但借用原生持久伤口机制保留旧伤在原主身上的效果。
/obj/item/bodypart/remove_wound(datum/wound/wound)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(record?.detaching_part != src || !ispath(wound) || !(src in record.opening_parts))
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

/datum/z121_dummy_safety/proc/wound_snapshot(datum/wound/dynamic/wound)
	return list("bleed" = wound.bleed_rate, "pain" = wound.woundpain, "hp" = wound.whp,
		"sew" = wound.sew_threshold, "healing" = wound.passive_healing,
		"clot" = wound.clotting_rate, "threshold" = wound.clotting_threshold,
		"max" = wound.is_maxed, "armor" = wound.is_armor_maxed, "disabling" = wound.disabling)

/datum/z121_dummy_safety/proc/note_wound_change(datum/wound/dynamic/wound, list/previous, training)
	if(restoring || QDELETED(wound) || wound.owner != body || wound.bodypart_owner?.owner != body)
		return
	var/list/limits = aggravated[wound]
	if(wound in training_wounds)
		if(training)
			return
		// 人偶首创、外力加深。保留该类伤口固有的基础值，后续只撤销人偶增加的部分。
		training_wounds -= wound
		limits = list("bleed" = initial(wound.bleed_rate), "pain" = initial(wound.woundpain), "hp" = initial(wound.whp),
			"sew" = initial(wound.sew_threshold), "healing" = initial(wound.passive_healing),
			"clot" = initial(wound.clotting_rate), "threshold" = initial(wound.clotting_threshold),
			"max" = initial(wound.is_maxed), "armor" = initial(wound.is_armor_maxed), "disabling" = initial(wound.disabling))
		aggravated[wound] = limits
	else if(!limits)
		if(training)
			aggravated[wound] = previous
		return
	// 治疗和自然凝血先抵扣可撤销的伤势。下一击前若已治到原伤以下，按新的较低值保留。
	for(var/key in list("bleed", "pain", "hp"))
		limits[key] = min(limits[key], previous[key])
	if(training)
		return
	var/list/current = wound_snapshot(wound)
	for(var/key in list("bleed", "pain", "hp", "sew", "healing", "clot", "threshold"))
		limits[key] = min(current[key], limits[key] + max(0, current[key] - previous[key]))
	if(wound.is_maxed || wound.is_armor_maxed || wound.disabling)
		// 出血封顶或烧伤致残后不再能由净差反推出外伤份额，保留相关状态。
		for(var/key in list("bleed", "clot", "threshold", "max", "armor", "healing", "disabling"))
			limits[key] = current[key]
		mark_uncertain()

/datum/z121_dummy_safety/proc/restore_old_wounds()
	for(var/datum/wound/dynamic/wound as anything in aggravated)
		if(QDELETED(wound) || wound.owner != body || wound.bodypart_owner?.owner != body)
			continue
		var/list/limits = aggravated[wound]
		if(wound.bleed_rate > limits["bleed"])
			wound.set_bleed_rate(limits["bleed"])
		wound.whp = min(wound.whp, limits["hp"])
		wound.woundpain = min(wound.woundpain, limits["pain"])
		wound.sew_threshold = min(wound.sew_threshold, limits["sew"])
		if(wound.disabling && !limits["disabling"] && istype(wound, /datum/wound/dynamic/burn))
			// 旧烧伤仅因本场加深而致残时，撤销同次升级造成的失能和停止自愈。
			wound.disabling = FALSE
			wound.passive_healing = limits["healing"]
			wound.bodypart_owner.update_disabled()
		else
			wound.passive_healing = min(wound.passive_healing, limits["healing"])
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

// 原有缺血不妨碍归因。若本场还有外部失血没有补回，无法确认仅由对练失血致死。
/datum/z121_dummy_safety/proc/training_blood_death()
	if(!training_hypoxia())
		return FALSE
	if(body.get_blood_volume() + training_blood_loss + DAMAGE_PRECISION < blood_ceiling)
		mark_uncertain()
		return FALSE
	return TRUE

/datum/z121_dummy_safety/proc/training_bleeding(obj/item/bodypart/part)
	var/rate = 0
	for(var/datum/wound/wound as anything in part.wounds)
		if(QDELETED(wound))
			continue
		if(training_wounds[wound] == part)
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
			for(var/obj/item/item as anything in part.embedded_objects)
				if(embedded[item] != part)
					rate += item.embedding?.embedded_bloodloss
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
	if(restoring || amt <= 0)
		return FALSE
	training_bleed_share = 0
	if(processing_blood && amt == body.bleed_rate)
		training_bleed_share = clamp((amt - other_bleeding) / amt, 0, 1)
	else if(training_damage())
		training_bleed_share = 1

/datum/z121_dummy_safety/proc/after_bleed(old_volume)
	var/share = training_bleed_share
	training_bleed_share = null
	if(restoring || !share || QDELETED(body))
		return
	var/lost = max(0, old_volume - body.get_blood_volume())
	training_blood_loss += lost * share

// 自然回血、输血等已填补的缺口不可再返还，后续的旧伤失血也不能重新打开额度。
/datum/z121_dummy_safety/proc/on_blood_gain(mob/living/source, new_volume, old_volume)
	SIGNAL_HANDLER
	// 吸血鬼血池在 bleed 内同步返还的血量已经由 after_bleed 按净失血量核算。
	if(isnull(training_bleed_share) && new_volume > old_volume)
		blood_ceiling = max(blood_ceiling, new_volume)
		training_blood_loss = max(0, training_blood_loss - (new_volume - old_volume))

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
