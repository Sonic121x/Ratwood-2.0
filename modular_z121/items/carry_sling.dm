// 载人束带的穿戴、拖入和解开交互改编自 NullDagaf 的 SPLURT PR #685（50ac122）。
// https://github.com/SPLURT-Station/S.P.L.U.R.T-tg/pull/685
/obj/item/carry_sling
	// 复用通用衣物卷轴和受击附魔，保留束带原有的背槽、穿戴条件和损毁方式。
	parent_type = /obj/item/clothing
	name = "载人束带"
	desc = "一副用厚实皮革和绳索制成的束带。将手脚已经捆好的俘虏固定在身前或背后，便能腾出双手赶路。四足者还可以把人悬在腹下。"
	icon = 'icons/roguetown/clothing/belts.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/belts.dmi'
	lefthand_file = 'icons/mob/inhands/items_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/items_righthand.dmi'
	icon_state = "butlersuspenderscolorable"
	item_state = "butlersuspenderscolorable"
	color = "#93613F"
	slot_flags = ITEM_SLOT_BACK
	allowed_race = null
	allowed_sex = null
	edelay_type = 1
	obj_flags = NONE
	resistance_flags = NONE
	integrity_failure = 0
	has_item_quality = FALSE
	salvage_result = null
	salvage_amount = 0
	fiber_salvage = FALSE
	dropshrink = 0
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'
	break_sound = null
	w_class = WEIGHT_CLASS_NORMAL
	possible_item_intents = list(/datum/intent/use)
	sewrepair = TRUE
	var/datum/carry_sling_link/link

/obj/item/carry_sling/proc/is_worn_by(mob/living/carbon/human/wearer)
	return istype(wearer) && !QDELETED(wearer) && loc == wearer && (wearer.backl == src || wearer.backr == src)

/obj/item/carry_sling/examine(mob/user)
	. = ..()
	if(link)
		. += span_notice("[link.passenger]被[link.reverse_facing ? "反绑" : "正绑"]在[link.carrier]的[z121_sling_position_name(link.position)]。")
		if(user == link.carrier)
			. += span_notice("空手点击这条束带即可放下对方。")
		else if(user != link.passenger)
			. += span_notice("空手靠近并查看携带者，选择「帮忙解开载人束带」。")
	else
		. += span_notice("把束带装备在左背或右背，再把身旁的人拖到束带图标上。每条束带可在一处正绑或反绑一人，两条束带须选不同位置。")
		. += span_notice("身前的人若比携带者高大，就会挡住前方视野。束带可以用通用衣物附魔卷轴附魔。")

/proc/z121_sling_position_name(position)
	switch(position)
		if(SLING_FRONT)
			return "身前"
		if(SLING_BACK)
			return "身后"
		if(SLING_BELLY)
			return "腹下"

/// 原生弹窗最多三个按钮，三个空位时改用自带取消的列表。
/proc/z121_choose_sling_position(mob/user, prompt, list/positions)
	if(!length(positions))
		return null
	var/list/options = list()
	for(var/position in positions)
		options += z121_sling_position_name(position)
	var/choice
	if(length(options) > 2)
		choice = tgui_input_list(user, prompt, "载人束带", options)
	else
		choice = tgui_alert(user, prompt, "载人束带", options + "取消")
	var/index = options.Find(choice)
	return index ? positions[index] : null

/obj/item/carry_sling/MouseDrop_T(atom/dragged, mob/living/user)
	if(!ishuman(dragged) || !ishuman(user))
		return ..()
	if(user.doing)
		return FALSE
	// 弹窗打开之前就记录乘客身份，成功扣好后才把这条记录交给骑乘组件。
	var/datum/carry_sling_link/trip = new
	trip.carrier = user
	trip.sling = src
	trip.passenger = dragged
	trip.passenger_mind = trip.passenger.mind
	trip.passenger_client = trip.passenger.client
	. = try_bind(trip)
	if(!. && !QDELETED(trip))
		qdel(trip)

