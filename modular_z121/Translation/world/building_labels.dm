/// Map-authored labels only. Keys and routing addresses stay in their original spelling.
/proc/get_building_display(value)
	if(!istext(value) || !length(value))
		return value
	var/static/list/labels = list(
		"chaplain's tower" = "司祭塔", "forbidden archive" = "禁书档案室", "idol of noc" = "诺克神像",
		"inner shrine" = "内殿", "keeper dungeon" = "看守人地牢", "knight's armory" = "骑士军械库",
		"pestra's gift" = "佩斯特拉的馈赠", "pestra's toll" = "佩斯特拉的代价", "shrine of noc" = "诺克神龛",
		"shutters" = "百叶窗", "stash" = "藏物处", "very fancy toilet" = "华贵的便座",
		"consultation hole" = "告解孔", "reinforced roof" = "加固屋顶", "suspicious stone wall" = "可疑的石墙", "window bars" = "窗栅",
		"a man's throne is his throne" = "谁说这就不能是他的宝座？",
		"a wooden partition with a non-suspicious hole. for exchanging confessions and counsel" = "一面开了孔的木隔板。孔当然没什么可疑的，只供告解与劝导。",
		"abandoned fort" = "废弃要塞", "abandoned hut" = "废弃小屋", "abandoned old church" = "废弃旧教堂",
		"absolver's chambers" = "赦罪师寝室", "absolver's wing" = "赦罪师侧厅", "academy" = "学院", "academy store" = "学院商店",
		"acolytes room" = "侍僧居室", "agonies & indignities" = "苦痛与屈辱", "alchemy laboratory" = "炼金实验室", "alcohol storage" = "酒库",
		"allfather's shrine" = "众父神龛", "ancient library" = "古老图书馆", "ancient mansion" = "古老宅邸",
		"apothecary" = "药房", "apothecary service hatch" = "药房取药窗口", "apothecary's office" = "药剂师办公室",
		"apprentice's bedroom" = "学徒卧室", "archivist's bedroom" = "档案员卧室", "archivist's study" = "档案员书房",
		"arcyne fortress" = "奥术要塞", "arcyne studies wing" = "奥术研究侧厅", "arena" = "竞技场", "arenaground" = "比武场",
		"armamentarium" = "武备库", "armory" = "军械库", "armory and vault" = "军械库与金库", "artificers workshop" = "匠师工坊",
		"artisan guild" = "工匠行会", "artisan guild first floor" = "工匠行会一楼",
		"atria interiora" = "内庭", "atrium culinae" = "厨房前庭", "atrium viriditatis" = "绿荫庭院", "attic" = "阁楼", "attic access" = "阁楼入口",
		"azeb outpost" = "阿塞卜前哨", "azure justiciar" = "蔚蓝司法厅", "azure university" = "蔚蓝大学",
		"back door" = "后门", "back entrance" = "后入口", "back supply passage" = "后方运货通道", "bad room" = "坏房间",
		"balcony" = "阳台", "balcony access" = "阳台入口", "bandit woods" = "强盗林", "barkeep's quarters" = "酒保住处",
		"baron manor" = "男爵庄园", "baron's bedchamber" = "男爵卧室", "baron's chambers" = "男爵寝室",
		"baron's manor" = "男爵庄园", "baron's office" = "男爵办公室", "baron's stables" = "男爵马厩",
		"barracks" = "营房", "basement" = "地下室", "bastion wall" = "堡垒城墙",
		"bath" = "浴室", "bath chamber" = "浴室", "bath house" = "浴场", "bath room" = "浴室", "bath-house" = "浴场",
		"bathhouse" = "浴场", "bathhouse external" = "浴场外侧", "bathhouse lobby" = "浴场大厅", "bathmaster's office" = "浴场主管办公室",
		"bathouse" = "浴场", "bathouse vault" = "浴场金库", "bathroom" = "浴室", "bazaar" = "集市",
		"bed chamber" = "寝室", "bedchambers" = "寝室", "bedroom" = "卧室", "bishop's room" = "主教居室", "blacksmith" = "铁匠铺",
		"bog - cursed mire fortress" = "沼泽 - 诅咒泥沼要塞", "bog - eastern tower" = "沼泽 - 东塔", "bog - fallen church" = "沼泽 - 陷落教堂",
		"bog - mountain fortress" = "沼泽 - 山地要塞", "bog - old wizard's tower" = "沼泽 - 旧法师塔",
		"bog - orc encampment" = "沼泽 - 兽人营地", "bog - western tower" = "沼泽 - 西塔",
		"break room" = "休息室", "bridge" = "舰桥", "bridge..?" = "桥……？", "broom closet" = "清扫用具间",
		"bunk 1" = "一号铺位", "bunk 2" = "二号铺位", "bunk 3" = "三号铺位", "bunks" = "铺位",
		"cabin 1" = "一号船舱", "cabin 2" = "二号船舱", "captain's quarter" = "队长住处", "captain's quarters" = "队长住处",
		"casemata" = "堡垒掩体", "castellan's quarters" = "城堡总管住处", "cathedral" = "大教堂", "cell" = "牢房", "cell door" = "牢门",
		"cellar" = "地窖", "chamber of reflection" = "静思室", "chamber of the martyr" = "殉道者居室",
		"chapel" = "礼拜堂", "chaplain's chamber" = "司铎居室", "chaplain's counselry" = "司铎辅导室", "chief's room" = "首领居室",
		"chimney" = "烟囱", "chirurgeon's quarters" = "外科医师住处", "church" = "教堂", "church - main hall" = "教堂 - 主厅",
		"church cells" = "教堂牢房", "church district" = "教堂区", "church kitchen" = "教堂厨房", "church lower level" = "教堂下层",
		"church lower level - private" = "教堂下层 - 私人区域", "church of the ten" = "十神教堂", "church of the ten - west" = "十神教堂向西",
		"church under-entrance" = "教堂地下入口", "church's district" = "教堂区", "church's gates" = "教堂大门", "churchling dormitory" = "侍童宿舍",
		"city watch barracks" = "城镇守卫营房", "clerk bedroom" = "书记官卧室", "clerk's quarters" = "书记官住处",
		"clinic" = "诊所", "closet" = "储物间", "common room" = "公共休息室", "communal room" = "公共休息室",
		"confessional" = "告解室", "cook's quarters" = "厨师住处", "council chamber" = "议会厅",
		"councillor's quarters i" = "一号议员居室", "councillor's quarters ii" = "二号议员居室", "councillor's quarters iii" = "三号议员居室",
		"court magos's room" = "宫廷法师居室", "court of justice" = "法庭", "court physician's office" = "宫廷医师办公室",
		"courtyard" = "庭院", "crafter's guild" = "工匠行会", "crew quarters" = "船员住舱", "cryo room" = "低温室",
		"crypt foyer" = "墓室前厅", "crypt great mausoleum" = "地下大陵墓", "cryptae" = "地下墓室",
		"cursed mire fortress" = "诅咒泥沼要塞", "custos carceris subterranei" = "地牢看守室", "deep desert drinking hole" = "大漠深处的酒馆",
		"detention" = "拘留室", "dining room" = "餐厅", "discipline chambers" = "惩戒室", "display room" = "陈列室", "dock" = "码头", "docks" = "码头",
		"dominus acolytorum" = "侍僧长居室", "dominus templariorum" = "圣堂骑士长居室", "domus martyris" = "殉道者居所",
		"domus novitiorum" = "初学者居所", "domus residentiae" = "起居舍", "domus sacerdotis" = "祭司居所", "domus sanationis" = "疗愈所",
		"dormitory" = "宿舍", "drawbridge" = "吊桥", "ducal crypt" = "公爵墓穴", "dungeon access" = "地牢入口",
		"dungeoneer's office" = "典狱官办公室", "dungeoneer's quarters" = "典狱官住处", "dungeons" = "地牢",
		"dwarven bridge" = "矮人桥", "dwarven gate" = "矮人大门", "dwarven keep" = "矮人要塞",
		"east gate" = "东门", "east wing" = "东翼", "east wing entrance" = "东翼入口", "eastern mines" = "东部矿井",
		"eastern mines - danger" = "东部矿井 - 危险", "eastern tower" = "东塔", "employee lounge" = "员工休息室", "employee quarters" = "员工住处",
		"engineer's shop" = "工程师店铺", "engineer's shop below" = "工程师店铺在下方", "engineer's storage" = "工程师库房",
		"engineer's workshop" = "工程师工坊", "engineering" = "轮机舱", "engineering guild" = "工程师行会",
		"escape door" = "逃生门", "escape route" = "逃生通道", "evil ass lava  dungeon" = "该死的熔岩地牢",
		"evil ass lava  dungeon - under construction!!" = "该死的熔岩地牢——施工中！！", "examination room" = "诊疗室", "exitus ad hortum" = "通往花园",
		"fallen church" = "陷落教堂", "fancy room i" = "一号上等客房", "fancy room ii" = "二号上等客房", "fancy room iii" = "三号上等客房",
		"farm" = "农场", "feast hall" = "宴会厅", "ferry shuttle" = "渡船", "follow the road" = "沿路前行", "food shop" = "食品店",
		"fortune teller" = "占卜帐篷", "free room" = "免费客房", "front desk" = "前台",
		"gambling den" = "赌坊", "gaol" = "监牢", "garden" = "花园", "garrison" = "驻军营地",
		"garrison - southgate" = "驻军营地 - 南门", "garrison - westgate" = "驻军营地 - 西门", "garrison barracks" = "驻军营房",
		"garrison watchhouse" = "驻军岗楼", "garrison watchhouse desk" = "驻军岗楼值班台", "gate bypass" = "城门绕行通道",
		"gate fort" = "城门堡垒", "gatehouse" = "门楼", "gatekeep" = "守门堡", "gloryholes" = "寻欢隔间", "goblin fort" = "哥布林要塞",
		"graggarite altar" = "格拉加尔祭坛", "graveyard" = "墓地", "greenhouse roof" = "温室屋顶", "guard house" = "卫兵岗楼",
		"guard's barracks" = "卫兵营房", "guard's quarters" = "卫兵住处", "guest bedchamber" = "客卧", "guest room" = "客房", "guild" = "行会",
		"guild - engineer's workshop storefront" = "行会 - 工程师工坊店面", "guild - front reception" = "行会 - 接待前厅",
		"guild - guidmaster's office" = "行会 - 会长办公室", "guild backdoor" = "行会后门", "guild engineer's workshop" = "行会工程师工坊",
		"guild smith forge" = "行会锻炉", "guild smithy" = "行会铁匠铺", "guild smithy exterior" = "行会铁匠铺外侧",
		"guild smithy front" = "行会铁匠铺门前", "guild terrace" = "行会露台", "guild vault" = "行会金库", "guildmaster's bedroom" = "行会会长卧室",
		"hall" = "大厅", "hamlet inn" = "村庄旅店", "hand's chambers" = "执政之手寝室", "harbor entrance" = "港口入口",
		"harbormasters quarters" = "港务长住处", "head physician's office" = "首席医师办公室", "healer's wing" = "医护侧厅",
		"hearth gate" = "炉火之门", "heir's apartment" = "继承人寓所", "heir's room" = "继承人居室", "heir's suite" = "继承人套房",
		"hell gate" = "地狱之门", "high inquisitor's office" = "大审判官办公室", "hightown gate - exterior" = "高镇城门 - 外侧",
		"hightown gate - interior" = "高镇城门 - 内侧", "hightown gatehouse" = "高镇门楼", "hightown street shop" = "高镇街边商铺", "hightown streetshop" = "高镇街边商铺",
		"holding cell" = "拘留室", "holding cell access" = "拘留室入口", "holding cells" = "拘留区", "holding pens" = "关押围栏", "holy storage" = "圣物库",
		"hospital ship" = "医疗船", "if closed check the workshop!" = "若店门关着，请到工坊找我！",
		"inn" = "旅店", "inn's kitchen" = "旅店厨房", "inner bailey gate" = "内堡城门", "inner north gate" = "内北门", "inner south gate" = "内南门",
		"inquisition" = "宗教审判所", "inquisition cell" = "审判所牢房", "inquisition manor" = "审判所庄园", "inquisition quarters" = "审判所宿舍",
		"inquisition ship" = "审判所舰船", "inquisitorial manor" = "审判所庄园", "inquisitorial wing" = "审判所侧厅",
		"interrogation" = "审讯处", "interrogation room" = "审讯室", "invisible bridge" = "隐形桥", "it certainly looks like a bridge..?" = "看着倒像是座桥……？",
		"jesters chambers" = "弄臣寝室", "justiciar" = "司法厅", "justiciary" = "司法厅", "keep" = "要塞",
		"keep - study" = "要塞 - 书房", "keep feasthall" = "要塞宴会厅", "keep front gate" = "要塞正门", "keep gatehouse" = "要塞门楼",
		"keep holding cells" = "要塞拘留区", "keep side-passage" = "要塞侧道", "keeper dorm 1" = "一号守护者宿舍",
		"keeper dorm 2" = "二号守护者宿舍", "keeper dormitories" = "守护者宿舍", "keeper sanctuary" = "守护者圣所",
		"kitchen" = "厨房", "kitchen storage" = "厨房储藏室", "kitchen store" = "厨房库房", "knight captain's quarters" = "骑士队长住处",
		"knight emergency access" = "骑士应急通道", "knight's dorm" = "骑士宿舍", "knight's quarters i" = "一号骑士居室",
		"knight's quarters ii" = "二号骑士居室", "knight's stash" = "骑士藏物间",
		"laboratory" = "实验室", "last stop saloon" = "终站酒馆", "latrine" = "茅厕", "library" = "图书馆", "lighthouse" = "灯塔",
		"locus fornax" = "炉房", "locus lavacri" = "浴室", "lord's apartment" = "领主寓所", "lord's closet" = "领主衣帽间", "lord's office" = "领主办公室",
		"lower major containment chamber gate" = "下层主收容室大门",
		"lowtown" = "下城区", "lowtown - south" = "下城区向南", "lowtown - southwest" = "下城区向西南",
		"lowtown apothecary" = "下城区药房", "lowtown baron's manor" = "下城区男爵庄园", "lowtown baron's manor - foyer" = "下城区男爵庄园 - 门厅",
		"lowtown eatery" = "下城区餐馆", "lowtown inn" = "下城区旅店", "lowtown north gatehouse" = "下城区北门楼",
		"lowtown slaver house" = "下城区奴隶贩邸宅", "lowtown slaver house - slaver's quarters" = "下城区奴隶贩邸宅 - 奴隶贩住处",
		"lowtown smithy" = "下城区铁匠铺", "lowtown smithy peddler key" = "下城区铁匠铺货郎机钥匙", "lowtown square" = "下城区广场", "lowtown watchhouse" = "下城区岗楼",
		"lucky winner cell" = "幸运赢家牢房", "luxury room i" = "一号豪华客房", "luxury room ii" = "二号豪华客房",
		"luxury room iii" = "三号豪华客房", "luxury room iv" = "四号豪华客房", "luxury room v" = "五号豪华客房",
		"luxury suite 3" = "三号豪华套房", "luxury suite i" = "一号豪华套房", "luxury suite ii" = "二号豪华套房",
		"luxury suite iii" = "三号豪华套房", "luxury suite iv" = "四号豪华套房", "luxury suite v" = "五号豪华套房",
		"mages dormitory" = "法师宿舍", "mages tower" = "法师塔", "magician's tower" = "法师塔", "mamaluk watchhouse" = "马穆鲁克岗楼",
		"maneater well" = "食人井", "manor" = "庄园", "manor entrance" = "庄园入口", "manor gatehouse" = "庄园门楼",
		"manor guest room" = "庄园客房", "manor guestroom i" = "庄园一号客房", "manor guestroom i key" = "庄园一号客房钥匙", "manor's gate" = "庄园大门",
		"marshal's parlor" = "元帅会客厅", "marshal's quarter" = "元帅住处", "marshall's office" = "元帅办公室", "mayor's house" = "镇长宅邸",
		"medical equipment storage" = "医疗设备库", "medical storage" = "医用物资库", "meeting room" = "会议室",
		"mercenaries guild" = "佣兵公会", "mercenary den" = "佣兵窝点", "mercenary house" = "佣兵会馆", "mercenary's den" = "佣兵窝点",
		"mercenary's wing" = "佣兵侧厅", "merchant inner" = "商行内间", "merchant lounge" = "商人会客厅", "merchant under-passage" = "商行地下通道",
		"merchant's bedroom" = "商人卧室", "merchant's guild" = "商人行会", "merchant's room" = "商人居室", "merchant's shop" = "商铺",
		"merchantry" = "商行", "merchants quarters" = "商人住处", "mess" = "食堂", "mess hall" = "食堂", "middle shop" = "中央商铺",
		"miner's lodge" = "矿工小屋", "mortician quarters" = "殡葬师住处", "mount golgotha crypt" = "戈尔戈萨山墓室",
		"mount golgotha crypt directions" = "戈尔戈萨山墓室指引", "mount golgotha crypt of her dignified grace" = "尊贵女士的戈尔戈萨山墓室",
		"mountain fortress" = "山地要塞", "murder pass" = "杀生隘口", "nighmaster's chamber" = "夜主寝室", "nighmaster's office" = "夜主办公室",
		"nightmaster's office" = "夜主办公室", "noc's eye" = "诺克之眼", "north gate" = "北门", "north gatehouse" = "北门楼", "north house" = "北区民居",
		"office" = "办公室", "office of the high marshall" = "大元帅办公室", "old crypt" = "古墓", "old goblin encampment" = "旧哥布林营地",
		"old inn" = "旧旅店", "old tunnels" = "旧隧道", "old wizard's tower" = "旧法师塔", "orc encampment" = "兽人营地",
		"orthodixist's chamber" = "正教徒居室", "orthodoxist i" = "一号正教徒居室", "orthodoxist ii" = "二号正教徒居室",
		"orthodoxist iii" = "三号正教徒居室", "orthodoxist wing" = "正教徒侧厅", "orthodoxist's chamber i" = "一号正教徒居室",
		"orthodoxist's chamber ii" = "二号正教徒居室", "orthodoxist's chamber iii" = "三号正教徒居室",
		"our fort" = "我们的堡垒", "our fort. fuck off" = "我们的堡垒。滚开！", "outer bailey gate" = "外堡城门",
		"outer north gate" = "外北门", "outer south gate" = "外南门", "outhouse" = "户外茅厕", "outside guild" = "行会门外", "outside steward" = "总管府门外",
		"palace" = "宫殿", "palace gate" = "宫门", "palace gate interior" = "宫门内侧", "palace gatehouse" = "宫殿门楼",
		"palace kitchen" = "宫廷厨房", "palace throneroom" = "宫殿王座厅", "pantry" = "食品储藏室", "peddler - utility shop" = "货郎机 - 杂货铺",
		"penance" = "苦修室", "persuasion 1" = "一号劝服室", "persuasion 2" = "二号劝服室", "pestra's sanctum" = "佩斯特拉圣所",
		"physician's office" = "医师办公室", "pirate ship" = "海盗船", "prelate's chambers" = "主教寝室", "prelate's office" = "主教办公室",
		"preparation room" = "准备室", "private bathroom" = "私人浴室", "private lounge" = "私人休息室", "private meeting area" = "私人会谈区",
		"private quarters" = "私人住处", "private section" = "私人区域", "private surgery room" = "私人手术室", "public meeting room" = "公共会议室",
		"punishment room" = "惩罚室", "purification" = "净化室", "qasr" = "宫殿", "queens retreat" = "女王别苑", "rat tunnel" = "鼠道",
		"reading room" = "阅览室", "reanimation chamber" = "复生室", "reception desk" = "接待台", "recovery room" = "康复室",
		"restroom" = "洗手间", "retainer's quarters" = "侍从住处", "revivificatorium" = "复生堂", "rockhill orphanage and boarding school" = "岩丘孤儿院暨寄宿学校",
		"rogue den" = "贼窝", "rogue den backroom key" = "贼窝后室钥匙", "roof garden" = "屋顶花园", "rooftop exit" = "屋顶出口",
		"room #1" = "一号房", "room #2" = "二号房", "room #3" = "三号房", "room 2" = "二号房", "room 3" = "三号房", "room 5" = "五号房", "room 6" = "六号房",
		"room 2 - very haunted!!!" = "二号房——闹鬼闹得凶！！！", "room 3 - do not enter" = "三号房——禁止入内", "room 4 - haunted" = "四号房——闹鬼",
		"room i" = "一号房", "room iii" = "三号房", "room iv" = "四号房", "room v" = "五号房", "room vi" = "六号房",
		"room vii" = "七号房", "room viii" = "八号房", "room ix" = "九号房", "room x" = "十号房",
		"rotwood mines" = "腐木谷矿井", "rotwood mines - north" = "腐木谷矿井向北", "rotwood mines - south" = "腐木谷矿井向南",
		"royal balcony" = "皇家阳台", "sallyport" = "出击侧门", "sancta sanctorum" = "至圣所", "sanctuarium transitus" = "渡灵圣所",
		"sargeant office" = "军士办公室", "second floor" = "二楼", "secure section" = "管制区", "secure storage" = "保密库房",
		"sergent's bedchamber" = "军士卧室", "sergent's office" = "军士办公室", "servant quarters" = "仆人住处", "servant's bunks" = "仆人铺位",
		"servant's quarters" = "仆人住处", "service halls" = "勤务走廊", "sewer exit" = "下水道出口", "shaman's room" = "萨满居室",
		"sheikh office" = "谢赫办公室", "ship's hold" = "货舱", "shop" = "商铺", "shophand's bedroom" = "店员卧室",
		"shophands quarters" = "店员住处", "shoppe" = "商铺", "slave auction" = "奴隶拍卖场", "slave dungeon" = "奴隶地牢",
		"slave master's office" = "奴隶主办公室", "slave pen 1" = "一号奴隶围栏", "slave pen 2" = "二号奴隶围栏", "slave pen 3" = "三号奴隶围栏",
		"slave persuasion" = "奴隶劝服室", "slave quarters" = "奴隶住处", "slaver compound" = "奴隶贩大院", "slaver's office" = "奴隶贩办公室",
		"slaver's quarters" = "奴隶贩住处", "smelting room" = "冶炼室", "smith's guild" = "铁匠行会", "smith's room" = "铁匠居室",
		"smithery" = "铁匠铺", "smithing guild" = "锻造行会", "smugglers dock" = "走私码头", "soiler's cellar" = "清污工地窖",
		"soiler's house" = "清污工之家", "soilson's farm" = "农夫农场", "soilsons building one" = "农夫一号屋", "soilsons building two" = "农夫二号屋",
		"solitary confinement" = "禁闭室", "south gate" = "南门", "south gate (exterior)" = "南门（外侧）", "south gate (interior)" = "南门（内侧）",
		"south house" = "南区民居", "south houses" = "南区民居", "southern gate" = "南门", "squire bunk" = "侍从铺位", "squire's dorm" = "侍从宿舍",
		"stable" = "马厩", "stable i" = "一号马厩", "stable ii" = "二号马厩", "stables" = "马厩",
		"stables i" = "一号马厩", "stables ii" = "二号马厩", "stables iii" = "三号马厩", "stables iv" = "四号马厩",
		"stage" = "舞台", "stairs" = "楼梯", "stairwell" = "楼梯间", "steaming room" = "蒸汽浴室",
		"steward" = "宫廷总管", "steward bedroom" = "宫廷总管卧室", "steward desk" = "宫廷总管办事台", "steward's bath" = "宫廷总管浴室",
		"stewardry" = "总管府", "stewardry exterior north" = "总管府外北侧", "stewardry exterior south" = "总管府外南侧",
		"stewardry interior" = "总管府内", "stewardry office" = "总管府办公室", "stockpile" = "物资堆场", "storage" = "储藏室",
		"storage cellar" = "储藏地窖", "storage closet" = "储物间", "storage room" = "储藏室", "store closet" = "储物间",
		"street shop" = "街边商铺", "street shop key" = "街边商铺钥匙", "street shop peddler key" = "街边商铺货郎机钥匙",
		"summoning circle" = "召唤法阵", "surgeon room" = "外科医师居室", "surgery" = "手术室",
		"tailor - desk" = "裁缝铺 - 前台", "tailor shop" = "裁缝铺", "tailoring guild" = "裁缝行会", "tailors quarters" = "裁缝住处",
		"tapster's attic" = "酒保阁楼", "tavern" = "酒馆", "tavern backdoor" = "酒馆后门", "tavern backroom" = "酒馆后室",
		"tavern cellar" = "酒馆地窖", "tavern kitchen" = "酒馆厨房", "tavern lobby" = "酒馆大厅",
		"templar room #1" = "圣堂骑士一号房", "templar room #2" = "圣堂骑士二号房", "templar room #3" = "圣堂骑士三号房",
		"temple" = "神殿", "temple library" = "神殿藏书室", "temple main hall" = "神殿主厅", "temple of the ten" = "十神神殿",
		"temple upper level" = "神殿上层", "temple upper level - private" = "神殿上层 - 私人区域", "tertiary gate" = "第三道门",
		"the council chamber" = "议会厅", "the fort" = "堡垒", "the pit" = "深坑", "the salt mines" = "盐矿", "the temple of the ten" = "十神神殿",
		"the tower" = "高塔", "throne room" = "王座厅", "throne room gate" = "王座厅大门", "throneroom" = "王座厅",
		"throneroom rear patrol tunnel" = "王座厅后方巡逻隧道", "to stewardry" = "通往总管府", "toilet" = "厕所", "torture chamber" = "拷问室",
		"town gate" = "城门", "town gatehouse (south)" = "城镇门楼（南侧）", "tutoring room" = "辅导室", "university" = "大学",
		"upper apothecary" = "药房楼上", "utility shop" = "杂货铺", "vale justiciar" = "谷地司法厅", "vale university" = "谷地大学",
		"vale's pints inn and bath" = "谷地品脱旅店与浴场", "vale's public library" = "谷地公共图书馆", "vale's university" = "谷地大学",
		"vanguard fortress" = "先锋要塞", "vanguard gate" = "先锋之门", "vanguard outpost" = "先锋前哨",
		"vault" = "金库", "vault door" = "金库大门", "veteran's house" = "老兵之家", "veterans house" = "老兵之家",
		"via judicis" = "审判者之道", "via peccatoris" = "罪人之道", "wall of greed" = "贪婪之墙", "wall tower" = "城墙哨塔",
		"warded summoning chamber" = "结界召唤室", "warden master's office" = "守林总长办公室", "warden's nook" = "守林人小居",
		"warden's watchtower" = "守林人瞭望塔", "warehouse" = "仓库", "wash closet" = "盥洗间", "wash room" = "盥洗室", "washroom" = "盥洗室",
		"watch-captain's office" = "守望队长办公室", "watchhouse" = "岗楼", "watchouse" = "岗楼", "water access" = "水道入口",
		"well of man-eating ghouls" = "食人尸鬼之井", "west gate" = "西门", "west to: rockhill orphanage and boarding school" = "向西：岩丘孤儿院暨寄宿学校",
		"west wing" = "西翼", "west wing entrance" = "西翼入口", "western cistern" = "西部蓄水池", "western mines" = "西部矿井",
		"western mines - danger" = "西部矿井 - 危险", "western tower" = "西塔", "whitevein" = "白脉浴场",
		"whitevein - down below!" = "白脉浴场就在下方！", "whitevein - nightmaster" = "白脉浴场 - 夜主", "whitevein - purification" = "白脉浴场 - 净化室",
		"whitevein back-door" = "白脉浴场后门", "whitevein downstairs" = "白脉浴场楼下", "whitevein gambling" = "白脉浴场赌场",
		"whitevein lounge" = "白脉浴场休息厅", "whitevein office" = "白脉浴场办公室", "whitevein transfer" = "白脉浴场中转处",
		"wine cellar" = "酒窖", "witch's forest house" = "林中女巫小屋", "wizard tower" = "法师塔", "wizard tower storage" = "法师塔储藏室",
		"wizard's tower" = "法师塔", "wizard's tower backdoor" = "法师塔后门", "workshop" = "工坊", "wretched grotto" = "弃民石窟",
		"inquisition manor - west" = "审判所庄园向西", "ducal crypt entrance" = "公爵墓穴入口", "decrepit sign" = "破旧招牌",
		"mercenary's guild" = "佣兵公会", "hand's office" = "执政之手办公室", "privy" = "茅厕", "backdoor" = "后门", "room 1" = "一号房", "bakery" = "面包房",
		"archivist" = "档案员", "bathmaster" = "浴场主管", "bog - cursed mire town square" = "沼泽 - 诅咒泥沼镇广场",
		"bog - flooded mine town" = "沼泽 - 水淹矿镇", "bog - sunken hamlet" = "沼泽 - 沉没村庄", "bog witch" = "沼泽女巫",
		"court magician" = "宫廷法师", "court physicians" = "宫廷医师", "court wizard" = "宫廷法师", "dune witch" = "沙丘女巫",
		"freemen" = "自由民", "grove" = "林地", "guildmaster" = "行会会长", "hand" = "执政之手", "hightown noticeboard" = "高镇公告板",
		"kingsfield" = "王田", "knight captain" = "骑士队长", "marshal" = "元帅", "martyr" = "殉道者", "mayor" = "镇长",
		"merchant" = "商人", "physician" = "医师", "priest" = "祭司", "public broadcaster" = "公共广播器", "seneschal" = "首席管家",
		"spider springs" = "蜘蛛泉", "streets (east)" = "东区街道", "tailor" = "裁缝", "town crier" = "镇报官", "town square" = "城镇广场",
		"town square noticeboard" = "城镇广场公告板", "veteran" = "老兵", "wardens" = "守林人", "watch captain" = "守望队长",
		"whitevein master" = "白脉浴场主管", "witch" = "女巫",
		"bakery key" = "面包房钥匙", "lowtown bakery" = "下城区面包房", "lowtown inn spare room #1" = "下城区旅店一号备用房",
		"lowtown inn spare room #2" = "下城区旅店二号备用房", "lowtown inn spare room #3" = "下城区旅店三号备用房",
		"低镇旅店备用房间一" = "下城区旅店一号备用房", "低镇旅店备用房间二" = "下城区旅店二号备用房", "低镇旅店备用房间三" = "下城区旅店三号备用房",
		"这把旧钥匙能开启当地低镇餐馆的售货机。" = "这把旧钥匙能打开下城区餐馆的货郎机。",
		"rogue den room i key" = "贼窝一号房钥匙", "rogue den room ii key" = "贼窝二号房钥匙", "rogue den room iii key" = "贼窝三号房钥匙",
		"seneschal's quarters" = "首席管家住处", "seneschal's chambers" = "首席管家寝室", "seneschal quarters" = "首席管家住处",
		"watch captain's office" = "守望队长办公室", "watch captain's quarters" = "守望队长住处",
		"a large door. it seems big enough to fit a mount." = "一扇大门，宽得足以让坐骑通过。",
		"a wall of pure arcyne force. powerful covetous magic protects the dragon's hoard." = "一道由纯粹奥术之力凝成的墙。贪欲化作强大的魔法，守护着巨龙的宝藏。",
		"you can hear snickering from below..." = "你听见下方传来窃笑声……",
		"this is a rather finely carved sign directing 'mourning folk,funerale attendees, & clergy folk o' the lady veil'd', further into what it dubs the 'mount golgotha crypt of her dignified grace'. while the sign looks quite freshly put up, it is dug into truly ancient looking stones." = "牌子雕得很精致，指引“哀悼者、葬礼宾客及蒙面女士的神职人员”继续深入，前往“尊贵女士的戈尔戈萨山墓室”。牌子像是刚立起来的，底下的石头却十分古老。",
		"golden tools gleam against the blue of the oceans these craftsmen cross in their trade and works. the proud flag of the engineering guild, a collection of artisans and craftsmen who work together for shared profit and protection. in some cities their legal rights rival that of the petty nobility." = "湛蓝旗面上，金色工具闪闪发光。那一抹蓝象征着工匠们为做工、经商而渡过的海洋。这是工程师行会引以为傲的旗帜。会中工匠合伙谋生，彼此照应；在有些城市，他们享有的权利足以比肩小贵族。",
		"golden tools gleam against the blue of the oceans these craftsmen cross in their trade and works. the proud flag of the smith's guild, a collection of artisans and craftsmen who work together for shared profit and protection. in some cities their legal rights rival that of the petty nobility." = "湛蓝旗面上，金色工具闪闪发光。那一抹蓝象征着工匠们为做工、经商而渡过的海洋。这是铁匠行会引以为傲的旗帜。会中工匠合伙谋生，彼此照应；在有些城市，他们享有的权利足以比肩小贵族。",
		"golden tools gleam against the blue of the oceans these craftsmen cross in their trade and works. the proud flag of the tailoring guild, a collection of artisans and craftsmen who work together for shared profit and protection. in some cities their legal rights rival that of the petty nobility." = "湛蓝旗面上，金色工具闪闪发光。那一抹蓝象征着工匠们为做工、经商而渡过的海洋。这是裁缝行会引以为傲的旗帜。会中工匠合伙谋生，彼此照应；在有些城市，他们享有的权利足以比肩小贵族。",
		"carrier zads have fallen severely out of fashion ever since the advent of this hydropneumatic mail system. a coin slot activates thssssssssse mechanism for dispensing parchment(a zenny) and quills(a ziliqua)." = "自从这种液压气动邮递系统问世，靠扎德传信就很少见了。往槽里投一枚泽尼，机关便会吐出羊皮纸；投一枚兹利夸，则会掉出羽毛笔。",
		"an unremarkable iron key found in an abandoned old church." = "一把平平无奇的铁钥匙，是在废弃的旧教堂里找到的。",
		"this key opens the guard's doors in the old goblin encampment" = "这把钥匙能打开旧哥布林营地的守卫门。",
		"this key opens basic doors in the old goblin encampment" = "这把钥匙能打开旧哥布林营地的普通门。",
		"this key opens the chief and shaman's  doors in the old goblin encampment" = "这把钥匙能打开旧哥布林营地里首领和萨满的房门。",
		"this key should open an orthodoxist's private chamber." = "这把钥匙应该能打开正教徒的私人居室。",
		"this key should open anything within the wizard's tower." = "这把钥匙应该能打开法师塔内所有的锁。",
		"this key will open a manor guest room." = "这把钥匙能打开庄园的一间客房。",
		"this old key opens the peddler for the hightown street shop." = "这把旧钥匙能打开高镇街边商铺的货郎机。",
		"this old key opens the peddler for the local lowtown eatery." = "这把旧钥匙能打开下城区餐馆的货郎机。",
		"this old key opens the peddler for the lowtown bakery." = "这把旧钥匙能打开下城区面包房的货郎机。",
		"this old key opens the peddler for the lowtown smithy." = "这把旧钥匙能打开下城区铁匠铺的货郎机。",
	)
	return labels[lowertext(value)] || get_scom_tag_display(get_update_map_display(value))

