// 地图生成、取样和标记的交互参考 Bubberstation 1dc8656aebf 的 SpawnPanel。
// 复用本地 RTS 对主地图手势的拦截。只在 MouseUp 派发，不进入框选或指挥逻辑。
/datum/z121_game_panel/var/datum/rts_session/z121_game_picker/picker

/datum/z121_game_panel/proc/start_picking(new_mode, datum/z121_game_spawn/request)
	stop_picking()
	if(!can_use(owner) || !(new_mode in list("sample", "mark", "target")) || (new_mode != "mark" && !can_spawn(owner)))
		notice = "无法启动地图点选。"
		return FALSE
	// 自定义修改：因管理员游戏面板更新，注释保留原点选空投校验。
	// if(new_mode == "target" && !(request?.where in list("target", "targetpod", "targethand")))
	if(new_mode == "target" && !request?.needs_target())
		notice = "请选择地图上的生成位置。"
		return FALSE
	if(admin.rts_session || admin.click_intercept || owner.click_intercept || admin.z121_fight || owner.channeling_spell || owner.ranged_ability)
		notice = "请先结束当前地图工具或角色能力。"
		return FALSE

	var/datum/rts_session/z121_game_picker/session = new(admin)
	if(!session.setup_input(FALSE))
		qdel(session)
		notice = "请先松开鼠标并结束当前动作。"
		return FALSE
	picker = session
	admin.rts_session = session
	session.panel = src
	session.request = request
	mode = new_mode
	START_PROCESSING(SSprocessing, session)
	switch(mode)
		if("sample")
			notice = "左键点击地图上的物体、生物或地块取样，右键取消。"
		if("mark")
			notice = "左键点击地图上的对象进行标记，右键取消。"
		if("target")
			if(request.where == "targetportal")
				notice = "左键点击地图打开单向传送门，右键取消。"
				return TRUE
			notice = (request.where == "targethand") ? "左键点击目标生物，将物品放入手中，右键取消。" : "左键点击地图选择生成位置，右键取消。"
	return TRUE

/datum/z121_game_panel/proc/stop_picking()
	mode = ""
	QDEL_NULL(picker)

/datum/rts_session/z121_game_picker
	var/datum/z121_game_panel/panel
	var/datum/z121_game_spawn/request
	var/static/icon/pick_cursor
	var/saved_cursor
	var/finishing = FALSE
	var/placing = FALSE

/datum/rts_session/z121_game_picker/setup_input(command_hud = FALSE)
	if(!..(FALSE))
		return FALSE
	if(!pick_cursor)
		pick_cursor = icon('icons/effects/mousemice/human.dmi')
		pick_cursor.ColorTone("#25c5ff")
	saved_cursor = holder.mouse_pointer_icon
	holder.mouse_pointer_icon = pick_cursor
	return TRUE

/datum/rts_session/z121_game_picker/is_active()
	if(QDELETED(src) || QDELETED(panel) || panel.picker != src || !holder || holder.rts_session != src || holder.click_intercept != src)
		return FALSE
	if(!panel.can_use(body) || body.click_intercept || body.channeling_spell || body.ranged_ability || holder.z121_fight)
		return FALSE
	return panel.mode == "mark" || panel.can_spawn(body)

/datum/rts_session/z121_game_picker/process()
	. = ..()
	// HUD 松键和 Shift 检查会覆盖光标。父级先核对当前工具和权限。
	if(. != PROCESS_KILL && !finishing && holder.mouse_pointer_icon != pick_cursor)
		holder.mouse_pointer_icon = pick_cursor

/datum/rts_session/z121_game_picker/Destroy()
	if(input_installed && holder && holder.mouse_pointer_icon == pick_cursor)
		holder.mouse_pointer_icon = saved_cursor
	saved_cursor = null
	request = null
	if(!QDELETED(panel) && panel.picker == src)
		panel.picker = null
		if(panel.mode)
			panel.mode = ""
			if(!finishing)
				panel.notice = "地图点选已中止。"
			SStgui.update_uis(panel)
	panel = null
	return ..()

// 普通点击的 params2turf 会把越界坐标截到地图边沿。生成操作须拒绝这些点击。
/datum/rts_session/z121_game_picker/map_target(atom/target, list/modifiers)
	if(!istype(target, /atom/movable/screen/click_catcher))
		return target
	var/turf/origin = get_turf(holder.eye)
	var/list/coords = splittext(modifiers["screen-loc"] || "", ",")
	if(!origin || length(coords) != 2)
		return null
	var/column = text2num(splittext(coords[1], ":")[1])
	var/row = text2num(splittext(coords[2], ":")[1])
	var/list/size = getviewsize(holder.view)
	if(!column || !row || column < 1 || column > size[1] || row < 1 || row > size[2])
		return null
	return locate(origin.x + column - round(size[1] / 2) - 1, origin.y + row - round(size[2] / 2) - 1, origin.z)

/datum/rts_session/z121_game_picker/mouse_down(atom/target, list/modifiers, button)
	reset_gesture()
	if(finishing || (button != LEFT_CLICK && button != RIGHT_CLICK))
		return
	holder.mouse_pointer_icon = pick_cursor
	pressed_button = button
	selection_start = get_turf(map_target(target, modifiers))

/datum/rts_session/z121_game_picker/mouse_drag(atom/origin, atom/target, origin_control, target_control, params)
	if(!captures_map(origin, origin_control))
		return FALSE
	if(target_control != SKIN_MAPWINDOW_MAP || !is_map_target(target) || get_turf(map_target(target, params2list(params))) != selection_start)
		selection_start = null
	return TRUE

/datum/rts_session/z121_game_picker/mouse_up(atom/target, control, list/modifiers)
	var/button = pressed_button
	var/turf/start = selection_start
	reset_gesture()
	if(finishing || !captures_map(target, control))
		return
	if(button == RIGHT_CLICK)
		panel.notice = "已取消地图点选。"
		finish_pick()
		return
	if(placing || button != LEFT_CLICK)
		return
	var/atom/clicked = map_target(target, modifiers)
	if(QDELETED(clicked))
		panel.notice = "此处没有有效目标，请在地图范围内点选。"
		SStgui.update_uis(panel)
		return
	if(!start || get_turf(clicked) != start)
		return
	switch(panel.mode)
		if("sample")
			if(!isobj(clicked) && !ismob(clicked) && !isturf(clicked))
				panel.notice = "只能对物体、生物或地块取样。"
				SStgui.update_uis(panel)
				return
			panel.sample_path = "[clicked.type]"
			panel.sample_id++
			panel.notice = "已选取类型 [panel.sample_path]。"
		if("mark")
			holder.mark_datum(clicked)
			panel.notice = "已标记 [clicked.type]。"
		if("target")
			placing = TRUE
			var/success = request.execute(body, clicked)
			placing = FALSE
			if(finishing || !is_active())
				return
			panel.notice = request.notice
			if(!success || request.continuous)
				SStgui.update_uis(panel)
				return
	finish_pick()

/// 保持拦截到下一帧，吞掉同一手势尾随的 Click、DblClick 和 MouseDrop。
/datum/rts_session/z121_game_picker/proc/finish_pick()
	finishing = TRUE
	QDEL_IN(src, world.tick_lag)
