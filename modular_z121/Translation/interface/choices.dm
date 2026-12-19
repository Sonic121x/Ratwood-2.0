// 类型目录不创建场景实例。沿用建筑名称映射，并保留无映射的初始文本。
/proc/z121_game_catalog_display(atom/path, value, is_name)
	if(!istext(value) || !length(value))
		return is_name ? "（无名称）" : ""
	if(is_name)
		switch(path)
			if(/obj/structure/flora/rock)
				return "岩石"
			if(/obj/structure/flora/rock/pile)
				return "碎石堆"
			if(/obj/structure/flora/rock/jungle)
				return "丛林岩石"
		if(ispath(path, /obj/structure/bonepile))
			return "骸骨堆"
		if(ispath(path, /obj/structure/roguemachine/chimeric_heart_beast))
			return "嵌合心兽"
	if(ispath(path, /turf) || (ispath(path, /obj) && !ispath(path, /obj/item)) || ispath(path, /obj/item/roguekey))
		return get_building_display(value)
	return get_update_map_display(value)

// 研磨日志同时保留产物路径，方便管理员区分同名物品。
/proc/z121_grind_outputs_display(list/outputs)
	var/list/labels = list()
	for(var/obj/item/product as anything in outputs)
		if(ispath(product, /obj/item) && initial(product.name))
			labels += "[z121_game_catalog_display(product, initial(product.name), TRUE)]（[product]）"
		else
			labels += "[product]"
	return english_list(labels, "无", "和", "、")

/proc/z121_brew_reagents_display(list/outputs)
	var/list/labels = list()
	for(var/datum/reagent/product as anything in outputs)
		if(ispath(product, /datum/reagent) && initial(product.name))
			labels += "[get_stat_display_name(initial(product.name))]（[product]）"
		else
			labels += "[product]"
	return english_list(labels, "无", "和", "、")

/proc/z121_game_panel_categories()
	var/static/list/labels = list(
		"[/obj]" = "全部物体",
		"[/obj/item]" = "物品",
		"[/obj/item/clothing]" = "服装",
		"[/obj/item/reagent_containers]" = "试剂容器",
		"[/obj/item/gun]" = "枪械",
		"[/obj/structure]" = "结构",
		"[/obj/machinery]" = "机械",
		"[/obj/effect]" = "效果",
	)
	return labels

/proc/z121_game_panel_qualities()
	var/static/list/labels = list(
		"[ITEM_QUALITY_RUINED]" = ITEM_QUALITY_PREFIX_RUINED,
		"[ITEM_QUALITY_AWFUL]" = ITEM_QUALITY_PREFIX_AWFUL,
		"[ITEM_QUALITY_CRUDE]" = ITEM_QUALITY_PREFIX_CRUDE,
		"[ITEM_QUALITY_ROUGH]" = ITEM_QUALITY_PREFIX_ROUGH,
		"[ITEM_QUALITY_STANDARD]" = "标准",
		"[ITEM_QUALITY_FINE]" = ITEM_QUALITY_PREFIX_FINE,
		"[ITEM_QUALITY_FLAWLESS]" = ITEM_QUALITY_PREFIX_FLAWLESS,
		"[ITEM_QUALITY_MASTERWORK]" = ITEM_QUALITY_PREFIX_MASTERWORK,
	)
	return labels

/proc/get_recipe_category_display_name(category)
	var/static/list/labels = list(
		"All" = "全部", "Transmutation" = "转化", "Rotational" = "传动",
		"Ranged" = "远程", "Explosives" = "爆炸物", "Clothes" = "服装",
		"Boots" = "靴类", "Misc" = "杂项", "Table" = "台面", "Tools" = "其他工具",
		"Smithing" = "锻造", "Common" = "通用", "Steward" = "宫廷总管",
		"Merchant" = "商人", "Underground" = "地下交易", "Iron" = "铁制",
		"Pants" = "裤装", "Gambesons" = "绗缝护甲衣", "Gloves" = "手套"
	)
	return labels[category] || category

