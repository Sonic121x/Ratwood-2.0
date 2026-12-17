// this code is fun. the typescript was not. I fucking hate typescript bro.
/datum/ui_state/fax_panel_state

/datum/ui_state/fax_panel_state/can_use_topic(src_object, mob/user)
	if(check_rights_for(user.client, R_ADMIN))
		return UI_INTERACTIVE
	return UI_CLOSE

GLOBAL_DATUM_INIT(fax_panel_state, /datum/ui_state/fax_panel_state, new)
GLOBAL_DATUM_INIT(fax_panel, /datum/fax_panel, new)
/// Letter Archive entries, newest first. Holds both player HERMES mail and Letter Panel sends.
GLOBAL_LIST_EMPTY(player_letter_history)

#define LETTER_ARCHIVE_MAX 200

/datum/fax_panel
	/// Cached UI payload sections to avoid rebuilding large lists every tgui update tick.
	var/list/cached_hermes_list = list()
	var/list/cached_player_list = list()
	var/cached_master_exists = FALSE
	var/hermes_cache_expires = 0
	var/player_cache_expires = 0
	/// Copies of mail delivered to the Kingsfield HERMES, keyed by id, so admins can still read them if the original is gone.
	var/list/kingsfield_mail = list()
	var/kingsfield_mail_count = 0
	/// Sender ckey -> world.time they can next trigger a Kingsfield popup.
	var/list/kingsfield_popup_times = list()
	/// Running id for archive entries, so the UI can key them stably.
	var/archive_count = 0

/datum/fax_panel/proc/refresh_ui_cache(force = FALSE)
	if(force || world.time >= hermes_cache_expires)
		var/list/new_hermes_list = list()
		for(var/obj/structure/roguemachine/mail/H in SSroguemachine.hermailers)
			new_hermes_list += list(list(
				"num" = H.ournum,
				"tag" = get_building_display(H.mailtag) || "",
			))
		cached_hermes_list = new_hermes_list
		hermes_cache_expires = world.time + 20

	if(force || world.time >= player_cache_expires)
		var/list/new_player_list = list()
		for(var/mob/living/carbon/human/H in GLOB.human_list)
			if(H.real_name && H.client)
				new_player_list += list(list(
					"name" = H.real_name,
					"ckey" = H.ckey,
				))
		cached_player_list = new_player_list
		player_cache_expires = world.time + 20

	cached_master_exists = SSroguemachine.hermailermaster ? TRUE : FALSE

/datum/fax_panel/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "FaxPanel", "管理员信件面板")
		ui.set_autoupdate(FALSE)
		ui.open()

/// Turns letter HTML into plain text for the archive. Player letters are shown escaped, so tags would only be noise.
/datum/fax_panel/proc/letter_plain_text(text)
	var/static/regex/line_breaks = regex("<\\s*br\\s*/?\\s*>|</\\s*p\\s*>", "gi")
	var/static/regex/tags = regex("<\[^>\]*>", "g")
	text = replacetext(text || "", ascii2text(13), "")
	text = line_breaks.Replace(text, "\n")
	text = tags.Replace(text, "")
	text = html_decode(text)
	return copytext(text, 1, 4000)

/// Names of the items in a package, leaving out its note.
/datum/fax_panel/proc/package_item_names(obj/item/smallDelivery/package)
	var/list/names = list()
	for(var/obj/item/contained in package.contents)
		if(contained != package.note)
			names += contained.name
	return names

/// Adds an entry to the top of the archive and pushes it to any open panels.
/datum/fax_panel/proc/add_archive_entry(list/entry)
	entry["id"] = ++archive_count
	GLOB.player_letter_history = list(entry) + GLOB.player_letter_history
	if(GLOB.player_letter_history.len > LETTER_ARCHIVE_MAX)
		GLOB.player_letter_history.Cut(LETTER_ARCHIVE_MAX + 1)
	SStgui.update_uis(src)

