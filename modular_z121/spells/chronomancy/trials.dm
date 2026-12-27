/datum/component/chronomancy
	var/obj/effect/landmark/quest_spawner/hunt_site
	var/turf/hunt_center
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/hunt_foe
	var/hunt_idle = 0

/datum/component/chronomancy/proc/release_hunt()
	if(hunt_foe)
		var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F = hunt_foe
		hunt_foe = null
		if(!QDELETED(F))
			F.hunt_owner = null
			qdel(F)
	if(hunt_site)
		if(hunt_site.claimed_by && hunt_site.claimed_by.resolve() == src)
			hunt_site.claimed_by = null
		hunt_site = null
	hunt_center = null
	hunt_idle = 0

/datum/component/chronomancy/proc/hunt_inside(atom/A)
	if(!A || !hunt_center)
		return FALSE
	var/turf/T = get_turf(A)
	if(!T || T.z != hunt_center.z)
		return FALSE
	if(get_dist(T, hunt_center) > 9)
		return FALSE
	var/area/CA = get_area(hunt_center)
	var/area/TA = get_area(T)
	if(!CA || !TA)
		return FALSE
	return CA == TA

/datum/component/chronomancy/proc/hunt_site_ok()
	if(!hunt_site || QDELETED(hunt_site) || !hunt_center)
		return FALSE
	if(!hunt_site.claimed_by)
		return FALSE
	if(!isopenturf(hunt_center) || hunt_center.density)
		return FALSE
	var/turf/site_turf = get_turf(hunt_site)
	if(!site_turf)
		return FALSE
	if(site_turf.z != hunt_center.z)
		return FALSE
	if(get_dist(site_turf, hunt_center) > 7)
		return FALSE
	if(get_area(site_turf) != get_area(hunt_center))
		return FALSE
	return hunt_site.claimed_by.resolve() == src

/datum/component/chronomancy/proc/hunt_track_turf()
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F = hunt_foe
	if(F && !QDELETED(F) && F.stat != DEAD)
		var/turf/FT = get_turf(F)
		if(FT)
			return FT
	return hunt_center

/datum/component/chronomancy/proc/hunt_track_data()
	if(hunt_disabled)
		return list(
			"available" = FALSE,
			"compass_direction" = "叛离者不受零点圣域追缉委派。",
			"z_hint" = "",
			"distance" = 0,
			"direction" = "",
			"location" = "",
			"region" = ""
		)
	var/list/data = list(
		"available" = FALSE,
		"compass_direction" = "",
		"z_hint" = "",
		"distance" = 0,
		"direction" = "",
		"location" = "",
		"region" = ""
	)
	var/turf/target_turf = hunt_track_turf()
	if(!target_turf)
		data["compass_direction"] = "当前没有进行中的追缉"
		return data
	var/area/A = get_area(target_turf)
	var/location = A ? A.name : ""
	var/region = (A && A.threat_region) ? get_threat_region_display_name(A.threat_region) : ""
	data["available"] = TRUE
	data["location"] = location
	data["region"] = region
	var/turf/user_turf = parent ? get_turf(parent) : null
	if(!user_turf)
		data["compass_direction"] = "位置不明"
		data["z_hint"] = "未知层"
		return data
	var/z_diff = target_turf.z - user_turf.z
	if(z_diff > 0)
		data["z_hint"] = "你上方 [z_diff] 层"
	else if(z_diff < 0)
		data["z_hint"] = "你下方 [abs(z_diff)] 层"
	else
		data["z_hint"] = "本层"
	var/dx = target_turf.x - user_turf.x
	var/dy = target_turf.y - user_turf.y
	var/distance = round(sqrt(dx * dx + dy * dy))
	var/direction_text = get_precise_direction_between(user_turf, target_turf)
	var/direction = direction_text ? get_direction_display(direction_text) : "正此处"
	var/distance_text
	switch(distance)
		if(0 to 7)
			distance_text = "，近在身旁"
		if(8 to 14)
			distance_text = "，离你很近"
		if(15 to 40)
			distance_text = "，离你不远"
		if(41 to 100)
			distance_text = ""
		if(101 to INFINITY)
			distance_text = "，离你很远"
	data["distance"] = distance
	data["direction"] = direction
	data["compass_direction"] = "[direction][distance_text]（[distance] 步）"
	return data

/datum/component/chronomancy/proc/hunt_bearing()
	var/list/D = hunt_track_data()
	if(!D["available"])
		return "当前没有进行中的追缉。"
	var/text = "[D["compass_direction"]]，[D["z_hint"]]"
	if(D["location"])
		text += "；[D["location"]]"
		if(D["region"])
			text += "（[D["region"]]）"
	return text

/datum/component/chronomancy/proc/hunt_select()
	if(hunt_disabled)
		return FALSE
	release_hunt()
	if(!GLOB.quest_landmarks_list)
		return FALSE
	var/list/eligible = list()
	var/list/preferred = list()
	for(var/obj/effect/landmark/quest_spawner/mark in GLOB.quest_landmarks_list)
		if(QDELETED(mark) || !mark.is_available_for_quest())
			continue
		var/area/A = get_area(mark)
		if(!istype(A, /area/rogue/outdoors))
			continue
		var/area/rogue/outdoors/outdoor = A
		if(!outdoor.threat_region)
			continue
		eligible += mark
		if(hunt_stage >= 1 && (istype(mark, /obj/effect/landmark/quest_spawner/medium) || istype(mark, /obj/effect/landmark/quest_spawner/hard)))
			preferred += mark
	while(preferred.len || eligible.len)
		var/list/source = preferred.len ? preferred : eligible
		var/obj/effect/landmark/quest_spawner/chosen = pick_n_take(source)
		var/turf/center = chosen.get_safe_spawn_turf()
		if(!center)
			continue
		if(!isopenturf(center) || center.density)
			continue
		if(center.is_blocked_turf(exclude_mobs=TRUE))
			continue
		hunt_site = chosen
		hunt_center = center
		chosen.claimed_by = WEAKREF(src)
		hunt_idle = world.time
		return TRUE
	return FALSE
