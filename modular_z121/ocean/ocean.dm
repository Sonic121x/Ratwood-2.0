// 参考 Bubber TheBeach 的分层方式。海面和岸线均为独立绘制的循环动画。
#define OCEAN_COAST_ICON 'modular_z121/ocean/coast.dmi'
#define OCEAN_SAND_ICON 'modular_z121/ocean/coast_sand.dmi'

// 温泉也继承自深海。地图指定的染色和血咒等事件沿用原水体外观。
/turf/open/water/ocean/proc/uses_ocean_sprites()
	return (type == /turf/open/water/ocean || type == /turf/open/water/ocean/deep) && water_color == initial(water_color)

/turf/open/water/ocean/proc/ocean_environment()
	// 海岸上方被遮挡时，update_see_sky() 会把区域改成地下湖。水面仍与相邻海浪拼接。
	// 首次创建地下湖时 primary_area 记的是湖区自身，之后的转换才记录原海岸。
	if(istype(loc, /area/rogue/under/lake) && (ispath(primary_area, /area/rogue/outdoors/beach) || primary_area == /area/rogue/under/lake))
		return "sea"

	// 地下海岸归在 indoors/cave，露天下水道则归在 outdoors。
	var/static/list/cave_areas = typecacheof(list(
		/area/rogue/indoors/cave,
		/area/rogue/under/cave,
		/area/rogue/under/cavewet,
		/area/rogue/under/underdark,
		/area/rogue/under/lake,
		/area/rogue/under/town/caverogue,
		/area/rogue/outdoors/caves,
		/area/rogue/outdoors/exposed/under/caves,
	))
	if(is_type_in_typecache(loc, cave_areas))
		return "cave"
	if(istype(loc, /area/rogue/outdoors) && !istype(loc, /area/rogue/outdoors/exposed/under))
		return "sea"
	return "pool"

/turf/open/water/ocean/update_icon()
	if(!uses_ocean_sprites())
		return ..()

	// DMI 从上往下分块，地图的 y 轴指向北。按坐标选帧组使相邻水格共用波峰。
	var/environment = ocean_environment()
	var/span = 5
	var/sheet = 'modular_z121/ocean/ocean.dmi'
	if(environment == "cave")
		span = 3
		sheet = 'modular_z121/ocean/ocean_cave.dmi'
	else if(environment == "pool")
		span = 2
		sheet = 'modular_z121/ocean/ocean_pool.dmi'
	var/tile = ((span - (y % span)) % span) * span + (x % span)
	var/state = "[environment][initial(water_level)]-[tile]"
	set_water_surface(sheet, state)

/turf/open/water/ocean/proc/coast_material(turf/neighbor, environment)
	if(environment == "pool")
		return "poolside"
	if(istype(neighbor, /turf/open/floor/rogue/AzureSand) || istype(neighbor, /turf/open/floor/rogue/sand) || istype(neighbor, /turf/open/floor/rogue/dunes))
		return "sand"
	if(istype(neighbor, /turf/closed/mineral) || istype(neighbor, /turf/open/floor/rogue/naturalstone) || istype(neighbor, /turf/closed/wall/mineral/rogue/stone))
		return "rock"
	// 木栈桥和其他人工岸沿只在水侧泛起细波。
	return "pier"

// 同一段动画由所有同向岸线共享。沿岸四格为一个周期，避免白沫整排同时起落。
/turf/open/water/ocean/proc/coast_appearance(style, direction, subdued, sand_edges = 0)
	var/static/list/cache = list()
	var/corner = ISDIAGONALDIR(direction)
	var/state = style
	if(corner)
		state += "-corner"
		// 四向转角帧分别指向相应方向右侧的对角格。
		direction = turn(direction, 45)
	else if(style == "sand" || style == "rock" || style == "pier")
		var/horizontal = direction & (NORTH | SOUTH)
		var/segment = horizontal ? (x % 4) : ((4 - (y % 4)) % 4)
		state += "-[segment]"
		if(style == "sand")
			// 横岸从左到右，竖岸从上到下。相邻沙岸各画半段弧，内角只出现一层白沫。
			if(sand_edges & (horizontal ? WEST : NORTH))
				state += "-start"
			if(sand_edges & (horizontal ? EAST : SOUTH))
				state += "-end"
	var/key = "[state]-[direction]-[subdued]"
	if(!cache[key])
		var/image/edge = image(icon = style == "sand" ? OCEAN_SAND_ICON : OCEAN_COAST_ICON, icon_state = state, dir = direction)
		if(style == "sand" && !corner)
			// 贴图的前八像素覆盖沙面，退潮后保留湿沙。
			edge.pixel_x = direction == EAST ? 8 : (direction == WEST ? -8 : 0)
			edge.pixel_y = direction == NORTH ? 8 : (direction == SOUTH ? -8 : 0)
		if(subdued)
			edge.alpha = 72
		cache[key] = edge.appearance
	return cache[key]

/turf/open/water/ocean/roguesmooth(adjacencies)
	if(!uses_ocean_sprites())
		return ..()
	if(!water_surface)
		return
	if(neighborlay_list)
		..(0)
	var/environment = ocean_environment()
	var/list/transitions
	var/list/shores
	var/occupied_edges = 0
	var/sand_edges = 0
	// 原有平滑掩码只包含陆地。先处理四边，再补没有直边相连的外角。
	for(var/direction in GLOB.alldirs)
		var/corner = ISDIAGONALDIR(direction)
		if(corner && (occupied_edges & direction))
			continue
		var/turf/neighbor = get_step(src, direction)
		if(!neighbor)
			continue
		if(istype(neighbor, /turf/open/water/ocean))
			var/turf/open/water/ocean/other = neighbor
			if(other.type == type || !other.uses_ocean_sprites())
				continue
			LAZYADD(transitions, coast_appearance(environment, direction, FALSE))
		else
			if(corner)
				if(environment == "pool" || !is_type_in_list(neighbor, canSmoothWith))
					continue
			else if(!(adjacencies & (1 << direction)))
				continue
			var/material = coast_material(neighbor, environment)
			if(!corner && material == "sand")
				sand_edges |= direction
			else
				LAZYADD(shores, coast_appearance(material, direction, environment == "cave"))
		if(!corner)
			occupied_edges |= direction
	// 只合并两侧都临沙的内角。岩岸、栈桥和深浅水分界也占边，但不参与沙滩转角。
	if(sand_edges)
		for(var/direction in GLOB.cardinals)
			if(sand_edges & direction)
				LAZYADD(shores, coast_appearance("sand", direction, environment == "cave", sand_edges))
	compose_water_top(transitions, shores)

#undef OCEAN_SAND_ICON
#undef OCEAN_COAST_ICON
