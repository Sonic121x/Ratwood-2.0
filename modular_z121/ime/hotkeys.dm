// 存储关闭状态，缺少该字段的旧存档和新玩家都默认启用。
/datum/preferences/var/z121_ime_disabled = FALSE

/datum/preferences/proc/z121_ime_option(in_preferences = FALSE)
	var/state = z121_ime_disabled ? "已关闭" : "已开启"
	var/action = z121_ime_disabled ? "开启" : "关闭"
	return "<b>中文输入法兼容</b>（仅现代热键）[state] <a href='?_src_=prefs;preference=keybinds;task=toggle_ime;in_preferences=[in_preferences]'>[action]</a><br>"

/datum/preferences/proc/z121_toggle_ime(mob/user, in_preferences)
	if(user.client?.prefs != src)
		return
	z121_ime_disabled = !z121_ime_disabled
	user.client.z121_sync_ime()
	if(!save_preferences())
		to_chat(user, span_warning("无法保存输入法设置，本次连接期间仍然有效。"))
	if(in_preferences)
		ShowChoices(user, 3)
	else
		SetKeybinds(user)

// OOC 的临时按键模式可以和存档中的模式不同。
/client/var/z121_modern_macros = FALSE
/client/var/z121_ime_active = FALSE
/client/var/z121_ime_macros_ready = FALSE
/client/var/z121_ime_warned = FALSE
// 仅在玩家手动启用诊断时统计 W 的按下、松开次数。
/client/var/list/z121_ime_w_events

#define Z121_IME_MACROS "z121_hotkeys"
#define Z121_IME_REFOCUS "map.focus=true ? z121_ime_target.focus=true"

// 复用现代宏里的 Any / Any+UP。每个物理键只走一次现有的 KeyDown / KeyUp。
/client/proc/z121_create_ime_macros()
	var/list/macros = SSinput.macroset_hotkey.Copy()
	var/return_to_game = "z121_ime_target.focus=true input.background-color=[COLOR_INPUT_DISABLED]"
	macros["Tab"] = json_encode(".winset \"input.focus=true ? [return_to_game] : input.focus=true input.background-color=[COLOR_INPUT_ENABLED]\"")
	macros["Escape"] = json_encode(".winset \"input.text=\"\";input.focus=true ? [return_to_game]\"")
	apply_macro_set(Z121_IME_MACROS, macros)
	z121_ime_macros_ready = TRUE

// 透传宏先于默认鼠标动作执行。仅在 2C 按钮持焦时借用独立 INPUT 的失焦通知，
// 让地图在默认动作中接管焦点时能立即交还。整个过程在 Dream Seeker 内完成。
/client/proc/z121_configure_ime_mouse()
	// 比较实际控件的 id，兼容鼠标给出的短名和完整路径，排除角色预览地图。
	var/map_check = "\[\[id as params\]\].id=\[\[map.id as params\]\]"
	var/on_focus = ""
	var/on_blur = "[Z121_IME_REFOCUS];z121_ime_probe.text=\"\""
	var/on_down = "[map_check] ? z121_ime_probe.focus=\[\[z121_ime_target.focus as raw\]\];[Z121_IME_REFOCUS]"
	var/on_up = "z121_ime_probe.focus=true ? z121_ime_target.focus=true;[Z121_IME_REFOCUS]"

	// 诊断时仅在本机记录最后一组焦点事件。按下时覆盖旧记录，松开前保留失焦结果。
	if(z121_ime_w_events)
		var/snapshot = "\[\[z121_ime_target.focus as arg\]\]\[\[map.focus as arg\]\]\[\[z121_ime_probe.focus as arg\]\]"
		var/previous = "\[\[z121_ime_target.text as params\]\]"
		on_focus = ".winset \"z121_ime_target.text=[previous]_F[snapshot]\""
		on_blur = "z121_ime_target.text=[previous]_B[snapshot];[on_blur]"
		on_down = "z121_ime_target.text=D[snapshot];[on_down]"
		on_up = "z121_ime_target.text=[previous]_U[snapshot];[on_up]"

	// INPUT 只在这次按下时获焦，失焦即结束。按钮没有反向切焦的回调。
	winset(src, "z121_ime_probe", list("on-focus" = on_focus, "on-blur" = ".winset \"[on_blur]\""))
	var/list/handlers = list("MouseDown" = on_down, "MouseUp" = on_up)
	for(var/event in handlers)
		winset(src, "[Z121_IME_MACROS]_[event]", list(
			"parent" = Z121_IME_MACROS, "name" = event, "pass-through" = "true",
			"command" = ".winset \"[handlers[event]]\"",
		))

