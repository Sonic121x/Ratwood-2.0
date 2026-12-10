/client/var/datum/z121_nest_panel/nest_panel

/client/proc/z121_monster_nest_panel()
	set category = "MOD"
	set name = "怪物巢穴生成"
	if(!check_rights(R_SPAWN) || !mob)
		return
	if(QDELETED(nest_panel))
		nest_panel = new(mob)
	nest_panel.ui_interact(mob)

/datum/z121_nest_panel
	var/client/admin
	var/mob/owner
	var/look_id = "hole"
	var/icon/sample_icon
	var/sample_state
	var/sample_dir = SOUTH
	var/sample_preview
	var/list/loaded_config
	var/list/drop_names = list()
	var/list/item_search
	var/loaded_key
	var/loaded_revision = 0
	var/load_id = 0
	var/place_ticket = 0
	var/notice

/datum/z121_nest_panel/New(mob/user)
	owner = user
	admin = user.client
	RegisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))

/datum/z121_nest_panel/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_nest_panel/Destroy()
	stop_sampling()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(admin?.nest_panel == src)
		admin.nest_panel = null
	admin = null
	owner = null
	sample_icon = null
	return ..()

/datum/z121_nest_panel/proc/can_use(mob/user)
	return !QDELETED(owner) && owner == user && admin && admin.mob == owner && owner.client == admin && admin.nest_panel == src && check_rights_for(admin, R_SPAWN)

/datum/z121_nest_panel/ui_state(mob/user)
	return can_use(user) ? GLOB.always_state : GLOB.never_state

/datum/z121_nest_panel/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_nest_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MonsterNest", "怪物巢穴生成")
		ui.open()

/datum/z121_nest_panel/ui_close(mob/user)
	stop_sampling()
	return ..()

/datum/z121_nest_panel/proc/stop_sampling()
	if(admin?.click_intercept == src)
		admin.click_intercept = null

/datum/z121_nest_panel/proc/set_sample(icon/snapshot, state, direction)
	sample_icon = snapshot
	sample_state = state
	sample_dir = direction
	sample_preview = snapshot ? icon2base64(icon(snapshot, state, direction, 1)) : null

/datum/z121_nest_panel/proc/InterceptClickOn(mob/user, params, atom/target)
	if(!can_use(user))
		stop_sampling()
		return FALSE
	if(!isobj(target) || !isturf(target.loc) || istype(target, /atom/movable/screen))
		to_chat(user, span_warning("请点击地图上的物体，或在巢穴面板中取消取样。"))
		return TRUE
	var/state = target.icon_state || ""
	if(!target.icon || !(state in icon_states(target.icon)))
		to_chat(user, span_warning("这个物体没有可取样的基础图标状态。"))
		return TRUE
	stop_sampling()
	// 仅保存选中状态的图像（含方向和动画），不引用场景物体。
	var/icon/snapshot = new()
	snapshot.Insert(icon(target.icon, state), state)
	set_sample(snapshot, state, target.dir)
	look_id = "sample"
	notice = "已取样：[target.name]。"
	SStgui.update_uis(src)
	return TRUE

/datum/z121_nest_panel/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	var/static/list/gallery
	if(!gallery)
		gallery = list()
		var/list/styles = z121_nest_gallery()
		for(var/id in styles)
			var/list/style = styles[id]
			gallery += list(list("id" = id, "name" = style[1], "image" = icon2base64(icon(style[2], style[3], SOUTH, 1))))
	return list("catalog" = z121_nest_catalog(), "gallery" = gallery, "cap" = ADMIN_SPAWN_CAP)

/datum/z121_nest_panel/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/datum/z121_role_library/library = GLOB.z121_nest_library
	var/ready = library.read_library()
	var/list/keys = list()
	for(var/key in library.records)
		keys += key
	var/turf/tile = get_turf(user)
	return list(
		"look" = look_id, "sample" = sample_preview, "sampling" = admin.click_intercept == src,
		"presets" = keys, "loaded" = loaded_key, "config" = loaded_config, "loadId" = load_id,
		"dropNames" = drop_names, "itemSearch" = item_search,
		"ticket" = place_ticket, "notice" = ready ? notice : "共享预设库读取失败。",
		"here" = tile ? "[tile.x],[tile.y],[tile.z]" : null, "bounds" = list(world.maxx, world.maxy, world.maxz),
	)

