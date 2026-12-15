/datum/reagent/consumable/brew
	name = "草药茶"
	reagent_state = LIQUID
	hydration_factor = 5
	overdose_threshold = 0
	metabolization_rate = REAGENTS_METABOLISM
	alpha = 173

/datum/reagent/consumable/brew/on_mob_metabolize(mob/living/drinker)
	. = ..()
	apply_brew(drinker, TRUE)

/datum/reagent/consumable/brew/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	apply_brew(drinker)

/datum/reagent/consumable/caffeine/on_mob_metabolize(mob/living/drinker)
	. = ..()
	apply_brew(drinker, TRUE)

/datum/reagent/consumable/caffeine/raneshenbitter
	name = "拉涅申苦茶"
	description = "茶色幽暗，透着不祥。入口的苦涩提醒人们失去普赛顿的悲痛，随后的回甘则颂扬祂的牺牲。"
	reagent_state = LIQUID
	color = "#663854"
	taste_description = "醇厚浓烈的苦味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/eorasgracetea
	name = "伊欧拉之恩"
	description = "她轻轻握住我的手，对我微笑。我哭了，我想起了母亲。我多么想念她啊。"
	color = "#fbaed2"
	taste_description = "带果香的草木气息"

/datum/reagent/consumable/brew/eorasgracetea/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.2, 0.1)

/datum/reagent/consumable/brew/eorasloveteafake
	name = "仿制的伊欧拉之爱"
	description = "凡人终究难及诸神的完美，这杯茶便是明证。这是爱吗？又或许，只是一杯很甜很甜的茶？"
	color = "#fba0e3"
	taste_description = "甜腻的果味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/eorasloveteafake/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.3, 0.1)

/datum/reagent/consumable/brew/eorasloveteatrue
	name = "伊欧拉之爱"
	description = "凡人无法像诸神那样去爱，也无须如此。他们拥有彼此，这份羁绊正是伊欧拉最珍视的世间之物。"
	color = "#fba0e3"
	taste_description = "绵绵爱意"
	quality = DRINK_VERYGOOD

/datum/reagent/consumable/brew/eorasloveteatrue/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.45, 0.15, 1.5)

/datum/reagent/consumable/caffeine/ravoxtea
	name = "拉沃克斯之静"
	description = "沏上此茶，痛饮一番。凝神静气，心无杂念地拔剑。既然慈悲无人理会，就让正义发声。"
	reagent_state = LIQUID
	color = "#482000"
	taste_description = "令人清醒的苦味"
	brew_buff = /datum/status_effect/buff/brew/ravox_calm
	quality = DRINK_GOOD

/datum/reagent/consumable/caffeine/mocha
	name = "维兰达咖啡"
	description = "陌生人，我以众父的名义煮下这一壶。坐下喝吧。只要壶里还有咖啡，你我便是兄弟。待壶空了，我们就各奔前程，或许有缘再会。"
	reagent_state = LIQUID
	color = "#482000"
	taste_description = "苦巧克力味"
	quality = DRINK_GOOD

/datum/reagent/consumable/caffeine/mocha/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.3, 0.15, 1, -0.1)

/datum/reagent/consumable/brew/gerevine
	name = "归乡茶"
	description = "据说圣徒降临、行走在信众之间时，人们最先奉上的就是这杯茶。圣徒们尝后落泪，因为它让他们想起了众父。"
	color = "#fdbcb4"
	taste_description = "萦绕心头的乡愁"
	brew_buff = /datum/status_effect/buff/brew/willpower
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/gerevine/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.1, 0.1)
	if(!(drinker.mob_biotypes & MOB_BEAST))
		drinker.adjustToxLoss(-1, 0)

/datum/reagent/consumable/caffeine/schorle
	name = "气泡苹果汁"
	description = "来！瞧我痛饮果园里最好的甘露！啊，日子竟能这么美妙。"
	reagent_state = LIQUID
	color = "#d0f0c0"
	taste_description = "细密气泡间的酸味"
	quality = DRINK_GOOD

/datum/reagent/consumable/caffeine/schorle/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	if(!HAS_TRAIT(drinker,TRAIT_INFINITE_STAMINA))
		drinker.energy_add(5)

