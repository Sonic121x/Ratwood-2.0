/proc/voyager_island_name(biome, difficulty, number)
	var/static/list/biomes = list("Plains" = "平原", "Desert" = "沙漠", "Tundra" = "冻原", "Fleshy" = "血肉")
	var/static/list/prefixes = list("无人", "宁静", "", "被占领的", "炼狱")
	return "[prefixes[difficulty + 1]][biomes[biome] || biome]岛（[number]）"

// 矿脉在挖开前统一显示为“岩壁”。海图使用开采所得资源的名称。
/proc/voyager_ore_name(ore_type)
	var/static/list/names = list(
		/turf/closed/mineral/rogue/iron = "铁矿石",
		/turf/closed/mineral/rogue/copper = "铜矿石",
		/turf/closed/mineral/rogue/tin = "锡矿石",
		/turf/closed/mineral/rogue/coal = "煤炭",
		/turf/closed/mineral/rogue/salt = "盐",
		/turf/closed/mineral/rogue/gold = "金矿石",
		/turf/closed/mineral/rogue/silver = "银矿石",
		/turf/closed/mineral/rogue/gem = "宝石",
		/turf/closed/mineral/rogue/cinnabar = "辰砂",
		/turf/closed/mineral/rogue/elementalmote = "元素微尘",
	)
	return names[ore_type] || "[ore_type]"
