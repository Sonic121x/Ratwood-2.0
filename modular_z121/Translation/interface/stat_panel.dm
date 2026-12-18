/proc/z121_tod_display_name(period)
	if(!istext(period))
		return "待定"
	var/static/list/names = list("night" = "夜晚", "dawn" = "黎明", "day" = "白昼", "dusk" = "黄昏")
	return names[period] || period

// 表情指令名也用于执行和收藏，状态面板与集成指令只在显示时查表。
/proc/z121_emote_labels()
	var/static/list/labels = list(
		"Wolf Whistle" = "调情哨", "Impressed Whistle" = "赞叹哨",
		"Mreow" = "喵呜叫", "Mrrp" = "猫叫短颤音", "Prbt" = "噗噜叫",
		"Whine (Venard)" = "维纳丁狐哀鸣", "Snort (Animal)" = "兽类响鼻", "Oink" = "猪叫",
		"Bellow" = "吼叫", "Squeal" = "尖啸", "Thump" = "重拍",
		"Tick" = "机械滴答声", "Creak" = "吱嘎声", "Spark" = "迸出火花",
	)
	return labels

/proc/z121_emote_category_label(category)
	var/static/list/labels = list("Emotes" = "表情动作", "Emotes.Noises" = "表情动作 / 发声", "Emotes.Wildtongue" = "表情动作 / 荒野语")
	return labels[category] || category

/proc/z121_map_display_name(map_name)
	if(!istext(map_name))
		return null
	var/static/list/names = list(
		"Rockhill" = "岩丘", "Desert Town" = "沙漠镇", "Dun World" = "腐木谷",
		"Pilgrim" = "朝圣城",
		"Voyage" = "远航", "The Sea" = "大海",
		"Islands 1" = "第一群岛", "Islands 1 2" = "第一群岛二层", "Islands 1 3" = "第一群岛三层", "Islands 1 4" = "第一群岛四层",
		"Islands 2" = "第二群岛", "Islands 2 2" = "第二群岛二层", "Islands 2 3" = "第二群岛三层", "Islands 2 4" = "第二群岛四层",
		"Wretch Coast" = "弃民海岸", "Wretch Coast 2" = "弃民海岸二层", "Wretch Coast 3" = "弃民海岸三层",
		"Lich's Lair" = "巫妖巢穴",
		"Build Your Own Settlement" = "自建聚落", "Roguetest" = "罗格测试",
		"Roguetest (no OtherZ)" = "罗格测试（不含其他 Z 层）",
	)
	return names[map_name] || map_name

/proc/z121_migrant_track_display_name(track)
	var/static/list/names = list(
		MIGRANT_TRACK_REGULAR = "常规",
		MIGRANT_TRACK_SPECIAL = "特殊",
		MIGRANT_TRACK_TRIUMPH = "凯旋点",
		MIGRANT_TRACK_EVENT = "事件",
	)
	return names[track] || track

/proc/z121_storyteller_display_name(storyteller)
	if(!istext(storyteller))
		return "未知"
	var/static/list/names = list(
		"Psydon" = "普赛顿", "Astrata" = "阿斯特拉塔", "Noc" = "诺克", "Ravox" = "拉沃克斯",
		"Abyssor" = "阿比索尔", "Xylix" = "赛利克斯", "Necra" = "内克拉", "Pestra" = "佩斯特拉",
		"Malum" = "玛勒姆", "Eora" = "伊欧拉", "Dendor" = "登多尔", "Zizo" = "齐佐",
		"Baotha" = "巴奥莎", "Graggar" = "格拉加尔", "Matthios" = "马西奥斯", "Unknown" = "未知",
	)
	return names[storyteller] || storyteller
