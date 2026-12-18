// Adapted from Monkestation/Vanderlin e10440c, code/controllers/subsystem/voyage.dm.
// 只登记已经生成的岛。地形与矿脉属于整局，接驳艇仅属于一次停靠。
GLOBAL_LIST_EMPTY(voyager_islands)

/area/rogue/outdoors/beach/voyager
	name = "远航海岸"
	first_time_text = "远航海岸"
	detail_text = "海浪拍打着沙岸，远处的海雾遮住了地平线。"

/area/rogue/under/cave/voyager
	name = "海岛洞穴"
	first_time_text = "海岛洞穴"
	detail_text = "潮声隔着岩壁从头顶传来。"

/area/rogue/under/tomb/voyager
	name = "马西奥斯碎片"
	first_time_text = "马西奥斯碎片"
	detail_text = "长梯的尽头是一片埋在岛屿深处的遗迹。"

/turf/closed/voyager_base
	parent_type = /turf/closed/basic

/turf/closed/sea_fog
	parent_type = /turf/closed/dungeon_void
	name = "海雾"
	desc = "浓雾深处已分不清方向。"
	baseturfs = /turf/closed/sea_fog

/obj/effect/landmark/terrain_generation_marker
	name = "海岛西南角"

/obj/effect/landmark/settlement_road_node
	name = "聚落路口"

/obj/effect/landmark/settlement_mob_spawn
	name = "聚落居民出生点"

/obj/structure/flora/roguegrass/bush/voyager_berry
	name = "黑莓丛"
	bushtype = /obj/item/reagent_containers/food/snacks/grown/fruit/blackberry

/obj/structure/flora/roguegrass/bush/voyager_berry/strawberry
	name = "草莓丛"
	bushtype = /obj/item/reagent_containers/food/snacks/grown/fruit/strawberry

// 碎片入口跨两层，直接连接模板内的出口。通行沿用 Ratwood 的攀梯、读条和拖带规则。
/obj/structure/island_ascent
	parent_type = /obj/structure/ladder
	name = "通往岛面的长梯"
	resistance_flags = INDESTRUCTIBLE

/obj/structure/island_descent
	parent_type = /obj/structure/ladder
	name = "通往地下遗迹的长梯"
	resistance_flags = INDESTRUCTIBLE

/datum/voyager_island
	var/turf/bottom_left
	var/turf/top_right
	var/turf/landing
	var/z_level
	var/const/island_size = 100
	var/island_id
	var/island_name
	var/difficulty
	var/biome
	var/nav_x
	var/nav_y
	var/matthios_fragment = FALSE
	var/list/ore_types_upper = list()
	var/list/ore_types_lower = list()

/datum/voyager_island/New(obj/effect/landmark/terrain_generation_marker/marker, level)
	. = ..()
	bottom_left = locate(marker.x + 1, marker.y + 1, marker.z)
	z_level = marker.z + 2
	top_right = locate(marker.x + island_size - 2, marker.y + island_size - 2, z_level)
	island_id = "island_[marker.x]_[marker.y]_[z_level]"
	difficulty = level
	// 与原图一样，每个岛位独立选择生物群系，首座岛必有马西奥斯碎片。
	var/static/list/weights = list("Plains" = 100, "Desert" = 20, "Tundra" = 80, "Fleshy" = 40)
	biome = pickweight(weights)
	island_name = voyager_island_name(biome, difficulty, length(GLOB.voyager_islands) + 1)
	matthios_fragment = !length(GLOB.voyager_islands) || prob(30)

/datum/voyager_island/proc/contains(atom/thing)
	// 角色也可能在柜子、棺材或其他容器里。
	while(ismovableatom(thing))
		thing = thing.loc
	var/turf/place = thing
	return isturf(place) && place.z >= bottom_left.z && place.z <= z_level + 1 && place.x >= bottom_left.x && place.x <= top_right.x && place.y >= bottom_left.y && place.y <= top_right.y

/datum/voyager_island/proc/try_position(candidate_x, candidate_y)
	// 留出两个半径为 30 的停靠圈，手动驾驶时不会同时进入两座岛的范围。
	for(var/datum/voyager_island/other as anything in GLOB.voyager_islands)
		if((candidate_x - other.nav_x)**2 + (candidate_y - other.nav_y)**2 <= 60**2)
			return FALSE
	nav_x = candidate_x
	nav_y = candidate_y
	return TRUE

/datum/voyager_island/proc/place_on_chart()
	for(var/attempt in 1 to 100)
		if(try_position(rand(-750, 750), rand(-750, 750)))
			return TRUE
	for(var/column = -750, column <= 750, column += 75)
		for(var/row = -750, row <= 750, row += 75)
			if(try_position(column, row))
				return TRUE
	return FALSE

/datum/controller/subsystem/mapping/proc/generate_voyager_islands()
	var/list/weights = list()
	var/area/rogue/under/cave/voyager/caves = GLOB.areas_by_type[/area/rogue/under/cave/voyager] || new /area/rogue/under/cave/voyager
	// 地标会在加载模板时增删。先取快照，且忽略预编译图层中的标记。
	for(var/obj/effect/landmark/terrain_generation_marker/marker in GLOB.landmarks_list.Copy())
		if(marker.z < station_start)
			continue
		if(!length(weights))
			weights = list("0" = 1, "1" = 10, "2" = 10, "3" = 10, "4" = 10)
		var/level = pickweightAllowZero(weights)
		var/datum/voyager_island/island = new(marker, text2num(level))
		qdel(marker)
		if(!island.bottom_left || !island.top_right || island.z_level + 1 > world.maxz)
			log_world("远航岛位 [island.island_id] 不具备完整的四层空间。")
		else if(!island.place_on_chart())
			log_world("远航岛位 [island.island_id] 找不到可用的海图坐标。")
		else if(island.generate(caves))
			weights -= level
			GLOB.voyager_islands += island
			log_world("远航 [island.island_id] [island.island_name] 已生成，海图坐标（[island.nav_x]，[island.nav_y]）。")
			continue
		else
			log_world("远航岛位 [island.island_id] 生成失败，未加入海图。")
		qdel(island)
	if(length(GLOB.voyager_islands) != 11)
		log_world("远航只登记了 [length(GLOB.voyager_islands)] 座岛，应有 11 座。请检查主图和两组群岛附图。")
