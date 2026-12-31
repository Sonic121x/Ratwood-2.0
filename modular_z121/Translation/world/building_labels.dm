/// Display text for map labels and scenery. Keys and routing addresses keep their original spelling.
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
		"bathhouse back office" = "浴场后勤办公室", "bathhouse gambling den" = "浴场赌坊",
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
		"crier house" = "镇报官住所",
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
		"guild - lowtown workshop storefront" = "行会 - 下城区工坊店面", "guild secure storage" = "行会保管库",
		"guildsmen's bedroom" = "行会工匠寝室", "guildmaster's quarters" = "行会长住处", "guildmaster's tools" = "行会长的工具",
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
		"lowtown guild" = "下城区行会分部", "lowtown vale's guild" = "谷地工匠行会下城区分部", "lowtown guild workshop" = "下城区行会工坊",
		"to lowtown guild building" = "前往下城区行会分部", "to main guild" = "前往工匠行会总部", "minecart line" = "矿车线路", "mines" = "矿井",
		"lowtown north gate fort" = "下城区北门堡垒",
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
		"painter's sanctum" = "绘梦圣所", "terrace" = "露台", "harbor floor" = "港口层",
		"second floor escape" = "二楼逃生通道", "top floor escape" = "顶楼逃生通道", "tailor's closet escape" = "裁缝衣柜逃生通道",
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
		"town north west" = "城镇西北部", "vale faireground" = "谷地集市",
		"upper apothecary" = "药房楼上", "utility shop" = "杂货铺", "vale justiciar" = "谷地司法厅", "vale university" = "谷地大学",
		"vale's pints inn and bath" = "谷地品脱旅店与浴场", "vale's public library" = "谷地公共图书馆", "vale's university" = "谷地大学",
		"vanguard fortress" = "先锋要塞", "vanguard gate" = "先锋之门", "vanguard outpost" = "先锋前哨",
		"vault" = "金库", "vault door" = "金库大门", "veteran's house" = "老兵之家", "veterans house" = "老兵之家",
		"via judicis" = "审判者之道", "via peccatoris" = "罪人之道", "wall of greed" = "贪婪之墙", "wall tower" = "城墙哨塔",
		"warded summoning chamber" = "结界召唤室", "warden master's office" = "守林总长办公室", "warden's nook" = "守林人小居",
		"warden fort" = "守林人堡垒",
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
		"a very strong-looking steel gate, built firmly into solid stone. it looks as if it would take a stupendously long time to break through." = "厚实的钢门牢牢嵌在岩石中。要想破门而入，怕是得费上好一番工夫。",
		"to my strong father, i will not let you down." = "献给我坚强的父亲。我不会让您失望。", "to my wisest mother, you did much for me." = "献给我睿智的母亲。您为我付出了太多。",
		"a wooden cart that will help you carry many things. you cant help but notice dried blood, pieces of viscera scattered across the wheel and inside..." = "一辆能装不少东西的木车。可车轮上、车厢里，尽是干涸的血迹和零碎的内脏……",
		"a peculiar lever. it looks like it could turn on the machine in the room with me, if only it weren't broken." = "一根奇怪的拉杆。要是没坏，它应该能启动屋里的机器。",
		"a mostly accurate recreation of the humen body, labelled dilligently" = "一具大致还原了人体构造的模型，各处都仔细标了名称。",
		"a peculiar table which appears to be designed for someone to lay on. it has mechanical clamps that, when powered, appear to be capable of spreading someone's legs by force. it, however, seems broken." = "一张奇怪的台子，看起来是供人躺卧的。上面装着机械夹具，接上动力似乎就能强行分开人的双腿。不过，这台子好像坏了。",
		"an undulating arcyne toilet. the contents simply vanish. where does it go? who knows." = "一只泛着奥术波纹的便座。落进去的东西转眼便消失了。去了哪儿？谁知道呢。",
		"the dunes await." = "前方就是沙丘。",
		"a peculiar piston that looks to drive a wooden shaft towards the adjacent table. it does so repetitively, when you pull on the shaft. it does so in a smooth, gear-actuated method along a narrow guide. however, the machine appears broken as it no longer receives power." = "一个奇怪的活塞，与一根朝向旁边台子的木轴相连。拉动木轴时，齿轮会带着它沿狭窄的导轨平稳往复。如今机器没了动力，看来已经坏了。",
		"the centerpiece of any ship. you're not going anywhere without it." = "船上最要紧的部件。没了它，哪儿也去不了。", "the ship's anchor winch. you're not going anywhere with it lowered." = "船上的起锚绞盘。锚还沉在水里，船就走不了。",
		"the very heart of a ship. only the bravest of fools dare to venture out at sea." = "这是一艘船的心脏。也只有胆子最大的傻瓜才敢出海冒险。",
		"long broken.  desert-dwelling brigands grew tired of their allies locking them out..." = "早就坏了。住在沙漠里的强盗受够了被自己人锁在门外的滋味……",
		"solid steel made into an impenetrable obstacle. this stretch of wall however seems to have thin hairline cracks in it's bronzed coating." = "实心钢铁铸成的墙，本该无从穿过。可这一段墙面上，古铜色的镀层似乎裂开了几道细纹。",
		"a wall of smooth unyielding stone. it seems harder than most other kinds." = "一堵由光滑坚石砌成的墙，看上去比寻常石墙更硬。",
		"rows of overlapping bricks form this wall, it seems to have been smoothed to make it harder to climb up" = "墙砖一层层错缝砌起，表面似乎特意磨平了，很难找到攀爬的着力点。",
		"rows of overlapping bricks form this wall, it seems to have been smothed to make it harder to climb up" = "墙砖一层层错缝砌起，表面似乎特意磨平了，很难找到攀爬的着力点。",
		"a sail made from durable fabric. used to propel a boat by harnessing abyssor's tidal winds." = "用结实布料缝成的船帆，兜住阿比索尔送来的潮风，便能推动船只。", "wooden beams braced hastily" = "几根匆匆支起来的木梁。",
		"if only i could teleport across .." = "要是能传送到对面就好了……", "silky and sharp-smooth, like cracked glass" = "摸着滑溜，断口却锋利得像碎玻璃。",
		"this unearthy glowing fluid sizzles gently with strange power. occasionally, bubbles swell and burst with sprays of liquid, the droplets sinking into the rock like a hot knife into butter.  if you touch it, you will die." = "这滩发光的液体透着一股邪劲，轻轻嘶响。不时有气泡鼓起、迸裂，溅出的液滴蚀入岩石，像热刀切进黄油。碰一下就会没命。",
		"clear, lightly foamy water, perfect for dipping into after a long day." = "清水上浮着薄薄一层泡沫。劳碌了一天，正适合在这里泡一泡。",
		"a magical barrier that prevents you from accessing whatever lay on the other side." = "一道魔法屏障挡住了去路，无从得知对面有什么。",
		"a small, fiery ball of light made up of mystical energy." = "一小团秘法之力凝成的光，像火苗一样燃烧。",
		"you're not sure where this goes to." = "你摸不准它能开哪把锁。", "this is a rusty key. you're not sure where it goes to." = "一把生锈的钥匙。你摸不准它能开哪把锁。",
		"a strange key...ever enduring. use this to break the magical barrier and leave this place." = "一把奇怪的钥匙……历久不朽。用它打破魔法屏障，就能离开此地。",
		"these candles produces a heady vapor, warding away the less pleasing scents of the sewer." = "蜡烛散发着浓烈的香气，盖过了下水道的恶臭。",
		"extremely strong. i don't think i can easily get through this with brute force. where might the way to open it be?" = "真结实，光凭蛮力恐怕闯不过去。开关会在哪儿呢？",
		"a hide of a slain bear. it looks rich and expensive." = "从死熊身上剥下的皮毛，厚实油亮，看起来很值钱。", "it seems awfully flimsy, to me." = "依我看，这东西可一点也不结实。",
		"a coffin made of fine wood and gilded metals that depict a psycross. it emits a strange aura.." = "一口上等木料做的棺材，棺上的镀金饰件拼出普赛圣十字的形状。棺中透出一股古怪的气息……",
		"is it... breathing?" = "它在……呼吸？", "do you hear it... breathing? squeaking..?" = "你听见了吗……是呼吸声？还是吱吱声……？",
		"the everwinter fields of gehenna beckon you. anywhere is better than here.\n(drag your sprite onto this to exit the round!)" = "欣嫩谷终年冰封的原野在召唤你。去哪儿都比留在这里强。\n（把你的角色拖到这里即可退出本轮！）",
		" store closed" = "本店打烊", "beware the beast!" = "当心猛兽！", "i should probably listen to this sign." = "我最好还是听这块牌子的劝。",
		"a large, jaggedly carved sign warning mourners and holy-folk that the eastern and lower sections of the crypt have been long-since pried from control of the faithful, and are not to be traversed unless it be with righteous wish to purify a sacred site of the inhumen scourge. it's quite strongly worded." = "大告示牌上刻着棱角分明的字，告诫吊唁者和神职人员：信众早已失守墓室东侧与下层。除非立志肃清异民之患、洁净圣地，否则严禁入内。措辞相当严厉。",
		"this is quite a large, well-carved sign stating calmly and serenely that this area contains sanctified dead which, despite the general effectivness of church-sanctioned ceremony, may rise as deadites on rare occasion. it also instructs you to use available sharp implements in the crypt to penetrate the skull of any risen deadite, for the safety of thyself and thy fellow crypt-goers. some folks say crypts and graveyards once had no need of weapons to protect the living from their restless ancestors, but it is standard practice in modern days." = "这块大告示牌雕工精细，语气平和。此处安葬的死者都已受过祝圣，教会仪式通常也颇为灵验，只是偶尔仍有尸鬼起身。为保自己与同行者平安，若见尸鬼复起，请就近取用墓室内的尖器刺穿其头颅。有人说，从前去墓室或坟场探望先人，根本不必带武器提防他们。如今却是惯例了。",
		"this very impromptu-looking sign looks as if it were assembled in a few minutes flat. its jagged lettering warns the reader to not proceed forward, 'or elsewise be eat'n alyve by bastard white-eyed husks'. an icon of a dragon has been carved into one corner." = "这块牌子像是花了几分钟匆匆拼成的。歪歪扭扭的刻字警告来人别再往前走，“要不就等着让那群白眼干尸活吞了吧”。牌角还刻着一条龙。",
		"this is a coarsely carved sign willing 'curses variede and terrible be upon ye who interrupts the resting cadavers of this place!' the sign of the necran cross is marked roughly into one corner. it's rather doubtful it has stopped anyone." = "粗糙的牌子上刻着：“扰此地亡者安眠之人，愿万般恶咒加汝身！”一角还草草刻了个内克拉十字。真不知这吓退过谁。",
		"an eagle, how did this get here?'" = "一只鹰，它是怎么到这儿来的？", "a hastily scrabbled wooden sign that warns of the dangers that lie within in big red letters." = "一块匆忙写就的木牌，用醒目的红色大字警告来人，里面有危险。", "live meat goes here" = "活肉投放处",
		"a worn looking statue sculpted in necra's image." = "一尊饱经风霜的内克拉神像。", "to remind us how precious lyfe is." = "愿见到它的人记得，生命何其珍贵。",
		"dead stone designed to compel living minds. the engravement reads. 'here rests the body of brandon. known for his love of ale and life. may he know nothing but peace beyond our realm.'" = "石本无生，却能触动生者。铭文写道：“布兰登长眠于此。人们都记得他爱麦酒，也爱生活。愿他在彼世永享安宁。”",
		"dead stone designed to compel living minds. the engraving is faded and unable to be read properly, there is however an astratan cross roughly carved into the base of the statue." = "石本无生，却能触动生者。铭文已磨损得难以辨读，像座上还辨得出一个粗刻的阿斯特拉塔十字。",
		"dead stone designed to compel living minds. the engraving reads: 'here rests the body of jon known to us as big jon the cobblers son. may his body fynd rest and may his lux know necras peace.'" = "石本无生，却能触动生者。铭文写道：“乔恩长眠于此。我们都叫他大乔恩，鞋匠的儿子。愿他的躯体安息，愿他的灵辉在内克拉怀中得享安宁。”",
		"kneel before her and she will acknowledge your presence." = "在她面前跪下，她便会垂顾于你。", "an ancient statue depicting an elven woman." = "一尊古老的精灵女子雕像。",
		"an inscription reads: she who split that which was one into that which is many." = "铭文写道：“正是她，将原本的一体分作万千。”",
		"an ancient statue depicting psydon, the fallen god. under its watchful gaze, i feel as though this small clearing in the forest is safe to rest in. i feel an overwhelming desire to do good in the face of evil in his name. this statue was meticulously hand-crafted a long time ago -- but why would someone put it here, in this awful place? maybe it wasn't always so evil here. i wish he could help us." = "这尊古老的雕像刻的是陨落的神明普赛顿。在祂的注视下，我觉得可以安心在这片林间空地歇一歇。面对邪恶时，我多想以祂之名行善。这尊像是很久以前有人一刀一刀精心雕成的。可谁会把它安放在这么可怕的地方？也许这里曾经并非如此邪恶。真希望祂能帮帮我们。",
		"an inscription reads: upon what is your precious unity built?" = "铭文写道：“你们如此珍视的合一，究竟建立在什么之上？”",
		"a small statue depicting an elven woman bearing a harp. the engraving reads: 'here lay the body of ashley, known to many as the broken tree widow. while her late yills were marred with darkness, her smile never faded.'" = "一尊小巧的雕像，刻着一位怀抱竖琴的精灵女子。铭文写道：“阿什莉长眠于此，许多人称她为断树寡妇。纵使晚景黯淡，她的笑容从未消失。”",
		"for whatever reason this elven statue is placed on this table amidst a boat? your suprised nobody has stolen it. or the table." = "这尊精灵雕像怎么摆在船中央的桌子上？居然一直没人偷走它。桌子也还在。",
		"they watch you breed from the corners of the room." = "它们躲在房间的角落，窥视着你交配。", "flickering, warping magick. where could it possibly lead?" = "魔法的微光忽明忽暗，扭曲不定。另一端会通往哪儿？",
		"a creepy diagram of the humanoid heart. whoever made this knows sickening detail about this organ ... how?" = "一张令人发毛的类人心脏解剖图。绘图者对这颗心脏了如指掌，细致得让人反胃……这人是怎么知道的？",
		"a diagram showing the effects of fyritius flower upon the body -- an entire person is being immolated on the poster, likely after consuming the strange plant. i hope they don't have any .." = "图上画的是焰蕊花对身体的影响。画中人全身都烧了起来，大概是吃了那种怪花。但愿这里没种……",
		"the diagram represents an explanation of the spinal column. the picture shows, in detail, the entire spinal length of some unlucky person surgically removed from the body. eugh .." = "这是一幅脊柱图。某个倒霉蛋的整条脊柱被手术取了出来，画得一清二楚。呕……",
		"this dagram regards some sort of vampyric, undead flesh. it is written in otavii, and looks wicked." = "图上画的是某种吸血不死生物的血肉，旁边注着奥塔瓦语。看着就邪门。",
		"into whatsoever houses i enter, i will enter to help the sick, and i will abstain from all intentional wrong-doing and harm, especially from abusing the bodies of man or woman, bond or free." = "无论踏入哪家门庭，我皆为救治病人而来。我决不蓄意行恶或伤人，尤不侵辱任何人的身体，无分男女，无分奴隶或自由之身。",
		"ship key" = "船舱钥匙", "cell key" = "牢房钥匙", "farm key" = "农场钥匙", "strange key" = "奇怪的钥匙", "old key" = "旧钥匙",
		"rusted exit key" = "锈蚀的出口钥匙", "rusty old church key" = "锈迹斑斑的旧教堂钥匙", "goblin key" = "哥布林钥匙",
		"fancy goblin key" = "华丽的哥布林钥匙", "mean goblin key" = "面目狰狞的哥布林钥匙", "room v key" = "五号房钥匙", "room vi key" = "六号房钥匙",
		"love nest" = "爱巢", "makeshift bed" = "简易床铺", "patient's wardrobe" = "病人衣柜", "food crate" = "食物箱", "fridge" = "冰箱",
		"confiscated armor" = "没收的护甲", "confiscated weapons" = "没收的武器", "confiscated items" = "没收的物品", "evidence storage" = "证物库", "evidence" = "证物",
		"proscribed items" = "违禁品", "proscribed items - for destruction" = "违禁品（待销毁）", "prisoner clothes" = "囚服", "elegant outfits" = "华服",
		"ingots and cogs" = "金属锭与齿轮", "steel and iron" = "钢铁", "tools and saws" = "工具与锯子", "wood and planks" = "木料与木板",
		"cogs" = "齿轮", "gearboxes" = "齿轮箱", "picks and axes" = "镐与斧", "rails and brakes" = "轨道与制动器", "rotational cogwheels" = "传动齿轮", "shafts and waterwheels" = "传动轴与水车",
		"autosmither parts" = "自动铁砧零件", "large and small gears" = "大小齿轮", "spare riddle" = "备用钢铁之谜",
		"material storage" = "材料库", "precious metals storage" = "贵金属储藏箱", "valuables" = "贵重物品", "customer service" = "顾客接待",
		"cog rug" = "齿轮纹地毯", "a decorative rug depicting a cog." = "一张绘有齿轮图案的装饰地毯。",
		"display case" = "陈列柜", "a glass window, it looks nearly indestructible" = "一扇看上去几乎坚不可摧的玻璃窗。",
		"stores and withdraws currency for accounts managed by the grand duchy of the realm, this one looks reinforced!" = "为谷地大公管理的账户存取货币。这台神经锁看起来加固过！",
		"tools" = "工具", "instruments" = "乐器", "spare keys" = "备用钥匙", "herbs" = "草药", "ingredients" = "原料", "meat chest" = "肉食箱", "toy chest" = "玩具箱", "game chest" = "游戏用具箱",
		"divine casket" = "圣棺", "odd closet" = "古怪的柜子", "suspicious closet" = "可疑的柜子", "suspicious, squeaking closet" = "吱吱作响的可疑柜子",
		"suspicious bookcase" = "可疑的书柜", "inconspicuous bookcase" = "不起眼的书柜", "spare closet" = "备用柜", "fancy closet" = "华丽的衣柜",
		"magical and cloth" = "魔法用品与布料", "collars/restraints" = "项圈与束具", "specialty harness" = "特制系带", "drugs" = "药物", "gambling" = "赌具",
		"scrolls" = "卷轴", "smokeables" = "烟草", "costumes" = "戏服", "dressing closet" = "更衣柜", "props" = "道具",
		"adjustment" = "调教", "chastity" = "贞洁", "persuasion" = "劝服", "punishment" = "惩戒",
		"mercenary locker i" = "佣兵一号柜", "mercenary locker ii" = "佣兵二号柜", "mercenary locker iii" = "佣兵三号柜", "mercenary locker iv" = "佣兵四号柜",
		"mercenary locker v" = "佣兵五号柜", "mercenary locker vi" = "佣兵六号柜", "mercenary locker vii" = "佣兵七号柜", "mercenary locker viii" = "佣兵八号柜",
		"first-aid supplies" = "急救用品", "connector port (air supply)" = "供气接口", "bridge blast door control" = "舰桥防爆门控制器", "windows blast door control" = "舷窗防爆门控制器",
		"hospital ship bridge apc" = "医疗船舰桥配电柜", "hospital ship crew quarters apc" = "医疗船船员住舱配电柜", "hospital ship engineering apc" = "医疗船轮机舱配电柜", "hospital ship medbay apc" = "医疗船医务舱配电柜",
		"anatomical model" = "人体解剖模型", "dissection table" = "解剖台", "massage table" = "按摩床", "peculiar table" = "奇怪的台子", "peculiar piston" = "奇怪的活塞", "writing stump" = "充作书桌的树桩",
		"church service bell" = "教堂传唤铃", "clinic service bell" = "诊所传唤铃", "guild service bell" = "行会传唤铃", "keep bell" = "要塞钟",
		"arcyne toilet" = "奥术便座", "throne of rockhill" = "岩丘王座", "idol of necra" = "内克拉神像", "statue of psydon" = "普赛顿圣像",
		"ancient statue" = "古老的雕像", "savior" = "救世主", "fool" = "愚者", "her grace" = "尊贵女士", "the veiled lady" = "蒙面女士", "broodmother" = "育母蛛",
		"conveniently placed statue" = "摆得恰到好处的雕像", "suspiciously convenient statue" = "位置巧得可疑的雕像", "krankenhaus banner" = "医馆旗帜",
		"peddler" = "货郎", "slaver" = "奴隶贩子", "courtesan" = "名妓", "foreign import" = "进口货", "riches" = "财宝", "store cupboard" = "储物柜", "vine cabinet" = "酒柜",
		"innkeep" = "旅店掌柜", "staff" = "职员", "staff only" = "仅限职员",
		"maple tree" = "枫树", "a maple tree, trees with brillant orange, red and yellow leaves, a common imported tree from grenzelhoft." = "这是一棵枫树，叶片橙红金黄，色彩鲜亮。这种树常从格伦泽尔霍夫特引进。",
		"ministerial bureau" = "部务档案柜", "a cabinet of sealed correspondence and official records, recording the accomplishments of the ministers of yore. a councillor bearing an agreed charter may be sworn in here. what's more, a ministry's signet ring could be re-issued here with ten zenarii." = "柜中收着密封的书信和公文，记载着历任大臣的功绩。参议持议定的特许状可在此宣誓就职，花十枚泽纳金币还可补领大臣印戒。",
		"dorms secret cell" = "宿舍密室", "escapetunnel" = "逃生隧道", "escapetunnel-gamblingden" = "赌坊逃生隧道",
		"test broadcaster 1" = "一号测试广播器", "test broadcaster 2" = "二号测试广播器",
		"hand of necra" = "内克拉之手", "necra's hand" = "内克拉之手", "do not use bush" = "请勿使用这丛灌木", "hay" = "干草",
		"vine-stricken pillar" = "藤蔓缠绕的石柱", "granite stone wall" = "花岗岩墙", "damaged metal wall" = "受损的金属墙", "suspicious metal wall" = "可疑的金属墙",
		"sealed stone door" = "封死的石门", "rough barricade" = "粗制路障", "wall...?" = "墙……？", "rotting door" = "朽木门",
		"reinforced bars" = "加固铁栅", "rusted bars" = "锈蚀的铁栅", "frosted glass window" = "磨砂玻璃窗", "tile" = "地砖", "small tile floor" = "小砖铺成的地面",
		"alchemical waste" = "炼金废液", "sail" = "船帆", "scented candles" = "香薰蜡烛", "ancient intake" = "古老的进气口", "ancyent engine" = "古代引擎",
		"acid pit" = "酸液坑", "spring" = "泉眼", "stream access" = "溪流入口", "outside" = "室外", "entrance" = "入口",
		"dwarven artificer" = "矮人工匠", "armorer" = "制甲匠", "weaponsmith" = "兵器匠", "watchman's" = "守卫值房",
		"gate of beauty" = "美之门", "gate of diligence" = "勤勉之门", "gate of escape" = "逃生之门", "gate of glory" = "荣耀之门",
		"gate of life" = "生命之门", "gate of mercy" = "慈悲之门", "gate of rest" = "安息之门", "gate of wisdom" = "智慧之门",
		"church lockdown" = "教堂封锁闸", "basement lockdown" = "地下室封锁闸", "door lockdown" = "门禁封锁", "entrance lockdown" = "入口封锁", "lockdown" = "封锁",
		"shutter" = "百叶窗", "reinforced shutter" = "加固百叶窗", "lockdown shutter" = "封锁闸板", "merchant window shutters" = "商铺窗板",
		"armorer shutters" = "制甲铺窗板", "weaponsmith shutters" = "兵器铺窗板", "blacksmith shutters" = "铁匠铺窗板", "desk shutters" = "柜台窗板",
		"triage shutters" = "分诊处窗板", "clinic shutters" = "诊所窗板", "kitchen shutters" = "厨房窗板", "escape shutters" = "逃生口窗板",
		"external shutters" = "外侧窗板", "front shutters" = "正面窗板", "internal shutters" = "内侧窗板",
		"merchant shutters - north" = "商铺北侧窗板", "merchant shutters - west" = "商铺西侧窗板", "artificers gate" = "工匠大门",
		"bridge lever" = "桥梁拉杆", "side passage lever" = "侧通道拉杆", "gate lever" = "大门拉杆", "inner portcullis lever" = "内侧吊闸拉杆",
		"unlabelled lever" = "无标记的拉杆", "peculiar lever" = "奇怪的拉杆", "cell isolation" = "牢房隔离", "guilty!" = "有罪！", "not forgiven" = "不予宽恕", "rejection" = "驳回",
		"crane winch" = "起重绞盘", "exit winch" = "出口绞盘", "anchor winch" = "起锚绞盘", "gate winch" = "大门绞盘", "inner gate winch" = "内门绞盘", "outer gate winch" = "外门绞盘", "nautical wheel" = "船舵",
		"rockhill - east" = "岩丘向东", "rockhill - north" = "岩丘向北", "rockhill - northeast" = "岩丘向东北", "rockhill - northwest" = "岩丘向西北",
		"rockhill - north. forest - east" = "往北去岩丘，往东进森林", "welcome to rockhill" = "欢迎来到岩丘", "rotwood vale - east" = "腐木谷向东", "hamlet -->" = "村庄 →",
		"road to gehenna" = "通往欣嫩谷的路", "sail home" = "乘船归乡", "sail somewhere mysterious" = "驶往神秘之地",
		"eastern path to al-ashur" = "通往阿尔-阿舒尔的东路", "north-western path to al-ashur" = "通往阿尔-阿舒尔的西北小径",
		"southern path to al-ashur" = "通往阿尔-阿舒尔的南路", "southwestern path to al-ashur" = "通往阿尔-阿舒尔的西南小径",
		"mysterious path to al-ashur" = "通往阿尔-阿舒尔的神秘小径", "unlucky path to al-ashur" = "通往阿尔-阿舒尔的不祥小径",
		"eastern path to rockhill" = "通往岩丘的东路", "north-western path to rockhill" = "通往岩丘的西北小径",
		"southern path to rockhill" = "通往岩丘的南路", "southwestern path to rockhill" = "通往岩丘的西南小径",
		"mysterious path to rockhill" = "通往岩丘的神秘小径", "unlucky path to rockhill" = "通往岩丘的不祥小径",
		"mountain pass to elsewhere" = "通往他乡的山口", "sturdy boat to elsewhere" = "开往他乡的坚固小船", "unstable portal" = "不稳定的传送门", "will-o'-the-wisp" = "鬼火",
		"warning" = "警告", "danger" = "危险", "danger: damaged" = "危险：设施受损", "danger: pit" = "当心深坑", "danger: unstable alchemycal reaction" = "危险：炼金反应不稳定",
		"danger - minecarts" = "当心矿车！", "danger - ocassional speeding minecarts" = "危险！不时有矿车疾驰而过！",
		"warning: unstable lava floes" = "警告：熔岩浮块不稳", "danger!! gnolls!!" = "危险！有豺狼人！", "dangerous foe ahead!" = "前方有强敌！", "turn back now!!!" = "立刻回头！",
		"beware!! tireless dead!" = "当心！亡者不眠！", "beware, tireless dead" = "当心，不眠的亡者出没", "warning to mourners" = "吊唁者须知", "curses upon ye" = "诅咒你们",
		"condemned by the holy see" = "教廷勒令查封", "condemned by order of the vale guild of crafts" = "奉谷地工匠行会之命查封",
		"<-- barricaded by order of lord marshal -- do not destroy" = "← 奉执法官大人之命封路，严禁拆毁", "leave now, and know his peace." = "就此离去，愿你得享祂的安宁。",
		"littering will be prosecuted" = "乱扔杂物者将受追究", "no littering beyond this point" = "过此处后严禁乱扔杂物", "blood covered sign" = "染血的告示牌",
		"if you are reading this, the ten says you are a nerd." = "你若读到了这行字，十神说你是个书呆子。", "the 'high' road" = "所谓的“高路”", "jumping test zone" = "跳跃试练区",
		"throw live meat in pit, rejoice, it squirms and screams !" = "把活肉扔进坑里！看它扭动，听它尖叫，多痛快！", "inedible parts" = "不可食用的部位",
	)
	var/translated = labels[lowertext(value)] || get_scom_tag_display(get_update_map_display(value))
	if(translated == value && SSmapping?.current_map?.map_name == "Pilgrim")
		return get_pilgrim_map_display(value)
	return translated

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
	return (isobj(src) && !isitem(src)) || istype(src, /obj/item/roguekey) || isarea(src) || isturf(src)

