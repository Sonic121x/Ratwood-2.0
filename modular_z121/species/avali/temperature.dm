/mob/living/carbon/human
	var/tmp/avali_environment_pending = FALSE

// 原流程先结算地块温差，再单独结算热源。等温时没有第一笔，不能把取暖当作环境升温。
/datum/species/avali/handle_environment(mob/living/carbon/human/H)
	var/turf/location = get_turf(H)
	if(!location || H.on_fire)
		return ..()
	var/ambient = location.temperature
	if(location.outdoor_effect)
		ambient += H.get_temp_modifier()
	H.avali_environment_pending = ambient != H.bodytemperature
	. = ..()
	H.avali_environment_pending = FALSE

/mob/living/carbon/human/apply_weather_temperature(base_delta, exposure_temp = null)
	if(!base_delta || !istype(dna?.species, /datum/species/avali))
		return ..()
	var/before = bodytemperature
	avali_environment_pending = TRUE
	..()
	avali_environment_pending = FALSE
	return bodytemperature - before

// 防具和抗性由原流程计算。越过正常体温时，先原速恢复，只修正其余温差。
/mob/living/carbon/human/adjust_bodytemperature(amount, min_temp = 0, max_temp = 600)
	if(avali_environment_pending)
		avali_environment_pending = FALSE
		var/recovery = clamp(BODYTEMP_NORMAL - bodytemperature, min(0, amount), max(0, amount))
		amount = recovery + (amount - recovery) * (amount < 0 ? 0.8 : 1.2)
	return ..()
