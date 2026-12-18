// Adapted from Monkestation/Vanderlin e10440c, code/modules/mapping/voyage/{island,caves,settlements}.
// 取样以岛内坐标为准。网格多留一行和一列供边缘插值使用。
/datum/voyager_noise
	var/list/grid = list()
	var/spacing
	var/stride

/datum/voyager_noise/New(cell_size)
	. = ..()
	spacing = cell_size
	stride = round(97 / spacing) + 2
	for(var/index in 1 to stride * stride)
		grid += rand(-100, 100)

/datum/voyager_noise/proc/sample(column, row)
	var/cell_x = round(column / spacing)
	var/cell_y = round(row / spacing)
	var/u = column / spacing - cell_x
	var/v = row / spacing - cell_y
	u = u * u * (3 - 2 * u)
	v = v * v * (3 - 2 * v)
	var/index = 1 + cell_x + cell_y * stride
	var/south = grid[index] * (1 - u) + grid[index + 1] * u
	var/north = grid[index + stride] * (1 - u) + grid[index + stride + 1] * u
	return south * (1 - v) + north * v

/datum/voyager_island/proc/tile_at(column, row, layer_offset = 0)
	return locate(bottom_left.x + column, bottom_left.y + row, z_level + layer_offset)

// 生成阶段在 SSatoms 之前，与 reader.dm 载入新图层的方式一致。每个模板须完整落在本岛内。
/datum/voyager_island/proc/place_feature(file_name, column, row, layer_offset, list/reserved)
	var/file_path = "_maps/templates/voyager_features/[file_name].dmm"
	if(!fexists(file_path))
		log_world("远航 [island_id] 找不到模板 [file_path]。")
		return FALSE
	var/datum/parsed_map/feature = new(file(file_path))
	var/list/size = feature.bounds
	var/turf/origin = tile_at(column, row, layer_offset)
	if(!size || !contains(origin))
		return FALSE
	var/turf/end = locate(origin.x + size[MAP_MAXX] - 1, origin.y + size[MAP_MAXY] - 1, origin.z + size[MAP_MAXZ] - 1)
	if(!contains(end))
		return FALSE
	var/list/footprint = block(origin, end)
	for(var/turf/tile as anything in footprint)
		if(reserved[tile])
			return FALSE
	if(!feature.load(origin.x, origin.y, origin.z, no_changeturf = TRUE))
		log_world("远航 [island_id] 无法载入模板 [file_path]。")
		return FALSE
	for(var/turf/tile as anything in footprint)
		reserved[tile] = TRUE
	return TRUE

/datum/voyager_island/proc/generate(area/caves)
	if(!istype(bottom_left, /turf/closed/voyager_base) || !istype(top_right, /turf/open/transparent/openspace))
		log_world("远航 [island_id] 的底图已被占用。")
		return FALSE
	var/list/reserved = list()
	generate_underground(caves)
	generate_coast()
	if(!connect_caves(reserved))
		return FALSE
	if(!generate_features(reserved))
		return FALSE
	populate(reserved)
	landing = tile_at(42, 10)
	return istype(landing, /turf/open/water/ocean) && istype(tile_at(48, 15), /turf/open/floor/rogue/sand)

/datum/voyager_island/proc/generate_underground(area/caves)
	var/list/ores = list(
		/turf/closed/mineral/rogue/iron, /turf/closed/mineral/rogue/copper,
		/turf/closed/mineral/rogue/tin, /turf/closed/mineral/rogue/coal,
		/turf/closed/mineral/rogue/salt, /turf/closed/mineral/rogue/gold,
		/turf/closed/mineral/rogue/silver, /turf/closed/mineral/rogue/gem,
		/turf/closed/mineral/rogue/cinnabar, /turf/closed/mineral/rogue/elementalmote,
	)
	for(var/depth in -2 to -1)
		var/datum/voyager_noise/rock = new(6)
		for(var/column in 0 to 97)
			for(var/row in 0 to 97)
				var/turf/tile = tile_at(column, row, depth)
				caves.contents.Add(tile)
				if(matthios_fragment)
					new /turf/closed/dungeon_void(tile)
					continue
				// 长梯前留一条贯通的坑道，天然洞室从两侧接入。
				if(abs(column - 48) > 1 && abs(row - 39) > 1 && rock.sample(column, row) > -15)
					new /turf/closed/mineral/rogue(tile)
				else if(depth == -2 && prob(10))
					new /turf/open/floor/rogue/volcanic(tile)
				else if(prob(22))
					new /turf/open/floor/rogue/cobblerock(tile)
				else
					new /turf/open/floor/rogue/naturalstone(tile)
			CHECK_TICK
		qdel(rock)
		if(matthios_fragment)
			continue
		var/list/deposits = depth == -1 ? ore_types_upper : ore_types_lower
		var/count = rand(3, 4)
		for(var/index in 1 to count)
			var/ore = pick_n_take(ores)
			if(seed_veins(ore, depth))
				deposits += ore

