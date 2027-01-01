// Only the encounter holds the landmark lease. Main and side hunts never swap coordinates.
/datum/chrono_case
	var/datum/component/chronomancy/owner
	var/side = FALSE
	var/obj/effect/landmark/quest_spawner/hunt_site
	var/turf/hunt_center
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/hunt_foe
	var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/knight
	var/list/hunt_group = list()
	var/list/hunt_participants = list()
	var/hunt_expected = 0
	var/hunt_killed = 0
	var/hunt_idle = 0
	var/hunt_outside_since
	var/hunt_arrival_retry = 0

/datum/chrono_case/proc/hunt_target()
	if(knight && !QDELETED(knight))
		return knight
	if(hunt_foe && !QDELETED(hunt_foe))
		return hunt_foe
	return null

/datum/chrono_case/proc/hunt_has_target()
	return !!hunt_target()

// 重置遭遇不等于放弃本章坐标。只有结案、地标失效或离线清理才释放占用。
/datum/chrono_case/proc/reset_hunt_encounter()
	hunt_outside_since = null
	var/list/foes = list()
	for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in hunt_group)
		if(F)
			foes |= F
	if(hunt_foe)
		foes |= hunt_foe
	hunt_foe = null
	var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/K = knight
	knight = null
	hunt_group.Cut()
	hunt_participants.Cut()
	hunt_expected = 0
	hunt_killed = 0
	for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in foes)
		if(QDELETED(F))
			continue
		F.hunt_owner = null
		// 渐入容器销毁时一并清理尚未现身的目标和定时器。
		if(istype(F.loc, /obj/effect/quest_spawn))
			qdel(F.loc)
		else
			qdel(F)
	if(K && !QDELETED(K))
		K.hunt_owner = null
		K.hunt_prey = null
		// 任务重置直接删除，不触发死亡/掉落，也不留下可拾取装备。
		if(istype(K.loc, /obj/effect/quest_spawn))
			qdel(K.loc)
		else
			qdel(K)
	hunt_idle = world.time

/datum/chrono_case/proc/release_hunt()
	reset_hunt_encounter()
	if(hunt_site)
		if(hunt_site.claimed_by && hunt_site.claimed_by.resolve() == src)
			hunt_site.claimed_by = null
		hunt_site = null
	hunt_center = null
	hunt_idle = 0

/datum/chrono_case/proc/hunt_inside(atom/A)
	if(!A || !hunt_center)
		return FALSE
	var/turf/T = get_turf(A)
	if(!T || T.z != hunt_center.z)
		return FALSE
	return get_dist(T, hunt_center) <= CHRONO_HUNT_RADIUS

/datum/chrono_case/proc/hunt_can_summon(mob/living/H)
	if(H != owner.parent || !hunt_site_ok() || !hunt_inside(H))
		return FALSE
	return get_dist(H, hunt_center) <= CHRONO_HUNT_TRIGGER && (hunt_center in view(CHRONO_HUNT_TRIGGER, H))

/datum/chrono_case/proc/hunt_site_ok()
	// 现身后由存活的目标锁定遭遇，卷轴和后台不得因地标变动重新发起追缉。
	// 脱战清理仍由 hunt_tick 按战场范围和宽限期处理。
	if(hunt_center && knight && !QDELETED(knight) && knight.hunt_owner == src && (knight.stat != DEAD || knight.death_pending))
		return TRUE
	if(hunt_center && !QDELETED(hunt_foe) && hunt_foe.stat != DEAD && hunt_foe.hunt_owner == src)
		return TRUE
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

