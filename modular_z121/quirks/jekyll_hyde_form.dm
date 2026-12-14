#define Z121_HYDE_SCALE 1.10
#define Z121_HYDE_SHIFT ((Z121_HYDE_SCALE - 1) * 16)

/mob/living/carbon/human
	var/datum/z121_hyde_form/z121_active_hyde_form

/mob/living/carbon/human/proc/z121_persona_name()
	return z121_active_hyde_form?.alias || real_name

// 沿用遮脸、毁容等判定。化名与真名不同，普通检视就不会把本名写进熟人名单。
/mob/living/carbon/human/get_face_name(if_no_face = "Unknown")
	. = ..()
	if(z121_active_hyde_form && . && . == real_name)
		return z121_persona_name()

// 每次接管只保存这一次改变的字段，切回时保留期间获得的其他效果。
/datum/z121_hyde_form
	var/mob/living/carbon/human/holder
	var/alias
	var/list/stat_changes = list()
	var/datum/z121_hyde_appearance/profile
	var/silent = FALSE
	var/hair_style
	var/beard_style
	var/eye_colors
	var/old_voice_pitch
	var/old_vocal_pitch
	var/old_voice_description
	var/applied_vocal_pitch

/datum/z121_hyde_form/New(mob/living/carbon/human/body, alias, datum/z121_hyde_appearance/profile, silent = FALSE)
	..()
	if(!ishuman(body) || QDELETED(body) || body.z121_active_hyde_form)
		return
	holder = body
	if(!length(alias) || alias == body.real_name)
		alias = body.real_name == "海德" ? "海德先生" : "海德"
	src.alias = alias
	src.silent = silent
	if(profile?.locked)
		src.profile = profile
	else
		src.profile = new
	holder.z121_active_hyde_form = src
	holder.name = holder.get_visible_name()
	apply_stats()
	prepare_appearance()
	apply_voice()
	holder.transform = holder.transform.Scale(Z121_HYDE_SCALE, Z121_HYDE_SCALE)
	holder.transform = holder.transform.Translate(0, Z121_HYDE_SHIFT)
	holder.update_transform()
	holder.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	if(!silent)
		playsound(holder, 'sound/body/shapeshift-start.ogg', 60, FALSE)
		holder.visible_message(span_warning("伴着一阵骨节的脆响，眼前之人的身躯骤然拔高。[visible_changes()]"))

/datum/z121_hyde_form/Destroy()
	if(!QDELETED(holder) && holder.z121_active_hyde_form == src)
		var/announce = !silent && holder.stat != DEAD && get_turf(holder)
		var/details = announce ? visible_changes() : ""
		holder.z121_active_hyde_form = null
		holder.name = holder.get_visible_name()
		restore_stats()
		holder.get_bodypart(BODY_ZONE_HEAD)?.set_render_dirty()
		restore_voice()
		holder.transform = holder.transform.Translate(0, -Z121_HYDE_SHIFT)
		holder.transform = holder.transform.Scale(1 / Z121_HYDE_SCALE, 1 / Z121_HYDE_SCALE)
		holder.update_transform()
		holder.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
		if(announce)
			playsound(holder, 'sound/body/shapeshift-end.ogg', 60, FALSE)
			holder.visible_message(span_notice("那副高大的身躯逐渐收缩。[details]"))
	profile = null
	holder = null
	return ..()

/datum/z121_hyde_form/proc/stat_source(stat_key)
	return "z121_hyde_[REF(src)]_[stat_key]"

/datum/z121_hyde_form/proc/apply_stats()
	var/list/modifiers = list(STATKEY_STR = 2, STATKEY_WIL = 2, STATKEY_INT = -2, STATKEY_PER = -2)
	for(var/stat_key in modifiers)
		var/before = z121_stat_total(holder, stat_key)
		holder.change_stat(stat_key, modifiers[stat_key], stat_source(stat_key))
		stat_changes[stat_key] = z121_stat_total(holder, stat_key) - before

/datum/z121_hyde_form/proc/restore_stats()
	for(var/stat_key in stat_changes)
		var/index = stat_source(stat_key)
		if(holder.statindex[index])
			z121_stat_delta(holder, stat_key, -stat_changes[stat_key])
			holder.statindex -= index

// 理发和染色会替换整个部位特征。只替换绘制用的样式和颜色，让真实部位继续承接这些变化。
/datum/z121_hyde_form/proc/prepare_appearance()
	if(profile.hair_style && (profile.hair_style in profile.styles(holder, FALSE)))
		hair_style = profile.hair_style
	if(profile.beard_style && (profile.beard_style in profile.styles(holder, TRUE)))
		beard_style = profile.beard_style
	eye_colors = color_list_to_string(list(profile.eye_color, profile.second_color || profile.eye_color))
	holder.get_bodypart(BODY_ZONE_HEAD)?.set_render_dirty()

