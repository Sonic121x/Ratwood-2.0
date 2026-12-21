/datum/vision_quest/tier_2
	name = "行走梦中"
	description = "我是否陷入梦境太深了？"
	required_tier = 2
	possible_rewards = list(
		/obj/item/dream_material/dream_effigy = "闪光塑像",
		/obj/item/dream_material/dream_fishes = "盘旋鳗群",
		/obj/item/dream_material/dream_blade = "破碎刀刃"
	)
	possible_bonus_rewards = list(
		/obj/item/dream_material/dream_effigy = "闪光塑像",
		/obj/item/dream_material/dream_fishes = "盘旋鳗群",
		/obj/item/dream_material/dream_blade = "破碎刀刃"
	)
	target_description = "未知"
	summary = "我陷入梦境太深了。"
	vision_text = "我站在教堂高处的边缘。\
	今天一如往常。阿斯特拉塔的光芒洒满台阶。\
	你只是深海之父又一名谦卑的仆人，准备再次以祂的恩赐款待会众。\
	可今天并不寻常。总觉得哪里……不对劲。\
	阿斯特拉塔旗帜上的金色仿佛格外鲜艳，刺得双眼发痛。\
	人群中的窃语越来越响，惹人心烦，在你脑中回荡。\
	你仍然坚持着。区区一点恶心还动摇不了虔诚的信徒。\
	也许是早上那碗粥的缘故。大地的腐病侵染金黄的谷粒，早已不是头一回了。\
	布道继续。轮到你时，你尽心唱起献给祂的圣歌。\
	只是……这歌怎么也唱不完。词句像淤泥一样黏在舌头上。\
	正想得出神，一滴水猝不及防地落在你的额头。\
	你抹去水滴，连歌也停了。屋顶漏了？可外面根本没下雨。\
	旁人察觉有异，准你退下。侍祭们依次上前，填补你留下的空位。\
	你踉跄着走向楼梯，却没能走到。双腿已不听使唤。\
	你抬头望去，墙壁开始拉长，本该是屋顶的地方竟是风暴之眼。\
	会众似乎毫无察觉。越下越大的暴雨只淋湿了你一人。\
	膝盖终于能动了，脚下的世界却随每一步塌陷。\
	我醒着，却身在梦中。眼里流下异世的泪水。\
	可这一切在那股恨意面前都黯然失色。\
	我愤怒，愤怒于这个世界竟被塑成了这副模样。\
	柱子应该摇曳，怎能像纪念碑一样笔直地立着？\
	他们该传颂深海之父的丰功伟绩，怎么能歌颂那位女神？\
	天地变换，景象旋转……眼前的一双手终于重新清晰起来。\
	那……那只是一场异象。"
	possible_phrases = list(
		"do not dream too deep",
		"seek not forbidden knowledge",
		"do not wander the mind"
	)

/datum/vision_quest/tier_2/siren_calling
	name = "塞壬的哀歌"
	description = "一曲来自深海的旋律呼唤着信徒。"
	target_description = "心神不宁的阿比索尔信徒"
	summary = "塞壬的呼唤未必可信。"
	vision_text = "我站在白云岩崩碎的悬崖上，脚下的大海如一张翻腾的巨口。\
	歌声自深处升起。它像锋利的琴弦牵扯着我的肋骨，\
	直扯到我灵辉的核心。\
	我在下方看见了他们。一队信徒正走进向两侧分开的波涛。他们目光呆滞，\
	敬畏得张口结舌。他们不挣扎，也不哭泣。他们只是往前走，\
	海水如垂落的幕布，在他们头顶合拢。\
	其中一人却迟疑了。那是个年轻的侍祭，手里紧攥着一枚珊瑚吊坠。\
	侍祭回过头，有那么一瞬间，我们隔着梦境与现实四目相接。\
	‘那不是阿比索尔，’侍祭低声说，‘有别的东西冒用了祂的声音。\
	有东西从回声中学会了祂的歌。’\
	大海迸裂。一个身影升起，竟是深海之父的拙劣仿品。它借来血肉，\
	窃取神性，用吞噬的信徒拼凑出一副怪诞的躯体。\
	侍祭拔腿就跑，我紧随其后。可梦境的边缘开始散开，我感到清醒正将我拉走。\
	如今侍祭只身一人，追猎者却长着伟大梦者的脸。\
	我得找到那名侍祭。我得发出警告。"
	possible_phrases = list(
		"The siren wears a borrowed face",
		"Not all songs come from the deepfather",
		"Beware the voice that knows too much",
		"A fiend wears His voice"
	)

