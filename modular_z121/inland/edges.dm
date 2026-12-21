// 材质由相邻地格决定。空域、水和危险液体在各自的接缝逻辑中处理。
/turf/proc/liquid_bank_material()
	var/static/list/materials = list()
	if(materials[type])
		return materials[type]
	var/material
	if(istype(src, /turf/open/floor/rogue/underworld/space))
		return null
	if(istype(src, /turf/open/floor/rogue/sand) || istype(src, /turf/open/floor/rogue/AzureSand) || istype(src, /turf/open/floor/rogue/dunes) || istype(src, /turf/open/floor/dune))
		material = "sand"
	else if(istype(src, /turf/open/floor/rogue/dirt))
		material = "mud"
	else if(istype(src, /turf/open/floor/rogue/metal) || istype(src, /turf/closed/wall/mineral/rogue/pipe))
		material = "metal"
	else if(istype(src, /turf/closed/mineral) || istype(src, /turf/open/floor/rogue/naturalstone) || istype(src, /turf/open/floor/rogue/volcanic))
		material = "rock"
	else if(istype(src, /turf/open/floor/rogue/snow) || istype(src, /turf/open/floor/rogue/snowrough) || istype(src, /turf/open/floor/rogue/snowpatchy) || istype(src, /turf/open/floor/rogue/dark_ice))
		material = "rock"
	else
		var/static/list/grasses = typecacheof(list(
			/turf/open/floor/rogue/grass, /turf/open/floor/rogue/grasscold, /turf/open/floor/rogue/grassgrey,
			/turf/open/floor/rogue/grassyel, /turf/open/floor/rogue/grassred, /turf/open/floor/rogue/grasspurple,
			/turf/open/floor/rogue/desert_grass, /turf/open/floor/rogue/hay,
		))
		var/static/list/timber = typecacheof(list(
			/turf/open/floor/rogue/wood, /turf/open/floor/rogue/woodturned, /turf/open/floor/rogue/ruinedwood,
			/turf/open/floor/rogue/twig, /turf/closed/wall/mineral/rogue/wood,
			/turf/closed/wall/mineral/rogue/wooddark, /turf/closed/wall/mineral/rogue/decowood,
		))
		if(is_type_in_typecache(src, grasses))
			material = "grass"
		else if(is_type_in_typecache(src, timber))
			material = "wood"
		else if(istype(src, /turf/open/floor) || istype(src, /turf/closed))
			material = "brick"
		else
			return null
	materials[type] = material
	return material

// 贴图横向从左到右、纵向从上到下。两条边按同一组标记各画半个内角。
/turf/open/proc/liquid_segment(direction, span = 3)
	return (direction & (NORTH | SOUTH)) ? (x % span) : ((span - (y % span)) % span)

/proc/liquid_bend(direction, land)
	var/horizontal = direction & (NORTH | SOUTH)
	var/suffix = ""
	if(land & (horizontal ? WEST : NORTH))
		suffix += "-start"
	if(land & (horizontal ? EAST : SOUTH))
		suffix += "-end"
	return suffix

// 水纹附在固定的水面上层，熔岩和酸液直接附在地格。缓存里不保存地格引用。
/turf/open/proc/liquid_edge(sheet, state, direction, reach = 0, tint = null, strength = 255)
	var/static/list/cache = list()
	var/on_pool = istype(src, /turf/open/lava)
	if(ISDIAGONALDIR(direction))
		state += "-corner"
		direction = turn(direction, 45)
		reach = 0
	var/key = "[sheet]|[state]|[direction]|[reach]|[tint]|[strength]|[on_pool]"
	if(!cache[key])
		var/image/edge = image(icon = sheet, icon_state = state, dir = direction)
		if(on_pool)
			edge.plane = FLOAT_PLANE
			edge.layer = sheet == 'modular_z121/molten/contact.dmi' ? ABOVE_OPEN_TURF_LAYER + 0.001 : HIGH_TURF_LAYER
		edge.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		edge.pixel_x = direction == EAST ? reach : (direction == WEST ? -reach : 0)
		edge.pixel_y = direction == NORTH ? reach : (direction == SOUTH ? -reach : 0)
		edge.color = tint
		edge.alpha = strength
		cache[key] = edge.appearance
	return cache[key]

