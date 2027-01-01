// What things feel like to a blind mob that touches them. See /datum/component/blind_senses.

/// Describes what this feels like to a blind mob touching it.
/atom/proc/get_touch_description(mob/living/toucher)
	return "我摸到了[building_label_display("name", "[src]")]。"

/// Describes what this item is made of by feel, or returns null if nothing gives it away.
/obj/item/proc/get_touch_material()
	switch(anvilrepair)
		if(/datum/skill/craft/armorsmithing, /datum/skill/craft/blacksmithing, /datum/skill/craft/weaponsmithing)
			return "cold metal"
		if(/datum/skill/craft/engineering)
			return "fitted metal parts"
		if(/datum/skill/craft/carpentry)
			return "smooth wood"
		if(/datum/skill/craft/ceramics)
			return "glazed clay"
	var/lower_name = LOWER_TEXT(get_touch_material_lookup_name(src))
	if(sewrepair)
		if(findtext(lower_name, "leather") || findtext(lower_name, "hide"))
			return "supple leather"
		if(findtext(lower_name, "fur") || findtext(lower_name, "pelt"))
			return "soft fur"
		if(findtext(lower_name, "silk"))
			return "smooth silk"
		if(findtext(lower_name, "wool"))
			return "rough wool"
		if(findtext(lower_name, "linen"))
			return "light linen"
		return "woven cloth"
	if(findtext(lower_name, "glass") || findtext(lower_name, "bottle"))
		return "smooth glass"
	if(findtext(lower_name, "bone"))
		return "dry bone"
	if(findtext(lower_name, "stone"))
		return "cold stone"
	return null

/obj/item/clothing/get_touch_material()
	. = ..()
	if(. != "cold metal")
		return
	switch(armor_class)
		if(ARMOR_CLASS_HEAVY)
			return "heavy metal plates"
		if(ARMOR_CLASS_MEDIUM)
			return "interlocking metal"

/obj/item/get_touch_description(mob/living/toucher)
	var/list/details = list()
	var/material = get_touch_material_display(get_touch_material())
	if(material)
		details += material
	switch(w_class)
		if(WEIGHT_CLASS_TINY)
			details += "小得能藏进掌心"
		if(WEIGHT_CLASS_SMALL)
			details += "拿在手里很轻"
		if(WEIGHT_CLASS_BULKY)
			details += "体积很大"
		if(WEIGHT_CLASS_HUGE, WEIGHT_CLASS_GIGANTIC)
			details += "又大又沉"
	if(sharpness != IS_BLUNT)
		details += "刃口锋利"
	if(reagents?.total_volume)
		details += "里面有液体在晃荡"
	if(!length(details))
		return ..()
	return "我摸了摸[building_label_display("name", "[src]")]：[english_list(details, "没摸出什么来", "，", "，")]。"

/**
 * Feeling a person tells you about the body part the toucher aims at, never their name.
 *
 * Only the outermost layer over that part is felt, with a few extra clues for some parts.
 * Their descriptors decide the rest: build and height through clothing, face shape on a
 * bare face, and skin, scales, fur or feathers wherever they are bare.
 */
