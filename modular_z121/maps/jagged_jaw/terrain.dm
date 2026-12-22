// Azure-Peak/Azure-Peak 799a487ce2f45bd926d322fe3bd39f6cde4a3fdb，Jagged Jaw 地形与区域适配。
// 原图的水深和流向决定了通行代价。Ratwood 的 river 已有深水、漂流和河流环境音。
/turf/open/water/cleanshallow/deep
	name = "深水"
	desc = "水清得能望见池底，不会游泳的人却很难在这里站稳。"
	water_level = 3
	water_color = "#5d7e84"
	slowdown = 5
	swim_skill = TRUE

/turf/open/water/river/flow/deep
	name = "深河"
	desc = "河水清澈，水面下的急流正奔涌而过。"
	water_color = "#5a7a80"

/turf/open/water/river/flow/deep/north
	dir = NORTH

/turf/open/water/river/flow/deep/west
	dir = WEST

/turf/open/water/river/flow/deep/east
	dir = EAST

/turf/open/water/river/flow/murk/deep
	parent_type = /turf/open/water/river/muddy
	name = "浑浊的深河"
	desc = "浊水深处，水草和藻团随着急流翻滚。"

/turf/open/water/river/flow/murk/deep/north
	dir = NORTH

/turf/open/water/river/flow/murk/deep/west
	dir = WEST

/turf/open/water/river/flow/murk/deep/east
	dir = EAST

// 深渊圣所的暗流把闯入者推回岸边。按实际来向判定，避免侧行时被吹向对岸。
/turf/open/rebound
	name = "暗流"
	desc = "这片水域排斥意志不坚的人。"
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "water"
	color = "#2a3852"
	alpha = 50

/turf/open/rebound/Entered(atom/movable/mover, atom/old_loc)
	. = ..()
	if(!isturf(old_loc) || mover.loc != src || mover.throwing || mover.anchored || (!isliving(mover) && !isitem(mover)))
		return
	var/direction = get_dir(src, old_loc)
	if(!direction)
		return
	var/turf/landing = get_ranged_target_turf(src, direction, 5)
	if(!landing || istype(landing, /turf/open/rebound))
		landing = old_loc
	if(isliving(mover))
		var/mob/living/victim = mover
		to_chat(victim, span_userdanger("暗流将我推了回来！"))
		playsound(src, 'sound/foley/watermove (1).ogg', 70, TRUE)
		victim.Knockdown(1 SECONDS)
	mover.throw_at(landing, 5, 1)

/turf/open/floor/rogue/cobblerock/no_smooth
	smooth = SMOOTH_FALSE

/turf/open/floor/rogue/tile/brownbrick/browner
	name = "深褐色地砖"
	desc = "一排排深褐色的烧制砖。"
	color = "#c2a38e"

/turf/open/floor/rogue/tile/bluebrick
	name = "青砖"
	desc = "青灰色的地砖铺得十分平整。"
	icon_state = "bluestone2"

// 温泉水面、蒸汽和清洗交互由同格的 /obj/structure/hotspring 提供。
/turf/open/floor/rogue/hotspring
	parent_type = /turf/open/floor/rogue/tile/bath
	name = "温泉池底"
	desc = "温润的池砖上附着一层薄薄的矿物沉积。"
	icon_state = "bathtile_pool"

/turf/open/floor/rogue/crawl_space
	name = "低矮通道"
	desc = "这里太矮了，只能趴下爬过去。"
	icon_state = "jagged"
	neighborlay = "dirtedge"
	footstep = FOOTSTEP_FLOOR
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY

/turf/open/floor/rogue/crawl_space/CanPass(atom/movable/mover, turf/target)
	if(!..())
		return FALSE
	if(iscarbon(mover))
		var/mob/living/carbon/crawler = mover
		if(crawler.mobility_flags & MOBILITY_STAND)
			if(crawler.client && target == src)
				to_chat(crawler, span_warning("我得趴下才能爬进这条通道。"))
			return FALSE
	return TRUE

/turf/closed/wall/mineral/rogue/woodbark
	parent_type = /turf/closed/wall/mineral/rogue/wood
	name = "树皮墙"
	desc = "一堵由深色树皮长成的天然墙壁。"
	color = "#987453"
	burn_power = 40
	spread_chance = 1

