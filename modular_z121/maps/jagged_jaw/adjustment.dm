// 朝圣城以岩丘编制为基础，荒野与商路沿用五区地图的默认任务配置。
/datum/map_adjustment/template/rockhill/pilgrim
	map_file_name = "jagged_jaw.dmm"
	realm_name = "朝圣城"
	threat_regions = list(
		THREAT_REGION_AZURE_BASIN,
		THREAT_REGION_AZURE_GROVE,
		THREAT_REGION_TERRORBOG,
		THREAT_REGION_AZUREAN_COAST,
		THREAT_REGION_MOUNT_DECAP
	)
	trade_region_swaps = null
	towner_quest_regions = null
	blockade_route_map = null

/datum/map_adjustment/template/rockhill/pilgrim/job_change()
	var/list/removed_jobs = list(
		/datum/job/roguetown/baron,
		/datum/job/roguetown/baron_retainer,
		/datum/job/roguetown/vanguard,
	)
	blacklist |= removed_jobs
	slot_adjust[/datum/job/roguetown/guardsman] = 8
	slot_adjust[/datum/job/roguetown/watchcaptain] = 1
	title_adjust[/datum/job/roguetown/watchcaptain] = list(display_title = "城卫队长")
	tutorial_adjust[/datum/job/roguetown/guardsman] = replacetext(/datum/job/roguetown/guardsman::tutorial, "守望队长", "城卫队长")
	tutorial_adjust[/datum/job/roguetown/marshal] = replacetext(tutorial_adjust[/datum/job/roguetown/marshal], "守望队长", "城卫队长")
	tutorial_adjust[/datum/job/roguetown/warden] = "你听从守林总长的指挥，深入下城区以南的荒野侦察，清剿危险的野兽，护送旅人。守住南部要塞，保障道路畅通。执法官或王权征召时，你还须协助驻军守卫朝圣城。"
	tutorial_adjust[/datum/job/roguetown/wardenmaster] = "你率领守林人巡逻下城区和城墙以南的荒野，守卫南部要塞。派出斥候探明险情，清除威胁城外道路的野兽与匪徒，听从执法官与王权的调遣。"
	. = ..()
	// 男爵和家臣即使没有剩余名额，默认也会出现在迟到菜单中。
	for(var/job_type in removed_jobs)
		var/datum/job/removed_job = SSjob.GetJobType(job_type)
		removed_job.always_show_on_latechoices = FALSE

// 子职业详情直接读取自身的教程，不经过岗位的 tutorial_adjust。
/datum/advclass/guardsman/cityguard/New()
	. = ..()
	if(SSmapping?.current_map?.map_name == "Pilgrim")
		tutorial = replacetext(tutorial, "守望队长", "城卫队长")

// 原图只对少数壁炉和火把架设置此标志。保留未点燃火源的手动点燃途径。
/obj/machinery/light/rogue/var/roundstart_forbid = FALSE

/obj/structure/standingbell/var/specific_location

// 原生出生地标名与可选职业的内部 title 不一致，专用地标避免改变旧地图。
/obj/effect/landmark/start/rockhillslaver/pilgrim
	name = "Slaver"
	jobspawn_override = list("Slaver")
	delete_after_roundstart = FALSE

/obj/effect/landmark/start/rockhillslave/pilgrim
	name = "Slave"
	delete_after_roundstart = FALSE

// 开局按职业名逐个分配空位，之后再供晚加入使用，避免随机覆盖把多人送到同一格。
/obj/effect/landmark/start/rockhillslave/pilgrim/after_round_start()
	. = ..()
	jobspawn_override = list(name)
	LAZYADDASSOCLIST(GLOB.jobspawn_overrides, name, src)

// 梦者沿用各自的职业名和出生覆盖，迟到时仍从深渊圣所进入。
/obj/effect/landmark/start/painter/pilgrim
	delete_after_roundstart = FALSE

/obj/effect/landmark/start/dreamer_herald/pilgrim
	delete_after_roundstart = FALSE

/obj/effect/landmark/start/dreamer_maris/pilgrim
	delete_after_roundstart = FALSE

// 开局和迟到都会随机选取覆盖地标。多人岗位抽到有人站的格子时，优先用同职业的空位。
/obj/effect/landmark/start/proc/try_other_dreamer_start(mob/M, buckle)
	if(!(locate(/mob/living) in loc))
		return FALSE
	for(var/obj/effect/landmark/start/spot in GLOB.jobspawn_overrides[name])
		if(locate(/mob/living) in spot.loc)
			continue
		spot.JoinPlayerHere(M, buckle)
		return TRUE
	return FALSE

/obj/effect/landmark/start/dreamer_herald/pilgrim/JoinPlayerHere(mob/M, buckle)
	if(!try_other_dreamer_start(M, buckle))
		return ..()

/obj/effect/landmark/start/dreamer_maris/pilgrim/JoinPlayerHere(mob/M, buckle)
	if(!try_other_dreamer_start(M, buckle))
		return ..()

// 镇民和居民共用大厅的座位。满座时只沿同层通道找空地，避免把后来的人都叠在第一张椅子上。
/obj/effect/landmark/start/villager/JoinPlayerHere(mob/M, buckle)
	if(SSmapping?.current_map?.map_name != "Pilgrim" || !(locate(/mob/living) in loc))
		return ..()

	var/area/hall = get_area(src)
	var/list/queue = list()
	for(var/obj/effect/landmark/start/villager/seat in GLOB.start_landmarks_list)
		if(seat.z == z && get_area(seat) == hall)
			queue |= get_turf(seat)

	for(var/i = 1; i <= length(queue); i++)
		var/turf/current = queue[i]
		for(var/turf/open/floor/spot in get_adjacent_open_turfs(current))
			if((spot in queue) || get_area(spot) != hall || is_blocked_turf(spot, TRUE))
				continue
			if((locate(/obj/structure/stairs) in spot) || (locate(/obj/structure/fluff/railing) in spot) || !current.Adjacent(spot))
				continue
			if(!(locate(/mob/living) in spot))
				return spot.JoinPlayerHere(M, FALSE)
			queue += spot
	return ..()
