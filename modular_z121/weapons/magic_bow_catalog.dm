// 同一成员可登记多个实际类型。查找沿运行时继承树向上，先命中的成员独占本次击杀。
/datum/z121_bow_aspect
	var/category
	var/display_name
	var/description
	var/required_kills
	var/list/members

/proc/z121_bow_aspects()
	var/static/list/catalog = list(
		new /datum/z121_bow_aspect/beast,
		new /datum/z121_bow_aspect/giant,
		new /datum/z121_bow_aspect/spider,
		new /datum/z121_bow_aspect/sandworm,
		new /datum/z121_bow_aspect/troll,
		new /datum/z121_bow_aspect/minotaur,
		new /datum/z121_bow_aspect/monster,
		new /datum/z121_bow_aspect/dragon,
		new /datum/z121_bow_aspect/mimic,
		new /datum/z121_bow_aspect/deepone,
		new /datum/z121_bow_aspect/undead,
		new /datum/z121_bow_aspect/flesh,
		new /datum/z121_bow_aspect/spirit,
		new /datum/z121_bow_aspect/nightmare,
		new /datum/z121_bow_aspect/deadite,
		new /datum/z121_bow_aspect/goblin,
		new /datum/z121_bow_aspect/orc,
		new /datum/z121_bow_aspect/drow,
		new /datum/z121_bow_aspect/lizard,
		new /datum/z121_bow_aspect/human,
		new /datum/z121_bow_aspect/skeleton,
		new /datum/z121_bow_aspect/construct,
		new /datum/z121_bow_aspect/earth,
		new /datum/z121_bow_aspect/primal,
		new /datum/z121_bow_aspect/fae,
		new /datum/z121_bow_aspect/infernal,
		new /datum/z121_bow_aspect/leyline,
		new /datum/z121_bow_aspect/void,
	)
	return catalog

/proc/z121_bow_prey_root(prey_type)
	var/static/list/cache = list()
	if(!(prey_type in cache))
		var/closest
		for(var/datum/z121_bow_aspect/aspect as anything in z121_bow_aspects())
			for(var/root in aspect.members)
				if(ispath(prey_type, root) && (!closest || ispath(root, closest)))
					closest = root
		cache[prey_type] = closest
	return cache[prey_type]

/datum/z121_bow_aspect/beast
	category = "野兽"
	display_name = "猎手本能"
	required_kills = 12
	description = "直射和弧射的满弓时间缩短 15%。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf = "沃尔夫",
		/mob/living/simple_animal/hostile/retaliate/rogue/fox = "维纳丁狐",
		/mob/living/simple_animal/hostile/retaliate/rogue/hyena = "鬣狗",
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf/badger = "獾",
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf/bobcat = "猞猁",
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf/raccoon = "浣熊",
		/mob/living/simple_animal/hostile/retaliate/rogue/mole = "鼹鼠",
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = "巨鼠",
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/gethsmane = "弗雷滕西斯",
		/mob/living/simple_animal/hostile/retaliate/rogue/boar = "荆棘獠猪",
		/mob/living/simple_animal/hostile/retaliate/rogue/direbear = "恐熊",
		/mob/living/simple_animal/hostile/retaliate/rogue/saiga = "赛加羚羊",
		/mob/living/simple_animal/hostile/retaliate/rogue/fogbeast = "雾兽",
		/mob/living/simple_animal/hostile/retaliate/rogue/horse = "马",
		/mob/living/simple_animal/hostile/retaliate/rogue/camel = "骆驼",
		/mob/living/simple_animal/hostile/retaliate/rogue/antlion = "蚁狮",
	)

/datum/z121_bow_aspect/giant
	category = "巨兽"
	display_name = "巨兽重矢"
	required_kills = 2
	description = "满弓箭直接伤害提高 20%，箭速降低 15%。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/mossback = "苔背兽",
		/mob/living/simple_animal/hostile/retaliate/rogue/headless = "无首兽",
		/mob/living/carbon/human/species/wildshape/white_stag = "白鹿",
	)