/datum/voyager_island/proc/seed_veins(ore, depth)
	var/veins = 0
	for(var/attempt in 1 to 110)
		var/turf/center = tile_at(rand(3, 94), rand(3, 94), depth)
		if(center.type != /turf/closed/mineral/rogue)
			continue
		for(var/turf/piece in block(locate(center.x - 2, center.y - 2, center.z), locate(center.x + 2, center.y + 2, center.z)))
			if(piece.type != /turf/closed/mineral/rogue)
				continue
			if(piece == center || prob(get_dist(piece, center) == 1 ? 55 : 18))
				new ore(piece)
		if(++veins >= 20)
			break
	return veins

/datum/voyager_island/proc/connect_caves(list/reserved)
	if(matthios_fragment)
		// 模板的出口在第一层第七列、第十一行。以实际对象配对，不跨岛搜索同名出口。
		if(!place_feature("matthios_fragment", 42, 29, -2, reserved))
			return FALSE
		var/obj/structure/island_ascent/exit_ladder = locate() in tile_at(48, 39, -2)
		if(!exit_ladder)
			return FALSE
		var/obj/structure/island_descent/entrance = new(tile_at(48, 39))
		entrance.down = exit_ladder
		exit_ladder.up = entrance
	else
		if(!place_feature("cave_entry", 51, 35, -2, reserved))
			return FALSE
		// 瀑布之外另留一条可供往返的梯道，三层同坐标，由梯子的 LateInitialize 配对。
		for(var/depth in -2 to 0)
			new /obj/structure/ladder(tile_at(48, 39, depth))
	return TRUE

/datum/voyager_island/proc/generate_coast()
	var/list/soil
	switch(biome)
		if("Desert")
			soil = list(/turf/open/floor/rogue/dirt/desert = 70, /turf/open/floor/rogue/sand = 20, /turf/open/floor/rogue/dirt = 10)
		if("Tundra")
			soil = list(/turf/open/floor/rogue/grasscold = 70, /turf/open/floor/rogue/snow = 20, /turf/open/floor/rogue/grassyel = 10)
		if("Fleshy")
			soil = list(/turf/open/floor/rogue/grassred = 70, /turf/open/floor/rogue/grasspurple = 20, /turf/open/floor/rogue/grassgrey = 10)
		else
			soil = list(/turf/open/floor/rogue/grass = 70, /turf/open/floor/rogue/dirt = 20, /turf/open/floor/rogue/grassyel = 10)
	var/datum/voyager_noise/outline = new(13)
	var/datum/voyager_noise/ridges = new(6)
	for(var/column in 0 to 97)
		for(var/row in 0 to 97)
			var/turf/tile = tile_at(column, row)
			var/distance = sqrt((column - 48)**2 + (row - 49)**2)
			var/elevation = 40 - distance + outline.sample(column, row) * 0.06 + ridges.sample(column, row) * 0.02
			// 南侧八列水面与栈桥出口不得被随机海岸、树木或模板覆盖。
			var/quay = column >= 42 && column <= 49 && row <= 22
			if(quay)
				elevation = row - ((column == 48 && row >= 13) ? 13 : 15)
			if(elevation < -6)
				new /turf/open/water/ocean/deep(tile)
			else if(elevation < 0)
				new /turf/open/water/ocean(tile)
			else if(elevation < 4)
				new /turf/open/floor/rogue/sand(tile)
			else if(abs(column - 48) <= 1 && row >= 19 && row <= 57)
				new /turf/open/floor/rogue/dirt/road(tile)
			else
				var/ground = pickweight(soil)
				// 中央平地留给多层聚落、营地和矿洞。岛缘山脊只占用本岛上空。
				if(distance > 29 && elevation >= 6 && ridges.sample(column, row) > 45 && !quay)
					new /turf/closed/mineral/rogue(tile)
					tile = tile_at(column, row, 1)
				new ground(tile)
		CHECK_TICK
	qdel(outline)
	qdel(ridges)
