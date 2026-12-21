/obj/item/recipe_book/z121_customization
	name = "角色养成指南"
	chapter_name = "角色养成"
	library_section = LIBRARY_SECTION_GUIDES
	can_spawn = FALSE
	encyclopedia_only = TRUE

// 与创角菜单共用可选目录。保留类型键，防止同名选项覆盖互斥关系。
/datum/z121_character_catalog/proc/collect_choices()
	for(var/path in GLOB.virtues)
		var/datum/virtue/virtue = GLOB.virtues[path]
		if(virtue.name && path != /datum/virtue/none)
			choice_names[path] = virtue.name
	for(var/path in GLOB.quirks)
		var/datum/quirk/quirk = GLOB.quirks[path]
		if(quirk.name && path != /datum/quirk/none)
			choice_names[path] = quirk.name
	var/list/vices = get_character_flaw_options()
	for(var/label in vices)
		choice_names[vices[label]] = label
	choice_names[/datum/charflaw/noflaw] = "无缺陷（-3 凯旋）"
	// 美德组合也会命中其他选项对组合成员的限制。
	var/list/packs = list()
	for(var/path in choice_names)
		if(ispath(path, /datum/virtue/pack))
			var/datum/virtue/pack/pack = GLOB.virtues[path]
			for(var/member in pack.granted_virtues)
				remember(packs, member, path)
	for(var/path in choice_names)
		if(ispath(path, /datum/charflaw))
			var/datum/charflaw/vice = GLOB.charflaw_singletons[path]
			connect_conflicts(path, vice.incompatible_vices)
			continue
		var/datum/customization_trait/option = GLOB.virtues[path] || GLOB.quirks[path]
		connect_conflicts(path, option.incompatible_virtues)
		for(var/other in option.incompatible_virtues)
			connect_conflicts(path, packs[other])
		connect_conflicts(path, option.incompatible_quirks)
		connect_conflicts(path, option.incompatible_vices)

/datum/z121_character_catalog/proc/connect_conflicts(path, list/others)
	for(var/other in others)
		if(path == other || !choice_names[other])
			continue
		remember(conflicts, path, choice_names[other])
		remember(conflicts, other, choice_names[path])

// 有些本地美德用 apply_to_human 赋予特性，没有静态 added_traits。
/datum/z121_character_catalog/proc/choice_traits(datum/customization_trait/option)
	var/list/ids = list()
	if(length(option.added_traits))
		ids |= option.added_traits
	switch(option.type)
		if(/datum/virtue/utility/genius)
			ids |= TRAIT_GENIUS
		if(/datum/virtue/utility/life_potential)
			ids |= TRAIT_LIFE_POTENTIAL
		if(/datum/virtue/utility/distortion_variant)
			ids |= TRAIT_DISTORTION_VARIANT
		if(/datum/virtue/utility/ancient_creation)
			ids |= list(TRAIT_ANCIENT_EXISTENCE, TRAIT_SMITHING_EXPERT, TRAIT_HOMESTEAD_EXPERT, TRAIT_SEWING_EXPERT, TRAIT_SURVIVAL_EXPERT, TRAIT_ALCHEMY_EXPERT)
		if(/datum/virtue/succubus/bloodline)
			ids |= list(TRAIT_SUCCUBUS_BLOODLINE, TRAIT_BEAUTIFUL, TRAIT_GOODLOVER)
		if(/datum/virtue/utility/serpent_belly)
			ids |= "蛇腹者"
	return ids

