#define AVALI_OUTERWEAR_ICON 'modular_z121/species/avali/icons/outerwear.dmi'

// 右背的雨披等装备借用斗篷层。卸下后背槽已空，原版背槽更新不会再清理这层。
/datum/species/avali/proc/on_avali_item_dropped(mob/living/carbon/human/H, obj/item/dropped)
	SIGNAL_HANDLER
	if(H.backr == dropped && dropped?.alternate_worn_layer == CLOAK_BEHIND_LAYER)
		H.update_inv_cloak()

// 衣缘只适合阿瓦利原生躯干与双腿，断肢、移植和义肢沿用原版装备形状。
/mob/living/carbon/human/proc/avali_fits_outerwear(zone)
	var/obj/item/bodypart/part = get_bodypart(zone)
	if(!part || !part.is_organic_limb() || part.skeletonized || part.use_digitigrade || part.species_id != dna.species.limbs_id)
		return FALSE
	return part.species_icon == dna.species.limbs_icon_m || part.species_icon == dna.species.limbs_icon_f

// 补片取自原衣物和裤管外沿。作为该件衣物的底图继承染色与透明度，保留原细节和血迹。
// 装饰裤与装饰上衣由原版递归构图，各自使用自己的图集、体型和颜色。
/obj/item/proc/avali_fit_outerwear(mutable_appearance/worn, sheet, female, sleeveindex)
	var/obj/item/clothing/holder = istype(loc, /obj/item/clothing) ? loc : null
	var/mob/living/carbon/human/H = holder ? holder.loc : loc
	if(!istype(H) || !istype(H.dna?.species, /datum/species/avali))
		return
	var/obj/item/equipped = holder ? holder : src
	var/obj/item/clothing/garment = src
	if(istype(garment) && (garment.hiked || garment.is_adjusted()))
		return
	if(sheet == "pants")
		if(equipped != H.wear_pants || holder?.is_adjusted())
			return
	else if(sheet == "belts")
		if(src != H.belt)
			return
	else if(equipped != H.wear_armor && equipped != H.wear_shirt && equipped != H.cloak)
		return

	if(worn_sprite_sex)
		female = (worn_sprite_sex == FEMALE)
	var/prefix = "[sheet]_[icon_state][female ? "_f" : ""]"
	var/waist = "[prefix]_waist"
	if(icon_exists(AVALI_OUTERWEAR_ICON, waist) && H.avali_fits_outerwear(BODY_ZONE_CHEST))
		worn.underlays += mutable_appearance(AVALI_OUTERWEAR_ICON, waist)
	if(!(body_parts_covered & LEGS))
		return

	// 长袍的 sleeveindex 指手臂。只有裤装才按它过滤左右裤管及外层裤管的破损状态。
	var/left = body_parts_covered & LEG_LEFT
	var/right = body_parts_covered & LEG_RIGHT
	if(sheet == "pants")
		left = left && (sleeveindex == 3 || sleeveindex == 4) && l_sleeve_status != SLEEVE_TORN && l_sleeve_status != SLEEVE_ROLLED
		right = right && (sleeveindex == 2 || sleeveindex == 4) && r_sleeve_status != SLEEVE_TORN && r_sleeve_status != SLEEVE_ROLLED
		if(holder)
			left = left && holder.l_sleeve_status != SLEEVE_TORN && holder.l_sleeve_status != SLEEVE_ROLLED
			right = right && holder.r_sleeve_status != SLEEVE_TORN && holder.r_sleeve_status != SLEEVE_ROLLED
	var/stance = H.avali_uses_boot_legs() ? "_boot" : ""
	var/left_state = "[prefix]_l[stance]"
	var/right_state = "[prefix]_r[stance]"
	if(left && icon_exists(AVALI_OUTERWEAR_ICON, left_state) && H.avali_fits_outerwear(BODY_ZONE_L_LEG))
		worn.underlays += mutable_appearance(AVALI_OUTERWEAR_ICON, left_state)
	if(right && icon_exists(AVALI_OUTERWEAR_ICON, right_state) && H.avali_fits_outerwear(BODY_ZONE_R_LEG))
		worn.underlays += mutable_appearance(AVALI_OUTERWEAR_ICON, right_state)

/obj/item/clothing/under/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	. = ..()
	if(!. || isinhands || default_layer != PANTS_LAYER || override_state || customi || clip_mask)
		return
	if(mob_overlay_icon == 'icons/roguetown/clothing/onmob/pants.dmi')
		avali_fit_outerwear(., "pants", female, sleeveindex)

/obj/item/clothing/suit/roguetown/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	. = ..()
	if(!. || isinhands || override_state || customi || clip_mask)
		return
	if(default_layer != SHIRT_LAYER && default_layer != ARMOR_LAYER && default_layer != CLOAK_LAYER)
		return
	if(mob_overlay_icon == 'icons/roguetown/clothing/onmob/shirts.dmi')
		avali_fit_outerwear(., "shirts", female)
	else if(mob_overlay_icon == 'icons/roguetown/clothing/onmob/armor.dmi')
		avali_fit_outerwear(., "armor", female)

/obj/item/storage/belt/rogue/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	. = ..()
	if(!. || isinhands || default_layer != BELT_LAYER || override_state || customi || clip_mask)
		return
	if(mob_overlay_icon == 'icons/roguetown/clothing/onmob/belts.dmi')
		avali_fit_outerwear(., "belts", female)

#undef AVALI_OUTERWEAR_ICON