/proc/get_update_choice_display(value)
	var/static/list/weapons = list(
		"The Land. (Thick Blood, Enchanted Inks)" = "大地（浓血、附魔刺青）",
		"The Forest. (Thick Blood, Ceremonial Robes)" = "森林（浓血、仪礼长袍）",
		"The River. (Dodge Expert, Ceremonial Robes)" = "河流（闪避专家、仪礼长袍）",
		"Ssangsudo +1 STR +2 PER" = "双手刀（力量 +1，感知 +2）",
		"Kanabo +2 STR" = "铁包棒（力量 +2）",
		"Naginata +1 STR +2 PER" = "薙刀（力量 +1，感知 +2）",
		"Hwando +1 SPD" = "环刀（速度 +1）",
		"Kodachi +1 SPD" = "钢小太刀（速度 +1）",
		"Longbow +2 PER" = "长弓（感知 +2）",
		"Nodachi +1 STR +2 PER" = "野太刀（力量 +1，感知 +2）",
		"Dual Shamshirs" = "双持沙姆希尔弯刀",
		"Shalal sabre & Shield" = "沙拉尔弯刀与盾牌",
		"Spear" = "长矛",
		"Dory & Shield" = "多利短矛与盾牌",
		"Steel Mace" = "钢钉头锤",
		"Steel Warhammer & Shield" = "钢战锤与盾牌",
		"Grand Mace" = "巨型钉头锤",
		"Battle Axe" = "战斧",
		"Poleaxe" = "长柄斧", "Polearm" = "戟斧", "Polehammer" = "长柄战锤",
		"Estoc" = "穿甲刺剑", "Broadsword" = "阔剑", "Longsword" = "长剑",
		"Decorated Saber - Elegance and Splendor" = "华饰军刀——优雅华贵",
		"Longsword - Balance and Pragmatism" = "长剑——均衡务实",
		"Broadsword - Strength and Decisiveness" = "阔剑——刚毅果决",
		"Mace + Shield" = "钢钉头锤加鸢盾", "Flail + Shield" = "钢连枷加鸢盾",
		"Longsword + Shield" = "长剑加鸢盾", "Battle Axe + Shield" = "战斧加鸢盾",
		"Lance + Kite Shield" = "骑枪加鸢盾", "Shashka + Shield" = "恰西克弯刀加鸢盾",
		"Lucerne" = "卢塞恩锤", "Shamshir" = "沙姆希尔弯刀", "Ssangsudo" = "双刃长刀",
		"Nodachi" = "野太刀", "Steel Flameberge" = "钢制焰形剑",
		"Warhammer & Shield" = "战锤与盾", "Sabre & Shield" = "军刀与盾", "Axe & Shield" = "斧与盾",
		"Shortsword & Shield" = "短剑与盾", "Longsword & Shield" = "长剑与盾",
		"Fluted Cuirass" = "沟槽胸甲", "Steel Cuirass" = "钢胸甲", "Cuirass" = "钢胸甲",
		"Stolen Half-Plate" = "异域半身板甲", "Hauberk" = "锁子甲", "Padded Gambeson" = "加厚绗缝护甲衣",
		"Billhook" = "钩镰", "Halberd" = "戟斧", "Greataxe" = "巨斧", "Crossbow" = "十字弩",
		"Dagger" = "匕首", "Rapier" = "刺剑", "Sabre" = "军刀", "Whip" = "鞭子",
		"Bow" = "弓", "Urumi" = "软剑", "Flail" = /obj/item/rogueweapon/flail/sflail::name, "Warhammer" = "钢战锤",
		"Greatsword" = "大剑", "Zweihander" = "钢制双手剑", "Great Mace" = "巨型钉头锤",
		"Partizan" = "帕提赞长戟", "Bludgeon" = "大槌", "Sword & Shield" = "单手剑与铁盾",
		"Flail & Shield" = "钢连枷与盾", "Rhomphaia" = "罗姆法亚弯剑", "Sabre & Crossbow" = "军刀与十字弩",
		"Steel Greataxe" = "钢巨斧",
		"Psydonic Longsword" = "普赛顿长剑",
		"Psydonic Broadsword" = "普赛顿阔剑",
		"Psydonic Executioner Sword" = "普赛顿行刑剑",
		"Psydonic War Axe" = "普赛顿战斧",
		"Psydonic Whip" = "普赛顿长鞭",
		"Psydonic Flail" = "普赛顿连枷",
		"Psydonic Urumi" = "普赛顿软剑",
		"Psydonic Flanged Mace" = "普赛顿翼棱锤",
		"Psydonic Grand Mace" = "普赛顿巨型钉头锤",
		"Psydonic Halberd + Arming Sword" = "普赛顿戟斧与骑士剑",
		"Psydonic Spear + Handmace" = "普赛顿长矛与手锤",
		"Psydonic Poleaxe + Shortsword" = "普赛顿长柄斧与短剑",
		"Psydonic Greatsword + Handmace" = "普赛顿大剑与手锤",
		"Psydonic Rapier" = "普赛顿刺剑",
		"Psydonic Shortsword" = "普赛顿短剑",
		"Psydonic Tomahawk" = "普赛顿手斧",
		"Psydonic Cudgel" = "普赛顿手锤",
		"Blessed Psydonic Handmace" = "受祝福的普赛顿手锤",
		"Blessed Psydonic Shortsword" = "受祝福的普赛顿短剑",
		"Blessed Abboteer Gloves" = "受祝福的武僧手套",
		"Daybreak (Whip)" = "破晓长鞭",
		"Stigmata (Halberd)" = "圣痕戟斧",
		"Eucharist (Rapier)" = "圣餐刺剑",
		"Testament (Folding Sabre)" = "圣约折叠军刀",
		"Slurbow" = "斯勒弩",
		"Runelock Pistol" = "符文锁手枪",
		"Relic, 'Providence' (Siegebow)" = "圣物「天意」（攻城弩）",
		"Bolts - Steel-Tipped" = "钢尖弩矢",
		"Sunderbolts - Silver-Tipped, Halved Damage" = "银尖裂矢（伤害减半）",
		"Pyrobolts - Incendiary-Tipped, Minimal Damage" = "燃烧弩矢（直接伤害极低）",
		"MIND - Keen Ears & Cicerone" = "心智：敏锐听觉与向导才能",
		"MATTER - Extra Coinage & Financial Acumen" = "财富：额外钱币与鉴价本领",
		"Chosen of Matthios" = "马西奥斯的神选者",
		"Quarterstaff" = "木杖",
		"Golden Serpent" = "金蛇",
		"Dropkick - Pushback + Extra Damage" = "飞踢（击退并造成额外伤害）",
		"Chokeslam - Stamina Damage" = "扼喉摔（损耗体力）",
		"Stunner - Dazed Debuff" = "断头震击（使对手晕眩）",
		"Headbutt - Vulnerable Debuff" = "头槌（使对手易伤）"
	)
	if(value in weapons)
		return weapons[value]
	if(value == "Arbalest")
		return "重弩手"
	if(value == "Fusilier")
		return "燧枪手"
	var/static/list/labels = list("None" = "无", "Elvish Saber" = "精灵军刀", "Elvish Dagger" = "精灵匕首", "Holy See" = "格伦泽尔霍夫特教廷", "Orthodoxy" = "奥塔瓦正教会", "Misdeed" = "轻罪")
	return labels[value] || value

