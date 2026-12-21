/client/var/list/held_mouse_side_keys = list()

// 侧键与指挥手势在普通蓄力、幽灵操作和拖放之前处理，未接管的事件照常传递。
/client/MouseDown(object, location, control, params)
	var/list/modifiers = params2list(params)
	if(handle_mouse_side_binding(modifiers, TRUE) || rts_mouse_down(object, control, modifiers))
		return
	return ..()

/client/MouseUp(object, location, control, params)
	var/list/modifiers = params2list(params)
	if(handle_mouse_side_binding(modifiers, FALSE) || rts_mouse_up(object, control, modifiers))
		return
	return ..()

/client/MouseDrag(src_object, atom/over_object, src_location, over_location, src_control, over_control, params)
	if(is_rts_button(src_object) || rts_session?.mouse_drag(src_object, over_object, src_control, over_control, params))
		return
	if(mouse_side_key(params2list(params)))
		return
	return ..()

/client/MouseDrop(src_object, over_object, src_location, over_location, src_control, over_control, params)
	if(is_rts_button(src_object) || rts_session?.captures_map(src_object, src_control))
		return
	if(mouse_side_key(params2list(params)))
		return
	return ..()

/proc/mouse_side_key_buttons()
	return {"
	<p><button type="button" onclick="captureKey(event, 'MOUSE4')">鼠标侧键 4</button> <button type="button" onclick="captureKey(event, 'MOUSE5')">鼠标侧键 5</button></p>
	"}

/proc/mouse_side_key_handlers()
	return {"
	document.onkeyup = function(e) { captureKey(e, e.key); };
	document.onmousedown = function(e) {
		if (e.button === 3 || e.button === 4) {
			e.preventDefault();
			captureKey(e, e.button === 3 ? 'MOUSE4' : 'MOUSE5');
		}
	};
	"}

/// MouseDown/Up identify the changed button. Click and drag events can carry only button flags.
/proc/mouse_side_key(list/modifiers)
	var/button = modifiers[BUTTON_CHANGED] || modifiers[BUTTON_DRAGGED]
	if(button)
		switch(button)
			if("xbutton1")
				return "MOUSE4"
			if("xbutton2")
				return "MOUSE5"
		return null
	if(modifiers[LEFT_CLICK] || modifiers[MIDDLE_CLICK] || modifiers[RIGHT_CLICK])
		return null
	if(modifiers["xbutton1"])
		return "MOUSE4"
	if(modifiers["xbutton2"])
		return "MOUSE5"
	return null

/client/proc/handle_mouse_side_binding(list/modifiers, pressed)
	var/button = mouse_side_key(modifiers)
	if(!button)
		return FALSE
	var/held_key = held_mouse_side_keys[button]
	if(held_key)
		// Use the modifiers from the original press. A new press also recovers a release lost to a popup.
		held_mouse_side_keys -= button
		keyUp(held_key)
	if(pressed)
		var/full_key = "[modifiers[ALT_CLICKED] ? "Alt" : ""][modifiers[CTRL_CLICKED] ? "Ctrl" : ""][modifiers[SHIFT_CLICKED] ? "Shift" : ""][button]"
		if(mob && prefs?.key_bindings[full_key])
			held_mouse_side_keys[button] = full_key
			press_key(full_key, TRUE)
	return TRUE

/client/DblClick(object, location, control, params)
	if(rts_session?.captures_map(object, control))
		return
	if(mouse_side_key(params2list(params)))
		return
	return ..()
