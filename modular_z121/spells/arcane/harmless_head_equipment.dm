/datum/harmless_head_link
	/// 锁定装备只记录原槽，普通装备随头移动。槽号转为文本，避免当作列表下标。
	var/list/head_equipment = list()
	var/list/equipment_panels = list()
	var/equipment_revision = 0

/datum/harmless_head_link/proc/equipment_locked(obj/item/item)
	return (item.item_flags & (ABSTRACT | DROPDEL)) || istype(item, /obj/item/clothing/head/hooded) || HAS_TRAIT(item, TRAIT_NODROP) || HAS_TRAIT(item, TRAIT_NO_SELF_UNEQUIP)

/datum/harmless_head_link/proc/worn_item(slot)
	var/obj/item/item = head_equipment["[slot]"]
	if(QDELETED(item))
		return null
	if(item.loc == head || (item.loc == wearer && wearer?.get_item_by_slot(slot) == item))
		return item
	return null

/datum/harmless_head_link/proc/has_stored_equipment()
	for(var/key in head_equipment)
		var/obj/item/item = head_equipment[key]
		if(!QDELETED(item) && item.loc == head)
			return TRUE
	return FALSE

/datum/harmless_head_link/proc/track_equipment(slot, obj/item/item)
	head_equipment["[slot]"] = item
	equipment_revision++
	RegisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING), PROC_REF(on_equipment_lost))

/datum/harmless_head_link/proc/on_equipment_exit(atom/source, atom/movable/departing)
	SIGNAL_HANDLER
	// Exited 触发时身体的装备槽可能尚未清空，只按移出物品的身份判断。
	if(isitem(departing))
		on_equipment_lost(departing)

/datum/harmless_head_link/proc/on_equipment_lost(obj/item/item)
	SIGNAL_HANDLER
	for(var/key in head_equipment)
		if(head_equipment[key] != item)
			continue
		head_equipment -= key
		equipment_revision++
		UnregisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING))
		if(is_active())
			refresh_appearance()
			refresh_vision()
		return

/datum/harmless_head_link/proc/bind_equipment()
	RegisterSignal(head, COMSIG_MOUSEDROP_ONTO, PROC_REF(on_equipment_drag))
	RegisterSignal(head, COMSIG_ATOM_EXITED, PROC_REF(on_equipment_exit))
	RegisterSignal(wearer, COMSIG_ATOM_EXITED, PROC_REF(on_equipment_exit))
	for(var/slot in list(SLOT_HEAD, SLOT_WEAR_MASK))
		var/obj/item/item = wearer.get_item_by_slot(slot)
		if(QDELETED(item))
			continue
		if(!equipment_locked(item) && item.canStrip(wearer, wearer))
			wearer.transferItemToLoc(item, head)
		if(!QDELETED(item) && (item.loc == head || wearer.get_item_by_slot(slot) == item))
			track_equipment(slot, item)

/datum/harmless_head_link/proc/close_equipment_panels()
	// 即使一帧内收纳又取出，原位置发起的换装也不得继续。
	equipment_revision++
	for(var/viewer in equipment_panels)
		var/datum/browser/panel = equipment_panels[viewer]
		if(panel.user?.client)
			panel.close()
		qdel(panel)
	equipment_panels.Cut()

/datum/harmless_head_link/proc/release_equipment(reattached)
	UnregisterSignal(head, list(COMSIG_MOUSEDROP_ONTO, COMSIG_ATOM_EXITED))
	UnregisterSignal(wearer, COMSIG_ATOM_EXITED)
	close_equipment_panels()
	// 接回时头颅已移入空位置，装备无法穿回则落在身体脚下。
	var/turf/drop_spot = get_turf(head) || get_turf(wearer)
	for(var/key in head_equipment)
		var/obj/item/item = head_equipment[key]
		if(QDELETED(item))
			continue
		UnregisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_QDELETING))
		if(item.loc != head)
			continue
		var/slot = text2num(key)
		if(reattached && !QDELETED(wearer) && wearer.get_bodypart(BODY_ZONE_HEAD) == head && !wearer.get_item_by_slot(slot))
			wearer.equip_to_slot_if_possible(item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE)
		if(!QDELETED(item) && item.loc == head && drop_spot)
			item.forceMove(drop_spot)
	head_equipment.Cut()

/datum/harmless_head_link/proc/can_reach_equipment(mob/living/carbon/human/user)
	if(QDELETED(src) || !is_active() || !ishuman(user) || QDELETED(user) || !user.client || user.stat != CONSCIOUS || is_covered())
		return FALSE
	if(get_turf(head) != user.loc || (!isturf(head.loc) && !carrier?.is_holding(head)))
		return FALSE
	return user.canUseTopic(head) && user.has_hand_for_held_index(user.active_hand_index, TRUE) && !user.check_arm_grabbed(user.active_hand_index)