/datum/z121_nest_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || !ui || ui.user != usr || !can_use(usr) || params["loadId"] != load_id)
		return FALSE
	var/list/styles = z121_nest_gallery()
	var/key = params["key"]
	switch(action)
		if("items")
			if(istext(params["query"]) && length_char(params["query"]) <= 256 && z121_role_integer(params["page"], 0, 1000))
				item_search = z121_admin_item_page(params["query"], params["page"])
			return TRUE
		if("look")
			if(istext(params["id"]) && (params["id"] in styles || (params["id"] == "sample" && sample_icon)))
				stop_sampling()
				look_id = params["id"]
			return TRUE
		if("sample")
			if(admin.click_intercept == src)
				stop_sampling()
				notice = "取样已取消。"
			else if(admin.click_intercept || owner.click_intercept)
				notice = "请先结束当前的地图点选操作。"
			else
				admin.click_intercept = src
				notice = "请点击地图上要复制外观的物体。"
			return TRUE
		if("load")
			notice = load_preset(key)
			return TRUE
	if(!(action in list("save", "place")))
		return FALSE
	var/raw = params["config"]
	if(!istext(raw) || length(raw) > 65535)
		notice = "配置无效或过长。"
		return TRUE
	var/list/config
	try
		config = json_decode(raw)
	catch
		notice = "无法解析巢穴配置。"
		return TRUE
	notice = z121_nest_config_error(config)
	if(notice)
		return TRUE
	if(action == "save")
		notice = save_preset(key, config)
	else if(params["ticket"] == place_ticket)
		notice = place_nests(config, params["tiles"])
	return TRUE

/datum/z121_nest_panel/proc/save_preset(key, list/config)
	if(!z121_role_text(key, 64))
		return "请输入 1 至 64 字的预设名。"
	key = trim(key)
	var/list/saved = list("config" = config, "look" = look_id)
	if(look_id == "sample")
		saved["state"] = sample_state
		saved["dir"] = sample_dir
	var/datum/z121_role_library/library = GLOB.z121_nest_library
	var/error = library.store_record(key, json_encode(saved), key == loaded_key ? loaded_revision : 0, look_id == "sample" ? sample_icon : null)
	if(error)
		return error
	loaded_key = key
	loaded_revision = library.records[key]["revision"]
	set_loaded_config(config)
	log_admin("[key_name(owner)] 保存了怪物巢穴预设 [key]。")
	return "已保存共享预设「[key]」。"

/datum/z121_nest_panel/proc/load_preset(key)
	var/datum/z121_role_library/library = GLOB.z121_nest_library
	if(!istext(key) || !library.read_library() || !(key in library.records))
		return "共享预设不存在或无法读取。"
	var/list/entry = library.records[key]
	var/list/saved
	try
		saved = json_decode(entry["json"])
	catch
		return "共享预设格式无效。"
	if(!islist(saved))
		return "共享预设格式无效。"
	var/error = z121_nest_config_error(saved["config"])
	if(error)
		return error
	var/id = saved["look"]
	if(id == "sample")
		var/icon/snapshot = entry["sample"]
		if(!isicon(snapshot) || !(saved["state"] in icon_states(snapshot)) || !z121_role_integer(saved["dir"], 0, 255))
			return "预设中的取样图标无效。"
		set_sample(snapshot, saved["state"], saved["dir"])
	else
		if(!(id in z121_nest_gallery()))
			return "预设中的巢穴外观不存在。"
		set_sample(null, null, SOUTH)
	stop_sampling()
	look_id = id
	set_loaded_config(saved["config"])
	loaded_key = key
	loaded_revision = entry["revision"]
	load_id++
	return "已读取预设「[key]」，请选择放置坐标。"

/datum/z121_nest_panel/proc/set_loaded_config(list/config)
	loaded_config = config
	drop_names = list()
	var/list/items = z121_admin_item_catalog()
	for(var/list/drop as anything in config["drops"])
		drop_names[drop["id"]] = items[drop["id"]]

/datum/z121_nest_panel/proc/place_nests(list/config, raw_tiles)
	var/list/tiles = list()
	var/error = z121_nest_parse_tiles(raw_tiles, tiles)
	if(error)
		return error
	place_ticket++
	var/list/style = z121_nest_gallery()[look_id]
	var/nest_icon = style ? style[2] : sample_icon
	var/nest_state = style ? style[3] : sample_state
	var/nest_dir = style ? SOUTH : sample_dir
	var/static/batch_id = 0
	var/team
	if(config["unify"])
		team = trim(config["faction"])
		if(!length(team))
			team = "z121_nest_batch_[++batch_id]"
	var/list/placed = list()
	for(var/turf/tile as anything in tiles)
		var/obj/structure/spawner/z121_custom/nest = new(tile, config, nest_icon, nest_state, nest_dir, team)
		if(!QDELETED(nest))
			placed += "[tile.x],[tile.y],[tile.z]"
	log_admin("[key_name(owner)] 放置怪物巢穴 [config["name"]]（[length(placed)] 座）：[placed.Join(" / ")]")
	return "已放置 [length(placed)] / [length(tiles)] 座「[config["name"]]」。"
