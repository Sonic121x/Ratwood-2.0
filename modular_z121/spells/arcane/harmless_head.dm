// 每次无害分离只为原头创建一条链接。头颅被接回、替代或销毁时统一释放。
/datum/harmless_head_link
	var/obj/item/bodypart/head/head
	var/mob/living/carbon/human/wearer
	var/mob/carrier
	var/datum/action/harmless_head_view/view_action
	var/viewing_head = TRUE
	/// 本链接最后设置的镜头。显式借眼、旁观等接管后不再随头部移动重置。
	var/atom/view_eye
	var/ready = FALSE

/datum/harmless_head_link/proc/is_active()
	if(!ready || QDELETED(src) || QDELETED(head) || QDELETED(wearer))
		return FALSE
	return head.harmless_link == src && head.harmless_live_owner == wearer && wearer.harmless_live_head_source == head && !head.owner && !wearer.get_bodypart(BODY_ZONE_HEAD) && !isdullahan(wearer)

// 与 get_missing_organs() 的种族及自定义器官规则一致。断联时只保存槽名，不保存器官或宿主引用。
/datum/harmless_head_link/proc/missing_organ_slots()
	. = list()
	if(QDELETED(wearer) || !wearer.dna?.species)
		return
	var/datum/species/species = wearer.dna.species
	for(var/slot in list(ORGAN_SLOT_BRAIN, ORGAN_SLOT_EYES, ORGAN_SLOT_EARS, ORGAN_SLOT_TONGUE))
		if(wearer.getorganslot(slot) || !species.is_organ_slot_allowed(wearer, slot))
			continue
		var/datum/organ_dna/custom = wearer.dna.organ_dna[slot]
		if(custom ? (custom.can_create_organ() && custom.organ_type) : species.organs[slot])
			. += slot

/datum/harmless_head_link/proc/visible_equipment()
	. = list()
	var/obj/item/hat = worn_item(SLOT_HEAD)
	var/obj/item/mask = worn_item(SLOT_WEAR_MASK)
	// 透明护具可能阻挡换装，但只有外观遮挡才会隐藏面具。
	if((hat?.flags_inv | mask?.flags_inv) & HIDEMASK)
		mask = null
	if(!hat && !mask)
		return
	. += "<b>穿戴物品</b>"
	if(hat)
		. += "头部：[html_encode(hat.name)]"
	if(mask)
		. += "面部：[html_encode(mask.name)]"

/datum/harmless_head_link/proc/start(obj/item/bodypart/head/source, mob/living/carbon/human/human)
	head = source
	wearer = human
	bind_equipment()
	wearer.update_inv_wear_mask()
	RegisterSignal(head, COMSIG_MOVABLE_MOVED, PROC_REF(head_moved))
	RegisterSignal(wearer, COMSIG_MOB_CLIENT_LOGIN, PROC_REF(restore_view))
	RegisterSignal(wearer, COMSIG_LIVING_REVIVE, PROC_REF(after_revive))
	RegisterSignal(wearer, COMSIG_LIVING_DEATH, PROC_REF(stop_view))
	update_carrier()
	ready = TRUE
	view_action = new(src)
	view_action.Grant(wearer)
	refresh_appearance()
	restore_view()