/datum/vision_quest/tier_2/siren_calling/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(!target.patron || !istype(target.patron, /datum/patron/divine/abyssor))
		return FALSE
	return TRUE

/datum/vision_quest/tier_2/orthodoxist_salvation
	name = "普赛顿的异象"
	description = "一名普赛顿信徒正处于阿比索尔的注视之下。你是先知，将代祂传话。"
	target_description = "正教徒"
	summary = "真实的异象照见了普赛顿信徒的信仰。"
	vision_text = "雾气散开，一个身披异端破衣的人出现在眼前，破碎的圣像被丢在一旁。\
	你看见这人大声嘲笑信徒，故作笃定。可在那份傲慢之下，你嗅到了恐惧。\
	上前与此人对质，让这具肉身亲自感受海浪的真理。\
	\n\n忽然间，你已身处地下深处。玛勒姆在岩石中凿出一座宏伟的厅堂，宛如阳光普照的大教堂。\
	一位身形庞大的老者安睡在巨大的金百合花丛中。柔软的花瓣环抱肌肤，抚慰旧疤。\
	伤口渐渐合拢。普赛多尼亚赋予生命的汁液涌入粗壮的根须，将登多尔的生机送往四方。\
	旧神动了……你必须亲眼见证。你用满是老茧的双手轻轻攀上那只巨掌。\
	毫不费力，整段旅途仿佛只用了片刻……顺着光滑的皮肤往上滑，如同登上宽阔的石阶。\
	仿佛这血肉也盼着你攀登，此刻连回头的念头都显得不妥。\
	两肋如山，胸膛随深沉而有节律的呼吸起伏。祂向来如此壮美吗？从前是你看错了吗？你的记忆远不及祂的真容。\
	接着是微张的双颚，仿佛通往新黎明的大门。顶峰在望，沉闷的空气散去，暖意令人安心。\
	一声低沉如雷的呼吸打破了你预想的寂静，随之而来的是巨神怦然的心跳。\
	巨大的眼睑微微颤动，露出一线夺目的光辉，你沐浴在祂关爱的目光下。\
	普赛顿啊，你要回到我们身边了！"
	possible_phrases = list(
		"Psydon is alive",
		"Dendor cares for Him",
		"Psydon stirs"
	)
	valid_roles = list("Orthodoxist","Inquisitor","Absolver")

/datum/vision_quest/tier_2/the_lost_city
	name = "沙尔古尔"
	description = "幽影之城里栖息着吱喳乱叫、四处爬行的生物。"
	target_description = "未知"
	summary = "沙尔古尔的街道由被遗忘的灵魂铺成，集市正等着你。"
	vision_text = "长街弯曲，盘成螺旋。建筑拔地而起，仿佛要汇聚到同一点。\
	越往前走，这片天地就越显得正常，除了……\
	那些往昔的沉渣，一道道瘦长漆黑的身影。\
	你跟上队伍，大步前行。尖塔的针尖从地平线上缓缓升起。\
	那塔大得惊人，却偏不肯直立，斜斜地指向风暴之眼。\
	高空中，灵魂与悲伤扭成巨大的漩涡。本该是流云交汇的地方，却有巨齿闪着光。\
	少数灵魂踏上了漫长的登塔之路，大多则在塔底安顿下来。\
	来自普赛多尼亚各地的摊位，熟悉得出奇。奇异而诱人的香味试图驱散你的恐惧。\
	可每一道菜，每一件纪念品……都藏着不该出现的东西。\
	往昔的字条和小物件。酒瓶里嵌着一只旧玩偶。忧心的父亲写来的信，墨迹正与格伦泽尔霍夫特鲜艳的颜料争夺纸面。\
	某种蠕动的东西擦过身侧。你转身看清了那生物，一团渗着黏液、足以叫人发疯的东西。\
	它身上布满各类生物的特征，断骨垂挂着，从肉块中刺出。\
	你移开目光，前臂刺痛发痒，迫使你低头去看。\
	字迹在皮肤上冒泡，沸腾的墨水渐渐凝成完整的句子。\
	‘凡人？’\
	每个字都让皮肤重新灼烧。你只盼这生物别再慢吞吞地一个字一个字往外挤，却又无法停止阅读。\
	‘沙尔古尔的赠礼不属于你这等人。’\
	‘滚吧，你不属于祂的梦。’\
	字句割断了维系睡眠的细线，你翻滚着坠向天空。"
	possible_phrases = list(
		"we gave them the city",
		"shal'ghur trades",
		"the damned of shal'ghur endure",
		"we abandoned them"
	)

