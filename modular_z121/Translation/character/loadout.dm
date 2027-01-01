/proc/input_crocs_assassin_weapon(mob/user, list/values)
	var/static/list/names = list(
		"Slurbow" = "镀金卓尔弩", "Shortbow" = "短弓", "Dual Daggers" = "双持獠牙匕首",
		"Dual Hookswords" = "双持卓尔钩镰刀", "Dual Falx" = "双持潜猎者镰刃",
		"Dual Sabers" = "双持潜猎者军刀", "Dual Shotel" = "双持卓尔绍特尔弯刀",
		"Dual Whips - 10 STR Min" = "双持鞭吻 - 最低力量 10", "Dual Urumi - 10 STR Min" = "双持卓尔软剑 - 最低力量 10"
	)
	return input_translation_choice(user, "选择你的武器。", "你如何取人性命？", values, names, TRUE)

/proc/input_warrior_weapon_display(mob/user, list/values)
	var/static/list/names = build_warrior_weapon_labels()
	return input_translation_choice(user, "选择你的武器。", "执兵而起", values, names, TRUE)

// 分开构建配装译名表，避免超过 DM 全局初始化过程的大小上限。
/proc/build_warrior_weapon_labels()
	return list(
		"Short Sword & Iron Shield" = "钢短剑与铁盾", "Arming Sword & Wood Shield" = "单手剑与木盾",
		"Longsword & +1 Wrestling" = "长剑（摔跤 +1）", "Broadsword & +1 Wrestling" = "钢制阔剑（摔跤 +1）",
		"Battle Axe & Wood Shield" = "战斧与木盾", "Mace & Iron Shield" = "钢钉头锤与铁盾",
		"Flail & Iron Shield" = "钢连枷与铁盾", "Billhook" = "钩镰枪", "Greatflail" = "民兵长连枷",
		"Rapier & Parrying Dagger" = "刺剑与钢制格挡匕首", "Sabre & Buckler" = "军刀与小圆盾",
		"Messer & Buckler" = "决斗猎剑与小圆盾", "Dagger & Parrying Dagger" = "钢匕首与钢制格挡匕首",
		"Dual Wield Shortswords" = "双持钢短剑", "Heavy Dagger & +1 Unarmed" = "赛克斯短刀（徒手 +1）"
	)

/proc/input_heavy_knight_weapon_display(mob/user, list/values)
	var/list/names = list(
		"Greatsword" = /obj/item/rogueweapon/greatsword::name, "Zweihander" = /obj/item/rogueweapon/greatsword/grenz::name,
		"Great Mace" = /obj/item/rogueweapon/mace/goden/steel::name, "Battle Axe" = /obj/item/rogueweapon/stoneaxe/battle::name,
		"Greataxe" = /obj/item/rogueweapon/greataxe/steel::name, "Poleaxe" = /obj/item/rogueweapon/greataxe/poleaxe::name,
		"Estoc" = /obj/item/rogueweapon/estoc::name, "Lucerne" = /obj/item/rogueweapon/eaglebeak::name,
		"Partizan" = /obj/item/rogueweapon/spear/partizan::name
	)
	return input_translation_choice(user, "选择你的武器。", "整备武装", values, names, TRUE)

/proc/input_garrison_loadout_display(mob/user, list/values, prompt, title)
	var/static/list/names = build_garrison_loadout_labels()
	return input_translation_choice(user, prompt, title, values, names, TRUE)

