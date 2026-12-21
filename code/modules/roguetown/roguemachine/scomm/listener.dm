/obj/item/listeningdevice
	name = "窃听耳"
	desc = "一只永远在倾听的耳朵……"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "listenstone"
	dropshrink = 0.6
	gripped_intents = null
	possible_item_intents = list(INTENT_GENERIC)
	force = 10
	throwforce = 10
	alpha = 255
	w_class = WEIGHT_CLASS_SMALL
	experimental_inhand = FALSE
	grid_width = 32
	grid_height = 32
	var/label = null
	var/inqdesc = null
	var/hidden = FALSE
	layer = TURF_LAYER
	plane = WALL_PLANE
	var/active = FALSE

/obj/item/listeningdevice/examine(mob/user)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_INQUISITION))
		desc = inqdesc
	else
		desc = initial(desc)

/obj/item/listeningdevice/Initialize(mapload)
	. = ..()
	become_hearing_sensitive()
	inqdesc = "一只永远在倾听的耳朵…… [span_notice("这只耳朵还没被掰弯。它没有标签。")]"

/obj/item/listeningdevice/Destroy()
	lose_hearing_sensitivity()
	return ..()

/obj/item/listeningdevice/attack_self(mob/living/user)
	var/input = input(user, "六个字符", "给耳朵做记号")
	if(!input)
		label = null
		inqdesc = "一只永远在倾听的耳朵…… [span_notice("这只耳朵还没被掰弯。它没有标签。")]"
		desc = inqdesc
		return
	label = uppertext(trim(input, 7))
	inqdesc = "一只永远在倾听的耳朵…… [span_notice("这只耳朵已经被掰弯了。它的标签是 [label]。")]"
	desc = inqdesc
	return

/obj/item/listeningdevice/attack_right(mob/living/user)
	if(!hidden)
		alpha = 30
		name = "东西"
		desc = "那是什么东西……？"
		hidden = TRUE
		return TRUE
	alpha = 255
	name = initial(name)
	desc = initial(desc)
	hidden = FALSE
	return TRUE

/obj/item/listeningdevice/MiddleClick(mob/user)
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(loc, 'sound/misc/bug.ogg', 50, FALSE, -1)
	active = !active
	if(active)
		icon_state = "[initial(icon_state)]_active"
	else
		icon_state = initial(icon_state)
	to_chat(user, span_info("我让窃听耳[active ? "恢复了听觉" : "失去了听觉"]。"))
	update_icon()
	return

/obj/item/listeningdevice/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, message_mode, original_message)
	if(!active)
		return
	if(!ishuman(speaker))
		return
	var/mob/living/carbon/human/H = speaker
	var/usedcolor = H.voice_color
	if(H.voicecolor_override)
		usedcolor = H.voicecolor_override
	if(!raw_message)
		return
	if(length(raw_message) > 100)
		raw_message = "<small>[raw_message]</small>"
	for(var/obj/item/speakerinq/S in SSroguemachine.scomm_machines)
		S.name = label ? "#[label]" : "#未设置"
		S.repeat_message(raw_message, src, usedcolor, message_language)
		S.name = (S.fakename)


// Hands version
/obj/item/scomstone/garrison/hand
	name = "谍务总管的王冠石"
	desc = "一枚带有王冠印记的华丽金戒，沉重而张扬。镶嵌的宝石正兴奋地闪烁着。这枚戒指经过特殊改造，能听到谍务总管的午夜珍珠传来的声音。"
	var/truename = "谍务总管的王冠石"

/obj/item/listeningdevice_hand
	name = "午夜珍珠"
	desc = "一颗精心雕琢的珍珠，泛着月光般柔和的微光。你望着它时，总觉得它也在注视着你。"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "midnight_pearl"
	dropshrink = 0.6
	gripped_intents = null
	possible_item_intents = list(INTENT_GENERIC)
	force = 10
	throwforce = 10
	alpha = 255
	w_class = WEIGHT_CLASS_SMALL
	experimental_inhand = FALSE
	grid_width = 32
	grid_height = 32
	var/label = null
	var/knowndesc = null
	var/hidden = FALSE
	layer = TURF_LAYER
	plane = WALL_PLANE
	var/active = FALSE

/obj/item/listeningdevice_hand/examine(mob/user)
	. = ..()
	if(ishuman(user) && (user.job == HAND || user.mind?.special_role == "Court Agent"))
		desc = knowndesc
	else
		desc = initial(desc)

/obj/item/listeningdevice_hand/Initialize(mapload)
	. = ..()
	become_hearing_sensitive()
	knowndesc = "一颗时刻都在倾听的珍珠……[span_notice("尚未设置标签。")]"

/obj/item/listeningdevice_hand/Destroy()
	lose_hearing_sensitivity()
	return ..()

/obj/item/listeningdevice_hand/attack_self(mob/living/user)
	var/input = input(user, "最多六个字符", "给珍珠做记号")
	if(!input)
		label = null
		knowndesc = "一颗时刻都在倾听的珍珠……[span_notice("尚未设置标签。")]"
		desc = knowndesc
		return
	label = uppertext(trim(input, 7))
	knowndesc = "一颗时刻都在倾听的珍珠……[span_notice("标签为 [label]。")]"
	desc = knowndesc
	return

/obj/item/listeningdevice_hand/attack_right(mob/living/user)
	if(!hidden)
		alpha = 30
		name = "小石子"
		desc = "这里怎么会有颗小石子？"
		hidden = TRUE
		return TRUE
	alpha = 255
	name = initial(name)
	desc = initial(desc)
	hidden = FALSE
	return TRUE

/obj/item/listeningdevice_hand/MiddleClick(mob/user)
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(loc, 'sound/misc/bug.ogg', 50, FALSE, -1)
	active = !active
	if(active)
		icon_state = "[initial(icon_state)]_active"
	else
		icon_state = initial(icon_state)
	to_chat(user, span_info("我让珍珠[active ? "恢复了听觉" : "失去了听觉"]。"))
	update_icon()
	return

/obj/item/listeningdevice_hand/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, message_mode, original_message)
	if(!active)
		return
	if(!ishuman(speaker))
		return
	var/mob/living/carbon/human/H = speaker
	var/usedcolor = H.voice_color
	if(H.voicecolor_override)
		usedcolor = H.voicecolor_override
	if(!raw_message)
		return
	if(length(raw_message) > 100)
		raw_message = "<small>[raw_message]</small>"
	for(var/obj/item/scomstone/garrison/hand/S in SSroguemachine.scomm_machines)
		S.name = label ? "#[label]" : "#未设置"
		S.repeat_message(raw_message, src, usedcolor, message_language)
		S.name = S.truename
