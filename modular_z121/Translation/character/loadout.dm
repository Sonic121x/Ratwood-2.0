/proc/input_updated_loadout_display(mob/user, list/values, prompt)
	var/static/list/names = list(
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
		"Decorated Bucket Helmet" = "华饰桶盔", "Old Astratan Helm" = "古旧阿斯特拉塔头盔", "Astratan Plumed Helm" = "阿斯特拉塔羽饰头盔",
		"Old Necran Helm" = "古旧奈克拉头盔", "Old Eoran Sallet" = "古旧伊欧拉萨莱特盔", "Noc Helm" = "诺克头盔", "Ravox Helmet" = "拉沃克斯头盔",
		"Tabard" = "罩袍", "Cloak" = "披风", "brown" = "棕色", "halo" = "环冠式", "knighty" = "骑士式",
		"Blue Tabard" = "蓝色罩袍", "Pink Tabard" = "粉色罩袍",
		"Blue Cloak" = "蓝色披风", "Red Cloak" = "红色披风",
		"Blue Furcloak" = "蓝色毛皮披风", "Red Furcloak" = "红色毛皮披风",
		"Blue Short Cloak" = "蓝色短披风", "Red Short Cloak" = "红色短披风",
		"Blue Short Furcloak" = "蓝色毛皮短披风", "Red Short Furcloak" = "红色毛皮短披风"
	)
	var/list/options = list()
	for(var/value in values)
		options[names[value] || value] = value
	var/choice = input(user, prompt, "选择装备") as anything in options
	return options[choice]

/proc/get_stashed_item_display(key, item_path)
	switch(key)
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
		return "缝纫工具包"
	return key

/proc/select_stashed_item(mob/user, list/items)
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
	return choice ? options[choice] : null