/proc/build_garrison_loadout_labels()
	return list(
		"Warhammer & Shield" = "战锤与铁盾", "Axe & Shield" = "钢斧与铁盾", "Halberd" = "戟斧",
		"Greataxe" = "巨斧", "Poleaxe" = "钢制长柄斧", "Shortsword" = "铁短剑与铁盾",
		"Flail" = "钢连枷", "Warhammer" = "钢战锤",
		"Rapier + Longbow" = "刺剑与紫杉长弓", "Estoc + Recurve Bow" = "穿甲刺剑与反曲弓",
		"Sabre + Buckler" = "军刀与小圆盾", "Whip + Crossbow" = "皮鞭与十字弩", "Urumi + Buckler" = "软剑与小圆盾",
		"Light Coat" = "硬化皮大衣", "Light Brigandine" = "轻型板甲衣", "Medium Cuirass" = "沟槽胸甲",
		"Stunmace & Shield" = "震击钉头锤与铁盾", "Lucerne" = "卢塞恩锤",
		"Maul - +STR/CON, -SPD/PER/INT" = "大槌（力量、体质 +1，速度、感知、智力 -1）",
		"Crossbow - +1 PER, -1 CON" = "十字弩（感知 +1，体质 -1）",
		"Longsword" = "长剑", "Sabre" = "军刀", "Mace" = "钢钉头锤", "Sword + Bow" = "长剑与短弓",
		"Axe + Crossbow" = "钢斧与十字弩", "Spear + Shield" = "长矛与鸢盾", "Zweihander" = "钢制双手剑",
		"Long Bow" = "紫杉长弓", "Slurbow" = "轻弩", "Crossbow" = "十字弩",
		"Longsword + Crossbow" = "长剑与十字弩", "Billhook + Recurve Bow" = "钩镰枪与反曲弓",
		"Steel Mace + Longbow" = "钢钉头锤与紫杉长弓", "Sabre + Recurve Bow" = "军刀与反曲弓",
		"Lance + Kite Shield" = "骑枪与鸢盾", "Bardiche" = "长柄战斧", "Sword & Shield" = "军刀与木盾",
		"Bow" = "反曲弓", "Sling" = "投石索", "Brigandine Set" = "轻型板甲衣套装", "Maille Set" = "鳞甲套装",
		"Light Armor" = "轻甲（绗缝护甲衣）", "Medium Armor" = "中甲（铁制锁子短甲）",
		"Pursue Homesteading" = "投身田园生活", "Dabble in Artisan Smithing" = "钻研工匠锻造",
		"Write an autobiography" = "撰写自传", "Keep up with your old regimen" = "继续旧日训练",
		"ONE-EYED" = "独眼", "LUX-TORN" = "灵辉受损", "HAUNTED" = "梦魇缠身", "STIFF-JOINTED" = "关节僵硬"
	)

/proc/input_updated_loadout_display(mob/user, list/values, prompt)
	var/static/list/names = build_updated_loadout_labels()
	return input_translation_choice(user, prompt, "选择装备", values, names, TRUE)

