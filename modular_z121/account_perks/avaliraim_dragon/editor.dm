/client/var/datum/browser/noclose/z121_dragon_editor/z121_dragon_window

/mob/living/carbon/human/proc/z121_open_dragon_editor()
	if(usr != src || !z121_is_dragon_account())
		return
	var/datum/browser/noclose/z121_dragon_editor/panel = client.z121_dragon_window
	if(!panel || panel.user != src)
		QDEL_NULL(client.z121_dragon_window)
		panel = new(src, z121_dragon_presets())
		client.z121_dragon_window = panel
	if(!panel.busy)
		panel.refresh()

/datum/browser/noclose/z121_dragon_editor
	var/client/viewer
	var/datum/z121_dragon_presets/book
	var/list/drafts
	var/chosen
	var/section = "head"
	var/revision = 0
	var/busy = FALSE
	var/dirty = FALSE
	var/notice_text
	var/preview
	var/preview_pose = "idle"
	var/list/poses = list("idle" = "站立", "rest" = "趴卧", "beg" = "撒娇", "fly" = "展翼")
	var/list/tabs = list("head" = "头部", "body" = "身体", "wing" = "翅膀", "paws" = "四肢", "tail" = "尾巴")
	var/list/fields = list(
		"head" = list("head" = "头部毛色", "horn_shape" = "龙角形状", "horn" = "龙角颜色", "eye_left" = "左眼瞳色", "eye_right" = "右眼瞳色", "head_pattern" = "头部花纹", "head_pattern_color" = "花纹颜色"),
		"body" = list("body" = "主毛色", "belly" = "腹鳞颜色", "spine_shape" = "背棘形状", "spine" = "背棘颜色", "body_pattern" = "身体花纹", "body_pattern_color" = "花纹颜色"),
		"wing" = list("wing_bone" = "翼骨颜色", "wing_membrane" = "翼膜颜色", "wing_pattern" = "翅膀花纹", "wing_pattern_color" = "花纹颜色"),
		"paws" = list("claw" = "爪色", "claw_tip" = "爪尖颜色"),
		"tail" = list("tail" = "尾巴颜色", "tail_tip" = "尾尖颜色", "tail_pattern" = "尾巴花纹", "tail_pattern_color" = "花纹颜色"),
	)

/datum/browser/noclose/z121_dragon_editor/New(mob/living/carbon/human/body, datum/z121_dragon_presets/profile)
	..(body, "z121_dragon_[REF(src)]", null, 850, 740)
	viewer = body.client
	book = profile
	drafts = deep_copy_list(book.entries)
	chosen = book.selected
	RegisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_LIVING_DEATH), PROC_REF(user_deleted))

/datum/browser/noclose/z121_dragon_editor/user_deleted(datum/source)
	..()
	qdel(src)

/datum/browser/noclose/z121_dragon_editor/Destroy()
	if(viewer?.z121_dragon_window == src)
		viewer.z121_dragon_window = null
		viewer << browse(null, "window=[window_id]")
	viewer = null
	book = null
	drafts = null
	preview = null
	return ..()

/datum/browser/noclose/z121_dragon_editor/proc/can_edit()
	var/mob/living/carbon/human/body = user
	return !QDELETED(src) && viewer && viewer.z121_dragon_window == src && viewer.z121_dragon_book == book && istype(body) && body.client == viewer && viewer.mob == body && body.z121_is_dragon_account()

/datum/browser/noclose/z121_dragon_editor/Topic(href, list/href_list)
	if(usr != user || !can_edit())
		return
	if(href_list["close"])
		qdel(src)
		return
	if(busy || href_list["rev"] != "[revision]" || href_list["preset"] != chosen)
		return
	// 对话框等待期间只接受关闭请求。窗口被替换、换身或掉线后不再处理旧输入。
	busy = TRUE
	notice_text = null
	var/action = href_list["edit"]
	switch(action)
		if("pose")
			var/pose = href_list["pose"]
			if((pose in poses) && pose != preview_pose)
				preview_pose = pose
				preview = null
		if("section")
			if(href_list["tab"] in tabs)
				section = href_list["tab"]
		if("select")
			var/id = href_list["id"]
			if((id in drafts) && chosen != id)
				chosen = id
				preview = null
		if("create", "copy", "rename")
			name_preset(action)
		if("delete")
			delete_preset()
		if("change")
			change_field(href_list["field"], href_list["choice"])
		if("confirm")
			commit_drafts()
	if(!can_edit())
		return
	busy = FALSE
	refresh()