/datum/z121_character_catalog/proc/write_choices(datum/z121_guide_index/index)
	var/rules = z121_guide_section("选择美德", "<p>选择一项美德。使用「德能」属性包可以再选一项，两个位置不能选择同一项。美德组合按整包计费，查看组合内的各项美德可了解具体效果。</p>")
	rules += z121_guide_section("用恶习换取怪癖", "<p>最多选择 [VICE_SLOTS] 项恶习。「无缺陷」和「随机或无缺陷」只能单独选择。把适合当前身体的恶习点值相加，再扣去其中最低的点值，最多扣 1 点。两项各值 1 点的恶习共提供 1 点，一项值 2 点的恶习也能提供 1 点。</p><p>每个怪癖只能选择一次。特质点不足时，每缺 1 点需要额外支付 2 点凯旋。</p>")
	rules += z121_guide_section("选择限制", "<p>种族、身体、职业和已选项目都会影响可选范围。装有义肢的选项还需要相应的身体部位。更改角色背景后，请重新检查可选项和点数。</p>")
	index.add_guide(/obj/item/recipe_book/z121_customization, "custom:rules", "美德、怪癖与恶习的选择规则", "创角说明", rules, "特质点|点数|凯旋|德能|互斥|美德组合")
	var/list/counts = list()
	for(var/path in choice_names)
		var/category
		var/body
		var/list/keywords = list()
		if(ispath(path, /datum/charflaw))
			category = "恶习"
			var/datum/charflaw/vice = GLOB.charflaw_singletons[path]
			body = prose(vice.desc)
			keywords += vice.name
			if(path == /datum/charflaw/randflaw || path == /datum/charflaw/noflaw)
				body += "<p>只能单独选择，不提供可用的特质点。</p>"
			else
				body += "<p>点值为 [vice.point_value]。总点数的扣减规则见「美德、怪癖与恶习的选择规则」。</p>"
			if(vice.configurable)
				body += "<p>选中后可在创角界面调整设置。</p>"
			var/trait_id = vice.name
			if(path == /datum/charflaw/weak_heart)
				trait_id = TRAIT_WEAK_HEART
				body += "<p>构装体和无血种族无法选择此项。</p>"
			if(GLOB.roguetraits[trait_id])
				remember(trait_sources, trait_id, "恶习 · [choice_names[path]]")
		else
			var/datum/customization_trait/option = GLOB.virtues[path] || GLOB.quirks[path]
			category = istype(option, /datum/virtue) ? "美德" : "怪癖"
			body = choice_body(option, category, keywords)
		body += lines("互斥选项", conflicts[path])
		body += lines("受限的种族或职业", choice_limits[path])
		if(length(conflicts[path]))
			keywords |= conflicts[path]
		var/title = avoid_assoc_duplicate_keys(choice_names[path], counts)
		index.add_guide(/obj/item/recipe_book/z121_customization, "custom:[path]", title, category, body, keywords.Join("|"))

/datum/z121_character_catalog/proc/choice_body(datum/customization_trait/option, category, list/keywords)
	var/body = prose(option.desc) + prose(option.custom_text)
	var/configurable = FALSE
	if(istype(option, /datum/quirk))
		var/datum/quirk/quirk = option
		body += "<p>消耗 [quirk.point_cost] 点特质点。</p>"
		body += prose(quirk.warning_text)
		body += lines("限定种族", races(quirk.allowed_species))
		configurable = quirk.configurable
	else
		var/datum/virtue/virtue = option
		configurable = virtue.configurable
		// 有偿美德的说明已在创建时追加费用。
		if(!virtue.triumph_cost)
			body += "<p>无需消耗凯旋。</p>"
		if(istype(virtue, /datum/virtue/pack))
			var/datum/virtue/pack/pack = virtue
			var/list/members = list()
			for(var/path in pack.granted_virtues)
				if(choice_names[path])
					members += choice_names[path]
			body += lines("组合内的美德", members)
			keywords |= members
	if(configurable)
		body += "<p>选中后可在创角界面调整设置。</p>"
	if(length(option.fitted_prosthetics))
		body += "<p>需要能安装对应义肢的身体。</p>"
	var/list/perks = traits(choice_traits(option), "[category] · [option.name]")
	keywords |= perks
	body += lines("获得特性", perks)
	body += lines("拥有以下特性时不生效", traits(option.incompatible_traits))
	body += stats(option.added_stats)
	body += skills(option.added_skills, TRUE)
	body += extras(option.added_languages, option.added_stashed_items)
	return body