/proc/build_updated_loadout_labels()
	return list(
		"Light Armor" = "轻甲", "Medium Armor" = "中甲",
		"white" = "白色", "blue" = "蓝色", "black" = "黑色", "red" = "红色", "beige" = "米色", "green" = "绿色",
		"Kriegmesser & Buckler" = "战刀与小圆盾", "Falchion & Kite Shield" = "弯刃刀与鸢盾", "Sword & Crossbow" = "剑与十字弩",
		"Pigface Bascinet" = "猪面盆盔", "Guard Helmet" = "卫兵头盔", "Barred Helmet" = "栅栏头盔", "Bucket Helmet" = "桶盔",
		"Knight Helmet" = "骑士头盔", "Visored Sallet" = "带面罩萨勒盔", "Snouted Visored Sallet" = "带吻部面罩萨雷特盔",
		"Armet" = "阿米特盔", "Snouted Armet" = "带吻部阿米特盔", "Knight's Armet" = "骑士头盔（阿米特式）", "Hounskull Bascinet" = "犬首盆盔",
		"Klappvisier Bascinet" = "伊特鲁斯卡盆盔", "Slitted Kettle" = "开缝锅盔", "Volfskulle Bascinet" = "沃尔夫面甲头盔",
		"Roundface Bascinet" = "圆面盆盔", "Snouted Roundface Bascinet" = "带吻部圆面盆盔", "None" = "无",
		"Froggemund Helmet" = "蛙嘴盔", "Froggemund Helmet With Greatplume" = "巨羽饰蛙嘴盔",
		"Visored Barbute" = "面甲巴尔布特盔", "Great Barbute" = "重型巴尔布特盔", "Beaked Helmet" = "鸟喙头盔",
		"Owl Armet" = "鸱鸮闭盔", "Aventailed Bascinet" = "护颈帘盆盔", "Aventailed Hounskull" = "护颈帘犬面盔",
		"Psydonic Barbute" = "普赛顿式巴尔布特盔", "Psydonic Sallet" = "普赛顿式萨雷特盔", "Psydonic Armet" = "普赛顿式阿米特盔",
		"Psydonic Volfskulle Bascinet" = "普赛顿式沃尔夫头骨盆盔", "Psydonic Bucket Helm" = "普赛顿式桶盔",
		"Decorated Bucket Helmet" = "华饰桶盔", "Old Astratan Helm" = "古旧阿斯特拉塔头盔", "Astratan Plumed Helm" = "羽饰阿斯特拉塔头盔",
		"Old Necran Helm" = "古旧奈克拉头盔", "Old Eoran Sallet" = "古旧伊欧拉萨莱特盔", "Noc Helm" = "诺克头盔", "Ravox Helmet" = "拉沃克斯头盔",
		"Tabard" = "罩袍", "Cloak" = "披风", "brown" = "棕色", "halo" = "环冠式", "knighty" = "骑士式",
		"Blue Tabard" = "蓝色罩袍", "Pink Tabard" = "粉色罩袍",
		"Blue Cloak" = "蓝色披风", "Red Cloak" = "红色披风",
		"Blue Furcloak" = "蓝色毛皮披风", "Red Furcloak" = "红色毛皮披风",
		"Blue Short Cloak" = "蓝色短披风", "Red Short Cloak" = "红色短披风",
		"Blue Short Furcloak" = "蓝色毛皮短披风", "Red Short Furcloak" = "红色毛皮短披风"
	)

/proc/input_armor_loadout_display(mob/user, list/values, prompt, title)
	var/list/names = list("None" = "不戴头盔")
	for(var/key in values)
		var/obj/item/item_type = values[key]
		if(!ispath(item_type, /obj/item))
			continue
		if(item_type == /obj/item/clothing/head/roguetown/helmet/bascinet/etruscan)
			names[key] = "伊特鲁斯卡盆盔"
		else if(key == "Hounskull Bascinet, Aventailed")
			names[key] = "犬首盆盔（带护颈帘）"
		else
			names[key] = initial(item_type.name) || key
	return input_translation_choice(user, prompt, title, values, names, TRUE)

// 仅用于发放钢连枷的配装，保留各职业原有的选项键。
/proc/input_steel_flail_loadout_display(mob/user, list/values, prompt, title)
	var/static/list/names = list(
		"铁连枷" = /obj/item/rogueweapon/flail/sflail::name,
		"铁连枷与塔盾" = "钢连枷与塔盾",
		"连枷与鸢盾" = "钢连枷与鸢盾",
	)
	return input_translation_choice(user, prompt, title, values, names, TRUE)