/turf/closed/wall/mineral/rogue/woodbark/window
	parent_type = /turf/closed/wall/mineral/rogue/wood/window
	name = "树洞窗"
	desc = "一根断枝留下的空洞，恰好成了窗户。"
	color = "#987453"
	max_integrity = 850
	burn_power = 40
	spread_chance = 1

// 朝圣城。保留酒馆、教堂、城堡等原生区域的判定及职业加成。
/area/rogue/outdoors/town/grim
	name = "朝圣城街道"
	first_time_text = "朝圣城"
	converted_type = /area/rogue/indoors/shelter/town/grim
	deathsight_message = "朝圣城的街巷里，行人熙来攘往"

/area/rogue/indoors/shelter/town/grim
	name = "朝圣城檐下"
	converted_type = /area/rogue/outdoors/town/grim
	deathsight_message = "城里某处有屋顶遮蔽的地方"

/area/rogue/outdoors/town/roofs/grim
	name = "朝圣城屋顶"
	deathsight_message = "连成一片的屋顶下方，街道纵横交错"

/area/rogue/outdoors/town/roofs/keep/grim
	name = "朝圣堡屋顶"
	deathsight_message = "俯瞰城堡的屋顶"

/area/rogue/indoors/town/grim
	name = "朝圣城民居"
	deathsight_message = "朝圣城一扇扇门窗背后，居民正忙着各自的营生"

/area/rogue/indoors/town/manor/grim
	name = "朝圣堡"
	first_time_text = "朝圣堡"
	converted_type = /area/rogue/outdoors/exposed/town/keep/grim
	deathsight_message = "华丽的庄园内，到处悬挂着王室的旗帜与徽记"

/area/rogue/outdoors/exposed/town/keep/grim
	name = "朝圣堡庭院"
	converted_type = /area/rogue/indoors/town/manor/grim
	deathsight_message = "高墙围起的庭院中，王旗迎风招展"

/area/rogue/indoors/town/garrison/grim
	name = "朝圣堡驻军营房"
	deathsight_message = "朝圣堡的城垛旁，黑砖砌成的高墙一闪而过"

// 财政系统按原生类型查找金库，保留该类型，只替换朝圣城的死亡感知描述。
/area/rogue/indoors/town/vault/Initialize()
	. = ..()
	if(SSmapping?.current_map?.map_name == "Pilgrim")
		deathsight_message = "朝圣堡内，森严的高墙守护着王室的财富"

/area/rogue/indoors/town/steward/grim
	deathsight_message = "总管室里，账簿与税单堆满了案头"

/area/rogue/indoors/town/dwarfin/grim
	first_time_text = "朝圣城工匠公会"
	deathsight_message = "蒸汽和烟雾遮住了视野的边缘，眼前是飞溅的火星和转动的齿轮"

/area/rogue/indoors/town/magician/grim
	name = "苍蓝之地大学"
	first_time_text = "苍蓝之地大学"
	converted_type = /area/rogue/outdoors/exposed/magiciantower/grim
	deathsight_message = "奥术涌动，蓝紫色的雾气在眼角打旋"

/area/rogue/outdoors/exposed/magiciantower/grim
	name = "大学塔楼"
	town_area = TRUE
	converted_type = /area/rogue/indoors/town/magician/grim
	deathsight_message = "塔顶萦绕着蓝紫色的奥术雾气"

/area/rogue/indoors/town/tavern/grim
	name = "红脸沼民旅店"
	first_time_text = "红脸沼民旅店"
	deathsight_message = "酒馆里，昏暗灯光下的客人有的四散逃开，有的留在原地围观"

/area/rogue/indoors/town/bath/grim
	name = "静水浴场"
	deathsight_message = "流水的声音穿过蒸汽，暗紫色的灯光照亮了浴场一角"

/area/rogue/indoors/town/bath/grim/abyssorbath
	name = "阿比索尔圣祠"
	first_time_text = "阿比索尔圣祠"

/area/rogue/indoors/town/bath/grim/keep
	name = "城堡浴室"
	keep_area = TRUE
	ceiling_protected = TRUE

