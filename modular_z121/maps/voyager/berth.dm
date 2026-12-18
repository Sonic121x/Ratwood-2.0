// Adapted from Monkestation/Vanderlin e10440c, voyage.dm, boat_template.dm and boat_travels.dm.
// 一次停靠独占临时小艇和两个接驳端点。再次停靠同一座岛也会创建新的连接。
/datum/map_template/island_boat
	id = "voyager_island_boat"
	name = "登岸小艇"
	mappath = "_maps/map_files/voyager/island_boat.dmm"

/obj/effect/landmark/ship_marker
	name = "主船西南角"
	var/ship_size = 100

/obj/effect/landmark/ship_marker/proc/on_board(atom/thing)
	var/turf/place = get_turf(thing)
	return place && place.z >= z && place.z < z + 4 && place.x >= x && place.x < x + ship_size && place.y >= y && place.y < y + ship_size

/datum/voyager_berth
	var/datum/voyager_island/island
	var/obj/effect/landmark/boat_transfer/ship_side/ship_point
	var/obj/effect/landmark/boat_transfer/island_side/island_point
	var/turf/shore
	var/list/temporary_objects = list()
	/// 仅记录本次放艇改变的地块；离港时不覆盖此后另行铺设的地板。
	var/list/boat_floor = list()
	var/list/borders = list()
	var/list/old_alpha = list()
	var/connected = FALSE

/datum/voyager_berth/proc/connect(obj/effect/landmark/ship_marker/ship, obj/effect/landmark/boat_transfer/ship_side/point, datum/voyager_island/target)
	if(QDELETED(ship) || QDELETED(point) || QDELETED(target) || point.berth || !ship.on_board(point))
		return FALSE
	island = target
	ship_point = point
	if(!place_boat() || QDELETED(ship) || QDELETED(point) || !project_shore(ship))
		return FALSE
	ship_point.berth = src
	island_point.berth = src
	connected = TRUE
	return TRUE

/datum/voyager_berth/proc/place_boat()
	var/datum/map_template/island_boat/boat = SSmapping.map_templates["voyager_island_boat"]
	var/turf/corner = island.landing
	if(!istype(boat) || boat.width != 8 || boat.height != 5 || !corner || corner.z != island.z_level)
		return FALSE
	// 小艇的接驳点在第七列第三行，北侧通向沙滩。
	var/turf/boarding = locate(corner.x + 6, corner.y + 2, corner.z)
	shore = locate(corner.x + 6, corner.y + 5, corner.z)
	if(!boarding || !shore || !island.contains(shore) || shore.is_blocked_turf(TRUE))
		return FALSE
	var/list/footprint = boat.get_affected_turfs(corner)
	if(length(footprint) != boat.width * boat.height)
		return FALSE
	for(var/turf/tile as anything in footprint)
		if(!island.contains(tile) || !(istype(tile, /turf/open/water/ocean) || istype(tile, /turf/open/floor/rogue/sand)))
			return FALSE
		if(tile.is_blocked_turf(TRUE) || (locate(/obj/structure/voyager_boat_trim) in tile) || (locate(/obj/effect/landmark/boat_transfer) in tile))
			return FALSE
		boat_floor[tile] = list("type" = tile.type, "base" = tile.baseturfs)
	// 模板即使中途失败也要收集已创建的部件，交给 Destroy 回滚。
	var/list/bounds = boat.load(corner)
	var/points = 0
	for(var/turf/tile as anything in footprint)
		var/list/saved = boat_floor[tile]
		if(saved["type"] != tile.type)
			saved["placed"] = tile.type
		else
			boat_floor -= tile
		for(var/obj/structure/voyager_boat_trim/trim in tile)
			temporary_objects += trim
		for(var/obj/effect/landmark/boat_transfer/island_side/point in tile)
			points++
			island_point = point
			temporary_objects += point
	if(!length(bounds) || points != 1 || get_turf(island_point) != boarding || !length(boat_floor))
		return FALSE
	for(var/turf/step_tile in block(boarding, shore))
		if(step_tile.is_blocked_turf(TRUE))
			return FALSE
	return TRUE

/datum/voyager_berth/proc/project_shore(obj/effect/landmark/ship_marker/ship)
	var/list/view_size = getviewsize()
	var/depth = round(view_size[2] / 2)
	// 主船北侧留有数十格海水。投影贴近接驳点，两个取景范围都从对侧投影线后一格开始，
	// 防止两边的 mirage_holder 在 vis_contents 中互相包含。
	var/ship_edge_y = ship_point.y + 2
	var/island_edge_y = island.landing.y - 1
	for(var/offset in 0 to ship.ship_size - 3)
		var/turf/sea = locate(ship.x + 1 + offset, ship_edge_y, ship.z)
		var/turf/beach = locate(island.bottom_left.x + offset, island_edge_y, island.z_level)
		if(!sea || !beach || !ship.on_board(sea) || !island.contains(beach))
			return FALSE
		if(sea.GetComponent(/datum/component/mirage_border) || beach.GetComponent(/datum/component/mirage_border))
			return FALSE
		old_alpha[sea] = sea.alpha
		sea.alpha = 0
		var/datum/component/mirage_border/outward = sea.AddComponent(/datum/component/mirage_border, get_step(beach, NORTH), NORTH, depth)
		if(!outward)
			return FALSE
		borders += outward
		var/datum/component/mirage_border/inward = beach.AddComponent(/datum/component/mirage_border, get_step(sea, SOUTH), SOUTH, depth)
		if(!inward)
			return FALSE
		borders += inward
	return TRUE