/proc/input_church_loadout_display(mob/user, list/values, prompt, title, heretic = FALSE)
	var/static/list/names = list(
		"Barbute" = "阿斯特拉塔巴尔布特盔", "Visored Barbute" = "羽饰阿斯特拉塔头盔", "Buckethelm" = "阿斯特拉塔桶盔",
		"Holy Silver Bascinet" = "圣银尖盔", "Holy Silver Armet" = "圣银闭面盔", "Holy Silver Barbute" = "圣银巴尔布特盔",
		"New Age" = "新式", "Classical" = "古典式",
		"Arming Sword" = /obj/item/rogueweapon/sword/church::name,
		"Longsword" = /obj/item/rogueweapon/sword/long/church::name,
		"Flail" = /obj/item/rogueweapon/flail/sflail/holysee::name,
		"Mace" = /obj/item/rogueweapon/mace/steel/holyseemace::name,
		"Battle Axe" = /obj/item/rogueweapon/stoneaxe/battle/holyseeaxe::name,
		"Spear" = /obj/item/rogueweapon/spear/holysee::name, "Crossbow + Shortsword" = "十字弩 + 钢短剑",
		"Solar Judgement" = "“曜日审判”", "Eclipsum Longsword" = "蚀辉长剑",
		"Absolutio" = /obj/item/rogueweapon/sword/long/church/absolutio::name,
		"Sunburst" = /obj/item/rogueweapon/mace/steel/holyseemace/sunburst::name,
		"Moonlight Khopesh" = /obj/item/rogueweapon/sword/sabre/nockhopesh::name,
		"Moonlight Kriegmesser" = /obj/item/rogueweapon/sword/long/kriegmesser/noc::name,
		"Moonlight Spear" = /obj/item/rogueweapon/spear/boar/noc::name,
		"Twilight Fang" = /obj/item/rogueweapon/huntingknife/idagger/steel/noc_twilight::name,
		"Lance of Boils" = /obj/item/rogueweapon/halberd/pestran::name,
		"Cleansing Edge" = /obj/item/rogueweapon/sword/long/kriegmesser/pestran::name,
		"Forgefiend" = /obj/item/rogueweapon/greatsword/grenz/flamberge/malum::name,
		"Duel Settler" = /obj/item/rogueweapon/mace/maul/grand/ravox::name,
		"Avantyne-Threaded Longsword" = /obj/item/rogueweapon/sword/long/zizo/threaded::name,
		"Kriegmesser" = "双手大刀", "Rapier" = "刺剑", "Sabre" = "军刀",
		"Steel Arming Sword" = "钢制单手剑", "Steel Greatsword" = "钢制巨剑", "Steel Dagger" = "钢匕首",
		"Halberd" = "戟斧", "Bardiche" = "长柄战斧", "Boar Spear" = "猎猪矛", "Dory" = "多利短矛",
		"Naginata" = "薙刀", "Avantyne Billhook" = "阿凡泰因钩镰",
		"Steel Mace" = "钢钉头锤", "Steel Warhammer" = "钢战锤", "Grand Mace" = "巨型钉头锤", "Steel Greataxe" = "钢巨斧",
		"Discretion (Spellblade Disguise)" = "隐匿（战法师伪装）", "Confrontation (Medium Armor)" = "对抗（中甲）",
		"Swift End" = "“迅捷旅途”", "Respite" = "喘息", "Plaguebringer Sickles" = "双持瘟灾之镰",
		"Kargrund Maul" = "卡尔格伦德巨槌", "Summer Scythe" = "盛夏镰戟", "Cackle Lash" = "咯笑之鞭", "Censure" = "箴罚",
		"The Heartstring" = "心弦", "Close Caress" = "“贴身轻抚”", "Harp Bow (long)" = "伊欧拉长竖琴弓",
		"Harp Bow (short)" = "伊欧拉短竖琴弓", "Tidecleaver" = "潮裂者", "Barotrauma" = "“气压创伤”"
	)
	if(heretic)
		var/list/heretic_names = names.Copy()
		heretic_names["Longsword"] = /obj/item/rogueweapon/sword/long::name
		heretic_names["Battle Axe"] = /obj/item/rogueweapon/stoneaxe/battle::name
		return input_translation_choice(user, prompt, title, values, heretic_names, TRUE)
	return input_translation_choice(user, prompt, title, values, names, TRUE)