/area/rogue/indoors/town/bath/grim/steward
	name = "总管浴室"
	keep_area = TRUE
	ceiling_protected = TRUE

/area/rogue/indoors/inq/chapel
	name = "普赛顿礼拜堂"
	first_time_text = "普赛顿礼拜堂"

/area/rogue/indoors/inq/embassy
	name = "奥塔瓦大使馆"
	first_time_text = "奥塔瓦大使馆"

/area/rogue/indoors/town/church/grim
	name = "十神之家"
	converted_type = /area/rogue/outdoors/exposed/church/grim

/area/rogue/indoors/town/church/grim/infirmary
	name = "十神医务室"

/area/rogue/outdoors/exposed/church/grim
	name = "教堂庭院"
	converted_type = /area/rogue/indoors/town/church/grim

/area/rogue/indoors/town/church/chapel/grim
	name = "十神大教堂"
	first_time_text = "十神大教堂"
	converted_type = /area/rogue/outdoors/exposed/church/grim

/area/rogue/indoors/town/church/chapel/grim/almonry
	name = "伊欧拉施济院"
	first_time_text = "伊欧拉施济院"

/area/rogue/indoors/town/church/basement/grim
	name = "大教堂墓穴"
	first_time_text = "大教堂墓穴"
	deathsight_message = "烛光下，向十神立誓的圣所中香烟缭绕"

/area/rogue/indoors/town/church/import
	name = "教会货仓"
	droning_sound = null
	droning_sound_dawn = null

/area/rogue/indoors/town/pestra_sanctum/grim
	name = "佩斯特拉墓穴"
	first_time_text = "佩斯特拉墓穴"
	droning_sound = 'sound/music/area/catacombs.ogg'
	droning_sound_dusk = null
	droning_sound_night = null
	spookysounds = SPOOKY_MYSTICAL
	spookynight = SPOOKY_MYSTICAL
	keep_area = TRUE
	deathsight_message = "黑暗的墓穴深处传来低沉的震颤，仿佛有一颗心脏在脑海里跳动"

/area/rogue/indoors/town/zhurch
	name = "教团礼拜堂"
	droning_sound = 'sound/music/area/gloom.ogg'
	droning_sound_dusk = null
	droning_sound_night = null
	deathsight_message = "一座偏僻的礼拜堂"

/area/rogue/under/town/basement/grim
	name = "朝圣城地下室"

/area/rogue/under/town/basement/keep/grim
	name = "朝圣堡地下室"

/area/rogue/under/town/basement/townarena
	name = "雷霆穹顶"
	first_time_text = "雷霆穹顶竞技场"
	droning_sound = 'sound/music/area/manorgarri.ogg'
	droning_sound_dusk = null
	droning_sound_night = null

/area/rogue/under/town/basement/grim/townarenaview
	name = "雷霆穹顶观众席"
	first_time_text = "雷霆穹顶"
	viewing_area = TRUE

/area/rogue/outdoors/exposed/under/sewer/grim
	name = "朝圣城下水道"
	converted_type = /area/rogue/under/town/sewer

// 盆地和林地。沿用 Ratwood 的区域父类，保留地表生成器、伏击和职业判定。
/area/rogue/outdoors/rtfield/grim
	name = "锯齿盆地"
	first_time_text = "锯齿盆地"
	converted_type = /area/rogue/indoors/shelter/rtfield/grim
	deathsight_message = "两面峭壁之间，河水穿过荒野"

/area/rogue/outdoors/rtfield/grim/south
	name = "锯齿盆地南部"
	first_time_text = "锯齿盆地南部"
	deathsight_message = "荒野中一处林木环抱的盆地"

/area/rogue/indoors/shelter/rtfield/grim
	name = "锯齿盆地庇护所"
	threat_region = THREAT_REGION_AZURE_BASIN
	converted_type = /area/rogue/outdoors/rtfield/grim
	deathsight_message = "城墙附近，荒野中的一处遮蔽地"

/area/rogue/outdoors/rtfield/eora/grim
	converted_type = /area/rogue/indoors/shelter/rtfield/grim
	deathsight_message = "参天大树旁，盛开的樱花环绕四周"