/turf/open/proc/liquid_spill(turf/gap, direction, style, tint = null, strength = 255)
	var/sheet = istype(src, /turf/open/lava) ? 'modular_z121/inland/spill_hazard.dmi' : 'modular_z121/inland/spill_water.dmi'
	if(style == "river")
		sheet = 'modular_z121/inland/spill_river.dmi'
	var/state = style
	if(!ISDIAGONALDIR(direction))
		// 瀑布物件的图像比所在格高一格。已有水柱时只画起流处，不叠加第二道水帘。
		var/turf/south = get_step(gap, SOUTH)
		var/obj/effect/waterfall/here = locate() in gap
		var/obj/effect/waterfall/below = south ? (locate(/obj/effect/waterfall) in south) : null
		if((here && here.pixel_y == 0) || (below && below.pixel_y == 32))
			state += "-lip"
		else
			state += "-[liquid_segment(direction)]"
	return liquid_edge(sheet, state, direction, 8, tint, strength)

/turf/open/proc/shore_appearance(material, direction, land, environment)
	if(material == "sand" && environment && environment != "pool")
		var/turf/open/water/ocean/sea = src
		return sea.tidal_sand(direction, land, environment)
	// 按材质加载，不让单一岸边同时请求整套建筑或野外动画。
	var/static/list/sheets = list(
		"grass" = 'modular_z121/inland/shore_natural.dmi',
		"mud" = 'modular_z121/inland/shore_mud.dmi',
		"rock" = 'modular_z121/inland/shore_mineral.dmi',
		"sand" = 'modular_z121/inland/shore_sand.dmi',
		"wood" = 'modular_z121/inland/shore_wood.dmi',
		"metal" = 'modular_z121/inland/shore_metal.dmi',
		"brick" = 'modular_z121/inland/shore_built.dmi',
	)
	var/reach = 0
	switch(material)
		if("grass", "mud", "sand")
			reach = 5
		if("rock")
			reach = 2
	var/state = material
	if(!ISDIAGONALDIR(direction))
		state += "-[liquid_segment(direction)][liquid_bend(direction, land)]"
	var/tint
	if(istype(src, /turf/open/water/river))
		var/turf/open/water/river/stream = src
		if(stream.inland_surface != "curse")
			tint = "#aeb6ae"
	else if(istype(src, /turf/open/rebound))
		tint = "#92afcf"
	return liquid_edge(sheets[material], state, direction, reach, tint, environment == "cave" ? 155 : 255)

/turf/open/water/proc/water_spill(turf/gap, direction, environment)
	if(environment)
		return liquid_spill(gap, direction, environment == "pool" ? "lake" : "sea", null, environment == "cave" ? 150 : 255)
	var/style = "lake"
	var/tint
	if(istype(src, /turf/open/water/river))
		style = "river"
	switch(inland_surface)
		if("swamp", "bog", "redbog", "waste")
			style = "swamp"
		if("muddy", "murk")
			tint = "#f1ba84"
		if("bluepond")
			tint = "#89b3ff"
	if(inland_surface == "redbog" || water_color == "#C80000" || inland_surface == "blood")
		tint = "#ff5751"
	return liquid_spill(gap, direction, style, tint)

