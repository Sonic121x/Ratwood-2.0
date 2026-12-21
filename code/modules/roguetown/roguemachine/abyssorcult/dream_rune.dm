/obj/structure/roguemachine/ritual_rune
	name = "深渊聚能符文"
	desc = "刻在地面上的暗色符印。靠近梦泉时，微弱的海洋之力令它嗡嗡作响。"
	icon = 'icons/roguetown/misc/rituals.dmi'
	icon_state = "abyssor_pool"
	anchored = TRUE
	density = FALSE
	resistance_flags = INDESTRUCTIBLE
	/// The specific dream pool this rune has permanently bonded with
	var/obj/structure/roguemachine/dream_pool/linked_pool
	// Holds the current user's session data: list(list("quest" = Q, "target" = T, "bonus" = B))
	var/list/cached_choices
	// Tracks the parchment item used to initialize the current batch of choices
	var/obj/item/parchment_used

/obj/structure/roguemachine/ritual_rune/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("掌握奇迹的阿比索尔信徒可以在这里主持仪式。")
	. += span_info("凡是与颜料亲和的人，或掌握奇迹的阿比索尔信徒，都可在此用水银、金箔或西尔维里克羊皮纸领受异象。")
	. += span_info("完成异象任务可获得引导仪式所需的材料。")
	. += span_info("靠近异象中的目标，说出指定的话语，即可完成任务。")
	. += span_info("异象会引你入梦，让你短暂窥见目标。")
	. += span_nicegreen("跟丢了目标？领受异象后的 10 分钟内，可以躺在床上入睡，再次窥见目标。每个异象有两次额外机会。")
	. += span_info("紧邻梦泉的人都能加入仪式，但只有奇迹技能达到新手或更高水平的人才能帮助节省材料。")
	. += span_info("有些仪式会影响附近所有人。符合条件的参与者越多，可能省下的材料就越多。")
	. += span_nicegreen("若忘了要说的话，可在职业专属指令中选择「回想异象任务」，查看任务详情。")

/obj/structure/roguemachine/ritual_rune/proc/attempt_pool_link()
	if(linked_pool)
		return TRUE
	var/obj/structure/roguemachine/dream_pool/found_pool = locate() in range(5, src)
	if(found_pool)
		linked_pool = found_pool
		return TRUE
	return FALSE

/obj/structure/roguemachine/ritual_rune/attack_hand(mob/user, params)
	MiddleClick(user, params)

/obj/structure/roguemachine/ritual_rune/MiddleClick(mob/user, params)
	if(!ishuman(user) || user.stat == DEAD || user.stat == UNCONSCIOUS)
		return ..()
	if(!linked_pool)
		if(attempt_pool_link())
			to_chat(user, span_purple("符文骤然亮起，与附近的梦泉建立了永久的联系！"))
		else
			to_chat(user, span_warning("符文泛起微光，却在 5 格内找不到可供它寄托力量的梦泉。"))
			return TRUE
	if(!user.Adjacent(src))
		to_chat(user, span_warning("你离聚能符文太远，无法借它引导仪式。"))
		return TRUE
	linked_pool.handle_ritual_start(user)
	return TRUE

/obj/structure/roguemachine/ritual_rune/examine(mob/user)
	. = ..()
	if(linked_pool)
		. += "\n<span class='purple'>它与附近的一座梦泉产生了共鸣。</span>"
	else
		. += "\n<span class='warning'>它还在沉寂之中。须在梦泉附近激活它，才能与梦泉共鸣。</span>"

/obj/structure/roguemachine/ritual_rune/Destroy()
	linked_pool = null
	cached_choices = null
	parchment_used = null
	return ..()

/obj/structure/roguemachine/ritual_rune/proc/populate_vision_quests()
	if(length(GLOB.all_vision_quests))
		return
	GLOB.all_vision_quests = list()
	for(var/quest_type in subtypesof(/datum/vision_quest))
		GLOB.all_vision_quests += new quest_type()

