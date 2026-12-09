GLOBAL_DATUM_INIT(z121_role_library, /datum/z121_role_library, new)

/datum/z121_role_library
	var/list/records = list()
	var/loaded = FALSE
	var/version = 0
	var/path = "data/z121_antagonist_presets.sav"
	var/library_name = "反派预设"

/datum/z121_role_library/proc/read_library()
	if(loaded)
		return TRUE
	if(fexists(path))
		try
			var/savefile/file = new(path)
			var/list/saved
			var/schema
			file["schema"] >> schema
			file["records"] >> saved
			if(schema != 1 || !islist(saved))
				return FALSE
			for(var/key in saved)
				var/list/entry = saved[key]
				if(!islist(entry) || !istext(entry["json"]) || !isnum(entry["revision"]))
					return FALSE
				version = max(version, entry["revision"])
			records = saved
		catch(var/exception/error)
			log_admin("[library_name]读取失败：[error]")
			return FALSE
	loaded = TRUE
	return TRUE

/datum/z121_role_library/proc/store_record(key, json, expected, icon/sample_icon)
	if(!read_library())
		return "预设库读取失败，已保留原存档。"
	var/list/existing = records[key]
	if((existing?["revision"] || 0) != expected)
		return "预设已被其他管理员更新，请重新加载或另存。"
	var/list/updated = records.Copy()
	var/list/record = list("revision" = version + 1, "json" = json)
	if(sample_icon)
		record["sample"] = sample_icon
	updated[key] = record
	try
		var/savefile/file = new(path)
		file["schema"] << 1
		file["records"] << updated
		file.Flush()
	catch(var/exception/error)
		log_admin("[library_name]写入失败：[error]")
		return "预设写入失败。"
	records = updated
	version++
	return null

/client/var/datum/z121_role_panel/z121_role_panel

/client/proc/z121_antagonist_panel()
	set name = "通用反派生成面板"
	set category = "MOD"
	if(!check_rights(R_ADMIN) || !mob)
		return
	if(QDELETED(z121_role_panel))
		z121_role_panel = new(mob)
	z121_role_panel.ui_interact(mob)

/datum/z121_role_lock
	var/mob/living/carbon/human/body
	var/datum/mind/identity
	var/client/player

/datum/z121_role_lock/New(mob/living/carbon/human/target)
	body = target
	identity = target.mind
	player = target.client
	RegisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_MIND_TRANSFER, COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(invalidate))

/datum/z121_role_lock/proc/invalidate()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_role_lock/proc/valid()
	return !QDELETED(src) && z121_role_eligible(body) && body.mind == identity && body.client == player

/datum/z121_role_lock/Destroy()
	UnregisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_MIND_TRANSFER, COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	body = null
	player = null
	identity = null
	return ..()

/datum/z121_role_panel
	var/mob/admin
	var/client/player
	var/datum/z121_role_lock/locked
	var/notice
	var/list/loaded_config
	var/list/loaded_item_names = list()
	var/load_id = 0
	var/loaded_key
	var/loaded_revision = 0
	var/preview_json
	var/preview_bindings
	var/list/target_slots = list()
	var/slots_json
	var/preview_version
	var/preview_ticket = 0
	var/list/preview_notes
	var/list/item_results = list()
	var/item_query = ""
	var/item_page = 0
	var/item_more = FALSE

/datum/z121_role_panel/New(mob/user)
	admin = user
	player = user.client
	RegisterSignal(admin, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))
	search_items("", 0)

