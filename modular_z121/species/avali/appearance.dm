// 装饰附在同一身体部位，绘制时借用实际器官。抖耳、摇尾和装备遮挡只需一套状态。
/datum/bodypart_feature/avali_decoration
	var/organ_slot
	var/organ_type
	var/depth = 0.1

/datum/bodypart_feature/avali_decoration/ear_pattern
	name = "耳羽纹"
	body_zone = BODY_ZONE_HEAD
	feature_slot = "avali_ear_pattern"
	organ_slot = ORGAN_SLOT_EARS
	organ_type = /obj/item/organ/ears/avali

/datum/bodypart_feature/avali_decoration/earring
	name = "耳饰"
	body_zone = BODY_ZONE_HEAD
	feature_slot = "avali_earring"
	organ_slot = ORGAN_SLOT_EARS
	organ_type = /obj/item/organ/ears/avali
	depth = 0.3

/datum/bodypart_feature/avali_decoration/tail_pattern
	name = "尾羽纹"
	body_zone = BODY_ZONE_CHEST
	feature_slot = "avali_tail_pattern"
	organ_slot = ORGAN_SLOT_TAIL
	organ_type = /obj/item/organ/tail/avali

/datum/bodypart_feature/avali_decoration/tailtip
	name = "尾尖"
	body_zone = BODY_ZONE_CHEST
	feature_slot = "avali_tailtip"
	organ_slot = ORGAN_SLOT_TAIL
	organ_type = /obj/item/organ/tail/avali
	depth = 0.2

/datum/bodypart_feature/avali_decoration/tailband
	name = "尾环"
	body_zone = BODY_ZONE_CHEST
	feature_slot = "avali_tailband"
	organ_slot = ORGAN_SLOT_TAIL
	organ_type = /obj/item/organ/tail/avali
	depth = 0.3

/datum/bodypart_feature/avali_decoration/get_bodypart_overlay(obj/item/bodypart/bodypart)
	var/obj/item/organ/organ = bodypart.owner?.getorganslot(organ_slot)
	if(!istype(organ, organ_type) || !organ.is_visible() || organ.accessory_type != initial(organ.accessory_type))
		return
	var/datum/sprite_accessory/base = SPRITE_ACCESSORY(organ.accessory_type)
	if(!base?.is_visible(organ, bodypart, bodypart.owner))
		return
	var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(accessory_type)
	if(!accessory)
		return
	var/organ_state = base.get_icon_state(organ, bodypart, bodypart.owner)
	var/animation = copytext(organ_state, length(base.icon_state) + 1)
	var/list/parts = accessory.get_overlay("[accessory.icon_state][animation]", accessory_colors)
	for(var/mutable_appearance/part as anything in parts)
		part.layer += depth
	return parts

// 回调绑定抖动开始时的耳朵，期间移除器官不会把状态写给另一对耳朵。
/datum/species/avali/perform_flick_ears(mob/living/carbon/human/H)
	var/obj/item/organ/ears/ears = H?.getorganslot(ORGAN_SLOT_EARS)
	if(!ears || !ears.can_flick || ears.is_flicking)
		return
	ears.is_flicking = TRUE
	ears.set_render_dirty()
	addtimer(CALLBACK(ears, TYPE_PROC_REF(/obj/item/organ/ears, finish_avali_flick)), 0.5 SECONDS)

/obj/item/organ/ears/proc/finish_avali_flick()
	is_flicking = FALSE
	set_render_dirty()

// 四片覆羽与前后双色是两组不同的原版遮罩。第 5 层是两者共用的翼尖。
/datum/sprite_accessory/avali_wing
	abstract_type = /datum/sprite_accessory/avali_wing
	icon = 'modular_z121/species/avali/icons/wings.dmi'
	icon_state = "wing_l_folded"
	relevant_layers = list(BODY_FRONT_LAYER)
	var/list/feather_layers

/datum/sprite_accessory/avali_wing/bicolor
	name = "双色翼羽"
	color_keys = 2
	color_key_names = list("正面", "背面")
	feather_layers = list(6, 7)