/mob/living/carbon/human/get_touch_description(mob/living/toucher)
	var/zone = toucher.zone_selected
	if(!get_bodypart(check_zone(zone)))
		return "我伸手去摸[p_their()][parse_zone(zone)]，却摸了个空。"
	var/list/details = list()
	var/body_flag
	var/bare_text
	switch(zone)
		if(BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND)
			body_flag = HANDS
			bare_text = (STASTR >= 11) ? "手上布满老茧" : "手很柔软"
		if(BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
			body_flag = FEET
			bare_text = "光着脚"
		else
			switch(check_zone(zone))
				if(BODY_ZONE_HEAD)
					body_flag = HEAD
					bare_text = (hairstyle == "Bald") ? "光秃秃的头皮" : "头发"
				if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
					body_flag = ARMS
					bare_text = "手臂裸露着"
				if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
					body_flag = LEGS
					bare_text = "双腿裸露着"
				else
					body_flag = CHEST
					bare_text = "胸膛裸露着"

	var/skin_text = get_touch_skin_text()
	var/obj/item/covering = get_touch_covering(body_flag)
	if(covering)
		details += get_touch_material_display(covering.get_touch_material()) || covering.building_label_display("name", "[covering]")
	else
		details += bare_text
		if(skin_text && body_flag != HEAD)
			details += skin_text

	switch(body_flag)
		if(HEAD)
			if(wear_mask)
				details += "脸上蒙着[get_touch_material_display(wear_mask.get_touch_material()) || "什么东西"]"
			else if(head && (head.flags_inv & HIDEFACE))
				details += "脸被遮住了"
			else
				details += get_touch_face_text()
				if(skin_text)
					details += skin_text
				if(facial_hairstyle && facial_hairstyle != "Shaved")
					details += "留着胡须"
		if(CHEST)
			if(belt)
				details += "系着一条[get_touch_material_display(belt.get_touch_material()) || "不知是什么材料"]做的腰带"
			details += get_touch_build_text()
		if(HANDS)
			if(wear_ring)
				details += "一根手指上戴着戒指"

	return "我摸了摸[p_their()][parse_zone(zone)]：[english_list(details, "没摸出什么来", "，", "，")]。"

/// Returns our descriptor in the given slot, or null if we have none there that can be described.
/mob/living/carbon/human/proc/get_touch_descriptor(descriptor_slot)
	var/descriptor_type = get_descriptor_of_slot(descriptor_slot, mob_descriptors)
	if(!descriptor_type)
		return null
	var/datum/mob_descriptor/descriptor = MOB_DESCRIPTOR(descriptor_type)
	if(!descriptor.can_describe(src))
		return null
	return descriptor

/// Describes our build by touch from our height and body descriptors, falling back on strength without them.
/mob/living/carbon/human/proc/get_touch_build_text()
	var/datum/mob_descriptor/height_descriptor = get_touch_descriptor(MOB_DESCRIPTOR_SLOT_HEIGHT)
	var/datum/mob_descriptor/body_descriptor = get_touch_descriptor(MOB_DESCRIPTOR_SLOT_BODY)
	var/list/build_words = list()
	if(height_descriptor)
		build_words += LOWER_TEXT(height_descriptor.get_description(src))
	if(body_descriptor)
		build_words += LOWER_TEXT(body_descriptor.get_description(src))
	if(length(build_words))
		var/build_text = jointext(build_words, "、")
		return "身形[build_text]"
	if(STASTR >= 14)
		return "身材魁梧有力"
	if(STASTR <= 6)
		return "身材瘦小"
	return "身材普通"

/// Describes the shape of our bare face by touch, or a muzzle for those who have one.
/mob/living/carbon/human/proc/get_touch_face_text()
	var/datum/mob_descriptor/face_descriptor = get_touch_descriptor(MOB_DESCRIPTOR_SLOT_FACE_SHAPE)
	if(!face_descriptor)
		return "面部没有遮挡"
	var/face_shape = LOWER_TEXT(face_descriptor.get_description(src))
	return "[face_shape][face_descriptor.post_string || "的面庞"]"

/// Describes how our skin, scales, fur or feathers feel, or returns null if only its colour sets it apart.
/mob/living/carbon/human/proc/get_touch_skin_text()
	// These only describe how skin looks, which a blind toucher cannot tell.
	var/static/list/visual_only_skin = list(
		/datum/mob_descriptor/skin/normal,
		/datum/mob_descriptor/skin/sunkissed,
		/datum/mob_descriptor/skin/dusky,
		/datum/mob_descriptor/skin/ashen,
	)
	var/datum/mob_descriptor/skin_descriptor = get_touch_descriptor(MOB_DESCRIPTOR_SLOT_SKIN)
	if(!skin_descriptor || (skin_descriptor.type in visual_only_skin))
		return null
	return LOWER_TEXT("[skin_descriptor.get_description(src)][skin_descriptor.post_string]")

/// Returns the outermost thing worn over the given body flag, or null if that part is bare.
/mob/living/carbon/human/proc/get_touch_covering(body_flag)
	// Ordered from the outermost layer inward.
	for(var/obj/item/worn in list(head, wear_mask, cloak, wear_armor, wear_wrists, gloves, wear_shirt, wear_pants, shoes))
		if(worn.body_parts_covered & body_flag)
			return worn
	return null
