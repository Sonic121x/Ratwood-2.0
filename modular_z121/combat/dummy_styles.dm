// 流派只定义开场配置，不改变 AI 策略。五项数值依次为力量、速度、体质、意志、感知。
/proc/z121_dummy_styles()
	var/static/list/styles = list(
		"sword_shield" = list("name" = "剑盾流", "description" = "单手剑配盾牌，攻守均衡，擅长盾护反击。", "route" = "heavy",
			"stats" = list(13, 11, 13, 12, 11), "weapon" = /obj/item/rogueweapon/sword, "shield" = TRUE,
			"skilled" = list(TRAIT_MEDIUMARMOR), "elite" = list(TRAIT_HEAVYARMOR), "legendary" = list(TRAIT_NOPAINSTUN)),
		"dual_daggers" = list("name" = "双匕流", "description" = "双手各持一把匕首，快速近身。熟练以上搭配进阶或大师 AI 可发动双持追加。", "route" = "light",
			"stats" = list(11, 15, 10, 11, 13), "weapon" = /obj/item/rogueweapon/huntingknife/idagger,
			"novice" = list(TRAIT_DUALWIELDER), "skilled" = list(TRAIT_DODGEEXPERT), "elite" = list(TRAIT_FENCERDEXTERITY)),
		"rapier" = list("name" = "刺剑流", "description" = "单手持刺剑，依靠灵活闪避和精准突刺抢占先机。", "route" = "light",
			"stats" = list(10, 14, 10, 12, 14), "weapon" = /obj/item/rogueweapon/sword/rapier,
			"skilled" = list(TRAIT_FENCERDEXTERITY), "elite" = list(TRAIT_DODGEEXPERT)),
		"greatsword" = list("name" = "大剑流", "description" = "双手持大剑，以强力斩击造成高额伤害。", "route" = "heavy",
			"stats" = list(15, 10, 13, 12, 10), "weapon" = /obj/item/rogueweapon/greatsword/grenz,
			"skilled" = list(TRAIT_MEDIUMARMOR), "elite" = list(TRAIT_HEAVYARMOR, TRAIT_NOPAINSTUN)),
		"spear" = list("name" = "长枪流", "description" = "利用长矛控制距离，以突刺迎击接近的对手。", "route" = "medium",
			"stats" = list(12, 12, 11, 12, 13), "weapon" = /obj/item/rogueweapon/spear,
			"skilled" = list(TRAIT_MEDIUMARMOR), "elite" = list(TRAIT_NOPAINSTUN)),
		"greataxe" = list("name" = "巨斧流", "description" = "双手持巨斧，以强力劈砍压制重甲对手。", "route" = "medium",
			"stats" = list(16, 10, 12, 12, 10), "weapon" = /obj/item/rogueweapon/greataxe,
			"skilled" = list(TRAIT_MEDIUMARMOR), "elite" = list(TRAIT_NOPAINSTUN)),
		"mace_shield" = list("name" = "锤盾流", "description" = "用盾牌稳住防线，伺机以钉头锤钝击破甲。", "route" = "heavy",
			"stats" = list(14, 9, 15, 12, 10), "weapon" = /obj/item/rogueweapon/mace, "shield" = TRUE,
			"skilled" = list(TRAIT_MEDIUMARMOR), "elite" = list(TRAIT_HEAVYARMOR, TRAIT_CRITICAL_RESISTANCE), "legendary" = list(TRAIT_NOPAINSTUN)),
		"staff" = list("name" = "长棍流", "description" = "持木杖灵活控距，擅长招架反击。", "route" = "light",
			"stats" = list(11, 14, 12, 11, 12), "weapon" = /obj/item/rogueweapon/woodstaff,
			"skilled" = list(TRAIT_DODGEEXPERT), "elite" = list(TRAIT_FENCERDEXTERITY)))
	return styles

// 顺序同时用于面板展示和逐档累积流派特性。
/proc/z121_dummy_tiers()
	var/static/list/tiers = list(
		"novice" = list("name" = "新手", "skill" = 2, "athletics" = 1, "unarmed" = 1, "bonus" = -2),
		"skilled" = list("name" = "熟练", "skill" = 4, "athletics" = 3, "unarmed" = 2, "bonus" = 0),
		"elite" = list("name" = "精英", "skill" = 5, "athletics" = 4, "unarmed" = 3, "bonus" = 2),
		"legendary" = list("name" = "传奇", "skill" = 6, "athletics" = 5, "unarmed" = 4, "bonus" = 4))
	return tiers

/datum/z121_practice_config/combat_dummy/proc/load_preset(id, new_tier = tier)
	var/list/tiers = z121_dummy_tiers()
	if(!istext(id) || !(id in z121_dummy_styles()) || !istext(new_tier) || !(new_tier in tiers))
		return "请选择有效的流派和角色实力。"
	var/list/style = z121_dummy_styles()[id]
	var/list/level = tiers[new_tier]
	preset = id
	tier = new_tier
	species_id = "[/datum/species/human/northern]"
	active_hand = 2
	var/list/base = style["stats"]
	var/static/list/combat_stats = list(STATKEY_STR, STATKEY_SPD, STATKEY_CON, STATKEY_WIL, STATKEY_PER)
	stats = list(STATKEY_INT = 10, STATKEY_LCK = 10)
	for(var/i in 1 to length(combat_stats))
		stats[combat_stats[i]] = clamp(base[i] + level["bonus"], 1, 20)

	traits = list()
	for(var/rank in tiers)
		if(style[rank])
			traits |= style[rank]
		if(rank == tier)
			break
	if(tier == "legendary")
		traits |= legendary_traits

	skills = list()
	for(var/path in skill_types)
		skills["[path]"] = SKILL_LEVEL_NONE
	skills["[/datum/skill/misc/athletics]"] = level["athletics"]
	skills["[/datum/skill/combat/unarmed]"] = level["unarmed"]
	equipment = z121_dummy_armor_loadout(style["route"], tier)
	var/obj/item/rogueweapon/weapon = style["weapon"]
	if(id == "sword_shield" && tier == "novice")
		weapon = /obj/item/rogueweapon/sword/short/iron
	if(id == "dual_daggers")
		if(tier == "elite" || tier == "legendary")
			weapon = /obj/item/rogueweapon/huntingknife/idagger/steel
		equipment["-1"] = weapon
	if(style["shield"])
		skills["[/datum/skill/combat/shields]"] = level["skill"]
		equipment["-1"] = tier == "novice" ? /obj/item/rogueweapon/shield/wood : /obj/item/rogueweapon/shield/iron
	skills["[initial(weapon.associated_skill)]"] = level["skill"]
	equipment["-2"] = weapon
	for(var/slot in equipment)
		equipment[slot] = "[equipment[slot]]"

	// 保留只含标量的默认值快照，手动改回原值也能取消覆盖提示和自定义标记。
	original_stats = stats.Copy()
	original_skills = skills.Copy()
	original_traits = traits.Copy()
	original_equipment = equipment.Copy()
	return null