/datum/fax_panel/proc/register_player_letter(sender, recipient, body, sender_ckey = null, recipient_ckey = null, obj/item/smallDelivery/package = null)
	var/clean_sender = sanitize(copytext(sender || "匿名", 1, MAX_NAME_LEN))
	if(!clean_sender)
		clean_sender = "匿名"

	var/clean_recipient = sanitize(copytext(recipient || "未知", 1, MAX_NAME_LEN))
	if(!clean_recipient)
		clean_recipient = "未知"

	var/clean_sender_ckey = sanitize(copytext(sender_ckey || "未知", 1, MAX_NAME_LEN))
	if(!clean_sender_ckey)
		clean_sender_ckey = "未知"

	var/clean_recipient_ckey = sanitize(copytext(recipient_ckey || "未知", 1, MAX_NAME_LEN))
	if(!clean_recipient_ckey)
		clean_recipient_ckey = "未知"

	add_archive_entry(list(
		"kind" = "player",
		"is_html" = FALSE,
		"sender" = clean_sender,
		"recipient" = clean_recipient,
		"sender_ckey" = clean_sender_ckey,
		"recipient_ckey" = clean_recipient_ckey,
		"body" = letter_plain_text(body),
		"contents" = package ? package_item_names(package) : null,
		"item_path" = null,
	))

/datum/fax_panel/proc/register_admin_letter(mob/user, sender, recipient, recipient_ckey, body, list/contents = null, item_path = null)
	add_archive_entry(list(
		"kind" = "admin",
		"is_html" = TRUE,
		"sender" = sender,
		"recipient" = recipient,
		"sender_ckey" = user.ckey || "未知",
		"recipient_ckey" = recipient_ckey || "未知",
		"body" = body || "",
		"contents" = contents,
		"item_path" = item_path ? "[item_path]" : null,
	))

/// Called when mail lands at the Kingsfield HERMES. Saves a copy, posts to admin chat and prompts online admins.
/datum/fax_panel/proc/notify_kingsfield_mail(obj/item/mail, mob/sender)
	var/kind = istype(mail, /obj/item/smallDelivery) ? "package" : "letter"
	var/id = "[++kingsfield_mail_count]"
	kingsfield_mail[id] = list("kind" = kind, "sender" = mail.mailer, "content" = kingsfield_mail_copy(mail))
	if(kingsfield_mail.len > 200)
		kingsfield_mail.Cut(1, 2)

	message_admins("王田收到来自“[mail.mailer]”的新[kind == "package" ? "包裹" : "信件"]，由[key_name_admin(sender)]寄出。<a href='?src=[REF(src)];open_kingsfield=[id]'>（打开）</a>")
	log_admin("[key_name(sender)]以“[mail.mailer]”的名义向王田寄送了[kind == "package" ? "包裹" : "信件"]。")

	var/sender_ckey = sender.ckey || "unknown"
	if(world.time < kingsfield_popup_times[sender_ckey])
		return
	kingsfield_popup_times[sender_ckey] = world.time + 1 MINUTES
	var/message = "来自[mail.mailer]的[kind == "package" ? "包裹" : "信件"]<br>寄件人：[sender.real_name]（[sender.ckey || "未知"]）"
	for(var/client/C in GLOB.admins)
		if(check_rights_for(C, R_ADMIN))
			show_kingsfield_popup(C.mob, id, message)

/datum/fax_panel/proc/kingsfield_mail_copy(obj/item/mail)
	if(istype(mail, /obj/item/paper))
		var/obj/item/paper/letter = mail
		return letter.build_read_info(FALSE)
	var/obj/item/smallDelivery/package = mail
	var/note_text = package.note ? package.note.build_read_info(FALSE) : ""
	var/list/item_names = list()
	for(var/obj/item/contained in package.contents - package.note) // 自定义修改：沿用包裹列表排除附信的规则，按物品实例取显示名。
		item_names += admin_html_name(contained)
	return "[note_text]<hr><b>包裹内容：</b> [item_names.len ? jointext(item_names, ", ") : "无"]"

/datum/fax_panel/proc/show_kingsfield_popup(mob/admin, id, message)
	set waitfor = FALSE
	SEND_SOUND(admin, 'sound/misc/mail.ogg')
	window_flash(admin.client)
	if(askuser(admin, message, "王田收到邮件", "知道了", "立即打开", StealFocus = FALSE, Width = 400, Height = 200) == 2)
		open_kingsfield_mail(admin, id)