/obj/item/carry_sling/proc/try_bind(datum/carry_sling_link/trip)
	if(!can_bind(trip, feedback = TRUE))
		return FALSE
	trip.watch_identity()
	var/mob/living/carbon/human/carrier = trip.carrier
	var/mob/living/carbon/human/passenger = trip.passenger
	var/list/positions = list(SLING_FRONT, SLING_BACK)
	if(carrier.can_use_sling_belly())
		positions += SLING_BELLY
	for(var/datum/carry_sling_link/occupied in carrier.sling_rack?.links)
		positions -= occupied.position
	var/position = z121_choose_sling_position(carrier, "要把[passenger]系在哪里？", positions)
	if(!position || QDELETED(src) || QDELETED(trip))
		return FALSE
	trip.position = position
	if(!can_bind(trip, feedback = TRUE))
		return FALSE

	var/side = z121_sling_position_name(position)
	var/orientation = tgui_alert(carrier, "要让[side]的[passenger]朝哪边？正绑与我同向，反绑与我反向。", "载人束带", list("正绑", "反绑", "取消"))
	if(!(orientation in list("正绑", "反绑")) || QDELETED(src) || !can_bind(trip, feedback = TRUE) || carrier.doing)
		return FALSE
	trip.reverse_facing = orientation == "反绑"
	var/datum/callback/checks = CALLBACK(src, PROC_REF(can_bind), trip, carrier.loc)
	carrier.visible_message(span_warning("[carrier]开始把[passenger]系在[side]。"), span_notice("我开始把[passenger]系在[side]。"))
	if(!do_mob(carrier, passenger, 3 SECONDS, extra_checks = checks, double_progress = TRUE) || !checks.Invoke())
		if(!QDELETED(carrier))
			to_chat(carrier, span_warning("我没能系好束带。"))
		return FALSE
	if(!z121_attach_sling(trip))
		to_chat(carrier, span_warning("我现在没法把[passenger]系在[side]。"))
		return FALSE
	carrier.visible_message(span_warning("[carrier]扣紧束带，把[passenger][orientation]在[side]。"), span_notice("我扣紧束带，把[passenger][orientation]在[side]。"))
	log_combat(carrier, passenger, "[orientation]在[side]", src)
	return TRUE

/// 选择前、选定后和系带途中共用检查。do_mob 的双进度条会检查目标位置，另核对携带者的原位。
/obj/item/carry_sling/proc/can_bind(datum/carry_sling_link/trip, turf/origin = null, feedback = FALSE)
	if(QDELETED(src) || QDELETED(trip) || trip.sling != src)
		return FALSE
	var/mob/living/carbon/human/carrier = trip.carrier
	var/mob/living/carbon/human/passenger = trip.passenger
	var/position = trip.position
	if(QDELETED(carrier) || QDELETED(passenger) || !carrier.client || (origin && carrier.loc != origin))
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
	else if(passenger.stat == DEAD)
		reason = "我不能用载人束带捆绑尸体。"
	else if(!trip.valid_passenger())
		reason = "我不能用载人束带捆绑失去心智或无人操控的躯体。"
	else if(carrier.buckled || carrier.sling_passage || (!carrier.sling_rack && carrier.has_sling_conflict()))
		reason = "我得先脱离骑乘或放下背着的人。"
	else if(passenger.buckled || passenger.sling_passage || passenger.has_sling_conflict())
		reason = "[passenger]已经被固定住了，或是正背着人。"
	else if(length(carrier.sling_rack?.links) >= 2)
		reason = "我已经带着两个人了。"
	else if(position == SLING_BELLY && !carrier.can_use_sling_belly())
		reason = "我现在没法把人悬在腹下。"
	else if(position && carrier.sling_rack?.get_link(position))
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
	var/list/choices = list()
	for(var/datum/carry_sling_link/trip as anything in sling_rack.links)
		choices[trip.position] = trip
	var/position = z121_choose_sling_position(user, "要解开[src]哪个位置的束带？", choices)
	if(!position)
		return
	var/datum/carry_sling_link/chosen = choices[position]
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
	var/side = z121_sling_position_name(expected.position)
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
