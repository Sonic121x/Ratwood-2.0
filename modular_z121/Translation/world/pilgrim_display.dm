/proc/pilgrim_bell_location(location)
	switch(location)
		if("bath")
			return "城堡浴室"
		if("Councillor's Chambers")
			return "参议寝室"
		if("Knight's Quarters")
			return "骑士住所"
	return location

/obj/structure/lever/building_label_display(field, value)
	if(field == "name" && value == "Bridge" && redstone_id == "courtyarddrop" && LAZYACCESS(building_label_sources, field) == value && SSmapping?.current_map?.map_name == "Pilgrim")
		return "庭院吊桥"
	return ..()

// 仅处理朝圣城地图预置的文字。建筑、地形与钥匙的原始名称留给建筑标签系统，
// 地标与其他逻辑字段直接保留。后续玩家书写、命名不经过预加载器。
/proc/pilgrim_map_field(atom/target, field, value)
	if(!istext(value) || !length(value))
		return value
	switch(field)
		if("info")
			if(istype(target, /obj/item/paper))
				return pilgrim_inscription_display(value)
		if("destroy_message")
			if(istype(target, /obj/structure/flora/roguetree/wise))
				return pilgrim_inscription_display(value)
		if("name", "desc")
			if(target.is_building_label_target() || istype(target, /obj/effect/landmark))
				return value
			if(field == "name" && istype(target, /obj/item/paper))
				var/obj/item/paper/note = target
				note.pilgrim_remember_title(value)
				return value
			if(isitem(target) || ismob(target))
				return get_building_display(value)
	return value

// 羊皮纸初始化时重置图标也会还原标题。只在首次初始化后恢复地图题名，
// 后续寄信、折叠或改名时沿用纸张本身的显示规则。
/obj/item/paper/proc/pilgrim_remember_title(value)
	remember_building_label("name", value)
	if(LAZYACCESS(building_label_sources, "name"))
		RegisterSignal(src, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZE, PROC_REF(pilgrim_restore_title))

/obj/item/paper/proc/pilgrim_restore_title()
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZE)
	var/title = LAZYACCESS(building_label_sources, "name")
	if(title && name == initial(name))
		name = get_building_display(title)
	LAZYREMOVE(building_label_sources, "name")

/proc/pilgrim_inscription_display(value)
	var/static/list/texts = list(
		"Assemble me, the Statues Three, to find what you seek at the Highest Peak" = "将我等三尊雕像集齐，登临绝顶，便可寻得心中所求。",
		"Found at last, the three once lost, with faith in your Lux, proceed across" = "失落的三像终已寻回，信你心中灵辉，径直渡过。",
		"Thou hast been verily pranked, lowly fool." = "蠢货，你着实叫人耍了一遭。",
		"Beware ye who handle my rod, for it is long, hard, and pokes where Astrata dares not shine. This tool has saved Pilgrim's pipes more times than I can count, should you find it, cherish it. This stick is my most beloved artifact." = "拿我这根棍子的人可得当心。它又长又硬，专往阿斯特拉塔的光都不敢照的地方捅。朝圣城的管道不知靠它救过多少回。你若捡到了，务必好生爱惜。这根棍子可是我最心爱的宝贝。",
		"Gods I love Yellow" = "诸神啊，我真爱黄色。",
		"hello" = "你好。",
		"Here rests my dearest weedflower, plucked so unfairly from me." = "我挚爱的小野花长眠于此。上天何其不公，竟将你从我身边摘走。",
		"I have no fucking idea where this entrance is- you guys can get bent" = "我他妈哪知道入口在哪儿——你们都滚远点。",
		"Incredible, no idea how I managed to get locked in here. Not sure how to really write a journal, or, goodbye note maybe? Unsure, hopefully it's the former." = "真是奇了，我都不知道自己怎么就被锁在这儿了。我也不大懂日记该怎么写，还是说……这该叫遗书？说不好，但愿是日记吧。",
		"Milord, do be careful of the trap under the center stairs, and the hidden lever behind the throne" = "大人，请务必留意中央楼梯下的陷阱，还有王座背后的暗杆。",
		"The Inquisition will hardly come search for me here - yet the drow have started to notice my presence in the area. I fear everyday upon which I take breath, risking death by their hand or the Otavans." = "审判庭多半不会找到这里来，可卓尔已经开始察觉我在这附近出没。只要还有一口气，我就得整日提心吊胆，随时可能死在他们或奥塔万人手里。",
		"you feel an ominous chill come over you, as if the whole forest cries out in pain as the tree's essence leaves his earthly form" = "一股不祥的寒意袭上心头。树灵脱离凡躯的那一刻，整片森林仿佛都在痛苦地哀号。",
	)
	return texts[value] || value

