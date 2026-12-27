/datum/component/chronomancy/proc/activate_hunt(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || H.stat == DEAD)
		return FALSE
	if(hunt_disabled)
		return FALSE
	if(hunt_stage >= 3 || hunt_completed)
		return FALSE
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return FALSE
	if(hunt_foe && !QDELETED(hunt_foe))
		if(hunt_foe.stat == DEAD)
			release_hunt()
		else
			if(hunt_inside(H) && get_dist(H, hunt_foe) <= 3)
				hunt_foe.target = H
				to_chat(H, span_notice("追缉目标「[hunt_foe.name]」就在附近，战斗进行中。"))
			else
				to_chat(H, span_notice("追缉目标「[hunt_foe.name]」已在[hunt_bearing()]现身，战斗中请回到目标三格内。"))
			return TRUE
	var/site_existed = (hunt_site && !QDELETED(hunt_site) && hunt_site_ok())
	if(!site_existed)
		hunt_select()
		if(!hunt_site || QDELETED(hunt_site) || !hunt_site_ok())
			to_chat(H, span_warning("无法在此处锁定追缉坐标。"))
			return FALSE
		hunt_idle = world.time
		to_chat(H, span_notice("追缉卷轴锁定了[hunt_bearing()]。抵达目标三格内可引出目标。"))
	var/turf/Hturf = get_turf(H)
	if(!Hturf || !hunt_center || !hunt_inside(H) || get_dist(Hturf, hunt_center) > 3)
		if(site_existed)
			to_chat(H, span_notice("追缉地标位于[hunt_bearing()]。抵达目标三格内可引出目标。"))
		return TRUE
	var/list/places = list()
	for(var/turf/open/floor/T in view(6, hunt_center))
		if(T.is_blocked_turf())
			continue
		if(!time_clear(H, T, 9))
			continue
		if(get_dist(T, Hturf) < 3)
			continue
		if(!hunt_inside(T))
			continue
		places += T
	if(!length(places))
		release_hunt()
		to_chat(H, span_warning("附近没有可供追缉目标现身的位置，请重新展开追缉卷轴。"))
		return FALSE
	var/turf/spawn_turf = pick(places)
	var/mobtype = /mob/living/simple_animal/hostile/rogue/chrono_interferer
	if(hunt_stage == 1)
		mobtype = /mob/living/simple_animal/hostile/rogue/chrono_interferer/hound
	else if(hunt_stage == 2)
		mobtype = /mob/living/simple_animal/hostile/rogue/chrono_interferer/renegade
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/M = new mobtype(spawn_turf)
	M.hunt_owner = src
	M.chapter_num = hunt_stage + 1
	M.target = H
	hunt_foe = M
	hunt_idle = world.time
	to_chat(H, span_big("追缉目标「[M.name]」已在[hunt_bearing()]现身！"))
	return TRUE

/datum/component/chronomancy/proc/hunt_tick()
	if(hunt_disabled)
		release_hunt()
		return
	if(!hunt_site && !hunt_foe)
		return
	if(!hunt_site || QDELETED(hunt_site) || !hunt_site_ok())
		release_hunt()
		return
	if(!hunt_center || QDELETED(hunt_center))
		release_hunt()
		return
	if(!hunt_foe)
		if(world.time >= hunt_idle + 15 MINUTES)
			release_hunt()
		return
	if(QDELETED(hunt_foe) || hunt_foe.stat == DEAD)
		release_hunt()
		return
	var/has_living = FALSE
	for(var/mob/living/L in range(9, hunt_center))
		if(L.stat == DEAD)
			continue
		if(!L.client)
			continue
		if(!hunt_inside(L))
			continue
		has_living = TRUE
		break
	if(has_living)
		hunt_idle = world.time
	else if(world.time >= hunt_idle + 30 SECONDS)
		release_hunt()

/datum/component/chronomancy/proc/finish_hunt(mob/living/simple_animal/hostile/rogue/chrono_interferer/M)
	if(!M || QDELETED(M))
		return FALSE
	if(hunt_disabled)
		return FALSE
	if(M != hunt_foe)
		return FALSE
	if(hunt_stage >= 3 || M.chapter_num != hunt_stage + 1)
		return FALSE
	if(!hunt_center || !hunt_inside(M))
		return FALSE
	hunt_foe = null
	var/valid = FALSE
	var/list/qualified = list()
	for(var/mob/living/L in M.contributors)
		if(!L || QDELETED(L) || !isliving(L) || L.stat == DEAD)
			continue
		if(!L.client)
			continue
		if(!hunt_inside(L))
			continue
		var/datum/component/chronomancy/C = L.GetComponent(/datum/component/chronomancy)
		if(!C || QDELETED(C))
			continue
		if(C.hunt_disabled)
			continue
		if(C.hunt_completed)
			continue
		if(C.hunt_stage + 1 != M.chapter_num)
			continue
		qualified += C
	for(var/datum/component/chronomancy/C in qualified)
		if(C.mark_hunt_completed())
			valid = TRUE
	release_hunt()
	return valid
