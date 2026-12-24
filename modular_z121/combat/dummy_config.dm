// 玩家只能编辑本场人偶的战斗参数。面板和开局复核共用这份目录，不开放管理员的生成器和全图复制。
/datum/z121_practice_config/combat_dummy
	var/preset = "sword_shield"
	var/tier = "skilled"
	var/list/original_stats
	var/list/original_skills
	var/list/original_traits
	var/list/original_equipment
	var/static/list/legendary_traits = list(TRAIT_CRITICAL_RESISTANCE, TRAIT_BLOOD_RESISTANCE, TRAIT_BREADY)
	var/static/list/skill_types = list(
		/datum/skill/combat/swords, /datum/skill/combat/knives, /datum/skill/combat/axes,
		/datum/skill/combat/maces, /datum/skill/combat/polearms, /datum/skill/combat/whipsflails,
		/datum/skill/combat/staves, /datum/skill/combat/shields, /datum/skill/combat/unarmed,
		/datum/skill/misc/athletics)
	var/static/list/allowed_traits = list(
		TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_DODGEEXPERT, TRAIT_DUALWIELDER,
		TRAIT_NOPAINSTUN, TRAIT_CRITICAL_RESISTANCE, TRAIT_FENCERDEXTERITY, TRAIT_STRONGBITE)

/datum/z121_practice_config/combat_dummy/New()
	..()
	if(tier)
		load_preset(preset)

/datum/z121_practice_config/combat_dummy/proc/preset_name()
	return z121_dummy_styles()[preset]["name"]

/datum/z121_practice_config/combat_dummy/proc/tier_name()
	return tier ? z121_dummy_tiers()[tier]["name"] : "不适用"

/datum/z121_practice_config/combat_dummy/proc/opponent_label(ai_name)
	if(!tier)
		return "[ai_name] AI · [preset_name()]"
	return "[ai_name] AI · [tier_name()] · [preset_name()]"

// 只列出可直接用于近战的普通装备，不生成容器、消耗品、任务奖励或带有特殊能力的物品。
/datum/z121_practice_config/combat_dummy/proc/equipment_options()
	return z121_dummy_stock_equipment()

