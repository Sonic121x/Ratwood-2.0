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

/datum/z121_hyde_session
	var/datum/z121_hyde_editor/appearance_input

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
	QDEL_NULL(appearance_input)

/datum/z121_hyde_session/proc/can_customize(client/player, revision)
	return !QDELETED(src) && generation == revision && !guest_active && !QDELETED(profile) && !profile.locked \
		&& player && player.ckey == guest_id && player.mob == guest_seat && guest_seat?.client == player \
		&& guest_seat.z121_current_hyde() == src && world.time + 1 SECONDS < deadline

/datum/z121_hyde_session/proc/offer_appearance()
	var/client/player = guest_seat?.client
	if(!can_customize(player, generation))
		return
	if(!appearance_input)
		appearance_input = new(src, player)
	appearance_input.ui_interact(guest_seat)

// 窗口只属于本轮等待席上的连接。目录下标仅在本窗口内有效，不接收客户端提交的类型路径。
/datum/z121_hyde_editor
	var/datum/z121_hyde_session/session
	var/client/reader
	var/revision
	var/last_request = 0
	var/error
	var/list/catalog
	var/list/hair_styles
	var/list/beard_styles
	var/list/voices = list()
	var/has_eyes
	var/species_type
	var/datum/bark/bark

/datum/z121_hyde_editor/New(datum/z121_hyde_session/pair, client/player)
	..()
	reader = player
	session = pair
	revision = pair.generation
	catalog = build_catalog()

/datum/z121_hyde_editor/Destroy()
	if(session?.appearance_input == src)
		session.appearance_input = null
	SStgui.close_uis(src)
	reader = null
	session = null
	return ..()

/datum/z121_hyde_editor/proc/can_use(mob/user)
	return !QDELETED(src) && session?.appearance_input == src && user == session.guest_seat && session.can_customize(reader, revision)

/datum/z121_hyde_editor/ui_state(mob/user)
	return GLOB.tgui_always_state

