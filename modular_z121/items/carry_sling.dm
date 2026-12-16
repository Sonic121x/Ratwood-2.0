// 载人束带的穿戴、拖入和解开交互改编自 NullDagaf 的 SPLURT PR #685（50ac122）。
// https://github.com/SPLURT-Station/S.P.L.U.R.T-tg/pull/685
/obj/item/carry_sling
	name = "载人束带"
	desc = "一副用厚实皮革和绳索制成的束带。将手脚已经捆好的俘虏固定在身前或背后，便能腾出双手赶路。"
	icon = 'icons/roguetown/clothing/belts.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/belts.dmi'
	icon_state = "butlersuspenderscolorable"
	item_state = "butlersuspenderscolorable"
	color = "#93613F"
	slot_flags = ITEM_SLOT_BACK
	w_class = WEIGHT_CLASS_NORMAL
	possible_item_intents = list(/datum/intent/use)
	sewrepair = TRUE
	var/datum/carry_sling_link/link

/obj/item/carry_sling/proc/is_worn_by(mob/living/carbon/human/wearer)
	return istype(wearer) && !QDELETED(wearer) && loc == wearer && (wearer.backl == src || wearer.backr == src)

/obj/item/carry_sling/examine(mob/user)
	. = ..()
	if(link)
		. += span_notice("[link.passenger]被系在[link.carrier]的[link.is_front ? "身前" : "身后"]。")
		if(user == link.carrier)
			. += span_notice("空手点击这条束带即可放下对方。")
		else if(user != link.passenger)
			. += span_notice("空手靠近并查看携带者，选择「帮忙解开载人束带」。")
	else
		. += span_notice("把束带装备在左背或右背，再把身旁的人拖到束带图标上。每条束带只能系一人，身前、身后各能系一人。")

/// TRUE 为身前，FALSE 为身后，关闭窗口和取消均返回 null。
/proc/z121_choose_sling_position(mob/user, prompt, allow_front, allow_back)
	if(!allow_front && !allow_back)
		return null
	var/list/options = list()
	if(allow_front)
		options += "身前"
	if(allow_back)
		options += "身后"
	options += "取消"
	switch(tgui_alert(user, prompt, "载人束带", options))
		if("身前")
			if(allow_front)
				return TRUE
		if("身后")
			if(allow_back)
				return FALSE
	return null

/obj/item/carry_sling/MouseDrop_T(atom/dragged, mob/living/user)
	if(!ishuman(dragged) || !ishuman(user))
		return ..()
	var/mob/living/carbon/human/carrier = user
	var/mob/living/carbon/human/passenger = dragged
	if(carrier.doing || !can_bind(carrier, passenger, feedback = TRUE))
		return FALSE
	var/is_front = z121_choose_sling_position(carrier, "要把[passenger]系在哪里？", !carrier.sling_rack?.get_link(TRUE), !carrier.sling_rack?.get_link(FALSE))
	if(isnull(is_front) || QDELETED(src) || !can_bind(carrier, passenger, is_front, feedback = TRUE))
		return FALSE

	var/side = is_front ? "身前" : "身后"
	var/datum/callback/checks = CALLBACK(src, PROC_REF(can_bind), carrier, passenger, is_front, carrier.loc)
	carrier.visible_message(span_warning("[carrier]开始把[passenger]系在[side]。"), span_notice("我开始把[passenger]系在[side]。"))
	if(!do_mob(carrier, passenger, 3 SECONDS, extra_checks = checks, double_progress = TRUE) || !checks.Invoke())
		if(!QDELETED(carrier))
			to_chat(carrier, span_warning("我没能系好束带。"))
		return FALSE
	if(!z121_attach_sling(carrier, passenger, src, is_front))
		to_chat(carrier, span_warning("我现在没法把[passenger]系在[side]。"))
		return FALSE
	carrier.visible_message(span_warning("[carrier]扣紧束带，把[passenger]固定在[side]。"), span_notice("我扣紧束带，把[passenger]固定在[side]。"))
	log_combat(carrier, passenger, "系在[side]", src)
	return TRUE