/datum/browser/noclose/z121_dragon_editor/proc/name_preset(action)
	var/renaming = action == "rename"
	var/copying = action == "copy"
	var/prompt = renaming ? "重命名预设" : (copying ? "复制预设" : "新建预设")
	var/old_name = drafts[chosen]["name"]
	var/suggestion = renaming ? old_name : (copying ? "[copytext_char(old_name, 1, 22)] 副本" : "")
	var/answer = tgui_input_text(user, "取一个方便辨认的名字，最多 24 个字符。", prompt, suggestion, max_length = 24, encode = FALSE)
	if(!can_edit() || isnull(answer))
		return
	var/label = z121_dragon_preset_name(answer)
	if(!label)
		notice_text = "请输入 1 至 24 个字符的预设名。"
		return
	for(var/id in drafts)
		if(renaming && id == chosen)
			continue
		if(lowertext(drafts[id]["name"]) == lowertext(label))
			notice_text = "已有同名预设，请换一个名字。"
			return
	if(renaming)
		drafts[chosen]["name"] = label
	else
		var/index = 1
		while("p[index]" in drafts)
			index++
		var/list/style = drafts[chosen]["style"]
		chosen = "p[index]"
		drafts[chosen] = list("name" = label, "style" = copying ? style.Copy() : z121_dragon_default_style())
		preview = null
	dirty = TRUE

/datum/browser/noclose/z121_dragon_editor/proc/delete_preset()
	var/ask = "删除「[drafts[chosen]["name"]]」？"
	if(length(drafts) == 1)
		ask += "这是最后一套预设，删除后会恢复默认外观。"
	if(tgui_alert(user, ask, "删除预设", list("删除", "取消")) != "删除" || !can_edit())
		return
	drafts -= chosen
	if(!length(drafts))
		drafts["p1"] = list("name" = "霜雪", "style" = z121_dragon_default_style())
	chosen = (book.selected in drafts) ? book.selected : drafts[1]
	preview = null
	dirty = TRUE

/datum/browser/noclose/z121_dragon_editor/proc/change_field(field, choice)
	var/list/visible_fields = fields[section]
	if(!(field in visible_fields))
		return
	var/list/style = drafts[chosen]["style"]
	var/list/options = z121_dragon_options(field)
	if(options)
		if(!(choice in options))
			return
	else
		var/picked = tgui_color_picker(user, "选择[visible_fields[field]]。", "小龙外观 · [tabs[section]]", style[field])
		if(!can_edit() || isnull(picked))
			return
		choice = z121_dragon_color(picked)
		if(!choice)
			notice_text = "颜色格式无效，请重新选择。"
			return
	if(style[field] == choice)
		return
	style[field] = choice
	preview = null
	dirty = TRUE

/datum/browser/noclose/z121_dragon_editor/proc/commit_drafts()
	if(book.load_failed)
		if(tgui_alert(user, "未能读取旧存档。继续保存会用当前预设替换原数据，是否继续？", "确认覆盖", list("覆盖", "取消")) != "覆盖" || !can_edit())
			return
	notice_text = book.commit(drafts, chosen)
	if(notice_text)
		return
	dirty = FALSE
	notice_text = "预设已保存并应用。"
	var/mob/living/carbon/human/body = user
	body.z121_apply_dragon_style()

/datum/browser/noclose/z121_dragon_editor/proc/preview_html(list/style)
	// 仅缓存当前草稿，切换标签不用重新生成图片。预览不修改场景中的图标。
	if(preview)
		return preview
	var/icon/dragon = z121_dragon_icon(style, preview_pose, cache_result = FALSE)
	var/list/captions = list("正面", "朝左", "朝右", "背面")
	var/list/parts = list("<table class='poses'><tr>")
	var/i = 0
	for(var/direction in list(SOUTH, WEST, EAST, NORTH))
		var/icon/frame = icon(dragon, "", direction, 1)
		frame.Scale(144, 144)
		var/label = captions[++i]
		parts += "<td><img width='144' height='144' src='data:image/png;base64,[icon2base64(frame)]' alt='[label]'><div>[label]</div></td>"
	parts += "</tr></table>"
	preview = parts.Join()
	return preview

