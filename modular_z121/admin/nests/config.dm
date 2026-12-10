GLOBAL_DATUM_INIT(z121_nest_library, /datum/z121_role_library/nests, new)

/datum/z121_role_library/nests
	path = "data/z121_monster_nests.sav"
	library_name = "怪物巢穴预设"

/proc/z121_nest_catalog()
	var/static/list/creatures
	if(!creatures)
		creatures = list()
		for(var/mob/living/simple_animal/animal as anything in subtypesof(/mob/living/simple_animal))
			if(!IS_ABSTRACT(animal) && initial(animal.name))
				creatures["[animal]"] = initial(animal.name)
		for(var/mob/living/carbon/human/npc as anything in subtypesof(/mob/living/carbon/human))
			if(!IS_ABSTRACT(npc) && initial(npc.name) && (initial(npc.mode) != NPC_AI_OFF || initial(npc.ai_controller)))
				creatures["[npc]"] = initial(npc.name)
	return creatures

/proc/z121_nest_gallery()
	var/static/list/styles = list(
		"hole" = list("洞口", 'modular_helmsguard/icons/obj/structure/spawners.dmi', "hole"),
		"burrow" = list("兽穴", 'modular_helmsguard/icons/obj/structure/spawners.dmi', "hole_burrow"),
		"web" = list("蛛网洞穴", 'modular_helmsguard/icons/obj/structure/spawners.dmi', "hole_spider"),
	)
	return styles

// 只接收界面配置；地图坐标、取样资源和阵营运行时标识均由面板单独管理。
/proc/z121_nest_config_error(list/config)
	// 原有共享预设没有 drops 字段，仍可直接加载与放置。
	if(!islist(config) || length(config) != 9 + ("drops" in config))
		return "巢穴配置格式无效。"
	if(!z121_role_text(config["name"], 64) || !istext(config["desc"]) || length_char(config["desc"]) > 1024)
		return "请填写巢穴名称（最多 64 字），介绍最多 1024 字。"
	if(!z121_role_integer(config["maximum"], 1, 1000000) || !z121_role_integer(config["current"], 1, config["maximum"]))
		return "最大耐久须为 1 至 1000000 的整数，当前耐久须在 1 与最大耐久之间。"
	if(!z121_role_integer(config["seconds"], 1, 86400))
		return "刷新间隔须为 1 至 86400 秒的整数。"
	if(!(config["mode"] in list("random", "cycle", "together")))
		return "请选择有效的刷新模式。"
	if(!(config["unify"] in list(0, 1)) || !istext(config["faction"]) || length_char(config["faction"]) > 64)
		return "请检查阵营设置，阵营名最多 64 字。"
	var/list/rows = config["rows"]
	if(!islist(rows) || !length(rows) || length(rows) > ADMIN_SPAWN_CAP)
		return "请添加 1 至 [ADMIN_SPAWN_CAP] 种生物。"
	var/list/seen = list()
	var/list/catalog = z121_nest_catalog()
	for(var/list/row as anything in rows)
		if(!islist(row) || length(row) != 2 || !istext(row["id"]) || !catalog[row["id"]] || seen[row["id"]])
			return "生物清单有重复项或无效类型。"
		if(!z121_role_integer(row["cap"], 1, ADMIN_SPAWN_CAP))
			return "每种生物的存活上限须为 1 至 [ADMIN_SPAWN_CAP] 的整数。"
		seen[row["id"]] = TRUE
	if("drops" in config)
		var/list/drops = config["drops"]
		if(!islist(drops) || length(drops) > ADMIN_SPAWN_CAP)
			return "掉落清单无效。"
		var/list/items = z121_admin_item_catalog()
		seen.Cut()
		var/total = 0
		for(var/list/drop as anything in drops)
			if(!islist(drop) || length(drop) != 2 || !istext(drop["id"]) || !items[drop["id"]] || seen[drop["id"]])
				return "掉落清单包含无效或重复的物品。"
			if(!z121_role_integer(drop["n"], 1, ADMIN_SPAWN_CAP))
				return "每种掉落物的数量须为 1 至 [ADMIN_SPAWN_CAP] 的整数。"
			seen[drop["id"]] = TRUE
			total += drop["n"]
		if(total > ADMIN_SPAWN_CAP)
			return "每座巢穴最多掉落 [ADMIN_SPAWN_CAP] 件物品。"
	return null

/proc/z121_nest_parse_tiles(raw, list/tiles)
	if(!istext(raw) || length(raw) > 16000)
		return "坐标清单无效或过长。"
	var/static/regex/coordinate = regex(@"^\s*([0-9]+)\s*,\s*([0-9]+)\s*,\s*([0-9]+)\s*$")
	var/list/lines = splittext(raw, "\n")
	var/list/invalid = list()
	for(var/i in 1 to length(lines))
		var/line = trim(lines[i])
		if(!length(line))
			continue
		var/turf/tile
		if(coordinate.Find(line))
			var/x = text2num(coordinate.group[1])
			var/y = text2num(coordinate.group[2])
			var/z = text2num(coordinate.group[3])
			if(x >= 1 && x <= world.maxx && y >= 1 && y <= world.maxy && z >= 1 && z <= world.maxz)
				tile = locate(x, y, z)
		if(tile)
			tiles |= tile
		else
			invalid += "[i]"
	if(length(invalid))
		return "第 [invalid.Join("、")] 行坐标格式有误或超出地图范围。"
	if(!length(tiles) || length(tiles) > ADMIN_SPAWN_CAP)
		return "每次可放置 1 至 [ADMIN_SPAWN_CAP] 个不同坐标。"
	return null
