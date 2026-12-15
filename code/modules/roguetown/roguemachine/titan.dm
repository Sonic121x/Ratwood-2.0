GLOBAL_LIST_EMPTY(outlawed_players)
GLOBAL_LIST_EMPTY(lord_decrees)
GLOBAL_LIST_EMPTY(court_agents)
GLOBAL_LIST_INIT(laws_of_the_land, initialize_laws_of_the_land())
GLOBAL_VAR_INIT(last_crown_announcement_time, -1000)

/proc/initialize_laws_of_the_land()
	var/list/laws = strings("laws_of_the_land.json", "lawsets")
	var/list/lawsets_weighted = list()
	for(var/lawset_name as anything in laws)
		var/list/lawset = laws[lawset_name]
		lawsets_weighted[lawset_name] = lawset["weight"]
	var/chosen_lawset = pickweight(lawsets_weighted)
	return laws[chosen_lawset]["laws"]

/obj/structure/roguemachine/titan
	name = "咽喉"
	desc = "佩戴王冠之人掌握着操控这奇异之物的诀窍。若其他办法都不奏效，就要求它说出\"咽喉的秘密！\""
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = ""
	density = FALSE
	blade_dulling = DULLING_BASH
	integrity_failure = 0.5
	max_integrity = 0
	anchored = TRUE
	var/mode = 0
	/// Rite menu entries for the open rite selection UI.
	var/list/rite_selection_data
	/// The user the rite selection UI was opened for.
	var/mob/living/carbon/human/rite_selector
	var/static/list/rite_prototypes // 自定义修改：复用可选仪式表，在服务端复核所选仪式与发起资格
/obj/structure/roguemachine/titan/obj_break(damage_flag)
	..()
	cut_overlays()
//	icon_state = "[icon_state]-br"
	set_light(0)
	return

/obj/structure/roguemachine/titan/Destroy()
	lose_hearing_sensitivity()
	set_light(0)
	return ..()

/obj/structure/roguemachine/titan/Initialize(mapload)
	. = ..()
	icon_state = null
	become_hearing_sensitive()
//	var/mutable_appearance/eye_lights = mutable_appearance(icon, "titan-eyes")
//	eye_lights.plane = ABOVE_LIGHTING_PLANE //glowy eyes
//	eye_lights.layer = ABOVE_LIGHTING_LAYER
//	add_overlay(eye_lights)
	set_light(5)

