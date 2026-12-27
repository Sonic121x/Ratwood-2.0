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
			reset_hunt_encounter()
		else
			if(hunt_inside(H) && get_dist(H, hunt_foe) <= 3)
				hunt_foe.target = H
				to_chat(H, span_notice("追缉目标「[hunt_foe.name]」就在附近，战斗进行中。"))
			else
				to_chat(H, span_notice("追缉目标「[hunt_foe.name]」已经现身，请返回地标同区九格内参战。"))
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
	var/list/places = hunt_spawn_tiles(Hturf)
	if(!length(places))
		to_chat(H, span_warning("附近没有空位。地标不变，请在地标三格内换个位置再引出目标。"))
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
	hunt_outside_since = null
	hunt_idle = world.time
	to_chat(H, span_big("追缉目标「[M.name]」已在[hunt_bearing()]现身！"))
	return TRUE

/datum/component/chronomancy/proc/hunt_spawn_tiles(turf/origin, first_only = FALSE)
	var/list/places = list()
	for(var/turf/open/floor/T in view(6, hunt_center))
		if(get_dist(T, origin) < 3 || !hunt_inside(T) || T.is_blocked_turf())
			continue
		if(time_clear(origin, T, 9))
			places += T
			if(first_only)
				break
	return places

/datum/component/chronomancy/proc/hunt_tick()
	if(hunt_disabled)
		release_hunt()
		return
	if(!hunt_site && !hunt_center && !hunt_foe)
		return
	if(!hunt_site_ok())
		to_chat(parent, span_warning("原追缉地标已失效，请使用卷轴重新定位。本章进度保留。"))
		release_hunt()
		return
	if(!hunt_foe)
		var/mob/living/H = parent
		if(H.client && H.stat != DEAD)
			hunt_idle = world.time
		else if(world.time >= hunt_idle + 15 MINUTES)
			release_hunt()
		return
	if(QDELETED(hunt_foe) || hunt_foe.stat == DEAD)
		reset_hunt_encounter()
		return
	// 击退或坠落后，留在地标旁的玩家不应让越界的目标永久占用遭遇。
	if(!hunt_inside(hunt_foe))
		if(isnull(hunt_outside_since))
			hunt_outside_since = world.time
		else if(world.time >= hunt_outside_since + 30 SECONDS)
			reset_hunt_encounter()
			to_chat(parent, span_warning("目标离开战场超过三十秒，已脱离追缉。可在原地标重新引出。"))
		return
	hunt_outside_since = null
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
		reset_hunt_encounter()
		to_chat(parent, span_warning("战场已无人停留三十秒。目标隐去，可在原地标重新引出。"))

/datum/component/chronomancy/proc/finish_hunt(mob/living/simple_animal/hostile/rogue/chrono_interferer/M)
	if(!M || QDELETED(M))
		return FALSE
	if(hunt_disabled)
		return FALSE
	if(M != hunt_foe)
		return FALSE
	if(hunt_stage >= 3 || M.chapter_num != hunt_stage + 1)
		return FALSE
	// 击退可能把目标推出边界，按参战者的位置判定结算。
	if(!hunt_center)
		return FALSE
	hunt_foe = null
	M.hunt_owner = null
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
	if(!hunt_completed)
		to_chat(parent, span_warning("本次追缉未结案。请亲自参战，并在目标死亡时存活且位于地标同区、同层九格内。可在原地标重试。"))
	return valid