/obj/structure/roguemachine/ritual_rune/proc/can_use_rune(mob/user)
	if(!linked_pool)
		attempt_pool_link()

	if(!linked_pool || linked_pool.linked_door?.gate_closed)
		to_chat(user, span_warning("梦泉闸门开启后才能领受异象。"))
		return FALSE

	if(ishuman(user))
		var/mob/living/carbon/human/human_user = user
		if(!(human_user.patron?.type == /datum/patron/divine/abyssor) && !HAS_TRAIT(human_user, TRAIT_INK_AFFINITY))
			to_chat(user, span_warning("你须与阿比索尔或祂的颜料有所联系，才能唤来异象。"))
			return FALSE

	return TRUE

/obj/structure/roguemachine/ritual_rune/proc/get_parchment_tier(obj/item/item)
	if(istype(item, /obj/item/dream_material/parchment_silver))
		return 1
	if(istype(item, /obj/item/dream_material/parchment_gold))
		return 2
	if(istype(item, /obj/item/dream_material/parchment_dream))
		return 3
	return 0

/obj/structure/roguemachine/ritual_rune/proc/try_activate_rune(mob/user, obj/item/item)
	if(!can_use_rune(user))
		return FALSE

	var/tier = get_parchment_tier(item)
	if(!tier)
		to_chat(user, span_warning("符文无法辨认这种材料。"))
		return FALSE

	attempt_vision_quest(user, tier, item)
	return TRUE

/obj/structure/roguemachine/ritual_rune/attackby(obj/item/item, mob/user, params)
	if(istype(item, /obj/item/dream_material))
		var/obj/item/dream_material/dream_item = item
		if(dream_item.is_parchment)
			try_activate_rune(user, dream_item)
			return TRUE
	return ..()

/obj/structure/roguemachine/ritual_rune/proc/attempt_vision_quest(mob/living/carbon/human/user, tier, obj/item/used_parchment)
	populate_vision_quests()

	var/datum/component/vision_quest_tracker/existing_quest = user.GetComponent(/datum/component/vision_quest_tracker)
	if(existing_quest)
		var/response = translation_button_alert(user, "你已领受过异象。要用新的异象取代它吗？", "已有异象", list("是" = "Yes", "否" = "No"))
		if(response != "Yes")
			return
		reclaim_quest_parchment(user, existing_quest)

	if(!cached_choices)
		cached_choices = list()

	var/tier_key = "[tier]"

	var/list/tier_choices = cached_choices[tier_key]
	if(!tier_choices)
		tier_choices = list()

	if(length(tier_choices) < 3)
		var/list/existing_types = list()
		for(var/i in 1 to length(tier_choices))
			var/list/entry = tier_choices[i]
			var/datum/vision_quest/existing_quest_datum = entry["quest"]
			if(existing_quest_datum)
				existing_types += existing_quest_datum.type

		var/list/available = list()
		for(var/datum/vision_quest/quest in GLOB.all_vision_quests)
			if(quest.required_tier == tier && !(quest.type in existing_types))
				available += quest

		while(length(available) && length(tier_choices) < 3)
			var/datum/vision_quest/quest = pick(available)
			available -= quest

			var/mob/living/carbon/human/valid_target = find_valid_target_for_quest(quest, user)
			if(!valid_target)
				continue

			quest.required_phrase = pick(quest.possible_phrases)
			var/chosen_bonus_path
			var/list/bonus_keys = list()
			for(var/key in quest.possible_bonus_rewards)
				bonus_keys += key

			if(length(bonus_keys))
				chosen_bonus_path = pick(bonus_keys)

			tier_choices.Add(list(list(
				"quest" = quest,
				"target" = valid_target,
				"bonus" = chosen_bonus_path
			)))

		cached_choices[tier_key] = tier_choices
		src.parchment_used = used_parchment

	var/list/valid_entries = list()
	for(var/i in 1 to length(tier_choices))
		var/list/entry = tier_choices[i]
		var/datum/vision_quest/quest = entry["quest"]
		var/mob/living/carbon/human/target_mob = entry["target"]

		if(!target_mob || target_mob.stat == DEAD || !(target_mob in GLOB.human_list))
			var/mob/living/carbon/human/new_target = find_valid_target_for_quest(quest, user)
			if(new_target)
				entry["target"] = new_target
				valid_entries.Add(list(entry))
		else
			valid_entries.Add(list(entry))

	tier_choices = valid_entries
	cached_choices[tier_key] = tier_choices

	if(!length(tier_choices))
		to_chat(user, span_warning("这一阶的异象已显现，尘世却没有合适的目标。"))
		cached_choices -= tier_key
		if(!length(cached_choices))
			src.parchment_used = null
		return

	open_quest_selection_ui(user, tier_choices, src.parchment_used, tier)