/client/proc/z121_sync_ime(modern_macros = null)
	if(!isnull(modern_macros))
		z121_modern_macros = modern_macros
	var/enabled = z121_modern_macros && prefs?.hotkeys && !prefs.z121_ime_disabled && connection == "seeker"
	if(enabled && (byond_version < 516 || (byond_version == 516 && byond_build < 1674)))
		enabled = FALSE
		if(!z121_ime_warned)
			z121_ime_warned = TRUE
			to_chat(src, span_warning("当前客户端使用普通热键。请升级至 BYOND 516.1674 或更高版本以使用中文输入法兼容。你的兼容设置已保留。"))
	// 重装宏或临时切换热键时，主窗口宏集可能已被替换，需要重新选择。
	if(enabled == z121_ime_active && (!enabled || isnull(modern_macros)))
		return
	z121_clear_keyboard()
	if(z121_ime_active)
		// 先解除监听，再切换或删除控件，避免隐藏时的失焦影响新模式。
		winset(src, "z121_ime_probe", list("on-blur" = "", "on-focus" = ""))
		winset(src, null, list("command" = ".winset \"z121_ime_probe.focus=true ? z121_ime_target.focus=true\""))
		winset(src, "z121_ime_probe", list("parent" = ""))
		z121_ime_w_events = null
		winset(src, "z121_ime_target", list("text" = ""))
	z121_ime_active = enabled
	if(enabled)
		if(!z121_ime_macros_ready)
			z121_create_ime_macros()
		// 和按钮并排放在主窗口左侧的空隙，不占用地图，不接管命令栏。
		winset(src, "z121_ime_probe", list(
			"parent" = "mainwindow", "type" = "INPUT", "pos" = "1,0", "size" = "1x1",
			"is-default" = "false", "no-command" = "true", "saved-params" = "",
		))
		z121_configure_ime_mouse()
		// 自定义修改：skin.dmf 的无动作按钮位于地图左侧原有空隙，不参与布局。
		winset(src, null, list(
			"mainwindow.macro" = Z121_IME_MACROS,
			"input.on-focus" = "Z121ImeInput",
			"z121_ime_target.is-visible" = "true",
		))
		if(!isnull(modern_macros))
			winset(src, "z121_ime_target", "focus=true")
		else
			z121_return_ime_focus()
	else
		// 临时切换经典模式的调用方已经选好宏集。
		if(z121_modern_macros)
			winset(src, "mainwindow", "macro=[SKIN_MACROSET_HOTKEYS]")
			winset(src, null, list("command" = ".winset \"z121_ime_target.focus=true ? map.focus=true\""))
		else
			winset(src, "input", "focus=true;background-color=[COLOR_INPUT_ENABLED]")
		winset(src, null, list("input.on-focus" = "", "z121_ime_target.is-visible" = "false"))

// 手动开启、读取并关闭。只在读结果时查询一次客户端，不读取任何输入框内容。
/client/verb/z121_ime_diagnostics()
	set name = "输入法诊断"
	set hidden = TRUE
	if(!z121_ime_active)
		to_chat(src, span_warning("请先在现代热键模式下开启中文输入法兼容。"))
		return
	var/list/events = z121_ime_w_events
	z121_ime_w_events = events ? null : list(0, 0)
	z121_configure_ime_mouse()
	if(!events)
		winset(src, "z121_ime_target", list("text" = ""))
		to_chat(src, span_notice("输入法诊断已开启。按 Tab 退出命令栏，在地图上按住鼠标并按 W。先松 W，再松鼠标，按 Tab 返回命令栏，再次输入“输入法诊断”查看结果并关闭。"))
		return
	var/trace = winget(src, "z121_ime_target", "text")
	if(!z121_ime_active || z121_ime_w_events)
		return
	winset(src, "z121_ime_target", list("text" = ""))
	var/result = "输入法诊断已关闭。W 按下 [events[1]] 次，松开 [events[2]] 次。"
	if(!length(trace))
		to_chat(src, span_warning("[result]未捕获到焦点事件。"))
		return
	to_chat(src, span_notice("[result]焦点记录为 [html_encode(copytext_char(trace, 1, 101))]（D 按下、F 临时控件获焦、B 失焦、U 松开，三位依次为按钮、地图、临时控件，1 表示持焦）。"))

// 鼠标点进命令栏和 Tab 进入命令栏共用 on-focus，编辑期间不转发文字。
/client/verb/z121_ime_input()
	set name = "Z121ImeInput"
	set hidden = TRUE
	set instant = TRUE
	if(z121_ime_active)
		z121_clear_keyboard()

/client/proc/z121_clear_keyboard()
	// 侧键保存的是按下时的完整组合键，例如 CtrlMOUSE4。
	var/list/mouse_keys = list()
	for(var/button in held_mouse_side_keys)
		mouse_keys += held_mouse_side_keys[button]
	for(var/key in keys_held.Copy())
		if(!(key in mouse_keys))
			release_key(key)
	calculate_move_dir()
	next_move_dir_add = NONE
	next_move_dir_sub = NONE

/client/proc/z121_return_ime_focus()
	if(z121_ime_active)
		winset(src, null, list("command" = ".winset \"[Z121_IME_REFOCUS]\""))

/mob/proc/z121_chat_input(prompt_title, multiline = FALSE)
	client?.z121_ime_input()
	if(multiline)
		. = input(src, "", prompt_title) as message|null
	else
		. = input(src, "", prompt_title) as text|null
	client?.z121_return_ime_focus()

#undef Z121_IME_REFOCUS
#undef Z121_IME_MACROS
