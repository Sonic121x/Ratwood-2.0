/obj/item/clothing/head/roguetown
	name = "帽子"
	desc = ""
	icon = 'icons/roguetown/clothing/head.dmi'
	icon_state = "top_hat"
	item_state = "that"
	body_parts_covered = HEAD|HAIR
	body_parts_inherent = HEAD
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_HIP
	dynamic_hair_suffix = "+generic"
	bloody_icon_state = "helmetblood"
	experimental_onhip = FALSE
	var/mask_override = FALSE //override if we want to always respect our inv flags if the helm is in a mask slot
	experimental_inhand = FALSE
	var/overarmor = TRUE

/obj/item/clothing/head/roguetown/get_detail_state(base_state)
	if(!base_state)
		return base_state
	if(findtext(base_state, "_s_t"))
		return replacetext(base_state, "_s_t", "_t")
	if(copytext(base_state, -2) == "_s")
		return copytext(base_state, 1, -2)
	return base_state

/obj/item/clothing/head/roguetown/equipped(mob/user, slot)
	. = ..()
	user.update_fov_angles()
	flags_inv = adjust_inv_flags(initial(flags_inv))
	restore_snout()

/obj/item/clothing/head/roguetown/adjust_inv_flags(base)
	if(!mask_override && ishuman(loc))
		var/mob/living/carbon/human/H = loc
		if(H.head != src)
			return NONE
	return ..()

/obj/item/clothing/head/roguetown/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("中键点击头饰可切换耳朵、角和头发的显示状态。")

/obj/item/clothing/head/roguetown/MiddleClick(mob/user)
	if(!ishuman(user) || loc != user)
		return
	var/mob/living/carbon/human/H = user
	if(H.head != src && !mask_override)
		return
	cycle_headtop(user)

/obj/item/clothing/head/roguetown/proc/cycle_headtop(mob/user)
	var/mob/living/carbon/human/H = user
	var/obj/item/organ/ears = H.getorganslot(ORGAN_SLOT_EARS)
	var/obj/item/organ/horns = H.getorganslot(ORGAN_SLOT_HORNS) || H.getorganslot(ORGAN_SLOT_FRILLS)
	var/hasears = ears?.accessory_type
	var/hashorns = horns?.accessory_type
	var/list/steps = list(HIDE_HEADTOP)
	if(hasears)
		steps += HIDEHAIR
	if(hashorns)
		steps += HIDE_HEADTOP|SHOWHORNS
	if(hasears && hashorns)
		steps += HIDEHAIR|SHOWHORNS
	steps += NONE
	var/next = steps[(steps.Find(flags_inv & (HIDE_HEADTOP|SHOWHORNS)) % length(steps)) + 1]
	flags_inv = (flags_inv & ~(HIDE_HEADTOP|SHOWHORNS)) | next
	switch(next)
		if(HIDE_HEADTOP)
			to_chat(user, span_info("我将头发[hasears ? (hashorns ? "、耳朵和角" : "和耳朵") : (hashorns ? "和角" : "")]藏在[src]下面。"))
		if(HIDEHAIR)
			to_chat(user, span_info("我将耳朵从[src]下面露出来。"))
		if(HIDE_HEADTOP|SHOWHORNS)
			to_chat(user, span_info("我[hasears ? "将耳朵重新藏好，并" : ""]将角从[src]下面露出来。"))
		if(HIDEHAIR|SHOWHORNS)
			to_chat(user, span_info("我将耳朵和角从[src]下面露出来。"))
		else
			to_chat(user, span_info("我将头发从[src]下面拉出来。"))
	persist_inv_flags(HIDE_HEADTOP|SHOWHORNS)
	user.update_inv_head()

/obj/item/clothing/head/roguetown/dropped(mob/user)
	. = ..()
	user.update_fov_angles()