/datum/voyager_berth/Destroy()
	// 先撤销通行权。仍在读条的角色不能从旧岛传到新岛或反向传送。
	var/was_connected = connected
	connected = FALSE
	if(ship_point?.berth == src)
		ship_point.berth = null
	if(island_point?.berth == src)
		island_point.berth = null
	QDEL_LIST(borders)
	for(var/turf/edge as anything in old_alpha)
		edge.alpha = old_alpha[edge]
	QDEL_LIST(temporary_objects)
	for(var/turf/tile as anything in boat_floor)
		var/list/saved = boat_floor[tile]
		if(tile.type != saved["placed"])
			continue
		// 离港只把小艇上的人和物品留在岛岸，不把他们召回主船。
		if(was_connected && shore && !shore.density)
			for(var/atom/movable/occupant in tile)
				if(!occupant.anchored && (isliving(occupant) || isitem(occupant)))
					occupant.forceMove(shore)
		tile.ChangeTurf(saved["type"], saved["base"])
	boat_floor = null
	old_alpha = null
	ship_point = null
	island_point = null
	island = null
	shore = null
	return ..()

/obj/effect/landmark/boat_transfer
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "travel"
	invisibility = 0
	layer = ABOVE_OPEN_TURF_LAYER
	desc = "站在这里或点击此处，即可乘小艇往返主船和岛岸。"
	var/datum/voyager_berth/berth

/obj/effect/landmark/boat_transfer/ship_side
	name = "乘艇登岛"

/obj/effect/landmark/boat_transfer/island_side
	name = "乘艇回船"

/obj/effect/landmark/boat_transfer/Destroy()
	berth = null
	return ..()

/obj/effect/landmark/boat_transfer/proc/other_side(datum/voyager_berth/trip)
	if(QDELETED(trip) || berth != trip || !trip.connected)
		return null
	var/obj/effect/landmark/boat_transfer/destination = src == trip.ship_point ? trip.island_point : trip.ship_point
	if(QDELETED(destination) || destination.berth != trip)
		return null
	return get_turf(destination)

/obj/effect/landmark/boat_transfer/attack_ghost(mob/dead/observer/user)
	if(!user.Adjacent(src))
		return
	var/turf/target = other_side(berth)
	if(target)
		user.forceMove(target)
	else
		to_chat(user, span_warning("小艇还没有靠岸。"))

/obj/effect/landmark/boat_transfer/attack_hand(mob/user)
	if(isliving(user))
		travel(user, berth)

/obj/effect/landmark/boat_transfer/Crossed(atom/movable/traveller)
	. = ..()
	if(!berth?.connected || !isliving(traveller))
		return
	var/mob/living/user = traveller
	// 与旅行点一致，避免把路过的动物或被人扔到接驳点的角色自动送走。
	if(!user.client || world.time > user.last_client_interact + 0.3 SECONDS || user.throwing || user.pulledby)
		return
	// 等待本次移动和拖拽完成后再读取两者的位置。
	addtimer(CALLBACK(src, PROC_REF(travel), user, berth), 1)

/obj/effect/landmark/boat_transfer/proc/can_board(mob/living/user, datum/voyager_berth/trip)
	if(!other_side(trip) || QDELETED(user) || !user.client || !isturf(user.loc) || !user.Adjacent(src))
		return FALSE
	if(user.incapacitated() || user.pulledby || user.buckled || user.throwing)
		return FALSE
	return !user.recent_travel || world.time >= user.recent_travel + 15 SECONDS

/obj/effect/landmark/boat_transfer/proc/travel(mob/living/user, datum/voyager_berth/trip)
	if(!other_side(trip))
		to_chat(user, span_warning("小艇还没有靠岸。"))
		return
	if(!can_board(user, trip) || user.doing)
		return
	to_chat(user, span_notice("我开始登上小艇……"))
	if(!do_after(user, 5 SECONDS, needhand = FALSE, target = src, extra_checks = CALLBACK(src, PROC_REF(can_board), user, trip)))
		return
	if(!can_board(user, trip))
		return
	var/turf/destination = other_side(trip)
	var/atom/movable/cargo = user.pulling
	if(cargo && (cargo.anchored || !isturf(cargo.loc) || !cargo.Adjacent(user)))
		to_chat(user, span_warning("我没法把拖着的东西带上小艇。"))
		return
	// 和 Ratwood 的旅行点一样，先解除跨地图会悬空的人物连接。
	for(var/mob/living/carbon/human/passenger in list(user, cargo))
		if(passenger.sexcon?.knotted_status)
			passenger.sexcon.knot_remove()
	user.recent_travel = world.time
	if(cargo)
		cargo.recent_travel = world.time
		cargo.forceMove(destination)
	user.forceMove(destination)
	if(cargo)
		user.start_pulling(cargo, supress_message = TRUE)
	log_game("[key_name(user)] 乘小艇抵达 [AREACOORD(destination)]。")
