// 参考 Bubber TheBeach 的分层方式。海面和岸线均为独立绘制的循环动画。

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

/turf/open/water/ocean/change_area(area/old_area, area/new_area)
	. = ..()
	if(water_surface && uses_ocean_sprites())
		update_icon()

/turf/open/water/ocean/update_icon()
	var/datum/water_surface/previous = water_surface
	if(!uses_ocean_sprites())
		. = ..()
		if(previous && !water_surface)
			queue_smooth_neighbors(src)
		return
	var/restoring = !!water_overlay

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
	if(restoring || (previous && previous != water_surface))
		queue_smooth_neighbors(src)

/turf/open/water/ocean/proc/tidal_sand(direction, land, environment)
	var/state = "sand"
	var/sheet = 'modular_z121/ocean/coast_sand.dmi'
	if(!ISDIAGONALDIR(direction))
		var/bend = liquid_bend(direction, land)
		state += "-[liquid_segment(direction, 4)][bend]"
		if(bend)
			sheet = bend == "-start-end" ? 'modular_z121/ocean/coast_inlet.dmi' : 'modular_z121/ocean/coast_bend.dmi'
	return liquid_edge(sheet, state, direction, 8, null, environment == "cave" ? 72 : 255)
