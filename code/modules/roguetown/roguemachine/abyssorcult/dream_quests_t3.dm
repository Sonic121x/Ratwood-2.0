/datum/vision_quest/tier_3
	name = "食梦者"
	description = "它自深海呼唤，你应声而来。"
	required_tier = 3
	possible_rewards = list(
		/obj/item/dream_material/dream_shards = "遥远碎片",
		/obj/item/dream_material/dream_star = "蒙冤之星"
	)
	possible_bonus_rewards = list(
		/obj/item/dream_material/dream_shards = "遥远碎片",
		/obj/item/dream_material/dream_star = "蒙冤之星"
	)
	target_description = "未知"
	summary = "祂的领域里潜伏着邪物。"
	vision_text = "黑暗中，吱喳作响的声音呼唤着我。\
	听起来竟……如此动听，仿佛它还想骗我，可它明知我早已落入网中。\
	细长的爪子在丝线织成的网上爬过，那东西怎么看都不像蜘蛛。\
	不……我看见的是七鳃鳗头上那一口利齿。\
	可它与大多数邪魔不同。我感觉不到它有意索取我的心智，吞食我的梦。\
	它低声说，自己渴望一顿更丰盛的晚餐。它想要的是志向，区区梦境何足挂齿。\
	我的想象，我的希望……其实在它无眼的注视下，我似乎是那么、那么渺小。\
	我要带凡人前来，否则便要亲身领教凡人何以有一死。\
	或许……知识才是更诱人的筹码。我能听见它的每一个念头，它似乎毫不在乎我知道些什么。\
	凡是梦见它所认领之地的灵魂，它都能听到他们的低语。\
	利齿夹住了将我与祂的梦境相连的细线，轻轻一扯。\
	我只是它领地里的访客，不，是座上宾。它又向我倾吐了一番甜言蜜语。\
	它讲着故事，许下承诺，要像从前的普赛顿那样守护我们。\
	从此再无苦痛，纵在乱世也只有安宁与静谧。\
	唯有泉中那道回旋的巨涡将我从它身边卷走。\
	阿比索尔救了我。\
	愿那东西永远留在海底。"
	possible_phrases = list(
		"do not believe whispers of salvation",
		"dreamfiends eat more than dreams",
		"they are not all simple beasts",
		"naledi speaks of daemons, the dream speaks of fiends"
	)

/datum/vision_quest/tier_3/abyssor_mutated
	name = "深海之父"
	description = "祂自深海呼唤，你应声而来。"
	target_description = "未知"
	summary = "这不可能。"
	vision_text = "黑暗将我包围。\
	四壁升起，我不断下沉。一个圆形的坑洞，向深渊无尽地坠落。\
	水面的光早已消失。我孤身一人，被遗弃在这里。\
	蠕动无休无止。黏腻的帷幕挤压着我，尝起来有铁锈和遗忘之物的味道。\
	我低头看去，脚下有一团起伏的东西。\
	我没有脚了，爬动的黏液已经将它们吞没。这里只剩下我，和祂浩瀚疆域底部的恐怖之物。\
	那团浑然一体、蠕动不休的东西上，无数珍珠般的眼睛一一睁开，将我团团围住。\
	触须爱抚我的后背，令人窒息的亲昵灌进每个毛孔，钻进那些我从不知晓的血肉缝隙。\
	\n\n蠕动的黑暗终于分开，令人窒息的暖意笼罩下来。红光弥漫虚空，脚下是一块巨大而搏动的岩石。\
	我猛然醒悟。阿比索尔？是你吗？\
	畸形，衰朽，遍生肿瘤。普赛顿赐予的风姿已荡然无存。这都无关紧要。\
	沉睡的巨人备受高热噩梦的折磨。祂曾屹立海上，望着彗星西昂逼近，那已是遥远的往事。\
	如今碎片就在这里，成了病灶。血肉触及石头便如火烧，我的如此，祂的亦然。\
	这是一道必须跨过的难关。我们必须变得更强，因为祂承受的苦难最为深重。"
	possible_phrases = list(
		"The deepfather is ill",
		"Abyssor requires your faith",
		"Some tumors are pure",
		"His sleep is pained"
	)
	valid_roles = list()
	// Any role is valid.

