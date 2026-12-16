// 消息只属于本次配对。窗口属于具体连接，草稿只在该玩家的客户端保存。
/datum/z121_hyde_session
	var/list/chat_windows = list()
	var/list/reopen_readers = list()
	var/list/draft_keys = list()
	var/list/sent_ids = list()
	var/list/chat_messages = list()
	var/chat_sequence = 0
	var/chat_status

/mob/proc/z121_hyde_communicate()
	set name = "心灵交流（人格）"
	set category = "化身博士"
	set desc = "打开共生面板，查看控制权并与另一人格私下交流。"
	if(usr == src)
		z121_current_hyde()?.open_panel(src)

/datum/z121_hyde_session/proc/open_panel(mob/user)
	if(user?.z121_current_hyde() != src || !participant(user.ckey))
		return
	var/id = user.ckey
	reopen_readers -= id
	var/datum/z121_hyde_panel/panel = chat_windows[id]
	if(panel && !panel.can_use(user))
		qdel(panel)
		panel = null
	if(!panel)
		if(!draft_keys[id])
			draft_keys[id] = GUID()
		panel = new(src, user.client)
		chat_windows[id] = panel
	panel.ui_interact(user)

// Logout 在通知共生管理器之前就会关窗，必须在移动任何 key 或心智之前取快照。
/datum/z121_hyde_session/proc/suspend_panels()
	for(var/id in chat_windows.Copy())
		var/datum/z121_hyde_panel/panel = chat_windows[id]
		var/client/player = panel?.reader
		if(player && player.ckey == id && SStgui.get_open_ui(player.mob, panel))
			reopen_readers[id] = player
		qdel(panel)

/datum/z121_hyde_session/proc/cancel_reopen(mob/source)
	if(source?.ckey)
		reopen_readers -= source.ckey

/datum/z121_hyde_session/proc/reopen_panels(revision)
	if(QDELETED(src) || moving || revision != generation || !intact())
		return
	for(var/id in reopen_readers.Copy())
		var/client/player = reopen_readers[id]
		reopen_readers -= id
		if(player && player.ckey == id && !chat_windows[id] && player.mob?.z121_current_hyde() == src)
			INVOKE_ASYNC(src, PROC_REF(open_panel), player.mob)

/datum/z121_hyde_session/proc/refresh_chat()
	if(moving || QDELETED(src) || !intact())
		return
	var/status = "[guest_active ? "副人格" : "主人格"]掌控身体[deadline ? "" : "，轮换暂停"]。"
	if(status != chat_status)
		chat_status = status
		z121_mindlink_append(chat_messages, ++chat_sequence, "系统", null, status)
	for(var/id in chat_windows.Copy())
		var/datum/z121_hyde_panel/panel = chat_windows[id]
		if(!panel?.can_use(panel.reader?.mob))
			qdel(panel)
		else
			SStgui.update_uis(panel)
	if(length(reopen_readers))
		addtimer(CALLBACK(src, PROC_REF(reopen_panels), generation), 1, TIMER_UNIQUE)

/datum/z121_hyde_session/proc/close_chat()
	reopen_readers.Cut()
	for(var/id in chat_windows.Copy())
		qdel(chat_windows[id])
	chat_windows.Cut()
	chat_messages.Cut()
	draft_keys.Cut()
	sent_ids.Cut()

/datum/z121_hyde_session/proc/persona_label(id)
	return id == owner_id ? "主人格 · [body.real_name]" : "副人格 · [alias]"

// 复用群体心灵链接的记录格式与内容过滤，不创建群聊成员、旁观权限或发言冷却。
/datum/z121_hyde_session/proc/send_thought(mob/sender, raw_text)
	if(sender?.z121_current_hyde() != src)
		return "这次共生已结束。"
	var/mob/recipient = partner(sender)
	if(!recipient?.client || recipient.z121_current_hyde() != src)
		return "另一人格暂时离线，心声未送达。"
	if(GLOB.say_disabled || (sender.client.prefs.muted & MUTE_IC))
		return "当前已被禁言，无法传递心声。"
	var/message = z121_mindlink_text(raw_text)
	if(!length(message))
		return "请先写下你的心声。"
	if(z121_mindlink_blocked(message))
		return "消息包含 IC 聊天中被禁止的词语，未发送。"
	var/speaker = sender.ckey == owner_id ? "owner" : "guest"
	var/label = persona_label(sender.ckey)
	chat_sequence++
	z121_mindlink_append(chat_messages, chat_sequence, label, speaker, message)
	announce(span_notice("<b>【心灵交流 · [html_encode(label)]】</b>[html_encode(message)]"))
	log_directed_talk(sender, recipient, html_encode(message), LOG_SAY, "化身博士")
	return null

/datum/z121_hyde_panel
	var/datum/z121_hyde_session/session
	var/client/reader
	var/reader_id
	var/token
	var/last_request = 0
	var/ack = 0
	var/error
	var/history_before

/datum/z121_hyde_panel/New(datum/z121_hyde_session/pair, client/player)
	..()
	session = pair
	reader = player
	reader_id = player.ckey
	token = GUID()

/datum/z121_hyde_panel/Destroy()
	if(session?.chat_windows[reader_id] == src)
		session.chat_windows -= reader_id
	SStgui.close_uis(src)
	reader = null
	session = null
	return ..()