/area/rogue/outdoors/rtfield/abandonedhotsprings/grim
	name = "蛛患温泉"
	first_time_text = "蛛患温泉"
	converted_type = /area/rogue/indoors/abandonedhotsprings/grim

/area/rogue/indoors/abandonedhotsprings/grim
	name = "蛛患温泉浴舍"
	threat_region = THREAT_REGION_AZURE_BASIN
	converted_type = /area/rogue/outdoors/rtfield/abandonedhotsprings/grim
	deathsight_message = "沼泽上方，樱花盛放，蜘蛛窸窣作响"

/area/rogue/druidsgrove/grim
	parent_type = /area/rogue/outdoors/town/grove
	name = "锯齿林地德鲁伊圣林"
	first_time_text = "德鲁伊圣林"
	threat_region = THREAT_REGION_AZURE_GROVE
	converted_type = /area/rogue/druidsgrove/grim/tree

/area/rogue/druidsgrove/grim/tree
	parent_type = /area/rogue/indoors/town/grove
	name = "德鲁伊圣树"
	first_time_text = "德鲁伊圣树"
	threat_region = THREAT_REGION_AZURE_GROVE
	converted_type = /area/rogue/druidsgrove/grim

/area/rogue/outdoors/woods/grim
	name = "锯齿林地"
	first_time_text = "锯齿林地"
	converted_type = /area/rogue/indoors/shelter/woods/grim
	deathsight_message = "锯齿林地深处"

/area/rogue/outdoors/woods/grim/north
	name = "锯齿林地北部"
	deathsight_message = "河水蜿蜒流过锯齿林地，入海口处峭壁嶙峋"

/area/rogue/outdoors/woods/grim/northeast
	name = "锯齿林地东北部"

/area/rogue/outdoors/woods/grim/northwest
	name = "锯齿林地西北部"

/area/rogue/outdoors/woods/grim/south
	name = "锯齿林地南部"

/area/rogue/outdoors/woods/grim/southeast
	name = "锯齿林地东南部"

/area/rogue/outdoors/woods/grim/southwest
	name = "锯齿林地西南部"

/area/rogue/indoors/shelter/woods/grim
	name = "锯齿林地庇护所"
	threat_region = THREAT_REGION_AZURE_GROVE
	converted_type = /area/rogue/outdoors/woods/grim
	deathsight_message = "锯齿林地里的一处遮蔽地"

/area/rogue/outdoors/woods/grim/northeast/wardenscheckpoint
	name = "守林人哨卡"
	first_time_text = "守林人哨卡"
	converted_type = /area/rogue/indoors/shelter/woods/grim/northeast/wardenscheckpoint

/area/rogue/indoors/shelter/woods/grim/northeast/wardenscheckpoint
	parent_type = /area/rogue/indoors/town/warden
	name = "守林人哨卡内室"
	town_area = FALSE
	threat_region = THREAT_REGION_AZURE_GROVE
	converted_type = /area/rogue/outdoors/woods/grim/northeast/wardenscheckpoint
	deathsight_message = "锯齿林地深处，残破的围墙之内"

// 港口和南岸属于城外盆地。北岸、胆木林及其下方的任务点归海岸。
/area/rogue/outdoors/beach/grim
	parent_type = /area/rogue/outdoors/beach/harbor
	name = "朝圣港"
	first_time_text = "朝圣港"
	threat_region = THREAT_REGION_AZURE_BASIN
	deathsight_message = "一处繁忙的码头，人影来来往往，看不清面目"

/area/rogue/outdoors/beach/south/grim
	name = "锯齿海岸"
	first_time_text = "锯齿海岸"
	threat_region = THREAT_REGION_AZURE_BASIN
	detail_text = null
	deathsight_message = "淡水岸边，宽阔的码头一直延伸到城下"

/area/rogue/outdoors/beach/north/grim
	name = "苦水海岸"
	first_time_text = "苦水海岸"
	threat_region = THREAT_REGION_AZUREAN_COAST
	deathsight_message = "峭壁下的海岸，远处有座灯塔，南边是一处幽深的海湾"