/datum/reagent/consumable/brew/baothablend
	name = "虚空之拥"
	description = "黑得足以吞没星辰。悔恨凝成的饮品。啜一口，忘了吧。"
	color = "#d00000"
	taste_description = "仁慈的遗忘"

/datum/reagent/consumable/brew/baothablend/on_mob_metabolize(mob/living/drinker)
	. = ..()
	to_chat(drinker, span_warning("茶水刚一沾唇，你便尝到了自己的眼泪。剧痛从心底涌起。一生遭过的轻慢、嘲弄和伤害一齐掠过脑海，你再也支撑不住，瘫倒在地。\n \
梦中光影纷乱，尽是你不得不忍受的种种苦楚，或大或小。其间还夹杂着陌生的记忆。姐妹的笑容，你被判死时她流下的眼泪，他的双手扼住你的喉咙，越收越紧，越收越紧——\n \
你醒了。\n \
刚才梦见了什么来着？等等……这是哪里？\n \
你是谁？\n \
你什么都忘了……"))
	if(ishuman(drinker))
		var/mob/living/carbon/human/human_drinker = drinker
		human_drinker.Sleeping(rand(30 SECONDS, 50 SECONDS))
		human_drinker.visible_message(span_warning("[human_drinker]突然倒下了！"))
		human_drinker.apply_status_effect(/datum/status_effect/debuff/baothaforget)

/datum/reagent/consumable/brew/baothablend/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.75, 0.25, 2)

/datum/reagent/consumable/brew/forgottenlove
	name = "姐妹茶"
	description = "怎么会这样？如此污秽之物与如此纯净之物相融，竟生出了世间从未有过的东西。"
	color = "#de6fa1"
	taste_description = "苦甜交织的怀念"

/datum/reagent/consumable/brew/forgottenlove/on_mob_metabolize(mob/living/drinker)
	. = ..()
	to_chat(drinker, span_warning("你想起了原本记不得的事。\n\
想起曾经仰望夜空。 \n\
想起曾经盼望一切能有所不同。\n\
想起那时还来得及。\n\
悔恨像石头一样压在胸口。\n\
真奇怪。\n\
你同时从深坑和宫殿中望见了天空。"))

/datum/reagent/consumable/caffeine/chai
	name = "香料奶茶"
	description = "我们一路行军，誓要统一诸岛。寒光闪闪的薙刀撞上藤盾，到了夜里，我们喝起了艾萨塔最爱的茶。"
	reagent_state = LIQUID
	color = "#b78727"
	taste_description = "辛甜的青草香"
	quality = DRINK_GOOD

/datum/reagent/consumable/caffeine/chai/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.3, 0.15, 1, -0.1)

/datum/reagent/consumable/brew/volfmilk
	name = "狼乳饮"
	description = "我们围坐火旁，轻蔑地把背留给严寒。披狼皮者啊，感谢你从大地的乳房夺来这杯饮品……"
	color = "#d3003f"
	taste_description = "温暖的果香甜味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/icetea
	name = "冰莓茶"
	description = "在群山间，我们凿下驼鹿冰封的泪珠。它想让我们沉迷于杀戮，我们偏要和朋友、族人一起，痛快喝上一杯。"
	color = "#0f4d92"
	taste_description = "冰凉的果味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/barleytea
	name = "大麦茶"
	description = "小伙子，所谓现实，就是体液里长期缺酒落下的病。这茶治不了它，好歹也能润润嗓子。"
	color = "#e08d3c"
	taste_description = "烘烤后的苦香"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/kvass
	name = "格瓦斯"
	description = "这就是我们喝的面包。跨上赛加羚羊，出发吧！草原不等人，先祖赐给我们这东西，连吃饭都省得嚼了。"
	color = "#b78727"
	taste_description = "微涩回甜的谷物味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/avantare
	name = "远航饮"
	description = "收起风帆，放下后桅。喝完远航饮，去抱抱你的妻子吧。到家了，我们终于又回家了。"
	color = "#ffff66"
	taste_description = "清爽的酸味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/minttea
	name = "薄荷茶"
	description = "薄荷泡的茶。伊特鲁斯卡人出门赴约前爱喝上一杯。"
	color = "#e5ffe5"
	taste_description = "薄荷味"
	brew_buff = /datum/status_effect/buff/brew/intelligence
	quality = DRINK_NICE