/datum/z121_bow_aspect/spider
	category = "蜘蛛"
	display_name = "缚丝"
	required_kills = 6
	description = "造成直接伤害后，目标移动耗时增加 25%，持续 2 秒。每个目标每 5 秒至多触发一次。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/spider = "蜜蛛",
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/mutated = "斯卡拉克斯蛛",
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/rock = "岩蛛",
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = "泥沼爬蛛",
		/mob/living/simple_animal/hostile/rogue/mirespider_lurker = "泥沼伏蛛",
		/mob/living/simple_animal/hostile/rogue/mirespider_paralytic = "麻痹蛛",
		/mob/living/simple_animal/hostile/retaliate/rogue/drider = "蛛化精灵坐骑蛛",
	)

/datum/z121_bow_aspect/sandworm
	category = "沙虫"
	display_name = "伏沙"
	required_kills = 4
	description = "命中距发射点至少 6 格的目标时，直接伤害提高 18%。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/sandworm/wormling = "幼沙虫",
		/mob/living/simple_animal/hostile/retaliate/rogue/sandworm = "沙虫",
		/mob/living/simple_animal/hostile/retaliate/rogue/sandworm/stalker = "沙地潜猎者",
		/mob/living/simple_animal/hostile/retaliate/rogue/sandworm/elder = "年迈沙虫",
	)

/datum/z121_bow_aspect/troll
	category = "巨魔"
	display_name = "蓄怒"
	required_kills = 3
	description = "这把弓连续 5 秒未发射后，下一箭基础伤害增加 8 点。射空也会消耗蓄怒。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/troll = "巨魔",
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/bog = "沼泽巨魔",
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/cave = "洞穴巨魔",
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/axe = "裂颅巨魔",
	)

/datum/z121_bow_aspect/minotaur
	category = "牛头人"
	display_name = "抵角"
	required_kills = 3
	description = "满弓直射造成伤害后，沿箭路推开目标 1 格，遇阻停止。每个目标每 6 秒至多触发一次。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur = "徒手牛头人",
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur/axe = "持斧牛头人",
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur/wounded = "受伤的徒手牛头人",
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur/axe/wounded = "受伤的持斧牛头人",
		/mob/living/simple_animal/hostile/retaliate/rogue/minotaur/wounded/chained = "锁链牛头人",
	)

/datum/z121_bow_aspect/monster
	category = "魔物"
	display_name = "裂刃"
	required_kills = 5
	description = "每第三支成功发射的魔箭额外造成 8 点斩击，单独结算斩击护甲。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/lamia = "拉弥亚",
		/mob/living/simple_animal/hostile/rogue/werewolf = "狼人",
		/mob/living/simple_animal/hostile/retaliate/rogue/ooze_blob = "软泥",
		/mob/living/simple_animal/hostile/retaliate/rogue/ifrit = "伊弗利特",
		/mob/living/simple_animal/hostile/retaliate/rogue/ifrit/matriarch = "伊弗利特主母",
	)

/datum/z121_bow_aspect/dragon
	category = "龙"
	display_name = "龙息"
	required_kills = 1
	description = "满弓箭造成直接伤害后，为可燃目标增加 1 层火焰并点燃。每个目标每 5 秒至多触发一次。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/dragon = "龙",
		/mob/living/simple_animal/hostile/retaliate/rogue/dragon/broodmother = "龙族育母",
	)

/datum/z121_bow_aspect/mimic
	category = "拟态怪"
	display_name = "拟形箭头"
	required_kills = 3
	description = "直射使用穿刺箭头。弧射改用钝击箭头，伤害按钝击护甲与创伤结算。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/mimic = "宝箱怪",
	)