/obj/structure/roguemachine/titan/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, message_mode, message)
//	. = ..()
	if(speaker == src)
		return
	if(speaker.loc != loc)
		return
	if(obj_broken)
		return
	if(!ishuman(speaker))
		return
	var/mob/living/carbon/human/H = speaker
	var/nocrown
	if(!istype(H.head, /obj/item/clothing/head/roguetown/crown/serpcrown))
		nocrown = TRUE
	var/notlord = TRUE
	if(SSticker.rulermob == H || SSticker.regentmob == H)
		notlord = FALSE

	if(mode)
		if(findtext(message, "算了"))
			mode = 0
			return
	if(findtext(message, "召唤王冠")) //This must never fail, thus place it before all other modestuffs.
		if(!SSroguemachine.crown)
			new /obj/item/clothing/head/roguetown/crown/serpcrown(src.loc)
			say("王冠已被召来！")
			playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
			playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
		if(SSroguemachine.crown)
			var/obj/item/clothing/head/roguetown/crown/serpcrown/I = SSroguemachine.crown
			if(!I)
				I = new /obj/item/clothing/head/roguetown/crown/serpcrown(src.loc)
			if(I && !ismob(I.loc))//You MUST MUST MUST keep the Crown on a person to prevent it from being summoned (magical interference)
				var/area/crown_area = get_area(I)
				if(crown_area && istype(crown_area, /area/rogue/indoors/town/vault) && notlord) //Anti throat snipe from vault
					say("王冠位于宝库之中。")
					playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
					return
				I.anti_stall()
				I = new /obj/item/clothing/head/roguetown/crown/serpcrown(src.loc)
				say("王冠已被召来！")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
				return
			if(ishuman(I.loc))
				var/mob/living/carbon/human/HC = I.loc
				if(HC.stat != DEAD)
					if(I in HC.held_items)
						say("[HC.real_name]正持有王冠！")
						playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
						return
					if(HC.head == I)
						say("[HC.real_name]正戴着王冠！")
						playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
						return
				else
					HC.dropItemToGround(I, TRUE) //If you're dead, forcedrop it, then move it.
			I.forceMove(src.loc)
			say("王冠已被召来！")
			playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
			playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	if(findtext(message, "召唤钥匙"))
		if(nocrown)
			say("你需要王冠。")
			playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
			return
		if(!SSroguemachine.key)
			new /obj/item/roguekey/lord(src.loc)
			say("钥匙已被召来！")
			playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
			playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
		if(SSroguemachine.key)
			var/obj/item/roguekey/lord/I = SSroguemachine.key
			if(!I)
				I = new /obj/item/roguekey/lord(src.loc)
			if(I && !ismob(I.loc))
				I.anti_stall()
				I = new /obj/item/roguekey/lord(src.loc)
				say("钥匙已被召来！")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
				return
			if(ishuman(I.loc))
				var/mob/living/carbon/human/HC = I.loc
				if(HC.stat != DEAD)
					say("[HC.real_name]正持有钥匙！")
					playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
					return
				else
					HC.dropItemToGround(I, TRUE) //If you're dead, forcedrop it, then move it.
			I.forceMove(src.loc)
			say("钥匙已被召来！")
			playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
			playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)

	if(findtext(message, "i ascend") || findtext(message, "我要登基")) // 自定义修改：保留原始口令并接受中文登基口令
		start_ascension(H)
		return

	switch(mode)
		if(0)
			if(findtext(message, "咽喉的秘密"))
				say("我能执行的指令有：颁布政令、发布公告、设定税率、修订特许状、宣告法外之徒、召唤王冠、召唤钥匙、设定法律、颁布法律、清除法律、清除政令、成为摄政、更改配色、我要登基、算了")
				playsound(src, 'sound/misc/machinelong.ogg', 100, FALSE, -1)
			if(findtext(message, "发布公告"))
				if(nocrown)
					say("你需要王冠。")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if (world.time < GLOB.last_crown_announcement_time + 2 MINUTES)
					say(("主君，尚未到再次发布公告的时候。"))
					return
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					return
				say("说吧，众人将聆听。")
				playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)
				mode = 1
				return
			if(findtext(message, "颁布政令"))
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("说吧，众人将遵从。")
				playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)
				mode = 2
				return
			if(findtext(message, "清除政令"))
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("所有政令都将被清除！")
				playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)
				purge_decrees()
				return
			if(findtext(message, "颁布法律"))
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("说吧，众人将遵从。")
				playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)
				mode = 4
				return
			if(findtext(message, "设定法律"))
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("新的法律将规定如下……")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				give_law_popup(H)
				return
			if(findtext(message, "清除法律"))
				if(!SScommunications.can_announce(H))
					say("我必须积蓄力量！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("所有法律都将被清除！")
				playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)
				purge_laws()
				return
			if(findtext(message, "宣告法外之徒"))
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("该将谁宣告为法外之徒？")
				playsound(src, 'sound/misc/machinequestion.ogg', 100, FALSE, -1)
				mode = 3
				return
			if(findtext(message, "设定税率"))
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("新的税率将设为……")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				give_tax_popup(H)
				return
			if(findtext(message, "修订特许状"))
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("领地的特许状已呈在你面前……")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				give_decree_popup(H)
				return
			if(findtext(message, "成为摄政"))
				if(nocrown)
					say("你需要王冠。")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(SSticker.rulermob && SSticker.rulermob == H) //failsafe for edge cases
					say("主人，无人与你共享王座。")
					playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
					SSticker.regentmob = null
					return
				var/mob/living/current_lord = SSticker.rulermob
				if(current_lord && !QDELETED(current_lord) && current_lord.stat != DEAD)
					say("真正的领主已在领地之中。")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(!(HAS_TRAIT(H, TRAIT_NOBLE)))
					say("你不具备成为摄政所需的贵族血统。")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(!(H.job in GLOB.noble_positions))
					say("你与这片领地的关系过于疏远，无法担任摄政。")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(SSticker.regentday == GLOB.dayspassed)
					say("今日已经任命过一位摄政了！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				if(SSticker.regentmob == H)
					say("你已经是摄政了！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				become_regent(H)
				return
			if(findtext(message, "更改配色"))
				if(notlord || nocrown)
					say("你不是我的主人！")
					playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
					return
				say("主君，请为你的领地选择配色。")
				playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
				H.lord_color_choice()
				return

		if(1)
			make_announcement(H, raw_message)
			mode = 0
		if(2)
			make_decree(H, raw_message)
			mode = 0
		if(3)
			declare_outlaw(H, raw_message)
			mode = 0
		if(4)
			if(!SScommunications.can_announce(speaker))
				return
			make_law(raw_message)
			mode = 0

/obj/structure/roguemachine/titan/proc/summon_crown()
	var/obj/item/clothing/head/roguetown/crown/serpcrown/I = SSroguemachine.crown

	if(I)
		I.anti_stall()

	I = new /obj/item/clothing/head/roguetown/crown/serpcrown(src.loc)
	SSroguemachine.crown = I

	say("王冠已被召来！")
	playsound(src, 'sound/misc/machinetalk.ogg', 100, FALSE, -1)
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)

	return I

/obj/structure/roguemachine/titan/proc/give_tax_popup(mob/living/carbon/human/user)
	if(!Adjacent(user))
		return
	var/datum/taxsetter/taxsetter = new("慷慨的领主颁令")
	taxsetter.ui_interact(user)

/obj/structure/roguemachine/titan/proc/give_law_popup(mob/living/carbon/human/user)
	if(!Adjacent(user))
		return
	var/datum/laws_menu/lawmenu = new
	lawmenu.ui_interact(user)

/obj/structure/roguemachine/titan/proc/give_decree_popup(mob/living/carbon/human/user)
	if(!Adjacent(user))
		return
	var/datum/decree_setter/panel = new
	panel.ui_interact(user)

/obj/structure/roguemachine/titan/proc/make_announcement(mob/living/user, raw_message)
	if(!SScommunications.can_announce(user))
		return
	SScommunications.make_announcement(user, FALSE, raw_message)
	GLOB.last_crown_announcement_time = world.time

/obj/structure/roguemachine/titan/proc/make_decree(mob/living/user, raw_message)
	record_round_statistic(STATS_LAWS_AND_DECREES_MADE)
	SScommunications.make_announcement(user, TRUE, raw_message)

/obj/structure/roguemachine/titan/proc/declare_outlaw(mob/living/user, raw_message)
	if(!SScommunications.can_announce(user))
		return
	if(user.job)
		if(!istype(SSjob.GetJob(user.job), /datum/job/roguetown/lord))
			return
	else
		return
	return make_outlaw(raw_message)

/proc/get_containing_mob(atom/A) // Returns the mob that ultimately contains A (A in bag in clothing in mob, etc.), or null.
	var/atom/current = A
	var/safety = 0
	while(current && safety++ < 30)
		if(ismob(current))
			return current
		current = current.loc
	return null

/proc/make_outlaw(raw_message)
	// Strip trailing punctuation/whitespace from typed input ("Eduard." -> "Eduard")
	raw_message = trim(raw_message)
	while(length(raw_message))
		var/last_char = copytext(raw_message, length(raw_message))
		if(!(last_char in list(".", ",", "!", "?", ";", ":")))
			break
		raw_message = copytext(raw_message, 1, length(raw_message))
	var/mob/living/carbon/human/found_human
	for(var/mob/living/carbon/human/H in GLOB.human_list)
		if(H.real_name == raw_message)
			found_human = H
			break
	if(raw_message in GLOB.outlawed_players)
		GLOB.outlawed_players -= raw_message
		priority_announce("[raw_message] 已不再是[SSticker.realm_name]的法外之徒。", "[SSticker.rulertype]颁令", 'sound/misc/royal_decree.ogg', "Captain")
		if(istype(found_human))
			REMOVE_TRAIT(found_human, TRAIT_OUTLAW, TRAIT_GENERIC)
		return FALSE
	if(!found_human)
		return FALSE
	GLOB.outlawed_players += raw_message
	ADD_TRAIT(found_human, TRAIT_OUTLAW, TRAIT_GENERIC)
	SScrediticons.queue_wanted_capture(found_human)
	priority_announce("[raw_message] 已被宣告为法外之徒，必须将其擒获或杀死。", "[SSticker.rulertype]颁令", 'sound/misc/royal_decree2.ogg', "Captain")
	return TRUE

/proc/make_law(raw_message)
	raw_message = html_encode(raw_message)
	GLOB.laws_of_the_land += raw_message
	priority_announce("[length(GLOB.laws_of_the_land)]. [raw_message]", "法律已颁布", pick('sound/misc/new_law.ogg', 'sound/misc/new_law2.ogg'), "Captain")
	record_round_statistic(STATS_LAWS_AND_DECREES_MADE)

/proc/remove_law(law_index)
	if(!GLOB.laws_of_the_land[law_index])
		return
	var/law_text = GLOB.laws_of_the_land[law_index]
	GLOB.laws_of_the_land -= law_text
	priority_announce("[law_index]. [law_text]", "法律已废除", pick('sound/misc/new_law.ogg', 'sound/misc/new_law2.ogg'), "Captain")
	record_round_statistic(STATS_LAWS_AND_DECREES_MADE, -1)

/proc/purge_laws()
	GLOB.laws_of_the_land = list()
	priority_announce("领地的所有法律均已清除！", "法律已清除", 'sound/misc/lawspurged.ogg', "Captain")

/proc/purge_decrees()
	GLOB.lord_decrees = list()
	priority_announce("领地先前颁布的所有政令均已清除！", "政令已清除", pick('sound/misc/royal_decree.ogg', 'sound/misc/royal_decree2.ogg'), "Captain")

/proc/become_regent(mob/living/carbon/human/H)
	priority_announce("[H.real_name]（[html_encode(H.get_display_role_title())]）现已担任领地摄政。", "新摄政就任", pick('sound/misc/royal_decree.ogg', 'sound/misc/royal_decree2.ogg'), "Captain") // 自定义修改：摄政公告保留玩家自定义职业名称
	SSticker.regentmob = H
	SSticker.regentday = GLOB.dayspassed

/// Handles 'I ascend'. Checks the throne can be claimed, then opens the rite menu.
/obj/structure/roguemachine/titan/proc/start_ascension(mob/living/carbon/human/user)
	var/obj/structure/roguethrone/throne = GLOB.king_throne
	if(!throne)
		say("此地没有可争夺的王座。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	if(throne.active_rite)
		say("已有一场继位仪式正在进行。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	if(!SSticker.had_ruler)
		say("此地尚无统治者，何来篡位之说？")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	if(SSticker.rulermob == user)
		say("你已是王座之主。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	if(SSgamemode.roundvoteend)
		say("领地的命运已定，此时再想易主，为时已晚。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	// One rite per day, whether or not it succeeded
	if(SSticker.rite_day == GLOB.dayspassed)
		say("今日已有人发起过继位仪式。且待尘埃落定。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return

	var/static/list/available_rites = list(
		/datum/usurpation_rite/solar_succession,
		/datum/usurpation_rite/lunar_ascension,
		/datum/usurpation_rite/martial_supercession,
		/datum/usurpation_rite/golden_accord,
		/datum/usurpation_rite/sacred_supercession,
		/datum/usurpation_rite/progressive_dominion,
		/datum/usurpation_rite/popular_acclaim,
		/datum/usurpation_rite/psydonian_tribunal,
		/datum/usurpation_rite/stolen_crown,
		/datum/usurpation_rite/velvet_revel,
	)

	// One reusable copy of each rite, only for the menu's eligibility checks. can_invoke() doesn't change rite state.

	if(!rite_prototypes)
		rite_prototypes = list()
		for(var/rite_type in available_rites)
			rite_prototypes[rite_type] = new rite_type()

	var/list/all_rites = list()
	var/any_eligible = FALSE
	for(var/rite_type in available_rites)
		var/datum/usurpation_rite/prototype = rite_prototypes[rite_type]
		var/can_use = prototype.can_invoke(user)
		if(can_use)
			any_eligible = TRUE
		all_rites += list(list(
			"name" = prototype.name,
			"desc" = prototype.desc,
			"explanation" = prototype.get_explanation(),
			"type_path" = "[rite_type]",
			"eligible" = can_use,
		))

	if(!any_eligible)
		say("你不符合任何继位仪式的发起条件。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return

	rite_selection_data = all_rites
	rite_selector = user
	ui_interact(user)

/// Starts the chosen rite, after checking nothing changed while the menu was open.
/obj/structure/roguemachine/titan/proc/on_rite_chosen(mob/living/carbon/human/user, rite_type_path)
	rite_selection_data = null
	rite_selector = null

	if(QDELETED(user) || user.stat != CONSCIOUS)
		return
	var/obj/structure/roguethrone/throne = GLOB.king_throne
	if(!throne)
		return
	if(throne.active_rite)
		say("已有仪式开始。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return
	// Re-check: another rite may have started and ended while this one was being chosen
	if(SSticker.rite_day == GLOB.dayspassed)
		say("今日已有人发起过继位仪式。且待尘埃落定。")
		playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
		return

	SSticker.rite_day = GLOB.dayspassed
	var/datum/usurpation_rite/new_rite = new rite_type_path()
	throne.active_rite = new_rite
	new_rite.begin(user)
	say("仪式就此开始。")
	playsound(src, 'sound/misc/machineyes.ogg', 100, FALSE, -1)

/obj/structure/roguemachine/titan/ui_interact(mob/user, datum/tgui/ui)
	if(!rite_selection_data)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "RiteSelection", "继位仪式")
		ui.open()

/obj/structure/roguemachine/titan/ui_data(mob/user)
	var/list/data = ..()
	data["rites"] = user == rite_selector ? rite_selection_data : list() // 自定义修改：避免其他人打开菜单后向旧窗口发送其仪式资格
	return data

/obj/structure/roguemachine/titan/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	switch(action)
		if("choose_rite")
			var/datum/usurpation_rite/prototype = rite_prototypes?[text2path(params["type_path"])] // 自定义修改：只允许选择服务端登记的继位仪式
			if(!prototype || !rite_selector || ui.user != rite_selector || rite_selector.loc != loc || !rite_selector.mind || obj_broken || SSgamemode.roundvoteend || !prototype.can_invoke(rite_selector)) // 自定义修改：确认仍是菜单发起人且当前位置、回合与资格允许登基
				return TRUE
			var/mob/living/carbon/human/user = ui.user
			ui.close()
			on_rite_chosen(user, prototype.type) // 自定义修改：使用已核验的仪式原型
			return TRUE