/proc/input_heretic_loadout_display(mob/user, list/values, prompt, title)
	var/psydonian = HAS_TRAIT(user, TRAIT_PSYDONIAN_GRIT)
	var/list/names = list(
		"Longsword" = psydonian ? /obj/item/rogueweapon/sword/long/psysword::name : /obj/item/rogueweapon/sword/long::name,
		"Mace" = psydonian ? /obj/item/rogueweapon/mace/cudgel/flanged/psy::name : /obj/item/rogueweapon/mace/steel::name,
		"Flail" = psydonian ? /obj/item/rogueweapon/flail/sflail/psyflail::name : /obj/item/rogueweapon/flail/sflail::name,
		"Axe" = psydonian ? /obj/item/rogueweapon/stoneaxe/battle/psyaxe::name : /obj/item/rogueweapon/stoneaxe/woodcut/steel::name,
		"Billhook" = psydonian ? /obj/item/rogueweapon/spear/psyspear::name : /obj/item/rogueweapon/spear/billhook::name,
		"Traditionalist" = "传统派", "Orthodoxist" = "正统派", "Reformist" = "改革派",
		"Itinerant Monk" = "游方武僧", "Eastern Custodian" = "东方守护者",
		"Atgervi Shaman" = "阿特格维萨满", "Disgraced Disciple (Natural Armor)" = "蒙羞门徒（天生护甲）",
		"Sickleclaw" = /obj/item/rogueweapon/handclaw/steel/graggaredged::name,
		"Mantlebreaker" = /obj/item/rogueweapon/handclaw/steel/graggarblunt::name,
	)
	return input_translation_choice(user, prompt, title, values, names, TRUE)

// 配装的默认名称兼作储藏键，菜单和取物提示共用对应成品的译名。
/proc/get_loadout_item_display(key, obj/item/item_path)
	var/static/list/loadout_keys = list(
		/obj/item/clothing/head/roguetown/rosa = /datum/loadout_item/head_roguetown_rosa::name,
		/obj/item/clothing/head/roguetown/rosa/three = /datum/loadout_item/head_roguetown_rosa_three::name,
		/obj/item/clothing/head/roguetown/rosa/five = /datum/loadout_item/head_roguetown_rosa_five::name,
		/obj/item/clothing/head/roguetown/rosa/six = /datum/loadout_item/head_roguetown_rosa_six::name,
		/obj/item/clothing/head/roguetown/scarf/windy = /datum/loadout_item/windyscarf::name,
		/obj/item/clothing/head/roguetown/circlet/tiara = /datum/loadout_item/tiara::name,
		/obj/item/clothing/mask/rogue/spectacles/monocle = /datum/loadout_item/monocle::name,
		/obj/item/clothing/ring/band/gold = /datum/loadout_item/gold_wedding_band::name,
		/obj/item/clothing/ring/band/ancient = /datum/loadout_item/ancient_wedding_band::name,
		/obj/item/clothing/ring/porcelain = /datum/loadout_item/porcelain_ring::name,
		/obj/item/clothing/neck/roguetown/carved/porcelainamulet = /datum/loadout_item/porcelain_amulet::name,
		/obj/item/clothing/head/roguetown/circlet/diadem_gold = /datum/loadout_item/tri_gold_diadem::name,
		/obj/item/clothing/head/roguetown/circlet/diadem_silver = /datum/loadout_item/tri_silver_diadem::name,
		/obj/item/clothing/neck/roguetown/metalamulet/gold = /datum/loadout_item/tri_gold_amulet::name,
		/obj/item/clothing/wrists/roguetown/metalbracelet/gold = /datum/loadout_item/tri_gold_bracelets::name,
		/obj/item/clothing/mask/rogue/nosechain/gold = /datum/loadout_item/tri_gold_nosechain::name,
		/obj/item/clothing/mask/rogue/chainveil/gold = /datum/loadout_item/tri_gold_face_veil::name,
		/obj/item/clothing/neck/roguetown/metalamulet/silver = /datum/loadout_item/tri_silver_amulet::name,
		/obj/item/clothing/wrists/roguetown/metalbracelet/silver = /datum/loadout_item/tri_silver_bracelets::name,
		/obj/item/clothing/mask/rogue/nosechain/silver = /datum/loadout_item/tri_silver_nosechain::name,
		/obj/item/clothing/mask/rogue/chainveil/silver = /datum/loadout_item/tri_silver_face_veil::name,
	)
	if(item_path == /obj/item/clothing/mask/rogue/facemask/silver/decorative && key == /datum/loadout_item/decorative_silver_mask::name)
		return "锡面具（装饰用）"
	if(key && loadout_keys[item_path] == key)
		return initial(item_path.name) || key
	return key

