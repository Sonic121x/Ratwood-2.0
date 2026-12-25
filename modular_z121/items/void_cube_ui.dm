/datum/z121_void_cube_session
	var/query = ""
	var/filter = "all"
	var/sort = "recent"
	var/page = 1
	var/selected_id
	var/list/expanded = list()
	/// Record ID → number of units. This survives filters, paging and layout switches.
	var/list/picks = list()
	var/message = "手持物品点击魔方即可存入。数据化会重置物品状态，封存保留原件。"
	var/tone = "info"

/obj/item/void_cube/attack_self(mob/user)
	ui_interact(user)

/obj/item/void_cube/ui_status(mob/user, datum/ui_state/state)
	if(!can_operate(user))
		return UI_CLOSE
	// A held cube is in the inventory, not necessarily in the world view.
	if(user.is_holding(src))
		return min(user.shared_ui_interaction(src), user.IsAdvancedToolUser() ? UI_INTERACTIVE : UI_UPDATE)
	return min(..(), user.shared_ui_interaction(src))

/obj/item/void_cube/ui_interact(mob/user, datum/tgui/ui)
	if(!can_operate(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "VoidCube", name)
		ui.open("暂时无法打开魔方，请先关闭其他窗口。")

/obj/item/void_cube/ui_close(mob/user)
	var/datum/z121_void_cube_session/session = cube_sessions[user]
	cube_sessions -= user
	if(session)
		qdel(session)

/obj/item/void_cube/proc/get_session(mob/user)
	if(!cube_sessions[user])
		cube_sessions[user] = new /datum/z121_void_cube_session
	return cube_sessions[user]

/obj/item/void_cube/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	var/mob/user = ui.user
	if(usr != user || !can_use_cube(user))
		return FALSE
	var/datum/z121_void_cube_session/session = get_session(user)
	// Never accept an in-world pickup target through TGUI.
	switch(action)
		if("store", "store_all", "extract", "extract_selected", "gather")
			run_cube_action(user, action, params)
			return TRUE
	if(busy)
		return FALSE
	switch(action)
		if("pick")
			set_pick(session, params["id"], params["amount"])
		if("clear_picks")
			session.picks.Cut()
		if("inspect")
			session.selected_id = find_record(params["id"]) ? params["id"] : null
			session.expanded.Cut()
		if("expand")
			var/list/record = find_record(session.selected_id)
			var/obj/item/root = record ? record["item"] : null
			if(!QDELETED(root) && root.loc == vault)
				for(var/obj/item/I in root.GetAllContents())
					if(REF(I) == params["node"])
						if(session.expanded[REF(I)])
							session.expanded -= REF(I)
						else
							session.expanded[REF(I)] = TRUE
						break
		if("search")
			if(istext(params["query"]))
				session.query = copytext_char(params["query"], 1, 101)
				session.page = 1
		if("filter")
			if(params["filter"] in list("all", "counted", "sealed"))
				session.filter = params["filter"]
				session.page = 1
		if("sort")
			if(params["sort"] in list("recent", "name", "quantity"))
				session.sort = params["sort"]
				session.page = 1
		if("page")
			if(isnum(params["page"]))
				session.page = max(1, round(params["page"]))
		if("refresh")
			session.message = "已刷新库存与手持物品。"
			session.tone = "info"
		else
			return FALSE
	// Personal navigation and selections shouldn't refresh everyone else's inventory.
	ui.send_update()
	return FALSE

/obj/item/void_cube/proc/item_ui(obj/item/I, detailed = FALSE)
	var/quantity = 1
	if(hasvar(I, "quantity"))
		quantity = I.vars["quantity"]
	else if(hasvar(I, "amount"))
		quantity = I.vars["amount"]
	var/children = 0
	for(var/obj/item/child in I.contents)
		children++
	var/list/data = list(
		"name" = I.name,
		"icon" = "[I.icon]",
		"icon_state" = I.icon_state,
		"quantity" = quantity,
		"children" = children,
		"volume" = I.reagents ? round(I.reagents.total_volume, 0.01) : 0,
	)
	if(detailed)
		data["description"] = I.desc
		data["integrity"] = I.obj_integrity
		data["max_integrity"] = I.max_integrity
		var/list/liquids = list()
		if(I.reagents)
			for(var/datum/reagent/R in I.reagents.reagent_list)
				liquids += list(list("name" = R.name, "volume" = round(R.volume, 0.01)))
		data["liquids"] = liquids
	return data

/obj/item/void_cube/proc/invalid_seal(list/record)
	if(!("item" in record))
		return FALSE
	var/obj/item/I = record["item"]
	return QDELETED(vault) || QDELETED(I) || I.loc != vault

/obj/item/void_cube/proc/record_ui(list/record, detailed = FALSE)
	var/list/data
	if(("item" in record) && !invalid_seal(record))
		data = item_ui(record["item"], detailed)
	else
		data = list("name" = record_name(record), "quantity" = 1, "children" = 0, "volume" = 0)
		var/item_path = record["type"]
		if(ispath(item_path, /obj/item))
			data["icon"] = "[initial(item_path:icon)]"
			data["icon_state"] = initial(item_path:icon_state)
			if(detailed)
				data["description"] = record["mode"] == "counted" ? initial(item_path:desc) : record["desc"]
		if("item" in record)
			data["error"] = "封存物品已失效，记录保留供检查。"
		else if(record["mode"] != "counted")
			data["legacy"] = TRUE
			data["quantity"] = record["amount"] ? record["amount"] : 1
			var/list/liquids = list()
			for(var/list/R in record["reagents"])
				data["volume"] += R["volume"]
				if(detailed)
					var/datum/reagent/reagent = GLOB.chemical_reagents_list[R["type"]]
					liquids += list(list("name" = reagent ? reagent.name : "未知试剂", "volume" = R["volume"]))
			if(detailed)
				data["integrity"] = record["integrity"]
				data["liquids"] = liquids
	data["id"] = record["id"]
	data["mode"] = record["mode"] == "counted" ? "counted" : "sealed"
	if(record["mode"] == "counted")
		data["quantity"] = record["count"]
	return data

/obj/item/void_cube/proc/contents_ui(obj/item/root, datum/z121_void_cube_session/session, list/budget, depth = 0)
	var/list/nodes = list()
	if(depth >= 20)
		if(length(root.contents))
			budget["limited"] = TRUE
		return nodes
	for(var/obj/item/I in root.contents)
		if(budget["remaining"]-- <= 0)
			break
		var/list/node = item_ui(I, !!session.expanded[REF(I)])
		node["id"] = REF(I)
		node["expanded"] = !!session.expanded[REF(I)]
		node["contents"] = list()
		if(node["expanded"])
			node["contents"] = contents_ui(I, session, budget, depth + 1)
		nodes += list(node)
	return nodes

/obj/item/void_cube/proc/hand_entries(mob/user)
	var/list/hands = list()
	for(var/obj/item/I in user.held_items)
		if(I == src)
			continue
		var/list/hand = item_ui(I)
		hand["id"] = REF(I)
		hand["hand"] = user.get_held_index_name(user.is_holding(I))
		hand["mode"] = should_seal(I) ? "sealed" : "counted"
		hand["error"] = storage_reason(I, user)
		hands += list(hand)
	return hands

/obj/item/void_cube/proc/pick_entries(datum/z121_void_cube_session/session, list/by_id)
	var/list/entries = list()
	// Another user or the Eye of Noc can consume stock even on hidden pages.
	for(var/id in session.picks.Copy())
		var/list/record = by_id[id]
		if(!record || invalid_seal(record) || record_units(record) < 1)
			session.picks -= id
			continue
		var/quantity = record_units(record)
		session.picks[id] = min(session.picks[id], quantity)
		entries += list(list(
			"id" = id,
			"name" = record_name(record),
			"mode" = record["mode"] == "counted" ? "counted" : "sealed",
			"quantity" = quantity,
			"amount" = session.picks[id],
		))
	return entries

/obj/item/void_cube/ui_data(mob/user)
	if(!can_operate(user))
		return list()
	var/datum/z121_void_cube_session/session = get_session(user)
	var/list/by_id = index_records()
	var/list/needle = z121_pinyin_query(session.query)
	var/list/matches = list()
	var/kinds = 0
	var/units = 0
	var/sealed = 0
	for(var/i = length(stored_data), i >= 1, i--)
		var/list/record = stored_data[i]
		var/id = record["id"]
		var/mode = record["mode"] == "counted" ? "counted" : "sealed"
		if(mode == "counted")
			kinds++
			units += record["count"]
		else
			sealed++
		if(session.filter != "all" && session.filter != mode)
			continue
		var/display_name = record_name(record)
		if(length(session.query) && !findtext(display_name, session.query) && !z121_pinyin_find(display_name, needle))
			continue
		switch(session.sort)
			if("name")
				matches[id] = display_name
			if("quantity")
				matches[id] = record_units(record)
			else
				matches += id
	if(session.sort == "name")
		sortTim(matches, /proc/cmp_text_asc, associative = TRUE)
	else if(session.sort == "quantity")
		sortTim(matches, /proc/cmp_numeric_dsc, associative = TRUE)
	var/pages = max(1, CEILING(length(matches) / Z121_CUBE_PAGE_SIZE, 1))
	session.page = clamp(session.page, 1, pages)
	var/list/entries = list()
	var/first = (session.page - 1) * Z121_CUBE_PAGE_SIZE + 1
	var/list/selected
	for(var/i = first, i <= min(length(matches), first + Z121_CUBE_PAGE_SIZE - 1), i++)
		var/list/record = by_id[matches[i]]
		entries += list(record_ui(record))
		if(session.selected_id == record["id"])
			selected = record
	var/list/detail
	if(selected)
		detail = record_ui(selected, TRUE)
		detail["contents"] = list()
		var/obj/item/root = selected["item"]
		if(!QDELETED(root) && root.loc == vault)
			var/list/budget = list("remaining" = 200)
			detail["contents"] = contents_ui(root, session, budget)
			detail["tree_limited"] = budget["remaining"] < 0 || budget["limited"]
	else
		session.selected_id = null
		session.expanded.Cut()
	return list(
		"hands" = hand_entries(user),
		"entries" = entries,
		"detail" = detail,
		"picks" = pick_entries(session, by_id),
		"kinds" = kinds,
		"units" = units,
		"sealed" = sealed,
		"query" = session.query,
		"filter" = session.filter,
		"sort" = session.sort,
		"gather" = gather_mode,
		"can_gather" = !!user.is_holding(src),
		"page" = session.page,
		"pages" = pages,
		"matches" = length(matches),
		"message" = session.message,
		"tone" = session.tone,
		"busy" = busy,
		"extract_limit" = Z121_CUBE_EXTRACT_LIMIT,
	)