/datum/sprite_accessory/avali_wing/bicolor/tipped
	name = "双色翼羽与翼尖"
	color_keys = 3
	color_key_names = list("正面", "背面", "翼尖")
	feather_layers = list(6, 7, 5)

/datum/sprite_accessory/avali_wing/layered
	name = "多层翼羽"
	color_keys = 4
	color_key_names = list("内羽", "内侧覆羽", "外侧覆羽", "外羽")
	color_key_defaults = list(KEY_MUT_COLOR_ONE, KEY_MUT_COLOR_TWO, KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO)
	feather_layers = list(1, 2, 3, 4)

/datum/sprite_accessory/avali_wing/layered/tipped
	name = "多层翼羽与翼尖"
	color_keys = 5
	color_key_names = list("内羽", "内侧覆羽", "外侧覆羽", "外羽", "翼尖")
	color_key_defaults = list(KEY_MUT_COLOR_ONE, KEY_MUT_COLOR_TWO, KEY_MUT_COLOR_THREE, KEY_MUT_COLOR_TWO, KEY_MUT_COLOR_THREE)
	feather_layers = list(1, 2, 3, 4, 5)

/datum/sprite_accessory/avali_wing/generate_icon_state(overlay_icon_state, color_list, passed_layer, suffix)
	var/icon/combined
	for(var/i in 1 to length(feather_layers))
		var/icon/feather = icon(icon, "[overlay_icon_state]_[suffix]_[feather_layers[i]]")
		feather.Blend(color_list[i], ICON_MULTIPLY)
		if(combined)
			combined.Blend(feather, ICON_OVERLAY)
		else
			combined = feather
	// 与通用配件的图标生成流程一致，在加入图标缓存前读取合成结果。
	combined.GetPixel(1, 1)
	return combined

/datum/bodypart_feature/avali_wing
	name = "翼手"
	feature_slot = "avali_wing"
	accessory_type = /datum/sprite_accessory/avali_wing/bicolor/tipped
	accessory_colors = "#D6E2EB#FFF6E0#56B9DF"
	var/side

/datum/bodypart_feature/avali_wing/left
	body_zone = BODY_ZONE_L_ARM
	side = "l"

/datum/bodypart_feature/avali_wing/right
	body_zone = BODY_ZONE_R_ARM
	side = "r"

/datum/bodypart_feature/avali_wing/get_bodypart_overlay(obj/item/bodypart/bodypart)
	var/datum/species/avali/species = bodypart.owner?.dna?.species
	if(!istype(species) || !species.can_show_avali_wing(bodypart))
		return
	var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(accessory_type)
	var/list/parts = accessory.get_overlay("wing_[side]_[species.avali_wing_pose()]", accessory_colors)
	for(var/mutable_appearance/part as anything in parts)
		// 翼手在手背上方，手部羽纹、手套与袖片之下。
		part.layer = -HANDS_PART_LAYER + 0.1
	return parts

/datum/species/avali
	var/avali_wings_open = FALSE
	var/avali_boot_legs = FALSE
	var/avali_arm_sleeves_hidden = FALSE
	var/avali_shoe_sleeves_hidden = FALSE
	var/avali_pose
	var/avali_fold_timer
	var/list/avali_wing_styles

/datum/species/avali/proc/setup_avali_appearance(mob/living/carbon/human/H)
	avali_wing_styles = list()
	for(var/zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM))
		var/obj/item/bodypart/arm = H.get_bodypart(zone)
		if(!arm)
			continue
		for(var/datum/bodypart_feature/avali_wing/wing in arm.bodypart_features)
			avali_wing_styles[zone] = wing
			break
	if(!(/mob/living/carbon/human/proc/avali_toggle_wings in H.verbs))
		add_verb(H, /mob/living/carbon/human/proc/avali_toggle_wings)

