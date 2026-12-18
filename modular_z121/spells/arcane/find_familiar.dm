// Adapted from KeptheKobold's Find Familiar in Ratwood (f2cac40f0c).
/obj/item/book/granter/spell/blackstone/familiar
	name = "寻觅魔宠卷轴"
	desc = "一张可供传阅的卷轴。读懂卷上的咒文，就能呼唤愿意与你结契的魔宠。"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "scrolldarkred"
	spell = /datum/action/cooldown/spell/z121/self/find_familiar
	spellname = "寻觅魔宠"
	oneuse = FALSE

/datum/familiar_prefs/var/tmp/summon_offer_pending = FALSE

/datum/familiar_prefs/proc/format_profile_text(raw_text)
	return raw_text ? replacetext(html_encode(parsemarkdown_basic(raw_text)), "\n", "<BR>") : null

/datum/action/cooldown/spell/z121/self/find_familiar
	name = "寻觅魔宠"
	desc = "从已报名的魔宠中选择一位，邀请对方与你结契。再次施法可以解除契约，或用持在手中的魔石复活死去的魔宠。"
	button_icon = 'icons/roguetown/mob/familiars.dmi'
	button_icon_state = "mist"
	invocations = list("Appare, spiritus fidus.")
	invocation_type = INVOCATION_WHISPER
	charge_required = TRUE
	charge_time = 2 SECONDS
	cooldown_time = 5 SECONDS
	point_cost = 2
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN

/datum/action/cooldown/spell/z121/self/find_familiar/proc/candidate_available(client/player)
	if(!player || !(player in GLOB.familiar_queue) || QDELETED(player.mob))
		return FALSE
	var/datum/familiar_prefs/profile = player.prefs?.familiar_prefs
	if(!profile?.familiar_name || !GLOB.familiar_display_names[profile.familiar_specie] || profile.summon_offer_pending)
		return FALSE
	if(isnewplayer(player.mob))
		var/mob/dead/new_player/lobby = player.mob
		return !lobby.spawning
	return isobserver(player.mob)

/datum/action/cooldown/spell/z121/self/find_familiar/z121_apply(atom/cast_on)
	var/mob/living/carbon/human/caster = cast_on
	if(!istype(caster) || !caster.client || owner != caster)
		return FALSE
	var/datum/action/z121_familiar_message/bond = locate() in caster.actions
	if(bond)
		return manage_familiar(caster, bond)

	var/list/candidates = list()
	var/list/name_counts = list()
	var/client/summoner = caster.client
	for(var/client/player in GLOB.familiar_queue)
		if(!candidate_available(player))
			continue
		var/datum/familiar_prefs/profile = player.prefs.familiar_prefs
		var/label = "[profile.familiar_name]（[GLOB.familiar_display_names[profile.familiar_specie]]）"
		candidates[avoid_assoc_duplicate_keys(label, name_counts)] = player
	if(!length(candidates))
		to_chat(caster, span_notice("呼唤没有得到回应。现在没有已报名且可以接受召唤的魔宠。"))
		return FALSE
	var/choice = tgui_input_list(caster, "想与哪位魔宠结契？", name, candidates)
	if(isnull(choice) || QDELETED(src) || owner != caster || !summoner || caster.client != summoner)
		return FALSE
	var/client/chosen = candidates[choice]
	if(!candidate_available(chosen))
		to_chat(caster, span_warning("这位魔宠已无法接受召唤。"))
		return FALSE
	return invite_familiar(caster, chosen)