/proc/z121_dummy_stock_equipment()
	var/static/list/options
	if(options)
		return options
	var/list/hand_items = list(
		/obj/item/rogueweapon/sword/short/iron, /obj/item/rogueweapon/sword, /obj/item/rogueweapon/sword/short/falchion,
		/obj/item/rogueweapon/sword/rapier, /obj/item/rogueweapon/sword/long, /obj/item/rogueweapon/greatsword/grenz,
		/obj/item/rogueweapon/huntingknife/idagger, /obj/item/rogueweapon/huntingknife/idagger/steel,
		/obj/item/rogueweapon/stoneaxe/boneaxe, /obj/item/rogueweapon/greataxe,
		/obj/item/rogueweapon/mace/cudgel, /obj/item/rogueweapon/mace, /obj/item/rogueweapon/flail,
		/obj/item/rogueweapon/woodstaff, /obj/item/rogueweapon/spear, /obj/item/rogueweapon/halberd/bardiche,
		/obj/item/rogueweapon/shield/wood, /obj/item/rogueweapon/shield/iron)
	var/list/by_slot = list(
		"-1" = hand_items, "-2" = hand_items,
		"[SLOT_SHIRT]" = list(
			/obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant,
			/obj/item/clothing/suit/roguetown/armor/leather/vest, /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk,
			/obj/item/clothing/suit/roguetown/armor/gambeson/light, /obj/item/clothing/suit/roguetown/armor/gambeson),
		"[SLOT_PANTS]" = list(
			/obj/item/clothing/under/roguetown/loincloth, /obj/item/clothing/under/roguetown/trou/leather,
			/obj/item/clothing/under/roguetown/heavy_leather_pants, /obj/item/clothing/under/roguetown/chainlegs,
			/obj/item/clothing/under/roguetown/chainlegs/iron, /obj/item/clothing/under/roguetown/platelegs),
		"[SLOT_ARMOR]" = list(
			/obj/item/clothing/suit/roguetown/armor/leather, /obj/item/clothing/suit/roguetown/armor/leather/hide,
			/obj/item/clothing/suit/roguetown/armor/leather/heavy, /obj/item/clothing/suit/roguetown/armor/plate,
			/obj/item/clothing/suit/roguetown/armor/chainmail, /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk,
			/obj/item/clothing/suit/roguetown/armor/plate/full/fluted),
		"[SLOT_CLOAK]" = list(/obj/item/clothing/cloak/stabard/black),
		"[SLOT_HEAD]" = list(
			/obj/item/clothing/head/roguetown/helmet/leather, /obj/item/clothing/head/roguetown/helmet/leather/advanced,
			/obj/item/clothing/head/roguetown/helmet/skullcap, /obj/item/clothing/head/roguetown/helmet/heavy/sheriff),
		// 镜像对不宜直接生成的特殊装备使用首项作为替身，保持铁面具在首位。
		"[SLOT_WEAR_MASK]" = list(
			/obj/item/clothing/mask/rogue/facemask, /obj/item/clothing/mask/rogue/facemask/steel,
			/obj/item/clothing/mask/rogue/facemask/padded, /obj/item/clothing/mask/rogue/facemask/leather,
			/obj/item/clothing/mask/rogue/facemask/maille, /obj/item/clothing/mask/rogue/facemask/steel/maille),
		"[SLOT_NECK]" = list(
			/obj/item/clothing/neck/roguetown/coif, /obj/item/clothing/neck/roguetown/leather,
			/obj/item/clothing/neck/roguetown/chaincoif/iron, /obj/item/clothing/neck/roguetown/chaincoif,
			/obj/item/clothing/neck/roguetown/gorget/steel),
		"[SLOT_GLOVES]" = list(
			/obj/item/clothing/gloves/roguetown/leather, /obj/item/clothing/gloves/roguetown/chain,
			/obj/item/clothing/gloves/roguetown/plate),
		"[SLOT_WRISTS]" = list(
			/obj/item/clothing/wrists/roguetown/bracers/leather, /obj/item/clothing/wrists/roguetown/bracers/leather/heavy,
			/obj/item/clothing/wrists/roguetown/bracers/chain, /obj/item/clothing/wrists/roguetown/bracers),
		"[SLOT_SHOES]" = list(
			/obj/item/clothing/shoes/roguetown/boots/leather,
			/obj/item/clothing/shoes/roguetown/gladiator, /obj/item/clothing/shoes/roguetown/boots/leather/reinforced,
			/obj/item/clothing/shoes/roguetown/boots/armor))
	options = list()
	for(var/slot in by_slot)
		var/list/choices = list()
		for(var/obj/item/path as anything in by_slot[slot])
			choices["[path]"] = initial(path.name)
		options[slot] = choices
	return options

/datum/z121_practice_config/combat_dummy/proc/editable_traits()
	if(tier == "legendary")
		return allowed_traits | legendary_traits
	return allowed_traits

/datum/z121_practice_config/combat_dummy/proc/editable_skills()
	return skill_types

/datum/z121_practice_config/combat_dummy/proc/panel_static()
	var/list/species_names = list("[/datum/species/human/northern]" = z121_practice_species()["[/datum/species/human/northern]"])
	var/list/preset_names = list()
	var/list/details = list()
	var/list/styles = z121_dummy_styles()
	var/static/list/armor_names = list("light" = "轻甲", "medium" = "中甲", "heavy" = "重甲")
	for(var/id in styles)
		var/list/style = styles[id]
		preset_names[id] = style["name"]
		details[id] = list("description" = style["description"], "armor" = armor_names[style["route"]])
	var/list/stat_names = list()
	for(var/id in MOBSTATS)
		stat_names[id] = get_stat_display_name(id)
	var/list/options = equipment_options()
	var/list/slots = list()
	for(var/slot in options)
		slots[slot] = z121_practice_slots()[slot]
	return list("presets" = preset_names, "styles" = details, "tiers" = z121_dummy_tiers(), "speciesList" = species_names, "statNames" = stat_names,
		"slots" = slots, "options" = options)