/datum/z121_bow_aspect/deepone
	category = "深潜者"
	display_name = "潮汐"
	required_kills = 5
	description = "弧射射程增加 3 格。对水中目标的直接伤害提高 12%。"
	members = list(
		/mob/living/simple_animal/hostile/rogue/deepone = "普通深潜者",
		/mob/living/simple_animal/hostile/rogue/deepone/arm = "强化近战型深潜者",
		/mob/living/simple_animal/hostile/rogue/deepone/spit = "喷吐型深潜者",
		/mob/living/simple_animal/hostile/rogue/deepone/wiz = "深潜者虔信者",
	)

/datum/z121_bow_aspect/undead
	category = "不死兽"
	display_name = "逐弱"
	required_kills = 4
	description = "命中前生命值低于上限 40% 的目标时，直接伤害提高 18%。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf_undead = "亡灵沃尔夫",
		/mob/living/simple_animal/hostile/retaliate/rogue/saiga/undead = "亡灵赛加羚羊",
	)

/datum/z121_bow_aspect/flesh
	category = "血肉怪"
	display_name = "拖拽"
	required_kills = 3
	description = "满弓箭造成伤害后，将目标向射手拉近 1 格，遇阻停止。每个目标每 6 秒至多触发一次。"
	members = list(
		/mob/living/simple_animal/hostile/rogue/dragger = "拖拽者",
		/mob/living/simple_animal/hostile/rogue/dragger/flesh = "血肉魔像",
	)

/datum/z121_bow_aspect/spirit
	category = "灵体"
	display_name = "穿魂"
	required_kills = 4
	description = "满弓直射穿过首个实际受伤的生物，最多再命中一个目标，第二次直接伤害为 55%。墙壁和成功格挡会截停箭矢。"
	members = list(
		/mob/living/simple_animal/hostile/rogue/haunt = "幽魂",
		/mob/living/simple_animal/hostile/rogue/haunt/omen = "预兆",
		/mob/living/simple_animal/hostile/retaliate/ghost = "幽灵",
	)

/datum/z121_bow_aspect/nightmare
	category = "梦魇魔"
	display_name = "梦印"
	required_kills = 3
	description = "命中后留下 4 秒梦印。同一把弓再次命中时消耗印记，额外造成 8 点伤害。"
	members = list(
		/mob/living/simple_animal/hostile/rogue/dreamfiend = "小型梦魇魔",
		/mob/living/simple_animal/hostile/rogue/dreamfiend/major = "大型梦魇魔",
		/mob/living/simple_animal/hostile/rogue/dreamfiend/ancient = "远古梦魇魔",
	)

/datum/z121_bow_aspect/deadite
	category = "尸鬼"
	display_name = "腐箭"
	required_kills = 5
	description = "命中后每秒造成 2 点腐蚀伤害，持续 3 秒。重复命中刷新时长。"
	members = list(
		/mob/living/carbon/human/species/npc/deadite = "尸鬼",
	)

/datum/z121_bow_aspect/goblin
	category = "哥布林"
	display_name = "抢射"
	required_kills = 8
	description = "提前松弦时，魔箭的散布缩小 35%，按本次蓄力结算伤害。"
	members = list(
		/mob/living/carbon/human/species/goblin/npc = "普通哥布林",
		/mob/living/carbon/human/species/goblin/npc/cave = "洞穴哥布林",
		/mob/living/carbon/human/species/goblin/npc/ambush/cave = "洞穴哥布林",
		/mob/living/carbon/human/species/goblin/npc/hell = "地狱哥布林",
		/mob/living/carbon/human/species/goblin/npc/ambush/hell = "地狱哥布林",
		/mob/living/carbon/human/species/goblin/npc/sea = "海洋哥布林",
		/mob/living/carbon/human/species/goblin/npc/ambush/sea = "海洋哥布林",
		/mob/living/carbon/human/species/goblin/npc/moon = "月辉哥布林",
		/mob/living/carbon/human/species/goblin/npc/ambush/moon = "月辉哥布林",
		/mob/living/carbon/human/species/goblin/npc/large = "硕大哥布林",
		/mob/living/carbon/human/species/goblin/npc/large/cave = "洞穴硕大哥布林",
		/mob/living/carbon/human/species/goblin/npc/large/hell = "地狱硕大哥布林",
		/mob/living/carbon/human/species/goblin/npc/large/sea = "海洋硕大哥布林",
		/mob/living/carbon/human/species/goblin/npc/large/moon = "月辉硕大哥布林",
	)