/obj/structure/roguemachine/ritual_rune/proc/find_valid_target_for_quest(datum/vision_quest/quest, mob/living/carbon/human/seeker)
	var/list/valid_targets = list()

	for(var/mob/living/carbon/human/candidate in GLOB.player_list)
		if(candidate == seeker || candidate.stat == DEAD)
			continue
		if(!candidate.mind || !candidate.mind.assigned_role)
			continue
		if(quest.is_valid_target(candidate, seeker))
			valid_targets += candidate

	if(length(valid_targets))
		return pick(valid_targets)

	// DEBUG ONLY
	// for(var/mob/living/carbon/human/H in GLOB.human_list)
	// 	if(H == seeker || H.stat == DEAD)
	// 		continue
	// 	if(!H.mind || !H.mind.assigned_role)
	// 		continue
	// 	if(Q.is_valid_target(H, seeker))
	// 		valid_targets += H

	// if(length(valid_targets))
	// 	return pick(valid_targets)

	return null

/obj/structure/roguemachine/ritual_rune/proc/open_quest_selection_ui(mob/living/carbon/human/user, list/available_choices, used_parchment, tier)
	var/list/display_data = list()
	for(var/entry in available_choices)
		var/datum/vision_quest/quest = entry["quest"]
		var/mob/target_mob = entry["target"]
		var/bonus_path = entry["bonus"]
		var/list/reward_options = list()
		for(var/reward_path in quest.possible_rewards)
			reward_options += list(list(
				"path" = "[reward_path]",
				"name" = quest.possible_rewards[reward_path]
			))

		var/bonus_name = quest.possible_bonus_rewards[bonus_path]

		display_data += list(list(
			"id" = "[quest.type]",
			"name" = quest.name,
			"summary" = quest.summary,
			"description" = quest.description,
			"target_name" = target_mob.real_name,
			"target_description" = quest.target_description,
			"required_tier" = quest.required_tier,
			"rewards" = reward_options,
			"bonus_reward_name" = bonus_name
		))

	var/datum/vision_quest_selection/selection = new()
	selection.choices = display_data
	selection.available_choices = available_choices
	selection.user = user
	selection.source_rune = src
	selection.parchment_used = used_parchment
	selection.selected_tier = tier

	var/datum/tgui_module/vision_quest_selection/module = new(selection)
	module.ui_interact(user)

/obj/structure/roguemachine/ritual_rune/proc/reclaim_quest_parchment(mob/living/carbon/human/user, datum/component/vision_quest_tracker/existing_quest)
	if(!linked_pool || !existing_quest)
		return
	var/datum/vision_quest/quest = existing_quest.quest
	if(!quest)
		return
	var/parchment_path
	switch(quest.required_tier)
		if(1)
			parchment_path = /obj/item/dream_material/parchment_silver
		if(2)
			parchment_path = /obj/item/dream_material/parchment_gold
		if(3)
			parchment_path = /obj/item/dream_material/parchment_dream
		else
			return
	var/obj/item/parchment = new parchment_path(get_turf(user))
	linked_pool.store_parchment(parchment)
	to_chat(user, span_notice("深渊收回了承载你所放弃的异象的羊皮纸……"))
	qdel(existing_quest)