/datum/reagent/consumable/brew/wormwoodtea
	name = "艾蒿茶"
	description = "平时只用它给饮料添点浓烈的苦味。谁会单拿它泡茶喝？"
	color = "#2f4f4f"
	taste_description = "极重的苦味"

/datum/reagent/consumable/brew/wormwoodtea/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	if(ishuman(drinker))
		var/mob/living/carbon/human/human_drinker = drinker
		if(human_drinker.culinary_preferences?[CULINARY_FAVOURITE_DRINK] != type)
			drinker.add_stress(/datum/stressevent/bittertea)

/datum/reagent/consumable/brew/sagetea
	name = "鼠尾草茶"
	description = "气味辛冲，格伦泽尔霍夫特的祖母们却最爱拿它治流鼻涕。"
	color = "#c2b280"
	taste_description = "草药的辛辣味"
	quality = DRINK_NICE

/datum/reagent/consumable/brew/valeriantea
	name = "缬草茶"
	description = "大多数人喝它，都是冲着能驱走噩梦的传闻去的。"
	color = "#967117"
	taste_description = "带麝香气息的苦味"
	quality = DRINK_NICE

/datum/reagent/consumable/brew/baothatea
	name = "巴奥莎之茶"
	description = "喝它的要么不惜命，要么信奉巴奥莎。"
	color = "#ba55d3"
	taste_description = "甜美的忘却"

/datum/reagent/consumable/brew/baothatea/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	if(!HAS_TRAIT(drinker, TRAIT_DEPRAVED) && volume > 0.09)
		if(isdwarf(drinker))
			drinker.add_nausea(1)
			drinker.adjustToxLoss(1)
		else
			drinker.add_nausea(3)
			drinker.adjustToxLoss(2.5)

/datum/reagent/consumable/brew/eyebrighttea
	name = "小米草茶"
	description = "老人喝它明目。据说精灵还会蒸馏提油，效果更佳。"
	color = "#f3e5ab"
	taste_description = "草药的苦涩味"
	brew_buff = /datum/status_effect/buff/brew/perception
	quality = DRINK_NICE

/datum/reagent/consumable/caffeine/bloomtea
	name = "花茶"
	description = "天穹魔导学院最爱喝的茶，据说能缓解施法疲劳。谁都知道，他们就是喜欢那抹漂亮的深蓝色。"
	reagent_state = LIQUID
	color = "#000080"
	taste_description = "闪电般的酥麻感"
	overdose_threshold = 0
	metabolization_rate = REAGENTS_METABOLISM
	quality = DRINK_NICE

/datum/reagent/consumable/caffeine/fyretea
	name = "烈火茶"
	description = "胆大的厨师想尝尝焰蕊的滋味，便做出了这款茶。冲泡能引出花蜜的甜香，也能浇熄那股灼热。"
	reagent_state = LIQUID
	color = "#c05a1e"
	taste_description = "微微刺舌的草药甜味"
	metabolization_rate = REAGENTS_METABOLISM
	quality = DRINK_NICE

/datum/reagent/consumable/caffeine/fyrebloom
	name = "焰花气泡茶"
	description = "法绽花与焰蕊磨粉调成的清爽饮品。法绽花化去了焰蕊的灼热，两者相融，滋味胜过单独冲泡。仔细一瞧，似乎还在嘶嘶地冒着泡……"
	color = "#ffff66"
	taste_description = "冒着气泡的甜肉桂味"
	quality = DRINK_GOOD

/datum/reagent/consumable/brew/eorantea
	name = "伊欧拉之茶"
	description = "从格隆恩到纳莱迪，孩子们都知道，生病时喝了这茶就会好受些。至少爹娘都这么说。"
	color = "#e9d66b"
	taste_description = "带柑橘香的泥土味"
	quality = DRINK_NICE

/datum/reagent/consumable/brew/eorantea/on_mob_life(mob/living/carbon/drinker)
	. = ..()
	brew_mend(drinker, 0.1, 0.1)