/datum/bodypart_feature/hair/get_bodypart_overlay(obj/item/bodypart/bodypart)
	var/mob/living/carbon/human/human = bodypart?.owner
	if(!istype(human) || !human.z121_active_hyde_form || !(feature_slot in list(BODYPART_FEATURE_HAIR, BODYPART_FEATURE_FACIAL_HAIR)))
		return ..()
	var/datum/z121_hyde_form/form = human.z121_active_hyde_form
	var/facial = feature_slot == BODYPART_FEATURE_FACIAL_HAIR
	var/style = facial ? form.beard_style : form.hair_style
	var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(style || accessory_type)
	return accessory?.get_appearance(null, bodypart, facial ? form.profile.beard_color : form.profile.hair_color)

/obj/item/organ/eyes/get_bodypart_overlay(obj/item/bodypart/bodypart)
	var/mob/living/carbon/human/human = owner
	if(!istype(human) || !human.z121_active_hyde_form || bodypart?.owner != human || !accessory_type)
		return ..()
	var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(get_render_accessory_type())
	return accessory?.get_appearance(src, bodypart, human.z121_active_hyde_form.eye_colors)

/datum/z121_hyde_form/proc/hair_change(slot, style, color)
	var/datum/bodypart_feature/hair/feature = holder.get_bodypart_feature_of_slot(slot)
	if(!feature)
		return
	var/datum/sprite_accessory/before = SPRITE_ACCESSORY(feature.accessory_type)
	var/datum/sprite_accessory/after = SPRITE_ACCESSORY(style || feature.accessory_type)
	if(!before?.icon_state && !after?.icon_state)
		return
	var/facial = slot == BODYPART_FEATURE_FACIAL_HAIR
	if(before?.icon != after?.icon || before?.icon_state != after?.icon_state)
		return facial ? "下颌的胡须变了模样" : "头发在转眼间换了模样"
	if(!cmptext(feature.accessory_colors, color) \
		|| (feature.natural_gradient && feature.natural_gradient != /datum/hair_gradient/none && !cmptext(feature.natural_color, color)) \
		|| (feature.hair_dye_gradient && feature.hair_dye_gradient != /datum/hair_gradient/none && !cmptext(feature.hair_dye_color, color)))
		return facial ? "胡须渐渐变色" : "发丝从根部开始变色"

/datum/z121_hyde_form/proc/visible_changes()
	var/obj/item/bodypart/head/head = holder.get_bodypart(BODY_ZONE_HEAD)
	if(!head || head.skeletonized)
		return ""
	var/list/changes = list()
	if(!(NO_BODYPART_FEATURES in holder.dna.species.species_traits))
		if(is_human_part_visible(holder, HIDEHAIR))
			var/hair = hair_change(BODYPART_FEATURE_HAIR, hair_style, profile.hair_color)
			if(hair)
				changes += hair
		if(is_human_part_visible(holder, HIDEFACIALHAIR))
			var/beard = hair_change(BODYPART_FEATURE_FACIAL_HAIR, beard_style, profile.beard_color)
			if(beard)
				changes += beard
	var/obj/item/organ/eyes/eyes = holder.getorganslot(ORGAN_SLOT_EYES)
	if(eyes?.accessory_type && eyes.is_visible() && !(NO_ORGAN_FEATURES in holder.dna.species.species_traits) && holder.get_face_name("") && is_human_part_visible(holder, HIDEEYES) && !cmptext(eyes.accessory_colors, eye_colors))
		changes += "瞳色也随之改变"
	return length(changes) ? "[changes.Join("，")]。" : ""

// 表情音效与说话音效各有音调，蒙面后的声音描述也跟随人格。
/datum/z121_hyde_form/proc/apply_voice()
	old_voice_pitch = holder.voice_pitch
	old_vocal_pitch = holder.vocal_pitch
	var/datum/bark/bark = GLOB.bark_list[holder.vocal_bark_id] || /datum/bark
	applied_vocal_pitch = clamp(profile.vocal_pitch, initial(bark.minpitch), initial(bark.maxpitch))
	holder.voice_pitch = profile.voice_pitch
	holder.vocal_pitch = applied_vocal_pitch
	old_voice_description = holder.get_descriptor_of_slot(MOB_DESCRIPTOR_SLOT_VOICE, holder.mob_descriptors)
	if(old_voice_description)
		holder.remove_mob_descriptor(old_voice_description)
	holder.add_mob_descriptor(profile.voice_description)

/datum/z121_hyde_form/proc/restore_voice()
	if(holder.voice_pitch == profile.voice_pitch)
		holder.voice_pitch = old_voice_pitch
	if(holder.vocal_pitch == applied_vocal_pitch)
		holder.vocal_pitch = old_vocal_pitch
	if(holder.get_descriptor_of_slot(MOB_DESCRIPTOR_SLOT_VOICE, holder.mob_descriptors) == profile.voice_description)
		holder.remove_mob_descriptor(profile.voice_description)
		if(old_voice_description)
			holder.add_mob_descriptor(old_voice_description)

#undef Z121_HYDE_SCALE
#undef Z121_HYDE_SHIFT
