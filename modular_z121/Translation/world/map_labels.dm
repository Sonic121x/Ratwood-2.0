/proc/get_update_map_display(value)
	var/static/list/labels = list(
		"Fritz the Grenchensnacker" = "格伦钦斯纳克 Fritz",
		"Fritz, the guild's pet grenchensnacker, not even they are too sure where he came from." = "Fritz 是工匠行会养的格伦钦斯纳克。就连行会里的人也说不清它是从哪儿来的。",
		"Mimi the Fox" = "狐狸 Mimi",
		"Mimi the guild's pet fox." = "Mimi 是工匠行会养的狐狸。",
		"raw silver" = "银矿石",
		"This piece of silver ore looks off..." = "这块银矿石看起来有些不对劲……",
		"This piece of gold ore looks off..." = "这块金矿石看起来有些不对劲……",
		"Painter Common Bedroom" = "绘梦师集体寝室", "Painter Bedroom" = "绘梦师寝室",
		"Painter Kitchen" = "绘梦师厨房", "Painter Vault" = "绘梦师宝库", "Painter Temple" = "绘梦师神殿",
		"Voice's Chambers" = "沧海之声寝室", "Ritual Room" = "仪式室", "Sail Home" = "扬帆返航",
		"Bandit Woods" = "自由民林地", "Old Dungeon" = "旧地牢", "Old Gatehouse" = "旧门楼",
		"Correction Room" = "惩戒室", "Iconoclast's Quarters" = "破像者住处", "Wall of Greed" = "贪婪之墙",
		"A wall of pure arcyne force. Powerful covetous magic protects the dragon's hoard." = "一面由纯粹奥术之力构成的墙。强大的贪欲魔法守护着巨龙的宝藏。",
		"Engineer's Storage" = "工程师库房", "Infirmary" = "医务室", "Garden" = "花园", "Herb Garden" = "药圃",
		"Reanimation Chamber" = "复生室", "Love Nest" = "爱巢", "Harbor Entrance" = "港口入口",
		"Throneroom Rear Patrol Tunnel" = "王座厅后方巡逻通道",
		"This key should open anything within the wizard's tower." = "这把钥匙应该能打开法师塔内的所有锁。",
		"Why is it smiling like that? Wait ... wait- NO!" = "它为什么那样笑？等等……等等——不！",
		"ducal greatsword" = "公爵大剑", "royal elvish dagger" = "王室精灵匕首", "Kenneth" = "肯尼斯",
		"Inn Backdoor" = "旅店后门", "Seneschal's Quarters" = "总管住所", "Seneschal's Chambers" = "总管寝室", "Slave Auctions" = "奴隶拍卖场", "sergeant's bedroom" = "军士卧室", "sergeant's office" = "军士办公室", "reinforced roofing" = "加固屋顶", "reinforced window" = "加固窗户",
		"Nook Bunks" = "林官居铺位", "Nook" = "林官居", "Room II" = "二号房", "Room 1" = "一号房", "Academy Entrance" = "学院入口", "alchemycal spill" = "炼金液体洒漏", "Backdoor" = "后门", "Bakery Key" = "面包房钥匙", "bakery" = "面包房", "exit" = "出口", "Food Shop Peddler Key" = "食铺货郎钥匙",
		"locker 1" = "一号柜", "locker 2" = "二号柜", "locker 3" = "三号柜", "locker 4" = "四号柜", "locker 5" = "五号柜", "locker 6" = "六号柜", "Lowtown Bakery" = "下城区面包房", "Lowtown Inn Spare Room #1" = "下城区旅店备用房一", "Lowtown Inn Spare Room #2" = "下城区旅店备用房二", "Privy" = "厕所", "Revivification Supplies" = "复苏用品", "rogue den room III key" = "贼窝三号房钥匙", "Roof Access" = "屋顶入口", "Study" = "书房", "watch captain's office" = "巡卫队长办公室", "watch captain's quarters" = "巡卫队长住所", "Windmill Workshop" = "风车工坊",
		"Just looking at it makes you feel strangely warm inside." = "光是看着它，你心中就泛起一阵奇异的暖意。", "This old key opens the peddler for the local lowtown eatery." = "这把旧钥匙能打开本地下城区食铺的货郎售货机。", "This old key opens the peddler for the lowtown bakery." = "这把旧钥匙能打开下城区面包房的货郎售货机。",
		"above dining hall" = "餐厅上方", "archive noc shrine" = "档案室诺克神龛", "baron's stash" = "男爵藏物处", "basement escape" = "地下室逃生通道", "cell sewer escape" = "牢房下水道逃生口", "councillor's suite" = "议员套房", "hand's office" = "执政之手办公室", "heir suite access" = "继承人套房入口", "heir's rooms" = "继承人房间", "rear of pantry" = "储藏室后方", "retainer room escape tunnel" = "侍卫房间逃生隧道", "seneschal quarters" = "总管住所", "servant passage entrance" = "仆役通道入口", "study" = "书房", "summoning room north escape" = "召唤室北侧逃生口", "the warden's nook" = "守林官居所", "throneroom escape" = "王座厅逃生通道", "west kitchen escape" = "厨房西侧逃生口"
	)
	return labels[value] || value

