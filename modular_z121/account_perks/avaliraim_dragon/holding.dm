/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_can_be_held(mob/living/carbon/human/carrier)
	if(!istype(carrier) || carrier == src || !carrier.client || !carrier.mind || carrier.mind.current != carrier)
		return FALSE
	if(!z121_is_dragon_account() || !mind || mind.current != src || stat == DEAD || dragon_held || z121_dragon_changing)
		return FALSE
	if(!isturf(loc) || flying || buckled || has_buckled_mobs() || !isturf(carrier.loc))
		return FALSE
	if(carrier.incapacitated() || carrier.get_active_held_item() || carrier.is_shapeshift_shell() || z121_sling_blocks_ability(carrier, FALSE))
		return FALSE
	return carrier.Adjacent(src) && (src in oview(1, carrier))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/examine(mob/user)
	. = ..()
	if(z121_can_be_held(user))
		. += "<a href='?src=[REF(src)];z121_hold_dragon=1'>抱起小龙</a>"

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/Topic(href, list/href_list)
	if(!href_list["z121_hold_dragon"])
		return ..()
	var/mob/living/carbon/human/carrier = usr
	if(!z121_can_be_held(carrier))
		return
	dragon_held = TRUE
	z121_reset_dragon_actions()
	stop_pulling()
	pulledby?.stop_pulling()
	var/obj/item/clothing/head/mob_holder/avaliraim_dragon/arms = new(loc, src, null, null, null, null, FALSE)
	if(!carrier.put_in_active_hand(arms))
		qdel(arms)
		return
	arms.watch_pair(carrier)
	reset_perspective(carrier)
	carrier.visible_message(span_notice("[carrier]把[src]抱进了怀里。"), span_notice("我把[src]抱在怀里。"))
	to_chat(src, span_notice("[carrier]抱起了我。移动或使用「挣脱」就能跳回地面。"))

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_leave_arms()
	set name = "挣脱"
	set category = "RoleUnique.化龙"
	set desc = "从抱住自己的人怀里跳下来。"
	if(usr == src && z121_is_dragon_account() && dragon_held)
		z121_release_dragon()

/mob/living/carbon/human/species/wildshape/avaliraim_dragon/proc/z121_release_dragon()
	var/obj/item/clothing/head/mob_holder/avaliraim_dragon/arms = loc
	if(istype(arms) && arms.held_mob == src)
		arms.release()

// 沿用原生 mob_holder 的移动挣脱、抵抗、放下即删除及手部清理机制。
/obj/item/clothing/head/mob_holder/avaliraim_dragon
	name = "怀里的幼龙"
	icon_state = ""
	experimental_inhand = TRUE
	slot_flags = NONE
	w_class = WEIGHT_CLASS_BULKY
	var/list/arm_icons

/obj/item/clothing/head/mob_holder/avaliraim_dragon/proc/watch_pair(mob/living/carbon/human/carrier)
	var/list/interrupts = list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF)
	RegisterSignal(carrier, interrupts, PROC_REF(on_interrupted))
	RegisterSignal(held_mob, interrupts, PROC_REF(on_interrupted))
	RegisterSignal(held_mob, COMSIG_MOVABLE_MOVED, PROC_REF(on_dragon_moved))

/obj/item/clothing/head/mob_holder/avaliraim_dragon/proc/on_interrupted()
	SIGNAL_HANDLER
	release()

/obj/item/clothing/head/mob_holder/avaliraim_dragon/proc/on_dragon_moved()
	SIGNAL_HANDLER
	if(held_mob && held_mob.loc != src)
		release()

/obj/item/clothing/head/mob_holder/avaliraim_dragon/release(del_on_release = TRUE)
	var/mob/living/carbon/human/species/wildshape/avaliraim_dragon/dragon = held_mob
	if(!dragon)
		return FALSE
	// 先解除双向绑定，避免 forceMove 和 DROPDEL 在放下时重复释放。
	held_mob = null
	if(!QDELETED(dragon))
		if(dragon.loc == src)
			dragon.forceMove(get_turf(src))
		dragon.dragon_held = FALSE
		dragon.reset_perspective()
		dragon.z121_reset_dragon_actions()
		if(!dragon.z121_dragon_changing)
			dragon.visible_message(span_notice("[dragon]从怀里滑了下来。"))
	if(del_on_release && !destroying && !QDELETED(src))
		qdel(src)
	return TRUE

/obj/item/clothing/head/mob_holder/avaliraim_dragon/update_visuals(mob/living/L)
	var/mob/living/carbon/human/species/wildshape/avaliraim_dragon/dragon = L
	icon = z121_dragon_icon(dragon.dragon_style, "held")
	arm_icons = list()
	if(isliving(loc))
		var/mob/living/carrier = loc
		carrier.update_inv_hands()

// 每次更换外观后只缓存当前左右手的前后图层。保持龙的左右瞳色和朝向，不翻转原图。
/obj/item/clothing/head/mob_holder/avaliraim_dragon/getmoboverlay(tag, prop, behind = FALSE, mirrored = FALSE)
	var/key = "[behind]-[mirrored]"
	if(arm_icons[key])
		return arm_icons[key]
	var/icon/result = new()
	for(var/direction in GLOB.cardinals)
		var/icon/tile = icon('icons/roguetown/helpers/inhand_64.dmi', "blank", SOUTH)
		var/in_back = direction == NORTH || (direction == WEST && !mirrored) || (direction == EAST && mirrored)
		if(behind == in_back)
			var/offset = mirrored ? 5 : -5
			switch(direction)
				if(NORTH)
					offset = -offset
				if(EAST)
					offset = 8
				if(WEST)
					offset = -8
			tile.Blend(icon(icon, "", direction, 1), ICON_OVERLAY, 17 + offset, 20)
		result.Insert(tile, "", direction, 1)
	arm_icons[key] = fcopy_rsc(result)
	return arm_icons[key]