/datum/reagent/consumable/brew/psytea
	name = "朝圣者之茶"
	description = "这种顽强的草木泡成茶竟意外地可口，深受普赛顿的朝圣者喜爱。"
	color = "#87a96b"
	taste_description = "令人怀念的草木香"
	brew_buff = /datum/status_effect/buff/brew/willpower
	quality = DRINK_NICE

/datum/reagent/consumable/brew/dandelioncoffee
	name = "蒲公英咖啡"
	description = "不开宴时，拉沃克斯和格拉加尔的信徒都爱喝它，据说喝了便有雄狮般的胆魄。"
	color = "#fdee00"
	taste_description = "深焙坚果的苦香"
	brew_buff = /datum/status_effect/buff/brew/constitution

/datum/reagent/consumable/brew/nettletea
	name = "荨麻茶"
	description = "行军的士兵拿它给配发的饮水添点清新的滋味。"
	color = "#87a96b"
	taste_description = "淡淡的草木香"
	quality = DRINK_NICE

/datum/reagent/consumable/brew/chamomiletea
	name = "洋甘菊茶"
	description = "遇上牙疼，十个理发外科医生有九个会开这味茶。剩下那个直接拔牙。"
	color = "#b8860b"
	taste_description = "青草和药草味"
	quality = DRINK_NICE

/datum/reagent/consumable/tea
	name = "普通茶"
	description = "随便什么人拿随便什么东西泡出来的一杯茶。"
	reagent_state = LIQUID
	color = "#c38553"
	nutriment_factor = 2
	metabolization_rate = 0.3
	taste_description = "青草味"
	taste_mult = 3
	nutriment_factor = 1
	hydration_factor = 1
	quality = DRINK_VERYGOOD
	alpha = 153

/datum/reagent/consumable/tea/on_mob_life(mob/living/carbon/drinker)
	if(drinker.get_blood_volume() < BLOOD_VOLUME_NORMAL)
		drinker.set_blood_volume(min(drinker.get_blood_volume() + 2, BLOOD_VOLUME_NORMAL))
	..()

/datum/reagent/consumable/tea/taraxamint
	name = "蒲公英薄荷茶"
	description = "舒缓的草本绿茶，民间传说能缓解烧伤、肝病和头部创伤。"
	color = "#acaf01"
	nutriment_factor = 2
	metabolization_rate = 0.3
	taste_description = "柔和的口感和薄荷余香"
	taste_mult = 3
	quality = 1