/proc/get_direction_display(direction)
	var/static/list/display_names = list(
		"north" = "北方",
		"south" = "南方",
		"east" = "东方",
		"west" = "西方",
		"northeast" = "东北方",
		"southeast" = "东南方",
		"northwest" = "西北方",
		"southwest" = "西南方",
		"north-northeast" = "东北偏北",
		"east-northeast" = "东北偏东",
		"east-southeast" = "东南偏东",
		"south-southeast" = "东南偏南",
		"south-southwest" = "西南偏南",
		"west-southwest" = "西南偏西",
		"west-northwest" = "西北偏西",
		"north-northwest" = "西北偏北"
	)
	var/direction_name = istext(direction) ? direction : dir2text(direction)
	return display_names[direction_name] || direction_name

/proc/get_threat_region_display_names()
	var/static/list/display_names = list(
		THREAT_REGION_AZURE_BASIN = "腐木谷盆地",
		THREAT_REGION_AZURE_GROVE = "腐木谷林地",
		THREAT_REGION_AZUREAN_COAST = "腐木谷海岸",
		THREAT_REGION_MOUNT_DECAP = "断首山",
		THREAT_REGION_TERRORBOG = "恐惧沼泽",
		THREAT_REGION_ROCKHILL_BASIN = "岩丘盆地",
		THREAT_REGION_ROCKHILL_BOG_NORTH = "北部恐惧沼泽",
		THREAT_REGION_ROCKHILL_BOG_WEST = "西部恐惧沼泽",
		THREAT_REGION_ROCKHILL_BOG_SOUTH = "南部恐惧沼泽",
		THREAT_REGION_ROCKHILL_BOG_SUNKMIRE = "恐惧沼泽的诅咒泥沼",
		THREAT_REGION_ROCKHILL_WOODS_NORTH = "杀戮林北部",
		THREAT_REGION_ROCKHILL_WOODS_SOUTH = "杀戮林南部",
		THREAT_REGION_ROCKHILL_OUTER_GROVE = "岩丘外围林地",
		THREAT_REGION_DESERT_NEAR = "阿尔-阿舒尔沙丘",
		THREAT_REGION_DESERT_DEEP = "沙丘深处",
		THREAT_REGION_JUNGLE = "恐惧丛林",
		THREAT_REGION_ISLAND = "新王田郊野"
	)
	if(SSmapping?.current_map?.map_name == "Pilgrim")
		// 朝圣城复用腐木谷的任务规则。副本仅更换显示名称，保留原区域键和其他地图的静态表。
		var/static/list/pilgrim_names
		if(pilgrim_names)
			return pilgrim_names
		pilgrim_names = display_names.Copy()
		pilgrim_names[THREAT_REGION_AZURE_BASIN] = "锯齿盆地"
		pilgrim_names[THREAT_REGION_AZURE_GROVE] = "锯齿林地"
		pilgrim_names[THREAT_REGION_AZUREAN_COAST] = "苦水海岸"
		pilgrim_names[THREAT_REGION_MOUNT_DECAP] = "黯尖山"
		pilgrim_names[THREAT_REGION_TERRORBOG] = "腐肠沼泽"
		return pilgrim_names
	return display_names

/proc/get_threat_region_display_name(region)
	var/list/display_names = get_threat_region_display_names()
	return display_names[region] || region

/obj/structure/roguemachine/contractledger/ui_static_data(mob/user)
	. = ..()
	.["region_labels"] = get_threat_region_display_names()
