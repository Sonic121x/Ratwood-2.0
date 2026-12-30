/datum/action/qingyun_communion
	name = "与青云剑交流"
	desc = "感应剑灵，查看剑身与剑招、献上材料、循迹突破或研习宗门传承。"
	button_icon = 'modular_z121/qingyun/sword_arts.dmi'
	button_icon_state = "communion"
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/qingyun_communion/Trigger(trigger_flags)
	if(!..() || !GLOB.qingyun_covenant?.ready(owner))
		return FALSE
	GLOB.qingyun_covenant.ui_interact(owner)
	return TRUE

/datum/qingyun_covenant
	var/static/list/recipes = list(
		list(/obj/item/ingot/iron = 1, /obj/item/natural/fibers = 2),
		list(/obj/item/ingot/steel = 1, /obj/item/roguegem/blue = 1),
		list(/obj/item/ingot/silver = 1, /obj/item/roguegem/jade = 1),
		list(/obj/item/ingot/steel = 2, /obj/item/roguegem/jade = 1, /obj/item/roguegem/green = 1),
		list(/obj/item/ingot/blacksteel = 1, /obj/item/roguegem/violet = 1),
		list(/obj/item/ingot/blacksteel = 1, /obj/item/roguegem/jade = 1, /obj/item/magic/voidstone = 1))
	var/static/list/origins = list(
		/obj/item/ingot/iron = "矿工采矿，铁匠冶炼",
		/obj/item/natural/fibers = "野外采集植物纤维，先拆开纤维束",
		/obj/item/ingot/steel = "请铁匠炼钢",
		/obj/item/roguegem/blue = "矿脉、珠宝商",
		/obj/item/ingot/silver = "银矿冶炼",
		/obj/item/roguegem/jade = "珠宝商、宝石商货",
		/obj/item/roguegem/green = "采矿、宝石商货",
		/obj/item/ingot/blacksteel = "向能炼黑钢的铁匠求购",
		/obj/item/roguegem/violet = "采矿、宝石商货",
		/obj/item/magic/voidstone = "击碎野外遭遇或召唤的虚空石方尖碑")
	var/static/list/questions = list("还听得见我吗？", "你还记得山门吗？", "为何独独救了我？", "那头巨兽从何而来？", "你也会害怕吗？", "可愿随我再战？", "往后我们去哪？")
	var/static/list/replies = list("剑柄在你掌中轻叩两下。很久以后，你才听清一个「在」字。", "「那是我们的家。」", "「我不救你，谁能救你呢，我的剑主。」", "「它撕开云层时，天上没有星光。我在它爪下认出了虚空的气息。」", "「会。」", "「直到死亡。」", "「你在哪,哪里就是未来的青云宗。」")
	var/list/offered = list()

/datum/qingyun_covenant/proc/held_material(mob/living/carbon/human/user)
	if(!holds_blade(user) || stage >= 6 || trial_kind)
		return null
	var/list/recipe = recipes[stage + 1]
	for(var/obj/item/material in user.held_items)
		if(recipe[material.type] && offered[material.type] < recipe[material.type])
			return material

/datum/qingyun_covenant/proc/offer(mob/living/carbon/human/user, expected_ref)
	var/obj/item/material = held_material(user)
	if(!material || REF(material) != expected_ref || !user.dropItemToGround(material))
		return FALSE
	offered[material.type]++
	qdel(material)
	var/list/recipe = recipes[stage + 1]
	for(var/key in recipe)
		if(offered[key] < recipe[key])
			return TRUE
	start_trial()
	return TRUE

/datum/qingyun_covenant/ui_status(mob/user, datum/ui_state/state)
	return ready(user) && user.client?.mob == user ? UI_INTERACTIVE : UI_CLOSE

/datum/qingyun_covenant/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui && ui_status(user) == UI_INTERACTIVE)
		if(trial_kind && !working && holds_blade(user) && !has_trial_site())
			ensure_site()
		ui = new(user, src, "QingyunCommunion", "与青云剑交流")
		ui.open()

/datum/qingyun_covenant/ui_static_data(mob/user)
	var/static/list/sprites
	if(!sprites)
		sprites = list("sword" = icon2base64(icon('modular_z121/qingyun/qingyun_jian.dmi', "qingyun_jian")))
		for(var/datum/action/cooldown/qingyun/art as anything in arts)
			sprites[art.button_icon_state] = icon2base64(icon(art.button_icon, art.button_icon_state))
		for(var/list/options in inheritance_steps)
			for(var/id in options)
				var/datum/action/cooldown/spell/z121/qingyun/spell_path = options[id]
				sprites["spell_[id]"] = icon2base64(icon(initial(spell_path.button_icon), initial(spell_path.button_icon_state)))
	return list("sprites" = sprites, "stages" = stage_names, "portraits" = portrait_names)

/datum/qingyun_covenant/ui_data(mob/user)
	var/list/data = list(
		"stage" = stage,
		"affinity" = affinity,
		"scar" = scars[stage + 1],
		"senior" = is_senior,
		"reduction" = art_reduction(),
		"inheritance" = inheritance_data(),
		"oneHand" = 14 + 3 * stage,
		"twoHand" = 17 + 4 * stage,
		"sword" = null,
		"holding" = !!holds_blade(user),
		"cultivation" = cultivation_data(),
		"dialogue" = dialogue_data(),
		"trial" = trial_kind ? trial_data(user) : null,
		"busy" = working,
		"material" = null,
	)
	if(!QDELETED(blade))
		data["sword"] = list("edge" = blade.blade_int, "edgeMax" = blade.max_blade_int, "integrity" = blade.obj_integrity, "integrityMax" = blade.max_integrity, "broken" = blade.obj_broken)
	var/list/materials = list()
	if(stage < 6)
		var/list/recipe = recipes[stage + 1]
		for(var/key in recipe)
			var/obj/item/item_type = key
			materials += list(list("name" = initial(item_type.name), "given" = offered[key] || 0, "need" = recipe[key], "source" = origins[key]))
		var/obj/item/material = held_material(user)
		if(material)
			data["material"] = list("name" = material.name, "ref" = REF(material))
	data["materials"] = materials
	var/list/art_rows = list()
	for(var/datum/action/cooldown/qingyun/art as anything in arts)
		art_rows += list(art.art_data(src, user))
	data["arts"] = art_rows
	return data

/datum/qingyun_covenant/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.user != usr || ui_status(ui.user, state) != UI_INTERACTIVE)
		return FALSE
	if((action in list("offer", "trial", "locate")) && z121_sling_blocks_ability(ui.user))
		return FALSE
	switch(action)
		if("learn")
			return learn_inheritance(ui.user, params["rank"], params["id"])
		if("begin_scene", "advance_scene", "answer_scene", "review_scene")
			return dialogue_action(action, params)
		if("open_chapter", "turn_chapter", "close_chapter")
			return chapter_action(action, params)
		if("offer")
			if(params["stage"] == stage)
				return offer(ui.user, params["ref"])
		if("trial")
			if(trial_kind && params["stage"] == stage)
				attempt_trial(ui.user)
				return TRUE
		if("locate")
			if(trial_kind && params["stage"] == stage && holds_blade(ui.user) && !working)
				ensure_site()
				return TRUE
