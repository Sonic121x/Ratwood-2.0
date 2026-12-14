// 玩家只能编辑本场人偶的战斗参数。面板和开局复核共用这份目录，不开放管理员的生成器和全图复制。
/datum/z121_practice_config/combat_dummy
	var/preset
	var/static/list/preset_names = list(
		"highwayman" = "拦路强盗",
		"footsoldier" = "兽人步兵",
		"marauder" = "兽人掠夺者",
		"berserker" = "兽人狂战士",
		"warlord" = "兽人军阀",
		"knight" = "癫狂骑士")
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
	load_preset("highwayman")

/datum/z121_practice_config/combat_dummy/proc/preset_name()
	return preset_names[preset]

/datum/z121_practice_config/combat_dummy/proc/preset_species()
	return (preset == "highwayman" || preset == "knight") ? /datum/species/human/northern : /datum/species/orc

// 只列出可直接用于近战的普通装备，不生成容器、消耗品、任务奖励或带有特殊能力的物品。
/datum/z121_practice_config/combat_dummy/proc/equipment_options()
	return z121_dummy_stock_equipment()

/proc/z121_dummy_stock_equipment()
	var/static/list/options
	if(options)
		return options
	var/list/hand_items = list(
		/obj/item/rogueweapon/sword/short/iron, /obj/item/rogueweapon/sword/short/falchion,
		/obj/item/rogueweapon/sword/rapier, /obj/item/rogueweapon/sword/long, /obj/item/rogueweapon/greatsword/grenz,
		/obj/item/rogueweapon/huntingknife/idagger, /obj/item/rogueweapon/stoneaxe/boneaxe, /obj/item/rogueweapon/greataxe,
		/obj/item/rogueweapon/mace/cudgel, /obj/item/rogueweapon/mace, /obj/item/rogueweapon/flail,
		/obj/item/rogueweapon/woodstaff, /obj/item/rogueweapon/spear, /obj/item/rogueweapon/halberd/bardiche,
		/obj/item/rogueweapon/shield/wood, /obj/item/rogueweapon/shield/iron)
	var/list/by_slot = list(
		"-1" = hand_items, "-2" = hand_items,
		"[SLOT_SHIRT]" = list(
			/obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant,
			/obj/item/clothing/suit/roguetown/armor/gambeson/light, /obj/item/clothing/suit/roguetown/armor/gambeson),
		"[SLOT_PANTS]" = list(
			/obj/item/clothing/under/roguetown/loincloth, /obj/item/clothing/under/roguetown/trou/leather,
			/obj/item/clothing/under/roguetown/chainlegs/iron, /obj/item/clothing/under/roguetown/platelegs),
		"[SLOT_ARMOR]" = list(
			/obj/item/clothing/suit/roguetown/armor/leather, /obj/item/clothing/suit/roguetown/armor/leather/hide,
			/obj/item/clothing/suit/roguetown/armor/chainmail, /obj/item/clothing/suit/roguetown/armor/plate/full/fluted),
		"[SLOT_CLOAK]" = list(/obj/item/clothing/cloak/stabard/black),
		"[SLOT_HEAD]" = list(
			/obj/item/clothing/head/roguetown/helmet/leather, /obj/item/clothing/head/roguetown/helmet/skullcap,
			/obj/item/clothing/head/roguetown/helmet/heavy/sheriff),
		"[SLOT_WEAR_MASK]" = list(/obj/item/clothing/mask/rogue/facemask, /obj/item/clothing/mask/rogue/facemask/steel),
		"[SLOT_NECK]" = list(
			/obj/item/clothing/neck/roguetown/coif, /obj/item/clothing/neck/roguetown/chaincoif/iron,
			/obj/item/clothing/neck/roguetown/gorget/steel),
		"[SLOT_GLOVES]" = list(/obj/item/clothing/gloves/roguetown/leather, /obj/item/clothing/gloves/roguetown/plate),
		"[SLOT_WRISTS]" = list(
			/obj/item/clothing/wrists/roguetown/bracers/leather, /obj/item/clothing/wrists/roguetown/bracers/leather/heavy,
			/obj/item/clothing/wrists/roguetown/bracers),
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
	return allowed_traits

/datum/z121_practice_config/combat_dummy/proc/editable_skills()
	return skill_types

/datum/z121_practice_config/combat_dummy/proc/panel_static()
	var/list/species_names = list()
	for(var/datum/species/race as anything in list(/datum/species/human/northern, /datum/species/orc))
		species_names["[race]"] = get_species_display_name(initial(race.name))
	var/list/stat_names = list()
	for(var/id in MOBSTATS)
		stat_names[id] = get_stat_display_name(id)
	var/list/options = equipment_options()
	var/list/slots = list()
	for(var/slot in options)
		slots[slot] = z121_practice_slots()[slot]
	return list("presets" = preset_names, "speciesList" = species_names, "statNames" = stat_names,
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
	return list("preset" = preset, "mirror" = null, "species" = species_id, "stats" = stats, "skills" = skills,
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
	return (preset in preset_names) && species_id == "[preset_species()]"

/datum/z121_practice_config/combat_dummy/proc/valid_item(slot)
	var/list/options = equipment_options()
	return (slot in options) && (equipment[slot] in options[slot])

/datum/z121_practice_config/combat_dummy/proc/validate_config()
	if(!valid_preset() || !(active_hand in list(1, 2)))
		return "人偶模板已失效，请重置。"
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
		if(!(id in editable_traits()))
			return "人偶存在不可用的特性，请重置。"
	for(var/slot in equipment)
		if(!valid_item(slot))
			return "人偶存在不可用的装备，请重置。"
	return null

/datum/z121_practice_config/combat_dummy/proc/set_attributes(strength, speed, constitution, willpower, intelligence, perception = 10)
	stats = list(STATKEY_STR = strength, STATKEY_PER = perception, STATKEY_INT = intelligence,
		STATKEY_CON = constitution, STATKEY_WIL = willpower, STATKEY_SPD = speed, STATKEY_LCK = 10)

/datum/z121_practice_config/combat_dummy/proc/train_skills(level, list/paths)
	for(var/path in paths)
		skills["[path]"] = level

// 只取原生 NPC 的战斗数据。固定随机分支，不运行 after_creation、发放财物或召唤随从。
/datum/z121_practice_config/combat_dummy/proc/load_preset(id)
	if(!(id in preset_names))
		return "请选择有效的人形野怪模板。"
	preset = id
	species_id = "[preset_species()]"
	active_hand = 1
	traits = list()
	skills = list()
	for(var/path in skill_types)
		skills["[path]"] = SKILL_LEVEL_NONE
	equipment = list()
	// orc/orc_outfits.dm 中兽人各分支共有的训练数据。
	if(preset_species() == /datum/species/orc)
		skills["[/datum/skill/misc/athletics]"] = 4
		skills["[/datum/skill/combat/shields]"] = 2
		equipment["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/leather
		equipment["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/leather
		if(id != "footsoldier")
			equipment["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/armor/gambeson/light
			equipment["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/chainlegs/iron
			equipment["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/chainmail
			equipment["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/coif
			equipment["[SLOT_WEAR_MASK]"] = /obj/item/clothing/mask/rogue/facemask
			equipment["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	switch(id)
		if("highwayman")
			// soldiers/highwayman.dm，力量 12–14、体质 10–12 均取中值。
			set_attributes(13, 11, 11, 13, 10)
			train_skills(2, list(/datum/skill/combat/polearms, /datum/skill/combat/maces, /datum/skill/combat/axes,
				/datum/skill/combat/swords, /datum/skill/combat/knives, /datum/skill/combat/shields, /datum/skill/combat/unarmed))
			traits += TRAIT_MEDIUMARMOR
			active_hand = 2
			equipment["-2"] = /obj/item/rogueweapon/sword/short/iron
			equipment["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant
			equipment["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/trou/leather
			equipment["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/leather
			equipment["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/leather
			equipment["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/coif
			equipment["[SLOT_GLOVES]"] = /obj/item/clothing/gloves/roguetown/leather
			equipment["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/leather
			equipment["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/leather
		if("footsoldier")
			set_attributes(11, 8, 11, 11, 4)
			train_skills(2, list(/datum/skill/combat/polearms, /datum/skill/combat/axes, /datum/skill/combat/unarmed))
			equipment["-1"] = /obj/item/rogueweapon/stoneaxe/boneaxe
			equipment["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/leather/hide
			equipment["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/loincloth
			equipment["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/gladiator
		if("marauder")
			set_attributes(12, 8, 12, 10, 4)
			train_skills(3, list(/datum/skill/combat/polearms, /datum/skill/combat/swords, /datum/skill/combat/axes,
				/datum/skill/combat/maces, /datum/skill/combat/unarmed))
			traits += TRAIT_MEDIUMARMOR
			equipment["-1"] = /obj/item/rogueweapon/sword/short/falchion
			equipment["-2"] = /obj/item/rogueweapon/shield/wood
		if("berserker")
			set_attributes(13, 10, 12, 12, 1)
			train_skills(3, list(/datum/skill/combat/knives, /datum/skill/combat/unarmed))
			traits += list(TRAIT_NOPAINSTUN, TRAIT_CRITICAL_RESISTANCE)
			equipment["-1"] = /obj/item/rogueweapon/huntingknife/idagger
			equipment["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/leather/hide
			equipment["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/trou/leather
		if("warlord")
			set_attributes(14, 10, 12, 12, 1)
			train_skills(4, list(/datum/skill/combat/polearms, /datum/skill/combat/swords, /datum/skill/combat/axes,
				/datum/skill/combat/maces, /datum/skill/combat/unarmed))
			skills["[/datum/skill/combat/shields]"] = 3
			traits += TRAIT_HEAVYARMOR
			equipment["-1"] = /obj/item/rogueweapon/halberd/bardiche
			equipment["[SLOT_SHIRT]"] = /obj/item/clothing/suit/roguetown/armor/gambeson
			equipment["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
			equipment["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/skullcap
			equipment["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/chaincoif/iron
		if("knight")
			// deranged_knight.dm 的 hedge_knight 分支，去掉腰包和挂件。
			set_attributes(15, 14, 15, 14, 12, 12)
			train_skills(4, list(/datum/skill/combat/whipsflails, /datum/skill/combat/polearms, /datum/skill/combat/maces,
				/datum/skill/combat/axes, /datum/skill/combat/swords, /datum/skill/combat/shields, /datum/skill/combat/unarmed))
			traits += TRAIT_HEAVYARMOR
			active_hand = 2
			equipment["-2"] = /obj/item/rogueweapon/greatsword/grenz
			equipment["[SLOT_ARMOR]"] = /obj/item/clothing/suit/roguetown/armor/plate/full/fluted
			equipment["[SLOT_PANTS]"] = /obj/item/clothing/under/roguetown/platelegs
			equipment["[SLOT_SHOES]"] = /obj/item/clothing/shoes/roguetown/boots/armor
			equipment["[SLOT_GLOVES]"] = /obj/item/clothing/gloves/roguetown/plate
			equipment["[SLOT_HEAD]"] = /obj/item/clothing/head/roguetown/helmet/heavy/sheriff
			equipment["[SLOT_NECK]"] = /obj/item/clothing/neck/roguetown/gorget/steel
			equipment["[SLOT_WEAR_MASK]"] = /obj/item/clothing/mask/rogue/facemask/steel
			equipment["[SLOT_WRISTS]"] = /obj/item/clothing/wrists/roguetown/bracers
			equipment["[SLOT_CLOAK]"] = /obj/item/clothing/cloak/stabard/black
	for(var/slot in equipment)
		equipment[slot] = "[equipment[slot]]"
	return null