/datum/vision_quest/tier_3/leviathan
	name = "利维坦"
	description = "它自深海呼唤，你应声而来。"
	target_description = "未知"
	summary = "水面之下有天使。"
	vision_text = "水面泛起涟漪。\
	在无尽的蔚蓝平面上，多么微小的一丝波动。\
	最怪异的是，平日拍打沙滩的海浪竟全然不见。\
	涟漪如节拍器般一次次荡起，离海岸越来越远。\
	每荡起一次，它就大上一圈，偶尔还会多出一道水纹。\
	如此单调，直到涟漪中央冒出一滴水。\
	不祥的水滴随着每次波动膨胀，渐渐显出骷髅的形状。\
	水铸的巨人威势逼人，阴影笼罩了你和整片海滩。它轰然落下，连空气也随之震颤。\
	深海被掀成巨浪，水花高及城堡。\
	一片巨鳍划过水面，巨蛇的头颅从另一侧破水而出。\
	得救了！它应你呼唤劈开巨浪，一排排生物的荧光从头顶掠过。\
	随之而来的却只有震颤，那海中生灵竟闯上了陆地。\
	它没入了泥土之下，那本是它不该涉足的地方。\
	只有尾巴露在外面，扬起的飞沙胜过任何一场沙暴。\
	大海再次分开，这一次，遮天蔽日的是许多扭曲的手指。\
	手指捏住巨兽的尾巴，像逮住一个任性的孩子，将它拖回深海。\
	未经深海之父准许，祂的天使谁也不得展翅。\
	赞美深渊。"
	possible_phrases = list(
		"angels held by his hand",
		"the deepfather shelters his children",
		"leviathans desire to invade the land"
	)

/datum/vision_quest/tier_3/deadly_waters
	name = "溺亡者"
	description = "他们自深海呼唤，你应声而来。"
	target_description = "未知"
	summary = "我们无法继承祂的领域。"
	vision_text = "风暴平息，祂降下的暴雨只剩最后几滴，在沙滩上点出浅坑。\
	我纵身跃下船，破损的船板还在呻吟。\
	唯一的幸存者，满怀思念地望着喧嚣的海浪。\
	思念那些失落在祂领域中的灵魂。梦者为何不肯归还他们？\
	尖锐的木片如墓碑般插在沙中。\
	这远非第一艘遇难的船，也不会是最后一艘。\
	浪间伸出一只手，船长被冲上了岸。\
	他早已远离自己的船员。海上如此混乱，接下来几周都会有人从水里捞出水手。\
	有的在这里，有的在邻镇，还有些永远也回不到登多尔泥土的怀抱。\
	他们注定成为紧贴海床的又一座无声坟墓。\
	纵使危险重重，大海的呼唤仍是如此难以抗拒。\
	阿比索尔的歌许诺着远方的土地与新奇的发现，还有丰厚的渔获和商利。\
	尤其是那深海，永远如此诱人。远古的遗迹，世人以为早已失落的财富。\
	神秘的魅力引你走进迷雾，从此挚爱再也见不到你。\
	你颈上新长出的鳃隐隐发痒。你能潜入水下，甚至也能过上一阵好日子。\
	但人类永远无法真正主宰深海，因为那里的一切都与我们的天性相悖。\
	普赛顿从未打算让这双脚踏上鱼群游弋之地。"
	possible_phrases = list(
		"the depths are not our domain",
		"sing a prayer for those lost to the waves",
		"ships do not tame the seas"
	)