/// Only text supplied by the map is eligible. A later rename or player inscription displays verbatim.
/atom/var/tmp/list/building_label_sources

/atom/proc/remember_building_label(field, value)
	if(istext(value) && get_building_display(value) != value)
		LAZYSET(building_label_sources, field, value)
	else
		LAZYREMOVE(building_label_sources, field)

/atom/proc/building_label_display(field, value)
	if(value && LAZYACCESS(building_label_sources, field) == value)
		return get_building_display(value)
	return value

/atom/proc/is_building_label_target()
	return (isobj(src) && !isitem(src)) || istype(src, /obj/item/roguekey) || isarea(src) || istype(src, /turf/closed/wall)

/atom/proc/initialize_map_labels()
	if((name != initial(name) || desc != initial(desc)) && is_building_label_target())
		if(name != initial(name))
			remember_building_label("name", name)
		if(desc != initial(desc))
			remember_building_label("desc", desc)
	if(!LAZYACCESS(building_label_sources, "name"))
		name = get_update_map_display(name)
	if(!LAZYACCESS(building_label_sources, "desc"))
		desc = get_update_map_display(desc)

/obj/structure/fluff/customsign/Initialize(mapload)
	. = ..()
	if(mapload && wrotesign)
		remember_building_label("wrotesign", wrotesign)

/atom/proc/building_examine_name()
	if(name && LAZYACCESS(building_label_sources, "name") == name)
		return get_building_display(name)
	return "\a [src]"

/proc/get_building_area_display(atom/location)
	var/area/place = get_area(location)
	return place?.building_label_display("name", place.name)

/// A numbered HERMES address may contain a parenthesized tag. Keep personal addresses verbatim.
/proc/get_hermes_address_display(address)
	if(!istext(address) || copytext(address, 1, 2) != "#")
		return address
	var/static/regex/numbered_address = regex(@"^(#[0-9]+) \((.+)\)$")
	if(!numbered_address.Find(address))
		return address
	return "[numbered_address.group[1]] ([get_building_display(numbered_address.group[2])])"