/proc/get_stashed_item_display(key, item_path)
	switch(key)
		if("Wooden Staff")
			if(item_path == /obj/item/rogueweapon/woodstaff)
				return /obj/item/rogueweapon/woodstaff::name
		if("Blindfold")
			if(item_path == /obj/item/clothing/glasses/blindfold)
				return /obj/item/clothing/glasses/blindfold::name
		if("Gem-encrusted Crown")
			if(item_path == /obj/item/clothing/head/roguetown/nyle/consortcrown)
				return /obj/item/clothing/head/roguetown/nyle/consortcrown::name
		if("The Verses and Acts of the Ten")
			if(item_path == /obj/item/book/rogue/bibble)
				return "十圣诗篇与圣行"
		if("Tome of Psydon")
			if(item_path == /obj/item/book/rogue/bibble/psy)
				return "普赛顿圣典"
		if("Tallow")
			if(item_path == /obj/item/reagent_containers/food/snacks/tallow/soft)
				return "软板油"
		if("Caparison (Saiga)")
			if(item_path == /obj/item/caparison)
				return "鞍饰毯（赛加）"
		if("Caparison (Fogbeast)")
			if(item_path == /obj/item/caparison/fogbeast)
				return "鞍饰毯（雾兽）"
		if("Heartfelt Caparison (Saiga)")
			if(item_path == /obj/item/caparison/heartfelt)
				return "赤心鞍饰毯（赛加）"
		if("Heartfelt Caparison (Fogbeast)")
			if(item_path == /obj/item/caparison/fogbeast/heartfelt)
				return "赤心鞍饰毯（雾兽）"
		if("Psydonite Caparison (Saiga)")
			if(item_path == /obj/item/caparison/psy)
				return "普赛顿鞍饰毯（赛加）"
	if(key == "Spectacles" && item_path == /obj/item/clothing/mask/rogue/spectacles)
		return "眼镜"
	if(key == "Sewing Kit" && item_path == /obj/item/repair_kit)
		return /obj/item/repair_kit::name
	if(key == "Armor Plates" && item_path == /obj/item/repair_kit/metal)
		return /obj/item/repair_kit/metal::name
	return get_loadout_item_display(key, item_path)

/proc/select_stashed_item(mob/user, list/items)
	// 原生取物会用当前客户端的配装预设判定物品属性。只能由持有原预设的人确认。
	var/client/player = user.client
	var/datum/mind/character = user.mind
	var/datum/z121_hyde_session/pair = character?.z121_hyde_pair
	if(pair && (pair.moving || pair.guest_active || user.ckey != pair.owner_id))
		to_chat(user, span_warning("储藏物品需要由主人格取出，取出后两个人格都能使用。"))
		return
	var/revision = pair?.generation
	var/list/options = list()
	for(var/key in items)
		var/label = get_stashed_item_display(key, items[key])
		if(label != key && user.client?.prefs?.resolve_loadout_to_name(items[key]) == key)
			label = key
		if(label != key)
			while((label in items) || (label in options))
				label = "[label]（[key]）"
		options[label] = key
	var/choice = input(user, "我要取出什么？", "储藏") as null|anything in options
	if(!player || QDELETED(user) || user.client != player || QDELETED(character) || user.mind != character || character.z121_hyde_pair != pair)
		return
	if(pair && (pair.moving || pair.guest_active || pair.generation != revision || user.z121_current_hyde() != pair))
		return
	return choice ? options[choice] : null