// 转弯与混色保留原有的双侧渐变。只有河流一侧绘制河口碎浪或沼泽漂浮物。
/turf/open/water/proc/water_join(turf/open/water/other, direction, environment)
	if(environment)
		if(!istype(other, /turf/open/water/ocean) || other.type == type)
			return
		var/turf/open/water/ocean/sea = other
		if(!sea.uses_ocean_sprites())
			return
		return liquid_edge('modular_z121/ocean/coast.dmi', environment, direction)
	var/style
	var/extra
	var/is_river = istype(src, /turf/open/water/river)
	if(other.inland_surface == inland_surface)
		if(!is_river || other.dir == dir)
			return
		style = "turn"
	else if(!other.inland_profile)
		style = "mouth"
	else
		style = other.water_reagent == water_reagent ? "mix" : "line"
	var/tint = other.inland_tone()
	if(style == "mouth" && istype(other, /turf/open/water/ocean))
		var/turf/open/water/ocean/sea = other
		if(sea.uses_ocean_sprites() && sea.ocean_environment() == "sea")
			if(is_river && inland_surface != "curse")
				tint = sea.type == /turf/open/water/ocean/deep ? "#1b4f71" : "#34858e"
				extra = "delta"
			else
				return list(inland_edge(style, direction, tint), inland_edge("estuary", direction))
	else if(is_river && istype(other, /turf/open/water/swamp))
		extra = "marsh"
	var/base = inland_edge(style, direction, tint)
	if(!extra || ISDIAGONALDIR(direction))
		return base
	var/sheet = extra == "delta" ? 'modular_z121/inland/confluence.dmi' : 'modular_z121/inland/crossflow.dmi'
	return list(base, liquid_edge(sheet, "[extra]-[liquid_segment(direction)]", direction, 4))

/turf/open/proc/smooth_water_edges()
	var/turf/open/water/water = istype(src, /turf/open/water) ? src : null
	if(water && neighborlay_list)
		roguesmooth(0)
	var/environment
	if(istype(src, /turf/open/water/ocean) && !water.inland_surface)
		var/turf/open/water/ocean/sea = src
		environment = sea.ocean_environment()
	var/list/joins
	var/list/banks
	var/occupied = 0
	var/land = 0
	// 四边先于四角。空域和危险液体也占边，避免把斜对面的岸线补到水帘上。
	for(var/direction in GLOB.alldirs)
		var/corner = ISDIAGONALDIR(direction)
		if(corner && (occupied & direction))
			continue
		var/turf/neighbor = get_step(src, direction)
		if(!neighbor)
			continue
		if(istype(neighbor, /turf/open/water))
			var/turf/open/water/other = neighbor
			if(other.type == type && (environment || (other.inland_surface == water.inland_surface && other.dir == dir)))
				continue
			var/join = water ? water.water_join(other, direction, environment) : liquid_edge('modular_z121/inland/crossflow.dmi', "mix", direction, 0, other.inland_tone())
			if(!join)
				continue
			LAZYADD(joins, join)
		else if(istype(neighbor, /turf/open/transparent/openspace))
			var/spill = water ? water.water_spill(neighbor, direction, environment) : liquid_spill(neighbor, direction, "lake", "#92afcf")
			LAZYADD(banks, spill)
		else if(istype(neighbor, /turf/open/lava))
			// 接触线仅由危险液体侧绘制。
			if(!corner)
				occupied |= direction
			continue
		else
			var/material = neighbor.liquid_bank_material()
			if(!material)
				continue
			if(corner)
				LAZYADD(banks, shore_appearance(material, direction, land, environment))
			else
				land |= direction
		if(!corner)
			occupied |= direction

	// 两侧材质可以不同。选帧前先收齐所有陆地边，确保每个内角只有一条弧线。
	if(land)
		for(var/direction in GLOB.cardinals)
			if(!(land & direction))
				continue
			var/turf/neighbor = get_step(src, direction)
			var/material = neighbor.liquid_bank_material()
			LAZYADD(banks, shore_appearance(material, direction, land, environment))
			var/detail = water?.bank_detail(material)
			if(detail)
				LAZYADD(banks, water.inland_edge(detail, direction))
	if(water)
		water.compose_water_top(joins, banks)
	else
		var/turf/open/rebound/current = src
		current.compose_current(joins, banks)