// 共用的建筑、通信与地图更新词表先行匹配，这里只补朝圣城缺少的条目。
/proc/get_pilgrim_map_display(value)
	if(!istext(value) || !length(value))
		return value
	var/static/list/labels = list(
		"a goblin's problem" = "哥布林的烦恼", "a pet's grave" = "爱宠之墓",
		"abyssal sanctum" = "深渊圣所", "acolyte's keys" = "侍僧钥匙", "acolyte's quarters" = "侍僧住处",
		"affordable housing out back" = "屋后有平价住房", "alchemical arts & storage" = "炼金工坊与库房",
		"alchemy lab" = "炼金实验室", "alchemy root" = "炼金树根室", "alchemy storage" = "炼金库房",
		"ancient idol" = "古老神像", "apothecaries keys" = "药剂师钥匙", "apothecary rear" = "药房后门",
		"apothecary's quarters #1" = "药剂师一号寝室", "apothecary's quarters #2" = "药剂师二号寝室",
		"apothecary's shopfront" = "药房店面", "apprentice's bunks" = "学徒铺位", "apprentice's keys" = "学徒钥匙",
		"archive restricted" = "档案禁区", "archive storage" = "档案库", "archive workspace" = "档案整理室",
		"art supplies" = "画具", "artificier's guild, keep" = "工匠行会、城堡",
		"associate's keys" = "魔法师助手钥匙", "associate's laboratory" = "魔法师助手实验室", "associate's peddler" = "魔法师助手货郎机",
		"associate's quarters #1" = "魔法师助手一号寝室", "associate's quarters #2" = "魔法师助手二号寝室",
		"associate's quarters #3" = "魔法师助手三号寝室", "associate's quarters #4" = "魔法师助手四号寝室",
		"autopsy room" = "验尸室", "azuria's public library" = "苍蓝之地公共图书馆", "azuria's university" = "苍蓝之地大学",
		"backup gates" = "备用闸门", "balcony garden" = "露台花园", "ballroom" = "舞厅", "barber's apron" = "理发师围裙",
		"barn" = "谷仓", "barracks access" = "营房入口", "barracks rear" = "营房后门", "barracks stables" = "兵营马厩",
		"baths" = "浴场", "bathworker quarters" = "浴场侍者住处", "bell chamber" = "钟室",
		"bilewood - north" = "往北去胆木林", "bilewood - northeast" = "往东北去胆木林",
		"bintu" = "宾图", "bitey" = "小咬", "blacksmith's peddler" = "铁匠货郎机", "blood crazed volf" = "嗜血狂暴的沃尔夫",
		"bookcase (truths)" = "书柜（真相）", "boots" = "靴子", "brewery" = "酿酒坊", "broken call" = "残破的唤钟", "bryen" = "布赖恩",
		"bunkhouse cell door" = "宿舍牢门", "bunkhouse i door" = "一号宿舍门", "bunkhouse ii door" = "二号宿舍门",
		"bunkhouse iii door" = "三号宿舍门", "bunkhouse iv door" = "四号宿舍门", "bunkhouse v door" = "五号宿舍门",
		"bunkhouse vi door" = "六号宿舍门", "bunkhouse vii door" = "七号宿舍门", "bunkhouse viii door" = "八号宿舍门",
		"bunks i - ii" = "一至二号铺位", "bunks iii - vii" = "三至七号铺位",
		"cafe key" = "咖啡馆钥匙", "canopy storage" = "树冠储藏室", "cathedral cellarage" = "大教堂地窖",
		"cathedral gardens" = "大教堂花园", "cathedral upper" = "大教堂上层",
		"chamber i" = "一号居室", "chamber ii" = "二号居室", "chamber iii" = "三号居室", "chamber iv" = "四号居室",
		"chamber v" = "五号居室", "chamber vi" = "六号居室", "chamber vii" = "七号居室", "chamber viii" = "八号居室",
		"chamber ix" = "九号居室", "chamber x" = "十号居室", "chapel of psydon" = "普赛顿礼拜堂",
		"charred bone" = "焦骨", "charred key" = "烧焦的钥匙", "charred remains" = "烧焦的遗骸",
		"church - northeast" = "往东北去教堂", "church - northwest" = "往西北去教堂", "church - west" = "往西去教堂",
		"church tithes" = "教会什一税", "church, college - south" = "往南去教堂、学院",
		"cleft cleaver" = "开山斧", "clinic foyer" = "诊所前厅", "clinic garden" = "诊所花园",
		"clinic northeast access" = "诊所东北入口", "clinic northwest access" = "诊所西北入口", "coastal caves" = "海岸洞窟",
		"coats" = "外衣", "coifs" = "护头巾", "cold storage" = "冷藏室", "college - southeast" = "往东南去学院",
		"college of the arcyne" = "奥术学院", "condemned by the guild" = "行会勒令查封", "confessions" = "告解室", "coop" = "鸡舍",
		"council office" = "议会办公室", "councilor chamber i" = "议员一号寝室", "councilor chambers ii" = "议员二号寝室",
		"councilor chambers iii" = "议员三号寝室", "councilor's keys" = "议员钥匙",
		"court magican's office" = "宫廷法师办公室", "court magican's quarters" = "宫廷法师住处", "court of justice sign in" = "法庭登记处",
		"courtyard inner gates" = "庭院内闸", "courtyard outer gates" = "庭院外闸", "cracked mossy stone wall" = "开裂的覆苔石墙",
		"crew" = "船员舱", "customers only water barrel" = "顾客专用水桶",
		"danger - bandits" = "危险！有强盗出没", "danger ahead" = "前方危险", "deep cells" = "深层牢房", "deep lockdown" = "封锁深层",
		"deep maintenance" = "深层维修间", "deep storage" = "深层库房", "dining" = "餐厅",
		"display longsword" = "陈列用长剑", "display shield" = "陈列用盾牌", "do not enter" = "禁止入内",
		"door" = "门", "dorms" = "宿舍", "drain gate" = "排水闸", "drawbridge gate" = "吊桥闸门",
		"druid's branch i" = "德鲁伊一号树屋", "druid's branch ii" = "德鲁伊二号树屋",
		"druid's grove - northwest" = "往西北去德鲁伊林地", "druid's grove - west" = "往西去德鲁伊林地",
		"druid's keys" = "德鲁伊钥匙", "druids light" = "德鲁伊之光",
		"duke's chambers" = "公爵寝室", "duke's dining room" = "公爵餐厅", "duke's hall" = "公爵大厅",
		"duke's kitchen" = "公爵厨房", "duke's office" = "公爵办公室", "duke's restroom" = "公爵盥洗室",
		"dungeon master's quarters" = "地牢主人住处", "dungeoneer's room" = "典狱官居室",
		"east manor access" = "庄园东入口", "eastern gatehouse" = "东门楼", "ecclesiastical silver" = "教会银器",
		"emergency release" = "紧急解锁", "empty office" = "空办公室", "eoran almonry" = "伊欧拉施济所",
		"eoran almonry this way" = "往此处去伊欧拉施济所", "escape tunnel" = "逃生隧道",
		"fairy" = "小仙子", "farm back door" = "农场后门", "farm front door" = "农场前门", "farm gate" = "农场大门",
		"farm side door" = "农场侧门", "farm's peddler" = "农场货郎机", "ferry vessel" = "渡船", "flush" = "冲水",
		"fool's conquest" = "愚者的征服", "fool's peace" = "愚者的安宁", "for sale and renovation" = "此处待售，尚需翻修",
		"forest - north" = "往北去森林", "forge" = "锻造坊", "forge lockdown" = "封锁锻造坊", "forgemaster" = "锻造大师",
		"forgemaster's apprentice" = "锻造大师的学徒", "foyer shutters" = "前厅闸板", "front door bars" = "前门铁栅",
		"front manor entry" = "庄园正门", "frosted window" = "磨砂窗", "fulmen chamber" = "雷霆室", "funny lookin' pipe" = "模样古怪的管道",
		"gambesons" = "绗缝护甲衣", "game supplies" = "游艺用品", "garrison section" = "驻军区", "gate" = "闸门", "gates" = "闸门组",
		"gatehouse balcony" = "门楼阳台", "gloves" = "手套", "gnarled ancient dream fiend" = "扭曲的远古梦魇魔", "goob" = "咕布",
		"grand hall" = "大厅", "grand staircases" = "大楼梯", "graveyard - northwest" = "往西北去墓园", "graveyard - southwest" = "往西南去墓园",
		"graveyard, swamp - southwest" = "往西南去墓园、沼泽", "great fairy" = "大仙子", "guard bunks" = "守卫铺位",
		"guard entry" = "守卫入口", "guardhouse" = "卫所", "guest branch" = "客用树屋",
		"guest room i" = "一号客房", "guest room ii" = "二号客房", "guest room iii" = "三号客房", "guest room iv" = "四号客房",
		"guest rooms" = "客房", "guest tea room" = "会客茶室", "guest's keys" = "客房钥匙", "guestrooms" = "客房",
		"guild tailor" = "行会裁缝", "gutspiller" = "破肠斧",
		"halls" = "厅廊", "hamlet - north" = "往北去村庄", "hamlet, coast - east" = "往东去村庄、海岸",
		"hamlet, coast - north" = "往北去村庄、海岸", "hamlet, coast - northeast" = "往东北去村庄、海岸",
		"hay loft" = "干草阁楼", "head physician's quarters" = "首席医师住处",
		"heir's apartment i" = "继承人一号寓所", "heir's apartment ii" = "继承人二号寓所", "heir's baths" = "继承人浴室",
		"heir's keys" = "继承人钥匙", "heir's wing" = "继承人侧翼", "helmets" = "头盔",
		"hidden lever" = "暗杆", "holy reliquaries" = "圣物匣", "hunt room" = "猎人套房",
		"infirmary" = "医务室", "infirmary of holy pestra" = "圣佩斯特拉医务室", "infirmary throughway" = "医务室通道",
		"inga bining" = "英加·比宁", "inn door" = "旅店大门",
		"inn, mercs, guild, arena - west" = "往西去旅店、佣兵驻地、行会、竞技场",
		"inn, mercs, guild, arena, steward - south" = "往南去旅店、佣兵驻地、行会、竞技场、总管府",
		"inner crypt" = "内墓室", "innkeeper" = "旅店掌柜", "inquikitchen" = "审判庭厨房",
		"inquisition's graveyard - west" = "往西去审判庭墓园", "inquisition's grounds" = "审判庭院落",
		"inquisition's manor" = "审判庭庄园", "inquisiton's manor" = "审判庭庄园", "inquisitor's chambers" = "审判官寝室",
		"interrogation supplies & the span" = "审讯器具与连廊", "interrogations" = "审讯室",
		"jaggedjaw coast - west" = "往西去锯齿海岸", "jaggedjaw coast - west southwest" = "往西南偏西去锯齿海岸",
		"javelins" = "标枪", "judgement" = "审判", "justiciar portcullis" = "司法厅吊闸",
		"keeper" = "看守人", "keeper keepsakes" = "看守人的纪念品", "keeper's peddler" = "看守人货郎机",
		"kenny" = "肯尼", "kinda brown patchment" = "略显棕黄的羊皮纸",
		"knight's chamber i" = "骑士一号寝室", "knight's chamber ii" = "骑士二号寝室", "knight's chamber iii" = "骑士三号寝室",
		"knight's chamber iv" = "骑士四号寝室", "knight's keys" = "骑士钥匙",
		"leave now, and know his peace" = "就此离去，愿你得享祂的安宁。", "lecture hall" = "讲堂",
		"lich garrison key" = "巫妖驻军钥匙", "lich grand kitchen key" = "巫妖大厨房钥匙",
		"lich guard's key" = "巫妖守卫钥匙", "lich servantry key" = "巫妖仆役区钥匙",
		"locker i" = "浴场一号柜", "locker i key" = "浴场一号柜钥匙", "locker ii" = "浴场二号柜", "locker ii key" = "浴场二号柜钥匙",
		"locker iii" = "浴场三号柜", "locker iii key" = "浴场三号柜钥匙", "locker iv" = "浴场四号柜", "locker iv key" = "浴场四号柜钥匙",
		"lockers below" = "储物柜在下层", "lockup" = "拘留室", "lower entrance" = "下层入口",
		"main hallway" = "主走廊", "main square - south" = "往南去中心广场", "malice" = "恶意",
		"man at arms bunk i" = "府卫一号铺", "man at arms bunk ii" = "府卫二号铺", "man at arms bunk iii" = "府卫三号铺",
		"man at arms bunk iv" = "府卫四号铺", "man at arms bunk v" = "府卫五号铺", "man at arms bunk vi" = "府卫六号铺",
		"man at arms keys" = "府卫钥匙", "manor portcullis" = "庄园吊闸", "market, church, college - south" = "往南去集市、教堂、学院",
		"marshal's office" = "执法官办公室", "marshal's quarters" = "执法官住处", "master bedroom" = "主卧室",
		"men at arms quarters" = "府卫住处", "merc's keys" = "佣兵钥匙", "mercenaries stable" = "佣兵马厩",
		"mercs, arena - southwest" = "往西南去佣兵驻地、竞技场", "mine inner shutters" = "矿井内闸板", "mine outer shutters" = "矿井外闸板",
		"miner" = "矿工", "miner's chamber" = "矿工寝室", "miner's dwellings" = "矿工住处", "mines" = "矿井", "mines shutter" = "矿井闸板",
		"noble estate" = "贵族宅邸", "noc-seeing balcony" = "遥望诺克的露台", "noc's peace" = "诺克的安宁",
		"northwest inner shutters" = "西北内闸板", "northwest outer shutters" = "西北外闸板", "northwest shutters" = "西北闸板",
		"notekeeping" = "记录室", "odd stone wall" = "古怪的石墙", "office of the diocesal bishop" = "教区主教办公室",
		"old dorms" = "旧宿舍", "old laboratory" = "旧实验室", "old oil keg" = "旧油桶", "orc chief" = "兽人酋长",
		"orthodoxist's chambers i" = "正教徒一号寝室", "orthodoxist's chambers ii" = "正教徒二号寝室",
		"orthodoxist's chambers iii" = "正教徒三号寝室", "orthodoxist's keys" = "正教徒钥匙", "oubliette" = "地牢暗窟",
		"outpost battlements" = "前哨城垛", "panic room" = "避难室", "pewter bowl" = "白镴碗",
		"pilgrim south gate" = "朝圣城南门", "pilgrim south gate - southeast" = "往东南去朝圣城南门", "pilgrim west gate" = "朝圣城西门",
		"pilgrim's punishment" = "朝圣者之罚", "pimsy" = "皮姆西", "pizzard hat" = "尿黄法帽", "pizzard robe" = "尿黄法袍",
		"plumbing system" = "给排水管道", "potions!" = "药剂！", "powder room" = "梳妆室", "precious metals" = "贵金属",
		"private room" = "私人房间", "psydon's call" = "普赛顿的召唤", "public forge" = "公共锻造坊", "public navigator" = "公用引航机",
		"pump lever" = "水泵拉杆", "quivers" = "箭袋", "rat king" = "鼠王", "rec room" = "休息室", "reception" = "接待处",
		"recipes & guides" = "配方与指南", "reflection chambers" = "静思室", "remy" = "雷米", "retinue's baths" = "随从浴室",
		"retniue's baths" = "随从浴室", "ritual tower" = "仪式塔", "road closed" = "道路封闭", "rogue's hideout" = "盗贼藏身处",
		"roof access" = "屋顶入口", "rooftop garden" = "屋顶花园", "room i key" = "一号房钥匙", "room ii" = "二号房",
		"room ii key" = "二号房钥匙", "room iii key" = "三号房钥匙", "room keys" = "客房钥匙", "rooms" = "客房",
		"rotgut swamp" = "腐肠沼泽", "rotgut swamp - east" = "往东去腐肠沼泽", "rotgut swamp - south" = "往南去腐肠沼泽",
		"rotgut swamp - southeast" = "往东南去腐肠沼泽", "royal guard quarters" = "王室卫兵住处",
		"sacks" = "麻袋", "saiga charger buck" = "冲锋用雄性赛加羚羊", "saiga courser doe" = "疾驰用雌性赛加羚羊",
		"saiga destrier buck" = "重骑用雄性赛加羚羊", "saiga destrier doe" = "重骑用雌性赛加羚羊",
		"saiga rouncey buck" = "代步用雄性赛加羚羊", "saiga rouncey doe" = "代步用雌性赛加羚羊",
		"saiga seller, buy saigas!!" = "赛加羚羊商贩，快来买赛加羚羊！", "sanctum of pestra" = "佩斯特拉圣所",
		"satchels" = "挎包", "scabbards" = "剑鞘", "scraps chest" = "废料箱", "scrawled note" = "字迹潦草的纸条",
		"scrawled riddle #1" = "字迹潦草的谜语（一）", "scrawled riddle #2" = "字迹潦草的谜语（二）",
		"scrawled riddle #3" = "字迹潦草的谜语（三）", "scrawled riddle #4" = "字迹潦草的谜语（四）",
		"seneschal's office" = "首席管家办公室", "sergeant's quarters" = "军士住处",
		"servant bedroom i" = "仆人一号卧室", "servant bedroom ii" = "仆人二号卧室", "servant bedroom iii" = "仆人三号卧室",
		"servant bedroom iv" = "仆人四号卧室", "servant bedroom v" = "仆人五号卧室", "servant bedroom vi" = "仆人六号卧室",
		"servant's accomodations" = "仆人住处", "servant's keys" = "仆人钥匙", "servantry" = "仆役区", "servantry service bell" = "唤仆铃",
		"sewer access" = "下水道入口", "sewer access tunnel" = "下水道通道", "sewer gate" = "下水道闸门",
		"sewing station" = "缝纫台", "sewooze" = "下水道软泥", "shared room" = "合住房", "shrine of justice" = "正义神龛",
		"side exit" = "侧门出口", "side lockdown" = "封锁侧门", "side portcullis" = "侧门吊闸", "smiles" = "笑笑", "smithy" = "铁匠铺",
		"smoking room" = "吸烟室", "sparking pump lever" = "冒火花的水泵拉杆", "spider pen" = "蜘蛛围栏", "sports arena" = "比武场",
		"squire armoury" = "侍从军械库", "squire chamber i" = "侍从一号寝室", "squire chamber ii" = "侍从二号寝室",
		"squire chamber iii" = "侍从三号寝室", "squire chamber iv" = "侍从四号寝室", "squire's keys" = "侍从钥匙",
		"stables v" = "五号马厩", "staff bedroom i" = "职员一号卧室", "staff bedroom ii" = "职员二号卧室",
		"staff bedroom iii" = "职员三号卧室", "staff bedroom iv" = "职员四号卧室", "staff bedroom v" = "职员五号卧室",
		"staff's keys" = "职员钥匙", "stairwells" = "楼梯间", "stall i" = "一号摊位", "stall ii" = "二号摊位", "stall iii" = "三号摊位",
		"statue depicting eora" = "伊欧拉神像", "statue of zizo" = "齐佐雕像", "steephen" = "斯蒂芬", "steering base" = "舵座",
		"stewardry, artificier's guild, keep" = "总管府、工匠行会、城堡", "stone counter" = "石柜台", "storage of the clergy" = "教士库房",
		"storm drains" = "雨水渠", "study & burn" = "研读与焚毁室", "suffering" = "苦难", "surgery supplies" = "手术用品", "swamp shrubs" = "沼泽灌木",
		"tailor's room" = "裁缝房", "the ascent" = "登临之路", "the blushing bogman inn and bath" = "红脸沼民旅店与浴场",
		"the clock" = "钟楼大钟", "the pen" = "兽栏", "the plunge" = "坠落机关", "the royal shitter" = "王室御用马桶",
		"the seething path" = "沸腾之路", "the span" = "连廊", "the ten's call" = "十神的召唤", "the tree" = "圣树", "the unclogger" = "疏通神棍",
		"to mount grymspyre" = "通往黯尖山", "toilets" = "厕所", "tower" = "高塔", "town - east" = "往东去城镇",
		"town - north" = "往北去城镇", "town - northeast - southeast" = "往东北或东南去城镇",
		"town - northwest" = "往西北去城镇", "town - south" = "往南去城镇", "town - southeast" = "往东南去城镇",
		"training gear" = "训练装备", "training gear lockdown" = "封锁训练装备室", "trapdoors" = "活板门", "tribute" = "贡品",
		"trident" = "三叉戟", "troll pen" = "巨魔围栏", "tunnels" = "隧道", "turn back  - restricted" = "禁区，请原路返回",
		"unbreakable bars" = "坚不可摧的铁栅", "university lockdown" = "封锁大学", "university of azuria" = "苍蓝之地大学",
		"university of azuria - south" = "往南去苍蓝之地大学", "unlabeled lever" = "无标记的拉杆",
		"upper eastern walls" = "东城墙上层", "utilities lockdown" = "封锁设备间",
		"vip cells" = "贵宾牢房", "vip guest room i" = "一号贵宾客房", "vip guest room ii" = "二号贵宾客房",
		"vip guest's keys" = "贵宾客房钥匙", "vip stairs" = "贵宾楼梯", "volf pen" = "沃尔夫围栏",
		"waiting room" = "等候室", "waiting room passthrough" = "等候室通道", "walls" = "城墙", "war room" = "作战室",
		"warden's barracks" = "守林人营房", "warden's checkpoint" = "守林人哨卡", "warden's checkpoint - northeast" = "往东北去守林人哨卡",
		"warden's gatehouse" = "守林人门楼", "warden's kitchen" = "守林人厨房", "wardens' barracks" = "守林人营房",
		"wardens' stable" = "守林人马厩", "watch house" = "城卫所", "welcome to pilgrim" = "欢迎来到朝圣城",
		"western docks" = "西码头", "white cabbit" = "白色卡比特", "wide pipe" = "宽管道", "wine cabinet" = "酒柜",
		"witch's home" = "女巫之家", "worthless old spider statue" = "一文不值的旧蜘蛛雕像",
		"xylixians, hear!" = "赛利克斯的信徒们，听好了！", "zat" = "扎特",
		"...?" = "……？",
		"a display stand showcasing the armour of past psydonic heroes, this one features a hauberk and bucket helm reminiscent of knights of the thirteenth century. no amount of effort will allow the pieces of equipment to be taken from their mantle." = "架上陈列着往昔普赛顿英雄的铠甲。这件长身锁子甲配上一顶桶盔，让人想起十三世纪的骑士。任你怎么使劲，也休想从架上取下一件。",
		"a fitting punishment for a pilgrimage failed." = "朝圣未成，应得此罚。",
		"a intrepetation of zizo in statue form. the base reads 'let the lady of progress guide us forth, out of this ever rotting world.' " = "一尊依照人们想象雕成的齐佐像。基座上刻着：“愿进步女士引领我们前行，走出这个日渐腐朽的世界。”",
		"a large access hatch for plumbing maintenence, the inner pipe looks big enough to jump into, should you be so bold." = "一扇硕大的管道检修门。里面的管子宽得足够你跳进去，就看你有没有这个胆量。",
		"a masterfully carved statue of the goddess eora. beneath it, a plaque reads 'live in her love, and know that she of the ten angels loved us most as a mortal would.'" = "一尊雕工精湛的伊欧拉女神像。下方铭牌上写着：“活在祂的爱中，切记十位天使之中，唯有祂最懂得以凡人的方式爱我们。”",
		"a scurrying rodent often found in sewers and pantries. this one seems more evil, somehow." = "一只四处乱窜的啮齿动物，在下水道和食品储藏室里很常见。不知怎的，这只看着格外邪门。",
		"a steel battleaxe of war. has a wicked edge. stained in the blood of countless victims." = "一把战场上用的钢斧，斧刃锋利骇人，沾满了无数斧下亡魂的鲜血。",
		"a well, here? in the middle of the college?.. where does the water come from?" = "这儿怎么会有口井？就在学院正中间？……水是从哪儿来的？",
		"a wide, open sewer pipe, looks claustrophobic but big enough to fit a person." = "一截敞口的下水道粗管。看着憋闷，倒也容得下一个人。",
		"a wooden dowel of impressive length, marred with the rough years of use unclogging the sewer pipes of pilgrim." = "一根长得惊人的木棍。这么多年都拿它疏通朝圣城的下水道，早已磨得满是伤痕。",
		"a wooden sign informing the reader that this area has been condemned by the local artisan's guild." = "木牌上写着，此地已由当地工匠行会查封。",
		"covered in ash and charred grime." = "沾满了灰烬和焦黑的污垢。",
		"for a most nefarious trap beneath the stairs." = "控制楼梯底下那道极其阴险的陷阱。",
		"for more information, inquire at the stewardry" = "详情请向总管府垂询。",
		"here lays a beloved pup." = "一只深受宠爱的小狗长眠于此。",
		"it is, completely unknown what these do, if anything." = "谁也不知道这些东西有什么用。说不定根本就没用。",
		"it's old and worn, but still valuable gold" = "虽已老旧磨损，金子终究还是值钱的。",
		"one of the books on this set of shelves looks out of place." = "这排书架上有一本书看起来格格不入。",
		"the centerpiece of any ship. you're not going anywhere with it lowered." = "船上最要紧的部件。它要是一直放着不收，船就哪儿也去不了。",
		"the stewards other beloved cat." = "宫廷总管的另一只爱猫。",
		"this is a finely carved sign informing the reader that, be they xylixian and see fit not to utilise the shrine of another of the holy ten, this space has been set out for them. no further graffiti will be tolerated." = "精雕细刻的牌子上写着，凡信奉赛利克斯而不愿借用十神中其他神祇的神龛者，可在此处礼拜。再有乱涂乱画者，绝不姑息。",
		"this is quite a large, well-carved sign stating calmly and serenely that this area contains sanctified dead which, despite the general effectiveness of church-sanctioned ceremony, may rise as deadites on rare occasion. it also instructs you to use available sharp implements in the crypt to penetrate the skull of any risen deadite, for the safety of thyself and thy fellow crypt-goers. some folks say crypts and graveyards once had no need of weapons to protect the living from their restless ancestors, but it is standard practice in modern days." = "这块大告示牌雕工精细，语气平和地说明，此地安葬的亡者都已受过祝圣。教会认可的仪式通常颇为灵验，偶尔却仍有亡者化作尸鬼爬起来。为了您和其他访客的安全，若遇尸鬼复起，请取用墓室中备好的利器刺穿它的头颅。有人说，从前的墓室和墓园里，活人根本用不着拿武器提防不得安宁的先祖。如今这倒成了惯例。",
		"you're in the druidic grove, be wary" = "你已踏入德鲁伊林地，务必小心。",
		// 弃民海岸的路牌、门牌与陈设。保留原图的门锁编号和机关标识。
		"coast - north" = "往北去海岸", "coast - south" = "往南去海岸", "terrorbog" = "腐肠沼泽",
		"moonlite monastery" = "月照修道院", "the dark star" = "暗星",
		"bedroom i" = "一号卧室", "bedroom ii" = "二号卧室", "bedroom iii" = "三号卧室", "bedroom iv" = "四号卧室",
		"bedroom v" = "五号卧室", "bedroom vi" = "六号卧室", "bedroom vii" = "七号卧室", "bedroom viii" = "八号卧室",
		"bedroom ix" = "九号卧室", "bedroom x" = "十号卧室", "bedroom xi" = "十一号卧室", "bedroom xii" = "十二号卧室",
		"cell i" = "一号牢房", "cell ii" = "二号牢房", "cell iii" = "三号牢房", "cell iv" = "四号牢房",
		"ancient throne" = "旧王座厅闸门", "ancient throne gate" = "旧王座厅闸门绞盘",
		"eastern inner entry" = "东侧内门", "northern inner entry" = "北侧内门", "western inner entry" = "西侧内门",
		"eastern outer entry" = "东侧外门", "northern outer entry" = "北侧外门", "southern outer entry" = "南侧外门", "western outer entry" = "西侧外门",
		"north eastern hallway" = "东北走廊", "north western hallway" = "西北走廊",
		"south eastern hallway" = "东南走廊", "south western hallway" = "西南走廊",
		"cell a" = "甲号牢房", "cell b" = "乙号牢房",
		"dungeon eastern entry" = "地牢东门", "dungeon southern entry" = "地牢南门", "dungeon western entry" = "地牢西门",
		"kitchen eastern entry" = "厨房东门", "kitchen southern entry" = "厨房南门", "kitchen western entry" = "厨房西门",
		"eastern pantry" = "东侧食品储藏室", "western pantry" = "西侧食品储藏室",
		"forge & mine entry" = "锻造坊与矿井入口", "forge ore smelting" = "锻造坊冶炼室",
		"inner laboratory entry" = "实验室内门", "outer laboratory entry" = "实验室外门",
		"garderobe" = "衣帽间", "maid closet" = "女仆更衣室", "maid stowage closet" = "女仆储物间",
		"lord's private quarters" = "领主私室", "private bath" = "私人浴室",
		"private quarter i" = "一号私室", "private quarter ii" = "二号私室", "private quarter iii" = "三号私室",
		"private quarter iv" = "四号私室", "private quarter v" = "五号私室", "private quarter vi" = "六号私室",
		"torch storage" = "火把储物箱", "zig storage" = "卷烟储物箱", "fangs" = "獠牙",
		"ser jebediah gillie" = "杰伯迪亚·吉利爵士",
		"the skull of ser jebediah gillie, prior commander of the wardens, hard to believe you're drinking from his skull." = "这是前任守林总长杰伯迪亚·吉利爵士的头骨。真难相信，你竟然正拿它当杯子使。",
		"headwear commonly worn by templars in service to noc. without the night there can be no day; without noc there can be no light in the dark hours. this one stinks of blood and sweat.." = "侍奉诺克的圣殿武士常戴的一种头盔。没有夜便没有昼，没有诺克，黑暗中便不会有光。这顶头盔散发着一股血腥味和汗臭味。",
	)
	return labels[lowertext(value)] || value