/datum/browser/noclose/z121_dragon_editor/proc/refresh()
	if(!can_edit())
		return
	revision++
	var/link = "?src=[REF(src)];rev=[revision];preset=[chosen]"
	var/list/style = drafts[chosen]["style"]
	var/pending = dirty || chosen != book.selected
	var/list/page = list("<div id='dragon'><div class='crest'><span>[pending ? "个人预览　·　尚未确认" : "账号共享　·　当前外观"]</span>小龙外观　<small>西方幼龙　/　[html_encode(drafts[chosen]["name"])]</small></div>")
	page += "<div class='posebar'>试穿姿势　"
	for(var/pose in poses)
		page += "<a class='[pose == preview_pose ? "selected" : ""]' href='[link];edit=pose;pose=[pose]'>[poses[pose]]</a>"
	page += "</div>"
	page += preview_html(style)
	page += "<table class='work'><tr><td class='shelf'><div class='label'>我的预设　[length(drafts)]</div><div class='names'>"
	for(var/id in drafts)
		var/label = replacetext(html_encode(drafts[id]["name"]), "'", "&#39;")
		page += "<a class='[id == chosen ? "selected" : ""]' href='[link];edit=select;id=[id]' title='[label]'><i style='background:[drafts[id]["style"]["body"]]'></i>[label]</a>"
	page += "</div><div class='tools'><a href='[link];edit=create'>新建</a><a href='[link];edit=copy'>复制</a><br><a href='[link];edit=rename'>改名</a><a class='erase' href='[link];edit=delete'>删除</a></div></td>"
	page += "<td class='details'><div class='tabs'>"
	for(var/tab in tabs)
		page += "<a class='[tab == section ? "selected" : ""]' href='[link];edit=section;tab=[tab]'>[tabs[tab]]</a>"
	page += "</div><table class='fields'>"
	var/list/visible_fields = fields[section]
	for(var/field in visible_fields)
		var/list/options = z121_dragon_options(field)
		var/value = style[field]
		var/change = "[link];edit=change;field=[field]"
		page += "<tr><th>[visible_fields[field]]</th><td>"
		if(options)
			for(var/key in options)
				page += "<a class='[key == value ? "selected" : ""]' href='[change];choice=[key]'>[options[key]]</a>"
		else
			page += "<a class='picker' href='[change]'><i style='background:[value]'></i>[value]　选色</a>"
		page += "</td></tr>"
	page += "</table></td></tr></table>"
	var/status = notice_text || (book.load_failed ? "无法读取旧存档，暂用默认外观。保存前将请求确认。" : "确认后保存全部预设并应用选中外观。关闭窗口将放弃未确认的修改。")
	page += "<div class='foot'><span><a href='[link];close=1'>[pending ? "取消" : "关闭"]</a><a class='apply' href='[link];edit=confirm'>确认并应用</a></span>[status]</div></div>"
	add_head_content({"
		<title>小龙外观</title>
		<style>
			html body {background:#131d22;color:#dce6df}
			body .uiContent {font:14px/1.5 'Microsoft YaHei',sans-serif;padding:14px 20px;min-width:700px}
			.crest {font:600 22px/36px 'SimSun',serif;color:#f6d9a3;border-bottom:1px solid #91764b;padding-bottom:5px}
			.crest small,.crest span {font:13px/36px 'Microsoft YaHei',sans-serif;color:#9fbdbe}
			.crest span,.foot span {float:right}
			table {width:100%;border-collapse:collapse;table-layout:fixed}
			.posebar {padding-top:8px;text-align:center;color:#abc2c3}
			.poses {margin:5px 0 12px;background:#20333c;background:linear-gradient(#1a2b33,#2c4350)}
			.poses td {text-align:center;padding:0 0 6px;border-right:1px solid #354d56;color:#c3d3cf;font-size:12px}
			.poses img {display:block;margin:auto;image-rendering:pixelated}
			.work td {vertical-align:top}
			.shelf {width:204px;padding:0 14px 0 0;border-right:1px solid #32474d}
			.label {color:#eac990;line-height:33px}
			.names {height:196px;overflow:auto;margin:6px 0;background:#10181c}
			#dragon a {font:14px/24px 'Microsoft YaHei',sans-serif !important;color:#bfdbdf;background:#1e2e34;border:1px solid #364d53;padding:2px 11px;display:inline-block;border-radius:3px;margin:0 4px 0 0;text-decoration:none}
			#dragon a.selected {background:#2b4851;border-color:#8abaad;color:#fff3cd}
			#dragon a:hover {color:#fff1ce;background:#3b5559;border-color:#cfb67d}
			#dragon .posebar a {padding:0 18px}
			#dragon a.erase {color:#e7a998}
			#dragon .names a {display:block;margin:0;padding:4px 8px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
			.uiContent i {display:inline-block;width:13px;height:13px;margin:0 9px 2px 0;border:1px solid #798e92;vertical-align:middle;border-radius:8px}
			#dragon .tools a {margin:4px 4px 0 0;width:35%;text-align:center}
			.details {padding:0 0 0 18px}
			.tabs {margin-bottom:8px}
			#dragon .tabs a {padding:4px 15px}
			.fields th {font-weight:normal;text-align:left;color:#ceddd6;width:96px}
			.fields th,.fields td {border-bottom:1px solid #2c3d43;height:39px;vertical-align:middle}
			#dragon .fields .picker {letter-spacing:1px;padding:2px 12px}
			.picker i {width:65px;height:16px;border-radius:2px}
			.foot {border-top:1px solid #53605b;margin-top:13px;padding:12px 0;line-height:34px;color:#abc2c3;font-size:13px}
			#dragon .foot a.apply {color:#182426;background:#e8c787;border-color:#e8c787;padding:4px 18px}
			#dragon .foot a.apply:hover {background:#ffe4ad}
		</style>
	"})
	set_content(page.Join())
	open(FALSE)
	onclose(user, window_id, src)