/area/rogue/outdoors/beach/forest/hamlet/grim
	name = "胆木林村落"
	first_time_text = "胆木林村落"
	converted_type = /area/rogue/indoors/shelter/pilgrim_coast

/area/rogue/outdoors/beach/forest/north/grim
	name = "胆木林北部"
	first_time_text = "胆木林北部"
	converted_type = /area/rogue/indoors/shelter/pilgrim_coast

/area/rogue/outdoors/beach/forest/south/grim
	name = "胆木林南部"
	first_time_text = "胆木林南部"
	converted_type = /area/rogue/indoors/shelter/pilgrim_coast

/area/rogue/indoors/shelter/pilgrim_coast
	name = "苦水海岸庇护所"
	threat_region = THREAT_REGION_AZUREAN_COAST
	converted_type = /area/rogue/outdoors/beach/north/grim

/area/rogue/indoors/cave/east/grim
	name = "苦水海岸东部洞穴"
	first_time_text = "苦水海岸东部洞穴"
	threat_region = THREAT_REGION_AZUREAN_COAST
	converted_type = /area/rogue/outdoors/beach/north/grim

/area/rogue/under/cave/grim/hamlet
	name = "胆木林村道地穴"
	threat_region = THREAT_REGION_AZUREAN_COAST
	deathsight_message = "地窖和隧道间弥漫着村落海岸的湿雾"

// 沼泽
/area/rogue/outdoors/bog/north/grim
	name = "腐肠沼泽西北部"
	first_time_text = "腐肠沼泽"
	converted_type = /area/rogue/indoors/shelter/bog/grim
	deathsight_message = "潮湿的沼泽里，水流穿过纠缠的树根和芦苇"

/area/rogue/outdoors/bog/north/grim/ne
	name = "腐肠沼泽东北部"
	deathsight_message = "悬崖的阴影下，树根与芦苇交错，空气湿热难耐"

/area/rogue/outdoors/bog/south/grim
	name = "腐肠沼泽西南部"
	first_time_text = "腐肠沼泽"
	converted_type = /area/rogue/indoors/shelter/bog/grim
	deathsight_message = "密密层层的根须和芦苇间，湿气沉沉压来"

/area/rogue/outdoors/bog/south/grim/se
	name = "腐肠沼泽东南部"
	deathsight_message = "树根与芦苇密如丛林，空气里满是水汽"

/area/rogue/indoors/shelter/bog/grim
	name = "腐肠沼泽庇护所"
	converted_type = /area/rogue/outdoors/bog/north/grim
	threat_region = THREAT_REGION_TERRORBOG
	deathsight_message = "避开腐肠沼泽浓雾的一处阴暗藏身地"

/area/rogue/indoors/shelter/bog/bogmanfort
	parent_type = /area/rogue/indoors/shelter/bog/grim
	name = "沼泽人要塞"
	ceiling_protected = TRUE

/area/rogue/indoors/shelter/bog/skeletonfort/grim
	parent_type = /area/rogue/indoors/shelter/bog/grim
	name = "骷髅要塞"
	deathsight_message = "荒草丛生的堡垒隐在藤蔓与浓雾之后"

/area/rogue/indoors/cave/bog
	name = "水淹洞穴"
	first_time_text = "水淹洞穴"
	threat_region = THREAT_REGION_TERRORBOG
	river_ambience = TRUE
	deathsight_message = "洞窟里霉味扑鼻，沼泽的污水从中流过"

// 黯尖山及其地下洞窟共用 Ratwood 的山地任务池。
/area/rogue/outdoors/mountains/grim
	name = "锯齿群山"
	deathsight_message = "嶙峋的山峰、树冠与绝壁"

/area/rogue/outdoors/mountains/decap/grim
	name = "黯尖山"
	first_time_text = "黯尖山"
	converted_type = /area/rogue/indoors/shelter/mountains/decap/grim
	deathsight_message = "白雪环绕的尖峰上，怪石嶙峋，裂隙蜿蜒"
	detail_text = null

/area/rogue/indoors/shelter/mountains/decap/grim
	name = "黯尖山避风处"
	converted_type = /area/rogue/outdoors/mountains/decap/grim
	deathsight_message = "积雪深处，嶙峋山岩间有一道曲折的裂隙"

