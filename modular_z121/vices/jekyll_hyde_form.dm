#define Z121_HYDE_SCALE 1.10
#define Z121_HYDE_SHIFT ((Z121_HYDE_SCALE - 1) * 16)
#define Z121_HYDE_HAIR "#D5D3CF"
#define Z121_HYDE_EYES "#821D26"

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
	var/list/hair_colors = list()
	var/datum/weakref/eyes_ref
	var/old_eye_color
	var/old_second_color
	var/old_voice_pitch
	var/old_vocal_pitch
	var/old_voice_description

/datum/z121_hyde_form/New(mob/living/carbon/human/body, alias)
	..()
	if(!ishuman(body) || QDELETED(body) || body.z121_active_hyde_form)
		return
	holder = body
	if(!length(alias) || alias == body.real_name)
		alias = body.real_name == "海德" ? "海德先生" : "海德"
	src.alias = alias
	holder.z121_active_hyde_form = src
	holder.name = holder.get_visible_name()
	apply_stats()
	apply_colors()
	apply_voice()
	holder.transform = holder.transform.Scale(Z121_HYDE_SCALE, Z121_HYDE_SCALE)
	holder.transform = holder.transform.Translate(0, Z121_HYDE_SHIFT)
	holder.update_transform()
	holder.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	playsound(holder, 'sound/body/shapeshift-start.ogg', 60, FALSE)
	var/datum/bodypart_feature/hair/hair = holder.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR)
	var/details = ""
	if(hair?.accessory_type && hair.accessory_type != /datum/sprite_accessory/hair/head/bald && is_human_part_visible(holder, HIDEHAIR))
		details += "发丝逐渐褪成灰白。"
	if(eyes_visible())
		details += "双眼泛起暗红的光泽。"
	holder.visible_message(span_warning("伴着一阵骨节的脆响，眼前之人的身躯骤然拔高。[details]"))

/datum/z121_hyde_form/proc/eyes_visible()
	return eyes_ref?.resolve() && holder.get_face_name("") && is_human_part_visible(holder, HIDEEYES)

/datum/z121_hyde_form/Destroy()
	if(!QDELETED(holder) && holder.z121_active_hyde_form == src)
		var/show_eyes = eyes_visible()
		holder.z121_active_hyde_form = null
		holder.name = holder.get_visible_name()
		restore_stats()
		restore_colors()
		restore_voice()
		holder.transform = holder.transform.Translate(0, -Z121_HYDE_SHIFT)
		holder.transform = holder.transform.Scale(1 / Z121_HYDE_SCALE, 1 / Z121_HYDE_SCALE)
		holder.update_transform()
		holder.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
		if(holder.stat != DEAD && get_turf(holder))
			playsound(holder, 'sound/body/shapeshift-end.ogg', 60, FALSE)
			holder.visible_message(span_notice("那副高大的身躯逐渐收缩[show_eyes ? "，眼中的暗红也随之消退" : ""]。"))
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

/datum/z121_hyde_form/proc/apply_colors()
	// 仅临时覆盖颜色，不替换发型、渐变样式或器官。
	for(var/slot in list(BODYPART_FEATURE_HAIR, BODYPART_FEATURE_FACIAL_HAIR))
		var/datum/bodypart_feature/hair/feature = holder.get_bodypart_feature_of_slot(slot)
		if(!feature)
			continue
		var/list/saved = list()
		for(var/field in list(NAMEOF(feature, hair_color), NAMEOF(feature, accessory_colors), NAMEOF(feature, natural_color), NAMEOF(feature, hair_dye_color)))
			saved[field] = feature.vars[field]
			feature.vars[field] = Z121_HYDE_HAIR
		hair_colors[WEAKREF(feature)] = saved
	holder.get_bodypart(BODY_ZONE_HEAD)?.set_render_dirty()
	var/obj/item/organ/eyes/eyes = holder.getorganslot(ORGAN_SLOT_EYES)
	if(!eyes)
		return
	eyes_ref = WEAKREF(eyes)
	old_eye_color = eyes.eye_color
	old_second_color = eyes.second_color
	// set_eye_color 传入第二色会自动开启异色瞳，这里保持原来的异色标记。
	eyes.eye_color = Z121_HYDE_EYES
	eyes.second_color = Z121_HYDE_EYES
	eyes.update_accessory_colors()
	eyes.set_render_dirty()
	RegisterSignal(holder, COMSIG_MOB_ORGAN_REMOVED, PROC_REF(on_organ_removed))

/datum/z121_hyde_form/proc/on_organ_removed(mob/living/carbon/source, obj/item/organ/organ)
	SIGNAL_HANDLER
	if(organ == eyes_ref?.resolve())
		restore_eyes()

/datum/z121_hyde_form/proc/restore_eyes()
	UnregisterSignal(holder, COMSIG_MOB_ORGAN_REMOVED)
	var/obj/item/organ/eyes/eyes = eyes_ref?.resolve()
	eyes_ref = null
	if(!eyes || eyes.owner != holder)
		return
	if(eyes.eye_color == Z121_HYDE_EYES)
		eyes.eye_color = old_eye_color
	if(eyes.second_color == Z121_HYDE_EYES)
		eyes.second_color = old_second_color
	eyes.update_accessory_colors()
	eyes.set_render_dirty()

/datum/z121_hyde_form/proc/restore_colors()
	for(var/datum/weakref/feature_ref as anything in hair_colors)
		var/datum/bodypart_feature/hair/feature = feature_ref.resolve()
		if(!feature)
			continue
		var/list/saved = hair_colors[feature_ref]
		for(var/field in saved)
			if(feature.vars[field] == Z121_HYDE_HAIR)
				feature.vars[field] = saved[field]
	holder.get_bodypart(BODY_ZONE_HEAD)?.set_render_dirty()
	if(eyes_ref)
		restore_eyes()

// 表情音效与说话音效各有音调，蒙面后的声音描述也跟随人格。
/datum/z121_hyde_form/proc/apply_voice()
	old_voice_pitch = holder.voice_pitch
	old_vocal_pitch = holder.vocal_pitch
	holder.voice_pitch = min(old_voice_pitch, MIN_VOICE_PITCH)
	holder.vocal_pitch = min(old_vocal_pitch, 0.7)
	old_voice_description = holder.get_descriptor_of_slot(MOB_DESCRIPTOR_SLOT_VOICE, holder.mob_descriptors)
	if(old_voice_description)
		holder.remove_mob_descriptor(old_voice_description)
	holder.add_mob_descriptor(/datum/mob_descriptor/voice/gravelly)

/datum/z121_hyde_form/proc/restore_voice()
	if(holder.voice_pitch == min(old_voice_pitch, MIN_VOICE_PITCH))
		holder.voice_pitch = old_voice_pitch
	if(holder.vocal_pitch == min(old_vocal_pitch, 0.7))
		holder.vocal_pitch = old_vocal_pitch
	if(holder.get_descriptor_of_slot(MOB_DESCRIPTOR_SLOT_VOICE, holder.mob_descriptors) == /datum/mob_descriptor/voice/gravelly)
		holder.remove_mob_descriptor(/datum/mob_descriptor/voice/gravelly)
		if(old_voice_description)
			holder.add_mob_descriptor(old_voice_description)

#undef Z121_HYDE_SCALE
#undef Z121_HYDE_SHIFT
#undef Z121_HYDE_HAIR
#undef Z121_HYDE_EYES