/datum/vision_quest/tier_3/black_salt
	name = "盐"
	description = "水在呼唤，你必须饮下。"
	target_description = "未知"
	summary = "盐是祂赐予我们的圣礼。"
	vision_text = "渴得难以忍受。\
	喉咙干得像羊皮纸，皮肤片片剥落，仿佛有利爪在戳刺。\
	喝多少杯都救不了你。旅店老板眼神空洞，望着你喝光最后一桶。\
	你的身体仿佛将液体尽数吞没，越发肿胀，干渴却丝毫不减。\
	井干了。都怪你。\
	牛群早已渴死，因为你喝光了每一个水槽。\
	你想起来了。即使你背弃了那声呼唤，大海至今仍不眠不休地守望着你。\
	你扑倒在水边，大口啃咬咸涩的海水，尝到了水底的沙。\
	没有清凉水流的抚慰。你咀嚼着，塞满牙缝的只有一粒粒黑盐。\
	牙齿被轻易硌碎，原来它们也变得像齿间的盐一样脆。\
	你从未感觉如此舒畅。\
	阿比索尔的呼唤在耳畔响起，祂的歌声仿佛能畅通无阻地穿过你的身躯。\
	你沿着玄武岩的石阶，一步步登上悬崖。\
	双腿动作僵硬。你低头一看，方才吞下的黑盐已经取代了你的血肉。\
	你像吱嘎作响的发条般迈步，脚趾踏上摇曳的青草，却感受不到它们的轻抚。\
	你倒了下去，最后一丝血肉硬化、萎缩，只剩一具空壳。\
	守望者，尽忠职守地凝视着城镇，警示危险。\
	双眼以苍白的火焰照亮天空，指引每一位水手平安归航。\
	你只求一口水喝，海浪却决定赐你新的使命。"
	possible_phrases = list(
		"faith gives us purpose",
		"the waves will embrace you",
		"seek meaning in the salt"
	)

/datum/vision_quest/tier_3/day_six_psydon
	name = "地下之潮"
	description = "幽暗的深水从地窖的砖缝中汩汩冒出，捎来古老的秘密。"
	target_description = "未知"
	summary = "萨图恩日，地下深水重夺地表。"
	vision_text = "咸水从石板的缝隙中渗出，冰冷，带着海带的腥味。\
	到了正午，王座厅里的黑水已没过脚踝，无风自起涟漪。\
	长着苍白半透明肋骨的东西在水面下飞窜，撞上沉睡守卫的小腿。\
	井中唱起了被岁月掩埋的旧怨。潮水把它们翻了出来。\
	双手攥住脚踝，真相的低语越过装聋作哑的耳朵，直接传进骨髓。\
	往昔大战中无人知晓的不义，夫妻间的谎言，平日只有扎德鸟和老鼠才会传唱。\
	一名老参议的干尸如今在下水道里腐朽，那是一场惊天阴谋的杰作。\
	萨图恩日将往昔的污点一一捞起。"
	possible_phrases = list(
		"Psydon's Dae shall reveal old secrets",
		"On Psydon's Dae hidden truths of the past must be spoken",
		"On Psydon's Dae, the guilty shall confess",
		"Drink no water on Psydon's Dae"
	)

/datum/vision_quest/tier_3/day_six_psydon/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 5)
		return FALSE
	if(!..())
		return FALSE
	return TRUE

/datum/vision_quest/tier_3/day_seven_sun
	name = "白炽天顶"
	description = "天顶之火炽白耀眼，焚尽腐朽，锻出新铁。"
	target_description = "未知"
	summary = "日曜日，太阳之火净化旧世，为新生让路。"
	vision_text = "阿斯特拉塔升至天顶便不再移动，琥珀色的光辉化作灼人的高热。\
	空气变得黏稠，却无一物起火。朽木重新化作青苗，锈铁如蜕去干皮一般抖落锈屑。\
	人群聚在烈日下，脱去厚重的斗篷。新生的血肉让旧疤隐隐发痒。\
	可血液受污、心智腐朽的人只觉热浪直入灵辉，由内而外将他们煮熟。\
	接着是那些胆敢质疑光明的人。他们熔成了无形的一团，终于能意见一致了。\
	祂的光明，祂的真理，祂的未来。连大地也无法庇护不信者。\
	懦夫滥用玛勒姆的庇护，祂的光辉便让那庇护化为沸腾的棺椁。\
	日曜日熔尽坩埚，锻出的要么是利器，要么是一文不值的炉渣。"
	possible_phrases = list(
		"Sun's Dae shall burn away the rot",
		"On Sun's Dae the old iron is forged anew",
		"On Sun's Dae, the weak shall wither in the blaze",
		"The zenith sun shall spare only the tempered"
	)

/datum/vision_quest/tier_3/day_seven_sun/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 6)
		return FALSE
	if(!..())
		return FALSE
	return TRUE