/area/rogue/outdoors/mountains/decap/banditcamp
	name = "强盗营地"
	first_time_text = "强盗营地"
	droning_sound = 'sound/music/area/banditcamp.ogg'
	converted_type = /area/rogue/indoors/shelter/mountains/decap/banditcamp
	ceiling_protected = TRUE
	detail_text = null

/area/rogue/indoors/shelter/mountains/decap/banditcamp
	name = "强盗营帐"
	first_time_text = "强盗营地"
	droning_sound = 'sound/music/area/banditcamp.ogg'
	converted_type = /area/rogue/outdoors/mountains/decap/banditcamp
	ceiling_protected = TRUE

/area/rogue/under/cave/grim
	name = "锯齿群山洞穴"

/area/rogue/under/cave/grimspyre
	name = "黯尖山洞窟"
	first_time_text = "黯尖山洞窟"
	threat_region = THREAT_REGION_MOUNT_DECAP
	droning_sound = 'sound/music/area/decap_deeper.ogg'
	deathsight_message = "嶙峋山岩与蜿蜒裂缝深处，空气里飘着火山灰"

/area/rogue/under/cave/grimspyre/depths
	name = "黯尖山深处"
	ceiling_protected = TRUE

/area/rogue/under/cave/grimspyre/depths/ancientforge
	name = "古代矮人工坊"
	first_time_text = "古代矮人工坊"
	droning_sound = 'sound/music/area/dwarf.ogg'

/area/rogue/under/cave/taricheamanor
	name = "塔里凯亚庄园"
	first_time_text = "塔里凯亚庄园"
	threat_region = THREAT_REGION_MOUNT_DECAP
	ceiling_protected = TRUE
	droning_sound = 'sound/music/area/manor2.ogg'
	deathsight_message = "群峰高耸，犬牙交错"

/area/rogue/under/underdark/grim
	name = "黯渊中部"
	first_time_text = "黯渊"
	threat_region = THREAT_REGION_MOUNT_DECAP

/area/rogue/under/underdark/north/grim
	name = "熔蚀墓穴"
	first_time_text = "熔蚀墓穴"
	threat_region = THREAT_REGION_MOUNT_DECAP

/area/rogue/under/underdark/south/grim
	name = "黯渊南部"
	first_time_text = "黯渊南部"
	threat_region = THREAT_REGION_MOUNT_DECAP

// 地下遗迹与首领房。王座厅直接继承本地 bossroom，门外走廊归庄园。
/area/rogue/under/cave/licharena/grim
	name = "巫妖庄园"
	first_time_text = "巫妖庄园"
	deathsight_message = "残破的庄园里遍地尸骸，每个转角都潜伏着复生的亡者"

/area/rogue/under/cave/licharena/bossroom/grim
	name = "巫妖实验室"
	first_time_text = "巫妖实验室"
	deathsight_message = "一间破败的实验室，死亡与腐败的气息挥之不去"

/area/rogue/under/cave/dukecourt/grim
	name = "陷落庄园"
	first_time_text = "陷落庄园"
	deathsight_message = "一座荒废的庄园，心智健全的人早已离开"

/area/rogue/under/cave/peace/grim
	name = "静谧洞穴"

/area/rogue/under/cave/spider/grim
	name = "蛛巢洞穴"
	first_time_text = "蛛巢隧道"
	deathsight_message = "隧道中，阴影里的蜘蛛正成群爬动"

/area/rogue/under/cave/spider/lost
	name = "失落墓穴"
	first_time_text = "失落墓穴"
	ceiling_protected = TRUE
	deathsight_message = "一座失落的墓穴，成群蜘蛛在暗处蠕动"

/area/rogue/under/cave/abyssor
	name = "深渊石窟"
	droning_sound = 'sound/music/area/peace.ogg'

/area/rogue/under/cave/abyssor/inner/grim
	// 圣所内沿用梦者的室内环境，外层石窟仍保留洞穴伏击。
	parent_type = /area/rogue/indoors/dreamer
	name = "深渊圣所"
	first_time_text = "深渊圣所"