/// 选择前、选定后和系带途中共用检查。do_mob 的双进度条会检查目标位置，另核对携带者的原位。
/obj/item/carry_sling/proc/can_bind(mob/living/carbon/human/carrier, mob/living/carbon/human/passenger, is_front = null, turf/origin = null, feedback = FALSE)
	if(QDELETED(src) || QDELETED(carrier) || QDELETED(passenger) || !carrier.client || (origin && carrier.loc != origin))
		return FALSE
	var/reason
	if(!is_worn_by(carrier))
		reason = "我得先把束带穿在背上。"
	else if(link)
		reason = "这条束带已经系着人了。"
	else if(carrier == passenger)
		reason = "我没法把自己系到身上。"
	else if(carrier.incapacitated() || !(carrier.mobility_flags & MOBILITY_STAND) || !carrier.has_active_hand())
		reason = "我现在没法站稳系好束带。"
	else if(!isturf(carrier.loc) || !isturf(passenger.loc) || !passenger.Adjacent(carrier))
		reason = "我得靠近些才能系好束带。"
	else if(!passenger.client || passenger.stat == DEAD)
		reason = "我没法用束带带走[passenger]。"
	else if(carrier.buckled || carrier.sling_passage || (!carrier.sling_rack && carrier.has_sling_conflict()))
		reason = "我得先脱离骑乘或放下背着的人。"
	else if(passenger.buckled || passenger.sling_passage || passenger.has_sling_conflict())
		reason = "[passenger]已经被固定住了，或是正背着人。"
	else if(!isnull(is_front) && carrier.sling_rack?.get_link(is_front))
		reason = "这个位置已经有人了。"
	else if(passenger.mob_size > carrier.mob_size)
		reason = "[passenger]的体型太大了，我背不动。"
	else if(!z121_has_sling_restraints(passenger))
		reason = "我得先用绳索或铁链把[passenger]的手脚都捆好。"
	else if(passenger.cmode && (passenger.mobility_flags & MOBILITY_STAND))
		reason = "[passenger]正站着戒备，我没法系好束带。"
	if(reason && feedback)
		to_chat(carrier, span_warning(reason))
	return !reason

/obj/item/carry_sling/attack_hand(mob/user)
	if(!link)
		return ..()
	if(user == link.carrier && !user.get_active_held_item())
		try_release(user)
	return TRUE

/obj/item/carry_sling/MouseDrop(atom/over)
	if(link)
		to_chat(usr, span_warning("得先空手点击束带放下人，才能取下束带。"))
		return FALSE
	return ..()

/// 弹窗打开期间可能已换人，保留原来的绑定关系，不能按位置重新取人。
/mob/living/carbon/human/proc/help_release_sling()
	set name = "帮忙解开载人束带"
	set hidden = TRUE
	set src in oview(1)
	var/mob/living/carbon/human/user = usr
	if(!istype(user) || user == src || user.incapacitated() || !Adjacent(user) || !sling_rack)
		return
	var/datum/carry_sling_link/front_link = sling_rack.get_link(TRUE)
	var/datum/carry_sling_link/back_link = sling_rack.get_link(FALSE)
	var/is_front = z121_choose_sling_position(user, "要解开[src]哪一侧的束带？", front_link, back_link)
	if(isnull(is_front))
		return
	var/datum/carry_sling_link/chosen = is_front ? front_link : back_link
	if(!QDELETED(chosen) && chosen.carrier == src && chosen.is_current())
		chosen.sling.try_release(user)

/obj/item/carry_sling/proc/can_release(mob/living/carbon/human/user, datum/carry_sling_link/expected, turf/origin)
	if(QDELETED(user) || QDELETED(expected) || expected != link || !expected.is_current())
		return FALSE
	if(!user.client || user.incapacitated() || !user.has_active_hand() || user.get_active_held_item() || user == expected.passenger)
		return FALSE
	if(!isturf(user.loc) || user.loc != origin || !is_worn_by(expected.carrier))
		return FALSE
	return user == expected.carrier || expected.carrier.Adjacent(user)

/obj/item/carry_sling/proc/try_release(mob/living/carbon/human/user)
	if(QDELETED(user) || user.doing || !link)
		return FALSE
	var/datum/carry_sling_link/expected = link
	var/datum/callback/checks = CALLBACK(src, PROC_REF(can_release), user, expected, user.loc)
	if(!checks.Invoke())
		to_chat(user, span_warning("我得靠近些，腾出手来才能解开束带。"))
		return FALSE
	var/mob/living/carbon/human/carrier = expected.carrier
	var/mob/living/carbon/human/passenger = expected.passenger
	var/side = expected.is_front ? "身前" : "身后"
	var/delay = (user == carrier) ? 3 SECONDS : 5 SECONDS
	var/whose = user == carrier ? "自己" : "[carrier]"
	user.visible_message(span_warning("[user]开始解开[whose][side]的束带。"), span_notice("我开始解开束带，准备放下[passenger]。"))
	if(!do_mob(user, carrier, delay, extra_checks = checks, double_progress = (user != carrier)) || !checks.Invoke() || !expected.release())
		if(!QDELETED(user))
			to_chat(user, span_warning("我没能解开束带。"))
		return FALSE
	user.visible_message(span_notice("[user]解开束带，放下了[passenger]。"), span_notice("我解开束带，放下了[passenger]。"))
	log_combat(user, passenger, "解开载人束带", src, "携带者为[key_name(carrier)]，位置为[side]")
	return TRUE

/obj/item/carry_sling/dropped(mob/user, silent = FALSE)
	link?.release()
	return ..()

/obj/item/carry_sling/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(link && loc != link.carrier)
		link.release()

/obj/item/carry_sling/Destroy()
	link?.release()
	return ..()
