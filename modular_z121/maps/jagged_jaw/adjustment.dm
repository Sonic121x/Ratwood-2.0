// 岩丘的编制和称号适用于朝圣城。荒野与商路则沿用五区地图的默认任务配置。
/datum/map_adjustment/template/rockhill/pilgrim
	map_file_name = "jagged_jaw.dmm"
	realm_name = "朝圣城"
	threat_regions = list(
		THREAT_REGION_AZURE_BASIN,
		THREAT_REGION_AZURE_GROVE,
		THREAT_REGION_TERRORBOG,
		THREAT_REGION_AZUREAN_COAST,
		THREAT_REGION_MOUNT_DECAP
	)
	trade_region_swaps = null
	towner_quest_regions = null
	blockade_route_map = null

// 原图只对少数壁炉和火把架设置此标志。保留未点燃火源的手动点燃途径。
/obj/machinery/light/rogue/var/roundstart_forbid = FALSE

/obj/structure/standingbell/var/specific_location

// 原生出生地标名与可选职业的内部 title 不一致，专用地标避免改变旧地图。
/obj/effect/landmark/start/rockhillslaver/pilgrim
	name = "Slaver"

/obj/effect/landmark/start/rockhillslave/pilgrim
	name = "Slave"