/datum/species/avali/proc/clear_avali_appearance(mob/living/carbon/human/H)
	remove_verb(H, /mob/living/carbon/human/proc/avali_toggle_wings)
	if(avali_fold_timer)
		deltimer(avali_fold_timer)
		avali_fold_timer = null
	avali_pose = null
	avali_wings_open = FALSE
	avali_wing_styles = null
	stop_wagging_tail(H)
	// 非捏人途径的变身不会替换 DNA 斑纹。只清除本种族专属的条目。
	for(var/zone in H.dna.body_markings)
		var/list/markings = H.dna.body_markings[zone]
		for(var/key in markings)
			if(istype(GLOB.body_markings[key], /datum/body_marking/avali))
				markings -= key

/mob/living/carbon/human/regenerate_limb(limb_zone, noheal)
	. = ..()
	var/datum/species/avali/species = dna?.species
	if(!. || !istype(species) || !(limb_zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)))
		return
	var/datum/bodypart_feature/avali_wing/style = species.avali_wing_styles?[limb_zone]
	var/datum/bodypart_feature/avali_wing/wing
	if(limb_zone == BODY_ZONE_L_ARM)
		wing = new /datum/bodypart_feature/avali_wing/left
	else
		wing = new /datum/bodypart_feature/avali_wing/right
	if(style)
		wing.set_accessory_type(style.accessory_type, style.accessory_colors, src)
	add_bodypart_feature(wing)

/mob/living/carbon/human/proc/avali_toggle_wings()
	set name = "展开或收拢翼手"
	set category = "Emotes"
	if(istype(dna?.species, /datum/species/avali))
		emote("wing", intentional = TRUE)

/datum/species/avali/proc/can_show_avali_wing(obj/item/bodypart/arm)
	return arm && arm.is_organic_limb() && !arm.skeletonized && !arm.aux_hidden && !arm.is_prosthetic && arm.species_id == limbs_id

/datum/species/avali/can_toggle_wings(mob/living/carbon/human/H)
	if(!H || H.dna?.species != src || H.incapacitated() || avali_pose)
		return FALSE
	return can_show_avali_wing(H.get_bodypart(BODY_ZONE_L_ARM)) || can_show_avali_wing(H.get_bodypart(BODY_ZONE_R_ARM))

/datum/species/avali/are_wings_open(mob/living/carbon/human/H)
	return avali_wings_open

/datum/species/avali/toggle_wings(mob/living/carbon/human/H)
	if(!can_toggle_wings(H))
		return avali_wings_open
	avali_wings_open = !avali_wings_open
	if(avali_fold_timer)
		deltimer(avali_fold_timer)
		avali_fold_timer = null
	if(!avali_wings_open)
		avali_fold_timer = addtimer(CALLBACK(src, PROC_REF(finish_avali_fold), H), 0.3 SECONDS, TIMER_STOPPABLE)
	refresh_avali_wings(H)
	return avali_wings_open

/datum/species/avali/proc/finish_avali_fold(mob/living/carbon/human/H)
	avali_fold_timer = null
	refresh_avali_wings(H)

/datum/species/avali/proc/refresh_avali_wings(mob/living/carbon/human/H)
	if(QDELETED(H) || H.dna?.species != src)
		return
	var/obj/item/bodypart/left_arm = H.get_bodypart(BODY_ZONE_L_ARM)
	var/obj/item/bodypart/right_arm = H.get_bodypart(BODY_ZONE_R_ARM)
	left_arm?.set_render_dirty()
	right_arm?.set_render_dirty()

// 专属穿戴图和窄版袖片沿用原物品的血迹图，但按实际穿戴轮廓裁切。
/obj/item/proc/avali_blood_overlay(worn_file, state, worn_layer)
	var/static/list/blood_icons = list()
	var/key = "[worn_file]|[state]|[bloody_icon]|[bloody_icon_state]"
	if(!blood_icons[key])
		var/icon/mask = icon(worn_file, state)
		mask.Blend("#fff", ICON_ADD)
		mask.Blend(icon(bloody_icon, bloody_icon_state), ICON_MULTIPLY)
		blood_icons[key] = fcopy_rsc(mask)
	var/mutable_appearance/blood = mutable_appearance(blood_icons[key], layer = worn_layer)
	blood.name = BLOOD_OVERLAY_NAME
	return blood