/// Shows an admin the saved copy, leaving the real letter sealed, and opens the Letter Panel.
/datum/fax_panel/proc/open_kingsfield_mail(mob/user, id)
	if(!check_rights_for(user?.client, R_ADMIN))
		return
	var/list/mail = kingsfield_mail[id]
	if(!mail)
		to_chat(user, span_warning("该王田邮件的记录已不存在。"))
		return
	message_admins("[key_name_admin(user)]打开了“[mail["sender"]]”寄往王田的[mail["kind"] == "package" ? "包裹" : "信件"]。")
	log_admin("[key_name(user)]打开了“[mail["sender"]]”寄往王田的[mail["kind"] == "package" ? "包裹" : "信件"]。")
	user << browse_rsc('html/book.png')
	user << browse("<html><head><meta http-equiv='Content-Type' content='text/html; charset=UTF-8'><title>王田邮件</title><style type='text/css'>body { background-image:url('book.png');background-repeat: repeat; }</style></head><body scroll=yes>[mail["content"]]</body></html>", "window=kingsfield_mail;size=500x400;can_close=1;can_minimize=0;can_maximize=0;can_resize=1;titlebar=1;border=0") // 自定义修改：使用内置浏览器兼容的 UTF-8 声明。
	ui_interact(user)

/datum/fax_panel/Topic(href, href_list)
	if(!check_rights(R_ADMIN))
		return
	if(href_list["open_kingsfield"])
		open_kingsfield_mail(usr, href_list["open_kingsfield"])

/datum/fax_panel/ui_data(mob/user)
	var/list/data = list()
	refresh_ui_cache()

	data["hermes_list"] = cached_hermes_list
	data["player_list"] = cached_player_list
	data["master_exists"] = cached_master_exists
	data["letter_history"] = GLOB.player_letter_history

	return data

/datum/fax_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	switch(action)
		if("refresh")
			refresh_ui_cache(TRUE)
			return TRUE

		if("send")
			var/mob/user = ui.user
			if(!check_rights_for(user.client, R_ADMIN))
				return TRUE

			var/sender    = sanitize(params["sender"])
			// Body comes through as raw text from tgui; so we allow HTML.
			// Only convert newlines → <br> so line breaks survive BYOND's dogshit browser.
			var/body=replacetext(params["body"] || "", "\n", "<br>")
			body=copytext(body, 1, 5001) // cap at 5000 chars
			var/stamp=params["stamp"]
			if(stamp == "none")
				stamp = null
			var/rim=params["rim"]
			var/send_mode=params["send_mode"]    // "player" or "hermes"
			var/hermes_num=text2num(params["hermes_num"])
			var/item_path_str=trim(params["item_path"] || "")
			var/item_name_override=sanitize(params["item_name"] || "")
			var/item_desc_override=sanitize(params["item_desc"] || "")
			var/package_size=clamp(text2num(params["package_size"]) || 0, 0, 6) // 0 = size from the item

			if(!sender)
				sender = "匿名"
			if(!body && !stamp && !item_path_str)
				return TRUE

			// By-name sends pick a player by ckey, so the name is whatever they're called right now.
			var/recipient
			var/recipient_ckey
			if(send_mode != "hermes")
				recipient_ckey = params["recipient_ckey"]
				for(var/mob/living/carbon/human/H in GLOB.human_list)
					if(H.client && H.ckey == recipient_ckey)
						recipient = H.real_name
						break
				if(!recipient)
					to_chat(user, span_warning("该玩家已离线。收件人列表已刷新。"))
					refresh_ui_cache(TRUE)
					return TRUE

			var/note_content = (body || stamp) ? fax_build_content(body, stamp, sender) : null
			var/rim_css = fax_rim_body_css(rim)

			if(item_path_str)
				var/parcel_type = text2path(item_path_str)
				if(!parcel_type || !ispath(parcel_type, /obj/item))
					to_chat(user, span_warning("物品路径无效：‘[item_path_str]’"))
					return TRUE
				if(send_mode == "hermes")
					fax_send_parcel_to_hermes(user, note_content, rim_css, sender, body, parcel_type, hermes_num, item_name_override, item_desc_override, package_size)
				else
					fax_send_parcel_to_player(user, note_content, rim_css, sender, body, parcel_type, recipient, recipient_ckey, item_name_override, item_desc_override, package_size)
				return TRUE

			if(send_mode == "hermes")
				fax_send_to_hermes(user, note_content, rim_css, sender, body, hermes_num)
			else
				fax_send_to_player(user, note_content, rim_css, sender, body, recipient, recipient_ckey)
			return TRUE

	return FALSE