/datum/harmless_head_link/proc/mask_obscured()
	var/obj/item/hat = worn_item(SLOT_HEAD)
	return hat && ((hat.flags_inv | hat.transparent_protection) & HIDEMASK)

/datum/harmless_head_link/proc/on_equipment_drag(obj/item/bodypart/head/source, atom/over, mob/user)
	SIGNAL_HANDLER
	if(over != user || !ishuman(user))
		return NONE
	INVOKE_ASYNC(src, PROC_REF(show_equipment), user)
	return COMPONENT_CANCEL_MOUSEDROP_ONTO

/datum/harmless_head_link/proc/show_equipment(mob/living/carbon/human/user)
	if(!can_reach_equipment(user))
		return
	var/datum/browser/panel = equipment_panels[user]
	if(!panel)
		panel = new /datum/browser/noclose(user, "harmless_head[REF(src)]", "头颅换装", 300, 190)
		equipment_panels[user] = panel
	var/list/rows = list("<p>手持合适的物品，点击空位即可戴上。</p>")
	for(var/slot in list(SLOT_HEAD, SLOT_WEAR_MASK))
		var/label = slot == SLOT_HEAD ? "头饰" : "面罩"
		if(slot == SLOT_WEAR_MASK && mask_obscured())
			rows += "<p>[label]　已被头饰遮挡</p>"
			continue
		var/obj/item/item = worn_item(slot)
		var/item_name = item ? html_encode(item.name) : "空位"
		if(item && (item.loc != head || equipment_locked(item)))
			rows += "<p>[label]　[item_name]（已锁定）</p>"
			continue
		rows += "<p>[label]　<a href='?src=[REF(src)];slot=[slot];revision=[equipment_revision]'>[item_name][item ? "（取下）" : ""]</a></p>"
	panel.head_content = ""
	panel.set_content(rows.Join())
	panel.open(FALSE)

/datum/harmless_head_link/Topic(href, list/href_list)
	var/mob/living/carbon/human/user = usr
	if(!ishuman(user) || !equipment_panels[user] || !can_reach_equipment(user))
		return
	if(href_list["slot"] != "[SLOT_HEAD]" && href_list["slot"] != "[SLOT_WEAR_MASK]")
		return
	if(href_list["revision"] == "[equipment_revision]")
		change_equipment(user, text2num(href_list["slot"]))
	if(!QDELETED(src) && equipment_panels[user])
		show_equipment(user)

/datum/harmless_head_link/proc/change_equipment(mob/living/carbon/human/user, slot)
	if(slot == SLOT_WEAR_MASK && mask_obscured())
		return
	var/obj/item/previous = worn_item(slot)
	var/obj/item/held = user.get_active_held_item()
	var/obj/item/item = previous || held
	var/required_flag = slot == SLOT_HEAD ? ITEM_SLOT_HEAD : ITEM_SLOT_MASK
	if(QDELETED(item) || equipment_locked(item) || (previous ? item.loc != head : !(item.slot_flags & required_flag)))
		to_chat(user, span_warning("我没法这样更换头颅上的装备。"))
		return
	var/hand_index = user.active_hand_index
	var/client/original_client = user.client
	var/revision = equipment_revision
	if(previous)
		head.visible_message(span_notice("[user]试着从[head.get_limb_display_name()]上取下[item]。"))
	else
		head.visible_message(span_notice("[user]试着给[head.get_limb_display_name()]戴上[item]。"))
	if(!do_after(user, previous ? item.strip_delay : item.equip_delay_other, target = head))
		return
	// 同一件物品被取下又放回时也作废旧操作，避免两人同时替换同一槽。
	if(!can_reach_equipment(user) || user.client != original_client || user.active_hand_index != hand_index || user.get_active_held_item() != held)
		return
	if(revision != equipment_revision || QDELETED(item) || equipment_locked(item) || worn_item(slot) != previous || (slot == SLOT_WEAR_MASK && mask_obscured()))
		return
	if(previous)
		if(item.loc == head && item.canStrip(user, wearer))
			user.put_in_hands(item)
		return
	if(item.loc != user || !(item.slot_flags & required_flag) || !item.canStrip(user, user) || !user.transferItemToLoc(item, head))
		return
	if(QDELETED(item) || item.loc != head)
		return
	track_equipment(slot, item)
	refresh_appearance()
	refresh_vision()