/datum/reagent/consumable/tea/taraxamint/on_mob_life(mob/living/carbon/drinker)
	if(volume >= 20)
		drinker.reagents.remove_reagent(/datum/reagent/consumable/tea/taraxamint, 2)
	var/list/wounds = drinker.get_wounds()
	if(length(wounds))
		drinker.heal_wounds(0.4)
	if(volume > 0.99)
		drinker.adjustFireLoss(-0.75*REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustOrganLoss(ORGAN_SLOT_BRAIN, -1*REAGENTS_EFFECT_MULTIPLIER)
		drinker.adjustToxLoss(-1, 0)
	..()

/datum/reagent/consumable/tea/utricasalvia
	name = "荨麻鼠尾草茶"
	description = "茶汤深浓如丝绒，带着酸果的微麻滋味。民间常拿它调养瘀伤和烧伤，还有人说它能愈合伤口。"
	color = "#451853"
	nutriment_factor = 2
	metabolization_rate = 1
	taste_description = "微麻的酸果味"
	taste_mult = 2
	quality = 3

/datum/reagent/consumable/tea/utricasalvia/on_mob_life(mob/living/carbon/drinker)
	if(volume >= 20)
		drinker.reagents.remove_reagent(/datum/reagent/consumable/tea/utricasalvia, 2)
	var/list/wounds = drinker.get_wounds()
	if(length(wounds))
		drinker.heal_wounds(2)
		drinker.adjustBruteLoss(-1*REAGENTS_EFFECT_MULTIPLIER, 0)
		drinker.adjustFireLoss(-1*REAGENTS_EFFECT_MULTIPLIER, 0)
	..()

/datum/reagent/consumable/tea/badidea
	name = "西池烟膏茶"
	description = "用水煮烟叶提炼出的西池烟脂。这副模样并不适合饮用，纳莱迪的游牧民常把它制成便于携带的烟膏。"
	color = "#490100"
	nutriment_factor = 2
	metabolization_rate = 2
	taste_description = "浓得吓人的西池烟膏味"
	taste_mult = 4
	hydration_factor = 0
	quality = 0

/datum/reagent/consumable/tea/badidea/on_mob_life(mob/living/carbon/drinker)
	if(volume > 1)

		if(isdwarf(drinker))
			drinker.add_nausea(1)
			drinker.adjustToxLoss(0.5)
			drinker.sate_addiction(/datum/charflaw/addiction/masochist)
		else
			drinker.add_nausea(2)
			drinker.adjustToxLoss(3)
			drinker.sate_addiction(/datum/charflaw/addiction/masochist)
			drinker.apply_status_effect(/datum/status_effect/debuff/rotfood)
	return ..()

/datum/reagent/consumable/tea/fourtwenty
	name = "沼泽草饮"
	description = "沼泽草叶煮成的饮料，萨满和其他灵性导师常用。看着碧绿，喝起来却是满嘴泥土味。"
	color = "#04750a"
	nutriment_factor = 2
	metabolization_rate = 1
	taste_description = "泥土、色彩与未来"
	taste_mult = 3
	hydration_factor = 2
	quality = 1

/datum/reagent/consumable/tea/fourtwenty/on_mob_life(mob/living/carbon/drinker)
	if(volume > 10)
		drinker.apply_status_effect(/datum/status_effect/buff/weed)
		drinker.sate_addiction(/datum/charflaw/addiction/junkie)
	return ..()

/datum/reagent/consumable/tea/manabloom
	name = "法绽花茶"
	description = "把法绽花直接丢进沸水里。这样提取药性粗糙又低效，胜在便宜。"
	color = "#5986b1"
	nutriment_factor = 2
	metabolization_rate = 0.2
	taste_description = "刺舌的花香。它刚才是不是在你嘴里施了个法术……？"
	taste_mult = 2
	hydration_factor = 1
	overdose_threshold = 20

/datum/reagent/consumable/tea/manabloom/on_mob_life(mob/living/carbon/drinker)
	if(volume > 0.99)
		drinker.energy_add(3)
	..()

/datum/reagent/consumable/tea/manabloom/overdose_process(mob/living/drinker)
	drinker.adjustToxLoss(1, 0)
	drinker.reagents.remove_reagent(/datum/reagent/consumable/tea/manabloom, 2)
	to_chat(drinker, span_danger("我的胃像着了火！"))
	..()
	. = 1

/datum/reagent/consumable/tea/compot
	name = "果干甜汤"
	description = "源自格隆恩的饮品。果干煮成香甜滋补的美味，无论贵贱，人人都喝。"
	color = "#cca358"
	nutriment_factor = 2
	metabolization_rate = 0.2
	taste_description = "浓郁的浆果味，甜得很"
	taste_mult = 4
	hydration_factor = 3
	nutriment_factor = 2
	quality = 2

/datum/reagent/consumable/tea/compot/on_mob_life(mob/living/carbon/drinker)
	drinker.apply_status_effect(/datum/status_effect/buff/sweet)
	..()

/datum/reagent/consumable/tea/sbiten
	name = "香蜜饮"
	description = "格隆恩饮食中的一绝，喝起来和陈年佳酿一样过瘾。蜂蜜浸透香料，再用热水冲开，在北地算得上奢侈的享受。"
	reagent_state = LIQUID
	color = "#f0dba3"
	nutriment_factor = 2
	metabolization_rate = 0.3
	taste_description = "香料蜂蜜的甘美滋味"
	taste_mult = 3
	nutriment_factor = 1
	hydration_factor = 2
	quality = 4
	alpha = 153

/datum/reagent/consumable/tea/sbiten/on_mob_life(mob/living/carbon/drinker)
	drinker.apply_status_effect(/datum/status_effect/buff/sweet)
	..()

/datum/reagent/consumable/tea/waddle
	name = "摇步菇茶"
	description = "干摇步菇泡成的淡褐色茶水，林人对它赞不绝口。"
	color = "#b57232"
	metabolization_rate = 0.5
	taste_description = "淡淡的泥土气息，回味带着肉香"
	nutriment_factor = 3
	quality = DRINK_NICE
