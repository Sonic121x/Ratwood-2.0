/proc/hawk_clear_ground(turf/center)
	if(!noc_clear_ground(center))
		return FALSE
	// 结构法阵的图案跨九格，阵心相距两格时也可能重叠。
	for(var/obj/structure/ritualcircle/behelit/existing in range(2, center))
		if(!QDELETED(existing))
			return FALSE
	return TRUE

/obj/item/clothing/neck/roguetown/behelit/proc/final_rite()
	return band && offerings == 3

/obj/item/clothing/neck/roguetown/behelit/proc/roll_sites(area/previous)
	var/static/list/pool = list(/area/rogue/indoors/town/shop, /area/rogue/indoors/town/tavern, /area/rogue/indoors/town/church, /area/rogue/indoors/town/bath, /area/rogue/indoors/town/physician, /area/rogue/indoors/town/magician, /area/rogue/indoors/town/garrison, /area/rogue/indoors/town/warden, /area/rogue/outdoors/town/graveyard)
	var/list/remaining = sites ? sites.Copy() : list()
	remaining += shuffle(pool - remaining)
	for(var/location in pool)
		if(istype(previous, location))
			remaining -= location
			remaining += location
			break
	sites = list()
	for(var/location in remaining)
		for(var/area/building as anything in get_areas(location))
			for(var/turf/floor in building)
				if(hawk_clear_ground(floor))
					sites += location
					break
			if(location in sites)
				break
		if(length(sites) >= 3)
			break

/obj/item/clothing/neck/roguetown/behelit/proc/site_names()
	if(final_rite())
		return "城堡主楼或庭院"
	var/list/names = list()
	for(var/area/location as anything in sites)
		names += get_building_display(initial(location.name))
	return length(names) ? names.Join("、") : "当前没有可绘阵的地点"

/obj/item/clothing/neck/roguetown/behelit/proc/valid_site(turf/center)
	var/area/here = get_area(center)
	if(final_rite())
		return istype(here, /area/rogue/indoors/town/manor) || istype(here, /area/rogue/outdoors/exposed/town/keep)
	for(var/location in sites)
		if(istype(here, location))
			return TRUE
	return FALSE

/obj/item/clothing/neck/roguetown/behelit/examine(mob/user)
	. = ..()
	if(loc == user && offerings < 4)
		if(isnull(sites) && !final_rite())
			roll_sites()
		. += span_warning("已有 [offerings]/4 次献祭。卵指引我前往：[site_names()]。")

/datum/stressevent/hawk_omen
	timer = INFINITY
	desc = span_red("天空仿佛长出了眼睛。我感觉有什么正注视着我。")

// 在查询心情时按当前心智判定，因此换身、迟入场与补招无需补发或移除旧身体上的事件。
/mob/living/proc/hawk_pressure()
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band?.omen.stressadd || !client || !mind || (mind in band.members))
		return 0
	return band.omen.stressadd

/mob/living/get_stress_amount()
	return ..() + hawk_pressure()

/mob/living/carbon/spirit/get_stress_amount()
	return ..() + hawk_pressure()

/mob/living/get_negative_stressors()
	. = ..()
	if(hawk_pressure())
		. += GLOB.hawk_band.omen

/mob/living/carbon/spirit/get_negative_stressors()
	. = ..()
	if(hawk_pressure())
		. += GLOB.hawk_band.omen

/mob/living/carbon/human/get_negative_stressors()
	. = ..()
	if(hawk_pressure())
		. += GLOB.hawk_band.omen

/datum/hawk_band/proc/announce(message)
	for(var/client/player as anything in GLOB.clients)
		to_chat(player, span_userdanger(message))

/datum/hawk_band/proc/complete_stage(progress)
	if(progress != stage + 1)
		return
	stage = progress
	var/static/list/pressures = list(2, 5, 8, 12)
	var/static/list/messages = list(
		"邪神正在凝视，有祭品已被献上，献祭之路已经开始...",
		"灵魂正在悲鸣，有祭品已被献上，无人可以逃离...",
		"悲魂正在低语，有祭品已被献上，所有人无法幸免，最后的机会稍纵即逝...",
		"邪神已经降临，祭品已被集齐，天空化为由无数痛苦面孔构成的漩涡，大地崩裂，现实崩塌....."
	)
	omen.stressadd = leader_dead ? 0 : pressures[stage]
	omen.desc = span_red("霸王之卵的威压笼罩着我。仪式压力 +[omen.stressadd]。")
	announce(messages[stage])
	if(stage == 4)
		awakened = TRUE
		SSParticleWeather.start_hawk_weather(/datum/particle_weather/blood_rain_storm/hawk)
		for(var/client/player as anything in GLOB.clients)
			SEND_SOUND(player, sound('modular_z121/sound/glfs.ogg'))
		announce("血色暴雨已至。本回合将在十五分钟后结束。")
		addtimer(CALLBACK(src, PROC_REF(round_notice), 5), 10 MINUTES)
		addtimer(CALLBACK(src, PROC_REF(round_notice), 1), 14 MINUTES)
		addtimer(CALLBACK(src, PROC_REF(round_notice), 0), 15 MINUTES)

