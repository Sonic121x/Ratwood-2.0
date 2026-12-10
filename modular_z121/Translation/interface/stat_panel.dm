/proc/z121_tod_display_name(period)
	if(!istext(period))
		return "待定"
	var/static/list/names = list("night" = "夜晚", "dawn" = "黎明", "day" = "白昼", "dusk" = "黄昏")
	return names[period] || period

/proc/z121_map_display_name(map_name)
	if(!istext(map_name))
		return null
	var/static/list/names = list(
		"Rockhill" = "岩丘", "Desert Town" = "沙漠镇", "Dun World" = "腐木谷",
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