/datum/z121_bow_aspect/orc
	category = "兽人"
	display_name = "蛮弦"
	required_kills = 6
	description = "基础伤害增加 6 点，部位命中精度降低 10 点。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/orc = "野蛮兽人",
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear = "持矛兽人",
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/spear2 = "持矛兽人",
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/ranged = "野蛮兽人弓手",
		/mob/living/carbon/human/species/orc/npc/footsoldier = "兽人步兵",
		/mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder = "兽人掠夺者",
		/mob/living/carbon/human/species/orc/npc/marauder = "兽人掠夺者",
		/mob/living/carbon/human/species/orc/npc/berserker = "兽人狂战士",
		/mob/living/carbon/human/species/orc/npc/warlord = "兽人军阀",
	)

/datum/z121_bow_aspect/drow
	category = "卓尔"
	display_name = "暗弦"
	required_kills = 4
	description = "在暗处松弦时，部位命中精度增加 15 点，箭速提高 15%。"
	members = list(
		/mob/living/carbon/human/species/elf/dark/drowraider = "卓尔劫掠者",
		/mob/living/carbon/human/species/elf/dark/drowraider/scourge = "卓尔鞭笞者",
	)

/datum/z121_bow_aspect/lizard
	category = "蜥蜴人"
	display_name = "狱锁"
	required_kills = 4
	description = "命中后记住目标所在格 4 秒。同一把弓再次击中仍在该格的目标时，额外造成 8 点伤害并消耗标记。"
	members = list(
		/mob/living/carbon/human/species/lizardfolk/psy_vault_guard = "西塞亚狱卒",
		/mob/living/simple_animal/hostile/rogue/sissean_jailer_mage = "西斯恩狱卒",
	)

/datum/z121_bow_aspect/human
	category = "人类敌手"
	display_name = "校射"
	required_kills = 8
	description = "部位命中精度增加 12 点，此加成不随距离衰减。"
	members = list(
		/mob/living/carbon/human/species/human/northern/mad_touched_treasure_hunter = "发狂的寻宝者",
		/mob/living/carbon/human/species/human/northern/bum/ambush = "伏击型乞丐",
		/mob/living/carbon/human/species/human/northern/bum/boss = "乞丐头目",
		/mob/living/carbon/human/species/human/northern/deranged_knight = "癫狂骑士",
		/mob/living/carbon/human/species/human/northern/highwayman/dk_goon = "强盗随从",
	)

/datum/z121_bow_aspect/skeleton
	category = "骷髅"
	display_name = "骨裂"
	required_kills = 10
	description = "满弓箭造成伤害后，骨片向正后方飞行 1 格，对首个生物造成 8 点穿刺伤害。阻挡物会截住骨片。"
	members = list(
		/mob/living/simple_animal/hostile/rogue/skeleton = "普通骷髅",
		/mob/living/carbon/human/species/skeleton/npc = "普通骷髅",
		/mob/living/simple_animal/hostile/rogue/skeleton/axe = "持斧骷髅",
		/mob/living/simple_animal/hostile/rogue/skeleton/spear = "持矛骷髅",
		/mob/living/simple_animal/hostile/rogue/skeleton/bow = "骷髅弓手",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard = "骷髅守卫",
		/mob/living/carbon/human/species/dwarfskeleton = "矮人骷髅",
		/mob/living/carbon/human/species/dwarfskeleton/ambush/knight = "矮人骷髅骑士",
		/mob/living/carbon/human/species/skeleton/npc/easy = "骷髅步兵",
		/mob/living/carbon/human/species/skeleton/npc/medium = "士兵骷髅",
		/mob/living/carbon/human/species/skeleton/npc/summoned = "士兵骷髅",
		/mob/living/carbon/human/species/skeleton/npc/hard = "重装兵骷髅",
		/mob/living/carbon/human/species/skeleton/npc/pirate = "海盗骷髅",
		/mob/living/carbon/human/species/skeleton/npc/miner = "矿工骷髅",
		/mob/living/carbon/human/species/skeleton/npc/cultist = "邪教徒骷髅",
		/mob/living/carbon/human/species/skeleton/npc/rockhill = "岩丘骷髅",
		/mob/living/carbon/human/species/skeleton/npc/bogguard = "沼泽守卫",
		/mob/living/carbon/human/species/skeleton/npc/bogguard/master = "沼泽守卫首领",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard/crypt_guard = "墓穴守卫",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard/crypt_guard_spear = "墓穴守卫",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard/shield/lich = "巫妖盾卫",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard/xbow/lich = "巫妖弩手",
		/mob/living/simple_animal/hostile/rogue/skeleton/guard/crypt_guard_spear/lich = "巫妖矛卫",
	)

