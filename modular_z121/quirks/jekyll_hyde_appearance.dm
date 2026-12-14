// 配对记录与会话共用此对象。未确认的字段是草稿，轮换时仍用默认外观。
/datum/z121_hyde_appearance
	var/locked = FALSE
	var/hair_style
	var/beard_style
	var/hair_color = "#d5d3cf"
	var/beard_color = "#d5d3cf"
	var/eye_color = "#821d26"
	var/second_color
	var/voice_description = /datum/mob_descriptor/voice/gravelly
	var/voice_pitch = MIN_VOICE_PITCH
	var/vocal_pitch = 0.7

/datum/z121_hyde_appearance/proc/reset_draft()
	hair_style = initial(hair_style)
	beard_style = initial(beard_style)
	hair_color = initial(hair_color)
	beard_color = initial(beard_color)
	eye_color = initial(eye_color)
	second_color = initial(second_color)
	voice_description = initial(voice_description)
	voice_pitch = initial(voice_pitch)
	vocal_pitch = initial(vocal_pitch)

// 按原身当前种族的创角目录筛选，副人格自己的存档不参与。
/datum/z121_hyde_appearance/proc/styles(mob/living/carbon/human/body, facial)
	var/list/available = list()
	var/category = facial ? /datum/customizer/bodypart_feature/hair/facial : /datum/customizer/bodypart_feature/hair/head
	for(var/customizer_type in body.dna?.species?.customizers)
		if(!ispath(customizer_type, category))
			continue
		var/datum/customizer/customizer = CUSTOMIZER(customizer_type)
		for(var/choice_type in customizer.customizer_choices)
			var/datum/customizer_choice/choice = CUSTOMIZER_CHOICE(choice_type)
			available |= choice.sprite_accessories
	return available

/datum/z121_hyde_appearance/proc/menu(mob/living/carbon/human/body)
	var/list/items = list()
	if(body.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR))
		var/datum/sprite_accessory/hair/hair = hair_style ? SPRITE_ACCESSORY(hair_style) : null
		items["发型 · [hair?.name || "沿用原身"]"] = NAMEOF(src, hair_style)
		items["发色 · [hair_color]"] = NAMEOF(src, hair_color)
	if(body.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR))
		var/datum/sprite_accessory/hair/beard = beard_style ? SPRITE_ACCESSORY(beard_style) : null
		items["胡须 · [beard?.name || "沿用原身"]"] = NAMEOF(src, beard_style)
		items["胡须颜色 · [beard_color]"] = NAMEOF(src, beard_color)
	if(body.getorganslot(ORGAN_SLOT_EYES))
		items["双眼瞳色 · [eye_color]"] = NAMEOF(src, eye_color)
		items["异色瞳 · [second_color || "双眼同色"]"] = NAMEOF(src, second_color)
	var/datum/mob_descriptor/voice/voice = MOB_DESCRIPTOR(voice_description)
	items["嗓音 · [voice.name]"] = NAMEOF(src, voice_description)
	items["表情音调 · [voice_pitch]"] = NAMEOF(src, voice_pitch)
	items["说话音调 · [vocal_pitch]"] = NAMEOF(src, vocal_pitch)
	items["恢复默认"] = "reset"
	items["确认并锁定外观"] = "lock"
	items["暂存并关闭"] = "close"
	return items

/datum/z121_hyde_appearance/proc/style_menu(mob/living/carbon/human/body, facial)
	var/list/items = list("沿用原身" = FALSE)
	var/list/used = list()
	for(var/style in styles(body, facial))
		var/datum/sprite_accessory/hair/accessory = SPRITE_ACCESSORY(style)
		items[avoid_assoc_duplicate_keys(accessory.name, used)] = style
	return items

/datum/z121_hyde_appearance/proc/voice_menu()
	var/list/items = list()
	var/list/used = list()
	var/datum/descriptor_choice/voice/choice = DESCRIPTOR_CHOICE(/datum/descriptor_choice/voice)
	for(var/descriptor in choice.descriptors)
		if(ispath(descriptor, /datum/mob_descriptor/voice/custom))
			continue
		var/datum/mob_descriptor/voice/voice = MOB_DESCRIPTOR(descriptor)
		items[avoid_assoc_duplicate_keys(voice.name, used)] = descriptor
	return items

/datum/z121_hyde_session
	var/datum/appearance_input
	var/appearance_revision = -1

/mob/proc/z121_hyde_customize()
	set name = "塑造另一个我"
	set category = "化身博士"
	if(usr != src)
		return
	var/datum/z121_hyde_session/session = z121_current_hyde()
	if(!session || src != session.guest_seat)
		return
	if(session.profile.locked)
		to_chat(src, span_notice("我的外观已经确定了。"))
		return
	session.offer_appearance()

