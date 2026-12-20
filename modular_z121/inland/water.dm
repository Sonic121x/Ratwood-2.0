// 只记录显示样式。water_color 仍由原有的水质、地图初始化和灌溉系统管理。
/turf/open/water
	var/inland_profile = "clear"
	var/inland_surface

/turf/open/water/ocean
	inland_profile = null

/turf/open/water/ocean/deep/thermalwater
	inland_profile = "healing"

/turf/open/water/cleanshallow/deep
	inland_profile = "deep"

/turf/open/water/pond
	inland_profile = "pond"

/turf/open/water/swamp
	inland_profile = "swamp"

/turf/open/water/swamp/deep
	inland_profile = "bog"

/turf/open/water/bloody
	inland_profile = "blood"

/turf/open/water/bath
	inland_profile = "bath"

/turf/open/water/bath/fakepond
	inland_profile = "dyed"

/turf/open/water/sewer
	inland_profile = "waste"

/turf/open/water/watering_hole
	inland_profile = "well"

/turf/open/water/river
	inland_profile = "river"

/turf/open/water/river/flow/deep
	inland_profile = "rapids"

/turf/open/water/river/muddy
	inland_profile = "muddy"

/turf/open/water/river/flow/murk/deep
	inland_profile = "murk"

// 96 像素水面拆成九格，贴图行号和地图 Y 坐标方向相反。
/proc/inland_tile_index(atom/source)
	return ((3 - (source.y % 3)) % 3) * 3 + (source.x % 3)

/turf/open/water/proc/render_inland_water()
	if(!inland_profile)
		restore_legacy_water()
		return FALSE
	var/is_river = istype(src, /turf/open/water/river)
	var/previous = inland_surface
	inland_surface = inland_profile
	// 血咒会设置水色，普通溅血只改变试剂，不应让整格水面变成血河。
	if(water_color == "#C80000")
		if(is_river)
			inland_surface = "curse"
		else
			inland_surface = initial(water_level) == 2 ? "blood" : "blood[initial(water_level)]"
	else if(inland_profile == "pond" && water_color == "#3459a3")
		inland_surface = "bluepond"

	var/state = "[inland_surface]-[inland_tile_index(src)]"
	// 按水质分包，首次看见清河时无需一并下载急流、泥水和血咒动画。
	var/sheet
	switch(inland_surface)
		if("river")
			sheet = 'modular_z121/inland/river.dmi'
		if("rapids")
			sheet = 'modular_z121/inland/river_rapids.dmi'
		if("muddy")
			sheet = 'modular_z121/inland/river_muddy.dmi'
		if("murk")
			sheet = 'modular_z121/inland/river_murk.dmi'
		if("curse")
			sheet = 'modular_z121/inland/river_curse.dmi'
		if("swamp", "bog", "redbog")
			sheet = 'modular_z121/inland/still_swamp.dmi'
		if("blood1", "blood", "blood3")
			sheet = 'modular_z121/inland/still_blood.dmi'
		if("bath", "dyed", "healing", "waste", "well")
			sheet = 'modular_z121/inland/still_utility.dmi'
		else
			sheet = 'modular_z121/inland/still.dmi'
	var/tint
	if(inland_surface == "waste")
		switch(water_color)
			if("#697043")
				tint = "#d1edc9"
			if("#6C6543")
				tint = "#f3edc8"
	set_water_surface(sheet, state, is_river ? dir : SOUTH, tint)
	if(previous && previous != inland_surface)
		queue_smooth_neighbors(src)
	return TRUE

// 接缝使用邻格水面与河床叠加后的颜色，不参与取水和灌溉。
/turf/open/water/proc/inland_tone()
	var/static/list/tones = list(
		"clear" = "#365f5c", "deep" = "#27505b", "pond" = "#35735e", "bluepond" = "#234e7e",
		"swamp" = "#4f4c2b", "bog" = "#343c23", "redbog" = "#55221a", "waste" = "#504630",
		"bath" = "#506969", "dyed" = "#31706a", "healing" = "#3f8f95", "well" = "#4a7770",
		"river" = "#293f3b", "rapids" = "#1c3039", "muddy" = "#493c2d", "murk" = "#343126",
		"blood" = "#571219", "blood1" = "#5c171c", "blood3" = "#59141b", "curse" = "#6d212a",
	)
	var/tone = tones[inland_surface]
	return tone ? tone : water_color

/turf/open/water/ocean/inland_tone()
	if(!uses_ocean_sprites())
		return ..()
	if(ocean_environment() == "sea")
		return type == /turf/open/water/ocean/deep ? "#19405c" : "#286269"
	return type == /turf/open/water/ocean/deep ? "#1a3247" : "#294751"

