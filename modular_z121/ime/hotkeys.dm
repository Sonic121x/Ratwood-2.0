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

/client/proc/z121_sync_ime(modern_macros = null)
	if(!isnull(modern_macros))
		z121_modern_macros = modern_macros
	var/enabled = z121_modern_macros && prefs?.hotkeys && !prefs.z121_ime_disabled && byond_version >= 516 && connection == "seeker"
	if(enabled == z121_ime_active)
		return
	z121_ime_active = enabled
	if(enabled)
		winset(src, "z121_ime", "is-visible=true")
		src << output('modular_z121/ime/hotkeys.html', "z121_ime")
	else
		// 只归还本控件持有的焦点，不打断命令栏或其他窗口的输入。
		src << output("0", "z121_ime:stopHotkeys")
		winset(src, null, list("command" = ".winset \"z121_ime.focus=true ? map.focus=true\""))
		winset(src, "z121_ime", "is-visible=false")

// 地图收到按下，浏览器收到松开时，只释放游戏确实还按着的键。
/client/verb/z121_map_key_up(key_name as text)
	set name = "Z121MapKeyUp"
	set hidden = TRUE
	set instant = TRUE
	if(z121_ime_active && keys_held[key_name])
		keyUp(key_name)
