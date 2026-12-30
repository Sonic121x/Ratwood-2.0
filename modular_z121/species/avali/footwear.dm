#define AVALI_FOOTWEAR_ICON 'modular_z121/species/avali/icons/footwear.dmi'

// 只有画在原生双足上的款式才有专图。两种体型的脚踝位置相同，共用四向图。
/obj/item/clothing/shoes/proc/avali_footwear_state()
	if(mob_overlay_icon != 'icons/roguetown/clothing/onmob/feet.dmi' && mob_overlay_icon != 'modular_rmh/icons/clothing/valentyi/onmob/toga_sandals.dmi')
		return
	if(icon_exists(AVALI_FOOTWEAR_ICON, icon_state))
		return icon_state

// FEET 是防护范围。赤足饰品也有防护，露趾凉鞋也不应收拢脚踝或隐藏爪色。
/obj/item/clothing/shoes/proc/avali_covers_claws()
	return (body_parts_covered & FEET) && !is_barefoot && !avali_footwear_state()

/mob/living/carbon/human/proc/avali_uses_boot_legs()
	var/obj/item/clothing/shoes/footwear = shoes
	if(!istype(footwear))
		return FALSE
	// 只看实际显示的鞋层。取下最后一件装饰后，原版会重新显示底鞋。
	if(footwear.attachment_component && length(footwear.contents))
		var/datum/component/storage/concrete/roguetown/shoes/storage = footwear.GetComponent(footwear.attachment_component)
		if(length(storage?.item_to_grid_coordinates))
			for(var/obj/item/clothing/shoes/decoration in storage.item_to_grid_coordinates)
				if(decoration.avali_covers_claws())
					return TRUE
			if(footwear.hide_base)
				return FALSE
	return footwear.avali_covers_claws()

/obj/item/clothing/shoes/roguetown/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	. = ..()
	if(!. || isinhands || default_layer != SHOES_LAYER || override_state || customi || clip_mask)
		return
	var/obj/item/clothing/shoes/base = istype(loc, /obj/item/clothing/shoes) ? loc : src
	var/mob/living/carbon/human/H = base.loc
	if(!istype(H) || H.shoes != base || !istype(H.dna?.species, /datum/species/avali))
		return
	var/state = avali_footwear_state()
	// 有可见靴子时，叠在靴筒上的装饰继续使用与靴筒对齐的通用图。
	if(!state || H.avali_uses_boot_legs())
		return
	// get_limbloss_index() 从 1 起算，右腿加 1，左腿加 2。
	var/mutable_appearance/worn = .
	switch(sleeveindex)
		if(1)
			worn.alpha = 0
			return
		if(2)
			state = "r_[state]"
		if(3)
			state = "l_[state]"
	if(!icon_exists(AVALI_FOOTWEAR_ICON, state))
		return
	worn.icon = AVALI_FOOTWEAR_ICON
	worn.icon_state = state
	// 原血迹按通用鞋的轮廓裁切。只替换这一个叠层，保留物品染色、灰阶和其余装饰。
	for(var/mutable_appearance/overlay as anything in worn.overlays)
		if(overlay.name != BLOOD_OVERLAY_NAME)
			continue
		worn.overlays -= overlay
		worn.overlays += avali_blood_overlay(AVALI_FOOTWEAR_ICON, state, overlay.layer)
		break

#undef AVALI_FOOTWEAR_ICON
