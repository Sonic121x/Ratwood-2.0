// 收藏属于账号，窗口属于当前连接与身体；旧窗口不能操作新会话。
/client
	var/datum/z121_integrated_commands/z121_commands_panel

/client/proc/z121_integrated_commands()
	set category = "MOD"
	set name = "集成指令"
	set desc = "收藏当前可见的指令，并快捷使用其中可执行的指令。"
	if(!check_rights(R_ADMIN) || !mob)
		return
	if(QDELETED(z121_commands_panel))
		z121_commands_panel = new(mob)
	z121_commands_panel.ui_interact(mob)

/datum/z121_integrated_commands
	var/mob/owner
	var/client/owner_client
	var/account_key
	var/list/admin_verbs_by_id = list()
	var/list/favorites = list()
	var/notice = "点击星标收藏指令，点击执行打开原指令。"
	var/notice_error = FALSE

/datum/z121_integrated_commands/New(mob/user)
	. = ..()
	owner = user
	owner_client = user.client
	account_key = ckey(owner_client.ckey)
	RegisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))
	for(var/list/group as anything in verb_groups())
		for(var/verb_path in group["verbs"])
			admin_verbs_by_id["[verb_path]"] = verb_path
	load_favorites()

/datum/z121_integrated_commands/Destroy()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(owner_client?.z121_commands_panel == src)
		owner_client.z121_commands_panel = null
	owner = null
	owner_client = null
	return ..()

/datum/z121_integrated_commands/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_integrated_commands/proc/can_use(mob/user)
	return !QDELETED(owner) && user == owner && owner_client && user.client == owner_client && owner_client.mob == owner && owner_client.z121_commands_panel == src && check_rights_for(owner_client, R_ADMIN)

/datum/z121_integrated_commands/ui_state(mob/user)
	return can_use(user) ? GLOB.always_state : GLOB.never_state

/datum/z121_integrated_commands/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_integrated_commands/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "IntegratedCommands", "集成指令")
		ui.open()

// 同一指令可能属于多个权限分组，满足任一分组即可；隐藏列表不能作为授权依据。
/datum/z121_integrated_commands/proc/verb_groups()
	return list(
		list("rights" = 0, "verbs" = GLOB.admin_verbs_default + list(/client/proc/show_verbs)),
		list("rights" = R_ADMIN, "verbs" = GLOB.admin_verbs_admin + GLOB.admin_verbs_poll + get_custom_admin_verbs()),
		list("rights" = R_BAN, "verbs" = GLOB.admin_verbs_ban),
		list("rights" = R_FUN, "verbs" = GLOB.admin_verbs_fun),
		list("rights" = R_SERVER, "verbs" = GLOB.admin_verbs_server),
		list("rights" = R_DEBUG, "verbs" = GLOB.admin_verbs_debug + GLOB.admin_verbs_debug_mapping + list(/client/proc/disable_debug_verbs)),
		list("rights" = R_POSSESS, "verbs" = GLOB.admin_verbs_possess),
		list("rights" = R_PERMISSIONS, "verbs" = GLOB.admin_verbs_permissions),
		list("rights" = R_SOUND, "verbs" = GLOB.admin_verbs_sounds + list(/client/proc/play_web_sound)),
		list("rights" = R_SPAWN, "verbs" = GLOB.admin_verbs_spawn),
		list("rights" = R_BUILD, "verbs" = list(/client/proc/togglebuildmodeself)),
		list("rights" = R_STEALTH, "verbs" = list(/client/proc/stealth)),
	)

/datum/z121_integrated_commands/proc/authorized_verbs()
	var/list/result = list()
	var/rights = owner_client.holder.rank.rights
	for(var/list/group as anything in verb_groups())
		if(!group["rights"] || (rights & group["rights"]))
			result |= group["verbs"]
	if(!CONFIG_GET(string/invoke_youtubedl))
		result -= /client/proc/play_web_sound
	return result

// 与现有菜单一致，将显示名称中的空格转换为连字符，交给原生动词系统处理参数。
/datum/z121_integrated_commands/proc/native_command(procpath/verb_path)
	var/command = verb_path.name
	if(!istext(command) || !length(command))
		return ""
	if(copytext(command, 1, 2) == "@")
		command = copytext(command, 2)
	else
		command = replacetext(command, " ", "-")
	return command

// 与状态面板一样，收集客户端、当前角色及其直接携带物品的指令。
/datum/z121_integrated_commands/proc/current_commands(list/counts)
	var/list/current_verbs = owner_client.verbs.Copy()
	current_verbs |= owner.verbs
	for(var/atom/movable/thing as anything in owner.contents)
		current_verbs |= thing.verbs
	var/list/authorized = authorized_verbs()
	var/list/commands = list()
	for(var/procpath/verb_path as anything in current_verbs)
		if(!verb_path)
			continue
		if(!isnull(counts))
			var/command = lowertext(native_command(verb_path))
			if(length(command))
				counts[command] = (counts[command] || 0) + 1
		var/id = "[verb_path]"
		if(admin_verbs_by_id[id])
			if(!(verb_path in authorized) || !(verb_path in owner_client.verbs))
				continue
		else if(verb_path.hidden || !istext(verb_path.category))
			continue
		commands[id] = verb_path
	return commands