/datum/vision_quest/tier_2/beggar_court
	name = "褴褛王庭"
	description = "一群堕落又穷困的人聚在一起。"
	target_description = "富人"
	summary = "发亮的未必都是金子。"
	vision_text = "锁链叮当。\
	一枚孤零零的钱币在破碗里打转。\
	绷带死死贴着皮肤，缝隙间隐约可见一张残破的脸。\
	‘前几天托马斯给我一小块面包，我总算回绝了。’破布间的一张嘴尖声说道。\
	‘那个渔妇，网都满了，篮子里也活蹦乱跳……她正要扔条鱼给我，我冲她的手掌嘶了一声。’另一道声音从一双满是水疱的手后传来。\
	‘伙计们，你们又在怀疑自己的国王了？连公爵本人都怜悯地望着我。可我告诉他，谁喂饱我，谁就要生满毒疮。’王冠开口了。\
	他们注意到了你。一双双可怖的眼睛仿佛正拼命从皱纹中往外爬。\
	‘来客人了。那只手是要去摸钱袋吗？’\
	‘别喂我们，否则你也会落得一样的下场。’\
	‘把那只手砍了。光打消念头显然不够，得彻底断了这个可能。’\
	他们争相吸引你的注意，极尽可怜之态，却又如此丧失理智，连怜悯都显得浪费。\
	你又好到哪里去？\
	许多只手攥住你的四肢，把你拖进泥里。连泥也贫瘠得干裂发硬。\
	你闪亮的戒指一枚不落地被满怀指责的牙齿咬过。它们纹丝不动。愚人金。\
	你身上的长袍柔软如丝，却几乎挡不住寒气。\
	这些东西有哪一件真正属于过你？沉重的金属镣铐正蹭着你的脖子。\
	照进此处的唯一一缕月光，映出纯粹的黑钢。\
	它是你的。上面刻着你的名字。你的财产。\
	别的什么都不重要了。"
	possible_phrases = list(
		"greed will be your downfall",
		"shed your rings before it is too late",
		"fool's gold"
	)

/datum/vision_quest/tier_2/beggar_court/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE

	var/mammonsonperson = get_mammons_in_atom(target)
	var/mammonsinbank = SStreasury.get_balance(target)
	var/totalvalue = mammonsonperson + mammonsinbank
	if(totalvalue <= 250)
		return FALSE
	return TRUE

/datum/vision_quest/tier_2/thick_waters
	name = "大幽暗"
	description = "放眼望去，尽是无边无际的水。"
	target_description = "未知"
	summary = "别潜得太深。"
	vision_text = "浑浊的黑水向我四周铺展。\
	我低头看去，仿佛水面之下的我根本不存在。\
	可除去自己那如初生时般赤裸的倒影，望向别处总觉得不对。\
	一上一下，两只手相触，仿佛在招我靠近。\
	黑水迫不及待地吞下我，浸入水中的寒意渐渐化为一种奇异的慰藉。\
	如今回想起来，那些守着炉火的长夜倒像是一种罪过，仿佛我一直拒绝祂真正的怀抱。\
	你从前为什么没这么做？为什么不潜入深处？前方的深渊里什么也看不见。\
	原本就没多少光，可连那片灰色似乎也还在变暗。\
	水却越来越稠，像糖蜜一样。直到再也挤不进去。\
	你得游起来，甚至用手去刨，才能把自己拖向更深处。\
	你真潜了那么深吗？很难说水有没有变化，你甚至不确定它是否还在变暗。\
	黑暗中一点微光打破了单调。\
	更多光点亮了起来。像天上的星光，只是这回从下方照来。\
	尖锐嶙峋的造物如水晶之梦般展开。\
	你沉入它们之间，愈发看清了那壮丽的景象。\
	在这些淬炼过的星辰中，模糊的身影渐渐清晰。那是……你。\
	扭曲成种种模样。却总叫人失望。\
	只差一点就能躲过蜘蛛那一口。\
	在本已打磨精良的多佩尔石上留下一处凹痕。\
	还有那块实在吃不下的蛋糕后面，母亲永远不满的目光。\
	为何直到现在你才真心寻求祂？为何如此背弃深海之父？"
	possible_phrases = list(
		"introspection will save you",
		"look within, not outside",
		"perfection is a devil"
	)