/datum/harmless_head_link/Destroy()
	ready = FALSE
	QDEL_NULL(view_action)
	UnregisterSignal(head, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(wearer, list(COMSIG_MOB_CLIENT_LOGIN, COMSIG_LIVING_REVIVE, COMSIG_LIVING_DEATH))
	unbind_carrier()
	var/reattached = !QDELETED(wearer) && wearer.get_bodypart(BODY_ZONE_HEAD) == head
	release_equipment(reattached)
	if(!QDELETED(head) && !head.owner)
		head.update_icon_dropped()
	if(!QDELETED(wearer))
		stop_view()
		wearer.update_inv_head()
		wearer.update_inv_wear_mask()
		wearer.update_tint()
		wearer.update_fov_angles()
		wearer.update_cone_show()
		wearer.update_vision_cone()
	head = null
	wearer = null
	return ..()

// 只允许地面、直接由角色携带且角色身处地面两种情况。
// 容器无论嵌套多少层都不会因最外层是一个持有者而透视。
/datum/harmless_head_link/proc/is_covered()
	if(isturf(head.loc))
		return FALSE
	return !ismob(head.loc) || !isturf(head.loc.loc) || QDELETED(head.loc)

/datum/harmless_head_link/proc/unbind_carrier()
	if(carrier)
		UnregisterSignal(carrier, list(COMSIG_MOVABLE_MOVED, COMSIG_ATOM_DIR_CHANGE, COMSIG_QDELETING))
		carrier = null

/datum/harmless_head_link/proc/update_carrier()
	if(carrier == head.loc)
		return
	unbind_carrier()
	if(!ismob(head.loc) || QDELETED(head.loc))
		return
	carrier = head.loc
	RegisterSignal(carrier, COMSIG_MOVABLE_MOVED, PROC_REF(carrier_moved))
	RegisterSignal(carrier, COMSIG_ATOM_DIR_CHANGE, PROC_REF(carrier_turned))
	RegisterSignal(carrier, COMSIG_QDELETING, PROC_REF(carrier_deleted))

/datum/harmless_head_link/proc/head_moved(obj/item/bodypart/head/source, atom/old_loc)
	SIGNAL_HANDLER
	if(!is_active())
		return
	if(old_loc != head.loc)
		close_equipment_panels()
	update_carrier()
	if(watching_head())
		wearer.reset_perspective()

/datum/harmless_head_link/proc/carrier_moved()
	SIGNAL_HANDLER
	if(length(equipment_panels))
		close_equipment_panels()
	// 自己拿头时，身体的 Moved 已会通过 stop_looking 重设镜头。
	if(carrier != wearer && watching_head())
		wearer.reset_perspective()

/datum/harmless_head_link/proc/carrier_deleted()
	SIGNAL_HANDLER
	unbind_carrier()
	if(watching_head())
		wearer.reset_perspective()

/datum/harmless_head_link/proc/carrier_turned(mob/source, old_dir, new_dir)
	SIGNAL_HANDLER
	// setDir 在实际写入朝向之前发送信号。
	if(watching_head() && wearer.hud_used?.fov && wearer.hud_used.fov_blocker)
		wearer.hud_used.fov.dir = new_dir
		wearer.hud_used.fov_blocker.dir = new_dir
		START_PROCESSING(SSincone, wearer.client)

/datum/harmless_head_link/proc/owns_view()
	return ready && view_eye && wearer?.client?.eye == view_eye && wearer.stat != DEAD

/datum/harmless_head_link/proc/watching_head()
	return viewing_head && owns_view()

/datum/harmless_head_link/proc/restore_view()
	SIGNAL_HANDLER
	if(!is_active() || !wearer.client || wearer.stat == DEAD)
		return
	if(wearer.client.eye != wearer && wearer.client.eye != wearer.loc && wearer.client.eye != head && !owns_view())
		return
	wearer.reset_perspective()

/datum/harmless_head_link/proc/after_revive()
	SIGNAL_HANDLER
	// revive 在更新 stat 和重建肢体前发出信号。
	addtimer(CALLBACK(src, PROC_REF(restore_view)), 1 TICKS, TIMER_UNIQUE)

/datum/harmless_head_link/proc/stop_view()
	SIGNAL_HANDLER
	var/reset_eye = view_eye && wearer.client?.eye == view_eye
	view_eye = null
	clear_effects()
	if(reset_eye)
		wearer.reset_perspective()

/datum/harmless_head_link/proc/clear_effects()
	wearer.remove_client_colour(/datum/client_colour/monochrome/harmless_body)
	wearer.clear_fullscreen("harmless_body", FALSE)
	wearer.clear_fullscreen("harmless_covered", FALSE)

/datum/client_colour/monochrome/harmless_body
	priority = 2

/datum/action/harmless_head_view
	name = "切换头身视角"
	desc = "在离体头颅与身体的灰暗视野之间切换。声音仍从头颅传来。"
	button_icon = 'icons/mob/actions/roguespells.dmi'
	button_icon_state = "hawks_eyes"
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/harmless_head_view/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/datum/harmless_head_link/link = target
	if(QDELETED(link) || owner != link.wearer || !link.is_active())
		return FALSE
	if(!link.owns_view() || link.wearer.group_mindlink_view)
		to_chat(owner, span_warning("请先结束当前的远程视角。"))
		return FALSE
	link.viewing_head = !link.viewing_head
	owner.reset_perspective()
	to_chat(owner, span_notice(link.viewing_head ? "我又透过离体的双眼看向四周。" : "我的意识回到躯体，周围只剩下灰暗的轮廓。"))
	return TRUE

// 身体走动、结束远眺和结束视觉共享都会请求默认镜头。只在这种情况下恢复所选视角。
// 手持时以所在格为镜头，避免把恰好持头的视觉链接对象误判为正在借眼。
/mob/living/carbon/human/reset_perspective(atom/A)
	var/datum/harmless_head_link/link = harmless_live_head_source?.harmless_link
	if(!client || !link?.is_active())
		return ..()
	var/local_view = !A && stat != DEAD
	var/atom/destination = A
	if(local_view && link.viewing_head)
		// 从柜中的躯体切回外面的头时，原版不会在两个远程镜头之间移除柜内遮罩。
		clear_fullscreen("remote_view", FALSE)
		destination = link.carrier && !link.is_covered() ? get_turf(link.head) : link.head
	if(!local_view)
		link.view_eye = null
	. = ..(destination)
	if(local_view)
		link.view_eye = client?.eye
		link.refresh_vision()
	else
		link.clear_effects()
		update_tint()
		update_fov_angles()

/datum/harmless_head_link/proc/refresh_vision()
	if(!owns_view())
		return
	if(viewing_head)
		wearer.remove_client_colour(/datum/client_colour/monochrome/harmless_body)
		wearer.clear_fullscreen("harmless_body", FALSE)
		if(is_covered())
			wearer.overlay_fullscreen("harmless_covered", /atom/movable/screen/fullscreen/blind)
		else
			wearer.clear_fullscreen("harmless_covered", FALSE)
	else
		wearer.clear_fullscreen("harmless_covered", FALSE)
		wearer.add_client_colour(/datum/client_colour/monochrome/harmless_body)
		wearer.overlay_fullscreen("harmless_body", /atom/movable/screen/fullscreen/curse)
	wearer.update_tint()
	wearer.update_fov_angles()
	wearer.update_cone_show()
	wearer.update_vision_cone()

// 只替换这两个槽对遮光的贡献，眼睛、眼镜、伤病和其他失明来源仍由原系统保留。
/mob/living/carbon/human/update_tint()
	var/datum/harmless_head_link/link = harmless_live_head_source?.harmless_link
	if(!link?.owns_view() || !GLOB.tinted_weldhelh)
		return ..()
	tinttotal = get_total_tint()
	for(var/slot in list(SLOT_HEAD, SLOT_WEAR_MASK))
		var/obj/item/clothing/item = link.worn_item(slot)
		if(!istype(item))
			continue
		if(item == get_item_by_slot(slot))
			tinttotal -= item.tint
		if(link.viewing_head)
			tinttotal += item.tint
	if(tinttotal >= TINT_BLIND)
		become_blind(EYES_COVERED)
	else
		cure_blind(EYES_COVERED)
	if(tinttotal >= TINT_DARKENED && tinttotal < TINT_BLIND)
		overlay_fullscreen("tint", /atom/movable/screen/fullscreen/impaired, 2)
	else
		clear_fullscreen("tint", FALSE)

/mob/living/carbon/human/update_cone_show()
	if(harmless_live_head_source?.harmless_link?.watching_head())
		return viewcone_override ? hide_cone() : show_cone()
	return ..()

/mob/living/carbon/human/update_vision_cone()
	. = ..()
	var/datum/harmless_head_link/link = harmless_live_head_source?.harmless_link
	if(link?.watching_head() && link.carrier && hud_used?.fov && hud_used.fov_blocker)
		hud_used.fov.dir = link.carrier.dir
		hud_used.fov_blocker.dir = link.carrier.dir

// 原版只从躯体上的装备和头获取遮挡。离体时分别计算两个视角，原头的眼伤仍有效。
/mob/living/carbon/human/update_fov_angles()
	var/datum/harmless_head_link/link = harmless_live_head_source?.harmless_link
	if(!link?.owns_view())
		return ..()
	fovangle = initial(fovangle)
	if(!fovangle)
		return ..()
	if(link.viewing_head)
		for(var/slot in list(SLOT_HEAD, SLOT_WEAR_MASK))
			var/obj/item/clothing/equipment = link.worn_item(slot)
			if(istype(equipment))
				fovangle |= equipment.block2add
	if(HAS_TRAIT(src, TRAIT_CYCLOPS_LEFT) || link.head.has_wound(/datum/wound/facial/eyes/left))
		fovangle |= FOV_LEFT
	if(HAS_TRAIT(src, TRAIT_CYCLOPS_RIGHT) || link.head.has_wound(/datum/wound/facial/eyes/right))
		fovangle |= FOV_RIGHT
	if(has_status_effect(/datum/status_effect/debuff/sun_blinded))
		fovangle |= FOV_LEFT | FOV_RIGHT
	if(!hud_used?.fov || !hud_used.fov_blocker)
		return
	var/state
	if(fovangle & FOV_DEFAULT)
		var/behind = fovangle & FOV_BEHIND
		switch(fovangle & (FOV_LEFT | FOV_RIGHT))
			if(FOV_LEFT | FOV_RIGHT)
				state = "both"
			if(FOV_RIGHT)
				state = behind ? "behind_r" : "right"
			if(FOV_LEFT)
				state = behind ? "behind_l" : "left"
			else
				state = behind ? "behind" : "combat"
	hud_used.fov.icon_state = state
	hud_used.fov_blocker.icon_state = state ? "[state]_v" : null
