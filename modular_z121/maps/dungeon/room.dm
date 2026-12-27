// 仅带机关和守卫的房间需要绑定组件。抽取仍走 /room，避免把中间类型当成额外的抽取类别。
/datum/map_template/dungeon/room/z121_interactive
	abstract_type = /datum/map_template/dungeon/room/z121_interactive
	type_weight = 0

/datum/map_template/dungeon/room/z121_interactive/load(turf/T, centered = FALSE)
	. = ..()
	if(!.)
		return

	// 模板对象会重复使用，下面的坐标和组件只属于本次放置。
	var/list/bounds = .
	var/turf/start = locate(bounds[MAP_MINX], bounds[MAP_MINY], bounds[MAP_MINZ])
	var/turf/end = locate(bounds[MAP_MAXX], bounds[MAP_MAXY], bounds[MAP_MAXZ])
	var/list/room_tiles = block(start, end)
	var/obj/effect/z121_tomb_controller/controller
	for(var/turf/tile as anything in room_tiles)
		for(var/obj/effect/z121_tomb_controller/candidate in tile)
			if(controller)
				log_mapping("地城模板 [id] 存在多个房间控制器 [AREACOORD(tile)]")
				return .
			controller = candidate
	if(!controller)
		log_mapping("地城模板 [id] 缺少房间控制器 [AREACOORD(start)]")
		return .
	controller.set_room_tiles(room_tiles)

/obj/effect/z121_tomb_controller
	parent_type = /obj/effect/abstract
	name = "墓室控制器"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/list/pending_tiles
	var/late_ready = FALSE

/obj/effect/z121_tomb_controller/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

// 开局先载图后初始化，回合中加载则可能在 load() 返回前已完成 LateInitialize。
/obj/effect/z121_tomb_controller/LateInitialize()
	. = ..()
	late_ready = TRUE
	if(pending_tiles)
		set_room_tiles(pending_tiles)

/obj/effect/z121_tomb_controller/proc/set_room_tiles(list/room_tiles)
	if(!late_ready)
		pending_tiles = room_tiles
		return
	pending_tiles = null
	if(!bind_room(room_tiles))
		log_mapping("墓室 [type] 组件配置无效 [AREACOORD(src)]")

/obj/effect/z121_tomb_controller/proc/bind_room(list/room_tiles)
	return FALSE

/obj/effect/z121_tomb_controller/Destroy()
	pending_tiles = null
	return ..()