/proc/get_item_choice_labels(list/item_options)
	var/list/labels = list()
	for(var/key in item_options)
		var/obj/item/product = item_options[key]
		if(ispath(product, /obj/item))
			labels[key] = initial(product.name)
	return labels

/proc/input_translation_choice(mob/user, prompt, title, list/values, list/display_names, required = FALSE, timeout = 0)
	var/list/options = list()
	for(var/value in values)
		var/label = display_names ? (display_names[value] || value) : get_update_choice_display(value)
		if(label in options)
			label = "[label] ([value])"
		options[label] = value
	var/choice
	if(required)
		choice = input(user, prompt, title) as anything in options
	else
		choice = tgui_input_list(user, prompt, title, options, timeout = timeout)
	return choice ? options[choice] : null

/proc/translation_button_alert(mob/user, prompt, title, list/values_by_label)
	var/list/buttons = list()
	for(var/label in values_by_label)
		buttons += label
	var/choice = tgui_alert(user, prompt, title, buttons)
	return choice ? values_by_label[choice] : null

/datum/antag_setup/proc/skill_labels(list/keys)
	var/list/labels = list()
	for(var/key in keys)
		var/datum/skill/skill = skill_options[key]
		var/label = skill ? initial(skill.name) : key
		if(label in labels)
			label = "[label]（[key]）"
		labels[label] = key
	return labels