/datum/hawk_band/proc/round_notice(minutes_left)
	if(!SSticker.IsRoundInProgress())
		return
	if(minutes_left)
		announce("血色暴雨仍在继续。本回合将在 [minutes_left] 分钟后结束。")
	else
		SSticker.force_ending = TRUE

/datum/hawk_band/proc/begin_siege(obj/structure/ritualcircle/behelit/circle, mob/living/carbon/human/ruler)
	if(siege || leader_dead || stage != 3 || ruler != SSticker.rulermob)
		return
	siege = new
	siege.start(src, circle, ruler)

/datum/hawk_siege
	var/datum/hawk_band/band
	var/obj/structure/ritualcircle/behelit/circle
	var/mob/living/carbon/human/ruler
	var/turf/center
	var/timer
	var/resolved = FALSE

/datum/hawk_siege/proc/start(datum/hawk_band/host, obj/structure/ritualcircle/behelit/altar, mob/living/carbon/human/victim)
	band = host
	circle = altar
	ruler = victim
	center = get_turf(altar)
	RegisterSignal(ruler, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))
	RegisterSignal(ruler, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(interrupt))
	RegisterSignal(circle, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(interrupt))
	ruler.apply_status_effect(/datum/status_effect/hawk_coma)
	if(resolved || QDELETED(src))
		return
	SSParticleWeather.start_hawk_weather(/datum/particle_weather/blood_rain_gentle/hawk)
	timer = addtimer(CALLBACK(src, PROC_REF(finish)), 5 MINUTES, TIMER_STOPPABLE)
	band.announce("城堡告急！领主在[get_building_area_display(circle)]遭到献祭。五分钟内将领主拖出九格血阵、擦除法阵，或击败格里菲斯！")

/datum/hawk_siege/proc/on_circle()
	return isturf(ruler.loc) && ruler.z == center.z && get_dist(center, ruler) <= 1

/datum/hawk_siege/proc/check_position()
	SIGNAL_HANDLER
	if(!on_circle())
		interrupt()

/datum/hawk_siege/proc/interrupt()
	SIGNAL_HANDLER
	if(resolved)
		return
	resolved = TRUE
	band.announce("战胜邪魔！城堡的献祭仪式已被阻止。")
	var/obj/structure/ritualcircle/behelit/altar = circle
	qdel(src)
	if(!QDELETED(altar))
		qdel(altar)

/datum/hawk_siege/proc/finish()
	if(resolved)
		return
	if(band.leader_dead || !band.leader?.current || band.leader.current.stat == DEAD || QDELETED(circle) || QDELETED(circle.egg) || QDELETED(ruler) || ruler.stat == DEAD || !on_circle())
		interrupt()
		return
	resolved = TRUE
	var/mob/living/carbon/human/victim = ruler
	var/mob/living/chief = band.leader.current
	var/obj/item/clothing/neck/roguetown/behelit/egg = circle.egg
	log_game("[key_name(chief)] 完成城堡终祭，领主 [key_name(victim)] 被献上。")
	victim.gib()
	qdel(src)
	egg.advance(chief)

/datum/hawk_siege/Destroy()
	if(timer)
		deltimer(timer)
	if(ruler)
		UnregisterSignal(ruler, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_DEATH, COMSIG_QDELETING))
		ruler.remove_status_effect(/datum/status_effect/hawk_coma)
	if(circle)
		UnregisterSignal(circle, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	if(band?.siege == src)
		band.siege = null
		SSParticleWeather.release_hawk_weather()
	band = null
	circle = null
	ruler = null
	return ..()

/datum/status_effect/hawk_coma
	id = "hawk_ritual_coma"
	duration = 6 MINUTES
	alert_type = null

/datum/status_effect/hawk_coma/on_apply()
	ADD_TRAIT(owner, TRAIT_DEATHCOMA, REF(src))
	owner.update_stat()
	return TRUE

/datum/status_effect/hawk_coma/on_remove()
	REMOVE_TRAIT(owner, TRAIT_DEATHCOMA, REF(src))
	owner.update_stat()
	return ..()

/datum/controller/subsystem/ParticleWeather
	var/datum/particle_weather/hawk_weather

/datum/controller/subsystem/ParticleWeather/proc/start_hawk_weather(weather_type)
	release_hawk_weather()
	if(queued_weather && queued_weather != runningWeather)
		QDEL_NULL(queued_weather)
	queued_weather_start_time = null
	run_weather(weather_type, TRUE)
	hawk_weather = runningWeather

/datum/controller/subsystem/ParticleWeather/proc/release_hawk_weather()
	var/datum/particle_weather/old = hawk_weather
	hawk_weather = null
	if(old && runningWeather == old)
		old.end()

/datum/particle_weather/blood_rain_gentle/hawk
	name = "城堡献祭血雨"
	probability = 0
	weather_duration_lower = 6 MINUTES
	weather_duration_upper = 6 MINUTES

/datum/particle_weather/blood_rain_storm/hawk
	name = "血色暴雨"
	probability = 0
	minSeverity = 75
	weather_duration_lower = 15 MINUTES
	weather_duration_upper = 15 MINUTES

/datum/particle_weather/blood_rain_storm/hawk/wind_down()
	return