/datum/action/cooldown/spell/z121/self/find_familiar/proc/invite_familiar(mob/living/carbon/human/caster, client/chosen)
	var/client/summoner = caster.client
	var/mob/volunteer = chosen.mob
	var/datum/familiar_prefs/profile = chosen.prefs.familiar_prefs
	var/familiar_type = profile.familiar_specie
	var/familiar_name = profile.familiar_name
	var/description = "[familiar_name]（[GLOB.familiar_display_names[familiar_type]]）\n[profile.familiar_flavortext]"
	if(profile.familiar_ooc_notes)
		description += "\n\nOOC 备注：[profile.familiar_ooc_notes]"
	if(tgui_alert(caster, description, "向这位魔宠发出邀请？", list("邀请", "取消")) != "邀请")
		return FALSE
	if(QDELETED(src) || owner != caster || !summoner || caster.client != summoner || !IsAvailable())
		return FALSE
	if(!candidate_available(chosen) || QDELETED(profile) || !profile.matches_offer(chosen, volunteer, familiar_type, familiar_name))
		to_chat(caster, span_warning("这位魔宠的报名信息已变动，请重新选择。"))
		return FALSE
	profile.summon_offer_pending = TRUE
	to_chat(caster, span_notice("你向[familiar_name]发出了邀请，正等待回应……"))
	var/answer = tgui_input_list(volunteer, "[caster.real_name] 想与你结契。你愿意以[familiar_name]的身份成为对方的魔宠吗？", "魔宠召唤", list("接受", "婉拒"), timeout = 20 SECONDS, strict_modern = TRUE)
	if(!QDELETED(profile))
		profile.summon_offer_pending = FALSE
	if(answer != "接受")
		to_chat(caster, span_notice(answer == "婉拒" ? "对方婉拒了你的召唤。" : "召唤未得到回应。"))
		return FALSE
	if(QDELETED(src) || owner != caster || !summoner || caster.client != summoner || !IsAvailable() || (locate(/datum/action/z121_familiar_message) in caster.actions))
		to_chat(volunteer, span_notice("召唤已经中断。"))
		return FALSE
	if(!candidate_available(chosen) || QDELETED(profile) || !profile.matches_offer(chosen, volunteer, familiar_type, familiar_name))
		to_chat(caster, span_warning("这位魔宠已无法接受召唤。"))
		return FALSE
	var/turf/place = get_step(caster, caster.dir)
	if(!isopenturf(place) || place.is_blocked_turf())
		to_chat(caster, span_warning("你面前没有足够的空间让魔宠现身。"))
		to_chat(volunteer, span_notice("召唤处受阻，你仍在报名队列中。"))
		return FALSE

	var/mob/living/simple_animal/pet/familiar/familiar = new familiar_type(place)
	familiar.can_have_ai = FALSE
	familiar.AIStatus = AI_OFF
	familiar.stop_automated_movement = TRUE
	familiar.wander = FALSE
	familiar.fully_replace_character_name(null, familiar_name)
	familiar.pronouns = profile.familiar_pronouns
	if(isnewplayer(volunteer))
		var/mob/dead/new_player/lobby = volunteer
		lobby.close_spawn_windows()
	familiar.key = volunteer.key
	if(!chosen || familiar.client != chosen || !familiar.mind)
		qdel(familiar)
		to_chat(caster, span_warning("结契失败，对方未能来到你身边。"))
		return FALSE
	GLOB.familiar_queue -= chosen
	winset(chosen, "Be a Familiar", "is-visible=false")
	familiar.familiar_summoner = caster
	caster.apply_status_effect(familiar.buff_given)
	var/datum/action/z121_familiar_message/bond = new(familiar)
	bond.Grant(caster)
	familiar.mind.AddSpell(new /obj/effect/proc_holder/spell/self/message_summoner)
	for(var/ability in familiar.inherent_spell)
		familiar.mind.AddSpell(new ability)
	caster.visible_message(span_notice(familiar.summoning_emote))
	to_chat(familiar, span_notice("你与[caster.real_name]结下了魔宠契约。"))
	log_game("[key_name(caster)] 召唤了由 [key_name(familiar)] 扮演的魔宠 [familiar.type]。")
	return TRUE

/datum/familiar_prefs/proc/matches_offer(client/player, mob/volunteer, expected_type, expected_name)
	return player.mob == volunteer && player.prefs.familiar_prefs == src && familiar_specie == expected_type && familiar_name == expected_name