/datum/z121_hyde_panel/proc/can_use(mob/user)
	return !QDELETED(src) && !QDELETED(session) && reader && reader.ckey == reader_id && session.chat_windows[reader_id] == src \
		&& user && reader.mob == user && user.client == reader && user.z121_current_hyde() == session

/datum/z121_hyde_panel/ui_state(mob/user)
	return GLOB.tgui_always_state

/datum/z121_hyde_panel/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_hyde_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(ui || QDELETED(src))
		return
	ui = new(user, src, "HydeLink", "化身博士 · 共生意识")
	ui.close_on_mob_transfer = TRUE
	ui.set_autoupdate(FALSE)
	if(!ui.open("无法打开共生面板，请先关闭其他窗口。"))
		if(!QDELETED(ui))
			ui.close()
		if(!QDELETED(src))
			qdel(src)

/datum/z121_hyde_panel/ui_close(mob/user)
	. = ..()
	if(QDELETED(src))
		return
	if(session?.offer?.in_panel && session.offer.recipient == reader && can_use(user))
		session.decline_handoff()
	qdel(src)

/datum/z121_hyde_panel/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	return list(
		"panel" = token,
		"draftKey" = session.draft_keys[reader_id],
		"self" = reader_id == session.owner_id ? "owner" : "guest",
		"duration" = session.turn_seconds(),
	)

// 一次更新可能同时含最新页和一页历史。长中文在 TGUI 中还会经过 URL 编码，
// 因此每页最多 20 条，并按 UTF-8 字节数缩小页长，始终保留完整消息。
/datum/z121_hyde_panel/proc/message_page(list/messages, end)
	var/start = end
	var/budget = 6000
	while(start > 1 && end - start < 20)
		var/list/entry = messages[start - 1]
		budget -= length(entry["text"]) + length(entry["name"])
		if(budget < 0 && start < end)
			break
		start--
	return messages.Copy(start, end)

/datum/z121_hyde_panel/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/datum/z121_hyde_session/pair = session
	var/list/messages = pair.chat_messages
	var/count = length(messages)
	var/first = count ? pair.chat_sequence - count + 1 : 0
	var/list/history = list()
	// 用序号定位旧消息，期间收到新消息或历史达到上限也不会错页。
	if(history_before && count)
		var/end = clamp(history_before - first + 1, 1, count + 1)
		history = message_page(messages, end)
		history_before = null
	var/list/pending
	var/datum/z121_hyde_offer/offer = pair.offer
	if(offer && offer.expires > world.time)
		pending = list(
			"id" = offer.id,
			"incoming" = reader == offer.recipient,
			"seconds" = ceil((offer.expires - world.time) / (1 SECONDS)),
			"inline" = offer.in_panel,
		)
	return list(
		"owner" = pair.body.real_name,
		"guest" = pair.alias,
		"ownerOnline" = pair.guest_active ? !!pair.owner_seat.client : !!pair.host.client,
		"guestOnline" = pair.guest_active ? !!pair.host.client : !!pair.guest_seat.client,
		"controlling" = pair.guest_active ? "guest" : "owner",
		"shape" = pair.host == pair.body ? "原身" : pair.host.name,
		"locked" = !!pair.profile.locked,
		"canEdit" = pair.can_customize(reader, pair.generation),
		"generation" = pair.generation,
		"remaining" = max(0, ceil((pair.deadline - world.time) / (1 SECONDS))),
		"minWait" = pair.wait_seconds(),
		"exchanging" = !!pair.exchanging,
		"offer" = pending,
		"messages" = message_page(messages, count + 1),
		"history" = history,
		"firstSeq" = first,
		"lastRequest" = last_request,
		"ack" = ack,
		"error" = error,
		"sentId" = pair.sent_ids[reader_id],
	)

/datum/z121_hyde_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.closing || ui.user != usr || ui.window?.client != reader || !can_use(usr) || !islist(params))
		return FALSE
	var/request = params["request"]
	if(params["panel"] != token || !isnum(request) || request <= last_request || request > 9999999 || round(request) != request)
		return FALSE
	last_request = request
	if(params["generation"] != session.generation)
		if(action == "send")
			ack = request
			error = "控制权或连接已改变，请确认后再发送。"
		return TRUE
	switch(action)
		if("sync")
			return TRUE
		if("history")
			var/before = params["before"]
			if(isnum(before) && before >= 1 && before <= session.chat_sequence && round(before) == before)
				history_before = before
				return TRUE
		if("send")
			ack = request
			var/message_id = params["messageId"]
			if(!istext(message_id) || !length(message_id) || length(message_id) > 64)
				error = "消息标识无效，请重新发送。"
				return TRUE
			if(message_id == session.sent_ids[reader_id])
				error = null
				return TRUE
			error = session.send_thought(usr, params["text"])
			if(error)
				return TRUE
			session.sent_ids[reader_id] = message_id
			session.refresh_chat()
		if("handoff")
			session.request_handoff(usr)
		if("accept", "decline")
			session.answer_handoff(usr, params["id"], action == "accept", TRUE)
		if("leave")
			session.confirm_leave(usr)
		if("appearance")
			if(session.can_customize(reader, session.generation))
				session.offer_appearance()
	return FALSE