/// Builds the letter HTML: parchment bg + sender header + body + stamp. You wouldn't believe where I copypasted this from.
/datum/fax_panel/proc/fax_build_content(body, stamp, sender)
	var/inner = ""

	// Sender header
	inner += "<p style='margin:0 0 6px 0;font-style:italic;color:#5a3e1b;border-bottom:1px solid #c8aa7a;padding-bottom:4px;'>寄件人：[sender]</p>"

	// Body
	if(body)
		inner += "<p style='margin:8px 0;font-family:serif;color:#2c1a0e;'>[body]</p>"

	// Stamp
	var/stamp_html = fax_stamp_html(stamp)
	if(stamp_html)
		inner += stamp_html

	return "<div style='background:#fdf6e3;padding:12px;font-family:serif;min-height:100%;box-sizing:border-box;'>[inner]</div>"

/datum/fax_panel/proc/fax_rim_body_css(rim)
	switch(rim)
		if("simple")
			return "border:8px solid #2c1a0e;"
		if("ornate")
			return "border:12px double #8b6914;box-shadow:inset 0 0 14px #c9a84c;"
		if("royal")
			return "border:10px solid #4a1a6e;box-shadow:inset 0 0 16px #7a3db5;"
		if("inquisition")
			return "border:10px solid #6b0000;box-shadow:inset 0 0 14px #8b0000;"
	return ""


/datum/fax_panel/proc/fax_stamp_html(stamp)
	switch(stamp)
		if("royal")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-block;width:72px;height:72px;border-radius:50%;border:3px solid #4a1a6e;background:#f9f3e3;line-height:66px;font-size:9px;font-weight:bold;color:#4a1a6e;letter-spacing:1px;'>** 王室 **</div></div>"
		if("inquisitor")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-block;width:72px;height:72px;border-radius:50%;border:3px solid #6b0000;background:#fff8f5;line-height:66px;font-size:9px;font-weight:bold;color:#6b0000;'>+ 奥塔万 +</div></div>"
		if("merchant")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-block;width:72px;height:72px;border-radius:50%;border:3px solid #8b6914;background:#fdfbe8;line-height:66px;font-size:9px;font-weight:bold;color:#8b6914;'>~ 行会 ~</div></div>"
		if("steward")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-block;width:72px;height:72px;border-radius:50%;border:3px solid #1a3a1a;background:#f5fdf5;line-height:66px;font-size:9px;font-weight:bold;color:#1a3a1a;'>~ 宫廷总管 ~</div></div>"
		if("kingsfield")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-flex;width:72px;height:72px;border-radius:50%;border:3px solid #1a2e4a;background:#eef4ff;flex-direction:column;align-items:center;justify-content:center;font-size:8px;font-weight:bold;color:#1a2e4a;'><span>王田</span><span>城</span></div></div>"
		if("kf_academy")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-flex;width:72px;height:72px;border-radius:50%;border:3px double #2a0a6e;background:#f4f0ff;flex-direction:column;align-items:center;justify-content:center;font-size:7px;font-weight:bold;color:#2a0a6e;box-shadow:inset 0 0 8px #8060d0;'><span>王田</span><span>学院</span></div></div>"
		if("kf_army")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-flex;width:72px;height:72px;border-radius:50%;border:3px solid #1c1c1c;background:#e8e8ec;flex-direction:column;align-items:center;justify-content:center;font-size:7px;font-weight:bold;color:#1c1c1c;letter-spacing:1px;'><span>王田</span><span>军队</span></div></div>"
		if("kf_tax")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-flex;width:72px;height:72px;border-radius:50%;border:2px solid #6b4400;background:#fffae8;flex-direction:column;align-items:center;justify-content:center;font-size:6px;font-weight:bold;color:#6b4400;line-height:1.5;'><span>王田</span><span>税务</span><span>署</span></div></div>"
		if("kf_council")
			return "<div style='text-align:center;margin-top:12px;'><div style='display:inline-flex;width:88px;height:88px;border-radius:50%;border:4px double #8b6914;background:#fffdf0;flex-direction:column;align-items:center;justify-content:center;font-size:9px;font-weight:bold;color:#7a5500;box-shadow:inset 0 0 12px #e0b840,0 0 6px #c9a84c;'><span>最高</span><span>议会</span></div></div>"
	return ""