/atom/proc/remember_map_building_labels()
	if(name != initial(name))
		remember_building_label("name", name)
	if(desc != initial(desc))
		remember_building_label("desc", desc)

/atom/proc/initialize_map_labels()
	if((name != initial(name) || desc != initial(desc)) && is_building_label_target())
		remember_map_building_labels()
	if(!LAZYACCESS(building_label_sources, "name"))
		name = get_update_map_display(name)
	if(!LAZYACCESS(building_label_sources, "desc"))
		desc = get_update_map_display(desc)

/obj/structure/fluff/customsign/Initialize(mapload)
	. = ..()
	if(mapload && wrotesign)
		remember_building_label("wrotesign", wrotesign)

/obj/structure/flora/rock/building_label_display(field, value)
	if(field == "name" && value == initial(name))
		switch(type)
			if(/obj/structure/flora/rock)
				return "岩石"
			if(/obj/structure/flora/rock/pile)
				return "碎石堆"
			if(/obj/structure/flora/rock/jungle)
				return "丛林岩石"
	return ..()

/obj/structure/bonepile/building_label_display(field, value)
	if(field == "name" && value == initial(name))
		return "骸骨堆"
	return ..()

/obj/structure/roguemachine/chimeric_heart_beast/building_label_display(field, value)
	if(field == "name" && value == initial(name))
		return "嵌合心兽"
	return ..()