/area/rogue/under/cave/water_temple
	name = "沉水神殿"
	droning_sound = 'sound/music/area/sewers.ogg'
	ceiling_protected = TRUE

/area/rogue/under/cave/water_temple/one
	name = "沉水神殿净化室"
	first_time_text = "净化室"
	deathsight_message = "沉水神殿入口处，机关运转的低鸣让地面微微震颤"

/area/rogue/under/cave/water_temple/two
	name = "沉水神殿加工室"
	first_time_text = "加工室"
	deathsight_message = "沉水神殿深处，视野随着机关的运转而晃动"

/area/rogue/under/cave/water_temple/three
	name = "沉水神殿灌注室"
	first_time_text = "灌注室"
	deathsight_message = "沉水神殿最深处，机关震得人几乎看不清前方"

/area/rogue/under/cave/water_temple/lootroom
	name = "沉水神殿遗物宝库"
	first_time_text = "遗物宝库"
	deathsight_message = "沉水神殿里寂静的宝库，厚墙挡住了机关的大半震动"

// 狩猎按完整区域类型查询足迹和猎物权重。将朝圣城野外各区归入原生栖息地，
// 避免跨过林区边界时足迹中断，也无需在此复制各个猎物的权重数值。
/proc/z121_pilgrim_hunting_areas()
	var/static/list/habitats = list(
		/area/rogue/outdoors/rtfield = typesof(/area/rogue/outdoors/rtfield/grim),
		/area/rogue/outdoors/woods = typesof(/area/rogue/outdoors/woods/grim),
		/area/rogue/outdoors/beach = list(/area/rogue/outdoors/beach/grim, /area/rogue/outdoors/beach/north/grim, /area/rogue/outdoors/beach/south/grim),
		/area/rogue/outdoors/beach/forest = list(/area/rogue/outdoors/beach/forest/hamlet/grim, /area/rogue/outdoors/beach/forest/north/grim, /area/rogue/outdoors/beach/forest/south/grim),
		/area/rogue/outdoors/bog = typesof(/area/rogue/outdoors/bog/north/grim, /area/rogue/outdoors/bog/south/grim),
		/area/rogue/under/cavewet/bogcaves = list(/area/rogue/indoors/cave/bog),
		/area/rogue/outdoors/mountains = list(/area/rogue/outdoors/mountains/grim),
		/area/rogue/outdoors/mountains/decap = list(/area/rogue/outdoors/mountains/decap/grim, /area/rogue/outdoors/mountains/decap/banditcamp),
		/area/rogue/indoors/cave = list(/area/rogue/indoors/cave/east/grim),
		/area/rogue/under/cave = typesof(/area/rogue/under/cave/grim, /area/rogue/under/cave/grimspyre),
		/area/rogue/under/cave/spider = list(/area/rogue/under/cave/spider/grim, /area/rogue/under/cave/spider/lost),
		/area/rogue/under/underdark = list(/area/rogue/under/underdark/grim, /area/rogue/under/underdark/north/grim, /area/rogue/under/underdark/south/grim)
	)
	return habitats

/datum/map_adjustment/template/rockhill/pilgrim/on_mapping_init()
	. = ..()
	var/list/habitats = z121_pilgrim_hunting_areas()
	// 狩猎与地图子系统没有固定初始化顺序，同时更新原始分组及按区域类型建立的索引。
	for(var/list/group as anything in list(GLOB.main_forest, GLOB.coastal_forest, GLOB.bog_mire, GLOB.mountains, GLOB.caves, GLOB.underdark))
		for(var/base_area in habitats)
			if(!(base_area in group))
				continue
			group |= habitats[base_area]
			for(var/pilgrim_area in habitats[base_area])
				SShunting.area_lookup[pilgrim_area] = group

/datum/hunting_category/New()
	. = ..()
	if(SSmapping?.current_map?.map_name != "Pilgrim" || !length(preferred_areas))
		return
	var/list/habitats = z121_pilgrim_hunting_areas()
	for(var/base_area in habitats)
		if(!preferred_areas[base_area])
			continue
		for(var/pilgrim_area in habitats[base_area])
			preferred_areas[pilgrim_area] = preferred_areas[base_area]
