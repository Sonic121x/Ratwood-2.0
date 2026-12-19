#define GOLDEN_FINGER_CKEY "kukuling"

// 指令属于账号连接，面板属于打开它的身体。
SUBSYSTEM_DEF(z121_golden_finger)
	name = "金手指"
	ss_flags = SS_NO_FIRE

/datum/controller/subsystem/z121_golden_finger/Initialize()
	RegisterSignal(SSdcs, COMSIG_GLOB_PLAYER_LOGIN, PROC_REF(on_player_login))
	var/client/player = GLOB.directory[GOLDEN_FINGER_CKEY]
	player?.grant_golden_finger()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/z121_golden_finger/proc/on_player_login(datum/source, mob/user)
	SIGNAL_HANDLER
	user.client?.grant_golden_finger()

/client/var/datum/z121_golden_finger/golden_finger_panel

/client/proc/can_use_golden_finger()
	return ckey == GOLDEN_FINGER_CKEY

/client/proc/grant_golden_finger()
	if(can_use_golden_finger())
		add_verb(src, /client/proc/z121_golden_finger)

/client/proc/z121_golden_finger()
	set name = "金手指"
	set category = "IC"
	if(!can_use_golden_finger())
		return
	if(!ishuman(mob))
		to_chat(src, span_warning("需要控制人形角色才能使用金手指。"))
		return
	if(QDELETED(golden_finger_panel) || !golden_finger_panel.can_edit(mob))
		QDEL_NULL(golden_finger_panel)
		golden_finger_panel = new(mob)
	golden_finger_panel.ui_interact(mob)

/datum/z121_golden_finger
	var/mob/living/carbon/human/owner
	var/client/player
	var/list/trait_catalog = list()

/datum/z121_golden_finger/New(mob/living/carbon/human/user)
	. = ..()
	owner = user
	player = user.client
	RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(end_session))
	for(var/define_name in GLOB.all_traits)
		trait_catalog[GLOB.all_traits[define_name]] = define_name
	for(var/trait in GLOB.roguetraits)
		if(!(trait in trait_catalog))
			trait_catalog[trait] = trait
	trait_catalog[TRAIT_Z121_LIMIT_BREAK] = get_rogue_trait_display(TRAIT_Z121_LIMIT_BREAK)

/datum/z121_golden_finger/proc/end_session()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_golden_finger/Destroy()
	SStgui.close_uis(src)
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_QDELETING))
	if(player?.golden_finger_panel == src)
		player.golden_finger_panel = null
	owner = null
	player = null
	return ..()

/datum/z121_golden_finger/proc/can_edit(mob/user)
	return !QDELETED(owner) && user == owner && player && user.client == player && player.mob == owner && player.golden_finger_panel == src && player.can_use_golden_finger()

/datum/z121_golden_finger/ui_state(mob/user)
	return can_edit(user) ? GLOB.always_state : GLOB.never_state