/obj/structure/roguemachine/chimeric_heart_beast/proc/heart_display_name()
	return building_label_display("name", name)

/obj/structure/roguemachine/ministry_bureau/building_label_display(field, value)
	if((field == "name" && value == initial(name)) || (field == "desc" && value == initial(desc)))
		return get_building_display(value)
	return ..()

/obj/structure/flora/maple/building_label_display(field, value)
	if((field == "name" && value == initial(name)) || (field == "desc" && value == initial(desc)))
		return get_building_display(value)
	return ..()

/atom/proc/building_examine_name()
	var/display_name = building_label_display("name", name)
	if(display_name != name || (isitem(src) && contains_chinese_name_character(display_name)))
		return display_name
	return "\a [src]"

/proc/get_building_area_display(atom/location)
	var/area/place = get_area(location)
	return place?.building_label_display("name", place.name)

/proc/get_flag_role_display(role)
	switch(role)
		if("steward", "apothecary", "fisher", "innkeeper", "tailor", "merchant")
			return get_job_title_display(capitalize(role))
	var/static/list/flag_names = list(
		"blacksmith" = "铁匠", "artificer" = "工匠", "duke" = "公爵",
		"church" = "教会", "university" = "学府", "bathhouse" = "浴场",
		"freeform1" = "自定义旗帜一", "freeform2" = "自定义旗帜二"
	)
	return flag_names[role] || role

/// A numbered HERMES address may contain a parenthesized tag. Keep personal addresses verbatim.
/proc/get_hermes_address_display(address)
	if(!istext(address) || copytext(address, 1, 2) != "#")
		return address
	var/static/regex/numbered_address = regex(@"^(#[0-9]+) \((.+)\)$")
	if(!numbered_address.Find(address))
		return address
	return "[numbered_address.group[1]] ([get_building_display(numbered_address.group[2])])"
