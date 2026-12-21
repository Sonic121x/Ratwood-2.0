/proc/get_hoard_category_display(category)
	var/static/list/display_names = list(
		"Supplies" = "补给品",
		"Medicaments" = "医疗用品",
		"Clothing" = "衣物",
		"Brigand" = "悍匪",
		"Sellsword" = "佣兵剑客",
		"Sawbones" = "锯骨郎中",
		"Knight" = "落魄骑士",
		"Hedge Knight" = "落魄骑士",
		"Mage" = "野法师",
		"Hedge Mage" = "野法师",
		"Knave" = "无赖",
		"Iconoclast" = "破像者",
		"Pioneer" = "拓荒工兵"
	)
	return display_names[category] || category

/// 兼容旧版货包与职业中已汉化的类别，权限检查统一用原始货包键。
/proc/get_hoard_category_key(category)
	var/static/list/keys = list(
		"补给品" = "Supplies", "医疗用品" = "Medicaments", "衣物" = "Clothing",
		"悍匪" = "Brigand", "佣兵剑客" = "Sellsword", "锯骨郎中" = "Sawbones",
		"落魄骑士" = "Knight", "野法师" = "Mage", "无赖" = "Knave",
		"破像者" = "Iconoclast", "拓荒工兵" = "Pioneer",
		"Hedge Knight" = "Knight", "Hedge Mage" = "Mage"
	)
	return keys[category] || category