/datum/vision_quest/tier_2/great_spire
	name = "巨塔"
	description = "它直指苍穹。"
	target_description = "未知"
	summary = "若能分得祂的一小片领域，我们都将受益。"
	vision_text = "一颗微小的种子。登多尔的信徒多希望自己的种子也有这般神奇。\
	它破土而出，靠的是塞壬般的歌声，根须却不曾舒展。\
	四海之水应声涌来，轻拍现实的门槛。\
	你满怀渴望，凝望那映不出倒影的水面。\
	生长戛然而止，陡然间就像它刺穿两界时一样猛烈。\
	然而随着漫长岁月流逝，塔心也在膨胀。\
	水晶的枝条宛如珊瑚。\
	暗色的芦苇爬满荒岩，仿佛正扎根于肥沃的花园。\
	只要时间足够，连一界中最离奇的造物也能渗入另一界。\
	闪烁的小星星。比诺克创造的任何星辰都近，身后拖着触须。\
	它们萌芽，漂浮，舒展成水母，像在水里一样游过空气。\
	黑冰向四周蔓延，长成巨大的实心冰柱。\
	从冰柱的倒影中，依稀可见梦境的本质。\
	熔化的墙壁，长满锯齿状花朵、碎片疾飞的辽阔平原。\
	数十年恍惚间成了数百年，尖塔缓慢的生长却从未停止。\
	黑冰与钙化的珊瑚一寸一寸啃噬着世界。\
	穴居的野兽爬向尖塔，鳞片软化成半透明的胶质皮肤。\
	一头牛头怪脱落了双角，空洞的眼窝里长满虹彩尖刺。\
	石笋向上盘旋，岩石本身也变得咸涩多孔。\
	几百年过去，洞窟一点点化作倒悬的海床。\
	种下这颗种子的是人类，还是深海之父本人？\
	遗迹成了一幅精美的立体画。我们在那里筑起宏伟的大教堂，吟唱深渊的圣歌。"
	possible_phrases = list(
		"nurture the seed",
		"wait for greatness",
		"the time is not yet right"
	)

/datum/vision_quest/tier_2/day_four_thunder
	name = "震耳欲聋的虚空"
	description = "闪电无声劈落，造成的伤害却真真切切。"
	target_description = "未知"
	summary = "图勒日的天空下，彻底的寂静足以致命。"
	vision_text = "风暴云无声地遮蔽阿斯特拉塔。祂看不见这场悲剧。\
	你张嘴尖叫，疼痛的喉咙却发不出一丝声音。\
	闪电击中高大的瞭望塔。没有雷声，只有石块无声地崩解。\
	人们双膝跪倒，在失去声音的世界里捂住流血的耳朵。\
	旁人奔去救助倒地的人，一个女人却在废墟下拼命敲打碎石。无人听见她的求救。\
	一个男人一心只顾逞英雄，连自己的妻子需要救助也忘了。\
	灾祸之中，一名修士安然冥想。\
	图勒日惩戒口出狂言的傲慢之人。"
	possible_phrases = list(
		"Thunder's Dae strikes without a sound",
		"On Thunder's Dae the mouth remains silent",
		"Thunder's Dae vows to silence",
		"Thunder's Dae punishes pride"
	)

/datum/vision_quest/tier_2/day_four_thunder/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 3)
		return FALSE
	if(!..())
		return FALSE
	return TRUE

/datum/vision_quest/tier_2/day_five_feast
	name = "黄金饥荒"
	description = "宴席上佳肴满桌，入口的每一口却都腐烂了。"
	target_description = "未知"
	summary = "弗蕾雅日，丰饶化为瘟疫。"
	vision_text = "烤野猪在火把下泛着油光，外皮香脆。\
	领主一刀切下，野猪的腰肋刚触到冰冷的金属便发出尖叫。\
	盛满陈年佳酿的高脚杯里涌出一股浓稠恶臭的呕吐物。\
	饥民聚集在门口，闻着无法下咽的烤肉香。幸运儿却在珍馐环绕中死去。\
	一只只空空如也的胃透出金光。目睹这一切的人握紧利器，指节发白。\
	既然得不到食物，那就拿走黄金。\
	弗蕾雅日让暴食者挨饿。"
	possible_phrases = list(
		"Feast's Dae denounces the greedy",
		"On Feast's Dae the rich shall starve",
		"Touch no grain on Feast's Dae"
	)

/datum/vision_quest/tier_2/day_five_feast/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 4)
		return FALSE
	if(!..())
		return FALSE
	var/mammonsonperson = get_mammons_in_atom(target)
	var/mammonsinbank = SStreasury.get_balance(target)
	var/totalvalue = mammonsonperson + mammonsinbank
	if(totalvalue <= 150)
		return FALSE
	return TRUE