/datum/fax_panel/proc/hermes_label(obj/structure/roguemachine/mail/X)
	return "赫尔墨斯 #[X.ournum][X.mailtag ? " ([get_building_display(X.mailtag)])" : ""]"

/// Puts mail into the Master of Mails. Warns the admin if it couldn't get a grid slot; it stays collectable at a HERMES either way.
/datum/fax_panel/proc/deliver_to_mastermail(mob/user, obj/item/mail)
	var/obj/item/roguemachine/mastermail/X = SSroguemachine.hermailermaster
	mail.forceMove(X.loc)
	var/datum/component/storage/STR = X.GetComponent(/datum/component/storage)
	if(!STR.handle_item_insertion(mail, prevent_warning=TRUE))
		if(mail.loc != X)
			mail.forceMove(X)
		to_chat(user, span_warning("邮件总管已没有空余槽位存放[mail]。收件人仍可在任意赫尔墨斯终端领取，但它不会显示在邮件总管中。"))
	X.new_mail = TRUE
	X.update_icon()

/// Pings the named recipient that mail is waiting.
/datum/fax_panel/proc/notify_recipient(recipient, kind, sender)
	send_ooc_note("收到来自 <b>[sender]</b> 的新[kind]。</b>", name = recipient)
	for(var/mob/living/carbon/human/H in GLOB.human_list)
		if(H.real_name == recipient)
			H.apply_status_effect(/datum/status_effect/ugotmail)
			H.playsound_local(H, 'sound/misc/mail.ogg', 100, FALSE, -1)
			break

/// Builds a package holding a freshly spawned item_type and the optional note. Returns null (and warns) if nothing survived spawning.
/datum/fax_panel/proc/build_parcel(mob/user, turf/T, note_content, rim_css, item_type, item_name_override, item_desc_override, package_size)
	var/obj/item/smallDelivery/D = new(T)
	// Spawn inside the package so stacks can't merge into whatever is lying on the turf.
	var/obj/item/I = new item_type(D)
	var/list/delivered = list()
	for(var/obj/item/contained in D.contents)
		delivered += contained
	if(!length(delivered))
		qdel(D)
		to_chat(user, span_warning("[item_type] 生成时自我删除了（生成器或堆叠？），因此包裹未能寄出。"))
		return null
	if(QDELETED(I) || I.loc != D)
		I = delivered[1]
		to_chat(user, span_warning("[item_type] 生成时替换了自身。包裹内装有：[jointext(package_item_names(D), "、")]。名称与描述覆盖未生效。"))
	else
		if(item_name_override)
			I.name = item_name_override
		if(item_desc_override)
			I.desc = item_desc_override

	var/size = package_size
	if(!size)
		size = clamp(round(I.w_class), 1, 6)
		D.grid_width = I.grid_width
		D.grid_height = I.grid_height
	D.name = "[weightclass2text(min(size, 5))]包裹"
	D.w_class = size
	D.icon_state = "deliverypackage[min(size, 5)]"

	if(note_content)
		var/obj/item/paper/note = new(D)
		note.info = note_content
		note.window_rim_style = rim_css
		note.update_icon()
		D.note = note
	return D

/// Admin-chat summary of what a parcel holds.
/datum/fax_panel/proc/parcel_summary(obj/item/smallDelivery/D, item_type)
	return "[D.name]内含[jointext(package_item_names(D), "、")]（[item_type]）[D.note ? "，附有一封信" : ""]"

