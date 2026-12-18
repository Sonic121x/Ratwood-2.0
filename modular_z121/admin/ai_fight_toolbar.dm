// 快捷栏只加入代打管理员自己的 screen。观察者共用的角色 HUD 不保存这些对象。
/datum/z121_fight_watch
	var/list/toolbar
	var/atom/movable/screen/z121_pilot_readout/readout
	var/atom/movable/screen/z121_pilot_button/pause_button
	var/toolbar_snapshot

/datum/z121_fight_watch/proc/clear_toolbar()
	if(player && toolbar)
		player.screen -= toolbar
	QDEL_LIST(toolbar)
	toolbar = null
	readout = null
	pause_button = null
	toolbar_snapshot = null

/datum/z121_fight_watch/proc/refresh_toolbar()
	if(!valid() || !fighter.hud_used || fighter.hud_used.hud_version == HUD_STYLE_NOHUD)
		if(toolbar)
			clear_toolbar()
		return
	if(!toolbar)
		readout = new
		toolbar = list(readout)
		var/static/list/actions = list("add" = "添加", "focus" = "主攻", "remove" = "移除", "pause" = "暂停", "stop" = "停止")
		for(var/action in actions)
			var/atom/movable/screen/z121_pilot_button/button = new
			button.pilot_action = action
			// 横向 5 个 40 像素按钮，间距 2 像素，避开顶部指挥键和状态图标。
			button.screen_loc = "EAST-6:[10 + (length(toolbar) - 1) * 42],NORTH-4:23"
			if(action == "pause")
				pause_button = button
			else
				button.set_caption(actions[action])
			toolbar += button
	if(!(readout in player.screen))
		player.screen |= toolbar
		sync_combat_hud()

	// 只用入列时可见的称呼，失联时不查询对手现在的姓名或位置。
	var/mob/living/focus = focus_target()
	var/datum/z121_ai_fight/fight = player.z121_fight
	var/mob/living/current = fight?.enemy
	var/focus_name = focus?.weak_reference ? enemies[focus.weak_reference] : null
	var/current_name = current?.weak_reference ? enemies[current.weak_reference] : null
	var/response = "应对"
	if(focus_name && current_name && current != focus && fight.primary_foe?.priority >= 300 && !paused && !manual_until)
		response = fight.primary_foe.reason == "抓握者" ? "解抓" : "应急"
	var/state = control_label()
	var/snapshot = "[state]\t[paused]\t[length(enemies)]\t[focus_name]\t[response]\t[current_name]\t[last_strike]\t[last_result]"
	if(snapshot == toolbar_snapshot)
		return
	toolbar_snapshot = snapshot
	pause_button.set_caption(paused ? "恢复" : "暂停")
	var/state_color = paused ? "#ffcb85" : "#94e3ca"
	var/summary = "<div style='font-family:Microsoft YaHei,sans-serif;font-size:10px;line-height:14px;color:#f0ede4'>"
	summary += "<b style='color:#ffdb97'>AI代打</b>　<span style='color:[state_color]'>[state]</span>　敌人 [length(enemies)]<br>"
	summary += "<span style='color:#b0c3dd'>主攻</span> [toolbar_name(focus_name) || "自动"]　<span style='color:#b0c3dd'>[response]</span> [toolbar_name(current_name) || "—"]<br>"
	summary += "<span style='color:#b0c3dd'>上一击</span> [last_strike || "—"]<br>"
	summary += "<span style='color:#b0c3dd'>结果</span> [last_result || "—"]</div>"
	readout.maptext = summary

/datum/z121_fight_watch/proc/toolbar_name(label)
	if(!label)
		return
	var/plain = html_decode(label)
	return html_encode(length_char(plain) > 6 ? "[copytext_char(plain, 1, 6)]…" : plain)

// observer.dm 的 sync_observed_screens 还会整份复制被观察者的 client.screen。
// 在同名入口过滤代打私有对象，保留普通 HUD、状态提示和观察视野的原生同步。
/mob/dead/observer/add_observed_screen(atom/movable/screen_object)
	if(!screen_object || !client || istype(screen_object, /atom/movable/screen/z121_pilot_readout) || istype(screen_object, /atom/movable/screen/z121_pilot_button))
		return
	LAZYOR(observed_screens, screen_object)
	client.screen |= screen_object

// 底板只生成一次。战况文字允许点透，只有按钮拦截鼠标。
/atom/movable/screen/z121_pilot_readout
	screen_loc = "EAST-6:10,NORTH-3:14"
	layer = ABOVE_HUD_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	maptext_width = 196
	maptext_height = 60
	maptext_x = 7
	maptext_y = 3

