// 只有本次配对拥有聊天记录。两个窗口分别跟随客户端，交接身体时不会交换草稿。
/datum/z121_hyde_session
	var/list/chat_windows = list()
	var/list/chat_messages = list()
	var/chat_sequence = 0

/mob/proc/z121_hyde_communicate()
	set name = "心灵交流（人格）"
	set category = "化身博士"
	set desc = "打开仅限两个人格的聊天室，查看本次共生的对话。"
	if(usr != src)
		return
	var/datum/z121_hyde_session/session = z121_current_hyde()
	if(!session)
		return
	var/datum/browser/noclose/z121_hyde_chat/panel = session.chat_windows[ckey]
	if(panel && panel.reader == client && panel.ready)
		winset(client, panel.window_id, "is-visible=true;focus=true")
		panel.update_chat()
		return
	if(panel)
		qdel(panel)
	panel = new(src, session)
	session.chat_windows[ckey] = panel
	panel.open(FALSE)

/datum/z121_hyde_session/proc/refresh_chat()
	if(moving || QDELETED(src))
		return
	for(var/id in chat_windows.Copy())
		var/datum/browser/noclose/z121_hyde_chat/panel = chat_windows[id]
		if(!panel.linked())
			qdel(panel)
		else if(panel.ready)
			panel.update_chat()

/datum/z121_hyde_session/proc/close_chat()
	for(var/id in chat_windows.Copy())
		qdel(chat_windows[id])
	chat_windows.Cut()
	chat_messages.Cut()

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

/datum/browser/noclose/z121_hyde_chat
	var/datum/z121_hyde_session/session
	var/client/reader
	var/reader_id
	var/ready = FALSE
	var/delivered = 0
	var/last_request = 0

/datum/browser/noclose/z121_hyde_chat/New(mob/person, datum/z121_hyde_session/pair)
	..(person, "hydechat[REF(src)]", null, 500, 540)
	session = pair
	reader = person.client
	reader_id = person.ckey
	var/static/template = file2text('modular_z121/quirks/jekyll_hyde_chat.html')
	set_content(replacetextEx(template, "__HYDE_REF__", REF(src)))

/datum/browser/noclose/z121_hyde_chat/Destroy()
	if(session?.chat_windows[reader_id] == src)
		session.chat_windows -= reader_id
	if(reader)
		reader << browse(null, "window=[window_id]")
	reader = null
	session = null
	return ..()

/datum/browser/noclose/z121_hyde_chat/proc/linked()
	return !QDELETED(session) && reader && reader.ckey == reader_id && session.chat_windows[reader_id] == src && reader.mob?.z121_current_hyde() == session

/datum/browser/noclose/z121_hyde_chat/Topic(href, list/href_list)
	if(!reader || usr != reader.mob || usr.client != reader)
		return
	if(href_list["close"])
		qdel(src)
		return
	// 首次加载可能恰逢交接。先登记窗口，待控制关系稳定后再由 refresh_chat 补发历史。
	if(href_list["ready"] && !ready)
		ready = TRUE
		onclose(usr, window_id, src)
		update_chat()
		return
	if(!linked())
		return
	var/request = text2num(href_list["request"])
	if(!ready || !isnum(request) || request <= last_request)
		return
	last_request = request
	if(href_list["generation"] != "[session.generation]")
		update_chat("控制权或连接已改变，请确认后再发送。")
		return
	var/error = session.send_thought(usr, href_list["thought"])
	if(error)
		update_chat(error)
	else
		session.refresh_chat()

// 窗口加载完再下发历史，之后只传新增消息。分批发送，避免大段中文超出浏览器输出长度。
/datum/browser/noclose/z121_hyde_chat/proc/update_chat(error)
	if(!ready || !linked())
		return
	var/mob/other = session.partner(reader.mob)
	var/list/data = list(
		"generation" = session.generation,
		"self" = reader_id == session.owner_id ? "owner" : "guest",
		"partner" = session.persona_label(reader_id == session.owner_id ? session.guest_id : session.owner_id),
		"controlling" = reader.mob == session.host,
		"online" = !!other.client,
		"ack" = last_request,
		"error" = error,
	)
	var/list/history = session.chat_messages
	var/end = length(history) + 1
	var/start = max(1, end - (session.chat_sequence - delivered))
	// 即使没有新增消息，也要更新控制权、对方在线状态和发送回执。
	do
		var/next = min(start + 5, end)
		data["messages"] = history.Copy(start, next)
		reader << output(list2params(list(json_encode(data))), "[window_id].browser:hydeUpdate")
		start = next
	while(start < end)
	delivered = session.chat_sequence
