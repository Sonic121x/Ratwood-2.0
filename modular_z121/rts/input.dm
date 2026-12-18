// Controls and DMI artwork adapted from Superlagg's Gecko Herder PRO, Coyote Bayou PR #5423.
// Original sprites: icons/misc/rts_buttons.dmi and icons/misc/mark.dmi at f9e7ebc080b0.
#define RTS_MAX_SELECTION 25

/atom/movable/screen/rts_toggle
	name = "开启怪物指挥"
	desc = "左键切换怪物指挥模式，Shift＋左键收起按钮。可从「MOD」分类恢复。"
	icon = 'modular_z121/rts/rts_buttons.dmi'
	icon_state = "rts_off"
	screen_loc = "CENTER-1,NORTH"
	layer = ABOVE_HUD_LAYER

/atom/movable/screen/rts_toggle/Click(location, control, params)
	var/client/player = usr?.client
	if(player?.rts_button != src)
		return
	var/list/modifiers = params2list(params)
	if(modifiers[SHIFT_CLICKED] && (modifiers[LEFT_CLICK] || modifiers[BUTTON_CHANGED] == LEFT_CLICK))
		player.toggle_rts_button_visibility()
		return
	player.toggle_rts()

/atom/movable/screen/rts_help
	name = "怪物指挥操作说明"
	icon = 'modular_z121/rts/rts_buttons.dmi'
	icon_state = "rts_help"
	screen_loc = "CENTER,NORTH"
	layer = ABOVE_HUD_LAYER

/atom/movable/screen/rts_help/Click(location, control, params)
	if(usr?.client?.rts_session?.help_button != src)
		return
	to_chat(usr, span_notice("<b>怪物指挥</b><br>左键点选或拖框选择单位，最多 [RTS_MAX_SELECTION] 个。按住 Ctrl 加选，按住 Shift 移除。<br>右键移动，Ctrl＋右键朝该方向近战或破坏，Shift＋右键使用单位自身的远程攻击。<br>Alt＋右键可开门或激活怪物巢穴。左键选区内的巢穴也会在松开时激活。"))

/atom/movable/screen/rts_counter
	name = "已选怪物数"
	icon = 'modular_z121/rts/rts_buttons.dmi'
	icon_state = "rts_blank"
	screen_loc = "CENTER+1,NORTH"
	layer = ABOVE_HUD_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	maptext_width = 40

/// Remember which presses we consumed, even if the session closes before MouseUp.
/client/var/list/rts_captured_buttons

/client/proc/is_rts_button(atom/target, check_drag = TRUE)
	// MouseDrop 绕过 ClickOn。旁观人格在这个共用的鼠标入口消耗拖放，避免移动场景物品。
	if(istype(mob, /mob/camera/z121_hyde_seat))
		return TRUE
	// 拖框中按快捷键关闭或切换选取器，剩余的拖动仍由旧手势占用。
	if(check_drag && length(rts_captured_buttons) && isatom(target) && target.weak_reference)
		for(var/button in rts_captured_buttons)
			var/list/pick = rts_captured_buttons[button]
			if(islist(pick) && pick["origin"] == target.weak_reference && pick["picker"] != rts_session?.weak_reference)
				return TRUE
	return istype(target, /atom/movable/screen/rts_toggle) || istype(target, /atom/movable/screen/rts_help) || istype(target, /atom/movable/screen/z121_pilot_button)

/client/proc/rts_changed_button(list/modifiers)
	var/button = modifiers[BUTTON_CHANGED] || modifiers[BUTTON_DRAGGED]
	if(button)
		return button
	for(var/flag in list(LEFT_CLICK, RIGHT_CLICK, MIDDLE_CLICK))
		if(modifiers[flag])
			return flag

/client/proc/rts_mouse_down(atom/target, control, list/modifiers)
	// 先分派指挥、代打按钮和地图选取。只有交给角色的操作才触发临时接管。
	var/hud_press = is_rts_button(target, FALSE)
	if((rts_session || hud_press || length(rts_captured_buttons)) && capture_rts_press(target, control, modifiers, hud_press))
		return TRUE
	z121_fight_watch?.manual_click(target, control, modifiers)
	return FALSE