/turf/open/water/proc/inland_bank(turf/neighbor)
	switch(inland_surface)
		if("bath", "dyed")
			return "soap"
		if("blood", "blood1", "blood3", "curse")
			return "blood"
		if("waste")
			return "oil"
		if("healing")
			return "brick"
		if("well")
			return "silt"
	// 浮叶只靠自然岸边生长，避免遮盖码头、人工池壁或台阶。
	var/static/list/soft_banks = typecacheof(list(
		/turf/open/floor/rogue/dirt, /turf/open/floor/rogue/grass, /turf/open/floor/rogue/grasscold,
		/turf/open/floor/rogue/grassred, /turf/open/floor/rogue/grasspurple, /turf/open/floor/rogue/grassyel,
		/turf/open/floor/rogue/grassgrey,
		/turf/open/floor/rogue/sand, /turf/open/floor/rogue/AzureSand, /turf/open/floor/rogue/dunes,
	))
	if(is_type_in_typecache(neighbor, soft_banks))
		switch(inland_surface)
			if("swamp", "bog", "redbog")
				return "fen"
			if("pond", "bluepond")
				return "pads"
			if("clear", "deep")
				return "grass"
	else if(!istype(neighbor, /turf/closed/mineral) && !istype(neighbor, /turf/open/floor/rogue/naturalstone) && !istype(neighbor, /turf/closed/wall/mineral/rogue/stone))
		return "brick"
	if(inland_surface == "muddy" || inland_surface == "murk" || istype(src, /turf/open/water/swamp))
		return "silt"
	return "brook"

// 岸线、转角和交界共用固定数量的外观，不为每一格创建动态对象。
/turf/open/water/proc/inland_edge(style, direction, tint)
	var/static/list/cache = list()
	var/state = style
	if(ISDIAGONALDIR(direction))
		state += "-corner"
		direction = turn(direction, 45)
	else if(!tint)
		var/segment = (direction & (NORTH | SOUTH)) ? (x % 3) : ((3 - (y % 3)) % 3)
		state += "-[segment]"
	// 先按原规则选好岸线分段，再压低河岸反光。河口保留更多浪光，水体接缝仍用邻格色。
	if(!tint && istype(src, /turf/open/water/river) && inland_surface != "curse")
		tint = style == "estuary" ? "#c5d0cc" : "#aeb6ae"
	var/key = "[state]-[direction]-[tint]"
	if(!cache[key])
		var/sheet = 'modular_z121/inland/banks.dmi'
		switch(style)
			if("fen", "pads", "grass")
				sheet = 'modular_z121/inland/banks_nature.dmi'
			if("brick", "soap", "blood", "oil")
				sheet = 'modular_z121/inland/banks_utility.dmi'
		var/image/edge = image(icon = sheet, icon_state = state, dir = direction)
		edge.color = tint
		cache[key] = edge.appearance
	return cache[key]

/turf/open/water/proc/smooth_inland_water(adjacencies)
	if(!water_surface)
		return
	var/list/joins
	var/list/banks
	var/occupied = 0
	// alldirs 先列四边，再列四角。直边已覆盖的角不重复叠加。
	for(var/direction in GLOB.alldirs)
		var/corner = ISDIAGONALDIR(direction)
		if(corner && (occupied & direction))
			continue
		var/turf/neighbor = get_step(src, direction)
		if(!neighbor)
			continue
		if(istype(neighbor, /turf/open/water))
			var/turf/open/water/other = neighbor
			var/style
			if(other.inland_surface == inland_surface)
				if(!istype(src, /turf/open/water/river) || other.dir == dir)
					continue
				style = "turn"
			else if(!other.inland_profile)
				style = "mouth"
			else
				style = other.water_reagent == water_reagent ? "mix" : "line"
			var/join_tint = other.inland_tone()
			var/tidal = FALSE
			// 只在露天河口的内陆一侧延续海浪，避免在地下或染色海面上叠加亮纹。
			if(style == "mouth" && istype(other, /turf/open/water/ocean))
				var/turf/open/water/ocean/sea = other
				tidal = sea.uses_ocean_sprites() && sea.ocean_environment() == "sea"
				// 河口遮罩会透出约两成暗河底色。补偿后，最外一行与相邻海面的平均亮度相近。
				if(tidal && istype(src, /turf/open/water/river) && inland_surface != "curse")
					join_tint = sea.type == /turf/open/water/ocean/deep ? "#1b4f71" : "#34858e"
			LAZYADD(joins, inland_edge(style, direction, join_tint))
			if(tidal)
				LAZYADD(joins, inland_edge("estuary", direction))
		else
			if(corner)
				if(!is_type_in_list(neighbor, canSmoothWith))
					continue
			else if(!(adjacencies & (1 << direction)))
				continue
			LAZYADD(banks, inland_edge(inland_bank(neighbor), direction))
		if(!corner)
			occupied |= direction
	compose_water_top(joins, banks)
