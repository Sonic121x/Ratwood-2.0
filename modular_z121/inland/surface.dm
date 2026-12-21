// 同一种水纹、方向、染色只构造一次。模板不绑定地格，岸线和涉水状态都由各格独立选择。
/datum/water_surface
	var/lowered
	var/raised
	var/image/top

/datum/water_surface/New(sheet, state, direction, tint)
	. = ..()
	var/image/part = image(icon = sheet, icon_state = "[state]-bottom", dir = direction)
	part.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	part.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	part.color = tint
	// 本层随水格显示在地板平面，从空域俯视时随水格进入下层的模糊与阴影平面。
	part.plane = FLOAT_PLANE
	part.layer = HIGH_TURF_LAYER
	lowered = part.appearance
	part.plane = GAME_PLANE_HIGHEST
	part.layer = ABOVE_MOB_LAYER
	raised = part.appearance
	part.icon_state = "[state]-top"
	part.plane = FLOAT_PLANE
	part.layer = ABOVE_OPEN_TURF_LAYER
	top = part

/turf/open/water
	var/datum/water_surface/water_surface
	var/obj/effect/overlay/water/raised_water
	var/water_top_appearance

/turf/open/water/proc/set_water_surface(sheet, state, direction = SOUTH, tint = null)
	var/static/list/templates = list()
	var/key = "[sheet]|[state]|[direction]|[tint]"
	var/datum/water_surface/next = templates[key]
	if(!next)
		next = new(sheet, state, direction, tint)
		templates[key] = next
	if(water_surface == next && (water_top_appearance in overlays) && (raised_water || (next.lowered in overlays)))
		return
	var/was_raised = water_surface ? !!raised_water : water_overlay?.layer == ABOVE_MOB_LAYER
	if(water_surface && water_surface != next && !raised_water)
		cut_overlay(water_surface.lowered)
	if(water_overlay)
		QDEL_NULL(water_overlay)
		QDEL_NULL(water_top_overlay)
	water_surface = next
	set_water_raised(was_raised)
	compose_water_top()
	queue_smooth(src)

// 放置、移入或关闭平台均经过这里，保留原先每个结构的一次计数。
/turf/proc/add_platform()
	platform_atom_count++

/turf/open/water/add_platform()
	. = ..()
	if(water_surface)
		set_water_raised(FALSE)

/turf/open/water/proc/set_water_raised(is_raised)
	if(!water_surface)
		if(water_overlay)
			water_overlay.layer = is_raised ? ABOVE_MOB_LAYER : BELOW_MOB_LAYER
			water_overlay.plane = is_raised ? GAME_PLANE_HIGHEST : GAME_PLANE
		return
	// 进入水格后可能尚有延迟回调，不能在活门关闭后重新盖住它。
	if(is_raised && platform_atom_count <= 0)
		// 只有涉水时需要独立遮罩。本层盖住人物，隔层观察时与人物一起继承空域平面。
		if(!raised_water)
			cut_overlay(water_surface.lowered)
			raised_water = new(src)
		raised_water.appearance = water_surface.raised
		raised_water.dir = water_surface.top.dir
		raised_water.vis_flags = VIS_INHERIT_PLANE
		return
	if(raised_water)
		QDEL_NULL(raised_water)
	if(!(water_surface.lowered in overlays))
		add_overlay(water_surface.lowered)

/turf/open/water/proc/compose_water_top(list/joins, list/banks)
	var/image/surface = water_surface.top
	if(length(joins) || length(banks))
		// 接缝在下，岸线在上。仅复制带岸线的上层，避免修改相邻格共用的模板。
		var/image/edged = image(icon = surface.icon, dir = surface.dir)
		edged.appearance = surface.appearance
		if(length(joins))
			edged.overlays += joins
		if(length(banks))
			edged.overlays += banks
		surface = edged
	var/next = surface.appearance
	if(water_top_appearance == next && (next in overlays))
		return
	if(water_top_appearance)
		cut_overlay(water_top_appearance)
	water_top_appearance = next
	add_overlay(next)

/turf/open/water/proc/clear_water_surface()
	if(raised_water)
		QDEL_NULL(raised_water)
	else if(water_surface)
		cut_overlay(water_surface.lowered)
	if(water_top_appearance)
		cut_overlay(water_top_appearance)
		water_top_appearance = null
	water_surface = null

// 地图指定水色或事件改变海水颜色时沿用原贴图，也保留当前的涉水遮挡。
/turf/open/water/proc/restore_legacy_water()
	if(water_overlay)
		return
	var/was_raised = !!raised_water
	clear_water_surface()
	water_overlay = new(src)
	water_top_overlay = new(src)
	set_water_raised(was_raised)
	queue_smooth(src)