/client/proc/capture_rts_press(atom/target, control, list/modifiers, hud_press)
	var/button = rts_changed_button(modifiers)
	if(!button)
		return FALSE
	// A second press on the same button supersedes a lost release.
	if(length(rts_captured_buttons))
		rts_captured_buttons -= button
	if(rts_session?.pressed_button == button)
		rts_session.reset_gesture()
	if(hud_press)
		LAZYSET(rts_captured_buttons, button, "hud")
		return TRUE
	if(rts_session?.captures_map(target, control))
		if(istype(rts_session, /datum/rts_session/z121_fight_picker))
			LAZYSET(rts_captured_buttons, button, list("picker" = WEAKREF(rts_session), "origin" = WEAKREF(target)))
		else
			LAZYSET(rts_captured_buttons, button, "map")
		rts_session.mouse_down(target, modifiers, button)
		return TRUE
	return FALSE

/client/proc/rts_mouse_up(atom/target, control, list/modifiers)
	if(!length(rts_captured_buttons))
		return FALSE
	var/button = rts_changed_button(modifiers)
	if(!button && length(rts_captured_buttons) == 1)
		button = rts_captured_buttons[1]
	var/origin = rts_captured_buttons[button]
	if(!origin)
		return FALSE
	rts_captured_buttons -= button
	if(islist(origin))
		if(origin["picker"] != rts_session?.weak_reference)
			// Click 可能紧随 MouseUp 到达，此时旧选取器的点击拦截已经卸载。
			if(mob && target && control == SKIN_MAPWINDOW_MAP && modifiers[SCREEN_LOC])
				new /datum/z121_cancelled_pick(mob, target, button, modifiers[SCREEN_LOC])
			return TRUE
		origin = "map"
	if(origin == "map" && rts_session?.pressed_button == button)
		rts_session.mouse_up(target, control, modifiers)
	return TRUE

/datum/rts_session
	/// Only these two image collections are displayed to this session's client.
	var/list/selection = list() // mob -> image
	var/list/preview = list()
	var/atom/movable/screen/rts_help/help_button
	var/atom/movable/screen/rts_counter/count_button
	var/input_installed = FALSE
	var/saved_popup_menus
	var/turf/selection_start
	var/turf/preview_end
	var/pressed_button
	var/pressed_modifier

/datum/rts_session/proc/setup_input(command_hud = TRUE)
	if(!holder || !body)
		return FALSE
	if(holder.click_intercept || body.click_intercept)
		to_chat(holder, span_warning("请先退出当前占用地图点击的工具。"))
		return FALSE
	if(holder.charging || holder.active_mousedown_item || holder.selected_target[1])
		to_chat(holder, span_warning("请先松开鼠标并结束当前动作。"))
		return FALSE
	saved_popup_menus = holder.show_popup_menus
	holder.show_popup_menus = FALSE
	holder.click_intercept = src
	input_installed = TRUE
	if(!command_hud)
		return TRUE
	help_button = new
	count_button = new
	update_count()
	refresh_input_hud()
	if(holder.rts_button)
		holder.rts_button.icon_state = "rts_on"
		holder.rts_button.name = "退出怪物指挥"
	return TRUE

/datum/rts_session/proc/refresh_input_hud()
	if(holder && help_button && input_installed)
		holder.screen |= list(help_button, count_button)

/datum/rts_session/proc/cleanup_input()
	if(!input_installed)
		return
	input_installed = FALSE
	reset_gesture()
	clear_selection()
	if(holder)
		if(holder.click_intercept == src)
			holder.click_intercept = null
		holder.show_popup_menus = saved_popup_menus
		if(help_button)
			holder.screen -= list(help_button, count_button)
		if(help_button && holder.rts_button)
			holder.rts_button.icon_state = initial(holder.rts_button.icon_state)
			holder.rts_button.name = initial(holder.rts_button.name)
	QDEL_NULL(help_button)
	QDEL_NULL(count_button)

