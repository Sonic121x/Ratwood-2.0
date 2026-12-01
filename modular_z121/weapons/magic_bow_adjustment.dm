/datum/action/z121_magic_bow_adjust
	name = "魔弓调整"
	desc = "查看这把弓的猎杀记录，更换弓背上的两道特性。"
	button_icon = 'modular_z121/weapons/magic_arrow.dmi'
	button_icon_state = "magic_arrow"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED

/datum/action/z121_magic_bow_adjust/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = target
	return bow.open_panel(owner)

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic
	var/datum/browser/noclose/adjustment_panel
	var/panel_revision = 0
	var/list/expanded_categories = list()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/can_adjust(mob/living/user)
	return authorized(user) && adjustment?.owner == user && user.stat == CONSCIOUS && !user.incapacitated()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/open_panel(mob/living/user)
	if(!can_adjust(user))
		return FALSE
	update_unlocks()
	if(!adjustment_panel)
		adjustment_panel = new(user, "z121_bow_[REF(src)]", "魔弓调整", 620, 640, src)
		adjustment_panel.add_head_content({"<style>
			body {background:#17232b;color:#e0e8ea;font:14px 'Microsoft YaHei',sans-serif}
			h3 {margin:16px 0 6px;color:#a9dfff} p {margin:7px 0}
			table {width:100%;border-collapse:collapse} td {padding:6px;border-bottom:1px solid #42545c}
			a {color:#abddff}
		</style>"})
	refresh_panel()
	return TRUE

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/close_panel()
	if(adjustment_panel?.user)
		adjustment_panel.close()
	QDEL_NULL(adjustment_panel)
	expanded_categories.Cut()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/refresh_panel()
	if(!adjustment_panel)
		return
	if(!can_adjust(adjustment_panel.user))
		close_panel()
		return
	panel_revision++
	var/base_href = "?src=[REF(src)];rev=[panel_revision]"
	var/list/body = list("<h3>特性槽</h3><table>")
	for(var/slot in 1 to length(aspect_slots))
		var/datum/z121_bow_aspect/aspect = aspect_slots[slot]
		var/remove_link = aspect ? "<a href='[base_href];slot=[slot];clear=1'>清空</a>" : ""
		body += "<tr><td>槽位 [slot]</td><td>[aspect ? html_encode(aspect.display_name) : "空槽"]</td><td>[remove_link]</td></tr>"
	body += "</table><h3>已解锁特性</h3>"
	if(!length(unlocked_aspects))
		body += "<p>暂无可装配特性</p>"
	for(var/index in 1 to length(unlocked_aspects))
		var/datum/z121_bow_aspect/aspect = unlocked_aspects[index]
		body += "<p><b>[html_encode(aspect.display_name)]</b>　[html_encode(aspect.description)]<br>"
		var/equipped_slot = aspect_slots.Find(aspect)
		if(equipped_slot)
			body += "已装入槽位 [equipped_slot]"
		else
			for(var/slot in 1 to length(aspect_slots))
				body += "<a href='[base_href];slot=[slot];aspect=[index]'>装入槽位 [slot]</a>　"
		body += "</p>"
	body += "<h3>猎物图鉴</h3><table>"
	var/list/totals = hunt_totals()
	var/list/catalog = z121_bow_aspects()
	for(var/index in 1 to length(catalog))
		var/datum/z121_bow_aspect/aspect = catalog[index]
		var/slot = aspect_slots.Find(aspect)
		var/state = slot ? "已装入槽位 [slot]" : ((aspect in unlocked_aspects) ? "可装配" : "未解锁")
		var/expanded = (aspect in expanded_categories)
		body += "<tr><td><a href='[base_href];category=[index]'>[expanded ? "▾" : "▸"] [aspect.category]</a></td><td>[aspect.total_kills(totals)] / [aspect.required_kills] 只</td><td>[aspect.display_name] · [state]</td></tr>"
		if(expanded)
			var/list/counts = aspect.member_counts(totals)
			var/list/details = list()
			for(var/member in counts)
				details += "[member] [counts[member]]"
			body += "<tr><td colspan='3'>[aspect.description]<p>[details.Join("　")]</p></td></tr>"
	body += "</table>"
	var/list/other = list()
	for(var/prey_type in kill_counts)
		if(!z121_bow_prey_root(prey_type))
			other += "[html_encode(prey_names[prey_type] || "[prey_type]")] [kill_counts[prey_type]]"
	if(length(other))
		body += "<h3>其他猎物</h3><p>[other.Join("　")]</p>"
	adjustment_panel.set_content(body.Join())
	adjustment_panel.open()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/Topic(href, list/href_list)
	if(!(href_list["rev"] || href_list["close"]))
		return ..()
	if(!adjustment_panel || usr != adjustment_panel.user)
		return
	if(href_list["close"] || !can_adjust(usr))
		close_panel()
		return
	if(text2num(href_list["rev"]) != panel_revision)
		return
	if(href_list["category"])
		var/index = text2num(href_list["category"])
		var/list/catalog = z121_bow_aspects()
		if(!isnum(index) || index != round(index) || index < 1 || index > length(catalog))
			return
		var/datum/z121_bow_aspect/aspect = catalog[index]
		if(aspect in expanded_categories)
			expanded_categories -= aspect
		else
			expanded_categories += aspect
		refresh_panel()
		return
	if(!(href_list["slot"] in list("1", "2")))
		return
	var/slot = text2num(href_list["slot"])
	if(href_list["clear"])
		aspect_slots[slot] = null
	else
		var/index = text2num(href_list["aspect"])
		if(!isnum(index) || index != round(index) || index < 1 || index > length(unlocked_aspects))
			return
		var/datum/z121_bow_aspect/aspect = unlocked_aspects[index]
		if(aspect in aspect_slots)
			return
		aspect_slots[slot] = aspect
	refresh_panel()