/datum/z121_golden_finger/ui_status(mob/user, datum/ui_state/state)
	return can_edit(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_golden_finger/ui_interact(mob/user, datum/tgui/ui)
	if(!can_edit(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "GoldenFinger", "金手指")
		ui.open()

// 目录既是界面数据来源，也是服务端领取白名单。配方使用稳定的类型路径区分同名药剂。
/datum/z121_golden_finger/proc/item_catalog()
	var/static/list/catalog
	if(catalog)
		return catalog
	catalog = list()
	var/coin = /obj/item/roguecoin/gold
	catalog["[coin]"] = list("type" = coin, "name" = "泽纳里金币", "category" = "钱币")
	for(var/datum/alch_cauldron_recipe/recipe as anything in GLOB.alch_cauldron_recipes)
		if(length(recipe.output_reagents))
			var/label = recipe.name
			if(length(recipe.output_reagents) == 1)
				var/datum/reagent/product = recipe.output_reagents[1]
				var/product_name = get_stat_display_name(initial(product.name))
				if(product_name != label)
					label = "[label]（[product_name]）"
			catalog["[recipe.type]"] = list("name" = label, "category" = "药水", "contents" = recipe.output_reagents)
	for(var/datum/alch_refining_formula/formula as anything in get_alch_refining_formulas())
		if(length(formula.output_reagents))
			catalog["[formula.type]"] = list("name" = formula.name, "category" = "药水", "contents" = formula.output_reagents, "booze" = formula.get_boozepwr())
	var/datum/reagent/vitae = /datum/reagent/medicine/vitae_essence
	catalog["[vitae]"] = list("name" = initial(vitae.name), "category" = "药水", "contents" = list(/datum/reagent/medicine/vitae_essence = 1))

	// 单独装瓶、台面调制和特殊交互的成品保留原物品类型与剂量。
	var/list/bottles = list(
		/obj/item/lovepotion,
		/obj/item/reagent_containers/glass/bottle/revival,
		/obj/item/reagent_containers/glass/bottle/frankenbrew,
		/obj/item/reagent_containers/glass/bottle/sleep = /datum/reagent/sleep_powder,
		/obj/item/reagent_containers/glass/bottle/rogue/poison = /datum/reagent/toxin/killersice,
		/obj/item/reagent_containers/glass/bottle/rogue/gasification_body = /datum/reagent/gasification_body_potion,
		/obj/item/reagent_containers/glass/bottle/rogue/blood_tonic = /datum/reagent/medicine/blood_tonic,
		/obj/item/reagent_containers/glass/bottle/rogue/lactation_enhancer = /datum/reagent/medicine/lactation_enhancer,
		/obj/item/reagent_containers/glass/bottle/alchemical/rogue/rotcure = /datum/reagent/rotcure,
		/obj/item/reagent_containers/glass/bottle/alchemical/spidervenom_paralytic = /datum/reagent/toxin/spidervenom_paralytic,
		/obj/item/reagent_containers/glass/bottle/alchemical/blessedwater = /datum/reagent/water/blessed,
		/obj/item/reagent_containers/glass/bottle/alchemical/fermented_crab = /datum/reagent/fermented_crab,
	)
	for(var/obj/item/bottle as anything in bottles)
		var/datum/reagent/filling = bottles[bottle]
		catalog["[bottle]"] = list("type" = bottle, "name" = filling ? initial(filling.name) : initial(bottle.name), "category" = "药水")
	var/list/gems = subtypesof(/obj/item/roguegem) - list(/obj/item/roguegem/random, /obj/item/roguegem/randomgeode)
	gems += subtypesof(/obj/item/gem_device)
	gems += typesof(/obj/item/pearl)
	gems += list(/obj/item/riddleofsteel, /obj/item/carvedgem/rose/rawrose, /obj/item/carvedgem/shell/rawshell, /obj/item/carvedgem/chitin/rawchitin)
	for(var/obj/item/gem as anything in gems)
		catalog["[gem]"] = list("type" = gem, "name" = initial(gem.name), "category" = "宝石")
	return catalog

/datum/z121_golden_finger/proc/claim_item(id)
	var/list/catalog = item_catalog()
	var/list/entry = catalog[id]
	var/turf/spot = get_turf(owner)
	if(!entry || !spot)
		return FALSE
	var/obj/item/item
	var/list/contents = entry["contents"]
	var/item_type = entry["type"]
	if(contents)
		var/total = 0
		for(var/reagent in contents)
			total += contents[reagent]
		if(total <= 0)
			return FALSE
		var/obj/item/reagent_containers/glass/bottle/rogue/bottle = new(spot)
		for(var/reagent in contents)
			var/list/data = entry["booze"] ? list("boozepwr" = entry["booze"]) : null
			bottle.reagents.add_reagent(reagent, bottle.volume * contents[reagent] / total, data)
		item = bottle
	else if(item_type == /obj/item/roguecoin/gold)
		item = new /obj/item/roguecoin/gold(spot, 20)
	else
		item = new item_type(spot)
	var/held = owner.put_in_hands(item)
	to_chat(owner, span_notice("已领取[entry["name"]]，[held ? "已放入手中" : "已放在脚边"]。"))
	return TRUE

/datum/z121_golden_finger/proc/register_arcane_spells(list/catalog, list/paths, category)
	for(var/datum/action/cooldown/spell/path as anything in paths)
		if(!ispath(path, /datum/action/cooldown/spell) || initial(path.abstract_type) == path || (path in GLOB.z121_admin_learnable_spells))
			continue
		if(initial(path.primary_resource_type) == SPELL_COST_DEVOTION || initial(path.secondary_resource_type) == SPELL_COST_DEVOTION)
			continue
		var/id = "[path]"
		if(!catalog[id])
			catalog[id] = list("name" = initial(path.name), "categories" = list())
		var/list/categories = catalog[id]["categories"]
		categories |= category

/datum/z121_golden_finger/proc/arcane_spell_catalog()
	var/static/list/catalog
	if(catalog)
		return catalog
	catalog = list()
	register_arcane_spells(catalog, list(/datum/action/cooldown/spell/touch/prestidigitation), "基础戏法")
	register_arcane_spells(catalog, GLOB.utility_spells, "实用奥术")
	for(var/aspect_path in GLOB.magic_aspect_singletons)
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[aspect_path]
		register_arcane_spells(catalog, aspect.fixed_spells | aspect.choice_spells | aspect.pointbuy_spells, aspect.name)
		for(var/variant in aspect.variants)
			var/variant_name = variant == "mastery" ? "精通" : (variant == "gefechtsgelehrter" ? "战阵学者" : variant)
			var/list/swaps = aspect.variants[variant]
			var/list/upgrades = list()
			for(var/base in swaps)
				upgrades |= swaps[base]
			register_arcane_spells(catalog, upgrades, "[aspect.name]（[variant_name]）")
	return catalog

/datum/z121_golden_finger/proc/known_arcane_spells()
	var/list/known = list()
	for(var/datum/action/cooldown/spell/spell in owner.mind?.spell_list)
		known |= "[spell.type]"
	for(var/datum/action/cooldown/spell/spell in owner.mob_spell_list)
		known |= "[spell.type]"
	return known

/datum/z121_golden_finger/proc/grant_arcane_spell(id)
	var/list/catalog = arcane_spell_catalog()
	if(!(id in catalog))
		return FALSE
	var/datum/mind/learner = owner.mind
	if(!learner || learner.current != owner)
		to_chat(owner, span_warning("当前身体无法学习法术。"))
		return FALSE
	if(id in known_arcane_spells())
		to_chat(owner, span_notice("你已经掌握了这道法术。"))
		return FALSE
	var/spell_path = text2path(id)
	var/datum/action/cooldown/spell/spell = new spell_path
	var/is_fulu = istype(spell, /datum/action/cooldown/spell/z121_fulu)
	if(is_fulu)
		// 符箓随法相授予与收回，由 AddSpell 复核出身、绑定、精通和数量。
		mark_spell_source_aspect(spell, /datum/magic_aspect/z121_fulu)
	learner.AddSpell(spell, owner)
	if(QDELETED(spell) || !(spell in learner.spell_list))
		to_chat(owner, span_warning(is_fulu ? "无法添加这道符箓。请检查符箓法相绑定、选学名额和精通资格。" : "无法添加这道法术。请检查已学法术是否与它互斥。"))
		return FALSE
	if(!is_fulu)
		learner.z121_keep_independent_spell(spell)
	to_chat(owner, span_notice("已学会「[spell.name]」。"))
	return TRUE

/datum/z121_golden_finger/ui_static_data(mob/user)
	if(!can_edit(user))
		return list()
	var/list/traits = list()
	for(var/id in trait_catalog)
		traits += list(list("id" = id, "symbol" = trait_catalog[id]))
	var/list/items = list()
	var/list/catalog = item_catalog()
	for(var/id in catalog)
		var/list/entry = catalog[id]
		items += list(list("id" = id, "name" = entry["name"], "category" = entry["category"]))
	return list("catalog" = traits, "items" = items, "arcaneSpells" = arcane_spell_catalog(), "organCatalog" = organ_catalog_data())

/datum/z121_golden_finger/ui_data(mob/user)
	if(!can_edit(user))
		return list()
	var/list/stats = list()
	for(var/id in MOBSTATS)
		stats += list(list("id" = id, "name" = get_stat_display_name(id), "value" = owner.get_stat(id)))
	var/list/owned = list()
	for(var/trait in owner.status_traits)
		owned += trait
	var/datum/skill_holder/holder = owner.ensure_skills()
	var/list/skills = list()
	for(var/path in SSskills.all_skills)
		var/datum/skill/skill = GetSkillRef(path)
		var/datum/skill/category = skill.abstract_type
		skills += list(list("id" = "[path]", "name" = skill.name, "category" = initial(category.name), "base" = holder.known_skills[skill] || 0, "effective" = holder.get_skill_level(path)))
	var/list/spell_factors = list(
		"charge" = owner.z121_spell_charge_multiplier,
		"damage" = owner.z121_spell_damage_multiplier,
		"cost" = owner.z121_spell_cost_multiplier,
		"cooldown" = owner.z121_spell_cooldown_multiplier,
		"silent" = owner.z121_spell_silent_cast,
	)
	return list(
		"stats" = stats,
		"statCap" = owner.z121_stat_cap(),
		"owned" = owned,
		"skills" = skills,
		"spellFactors" = spell_factors,
		"hasGrandcaster" = owner.mind?.z121_grand_utility_budget > 0,
		"knownArcaneSpells" = known_arcane_spells(),
		"organSlots" = organ_slot_data(),
	)

/datum/z121_golden_finger/proc/set_spell_factor(id, value)
	if(!isnum(value) || !(value >= 0 && value < 1.#INF))
		return FALSE
	switch(id)
		if("charge")
			owner.z121_spell_charge_multiplier = value
		if("damage")
			owner.z121_spell_damage_multiplier = value
		if("cost")
			owner.z121_spell_cost_multiplier = value
		if("cooldown")
			owner.z121_spell_cooldown_multiplier = value
			return TRUE // 法术在下一轮冷却开始时读取倍率。
		if("silent")
			if(!(value in list(FALSE, TRUE)))
				return FALSE
			owner.z121_spell_silent_cast = value
		else
			return FALSE
	owner.z121_update_casting_factors()
	return TRUE

/datum/z121_golden_finger/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !ui || ui.user != usr || !can_edit(usr))
		return
	if(action == "grant_grandcaster")
		if(!grandcaster_apply(owner))
			to_chat(owner, span_warning("当前角色没有可用的意识数据，无法授予大施法者资质。"))
			return FALSE
		to_chat(owner, span_notice("大施法者资质已生效。可用重塑额度为 [owner.mind.get_aspect_reset_remaining()] 点，可用实用法术点为 999 点。"))
		return TRUE
	var/id = params["id"]
	if(!istext(id))
		return FALSE
	var/value = params["value"]
	switch(action)
		if("install_organ")
			return install_organ(id, params["expected"])
		if("grant_arcane_spell")
			return grant_arcane_spell(id)
		if("set_spell_factor")
			return set_spell_factor(id, value)
		if("claim_item")
			return claim_item(id)
		if("set_stat", "step_stat")
			if(!(id in MOBSTATS) || !isnum(value))
				return FALSE
			if(action == "step_stat")
				if(value != 1 && value != -1)
					return FALSE
				value += owner.get_stat(id)
			if(value != round(value) || value < 1 || value > owner.z121_stat_cap())
				return FALSE
			z121_stat_delta(owner, id, value - z121_stat_total(owner, id))
			owner.update_stamina()
			owner.updatehealth()
		if("add_trait")
			if(!(id in trait_catalog) || HAS_TRAIT(owner, id))
				return FALSE
			ADD_TRAIT(owner, id, Z121_GOLDEN_FINGER_SOURCE)
		if("remove_trait")
			if(!HAS_TRAIT(owner, id))
				return FALSE
			var/list/sources = owner.status_traits[id]
			for(var/source in sources.Copy())
				REMOVE_TRAIT(owner, id, source)
		if("set_skill")
			var/path = text2path(id)
			if(!(path in SSskills.all_skills) || !isnum(value) || value != round(value) || value < SKILL_LEVEL_NONE || value > SKILL_LEVEL_LEGENDARY)
				return FALSE
			var/datum/skill_holder/holder = owner.ensure_skills()
			var/datum/skill/skill = GetSkillRef(path)
			if((holder.known_skills[skill] || 0) != value)
				var/list/brackets = holder.get_xp_brackets(value)
				holder.adjust_experience(path, brackets[1] - (holder.skill_experience[skill] || 0), TRUE)
		else
			return FALSE
	return TRUE

#undef GOLDEN_FINGER_CKEY