/datum/z121_role_panel/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_role_panel/Destroy()
	SStgui.close_uis(src)
	UnregisterSignal(admin, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(player?.z121_role_panel == src)
		player.z121_role_panel = null
	admin = null
	player = null
	QDEL_NULL(locked)
	return ..()

/datum/z121_role_panel/proc/can_use(mob/user)
	return admin && user == admin && player && user.client == player && player.mob == user && player.z121_role_panel == src && check_rights_for(player, R_ADMIN)

/datum/z121_role_panel/ui_state(mob/user)
	return can_use(user) ? GLOB.always_state : GLOB.never_state

/datum/z121_role_panel/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_role_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AntagonistWorkshop", "通用反派生成面板")
		ui.open()

/datum/z121_role_panel/proc/search_items(query, page)
	var/list/items = z121_role_catalog()["items"]
	var/list/results = list()
	var/skipped = 0
	item_more = FALSE
	for(var/id in items)
		if(length(query) && !findtext(id, query) && !findtext(items[id], query))
			continue
		if(skipped++ < page * 40)
			continue
		if(length(results) >= 40)
			item_more = TRUE
			break
		results[id] = items[id]
	item_results = results
	item_query = query
	item_page = page

/datum/z121_role_panel/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	var/list/data = z121_role_catalog().Copy()
	data -= "items"
	return list("catalog" = data)

/datum/z121_role_panel/proc/set_loaded_config(list/config)
	loaded_config = config
	loaded_item_names = list()
	var/list/items = z121_role_catalog()["items"]
	var/list/rows = list()
	rows += config["items"]
	for(var/list/rite as anything in config["rites"])
		rows += rite["offerings"]
		rows += rite["rewards"]
	for(var/list/row as anything in rows)
		var/id = row["id"]
		loaded_item_names[id] = items[id] || id

/datum/z121_role_panel/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/list/players = list()
	for(var/mob/living/carbon/human/body in GLOB.player_list)
		if(z121_role_eligible(body))
			players += list(list("key" = body.ckey, "name" = body.real_name, "ref" = REF(body), "mind" = REF(body.mind)))
	var/list/presets = list()
	var/list/characters = list()
	var/list/candidates = z121_target_candidates()
	for(var/id in candidates)
		var/mob/living/carbon/human/body = candidates[id]
		var/datum/mind/identity = body.z121_offering_identity()
		characters += list(list("id" = id, "name" = body.real_name, "key" = ckey(identity.key), "dead" = body.stat == DEAD, "online" = !!body.client))
	var/ready = GLOB.z121_role_library.read_library()
	for(var/key in GLOB.z121_role_library.records)
		presets[key] = GLOB.z121_role_library.records[key]["revision"]
	var/target = locked?.valid() ? "[locked.body.real_name]（[locked.player.ckey]）" : null
	return list(
		"players" = players, "target" = target, "presets" = presets,
		"characters" = characters, "slots" = target_slots, "slotsJson" = slots_json, "recipientId" = target ? locked.identity.z121_round_target_id() : null,
		"previewBindings" = preview_bindings,
		"config" = loaded_config, "itemNames" = loaded_item_names, "loadId" = load_id, "loadedKey" = loaded_key, "revision" = loaded_revision,
		"notice" = ready ? notice : "共享预设库读取失败。",
		"preview" = target ? preview_notes : null, "previewJson" = target ? preview_json : null, "ticket" = preview_ticket,
		"items" = item_results, "query" = item_query, "page" = item_page, "more" = item_more,
	)

/datum/z121_role_panel/proc/describe(list/config, list/notes)
	var/list/catalog = z121_role_catalog()
	var/mob/living/carbon/human/body = locked.body
	for(var/list/row as anything in config["stats"])
		notes += "[catalog["stats"][row["id"]]] [body.get_stat(row["id"])] → [clamp(z121_stat_total(body, row["id"]) + row["n"], 1, 20)]"
	for(var/id in config["remove"])
		var/list/sources = body.status_traits?[id]
		notes += "移除 [catalog["traits"][id]]：[length(sources) ? sources.Join("、") : "当前未持有"]"
	for(var/id in config["add"])
		notes += "添加特性：[catalog["traits"][id]]"
	for(var/id in config["abilities"])
		notes += "授予[catalog["kinds"][id]]：[catalog["abilities"][id]]"
	for(var/list/row as anything in config["items"])
		notes += "[catalog["items"][row["id"]]] × [row["n"]]（空槽、空手、脚边）"
	if(length(config["member"]))
		notes += "招募为「[config["member"]]」，阵营共 [config["limit"]] 个名额。"
	var/static/list/modes = list("item" = "消耗物品", "corpse" = "遗体", "living" = "活体非致死", "lethal" = "活体致死")
	if(length(config["rites"]))
		notes += "法阵图案：[catalog["patterns"][config["pattern"] || "psydon_chalky"]]"
	for(var/list/rite as anything in config["rites"])
		notes += "[rite["name"]]：[modes[rite["mode"]]]，阵营目标 [rite["count"]] 次"
		if(rite["mode"] == "item")
			for(var/list/row as anything in rite["offerings"])
				notes += "祭品：[catalog["items"][row["id"]]] × [row["n"]]"
		for(var/list/row as anything in rite["rewards"])
			notes += "奖励：[catalog["items"][row["id"]]] × [row["n"]]"
		for(var/id in rite["abilities"])
			notes += "解锁：[catalog["abilities"][id]]"
		for(var/list/row as anything in rite["stats"])
			notes += "每次献祭：[catalog["stats"][row["id"]]] [row["n"] > 0 ? "+" : ""][row["n"]]"
		for(var/id in rite["traits"])
			notes += "主持者获得特性：[catalog["traits"][id]]"

/datum/z121_role_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || !ui || ui.user != usr || !can_use(usr))
		return FALSE
	var/datum/z121_role_library/library = GLOB.z121_role_library
	if(action == "items")
		if(istext(params["query"]) && length_char(params["query"]) <= 256 && z121_role_integer(params["page"], 0, 1000))
			search_items(params["query"], params["page"])
		return TRUE
	if(action == "lock")
		preview_json = null
		preview_notes = null
		QDEL_NULL(locked)
		var/client/selected = GLOB.directory[params["key"]]
		var/mob/living/carbon/human/body = selected?.mob
		if(z121_role_eligible(body) && REF(body) == params["ref"] && REF(body.mind) == params["mind"])
			locked = new(body)
			notice = "目标已锁定。"
		else
			notice = "角色已变化，请重新选择。"
		return TRUE
	if(!library.read_library())
		return TRUE
	var/key = params["key"]
	if(action == "load")
		var/list/record = istext(key) ? library.records[key] : null
		if(record)
			set_loaded_config(z121_decode_role_config(record["json"]))
			loaded_key = key
			loaded_revision = record["revision"]
			load_id++
			target_slots = list()
			preview_json = null
			preview_notes = null
			notice = "已加载「[key]」。"
		return TRUE
	if(!(action in list("preview", "generate", "save")))
		return FALSE
	var/json = params["json"]
	if(!istext(json) || length(json) > 100000)
		notice = "配置过大或格式无效。"
		return TRUE
	var/list/config
	try
		config = z121_decode_role_config(json)
	catch
		notice = "配置格式无效。"
		return TRUE
	notice = z121_role_validate(config)
	if(notice)
		return TRUE
	if(action == "save")
		if(!z121_role_text(key, 64))
			notice = "请填写预设名（最多 64 字）。"
			return TRUE
		notice = library.store_record(key, json, params["revision"])
		if(!notice)
			set_loaded_config(config)
			loaded_key = key
			loaded_revision = library.version
			notice = "已保存「[key]」。"
		return TRUE
	var/binding_json = params["bindings"]
	var/list/choices
	if(istext(binding_json) && length(binding_json) <= 100000)
		try
			choices = json_decode(binding_json)
		catch
			choices = null
	if(!islist(choices))
		notice = "指定角色绑定格式无效。"
		return TRUE
	if(!locked?.valid() || locked.body.z121_current_role())
		notice = "请锁定一名尚未获得通用反派身份的在线角色。"
		preview_json = null
		preview_notes = null
		return TRUE
	config = z121_active_role_config(config)
	var/datum/z121_role_lock/target_lock = locked
	if(is_banned_from(target_lock.player.ckey, ROLE_SYNDICATE))
		notice = "该玩家当前无法接受反派身份。"
		preview_json = null
		preview_notes = null
		return TRUE
	if(!can_use(usr) || locked != target_lock || !target_lock?.valid())
		return TRUE
	var/list/notes = list()
	notice = z121_role_powers(locked.body, config, notes)
	if(notice)
		preview_json = null
		preview_notes = null
		return TRUE
	describe(config, notes)
	var/list/templates = list()
	notice = z121_freeze_role_templates(config, library.records, templates)
	if(notice)
		preview_json = null
		preview_notes = null
		return TRUE
	target_slots = z121_target_slots(config, templates, loaded_key)
	slots_json = json
	var/list/bound = list("kill" = list(), "sacrifice" = list())
	notice = z121_bind_targets(target_slots, choices, locked.identity, bound, notes)
	if(notice)
		preview_json = null
		preview_notes = null
		return TRUE
	if(action == "preview" || preview_json != json || preview_bindings != binding_json || params["ticket"] != preview_ticket || preview_version != library.version || json_encode(notes) != json_encode(preview_notes))
		preview_json = json
		preview_bindings = binding_json
		preview_version = library.version
		preview_ticket++
		preview_notes = notes
		notice = "请核对预览后生成。"
		return TRUE
	preview_json = null
	preview_notes = null
	var/mob/living/carbon/human/recipient = locked.body
	var/datum/team/z121_custom/team = new
	team.name = html_encode(config["name"])
	team.recruit_limit = config["limit"]
	team.templates = templates
	team.install_target_goals(bound)
	var/list/receipt = list()
	notice = team.grant_role(recipient, config, receipt)
	if(notice)
		if(!length(team.members))
			QDEL_LIST(team.objectives)
			qdel(team)
		return TRUE
	notice = "已为 [recipient.real_name] 生成「[config["name"]]」。[receipt.Join("；")]"
	log_admin("[key_name(admin)] 为 [key_name(recipient)] 创建了阵营 [team.name] ([REF(team)])。")
	message_admins("[key_name_admin(admin)] 为 [key_name_admin(recipient)] 创建了自定义反派「[team.name]」。")
	return TRUE