/datum/z121_bow_aspect/construct
	category = "构装体"
	display_name = "铸锋"
	required_kills = 3
	description = "魔箭穿甲由轻型提升至中型，基础伤害降低 10%。"
	members = list(
		/mob/living/carbon/human/species/construct/metal/zizoconstruct = "青铜构装体",
	)

/datum/z121_bow_aspect/earth
	category = "大地元素"
	display_name = "磐石"
	required_kills = 3
	description = "起弓至松弦一直停在同一格时，满弓箭直接伤害提高 15%。移动后折返也会打断。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/elemental/crawler = "大地爬行者",
		/mob/living/simple_animal/hostile/retaliate/rogue/elemental/warden = "大地守望者",
		/mob/living/simple_animal/hostile/retaliate/rogue/elemental/behemoth = "大地巨兽",
		/mob/living/simple_animal/hostile/retaliate/rogue/elemental/colossus = "大地巨像",
	)

/datum/z121_bow_aspect/primal
	category = "源灵"
	display_name = "三相弦"
	required_kills = 3
	description = "成功发射按火、水、风轮转。火相附加 5 点灼伤，水相使移动耗时增加 15% 持续 2 秒，风相箭速提高 35%。卸下后保留轮次。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/primordial/fire = "火焰源灵",
		/mob/living/simple_animal/hostile/retaliate/rogue/primordial/water = "流水源灵",
		/mob/living/simple_animal/hostile/retaliate/rogue/primordial/air = "气流源灵",
	)

/datum/z121_bow_aspect/fae
	category = "妖精"
	display_name = "微光尘"
	required_kills = 4
	description = "目标发出半径 2 格的微光，持续 5 秒。重复命中刷新时长。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/sprite = "精魄",
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/glimmerwing = "微光翼",
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/sylph = "风精灵",
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad = "树精",
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser = "次级树精",
	)

/datum/z121_bow_aspect/infernal
	category = "地狱生物"
	display_name = "狱火"
	required_kills = 4
	description = "对命中前已燃烧的目标，直接伤害提高 20%。对尚未燃烧的目标附加 4 点灼伤。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/imp = "地狱小鬼",
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/hellhound = "地狱犬",
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/watcher = "地狱观察者",
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/fiend = "恶魔",
	)

/datum/z121_bow_aspect/leyline
	category = "地脉"
	display_name = "地脉奔矢"
	required_kills = 2
	description = "直射箭速提高 40%，射程增加 2 格。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/leylinelycan = "地脉狼人",
	)

/datum/z121_bow_aspect/void
	category = "虚空"
	display_name = "虚空锚"
	required_kills = 1
	description = "满弓命中后留下可见锚点。目标在原格停留 2 秒后受到 10 点伤害，离开即可躲避。每把弓同时只保留一个锚点。"
	members = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/voidstoneobelisk = "虚空石方尖碑",
	)
