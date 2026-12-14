// 逐件记录人偶实际施加的伤口。旧伤留在原肢体上，继续接受凝血、缝合和治疗。
/datum/z121_dummy_safety
	var/list/training_wounds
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
	if(restoring || part?.owner != body)
		return FALSE
	if(!training_damage())
		interrupt()
		return FALSE
	if(halted)
		return TRUE
	// 只放行普通近战创伤。骨折、毁容、动脉断裂等在 on_gain 就可能造成不可逆后果。
	if(wound.critical || wound.disabling || wound.mortal || wound.shatter_wound || !is_practice_wound(wound))
		defeat()
		return TRUE
	training_wounds[wound] = part
	return FALSE

/datum/z121_dummy_safety/proc/is_practice_wound(datum/wound/wound)
	if(istype(wound, /datum/wound/dynamic))
		return TRUE
	var/static/list/ordinary_wounds = list(
		/datum/wound/bruise, /datum/wound/bruise/small, /datum/wound/bruise/large,
		/datum/wound/slash, /datum/wound/slash/small, /datum/wound/slash/large,
		/datum/wound/puncture, /datum/wound/puncture/small, /datum/wound/puncture/large,
		/datum/wound/bite, /datum/wound/bite/small, /datum/wound/bite/large,
		/datum/wound/lashing, /datum/wound/lashing/small, /datum/wound/lashing/large,
	)
	return wound.type in ordinary_wounds

// manage_dynamic_wound 会直接 upgrade 首个同类伤口，绕过 apply_to_bodypart。
// 动态伤口允许同类共存。仅在人偶出手时另开一处伤口，以后的同类命中仍由原生代码叠加。
/obj/item/bodypart/has_wound(path, specific = FALSE)
	var/datum/z121_dummy_safety/safety = owner?.z121_dummy_safety
	if(!safety || !ispath(path, /datum/wound/dynamic) || !safety.training_damage())
		return ..()
	for(var/datum/wound/wound as anything in wounds)
		if(istype(wound, path) && safety.training_wounds[wound] == src && (!specific || wound.type == path))
			return wound
	return null

/datum/z121_dummy_safety/proc/training_bleeding(obj/item/bodypart/part)
	var/rate = 0
	for(var/datum/wound/wound as anything in part.wounds)
		if(!QDELETED(wound) && training_wounds[wound] == part)
			rate += wound.bleed_rate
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
	if(!training_bleed_share)
		return FALSE
	if(halted || body.get_blood_volume() <= BLOOD_VOLUME_BAD || amt >= body.get_blood_volume())
		// 拦截危险的新伤失血时仍按原生体质、种族等修正结算旧伤。
		if(processing_blood && amt == body.bleed_rate && other_bleeding > 0)
			body.bleed(other_bleeding)
		if(!halted)
			defeat()
		return TRUE
	return FALSE

/datum/z121_dummy_safety/proc/after_bleed(old_volume)
	if(restoring || !training_bleed_share || QDELETED(body))
		return
	var/lost = max(0, old_volume - body.get_blood_volume())
	training_blood_loss += lost * training_bleed_share
	training_bleed_share = 0
	if(lost && body.get_blood_volume() <= BLOOD_VOLUME_BAD)
		defeat()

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
	var/removed = 0
	for(var/datum/wound/wound as anything in training_wounds)
		var/obj/item/bodypart/part = training_wounds[wound]
		if(QDELETED(wound) || QDELETED(part) || part.owner != body || wound.bodypart_owner != part || wound.owner != body)
			continue
		if(part.remove_wound(wound))
			removed++
	if(removed)
		recovery += "已消除本场新增的 [removed] 处伤口。"
	if(length(training_wounds))
		training_wounds.Cut()
		body.bleed_rate = other_bleed_rate()
		if(!body.get_blood_volume() || (NOBLOOD in body.dna?.species?.species_traits) || HAS_TRAIT(body, TRAIT_ADRENALINE_RUSH) || HAS_TRAIT(body, TRAIT_NO_BLEEDING))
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