/// HUD objects and inventory items displayed in client.screen receive their own clicks.
/datum/rts_session/proc/is_map_target(atom/target)
	if(istype(target, /atom/movable/screen/click_catcher))
		return TRUE
	return target && !istype(target, /atom/movable/screen) && !(target in holder.screen) && (isturf(target) || isturf(target.loc))

/datum/rts_session/proc/captures_map(atom/target, control)
	if(!is_active())
		holder?.stop_rts()
		return FALSE
	return control == SKIN_MAPWINDOW_MAP && is_map_target(target)

/// Also swallow map clicks issued through ClickOn, including the observer's double-click path.
/datum/rts_session/proc/InterceptClickOn(mob/user, params, atom/target)
	return is_active() && user == body && is_map_target(target)

/datum/rts_session/proc/map_target(atom/target, list/modifiers)
	if(istype(target, /atom/movable/screen/click_catcher))
		return params2turf(modifiers["screen-loc"], get_turf(holder.eye), holder)
	return target

/datum/rts_session/proc/mouse_down(atom/target, list/modifiers, button)
	reset_gesture()
	if(button != LEFT_CLICK && button != RIGHT_CLICK)
		return
	selection_start = get_turf(map_target(target, modifiers))
	if(!selection_start)
		return
	pressed_button = button
	if(modifiers[CTRL_CLICKED])
		pressed_modifier = CTRL_CLICKED
	else if(modifiers[SHIFT_CLICKED])
		pressed_modifier = SHIFT_CLICKED
	else if(modifiers[ALT_CLICKED])
		pressed_modifier = ALT_CLICKED
	if(button == LEFT_CLICK)
		draw_preview(selection_start)

/datum/rts_session/proc/mouse_drag(atom/origin, atom/target, origin_control, target_control, params)
	if(!captures_map(origin, origin_control))
		return FALSE
	if(pressed_button == LEFT_CLICK)
		var/turf/finish
		if(target_control == SKIN_MAPWINDOW_MAP && is_map_target(target))
			finish = get_turf(map_target(target, params2list(params)))
		draw_preview(finish)
	return TRUE

/datum/rts_session/proc/mouse_up(atom/target, control, list/modifiers)
	var/is_map = captures_map(target, control)
	var/button = pressed_button
	var/modifier = pressed_modifier
	var/turf/start = selection_start
	reset_gesture()
	if(!is_map)
		return TRUE
	target = map_target(target, modifiers)
	var/turf/finish = get_turf(target)
	if(!valid_region(start, finish))
		return TRUE
	if(button == LEFT_CLICK)
		commit_selection(start, finish, target, modifier)
	else if(modifier == ALT_CLICKED)
		interact_tile(finish)
	else
		prune_selection()
		for(var/mob/living/unit as anything in selection.Copy())
			if(!is_active())
				break
			if(QDELETED(unit) || unit.z != finish.z || !unit.rts_eligible())
				continue
			if(modifier == CTRL_CLICKED || modifier == SHIFT_CLICKED)
				unit.rts_strike(target, modifier == SHIFT_CLICKED, src)
			else
				unit.rts_move(src, finish)
	return TRUE

/// Cancel oversized rectangles when the camera moves during a drag.
/datum/rts_session/proc/valid_region(turf/start, turf/finish)
	if(!start || !finish || start.z != finish.z)
		return FALSE
	var/list/size = getviewsize(holder.view)
	return abs(finish.x - start.x) < size[1] && abs(finish.y - start.y) < size[2]

/datum/rts_session/proc/reset_gesture()
	pressed_button = null
	pressed_modifier = null
	selection_start = null
	clear_preview()

/datum/rts_session/proc/clear_preview()
	if(holder)
		holder.images -= preview
	preview.Cut()
	preview_end = null

