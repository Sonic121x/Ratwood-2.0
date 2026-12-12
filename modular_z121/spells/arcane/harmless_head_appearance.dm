// 法术分离不会转移器官。只重绘这颗活头，不向头颅写入宿主的器官或临时改动肢体归属。
/datum/harmless_head_link/proc/refresh_appearance()
	if(!is_active() || !wearer.dna?.species || istype(head, /obj/item/bodypart/head/dullahan))
		return

	var/obj/item/hat = worn_item(SLOT_HEAD)
	var/obj/item/mask = worn_item(SLOT_WEAR_MASK)
	var/hidden = NONE
	for(var/obj/item/equipment in list(hat, mask))
		hidden |= equipment.flags_inv
		if((equipment.flags_inv & HIDE_HEADTOP) && !(equipment.flags_inv & SHOWHORNS))
			hidden |= HIDEHORNS

	// 原生掉落图会给无主的头画上全部发型和缺眼、缺脑标记。保留底图、损伤和真实缺失，
	// 其余面部图层按离体头颅当前的装备重新合成。
	var/list/base = head.get_limb_icon(TRUE)
	if(!length(base))
		return
	var/list/standing = list()
	var/list/face = list()
	for(var/image/part in base)
		if(part.layer == -BODYPARTS_LAYER || part.layer == -DAMAGE_LAYER)
			standing += part
			continue
		if(head.skeletonized)
			continue
		switch(part.icon_state)
			if("debrained")
				if(!wearer.getorganslot(ORGAN_SLOT_BRAIN) && !(hidden & HIDEHAIR))
					standing += part
			if("eyes_missing")
				if(!wearer.getorganslot(ORGAN_SLOT_EYES) && !(hidden & HIDEEYES))
					face += part
			else
				if(head.lip_style && part.icon_state == "lips_[head.lip_style]" && !(hidden & HIDEFACE))
					face += part

	if(!head.skeletonized)
		if(length(head.markings))
			standing += head.get_specific_markings_overlays(head.markings, FALSE, wearer, head.rotted ? SKIN_COLOR_ROT : null)
		if(!(NO_ORGAN_FEATURES in wearer.dna.species.species_traits))
			add_organ_layers(standing, hidden)
		if(!(NO_BODYPART_FEATURES in wearer.dna.species.species_traits))
			add_feature_layers(face, hidden)
		offset_layers(face, OFFSET_FACE, OFFSET_FACE_F)
		standing += face

	if(mask && !(hidden & HIDEMASK))
		var/list/mask_layers = list(mask.build_worn_icon(MASK_LAYER, 'icons/mob/clothing/mask.dmi'))
		offset_layers(mask_layers, OFFSET_FACEMASK, OFFSET_FACEMASK_F)
		standing += mask_layers
	if(hat)
		var/list/hat_layers = list(hat.build_worn_icon(HEAD_LAYER, 'icons/roguetown/clothing/onmob/head.dmi'))
		if(istype(hat, /obj/item/clothing/head))
			var/obj/item/clothing/head/worn_hat = hat
			hat_layers += worn_hat.build_layered_stored_icons(HEAD_LAYER, 'icons/roguetown/clothing/onmob/head.dmi')
		offset_layers(hat_layers, OFFSET_HEAD, OFFSET_HEAD_F)
		standing += hat_layers

	for(var/image/part in standing)
		part.dir = SOUTH
		part.pixel_x += head.px_x
		part.pixel_y += head.px_y
	head.add_overlay(standing)

/datum/harmless_head_link/proc/add_organ_layers(list/standing, hidden)
	var/static/list/covered_by = list(
		ORGAN_SLOT_EYES = HIDEEYES,
		ORGAN_SLOT_EARS = HIDEEARS,
		ORGAN_SLOT_ANTENNAS = HIDEEARS,
		ORGAN_SLOT_HORNS = HIDEHORNS,
		ORGAN_SLOT_FRILLS = HIDEHORNS,
		ORGAN_SLOT_HEAD_FEATURE = HIDEHAIR,
		ORGAN_SLOT_SNOUT = HIDESNOUT,
		ORGAN_SLOT_TUSKS = HIDESNOUT,
	)
	for(var/obj/item/organ/organ as anything in wearer.internal_organs)
		if(organ.zone_checked != BODY_ZONE_HEAD || !organ.is_visible() || (hidden & covered_by[organ.slot]))
			continue
		// 器官仍在身体内，默认绘制会额外套用身体的遮挡（例如摘下面罩前的旧标记）。
		// 两边遮挡不一致时只借用配件的图标和偏移，避免改写宿主的缓存。
		if(organ.accessory_type && (wearer.obscured_flags & covered_by[organ.slot]))
			var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(organ.get_render_accessory_type())
			var/state = accessory?.get_icon_state(organ, head, wearer)
			if(state)
				var/list/parts = accessory.get_overlay(state, organ.accessory_colors)
				accessory.adjust_appearance_list(parts, organ, head, wearer)
				for(var/mutable_appearance/part as anything in parts)
					organ.bodypart_icon(part)
					organ.bodypart_overlays(part)
				standing += parts
			continue
		var/layers = organ.get_bodypart_overlay(head)
		if(layers)
			standing += layers

/datum/harmless_head_link/proc/add_feature_layers(list/face, hidden)
	var/static/list/covered_by = list(
		BODYPART_FEATURE_HAIR = HIDEHAIR,
		BODYPART_FEATURE_FACIAL_HAIR = HIDEFACIALHAIR,
		BODYPART_FEATURE_CREST = HIDEHAIR,
		BODYPART_FEATURE_FACE_DETAIL = HIDEFACE,
		BODYPART_FEATURE_ACCESSORY = HIDEFACE,
	)
	for(var/datum/bodypart_feature/feature as anything in head.bodypart_features)
		if(hidden & covered_by[feature.feature_slot])
			continue
		var/list/layers = feature.get_bodypart_overlay(head)
		if(length(layers))
			face += layers

// 器官仍有宿主，原生绘制已自动偏移。离体的发型、妆容与穿戴物需分别应用种族偏移。
/datum/harmless_head_link/proc/offset_layers(list/layers, male_key, female_key)
	var/list/offset = wearer.dna.species.offset_features[wearer.gender == FEMALE ? female_key : male_key]
	if(!offset)
		return
	for(var/image/part in layers)
		part.pixel_x += offset[1]
		part.pixel_y += offset[2]