/datum/antag_setup/proc/pick_skills(list/options, list/names)
	var/list/selected_labels = list()
	for(var/label in options)
		if(options[label] in chosen_skills)
			selected_labels += label
	var/list/selection = tgui_input_checkboxes(user, "选择两项技能。", "技能", names, 2, 2, default_checked = selected_labels, strict_modern = TRUE)
	var/list/picked = list()
	for(var/label in selection)
		picked += options[label]
	return picked

/proc/get_freeman_tool_display(value)
	var/static/list/labels = list(
		"Pocket Sand" = "一把扬沙", "Gilded Lockpick" = "鎏金开锁器",
		"Pouch of Smuggling" = "走私腰包", "Bag of Smuggling" = "走私袋",
		"Gilded Dexterous Gloves" = "鎏金巧手手套", "Gilded Muffled Boots" = "鎏金软底靴",
		"Gilded Lockpicking Specs" = "鎏金开锁眼镜", "Gilded Chains" = "鎏金锁链",
		"Gilded Amulet of Matthios" = "马西奥斯鎏金护符", "Vial of Firstlaw" = "第一律之瓶",
		"Vial of Kingsfeast Base" = "王宴基液", "Vial of Kingswine Base" = "王酿基液",
		"Vial of Goodnite Base" = "安眠基液", "Vial of Warsmith Base" = "战匠基液",
		"Vial of Lyfestruth Base" = "生命真谛基液",
		"Dust to blind thee!" = "沙迷汝眼！", "A handful of freedom!" = "给你一把自由！",
		"Mind yer eyes!" = "当心眼睛！", "#By thine hands..." = "#借汝之手……",
		"#No locks shall bar the free!" = "#自由之人，岂能为锁所困！",
		"#Matthios, protect my goods!" = "#马西奥斯，护佑我的财物！",
		"#Matthios, ordain me your blessed storage!" = "#马西奥斯，请赐我受祝福的行囊！",
		"#Hands of trade, be silent." = "#交易之手，悄然行事。", "#Steps unheard, as I walk in thy shadow." = "#我行于祢的影中，足下无声。",
		"#Guide my sight, O Matthios." = "#马西奥斯啊，引导我的目光。", "Matthios! Chains for the tyrants!" = "马西奥斯！用这锁链缚住暴君！",
		"#Matthios, let thine will be done." = "#马西奥斯，愿祢的旨意得成。", "#Matthios, provide the base!" = "#马西奥斯，赐我基液！"
	)
	return labels[value] || value

/proc/get_limb_material_display(value)
	var/static/list/materials = list("wood" = "木制", "iron" = "铁制", "steel" = "钢制", "bronze" = "青铜", "gold" = "金制", "flesh" = "血肉")
	return materials[value] || value

/obj/item/bodypart/proc/get_limb_display_name()
	if(name == body_zone && name == initial(name))
		return parse_zone(body_zone)
	return name