/datum/action/cooldown/spell/z121/self/find_familiar/proc/manage_familiar(mob/living/carbon/human/caster, datum/action/z121_familiar_message/bond)
	var/mob/living/simple_animal/pet/familiar/familiar = bond.target
	var/client/summoner = caster.client
	var/list/options = list("解除契约", "取消")
	if(familiar.stat == DEAD)
		options.Insert(1, "用魔石复活")
	var/choice = tgui_alert(caster, "你与[familiar.name]之间已有契约。", name, options)
	if(QDELETED(src) || QDELETED(bond) || QDELETED(familiar) || !summoner || caster.client != summoner || bond.owner != caster || owner != caster || !IsAvailable())
		return FALSE
	switch(choice)
		if("解除契约")
			to_chat(caster, span_notice("你解除了与[familiar.name]的契约。"))
			to_chat(familiar, span_notice("[caster.real_name]解除了契约，你自由了。"))
			log_game("[key_name(caster)] 解除了与 [key_name(familiar)] 的魔宠契约。")
			qdel(bond)
			return TRUE
		if("用魔石复活")
			var/obj/item/natural/stone/stone = caster.get_active_held_item()
			if(!istype(stone) || stone.magic_power < 1)
				to_chat(caster, span_warning("你需要在当前手中握着一块蕴含魔力的石头。"))
				return FALSE
			if(familiar.stat != DEAD || !familiar.revive(full_heal = TRUE, admin_revive = TRUE))
				to_chat(caster, span_warning("魔石未能唤回你的魔宠。"))
				return FALSE
			qdel(stone)
			to_chat(caster, span_notice("石中的魔力散尽，[familiar.name]重新有了呼吸。"))
			familiar.notify_ghost_cloning("你的召唤者用魔石复活了你，你可以回到魔宠的身体里。")
			return TRUE
	return FALSE

// The action is attached to the familiar. Deleting either partner removes the bond.
/datum/action/z121_familiar_message
	name = "向魔宠传讯"
	desc = "低声说出只有与你结契的魔宠才能听见的心语。"
	button_icon = 'icons/roguetown/mob/familiars.dmi'
	button_icon_state = "mist"
	check_flags = AB_CHECK_CONSCIOUS
	var/summoner_faction

/datum/action/z121_familiar_message/Grant(mob/grant_to)
	var/mob/living/simple_animal/pet/familiar/familiar = target
	if(!grant_to || familiar?.familiar_summoner != grant_to)
		return
	if(!summoner_faction)
		summoner_faction = "[grant_to.real_name]_faction"
		familiar.faction |= summoner_faction
	return ..()

/datum/action/z121_familiar_message/Remove(mob/remove_from)
	var/mob/living/simple_animal/pet/familiar/familiar = target
	if(familiar && remove_from && familiar.familiar_summoner == remove_from)
		familiar.familiar_summoner.remove_status_effect(familiar.buff_given)
		familiar.faction -= summoner_faction
		familiar.familiar_summoner = null
		familiar.mind?.RemoveSpell(/obj/effect/proc_holder/spell/self/message_summoner)
	return ..()

/datum/action/z121_familiar_message/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/simple_animal/pet/familiar/familiar = target
	if(!familiar?.client || familiar.stat == DEAD)
		to_chat(owner, span_warning("你感知不到魔宠的心声。"))
		return FALSE
	var/mob/living/speaker = owner
	var/message = stripped_input(speaker, "想对[familiar.name]说什么？", name)
	if(!message || QDELETED(src) || owner != speaker || familiar?.familiar_summoner != speaker || !familiar.client || familiar.stat == DEAD || !IsAvailable())
		return FALSE
	if(!speaker.can_speak_basic(message))
		return FALSE
	to_chat(familiar, span_notice("你的脑海中响起了[speaker.real_name]的声音：“[message]”"))
	speaker.whisper(message, sanitize = FALSE, ignore_spam = TRUE)
	log_directed_talk(speaker, familiar, message, LOG_SAY, "魔宠传讯")
	return TRUE
