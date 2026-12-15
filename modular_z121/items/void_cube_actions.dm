// 快捷存取和界面共用同一个操作锁。count 以基础单位计，封存物及旧快照各占一件。
/obj/item/void_cube/proc/cube_result(message, count = 0, tone = "warning", hands = 0, floor_count = 0)
	return list("message" = message, "count" = count, "tone" = tone, "hands" = hands, "floor_count" = floor_count)

/obj/item/void_cube/proc/run_cube_action(mob/user, action, list/params)
	if(!can_use_cube(user))
		return cube_result("现在无法操作虚空魔方。")
	var/datum/z121_void_cube_session/session = cube_sessions[user]
	var/list/result
	if(busy)
		result = cube_result("魔方正在处理另一项操作。")
	else
		busy = TRUE
		try
			switch(action)
				if("store")
					var/obj/item/target
					for(var/obj/item/I in user.held_items)
						if(REF(I) == params["item"])
							target = I
							break
					result = store_item(target, user)
				if("store_all")
					result = store_hands(user, params["items"])
				if("gather")
					result = set_gather_mode(user, params["mode"])
				if("gather_ground")
					// Only the in-world click handler supplies a live item here.
					result = gather_ground(params["target"], user)
				if("extract", "extract_selected")
					var/destination = params["destination"]
					if(!isnull(destination) && !(destination in list("auto", "floor")))
						result = cube_result("请选择有效的取出位置。")
					else if(action == "extract")
						result = retrieve_item(params["id"], user, params["amount"], destination == "floor")
					else if(session)
						result = extract_selected(user, session, destination == "floor")
		catch(var/exception/error)
			log_runtime("Void cube operation failed: [error]")
			result = cube_result("操作中断，请核对库存和手中物品。")
		busy = FALSE
	if(!result)
		result = cube_result("当前操作已失效，请重新打开魔方。")
	if(!QDELETED(session))
		session.message = result["message"]
		session.tone = result["tone"]
	return result

/obj/item/void_cube/proc/store_hands(mob/user, list/items)
	if(!islist(items) || !length(items) || length(items) > length(user.held_items))
		return cube_result("请重新选择要存入的手持物品。")
	// 使用客户端看到的物品和当前手持物的交集，避免把刚换到手上的东西存入。
	var/list/targets = list()
	for(var/obj/item/I in user.held_items)
		if(I != src && (REF(I) in items))
			targets |= I
	var/stored = 0
	var/list/messages = list()
	var/warning = FALSE
	for(var/obj/item/I in targets)
		if(!can_use_cube(user))
			break
		var/list/result = store_item(I, user)
		stored += result["count"]
		messages += result["message"]
		if(result["tone"] == "warning")
			warning = TRUE
	if(length(messages) < length(items))
		messages += "部分物品已不在手中或无法操作。"
		warning = TRUE
	return cube_result(messages.Join(" "), stored, warning ? "warning" : "success")

/obj/item/void_cube/proc/record_units(list/record)
	return record["mode"] == "counted" ? record["count"] : 1

/obj/item/void_cube/proc/valid_amount(list/record, amount)
	return record && isnum(amount) && amount >= 1 && amount <= Z121_CUBE_EXTRACT_LIMIT && amount == round(amount) && amount <= record_units(record)

/obj/item/void_cube/proc/set_pick(datum/z121_void_cube_session/session, id, amount)
	if(!istext(id) || !isnum(amount))
		return
	if(amount == 0)
		session.picks -= id
		return
	var/list/record = find_record(id)
	if(!valid_amount(record, amount) || invalid_seal(record))
		session.message = "物品已失效或数量不足，请重新选择。"
		session.tone = "warning"
		return
	var/total = amount
	for(var/key in session.picks)
		if(key != id)
			total += session.picks[key]
	if(total > Z121_CUBE_EXTRACT_LIMIT)
		session.message = "每批最多取出 [Z121_CUBE_EXTRACT_LIMIT] 个单位。"
		session.tone = "warning"
		return
	session.picks[id] = amount

/obj/item/void_cube/proc/extract_selected(mob/user, datum/z121_void_cube_session/session, floor_only)
	// The client chooses the destination, never the contents of a pending batch.
	var/list/requested = session.picks.Copy()
	if(!length(requested))
		return cube_result("请先勾选要取出的物品。")
	var/total = 0
	for(var/id in requested)
		total += requested[id]
	if(total > Z121_CUBE_EXTRACT_LIMIT)
		return cube_result("每批最多取出 [Z121_CUBE_EXTRACT_LIMIT] 个单位。")
	var/in_hands = 0
	var/on_floor = 0
	var/first_failure
	for(var/id in requested)
		if(QDELETED(session) || !can_operate(user))
			first_failure = "已停止操作。"
			break
		var/list/result = retrieve_item(id, user, requested[id], floor_only)
		in_hands += result["hands"]
		on_floor += result["floor_count"]
		var/remaining = requested[id] - result["count"]
		if(!QDELETED(session))
			if(remaining > 0)
				session.picks[id] = remaining
			else
				session.picks -= id
		if(remaining > 0 && !first_failure)
			first_failure = result["message"]
	var/released = in_hands + on_floor
	var/summary = "本批取出 [released] / [total]（手中 [in_hands]，脚下 [on_floor]）。"
	if(first_failure)
		summary += " [first_failure]"
	return cube_result(summary, released, first_failure ? "warning" : "success", in_hands, on_floor)
