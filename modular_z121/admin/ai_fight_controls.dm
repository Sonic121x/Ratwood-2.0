// 这些状态跟随管理员和当前身体，待命、同场换敌和自动复攻共用一个时钟。
/datum/z121_fight_watch
	var/paused = FALSE
	var/manual_until = 0
	var/list/manual_buttons
	var/mouse_revision = 0
	var/list/manual_keys
	var/waiting_for_release = FALSE

/datum/z121_fight_watch/proc/listen_for_input()
	RegisterSignal(player, COMSIG_CLIENT_MOUSEUP, PROC_REF(mouse_released))

/datum/z121_fight_watch/proc/stop_listening()
	if(player)
		UnregisterSignal(player, COMSIG_CLIENT_MOUSEUP)

/datum/z121_fight_watch/proc/control_label()
	var/selection = selection_label()
	if(selection)
		return paused ? "暂停·[selection]" : selection
	if(paused)
		return "已暂停"
	if(manual_until)
		if(waiting_for_release)
			return "手动接管"
		return "手动 [round(max(0, manual_until - world.time) / 10, 0.1)]秒"
	if(player.click_intercept || fighter.click_intercept)
		return "地图操作"
	var/datum/z121_ai_fight/session = player.z121_fight
	if(!session)
		if(recovery_reason)
			return "等待恢复"
		return "待命"
	if(!z121_fight_enemy_awake(fighter))
		return "等待清醒"
	return session.is_searching() ? "搜索中" : "交战中"

/datum/z121_fight_watch/proc/toggle_pause()
	paused = !paused
	if(paused)
		suspend_actions()
	else if(allows_actions())
		player.z121_fight?.schedule_extra_turn(urgent = TRUE)
	refresh_toolbar()

/datum/z121_fight_watch/proc/suspend_actions()
	var/datum/z121_ai_fight/session = player?.z121_fight
	if(session && session.fighter == fighter && !session.finishing)
		session.interrupt_pilot_actions()

// 仅记录本人按下的战斗操作。AI 也会自行换手、切意图和移动，不能把这些结果当作输入。
/datum/z121_fight_watch/proc/manual_input()
	var/first = !manual_until
	manual_until = world.time + 1 SECONDS
	if(first)
		suspend_actions()
		player?.z121_fight?.yield_equipment()
	if(!QDELETED(src) && valid())
		waiting_for_release = TRUE
		if(first)
			refresh_toolbar()

/datum/z121_fight_watch/proc/manual_click(atom/object, control, list/buttons)
	if(!object || control != SKIN_MAPWINDOW_MAP || !valid())
		return
	var/button = player.rts_changed_button(buttons)
	if(!(button in list(LEFT_CLICK, RIGHT_CLICK, MIDDLE_CLICK)))
		return
	if(istype(object, /atom/movable/screen) && !istype(object, /atom/movable/screen/click_catcher))
		if(button == RIGHT_CLICK && (istype(object, /atom/movable/screen/zone_sel) || istype(object, /atom/movable/screen/rmbintent) || istype(object, /atom/movable/screen/rintent_selection)))
			return
		if(istype(object, /atom/movable/screen/movable/action_button) && (buttons[ALT_CLICKED] || buttons[CTRL_CLICKED] || buttons[SHIFT_CLICKED] || fighter.hud_used?.rearrange_mode))
			return
		if(istype(object, /atom/movable/screen/act_intent) && button == LEFT_CLICK && buttons[SHIFT_CLICKED])
			return
		if(!combat_control(object))
			return
	else if(button == LEFT_CLICK && buttons[SHIFT_CLICKED] && !buttons[CTRL_CLICKED] && !buttons[ALT_CLICKED])
		return
	LAZYSET(manual_buttons, button, TRUE)
	manual_input()
	// 先取消 AI 尚未提交的按键，再交给本次原生 MouseDown。旧挥击回调不能松开这个新按键。
	mouse_revision++

/datum/z121_fight_watch/proc/combat_control(atom/movable/screen/button)
	return istype(button, /atom/movable/screen/inventory) || istype(button, /atom/movable/screen/swap_hand) || istype(button, /atom/movable/screen/drop) \
		|| istype(button, /atom/movable/screen/act_intent) || istype(button, /atom/movable/screen/rmbintent) || istype(button, /atom/movable/screen/rintent_selection) \
		|| istype(button, /atom/movable/screen/zone_sel) || istype(button, /atom/movable/screen/def_intent) || istype(button, /atom/movable/screen/quad_intents) \
		|| istype(button, /atom/movable/screen/rogmove) || istype(button, /atom/movable/screen/throw_catch) || istype(button, /atom/movable/screen/movable/action_button) \
		|| istype(button, /atom/movable/screen/rest) || istype(button, /atom/movable/screen/restup) || istype(button, /atom/movable/screen/restdown) \
		|| istype(button, /atom/movable/screen/storage) || istype(button, /atom/movable/screen/pull) || istype(button, /atom/movable/screen/mov_intent)

