GLOBAL_LIST_EMPTY(teleport_stone_spawns)

/datum/mind
	var/turf/teleport_stone_origin
	var/teleport_stone_origin_role
	var/teleport_stone_prefer_landmarks = FALSE

/mob/proc/teleport_stone_role()
	if(mind?.has_antag_datum(/datum/antagonist/lich))
		return /datum/antagonist/lich
	if(mind?.has_antag_datum(/datum/antagonist/vampire/lord))
		return /datum/antagonist/vampire/lord
	var/datum/job/assigned = mind?.assigned_role
	if(istype(assigned))
		return istype(assigned, /datum/job/unassigned) ? job : assigned.title
	if(assigned == "Unassigned")
		return job
	return assigned || job

/// 常规职业优先回工作地；特殊入场和原地召唤只使用这名角色自己的落点。
/mob/proc/remember_teleport_stone_spawn(prefer_landmarks = FALSE, client/preference_source)
	if(!ishuman(src) || !mind || !isturf(loc))
		return
	mind.teleport_stone_origin = loc
	mind.teleport_stone_origin_role = teleport_stone_role()
	mind.teleport_stone_prefer_landmarks = prefer_landmarks && !SSjob.should_use_towner_spawn(src, preference_source)

// 发放装备前，开局角色和原地召唤的角色已经落位。普通晚加入和移民此时仍在等待区。
/datum/job/roguetown/equip(mob/living/carbon/human/H, visualsOnly = FALSE, announce = TRUE, latejoin = FALSE, datum/outfit/outfit_override = null, client/preference_source)
	if(!visualsOnly && H?.job == title && (!latejoin || !H.islatejoin))
		H.remember_teleport_stone_spawn(!latejoin, preference_source)
	return ..()

/obj/effect/mob_spawn/human/special(mob/M)
	. = ..()
	if(assignedrole)
		M.remember_teleport_stone_spawn()

/// 普通职业标记会在开局后删除。这里只保存地块，按开局分配职业时的顺序优先采用地图覆盖点。
/proc/cache_teleport_stone_spawns()
	var/list/spawns = list()
	for(var/obj/effect/landmark/start/marker in GLOB.start_landmarks_list)
		LAZYADDASSOCLIST(spawns, marker.name, get_turf(marker))
	for(var/role in GLOB.jobspawn_overrides)
		var/list/overrides = list()
		for(var/obj/effect/landmark/start/marker in GLOB.jobspawn_overrides[role])
			overrides |= get_turf(marker)
		if(length(overrides))
			spawns[role] = overrides
	GLOB.teleport_stone_spawns = spawns

/// 晚加入表可以存地块或座椅。只在没有个人记录、地图也无该职业标记时使用。
/datum/controller/subsystem/job/proc/GetLateJoinTurfs()
	var/list/turfs = list()
	for(var/atom/arrival in latejoin_trackers)
		turfs |= get_turf(arrival)
	return turfs

/obj/item/teleport_stone
	name = "炉石"
	desc = "一颗凝聚了奥术之力和思乡之情的石头，只要紧握四十秒，就可以将施法者传送到它到来的地点。据说离家远行的人们通常会从家中壁炉里面取走一块石头。当人们想起家乡的时候，看看身边的炉石，可以缓解思乡之情。"
	icon = 'modular_z121/items/teleport_stone.dmi'
	icon_state = "teleport_stone"
	w_class = WEIGHT_CLASS_TINY
	dropshrink = 0.75
	grid_width = 32
	grid_height = 32
	COOLDOWN_DECLARE(recall_cooldown)

