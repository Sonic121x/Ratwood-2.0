// 卷袖和撕袖改变左右两侧的遮挡，原版操作本身不刷新正在穿戴的衣服。
/obj/item/clothing/suit/roguetown/MiddleClick(mob/user, params)
	var/mob/living/carbon/human/H = loc
	if(!istype(H) || !istype(H.dna?.species, /datum/species/avali) || (src != H.wear_shirt && src != H.wear_armor))
		return ..()
	var/old_left = l_sleeve_status
	var/old_right = r_sleeve_status
	. = ..()
	if(QDELETED(src) || QDELETED(H) || loc != H || !istype(H.dna?.species, /datum/species/avali))
		return
	if(old_left == l_sleeve_status && old_right == r_sleeve_status)
		return
	if(src == H.wear_armor)
		H.update_inv_armor()
	else if(src == H.wear_shirt)
		H.update_inv_shirt()
	else
		return
	// 护腕刷新也会重绘手套，避免上一层袖片消失后仍遮住手套。
	H.update_inv_wrists()

/obj/item/clothing/gloves/roguetown/MiddleClick(mob/user, params)
	var/old_left = l_sleeve_status
	var/old_right = r_sleeve_status
	. = ..()
	if(QDELETED(src) || (old_left == l_sleeve_status && old_right == r_sleeve_status))
		return
	var/mob/living/carbon/human/H = loc
	if(istype(H) && H.gloves == src && istype(H.dna?.species, /datum/species/avali))
		H.update_inv_gloves()

// 两套阿瓦利身体共用窄手型。只复用已对齐的手套和护腕图，不改变上衣、戒指或角色体型。
/mob/living/carbon/human/proc/avali_narrow_armwear(obj/item/item)
	if(gender != MALE || !istype(dna?.species, /datum/species/avali) || item.worn_sprite_sex)
		return FALSE
	if(item != gloves && item != wear_wrists && (!gloves || item.loc != gloves))
		return FALSE
	// 独立图集、另有染色细节或缺少任一侧袖片的变体整体回退，不能只换主体。
	if(item.sleeved != item.mob_overlay_icon || item.get_detail_tag() || item.get_altdetail_tag())
		return FALSE
	if(item.mob_overlay_icon != 'icons/roguetown/clothing/onmob/gloves.dmi' && item.mob_overlay_icon != 'icons/roguetown/clothing/onmob/wrists.dmi')
		return FALSE
	// 这几款的窄版收口会比原版露出更多手指。
	if(item.mob_overlay_icon == 'icons/roguetown/clothing/onmob/gloves.dmi')
		switch(item.icon_state)
			if("vgloves", "fencergloves", "eastgloves2", "zizoplategauntlets_med", "freigloves")
				return FALSE
	var/state = "[item.icon_state]_f"
	return icon_exists(item.mob_overlay_icon, state) && icon_exists(item.sleeved, "l_[state]") && icon_exists(item.sleeved, "r_[state]")

// 在原版裁掉缺肢、卷袖以及生成染色和血迹之前选择对应的身体图。
/obj/item/clothing/gloves/build_worn_icon(default_layer = 0, default_icon_file = null, isinhands = FALSE, femaleuniform = NO_FEMALE_UNIFORM, override_state = null, female = FALSE, customi = null, sleeveindex, boobed_overlay = FALSE, icon/clip_mask = null)
	if(!isinhands && !female && !override_state && !customi && default_layer == GLOVES_LAYER)
		var/mob/living/carbon/human/H = istype(loc, /obj/item/clothing/gloves) ? loc.loc : loc
		if(istype(H) && H.avali_narrow_armwear(src))
			return ..(default_layer, default_icon_file, isinhands, femaleuniform, override_state, TRUE, customi, sleeveindex, boobed_overlay, clip_mask)
	return ..()

/obj/item/clothing/wrists/roguetown/build_worn_icon(default_layer = 0, default_icon_file = null, isinhands = FALSE, femaleuniform = NO_FEMALE_UNIFORM, override_state = null, female = FALSE, customi = null, sleeveindex, boobed_overlay = FALSE, icon/clip_mask = null)
	if(!isinhands && !female && !override_state && !customi && (default_layer == WRISTS_LAYER || default_layer == GLOVES_LAYER))
		var/mob/living/carbon/human/H = istype(loc, /obj/item/clothing/gloves) ? loc.loc : loc
		if(istype(H) && H.avali_narrow_armwear(src))
			return ..(default_layer, default_icon_file, isinhands, femaleuniform, override_state, TRUE, customi, sleeveindex, boobed_overlay, clip_mask)
	return ..()

// 侧面独立袖片由另一条路径构图。只替换原本应绘制的那一侧，保留断肢和卷袖状态。
/mob/living/carbon/get_sleeves_layer(obj/item/item, sleeveindex, layer2use, shifted = FALSE)
	. = ..()
	var/mob/living/carbon/human/H = src
	if(!length(.) || !istype(H) || !H.avali_narrow_armwear(item))
		return
	var/narrow_state
	for(var/i in 1 to length(.))
		var/mutable_appearance/sleeve = .[i]
		// 镶在手套内的其他物品已由递归调用单独处理。
		if(sleeve.layer != -layer2use)
			continue
		if(sleeve.name == BLOOD_OVERLAY_NAME && narrow_state)
			.[i] = item.avali_blood_overlay(item.sleeved, narrow_state, sleeve.layer)
			continue
		if(sleeve.icon != item.sleeved || (sleeve.icon_state != "l_[item.icon_state]" && sleeve.icon_state != "r_[item.icon_state]"))
			continue
		narrow_state = "[sleeve.icon_state]_f"
		sleeve.icon_state = narrow_state