/// Routes a fax directly to a HERMES machine by number.
/datum/fax_panel/proc/fax_send_to_hermes(mob/user, content, rim_css, sender, body, hermes_num)
	var/obj/structure/roguemachine/mail/X = find_hermes_box("#[hermes_num]")
	if(!X)
		to_chat(user, span_warning("未找到赫尔墨斯 #[hermes_num]。"))
		return FALSE
	var/dest = hermes_label(X)
	var/obj/item/paper/P = new(X.loc)
	P.info = content
	P.window_rim_style = rim_css
	P.mailer = sender
	P.mailedto = "#[hermes_num][X.mailtag ? " ([X.mailtag])" : ""]"
	P.update_icon()
	X.say("有新邮件！")
	playsound(X, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	register_admin_letter(user, sender, dest, null, body)
	log_admin("[key_name(user)]以“[sender]”的名义向[dest]寄送了管理信件。")
	message_admins("[key_name_admin(user)] 以‘[sender]’的名义向‘[dest]’发送了管理信件。信件放在机器下方的地面上。")
	return TRUE

/// Routes a fax to a player by name through the mastermail.
/datum/fax_panel/proc/fax_send_to_player(mob/user, content, rim_css, sender, body, recipient, recipient_ckey)
	if(!recipient)
		return FALSE
	if(!SSroguemachine.hermailermaster)
		to_chat(user, span_warning("邮件总管不存在，无法按姓名寄送。"))
		return FALSE
	var/obj/item/paper/P = new
	P.info = content
	P.window_rim_style = rim_css
	P.mailer = sender
	P.mailedto = recipient
	P.update_icon()
	deliver_to_mastermail(user, P)
	notify_recipient(recipient, "信件", sender)
	register_admin_letter(user, sender, recipient, recipient_ckey, body)
	log_admin("[key_name(user)]以“[sender]”的名义向[recipient]（[recipient_ckey]）寄送了管理信件。")
	message_admins("[key_name_admin(user)] 以‘[sender]’的名义向‘[recipient]’（[recipient_ckey]）发送了管理信件。信件正等待在邮件总管处")
	return TRUE

/datum/fax_panel/ui_state(mob/user)
	return GLOB.fax_panel_state

/// Sends a parcel (item + optional letter note) to a HERMES machine.
/datum/fax_panel/proc/fax_send_parcel_to_hermes(mob/user, note_content, rim_css, sender, body, item_type, hermes_num, item_name_override, item_desc_override, package_size)
	var/obj/structure/roguemachine/mail/X = find_hermes_box("#[hermes_num]")
	if(!X)
		to_chat(user, span_warning("未找到赫尔墨斯 #[hermes_num]。"))
		return FALSE
	var/obj/item/smallDelivery/D = build_parcel(user, get_turf(X), note_content, rim_css, item_type, item_name_override, item_desc_override, package_size)
	if(!D)
		return FALSE
	var/dest = hermes_label(X)
	D.mailer = sender
	D.mailedto = "#[hermes_num][X.mailtag ? " ([X.mailtag])" : ""]"
	X.say("有新邮件！")
	playsound(X, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	var/summary = parcel_summary(D, item_type)
	register_admin_letter(user, sender, dest, null, body, package_item_names(D), item_type)
	log_admin("[key_name(user)]以“[sender]”的名义向[dest]寄送了管理包裹：[summary]。")
	message_admins("[key_name_admin(user)] 以‘[sender]’的名义向[dest]发送了管理包裹：[summary]。包裹放在机器下方的地面上。")
	return TRUE

/// Sends a parcel (item + optional letter note) to a player through the mastermail.
/datum/fax_panel/proc/fax_send_parcel_to_player(mob/user, note_content, rim_css, sender, body, item_type, recipient, recipient_ckey, item_name_override, item_desc_override, package_size)
	if(!recipient)
		return FALSE
	if(!SSroguemachine.hermailermaster)
		to_chat(user, span_warning("邮件总机不存在，无法按姓名寄送。"))
		return FALSE
	var/obj/item/roguemachine/mastermail/X = SSroguemachine.hermailermaster
	var/obj/item/smallDelivery/D = build_parcel(user, get_turf(X), note_content, rim_css, item_type, item_name_override, item_desc_override, package_size)
	if(!D)
		return FALSE
	D.mailer = sender
	D.mailedto = recipient
	deliver_to_mastermail(user, D)
	notify_recipient(recipient, "包裹", sender)
	var/summary = parcel_summary(D, item_type)
	register_admin_letter(user, sender, recipient, recipient_ckey, body, package_item_names(D), item_type)
	log_admin("[key_name(user)]以“[sender]”的名义向[recipient]（[recipient_ckey]）寄送了管理包裹：[summary]。")
	message_admins("[key_name_admin(user)] 以‘[sender]’的名义向‘[recipient]’（[recipient_ckey]）发送了管理包裹：[summary]。包裹正等待在邮件总管处。")
	return TRUE

#undef LETTER_ARCHIVE_MAX

// Admin verb
/client/proc/open_fax_panel()
	set category = "Admin.Admin"
	set name = "信件面板"
	if(!check_rights(R_ADMIN))
		return
	GLOB.fax_panel.ui_interact(mob)
