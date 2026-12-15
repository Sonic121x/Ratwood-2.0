/client/var/datum/z121_reagent_spawner/z121_reagent_panel

/client/proc/z121_spawn_reagent()
	set category = "MOD"
	set name = "生成试剂"
	set desc = "选择容器和试剂用量，生成一份配制好的成品。"
	if(!mob || !check_rights_for(src, R_SPAWN))
		return
	if(QDELETED(z121_reagent_panel) || z121_reagent_panel.owner != mob)
		QDEL_NULL(z121_reagent_panel)
		z121_reagent_panel = new(mob)
	z121_reagent_panel.ui_interact(mob)

/datum/z121_reagent_spawner
	var/client/admin
	var/mob/owner
	var/ticket = 0
	var/notice
	var/notice_error = FALSE

/datum/z121_reagent_spawner/New(mob/user)
	. = ..()
	owner = user
	admin = user.client
	RegisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))

/datum/z121_reagent_spawner/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_reagent_spawner/Destroy()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(admin?.z121_reagent_panel == src)
		admin.z121_reagent_panel = null
	owner = null
	admin = null
	return ..()

/datum/z121_reagent_spawner/proc/can_use(mob/user)
	if(QDELETED(src) || QDELETED(owner) || user != owner || !admin || owner.client != admin || admin.mob != owner)
		return FALSE
	return admin.z121_reagent_panel == src && admin.holder?.owner == admin && check_rights_for(admin, R_SPAWN)

/datum/z121_reagent_spawner/ui_state(mob/user)
	return ADMIN_STATE(R_SPAWN)

/datum/z121_reagent_spawner/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_reagent_spawner/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ReagentSpawner", "生成试剂")
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		if(!ui.open("无法打开生成试剂面板，请先关闭其他窗口。") && !QDELETED(ui))
			ui.close()

/datum/z121_reagent_spawner/ui_close(mob/user)
	notice = null
	notice_error = FALSE
	return ..()

/datum/z121_reagent_spawner/ui_data(mob/user)
	if(!can_use(user))
		return list()
	return list("ticket" = ticket, "notice" = notice, "error" = notice_error)

/datum/z121_reagent_spawner/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.closing || ui.user != usr || !can_use(usr))
		return FALSE
	if(action != "spawn" || !isnum(params["ticket"]) || params["ticket"] != ticket)
		return FALSE
	// 先消耗本次提交凭据，防止同一次点击被多次处理。
	ticket++
	notice_error = !spawn_container(params["container"], params["recipe"], params["noReact"])
	return TRUE

/datum/z121_reagent_spawner/proc/reject(message)
	notice = message
	return FALSE

/datum/z121_reagent_spawner/proc/spawn_container(container_id, raw_recipe, no_react)
	if(!istext(container_id) || !container_paths[container_id])
		return reject("请选择有效的容器。")
	if(!istext(raw_recipe) || length(raw_recipe) > 65535 || !isnum(no_react) || !(no_react in list(FALSE, TRUE)))
		return reject("配方或反应选项无效。")
	var/list/rows
	try
		rows = json_decode(raw_recipe)
	catch
		return reject("无法读取配方。")
	if(!islist(rows) || !length(rows) || length(rows) > length(reagent_paths))
		return reject("请选择有效的试剂。")

	// 配方以十分之一单位的整数传输和累加，换容器后也以服务端容量为准。
	var/obj/item/reagent_containers/glass/container_type = container_paths[container_id]
	var/capacity = initial(container_type.volume)
	var/list/doses = list()
	var/total = 0
	for(var/list/row as anything in rows)
		if(!islist(row) || !istext(row["id"]))
			return reject("配方中的试剂数据无效。")
		var/path = reagent_paths[row["id"]]
		if(!path || !GLOB.chemical_reagents_list[path])
			return reject("配方中含有未注册的试剂。")
		var/tenths = row["tenths"]
		if(!isnum(tenths) || tenths < 1 || tenths != round(tenths))
			return reject("用量必须是 0.1 单位的正整数倍。")
		total += tenths
		if(total > capacity * 10)
			return reject("已超出容器的 [capacity] 单位容量，请减量或更换容器。")
		doses[path] += tenths

	var/turf/location = get_turf(owner)
	if(!location)
		return reject("当前位置无法生成容器。")
	var/obj/item/reagent_containers/glass/container = new container_type(location)
	if(QDELETED(container) || !container.reagents || container.reagents.maximum_volume * 10 < total)
		qdel(container)
		return reject("容器无法使用或实际容量不足。")
	var/datum/reagents/holder = container.reagents
	holder.clear_reagents()
	if(holder.total_volume || !fill_container(holder, doses))
		qdel(container)
		return reject("未能按配方完整装填，已取消生成。")

	var/ingredients = holder.log_list()
	var/mode = no_react ? "本次装填不反应" : "正常反应"
	log_admin("[key_name(owner)] 在 [COORD(location)] 生成试剂 [container_type]（[mode]）：[ingredients]")
	spawn_message_admins("[key_name_admin(owner)] 在 [COORD(location)] 生成了 [total / 10] 单位试剂（[container_type]，[mode]）。")
	if(!no_react)
		holder.handle_reactions()
	if(QDELETED(container) || QDELETED(holder))
		notice = "配方已发生反应，容器已消耗。"
		return TRUE
	var/held = can_use(owner) && isliving(owner) && owner.can_hold_items() && owner.put_in_hands(container)
	notice = "已生成 [container.name]，内含 [round(holder.total_volume, 0.1)] 单位试剂，已放在[held ? "手中" : "脚下"]。"
	return TRUE

/datum/z121_reagent_spawner/proc/fill_container(datum/reagents/holder, list/doses)
	var/capacity = holder.maximum_volume
	for(var/path in doses)
		var/amount = doses[path] / 10
		// 总量已经按整数核对过。仅在满瓶时对齐浮点尾差，避免末份 0.1 被截断后自动清除。
		var/next_volume = holder.total_volume + amount
		if(next_volume > capacity && round(next_volume, 0.1) == capacity)
			holder.maximum_volume = next_volume
		var/added = holder.add_reagent(path, amount, no_react = TRUE)
		holder.maximum_volume = capacity
		if(!added || round(holder.get_reagent_amount(path) * 10, 1) != doses[path])
			return FALSE
	holder.total_volume = round(holder.total_volume, 0.1)
	return TRUE