/datum/chrono_case/proc/hunt_track_data()
	if(owner.hunt_disabled)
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
	// 战斗期间仍指向固定地标，避免把移动的敌人误认为战场中心。
	var/turf/target_turf = hunt_center
	if(!target_turf)
		data["compass_direction"] = "请展开卷轴定位"
		return data
	var/area/A = get_area(target_turf)
	var/location = A ? A.name : ""
	var/region = (A && A.threat_region) ? get_threat_region_display_name(A.threat_region) : ""
	data["available"] = TRUE
	data["location"] = location
	data["region"] = region
	var/turf/user_turf = owner.parent ? get_turf(owner.parent) : null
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
	// 与召唤及战场边界的 get_dist 一致，跨层时仍单独显示水平格数。
	var/distance = max(abs(dx), abs(dy))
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
	data["compass_direction"] = "[direction][distance_text]（[distance] 格）"
	return data

/datum/chrono_case/proc/hunt_bearing()
	var/list/D = hunt_track_data()
	if(!D["available"])
		return D["compass_direction"]
	var/text = "[D["compass_direction"]]，[D["z_hint"]]"
	if(D["location"])
		text += "；[D["location"]]"
		if(D["region"])
			text += "（[D["region"]]）"
	return text

// 仅在分配时筛选。开战后地区危险度的波动不能让既有追缉换址。
/datum/chrono_case/proc/hunt_safe_area(area/A)
	if(!istype(A, /area/rogue/outdoors))
		return FALSE
	switch(A.threat_region)
		if(THREAT_REGION_AZURE_BASIN, THREAT_REGION_AZURE_GROVE, THREAT_REGION_ROCKHILL_BASIN, THREAT_REGION_ROCKHILL_OUTER_GROVE, THREAT_REGION_ROCKHILL_WOODS_NORTH, THREAT_REGION_ROCKHILL_WOODS_SOUTH, THREAT_REGION_DESERT_NEAR, THREAT_REGION_ISLAND)
			return TRUE
	return FALSE

/datum/chrono_case/proc/hunt_select()
	if(!can_start())
		return FALSE
	if(hunt_site_ok())
		return TRUE
	release_hunt()
	var/list/eligible = list()
	var/list/preferred = list()
	for(var/obj/effect/landmark/quest_spawner/mark in GLOB.quest_landmarks_list)
		if(QDELETED(mark) || !mark.is_available_for_quest())
			continue
		if(!(QUEST_KILL_EASY in mark.quest_type) || !hunt_safe_area(get_area(mark)))
			continue
		eligible += mark
		if(istype(mark, /obj/effect/landmark/quest_spawner/easy))
			preferred += mark
	while(preferred.len || eligible.len)
		var/list/source = preferred.len ? preferred : eligible
		var/obj/effect/landmark/quest_spawner/chosen = pick_n_take(source)
		eligible -= chosen
		var/turf/center = chosen.get_safe_spawn_turf()
		if(!center)
			continue
		if(!isopenturf(center) || center.density || !hunt_safe_area(get_area(center)))
			continue
		if(center.is_blocked_turf(exclude_mobs=TRUE))
			continue
		var/datum/chrono_case/other = side ? owner.main_case : owner.side_case
		if(other?.hunt_center && other.hunt_center.z == center.z && get_dist(center, other.hunt_center) <= 2 * CHRONO_HUNT_RADIUS)
			continue
		hunt_site = chosen
		hunt_center = center
		// 狭小死角即使能站人，也可能根本无法引出目标。
		if(!length(hunt_spawn_tiles(center, TRUE)))
			hunt_site = null
			hunt_center = null
			continue
		chosen.claimed_by = WEAKREF(src)
		hunt_idle = world.time
		return TRUE
	to_chat(owner.parent, span_warning("暂时没有可用的追缉地标。请稍后在卷轴中重新定位，已结案的章节不受影响。"))
	return FALSE

/datum/chrono_case/New(datum/component/chronomancy/C, is_side = FALSE)
	..()
	owner = C
	side = is_side

/datum/chrono_case/Destroy()
	release_hunt()
	owner = null
	return ..()

/datum/chrono_case/proc/can_start()
	if(QDELETED(owner) || owner.hunt_disabled)
		return FALSE
	if(side)
		return owner.assignment && !owner.side_complete
	return owner.hunt_stage < 3 && !owner.hunt_completed && world.time >= owner.chapter_opens