/datum/z121_fight_watch/proc/mouse_released(client/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	if(source != player)
		return
	var/button = player.rts_changed_button(params2list(params))
	if(!button && length(manual_buttons) == 1)
		button = manual_buttons[1]
	if(!button || !manual_buttons?[button])
		return
	manual_buttons -= button
	if(length(manual_buttons))
		return
	manual_until = world.time + 1 SECONDS
	waiting_for_release = FALSE

// 非蓄力的 HUD 点击松开后可能仍保留 atkswinging。原生按键有 tcompare，代打模拟按键由会话持有。
/mob/living/carbon/human/proc/z121_attack_held()
	return atkswinging && (!client || client.tcompare || client.charging || length(client.z121_fight_watch?.manual_buttons) || client.z121_fight?.pressed_intent)

// 按原生绑定解析实际操作，重绑和鼠标侧键同样生效。单独的修饰键、聊天和代打指令不接管。
/datum/z121_fight_watch/proc/combat_key(key)
	if(player.movement_keys[key])
		return TRUE
	if(key in list("Alt", "Ctrl", "Shift"))
		return FALSE
	var/chord = key
	if(!findtext(key, "MOUSE"))
		chord = "[player.keys_held["Alt"] ? "Alt" : ""][player.keys_held["Ctrl"] ? "Ctrl" : ""][player.keys_held["Shift"] ? "Shift" : ""][key]"
	for(var/binding in player.prefs.key_bindings[chord])
		var/datum/keybinding/action = GLOB.keybindings_by_name[binding]
		if(istype(action, /datum/keybinding/carbon) || istype(action, /datum/keybinding/living) || istype(action, /datum/keybinding/human) || istype(action, /datum/keybinding/mob))
			return TRUE
	return FALSE

/mob/living/carbon/human/key_down(_key, client/user)
	var/datum/z121_fight_watch/watch = user?.z121_fight_watch
	if(watch && watch.fighter == src && watch.combat_key(_key))
		LAZYSET(watch.manual_keys, _key, TRUE)
		watch.manual_input()
	return ..()

/mob/living/carbon/human/key_up(_key, client/user)
	var/datum/z121_fight_watch/watch = user?.z121_fight_watch
	if(watch && watch.fighter == src && watch.manual_keys?[_key])
		watch.manual_keys -= _key
		watch.manual_until = world.time + 1 SECONDS
		watch.waiting_for_release = FALSE
	return ..()

/datum/z121_fight_watch/proc/manual_active()
	if(length(manual_buttons) || player.intended_direction || player.next_move_dir_add || player.active_mousedown_item || player.selected_target[1])
		return TRUE
	if(fighter.channeling_spell || fighter.in_throw_mode || fighter.z121_dash || (player.charging && !player.z121_fight?.pressed_intent))
		return TRUE
	if(!manual_until)
		return FALSE
	for(var/key in manual_keys)
		if(player.keys_held[key])
			return TRUE
	return fighter.doing || fighter.is_swinging() || fighter.dualwield_processing || player.z121_fight?.releasing

// 只在待命控制器已有的处理周期更新时间。输入仍按住时不消耗恢复宽限期。
/datum/z121_fight_watch/proc/update_controls()
	if(manual_active())
		if(!manual_until)
			manual_input()
		waiting_for_release = TRUE
		manual_until = world.time + 1 SECONDS
	else if(waiting_for_release)
		waiting_for_release = FALSE
		manual_until = world.time + 1 SECONDS
	else if(manual_until && world.time >= manual_until)
		manual_until = 0
		manual_keys = null
		// 管理员可能已换装或释放被占用的手，宽限期结束即可复核；身体门槛仍由待命轮询检查。
		if(start_problem)
			retry_at = 0
		player.z121_fight?.resume_equipment()
		if(!paused)
			player.z121_fight?.schedule_extra_turn(urgent = TRUE)
	refresh_toolbar()

/datum/z121_fight_watch/proc/allows_actions()
	return !paused && !manual_until && valid() && !player.click_intercept && !fighter.click_intercept && !player.rts_session && !manual_active()

/datum/z121_ai_fight
	var/control_revision = 0
	var/press_mouse_revision
	var/manual_equipment = FALSE
	var/turn_control_revision = 0
	var/restore_hand
	var/list/restore_items

/datum/z121_ai_fight/proc/pilot_can_act()
	return !QDELETED(src) && !finishing && (!player || ((!busy || turn_control_revision == control_revision) && player.z121_fight == src && player.z121_fight_watch?.allows_actions()))

// 让出操作时丢弃计划。已提交的挥击、战技及其回执仍由原生流程结算。
/datum/z121_ai_fight/proc/interrupt_pilot_actions()
	close_tempo_sample()
	close_rest_observation()
	finish_early_bind("手动接管", restore_posture = FALSE)
	mark_pilot_fatigue("操作中断")
	forget_old_level_warnings()
	clear_pilot_focus()
	cancel_extra_turn()
	cancel_weapon_switch()
	close_counter_window("手动接管")
	counter_ready = FALSE
	interrupt_rise("手动接管")
	if(level_in_flight && !level_in_flight.committed)
		level_in_flight.interrupted = "手动接管"
		end_level_travel(level_in_flight, level_in_flight.interrupted)
	if(!releasing && pressed_intent)
		cancel_press(restore_posture = FALSE)
	cancel_special_wait("控制权变更")
	control_revision++
	forget_route()
	reset_rest_route()
	rest_retreat_target = null
	search_path = null
	reset_angle_plan()
	reset_parry_step()
	forget_rhythm_step()
	weapon_before_shield = null
	raised_offhand_shield = null
	stop_short_chase()

// 手动操作后以管理员最后的选择为还原基准。开战时的武器和手位仍单独用于复盘、拾回。
/datum/z121_ai_fight/proc/yield_equipment()
	manual_equipment = TRUE
	ai_zone = null
	applied_attack_mode = null
	pre_attack_mode = null
	forget_starting_grip()

/datum/z121_ai_fight/proc/resume_equipment()
	if(!manual_equipment || QDELETED(fighter))
		return
	manual_equipment = FALSE
	restore_hand = fighter.active_hand_index
	restore_items = fighter.held_items.Copy()
	original_indices = list(fighter.l_index, fighter.r_index)
	original_unarmed_indices = list(fighter.l_ua_index, fighter.r_ua_index)
	original_offhand_active = fighter.oactive
	original_zone = fighter.zone_selected
	original_aimheight = fighter.aimheight
	original_defense = fighter.d_intent
