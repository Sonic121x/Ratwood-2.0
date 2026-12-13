// Game panel and map tools inspired by Bubberstation's SpawnPanel at 1dc8656aebf.
/client/var/datum/z121_game_panel/z121_game_panel

/client/proc/open_z121_game_panel()
	if(!mob || !check_rights_for(src, R_ADMIN))
		return
	if(QDELETED(z121_game_panel) || z121_game_panel.owner != mob)
		QDEL_NULL(z121_game_panel)
		z121_game_panel = new(mob)
	z121_game_panel.ui_interact(mob)

/datum/z121_game_panel
	var/client/admin
	var/mob/owner
	var/mode = ""
	var/sample_path
	var/sample_id = 0
	var/notice

/datum/z121_game_panel/New(mob/user)
	owner = user
	admin = user.client
	RegisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))

/datum/z121_game_panel/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_game_panel/Destroy()
	stop_picking()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(admin?.z121_game_panel == src)
		admin.z121_game_panel = null
	admin = null
	owner = null
	return ..()

/datum/z121_game_panel/proc/can_use(mob/user)
	if(QDELETED(src) || QDELETED(owner) || user != owner || !admin || admin.mob != owner || owner.client != admin)
		return FALSE
	return admin.z121_game_panel == src && admin.holder?.owner == admin && check_rights_for(admin, R_ADMIN)

/datum/z121_game_panel/proc/can_spawn(mob/user)
	return can_use(user) && check_rights_for(admin, R_SPAWN)

/datum/z121_game_panel/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/datum/z121_game_panel/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_game_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "GamePanel", "游戏面板")
		ui.close_on_mob_transfer = TRUE
		if(!ui.open("无法打开游戏面板，请先关闭其他窗口。") && !QDELETED(ui))
			ui.close()

/datum/z121_game_panel/ui_close(mob/user)
	stop_picking()
	notice = null
	sample_path = null
	return ..()

/datum/z121_game_panel/ui_assets(mob/user)
	if(!can_spawn(user))
		return list()
	return list(get_asset_datum(/datum/asset/json/z121_game_catalog))

/datum/z121_game_panel/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	return list(
		"cap" = ADMIN_SPAWN_CAP,
		"nameMax" = MAX_NAME_LEN,
		"qualities" = z121_game_panel_qualities(),
		"categories" = z121_game_panel_categories(),
	)

/datum/z121_game_panel/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/atom/marked = admin.holder.marked_datum
	var/marked_label
	if(istype(marked) && !QDELETED(marked))
		marked_label = "[marked.building_label_display("name", marked.name)] ([marked.type])"
	return list(
		"canSpawn" = can_spawn(user),
		"canMode" = SSticker.IsRoundInProgress(),
		"canSecret" = !SSticker.HasRoundStarted() && GLOB.master_mode == "secret",
		"marked" = marked_label,
		"bounds" = list(world.maxx, world.maxy, world.maxz),
		"mode" = mode,
		"samplePath" = sample_path,
		"sampleId" = sample_id,
		"notice" = notice,
	)

/datum/z121_game_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.user != usr || ui.closing || !can_use(usr))
		return FALSE
	if(action == "cancel")
		stop_picking()
		notice = null
		return TRUE
	if(mode)
		return FALSE
	notice = null
	switch(action)
		if("gameMode")
			if(SSticker.IsRoundInProgress())
				admin.holder.forceGamemode(owner)
			return TRUE
		if("secret")
			admin.holder.HandleFSecret()
			return TRUE
		if("mark")
			start_picking("mark")
			return TRUE

	if(!can_spawn(usr))
		notice = "你没有生成权限。"
		return TRUE
	switch(action)
		if("duplicate")
			var/atom/marked = admin.holder.marked_datum
			var/turf/here = get_turf(owner)
			if(!istype(marked) || QDELETED(marked) || !here)
				notice = "标记或当前位置无效，无法复制。"
				return TRUE
			var/copied_type = marked.type
			var/location = "[format_text(get_building_area_display(here))] [COORD(here)]"
			var/atom/copy = DuplicateObject(marked, perfectcopy = TRUE, newloc = here)
			if(QDELETED(copy))
				notice = "未能复制标记对象。"
			else
				notice = "已在当前位置复制 [copied_type]。"
				log_admin("[key_name(owner)] duplicated [copied_type] at [location]")
				spawn_message_admins("[key_name_admin(owner)] 在 [location] 复制了 [copied_type]。")
			return TRUE
		if("sample")
			start_picking("sample")
			return TRUE
		if("spawn")
			var/datum/z121_game_spawn/request = new
			if(!request.configure(params))
				notice = request.notice
				return TRUE
			// 自定义修改：因管理员游戏面板更新，注释保留原点选空投分支。
			// if(request.where in list("target", "targetpod", "targethand"))
			if(request.needs_target())
				start_picking("target", request)
			else
				request.execute(owner)
				notice = request.notice
			return TRUE
	return FALSE