/datum/z121_integrated_commands/proc/execution_reason(verb_path, list/counts)
	var/command = native_command(verb_path)
	if(!length(command) || findtext(command, ";") || findtext(command, "\n") || findtext(command, ascii2text(13)))
		return "该指令名称不支持快捷执行。"
	if(counts[lowertext(command)] > 1)
		return "存在同名命令，请从原指令入口使用。"
	return ""

/datum/z121_integrated_commands/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/list/counts = list()
	var/list/commands = current_commands(counts)
	var/list/rows = list()
	// 收藏保留添加顺序，即使切换角色或放下物品也可以查看和取消。
	var/list/ids = favorites.Copy()
	for(var/id in commands)
		ids |= id
	for(var/id in ids)
		var/procpath/current = commands[id]
		var/procpath/verb_path = current || admin_verbs_by_id[id]
		var/list/saved_label = favorites[id]
		var/reason = current ? execution_reason(current, counts) : "当前角色、携带物品或权限未提供该指令。"
		var/command_name = verb_path ? (verb_path.name || id) : (saved_label?["name"] || id)
		var/category = verb_path ? (verb_path.category || "未分类") : (saved_label?["category"] || "未分类")
		var/category_label = z121_emote_category_label(category)
		if(category_label != category)
			command_name = z121_emote_labels()[command_name] || command_name
		rows += list(list(
			"id" = id,
			"name" = command_name,
			"description" = verb_path ? verb_path.desc : id,
			"category" = category_label,
			"favorite" = (id in favorites),
			"available" = !length(reason),
			"reason" = reason,
		))
	return list("commands" = rows, "notice" = notice, "notice_error" = notice_error)

/datum/z121_integrated_commands/proc/save_path()
	return "data/player_saves/[copytext(account_key, 1, 2)]/[account_key]/z121_integrated_commands.sav"

/datum/z121_integrated_commands/proc/load_favorites()
	if(!fexists(save_path()))
		return
	try
		var/savefile/storage = new(save_path())
		var/version
		var/list/saved
		storage["version"] >> version
		storage["favorites"] >> saved
		if(version != 1 || !islist(saved))
			notice = "收藏存档格式无效，暂时使用空收藏。"
			notice_error = TRUE
			log_game("集成指令：读取 [account_key] 的收藏失败，存档格式无效。")
			return
		for(var/id in saved)
			if(istext(id) && copytext(id, 1, 2) == "/")
				favorites |= id
				if(islist(saved[id]))
					favorites[id] = saved[id]
	catch(var/exception/error)
		notice = "读取收藏失败，暂时使用空收藏。"
		notice_error = TRUE
		log_game("集成指令：读取 [account_key] 的收藏失败：[error]")

/datum/z121_integrated_commands/proc/save_favorites(list/updated)
	try
		var/savefile/storage = new(save_path())
		storage["version"] << 1
		storage["favorites"] << updated
		storage.Flush()
	catch(var/exception/error)
		notice = "保存收藏失败，收藏未更新。"
		notice_error = TRUE
		log_game("集成指令：保存 [account_key] 的收藏失败：[error]")
		return FALSE
	favorites = updated
	notice_error = FALSE
	return TRUE

/datum/z121_integrated_commands/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	if(!can_use(ui.user) || usr != owner)
		return FALSE
	if(!(action in list("favorite", "unfavorite", "execute")))
		return FALSE
	var/id = params["id"]
	if(!istext(id))
		return FALSE
	// 移除失效收藏不需要解析路径，也不会调用存档中的任何内容。
	if(action == "unfavorite")
		if(!(id in favorites))
			return FALSE
		var/list/updated = favorites.Copy()
		updated -= id
		if(save_favorites(updated))
			notice = "已取消收藏。"
		return TRUE
	var/list/counts = action == "execute" ? list() : null
	var/list/commands = current_commands(counts)
	var/procpath/verb_path = commands[id]
	if(!verb_path)
		notice = "当前角色、携带物品或权限未提供该指令。"
		notice_error = TRUE
		return TRUE
	if(action == "favorite")
		if(!(id in favorites))
			var/list/updated = favorites.Copy()
			updated[id] = list("name" = verb_path.name, "category" = verb_path.category)
			if(save_favorites(updated))
				notice = "已收藏，重新连接后仍会保留。"
		return TRUE
	var/reason = execution_reason(verb_path, counts)
	if(length(reason))
		notice = reason
		notice_error = TRUE
		return TRUE
	// 命令只来自服务器目录；编码避免名称被解释为额外的界面设置。
	var/command = native_command(verb_path)
	notice = "已交由原指令处理。"
	notice_error = FALSE
	winset(owner_client, null, "command=[url_encode(command)]")
	return TRUE