/datum/z121_hyde_editor/ui_status(mob/user, datum/ui_state/state)
	return can_use(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_hyde_editor/ui_interact(mob/user, datum/tgui/ui)
	if(!can_use(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(ui || QDELETED(src))
		return
	ui = new(user, src, "HydeAppearance", "化身博士 · 塑造另一个我")
	ui.close_on_mob_transfer = TRUE
	ui.set_autoupdate(FALSE)
	if(!ui.open("无法打开外观面板，请先关闭其他窗口。"))
		if(!QDELETED(ui))
			ui.close()
		if(!QDELETED(src))
			qdel(src)

/datum/z121_hyde_editor/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/datum/z121_hyde_editor/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	return list("editor" = REF(src), "revision" = revision, "catalog" = catalog)

/datum/z121_hyde_editor/proc/style_names(list/styles)
	if(isnull(styles))
		return null
	var/list/names = list("沿用原身")
	var/list/used = list()
	for(var/style in styles.Copy())
		var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(style)
		if(!accessory?.name)
			styles -= style
			continue
		names += avoid_assoc_duplicate_keys(accessory.name, used)
	return names

/datum/z121_hyde_editor/proc/build_catalog()
	var/mob/living/carbon/human/body = session.body
	species_type = body.dna?.species?.type
	if(body.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR))
		hair_styles = session.profile.styles(body, FALSE)
	if(body.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR))
		beard_styles = session.profile.styles(body, TRUE)
	has_eyes = !!body.getorganslot(ORGAN_SLOT_EYES)
	bark = GLOB.bark_list[body.vocal_bark_id] || /datum/bark
	var/list/voice_names = list()
	var/list/used = list()
	var/datum/descriptor_choice/voice/choice = DESCRIPTOR_CHOICE(/datum/descriptor_choice/voice)
	for(var/descriptor in choice.descriptors)
		if(ispath(descriptor, /datum/mob_descriptor/voice/custom))
			continue
		var/datum/mob_descriptor/voice/voice = MOB_DESCRIPTOR(descriptor)
		voices += descriptor
		voice_names += avoid_assoc_duplicate_keys(voice.name, used)
	return list(
		"alias" = session.alias,
		"hair" = style_names(hair_styles),
		"beard" = style_names(beard_styles),
		"eyes" = has_eyes,
		"voices" = voice_names,
		"voicePitch" = list(MIN_VOICE_PITCH, MAX_VOICE_PITCH),
		"vocalPitch" = list(initial(bark.minpitch), initial(bark.maxpitch)),
		"hairColors" = HAIR_COLOR_LIST,
		"eyeColors" = EYE_COLOR_LIST,
	)

// 只取所选样式的原始灰度图。拖动色盘时由浏览器逐像素乘色，不创建预览身体。
/datum/z121_hyde_editor/proc/thumbnail(slot, style)
	if(!style)
		var/datum/bodypart_feature/hair/feature = session.body.get_bodypart_feature_of_slot(slot)
		style = feature?.accessory_type
	if(!style)
		return ""
	var/static/list/cache = list()
	if(isnull(cache[style]))
		var/datum/sprite_accessory/accessory = SPRITE_ACCESSORY(style)
		if(!accessory?.icon_state)
			return ""
		if(!icon_exists(accessory.icon, accessory.icon_state))
			return null
		cache[style] = icon2base64(icon(accessory.icon, accessory.icon_state, SOUTH, 1))
	return cache[style]

/datum/z121_hyde_editor/ui_data(mob/user)
	if(!can_use(user))
		return list()
	var/datum/z121_hyde_appearance/profile = session.profile
	var/hair = hair_styles?.Find(profile.hair_style) || 0
	var/beard = beard_styles?.Find(profile.beard_style) || 0
	return list(
		"ack" = last_request,
		"remaining" = ceil((session.deadline - world.time - 1 SECONDS) / (1 SECONDS)),
		"error" = error,
		"hairImage" = hair_styles ? thumbnail(BODYPART_FEATURE_HAIR, hair ? profile.hair_style : null) : null,
		"beardImage" = beard_styles ? thumbnail(BODYPART_FEATURE_FACIAL_HAIR, beard ? profile.beard_style : null) : null,
		"draft" = list(
			"hair" = hair,
			"beard" = beard,
			"voice" = voices.Find(profile.voice_description),
			"hairColor" = profile.hair_color,
			"beardColor" = profile.beard_color,
			"eyeColor" = profile.eye_color,
			"secondColor" = profile.second_color,
			"voicePitch" = profile.voice_pitch,
			"vocalPitch" = clamp(profile.vocal_pitch, initial(bark.minpitch), initial(bark.maxpitch)),
		),
	)

// 严格拒绝非法输入，避免 sanitize_hexcolor 将错误的颜色静默改为黑色。
/datum/z121_hyde_editor/proc/read_color(raw)
	var/static/regex/hex = regex("^#\[0-9A-Fa-f\]{6}$")
	if(istext(raw) && length(raw) == 7 && hex.Find(raw))
		return lowertext(raw)

/datum/z121_hyde_editor/proc/read_index(value, maximum)
	if(isnum(value) && value >= 0 && value <= maximum && value == round(value))
		return value

/datum/z121_hyde_editor/proc/read_pitch(value, low, high)
	if(isnum(value) && value >= low && value <= high)
		return round(value, 0.01)

// 每次提交一份完整快照，全部验证通过后才写入草稿。异色瞳开启时允许两色暂时相同。
/datum/z121_hyde_editor/proc/save_draft(list/fields)
	var/hair = read_index(fields["hair"], length(hair_styles))
	var/beard = read_index(fields["beard"], length(beard_styles))
	var/voice = read_index(fields["voice"], length(voices))
	if(isnull(hair) || isnull(beard) || !voice)
		return "样式不可用，请重新选择。"
	var/hair_color = read_color(fields["hairColor"])
	var/beard_color = read_color(fields["beardColor"])
	var/eye_color = read_color(fields["eyeColor"])
	var/second_color = read_color(fields["secondColor"])
	if(!hair_color || !beard_color || !eye_color || (!second_color && fields["secondColor"] != "off"))
		return "请输入六位十六进制颜色。"
	var/voice_pitch = read_pitch(fields["voicePitch"], MIN_VOICE_PITCH, MAX_VOICE_PITCH)
	var/vocal_pitch = read_pitch(fields["vocalPitch"], initial(bark.minpitch), initial(bark.maxpitch))
	if(isnull(voice_pitch) || isnull(vocal_pitch))
		return "音调超出允许范围，请重新调整。"
	var/datum/z121_hyde_appearance/profile = session.profile
	if(hair_styles)
		profile.hair_style = hair ? hair_styles[hair] : null
		profile.hair_color = hair_color
	if(beard_styles)
		profile.beard_style = beard ? beard_styles[beard] : null
		profile.beard_color = beard_color
	if(has_eyes)
		profile.eye_color = eye_color
		profile.second_color = second_color
	profile.voice_description = voices[voice]
	profile.voice_pitch = voice_pitch
	profile.vocal_pitch = vocal_pitch
	return null

/datum/z121_hyde_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.closing || ui.user != usr || !can_use(usr) || !islist(params))
		return FALSE
	// 同一个 TGUI 窗口可被不同角色复用，迟到的请求必须同时匹配编辑器和轮次。
	var/request = read_index(params["request"], 999999)
	if(params["editor"] != REF(src) || params["revision"] != revision || !request || request <= last_request)
		return FALSE
	if(!(action in list("save", "finish", "lock", "reset")))
		return FALSE
	last_request = request
	var/mob/living/carbon/human/body = session.body
	if(species_type != body.dna?.species?.type || bark != (GLOB.bark_list[body.vocal_bark_id] || /datum/bark) \
		|| !!hair_styles != !!body.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR) \
		|| !!beard_styles != !!body.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR) \
		|| has_eyes != !!body.getorganslot(ORGAN_SLOT_EYES))
		to_chat(usr, span_notice("原身的特征已改变，请重新打开「塑造另一个我」。"))
		qdel(src)
		return FALSE
	var/datum/z121_hyde_appearance/profile = session.profile
	if(action == "reset")
		profile.reset_draft()
		error = null
		return TRUE
	error = save_draft(params)
	if(error || action == "save")
		return TRUE
	if(action == "lock")
		profile.locked = TRUE
		session.record("副人格确认外观")
		session.refresh_chat()
		to_chat(usr, span_notice("我记住了自己的模样。下次掌控人形时，这副面貌便会显现。"))
	qdel(src)
	return FALSE