/datum/z121_practice_config/combat_dummy/proc/panel_data()
	var/list/skill_list = list()
	for(var/datum/skill/path as anything in editable_skills())
		var/datum/skill/skill = GetSkillRef(path)
		var/datum/skill/category = skill.abstract_type
		skill_list += list(list("id" = "[path]", "name" = skill.name, "group" = initial(category.name)))
	var/list/trait_list = list()
	for(var/id in editable_traits())
		trait_list += list(list("id" = id, "name" = get_rogue_trait_display(id), "desc" = GLOB.html_tags.Replace(GLOB.roguetraits[id] || "", "")))
	var/list/labels = list()
	var/list/options = equipment_options()
	for(var/slot in equipment)
		if(options[slot])
			labels[slot] = options[slot][equipment[slot]]
	var/list/core = list()
	if(tier == "legendary")
		for(var/id in legendary_traits)
			if(id in traits)
				core += get_rogue_trait_display(id)
	return list("preset" = preset, "tier" = tier, "customized" = is_customized(), "legendaryTraits" = core,
		"mirror" = null, "species" = species_id, "stats" = stats, "skills" = skills,
		"skillList" = skill_list, "traitList" = trait_list, "traits" = traits, "equipment" = equipment, "labels" = labels)

/datum/z121_practice_config/combat_dummy/proc/edit(action, list/params)
	if(action == "reset")
		return load_preset(preset)
	if(!islist(params))
		return "缺少人偶配置。"
	var/id = params["id"]
	var/value = params["value"]
	if(!istext(id))
		return "请选择有效的配置项。"
	switch(action)
		if("stat")
			if(!(id in MOBSTATS) || !z121_role_integer(value, 1, 20))
				return "属性须为 1 到 20 的整数。"
			stats[id] = value
		if("skill")
			if(!(id in skills) || !z121_role_integer(value, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY))
				return "请为列表中的技能选择 0 到 6 级。"
			skills[id] = value
		if("trait")
			if(!(id in editable_traits()))
				return "人偶不支持这项特性。"
			traits ^= list(id)
		if("equip")
			var/list/choices = equipment_options()[id]
			if(!choices || (!isnull(value) && (!istext(value) || !(value in choices))))
				return "请选择该部位可用的装备。"
			if(isnull(value))
				equipment -= id
			else
				equipment[id] = value
		else
			return "人偶不支持这项操作。"
	return null

// 配置从未接收客户端完整列表。生成前再核对整个快照，由父类 prepare 校验实际穿戴、叠穿和双手占用。
/datum/z121_practice_config/combat_dummy/proc/valid_preset()
	return (preset in z121_dummy_styles()) && (tier in z121_dummy_tiers()) && species_id == "[/datum/species/human/northern]"

/datum/z121_practice_config/combat_dummy/proc/valid_item(slot)
	var/list/options = equipment_options()
	return (slot in options) && (equipment[slot] in options[slot])

/datum/z121_practice_config/combat_dummy/proc/valid_trait(id)
	return id in editable_traits()

/datum/z121_practice_config/combat_dummy/proc/validate_config()
	if(!valid_preset() || !(active_hand in list(1, 2)))
		return "人偶配置已失效，请重置。"
	var/list/paths = editable_skills()
	if(length(stats) != length(MOBSTATS) || length(skills) != length(paths))
		return "人偶的属性或技能不完整，请重置。"
	for(var/id in MOBSTATS)
		if(!z121_role_integer(stats[id], 1, 20))
			return "请检查[get_stat_display_name(id)]的数值。"
	for(var/datum/skill/path as anything in paths)
		if(!(path in SSskills.all_skills) || !z121_role_integer(skills["[path]"], SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY))
			return "请检查[initial(path.name)]的等级。"
	for(var/id in traits)
		if(!valid_trait(id))
			return "人偶存在不可用的特性，请重置。"
	for(var/slot in equipment)
		if(!valid_item(slot))
			return "人偶存在不可用的装备，请重置。"
	return null

// 比较开场配置和流派默认值或镜像快照。技能与装备是关联表，不能只比键或依赖编辑顺序。
/proc/z121_dummy_config_matches(list/values, list/baseline)
	if(length(values) != length(baseline))
		return FALSE
	for(var/key in values)
		if(!(key in baseline) || values[key] != baseline[key])
			return FALSE
	return TRUE

/datum/z121_practice_config/combat_dummy/proc/is_customized()
	return active_hand != 2 || !z121_dummy_config_matches(equipment, original_equipment) || attributes_changed()

/datum/z121_practice_config/combat_dummy/proc/attributes_changed()
	return !z121_dummy_config_matches(stats, original_stats) || !z121_dummy_config_matches(skills, original_skills) || \
		length(traits ^ original_traits) > 0