/datum/rts_session/proc/draw_preview(turf/finish)
	if(finish == preview_end)
		return
	clear_preview()
	if(!valid_region(selection_start, finish))
		return
	preview_end = finish
	var/x_min = min(selection_start.x, finish.x)
	var/x_max = max(selection_start.x, finish.x)
	var/y_min = min(selection_start.y, finish.y)
	var/y_max = max(selection_start.y, finish.y)
	var/shade = pressed_modifier == SHIFT_CLICKED ? "#ff8090" : "#8df8a1"
	for(var/x_pos in x_min to x_max)
		for(var/y_pos in y_min to y_max)
			var/edge_x = (x_pos == x_min ? WEST : 0) | (x_pos == x_max ? EAST : 0)
			var/edge_y = (y_pos == y_min ? SOUTH : 0) | (y_pos == y_max ? NORTH : 0)
			if(!edge_x && !edge_y)
				continue
			var/state = "selector_onearth"
			var/direction = edge_x | edge_y
			if(x_min == x_max && y_min == y_max)
				state = "babyalien_onearth"
				direction = SOUTH
			else if(x_min == x_max)
				state = "lightpole_onearth"
				direction = edge_y || WEST
			else if(y_min == y_max)
				state = "pancake_onearth"
				direction = edge_x || NORTH
			var/image/border = image('modular_z121/rts/mark.dmi', locate(x_pos, y_pos, finish.z), state, dir = direction)
			border.plane = ABOVE_LIGHTING_PLANE
			border.color = shade
			border.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			preview += border
	holder.images += preview

/datum/rts_session/proc/commit_selection(turf/start, turf/finish, atom/clicked, modifier)
	if(modifier != CTRL_CLICKED && modifier != SHIFT_CLICKED)
		clear_selection()
	else
		prune_selection()
	var/list/tiles = block(start, finish)
	for(var/turf/tile as anything in tiles)
		if(start == finish && isliving(clicked))
			update_selected_unit(clicked, modifier)
		else
			for(var/mob/living/unit in tile)
				update_selected_unit(unit, modifier)
	update_count()
	for(var/turf/tile as anything in tiles)
		if(!is_active())
			return
		interact_tile(tile, TRUE)

/datum/rts_session/proc/update_selected_unit(mob/living/unit, modifier)
	if(modifier == SHIFT_CLICKED)
		remove_selected_unit(unit)
		return
	if(length(selection) >= RTS_MAX_SELECTION || selection[unit] || !unit.rts_eligible())
		return
	var/image/marker = image('modular_z121/rts/mark.dmi', unit, "plumbob")
	marker.plane = ABOVE_LIGHTING_PLANE
	marker.color = "#8df8a1"
	marker.appearance_flags = RESET_COLOR | RESET_ALPHA
	marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	selection[unit] = marker
	holder.images += marker
	RegisterSignal(unit, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOB_LOGIN), PROC_REF(on_unit_lost))

/datum/rts_session/proc/on_unit_lost(mob/living/source)
	SIGNAL_HANDLER
	remove_selected_unit(source)
	update_count()

/datum/rts_session/proc/remove_selected_unit(mob/living/unit)
	var/image/marker = selection[unit]
	if(!marker)
		return
	UnregisterSignal(unit, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOB_LOGIN))
	if(holder)
		holder.images -= marker
	selection -= unit

/datum/rts_session/proc/clear_selection()
	for(var/mob/living/unit as anything in selection.Copy())
		remove_selected_unit(unit)

/datum/rts_session/proc/prune_selection()
	var/old_count = length(selection)
	for(var/mob/living/unit as anything in selection.Copy())
		if(QDELETED(unit) || !unit.rts_eligible())
			remove_selected_unit(unit)
	if(length(selection) != old_count)
		update_count()

/datum/rts_session/proc/update_count()
	if(count_button)
		count_button.maptext = "<center>[length(selection)]/[RTS_MAX_SELECTION]</center>"

#undef RTS_MAX_SELECTION