/atom/movable/screen/z121_pilot_readout/Initialize(mapload)
	. = ..()
	var/static/icon/background
	if(!background)
		background = icon('icons/hud/storage.dmi', "blank")
		background.Scale(208, 64)
		background.DrawBox("#101922dc", 1, 1, 208, 64)
		background.DrawBox("#c49a5d", 1, 1, 2, 64)
	icon = background

/atom/movable/screen/z121_pilot_button
	layer = ABOVE_HUD_LAYER
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	maptext_width = 40
	maptext_height = 18
	maptext_y = 4
	var/pilot_action

/atom/movable/screen/z121_pilot_button/Initialize(mapload)
	. = ..()
	var/static/icon/background
	if(!background)
		background = icon('icons/hud/storage.dmi', "blank")
		background.Scale(40, 22)
		background.DrawBox("#627586", 1, 1, 40, 22)
		background.DrawBox("#192631", 2, 2, 39, 21)
	icon = background

/atom/movable/screen/z121_pilot_button/proc/set_caption(label)
	if(name == label)
		return
	name = label
	var/ink = "#eef3f6"
	switch(pilot_action)
		if("focus")
			ink = "#ffdb97"
		if("pause")
			ink = "#94e3ca"
		if("stop")
			ink = "#ffa197"
	maptext = "<div style='font-family:Microsoft YaHei,sans-serif;text-align:center;font-size:11px;color:[ink]'>[label]</div>"

/atom/movable/screen/z121_pilot_button/handle_click(location, control, params)
	var/datum/z121_fight_watch/watch = usr?.client?.z121_fight_watch
	if(!watch?.valid() || !(src in watch.toolbar) || !(src in watch.player.screen))
		return
	var/list/modifiers = params2list(params)
	if(watch.player.rts_changed_button(modifiers) == LEFT_CLICK)
		watch.command(pilot_action)

// 仅拦截已取消的代打手势在同一拍、同一位置补发的 Click。
// 新的鼠标按下或服务器内部发出的无屏幕坐标攻击不受影响。
/datum/z121_cancelled_pick
	var/datum/weakref/released_on
	var/button
	var/screen_position

/datum/z121_cancelled_pick/New(mob/body, atom/target, pressed, position)
	..()
	if(istype(target, /atom/movable/screen/click_catcher))
		target = params2turf(position, get_turf(body.client.eye), body.client)
	released_on = WEAKREF(target)
	button = pressed
	screen_position = position
	RegisterSignal(body, COMSIG_MOB_CLICKON, PROC_REF(block_click))
	RegisterSignal(body.client, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(next_press))
	QDEL_IN(src, world.tick_lag)

/datum/z121_cancelled_pick/proc/next_press()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_cancelled_pick/proc/block_click(mob/source, atom/target, params)
	SIGNAL_HANDLER
	if(!source.client || !released_on || released_on != target?.weak_reference)
		return
	var/list/modifiers = params2list(params)
	if(modifiers[SCREEN_LOC] == screen_position && source.client.rts_changed_button(modifiers) == button)
		qdel(src)
		return COMSIG_MOB_CANCEL_CLICKON

// 使用原生键位设置和鼠标侧键分发。默认不占用已有键位。
/datum/keybinding/admin/z121_pilot
	var/pilot_action

/datum/keybinding/admin/z121_pilot/down(client/user)
	if(!user.z121_fight_watch?.valid())
		return FALSE
	user.z121_fight_watch.command(pilot_action)
	return TRUE

/datum/keybinding/admin/z121_pilot/add
	hotkey_keys = list()
	name = "z121_pilot_add"
	full_name = "AI代打 · 添加敌人"
	pilot_action = "add"

/datum/keybinding/admin/z121_pilot/focus
	hotkey_keys = list()
	name = "z121_pilot_focus"
	full_name = "AI代打 · 指定主攻"
	pilot_action = "focus"

/datum/keybinding/admin/z121_pilot/remove
	hotkey_keys = list()
	name = "z121_pilot_remove"
	full_name = "AI代打 · 移除敌人"
	pilot_action = "remove"

/datum/keybinding/admin/z121_pilot/pause
	hotkey_keys = list()
	name = "z121_pilot_pause"
	full_name = "AI代打 · 暂停或恢复"
	pilot_action = "pause"

/datum/keybinding/admin/z121_pilot/stop
	hotkey_keys = list()
	name = "z121_pilot_stop"
	full_name = "AI代打 · 停止"
	pilot_action = "stop"