// 换鞋时同时刷新双腿的姿态和爪色，包括从封闭鞋靴换到踝饰的情况。
/mob/living/carbon/human/update_inv_shoes()
	. = ..()
	var/datum/species/avali/species = dna?.species
	if(!istype(species))
		return
	var/boot_legs = avali_uses_boot_legs()
	if(species.avali_boot_legs == boot_legs)
		return
	species.avali_boot_legs = boot_legs
	var/obj/item/bodypart/left_leg = get_bodypart(BODY_ZONE_L_LEG)
	var/obj/item/bodypart/right_leg = get_bodypart(BODY_ZONE_R_LEG)
	left_leg?.set_render_dirty()
	right_leg?.set_render_dirty()
	avali_refresh_fitted_clothing()

// 接回和再生四肢只保证身体重绘，装备仍可能保留断肢时的单侧图。
// 衣甲的遮挡改变时也要重绘下层袖片。沿用原版队列合并同一批的装备更新。
/mob/living/carbon/update_body_parts(redraw = FALSE)
	var/full_redraw = redraw || (pending_icon_updates & PENDING_UPDATE_BODY_REDRAW)
	. = ..()
	var/datum/species/avali/species = dna?.species
	var/mob/living/carbon/human/H = src
	if(!istype(species) || !istype(H))
		return
	var/arms_hidden = H.should_hide_sleeves_for_layer(WRISTSLEEVE_LAYER)
	var/shoes_hidden = H.should_hide_sleeves_for_layer(SHOESLEEVE_LAYER)
	if(full_redraw || species.avali_arm_sleeves_hidden != arms_hidden)
		species.avali_arm_sleeves_hidden = arms_hidden
		if(H.wear_wrists)
			H.update_inv_wrists()
		else if(H.gloves)
			H.update_inv_gloves()
	if(full_redraw || species.avali_shoe_sleeves_hidden != shoes_hidden)
		species.avali_shoe_sleeves_hidden = shoes_hidden
		if(H.shoes)
			H.update_inv_shoes()
	if(full_redraw)
		H.avali_refresh_fitted_clothing()

// 裤管、甲片和长袍的补片跟随腿型及肢体变化。
/mob/living/carbon/human/proc/avali_refresh_fitted_clothing()
	if(wear_pants)
		update_inv_pants()
	if(wear_armor)
		update_inv_armor()
	if(wear_shirt)
		update_inv_shirt()
	if(istype(cloak, /obj/item/clothing/suit/roguetown/shirt/robe))
		update_inv_cloak()

/mob/living/carbon/human/render_bodypart(obj/item/bodypart/BP)
	. = ..()
	if(!(BP.body_part & LEGS) || !istype(dna?.species, /datum/species/avali) || !avali_uses_boot_legs())
		return
	if(BP.species_id != dna.species.limbs_id || !(BP.species_icon == dna.species.limbs_icon_m || BP.species_icon == dna.species.limbs_icon_f))
		return
	if(BP.use_digitigrade || !length(.))
		return
	// get_limb_icon() 先放腿部本体，再放前景腿部。后面的羽纹、伤痕和装饰保持原状态。
	var/image/leg = .[1]
	if(leg.icon != BP.species_icon || !icon_exists(leg.icon, "[leg.icon_state]_boot"))
		return
	leg.icon_state = "[leg.icon_state]_boot"
	if(BP.aux_zone && !BP.aux_hidden && length(.) >= 2)
		var/image/foreground = .[2]
		if(foreground.icon == BP.species_icon && icon_exists(foreground.icon, "[foreground.icon_state]_boot"))
			foreground.icon_state = "[foreground.icon_state]_boot"

/datum/species/avali/proc/avali_wing_pose()
	if(avali_pose)
		return avali_pose
	if(avali_fold_timer)
		return "close"
	return avali_wings_open ? "open" : "folded"

/datum/species/avali/proc/set_avali_pose(mob/living/carbon/human/H, pose)
	if(QDELETED(H) || H.dna?.species != src || (pose && pose != "stasis" && pose != "glide"))
		return
	if(avali_fold_timer)
		deltimer(avali_fold_timer)
		avali_fold_timer = null
	avali_pose = pose
	refresh_avali_wings(H)