/obj/item/teleport_stone/proc/find_destination(mob/living/carbon/human/traveler)
	var/role = traveler.teleport_stone_role()
	if(!role)
		return null
	var/datum/mind/mind = traveler.mind
	var/turf/origin
	if(mind && mind.teleport_stone_origin_role == role)
		origin = mind.teleport_stone_origin
		if(origin && !mind.teleport_stone_prefer_landmarks)
			return find_landing(list(origin))
	var/list/candidates
	switch(role)
		if(/datum/antagonist/lich)
			candidates = GLOB.lich_starts
		if(/datum/antagonist/vampire/lord)
			candidates = GLOB.vlord_starts
		else
			var/spawn_role = SSjob.should_use_towner_spawn(traveler) ? "Towner" : role
			candidates = GLOB.teleport_stone_spawns[spawn_role]
			if(!origin && !length(candidates) && SSjob.GetJob(spawn_role))
				candidates = SSjob.GetLateJoinTurfs()
	var/turf/destination = find_landing(candidates)
	if(!destination && origin)
		destination = find_landing(list(origin))
	return destination

/obj/item/teleport_stone/proc/is_supported_landing(turf/location)
	return isopenturf(location) && !islava(location) && (!isopenspace(location) || location.platform_atom_count > 0) && !location.is_transition_turf()

/obj/item/teleport_stone/proc/find_landing(list/candidates)
	var/static/list/carriage_barriers = list(/obj/structure/underworld/barrier)
	var/list/blocked = list()
	for(var/turf/destination in shuffle(candidates))
		if(!is_supported_landing(destination))
			continue
		var/area/spawn_area = get_area(destination)
		if(spawn_area.noteleport)
			continue
		// 旅者之梦的职业出生标记与马车屏障同格，正常入场也会落在屏障上。
		var/list/ignored_obstacles = istype(spawn_area, /area/rogue/underworld/adventurespawn/start) ? carriage_barriers : null
		if(!destination.is_blocked_turf(ignore_atoms = ignored_obstacles, type_list = TRUE))
			return destination
		blocked += destination
	// 如召唤者出生在实体血池上，或唯一标记被占用，寻找同一房间内可直接相邻的落点。
	for(var/turf/anchor in blocked)
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(anchor, direction)
			if(is_supported_landing(neighbor) && get_area(neighbor) == get_area(anchor) && !neighbor.is_blocked_turf() && anchor.Adjacent(neighbor))
				return neighbor
	return null

/obj/item/teleport_stone/attack_self(mob/user)
	if(!ishuman(user) || user.get_active_held_item() != src || user.doing)
		return
	var/mob/living/carbon/human/traveler = user
	if(!COOLDOWN_FINISHED(src, recall_cooldown))
		to_chat(traveler, span_warning("符纹仍然黯淡。还需等 [CEILING(COOLDOWN_TIMELEFT(src, recall_cooldown) / (1 SECONDS), 1)] 秒。"))
		return
	if(!find_destination(traveler))
		to_chat(traveler, span_warning("炉石感应不到可供落脚的出生点。"))
		return
	var/action_coefficient = traveler.do_after_coefficent()
	if(action_coefficient <= 0)
		return
	to_chat(traveler, span_notice("我握紧炉石，沿着发亮的螺纹回想来时的路……"))
	if(!do_after(traveler, (40 SECONDS) / action_coefficient, target = src))
		to_chat(traveler, span_warning("我的心神一散，石上的微光随之熄灭。"))
		return
	if(QDELETED(src) || traveler.get_active_held_item() != src || !COOLDOWN_FINISHED(src, recall_cooldown))
		return
	// 读条期间职业或落点可能改变，完成时按当前位置重新检查。
	var/turf/destination = find_destination(traveler)
	if(!destination || !do_teleport(traveler, destination, channel = TELEPORT_CHANNEL_MAGIC) || traveler.loc != destination)
		to_chat(traveler, span_warning("符纹闪了一下，我仍然留在原地。"))
		return
	COOLDOWN_START(src, recall_cooldown, 10 MINUTES)
	to_chat(traveler, span_notice("眼前的青光散去，我已回到熟悉的出生地。"))

// 普通、上锁及陷阱战利品宝箱共用高级战利品池；只扩充箱内这次抽取。
/obj/effect/spawner/lootdrop/general_loot_hi/Initialize(mapload)
	if(length(loot) && istype(loc, /obj/structure/closet/crate/chest))
		loot = loot.Copy()
		loot[/obj/item/teleport_stone] = 1
	return ..()
