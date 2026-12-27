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

#define Z121_IME_MACROS "z121_hotkeys"
#define Z121_IME_REFOCUS ".winset \"map.focus=true ? z121_ime_target.focus=true\""

// 复用现代宏里的 Any / Any+UP。每个物理键只走一次现有的 KeyDown / KeyUp。
/client/proc/z121_create_ime_macros()
	var/list/macros = SSinput.macroset_hotkey.Copy()
	var/return_to_game = "z121_ime_target.focus=true input.background-color=[COLOR_INPUT_DISABLED]"
	macros["Tab"] = json_encode(".winset \"input.focus=true ? [return_to_game] : input.focus=true input.background-color=[COLOR_INPUT_ENABLED]\"")
	macros["Escape"] = json_encode(".winset \"input.text=\"\";input.focus=true ? [return_to_game]\"")
	apply_macro_set(Z121_IME_MACROS, macros)
	// 仅在地图持有焦点时归还给按钮。鼠标原本的点击、拖动和侧键照常传递。
	for(var/event in list("MouseDown", "MouseUp"))
		winset(src, "[Z121_IME_MACROS]_[event]", list(
			"parent" = Z121_IME_MACROS, "name" = event, "pass-through" = "true",
			"command" = Z121_IME_REFOCUS,
		))
	z121_ime_macros_ready = TRUE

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
	z121_ime_active = enabled
	if(enabled)
		if(!z121_ime_macros_ready)
			z121_create_ime_macros()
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
		winset(src, null, list("command" = Z121_IME_REFOCUS))

/mob/proc/z121_chat_input(prompt_title, multiline = FALSE)
	client?.z121_ime_input()
	if(multiline)
		. = input(src, "", prompt_title) as message|null
	else
		. = input(src, "", prompt_title) as text|null
	client?.z121_return_ime_focus()

#undef Z121_IME_REFOCUS
#undef Z121_IME_MACROS