/datum/z121_hyde_session/proc/cancel_appearance()
	appearance_revision = -1
	if(istype(appearance_input, /datum/tgui_list_input))
		var/datum/tgui_list_input/dialog = appearance_input
		dialog.closed = TRUE
	QDEL_NULL(appearance_input)

/datum/z121_hyde_session/proc/can_customize(client/player, revision)
	return !QDELETED(src) && generation == revision && !guest_active && !QDELETED(profile) && !profile.locked \
		&& player && player.ckey == guest_id && player.mob == guest_seat && guest_seat.z121_current_hyde() == src \
		&& world.time + 1 SECONDS < deadline

/datum/z121_hyde_session/proc/offer_appearance()
	var/client/player = guest_seat?.client
	var/revision = generation
	if(!can_customize(player, revision) || appearance_revision == revision)
		return
	cancel_appearance()
	appearance_revision = revision
	while(can_customize(player, revision))
		var/field = appearance_choice("「[alias]」的外观确认后将锁定。关闭窗口会保留草稿，下次等待时可继续编辑。确认前使用默认外观。", profile.menu(body))
		if(!can_customize(player, revision) || !field || field == "close")
			break
		if(field == "reset")
			profile.reset_draft()
			continue
		if(field == "lock")
			profile.locked = TRUE
			record("副人格确认外观")
			to_chat(guest_seat, span_notice("我记住了自己的模样。下次掌控人形时，这副面貌便会显现。"))
			break
		var/value = edit_appearance_field(field)
		if(!can_customize(player, revision))
			break
		if(isnull(value))
			continue
		// field 仅取自服务端菜单，客户端只提交选项的显示名称。
		profile.vars[field] = value
		if(field == NAMEOF(profile, eye_color))
			profile.second_color = null
	if(appearance_revision == revision)
		cancel_appearance()

// 直接持有窗口，便于交接、断线和变身时立即收起。所有输入都受本轮截止时间限制。
/datum/z121_hyde_session/proc/appearance_choice(prompt, list/options)
	var/datum/tgui_list_input/dialog = new(guest_seat, prompt, "塑造另一个我", options, null, deadline - world.time, GLOB.tgui_always_state)
	appearance_input = dialog
	dialog.ui_interact(guest_seat)
	dialog.wait()
	if(!QDELETED(dialog))
		. = options[dialog.choice]
		QDEL_NULL(appearance_input)

/datum/z121_hyde_session/proc/edit_appearance_field(field)
	switch(field)
		if(NAMEOF(profile, hair_style), NAMEOF(profile, beard_style))
			var/facial = field == NAMEOF(profile, beard_style)
			return appearance_choice(facial ? "选择胡须样式" : "选择发型", profile.style_menu(body, facial))
		if(NAMEOF(profile, voice_description))
			return appearance_choice("选择说话时的嗓音描述", profile.voice_menu())
		if(NAMEOF(profile, voice_pitch), NAMEOF(profile, vocal_pitch))
			var/speaking = field == NAMEOF(profile, vocal_pitch)
			var/datum/bark/bark = GLOB.bark_list[body.vocal_bark_id] || /datum/bark
			var/low = speaking ? initial(bark.minpitch) : MIN_VOICE_PITCH
			var/high = speaking ? initial(bark.maxpitch) : MAX_VOICE_PITCH
			var/datum/tgui_input_number/dialog = new(guest_seat, "音调范围为 [low] 至 [high]，数值越低越低沉。", speaking ? "说话音调" : "表情音调", clamp(profile.vars[field], low, high), high, low, deadline - world.time, FALSE, GLOB.tgui_always_state)
			appearance_input = dialog
			dialog.ui_interact(guest_seat)
			dialog.wait()
			if(!QDELETED(dialog))
				if(isnum(dialog.entry))
					. = clamp(dialog.entry, low, high)
				QDEL_NULL(appearance_input)
		if(NAMEOF(profile, hair_color), NAMEOF(profile, beard_color), NAMEOF(profile, eye_color), NAMEOF(profile, second_color))
			var/prompt = "选择颜色"
			if(field == NAMEOF(profile, eye_color))
				prompt = "选择双眼的颜色。确认后将取消异色瞳。"
			else if(field == NAMEOF(profile, second_color))
				prompt = "选择另一只眼睛的颜色。"
			var/datum/tgui_color_picker/dialog = new(guest_seat, prompt, "塑造另一个我", profile.vars[field] || profile.eye_color, deadline - world.time, TRUE, GLOB.tgui_always_state)
			appearance_input = dialog
			dialog.ui_interact(guest_seat)
			dialog.wait()
			if(!QDELETED(dialog))
				if(dialog.choice)
					. = sanitize_hexcolor(dialog.choice, 6, TRUE)
				QDEL_NULL(appearance_input)
