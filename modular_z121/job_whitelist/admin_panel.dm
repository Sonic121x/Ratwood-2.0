/client/var/datum/z121_job_whitelist_panel/z121_job_panel

/datum/admins/proc/z121_handle_job_whitelist_topic(list/href_list)
	if(!href_list["z121_job_whitelist"])
		return FALSE
	owner.z121_open_job_whitelist(ckey(href_list["z121_job_whitelist"]))
	return TRUE

/client/proc/z121_manage_job_whitelist()
	set name = "职业白名单管理"
	set category = "MOD"
	set desc = "管理职业限制、权限组及玩家的长期或本局授权。"
	z121_open_job_whitelist()

/client/proc/z121_open_job_whitelist(account = "")
	if(!mob || !check_rights_for(src, R_ADMIN) || IsAdminAdvancedProcCall())
		return
	if(!GLOB.z121_job_whitelist.current)
		to_chat(src, span_warning("职业白名单尚未载入。"))
		return
	QDEL_NULL(z121_job_panel)
	z121_job_panel = new(mob, account)
	z121_job_panel.ui_interact(mob)

/datum/z121_job_whitelist_panel
	var/client/admin
	var/mob/owner
	var/initial_account
	var/serial = 0
	var/feedback = ""
	var/failed = FALSE
	var/pending = FALSE

/datum/z121_job_whitelist_panel/New(mob/user, account)
	owner = user
	admin = user.client
	initial_account = account
	RegisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))

/datum/z121_job_whitelist_panel/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_job_whitelist_panel/Destroy()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(admin?.z121_job_panel == src)
		admin.z121_job_panel = null
	admin = null
	owner = null
	return ..()

/datum/z121_job_whitelist_panel/proc/can_use(mob/user)
	if(QDELETED(src) || QDELETED(owner) || user != owner || !admin || admin.mob != owner || owner.client != admin)
		return FALSE
	return admin.z121_job_panel == src && admin.holder?.owner == admin && check_rights_for(admin, R_ADMIN)

/datum/z121_job_whitelist_panel/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/datum/z121_job_whitelist_panel/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_job_whitelist_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "JobWhitelist", "职业白名单管理")
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		if(!ui.open("无法打开职业白名单，请先关闭其他窗口。") && !QDELETED(ui))
			ui.close()

/datum/z121_job_whitelist_panel/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/datum/z121_job_whitelist/manager = GLOB.z121_job_whitelist
	var/datum/z121_job_rules/rules = manager.current
	var/list/jobs = list()
	for(var/title in manager.catalog)
		var/datum/job/job = SSjob.GetJob(title)
		jobs += list(list(
			"key" = title,
			"name" = job ? get_loadout_job_display(job.type) : get_job_title_display(title),
			"category" = manager.catalog[title],
			"restricted" = (title in rules.restricted),
		))
	var/list/online = list()
	for(var/client/player in GLOB.clients)
		if(player.ckey)
			online += list(list("account" = player.ckey, "name" = player.key))
	return list(
		"version" = rules.version,
		"readonly" = manager.read_only,
		"warning" = manager.warning,
		"initialAccount" = initial_account,
		"serial" = serial,
		"error" = failed,
		"feedback" = feedback,
		"jobs" = jobs,
		"groups" = rules.group_rows(),
		"grants" = rules.grant_rows(),
		"online" = online,
	)

/datum/z121_job_whitelist_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || !ui || ui.user != usr || ui.closing || !can_use(usr) || IsAdminAdvancedProcCall() || pending)
		return FALSE
	if(action == "refresh")
		serial++
		failed = FALSE
		feedback = "已刷新职业名单及在线玩家。"
		return TRUE
	if(!(action in list("save_jobs", "save_group", "delete_group", "save_player")))
		return FALSE
	pending = TRUE
	var/result = save_changes(action, params, ui)
	pending = FALSE
	if(!can_use(usr) || QDELETED(ui) || ui.closing)
		return FALSE
	serial++
	failed = !!result
	feedback = result || "职业白名单已更新。"
	if(failed)
		log_admin("[key_name(admin)] 职业白名单操作 [action] 未保存。[result]")
	return TRUE

/datum/z121_job_whitelist_panel/proc/save_changes(action, list/params, datum/tgui/ui)
	var/datum/z121_job_whitelist/manager = GLOB.z121_job_whitelist
	var/datum/z121_job_rules/before = manager.current
	if(manager.read_only)
		return manager.warning
	if(params["version"] != before.version)
		return "其他管理员已更新名单，请重新载入后编辑。"
	var/datum/z121_job_rules/draft = before.copy_for_edit()
	var/problem = manager.apply_edit(draft, action, params)
	if(problem)
		return problem
	draft.index_access()
	var/datum/z121_job_changes/changes = new
	changes.compare(before, draft)
	if(!length(changes.entries))
		return "没有需要保存的变更。"
	var/confirmation = changes.confirmation()
	if(confirmation && tgui_alert(owner, confirmation, "确认修改职业白名单", list("确认", "取消")) != "确认")
		return "已取消，修改尚未保存。"

	// 确认窗口等待期间可能发生权限撤销、角色切换、面板关闭或并发编辑。
	if(!can_use(usr) || QDELETED(ui) || ui.user != owner || ui.closing || IsAdminAdvancedProcCall())
		return "管理会话已失效。"
	if(manager.current != before)
		return "其他管理员已更新名单，请重新载入后编辑。"
	var/actor = key_name(admin)
	if(!manager.store_rules(draft))
		log_admin("[actor] 职业白名单写入失败，未应用：[changes.entries.Join("；")]")
		return "职业白名单写入失败，原有权限保持不变。"
	for(var/entry in changes.entries)
		log_admin("[actor] 已更新职业白名单 v[draft.version]：[entry]")
	changes.notify_players()
	for(var/client/viewer in GLOB.admins)
		if(viewer != admin && viewer.z121_job_panel)
			SStgui.update_uis(viewer.z121_job_panel)
	return null
