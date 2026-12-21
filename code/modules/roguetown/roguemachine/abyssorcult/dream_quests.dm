/datum/vision_quest/tier_1
	name = "虚空"
	description = "什么也没有。"
	required_tier = 1
	possible_rewards = list(
		/obj/item/dream_material/dream_spike = "沸腾尖刺",
		/obj/item/dream_material/parchment_raw = "幻化羊皮纸",
		/obj/item/dream_material/dream_ring = "流光指环"
	)
	possible_bonus_rewards = list(
		/obj/item/dream_material/dream_spike = "沸腾尖刺",
		/obj/item/dream_material/parchment_raw = "幻化羊皮纸",
		/obj/item/dream_material/dream_ring = "流光指环",
		/obj/item/dream_material/dream_seed = "梦境种子"
	)
	target_description = "未知"
	summary = "外面还有更宏大的存在。"
	vision_text = "醒来时，熟悉的感觉包围着我。\
	空气里的氨味，像颜料滴落般扭曲的墙壁。\
	深海之父的领域。这回出奇地安宁，见不到一点噩梦的影子。\
	只有那些再熟悉不过的景象。谷地镇……远处客满的旅店里人声鼎沸。\
	可有些不对劲。暗沉的夜空似乎在蠕动。\
	就像蛆虫钻进了皮下，这层表象掩盖着别的东西。\
	视野边缘的建筑逐渐萎缩、消退，天空却膨胀起来，边缘如水洼般泛起涟漪。\
	我与小镇融为一体了吗？不，我们只是在水洼边缘洇成了一片。\
	无边无际、浑然一色的液体旁，只有一滴稀释的颜料在打转。\
	水洼中央，一个逼近的阴影越扩越大。\
	硕大的尖牙一颗颗刺破水面。究竟什么生物才有这样的巨颚……\
	涟漪荡开，我们越漂越远，漂向无尽的黑暗深处。\
	忽然，一弯新月照亮了近旁的水面。诺克的目光。一切霎时隐没。"
	possible_phrases = list(
		"Ignorance is bliss",
		"We are but a speck",
		"Reality is greater than us",
		"The serpent lurks"
	)

/datum/vision_quest/tier_1/psydon_vision_bad
	name = "普赛顿的异象"
	description = "一名普赛顿信徒正处于阿比索尔的注视之下。你是先知，将代祂传话。"
	target_description = "正教徒"
	summary = "真实的异象照见了普赛顿信徒的信仰。"
	vision_text = "雾气散开，一名身着正教徒法衣的人出现在眼前，银制圣像闪闪发亮。\
	你看见此人向人群布道，眼神却泄露了心中的迟疑。这份信仰是筑在沙上的空壳。\
	上前与此人对质，看那裂纹浮现。\
	\n\n忽然间，你已身处地下深处。玛勒姆在岩石中凿出了一间教堂般的大厅。\
	一位身形庞大的老者静卧在巨大的带刺玫瑰丛中。荆棘割破血肉，划伤肌肤。\
	伤口渗出猩红。生命之酒注入饥渴的根须，将精华送往四方。\
	旧神再也站不起来了……可你非弄个明白不可。你用满是老茧的双手拨开荆棘，攀上一只巨掌。\
	这一路艰辛无比，仿佛过了数个钟头……又拖成了数日。双手抠住松弛的皮肤，仿佛攀着歪斜的梯子。\
	两肋如山，躯干绵延如沙漠。祂从前就这么大吗？是你看错了吗？太久了，什么都记不清了。\
	接着是双颚，张开如通往内克拉领域的大门。终点在望，连汗水都仿佛倒流回了皮肉里。\
	你以为会听到狂风呼啸，空腔里却一片死寂。苍白的帘幕遮住了本该洋溢祂荣光与慈爱的双眼。\
	普赛顿啊，你为何如此抛弃我们？"
	possible_phrases = list(
		"Psydon is dead",
		"The seas sing a somber dirge for him",
		"Psydon is dead, I saw it in a dream"
	)
	valid_roles = list("Orthodoxist","Inquisitor","Absolver")

/datum/vision_quest/tier_1/wounded_tennite
	name = "负伤的朝圣者"
	description = "一名虔诚的十神信徒跛足而行。阿比索尔的水会使伤口愈合。"
	target_description = "十神信徒"
	summary = "一只受伤的羔羊或许需要你的帮助。"
	vision_text = "雾气散开，露出一路血迹。猩红的血滴染上石面，宛如一串苦难的念珠。\
	你循着血迹来到源头。一名信奉十神的朝圣者瘫倒在风化得难以辨认的神龛旁。一条腿伤得很重，\
	皮肉被某种鱼钩般的爪子撕开。朝圣者紧握锈蚀的众神圣像，在急促的喘息间\
	低声祈祷。痛苦蒙住了双眼，那目光在雾中寻觅着救赎或死亡。\
	\n\n你走近时，异象变了。你站在无边的大海旁，无月的夜空下，海水漆黑而躁动。\
	海水翻涌，向两侧分开，露出一条崎岖的珊瑚小径，通往沉没的大教堂。堂内跪着一个身影。\
	是那名朝圣者，完好无伤，双手浸在波光粼粼的池水里。阿比索尔的声音自深处隆隆传来，\
	海浪拍岸，代替了言语。‘衡量信徒的虔诚，要看他们受伤之后\
	是否愿意重新站起来，而非身上有多少伤疤。’朝圣者站起身，大海\
	在身后合拢。\
	你眨了眨眼，又回到了雾中。朝圣者动了动，伤口仍在渗血。若无人出手相救，\
	这人便熬不过今夜。你会伸手将人拉出潮水，还是眼睁睁看着此人溺亡？"
	possible_phrases = list(
		"The faithful do not bleed upon corrupt soil",
		"Bury whom wounds or suffer their grief"
	)

/datum/vision_quest/tier_1/wounded_tennite/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(target.getBruteLoss() < 50)
		return FALSE
	if(!target.patron)
		return FALSE
	var/list/tennite_gods = ALL_DIVINE_PATRONS
	if(!(target.patron.type in tennite_gods))
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/royal_tick
	name = "可怕的疾病"
	description = "王室危在旦夕，自己却浑然不知。"
	target_description = "王室成员"
	summary = "水蛭蜱危及整个世界。"
	vision_text = "雾气散开，露出一幅微小的图景，一只蜱虫正缓缓爬行。\
	它小到肉眼无法看见，可你已经看清了真相。\
	我们伟大的费伦提亚王室，竟受到最渺小的敌人威胁。\
	在脚趾缝里，恶心的蜱虫正锲而不舍地试图吸干他们的灵辉。\
	威胁领地的竟是神造万物中最微小的一员，连北方的千军万马都比不上它。\
	这邪物怎么能藏得这么久？殿下病了，所有人都蒙在鼓里，除了你。\
	血统不纯？体液失衡？都错了，只是佩斯特拉一名最卑微的仆从误入歧途。"
	possible_phrases = list(
		"You must wash your left foot",
		"You must wash your right foot",
		"You must take a bath",
		"The realm requires you cleanse yourself",
		"A bath will save your lyfe"
	)
	valid_roles = list("Grand Duke","Grand Duchess","Prince", "Princess")

/datum/vision_quest/tier_1/abyssor_sleeping
	name = "深海之父"
	description = "祂自深海呼唤，你应声而来。"
	target_description = "阿比索尔信徒"
	summary = "美丽的沉睡者。"
	vision_text = "黑暗将我包围。\
	水面的光仿佛遥远的一点闪烁。\
	我来到祂面前，置身祂的领域。\
	翻腾的沙粒随着祂的神圣生灵游动而起伏。\
	植物亮起光芒，显出熟人的面孔，旧日相识已渐渐褪色。\
	可当我漂到上方瞻仰神明时，这些怪事与祂的身形相比都不值一提了。\
	一位须发斑白的老人，皱纹如头顶跃动的海浪，凝固在时光里。\
	祂翻了个身，头顶的海浪也随之响应……巨浪高高升起，远远盖过了城堡。\
	海上一块荒岩被吞没，崩碎，沉入深处。\
	阿比索尔又翻了个身，你的心猛地一沉。你认得那片海……费伦提亚……\
	他们全都会淹死。大海将吞没每一个灵魂。灵辉熄灭。\
	可信徒的光芒如灯塔之火般明亮，照亮了水域。\
	沉睡的神明停了下来，一只手调整了方向。祂小心翼翼地躺回原处。大海依旧平静。"
	possible_phrases = list(
		"The deepfather sees you",
		"We are chosen by Abyssor",
		"The waves will not harm us",
		"The waves spare us for now"
	)

/datum/vision_quest/tier_1/abyssor_sleeping/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(!target.patron || !istype(target.patron, /datum/patron/divine/abyssor))
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/dance_macabre
	name = "共舞"
	description = "弄臣张开双臂。"
	target_description = "弄臣"
	summary = "双腿一刻也不能停。"
	vision_text = "睡意淹没我的时候……\
	双手交缠，掌心贴着另一人的掌心。\
	我们跳了一整夜，又一整夜。\
	心跳如擂鼓，目光相接。所有人都看见了我们，我们也看见了他们。\
	镇上的长者来祝贺我们了。\
	哦，等等，宫廷法师也在。\
	连工匠行会长、宫廷总管，天哪，连公爵本人都来了！\
	谁也比不上我们，谁都跳不出这般优雅的舞步，这般……令人着迷的热情！\
	就连古老典籍记载的历史，也将只剩下我们。\
	只有我们在跳舞。让普赛多尼亚见识见识，让所有人看看舞该怎么跳。\
	阿比索尔啊，你可欢喜？"
	possible_phrases = list(
		"Take my hand and dance",
		"We are meant to be",
		"You and I, two peas in a pie",
		"Saigas wish they had our moves"
	)
	valid_roles = list("Jester")

/datum/vision_quest/tier_1/bottomless_maw
	name = "无底巨口"
	description = "一介凡人忘了自己在席间的位置。"
	summary = "别忘了，下方还有饥饿在等待。"
	vision_text = "雾气散开，露出一张被腐肉和金盘压得吱呀作响的餐桌。\
	你看见一个人狼吞虎咽，身体不断膨胀，食物眼看就要堵死喉咙。\
	忽然，你正凝望无尽深渊。底下只有某个庞然大物逼近的微光，你下沉得如此之快，肺里每一寸都灌满了水。\
	深渊底部，一张金色巨口张开，接住世界的残渣。每一片碎屑，每一个倒霉的傻瓜，连希望与梦想也不例外。\
	它永远填不满，却还想要更多。它永无止境地饥饿嘶喊，引来更多像你这样的生灵。\
	你的血肉已经腐烂，和你的灵辉一样恶臭。巨口毫不在乎。"
	possible_phrases = list(
		"you are hunger itself",
		"feast not so greedily",
		"you starve in a palace of plenty"
	)

/datum/vision_quest/tier_1/bottomless_maw/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(target.nutrition > 350)
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/wandering_doubter
	name = "信心不足"
	description = "一个灵魂正在寻找众神存在的证据。"
	target_description = "怀疑者"
	summary = "怀疑是万恶之源。"
	vision_text = "雾气散开，露出一片向四方无尽延伸的荒原。\
	一个赤脚的身影在荒原上徘徊，衣衫褴褛，目光扫过地平线，寻找一个始终不曾出现的征兆。\
	此人带着一本破书，纸页上写满了残缺褪色的圣歌。\
	为了寻求神明存在的证据，此人已经走了数日。不，是数年。\
	你走近，旅人停下脚步。‘我求过众神开口。’那声音颤抖着。\
	‘我献上了鲜血、泪水和灵辉。祂们却仍然沉默。究竟有人在那里吗？’\
	你竖起一根手指，示意旅人噤声。细沙从你指间流过。\
	‘这些沙粒出自玛勒姆之手。你睁大眼、竖起耳朵寻找神迹，却被自己的无知蒙蔽了耳目。’\
	黑暗中，怀疑者哭了。‘我一直在等一个征兆，’旅人说，‘可我真是个傻瓜。’\
	双眼再未闭上，双耳时刻倾听。旅人精神一振，再次听见了众神的歌声。"
	possible_phrases = list(
		"the work of the gods surrounds us",
		"doubt is the root of evil",
		"the ten shaped these lands"
	)

/datum/vision_quest/tier_1/wandering_doubter/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(target.get_skill_level(/datum/skill/magic/holy) > 0)
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/dull_blade
	name = "钝刃"
	description = "一名战士除了战斗，已忘了怎样做其他事。"
	target_description = "战士"
	summary = "再锋利的刀也需要鞘。"
	vision_text = "雾气散开，露出一间工坊。\
	墙上挂着工具。锤子、锯子、凿子，每一件都用得很旧，却保养得很好。\
	工作台前站着一个人。那人并非战士。那是……你。\
	你双手沾满锯末和刨花，正在雕刻一件精巧的小东西，一件与战斗毫无关系的东西。\
	一条小木鱼……\
	眨眼间，工坊不见了。取而代之的是尸横遍野的战场。\
	一名战士立在尸体之间，剑锋还在滴血。\
	看那步伐，那目光，你便知道这位战士从无败绩。\
	可那些胜利也沉甸甸地压在肩头。\
	战士低头看着自己粗糙、布满老茧……足以致命的双手。\
	这双手只认得武器的握柄。其他一切的触感都已忘却。\
	雾中传来你温和而带着笑意的声音。\
	‘你把锋芒磨得太利，自己也只剩一件兵器的用处了。\
	可再锋利的剑，永不休息也会变钝。告诉我，战士，你上一次亲手做出什么东西，是什么时候？\
	上一次种下一颗种子、烤出一条面包，或是雕刻一件简单的木制玩具，又是什么时候？’\
	战场崩塌，你与战士一同站在花园里。\
	一朵花在战士脚边绽放，花瓣柔软而脆弱。\
	战士伸手去碰它，指尖迟疑地颤抖着。‘我已经不知道该怎样温柔待物了。’\
	‘所以你才来到了这里。’你说，‘收起刀剑，想想怎么让生命生长吧。’"
	possible_phrases = list(
		"when have you last baked a loaf",
		"even the sharpest blade needs a sheath",
		"a true warrior creates",
		"flowers will wilt in your rough grip",
		"there is a world beyond battle",
		"when have you last planted a seed"
	)

/datum/vision_quest/tier_1/dull_blade/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE

	// All non-combat skills that represent hobbies/crafts/labor
	var/static/list/hobby_skills = list(
		/datum/skill/labor/farming,
		/datum/skill/labor/mining,
		/datum/skill/labor/fishing,
		/datum/skill/labor/butchering,
		/datum/skill/labor/lumberjacking,
		/datum/skill/craft/crafting,
		/datum/skill/craft/weaponsmithing,
		/datum/skill/craft/armorsmithing,
		/datum/skill/craft/blacksmithing,
		/datum/skill/craft/smelting,
		/datum/skill/craft/carpentry,
		/datum/skill/craft/masonry,
		/datum/skill/craft/engineering,
		/datum/skill/craft/engineering,
		/datum/skill/craft/cooking,
		/datum/skill/craft/sewing,
		/datum/skill/craft/tanning,
		/datum/skill/craft/ceramics,
		/datum/skill/craft/alchemy,
		/datum/skill/misc/music,
		/datum/skill/misc/hunting
	)
	for(var/skill_type in hobby_skills)
		if(target.get_skill_level(skill_type) > SKILL_LEVEL_APPRENTICE)
			return FALSE
	return TRUE

/datum/vision_quest/tier_1/weight_of_chains
	name = "锁链之重"
	description = "一名骑士背负着亲手锻造的锁链。"
	target_description = "忏悔者"
	summary = "赎罪是一副你必须学会背负的重担。"
	vision_text = "一名骑士跪在石圈中，肩上披着锁链。\
	每一环都是骑士亲手锻造的……材料取自那些未能保护的战友的盔甲。\
	每一声叮当都是提醒，每一分重量都是罪孽的化身。\
	骑士戴着锁链太久，锈蚀已将部分盔甲化成液体，与皮肤熔在一起。\
	骑士试图起身，锁链却将人压住。想要祈祷，嘴唇却被金属紧紧缠住。\
	‘这重担我背不了一辈子。’没有话语出口，你从那目光中读懂了一切。\
	风亲自作答。‘你不必背负一辈子。但你必须背负它，直到以苦修换得宽恕。’\
	锁链并未变轻。骑士的背却挺直了那么一点点。"
	possible_phrases = list(
		"you forged these chains yourself",
		"learn to carry your sins"
	)
	valid_roles = list("Templar", "Knight", "Sergeant", "Man at Arms", "Squire", "Mercenary", "Warden")

/datum/vision_quest/tier_1/orthodoxist_echo
	name = "普赛顿的异象"
	description = "一名普赛顿信徒正处于阿比索尔的注视之下。你是先知，将代祂传话。"
	target_description = "正教徒"
	summary = "真实的异象照见了普赛顿信徒的信仰。"
	vision_text = "雾气散开，一名正教徒正把耳朵紧贴空壳，倾听早已消逝的低语。\
	正教徒找寻着一个声音，无人回应，却仍拼命坚持。\
	上前与此人对质，让这双耳朵听见些东西，知道自己的倾听并非徒劳。\
	\n\n忽然，你站在空荡荡的深渊里。四壁逐渐亮起，泛着珍珠的光泽。就像贝壳的内侧。\
	中央还放着一只壳。寄居蟹的壳。里面没有甲壳动物，开口处却伸出了几根手指。\
	还有一个声音绵延不绝，几千年前说出的话，至今仍在壳壁间回响。\
	说话者早已远去，歌声却永远困在了深处。\
	你回来时，正教徒还在听。你指引此人爬进壳里，因为祂的声音穿不透无知的盔甲。\
	普赛顿啊，纵使喉咙早已沉寂，你的声音仍在。"
	possible_phrases = list(
		"The ocean holds His echo",
		"Psydon's song endures",
		"Listen to the shell, Psydon calls"
	)
	valid_roles = list("Orthodoxist","Inquisitor","Absolver")

/datum/vision_quest/tier_1/royal_stag
	name = "可怕的预兆"
	description = "阿斯特拉塔的贵族们危在旦夕，自己却浑然不知。"
	target_description = "有权势的人"
	summary = "登多尔的天使潜伏在林中。"
	vision_text = "雾气散开，鹿蹄踏出优美的节奏。\
	优雅，却令人不安。那庞然大物泛着雪花石膏般的光泽，你始终看不全它的身影。\
	它如此壮美，也如此难以捕捉。猎人追不上它，旁观者的目光也一样。\
	仿佛它能感觉到你正从远方注视它的步伐。\
	你身心游荡，回过神来，已舒舒服服地躺在床上。高塔悬在远离地面之处。\
	野兽鼻翼翕动，喷出粗重的鼻息，直到那令人难忘的目光出现在你的窗前。\
	你犯了罪，它来讨债了。\
	守在寝室外的人已遭屠戮，在一片猩红中被撕成碎片。\
	一颗头颅滚到床沿，充满指责的双眼直视你的灵魂。\
	都是你的错。还要有多少人因你的狂妄而死？"
	possible_phrases = list(
		"The white stag watches you sleep",
		"The white stag wishes for your demise",
		"The white stag will pursue you",
		"The white stag will end you",
		"The White Stag marks you guilty"
	)
	// Same as royal tick, but with some other influential roles as well.
	valid_roles = list("Grand Duke","Grand Duchess","Prince", "Princess", "Steward", "Councillor", "Merchant")

// add a bit of extra weight to this
/datum/vision_quest/tier_1/royal_stag/on_complete(datum/component/vision_quest_tracker/VCT)
	var/mob/living/carbon/human/target = VCT.target_ref?.resolve()
	if(!target)
		return
	target.RegisterSignal(target, COMSIG_LIVING_STATUS_SLEEP, GLOBAL_PROC_REF(stag_watches), TRUE)

/proc/stag_watches(mob/living/carbon/human/sleeper, amount, updating, ignore_canstun)
	if(!sleeper)
		return
	sleeper.UnregisterSignal(sleeper, COMSIG_LIVING_STATUS_SLEEP)
	var/list/candidates = oview(3, get_turf(sleeper))
	var/list/candidate_turfs = list()
	for(var/turf/open/candidate in candidates)
		candidate_turfs += candidate
	new /mob/living/carbon/human/species/wildshape/white_stag/vision_quest(pick(candidate_turfs))

/mob/living/carbon/human/species/wildshape/white_stag/vision_quest
	ai_controller = null

/datum/vision_quest/tier_1/seven_daes_of_wrath
	name = "七日清算"
	description = "一周的怪兆笼罩着阿斯特拉塔的光芒，却只有一天会带来真正的灾祸。"
	possible_bonus_rewards = list(
		/obj/item/dream_material/dream_spike = "沸腾尖刺",
		/obj/item/dream_material/parchment_raw = "幻化羊皮纸",
		/obj/item/dream_material/dream_ring = "流光指环",
		/obj/item/dream_material/dream_seed = "梦境种子",
		/obj/effect/spawner/lootdrop/roguetown/dream_material/geyser = "随机涌泉种子"
	)
	target_description = "不幸之人"
	summary = "异象中，王国迎来了七个怪异的日子。"
	vision_text = "十神的伟大造物运转失序，接连铺开七个怪异的黎明。\
	月曜日，潮汐倒转，银色盐水漫过干燥的石面。\
	蒂尔日，铁链化作软铅，铁锁自行滑开。\
	婚礼日，每一道影子都一分为二，嘲弄着上方独行的人。\
	图勒日，闪电在死寂中劈落，将瞭望塔化为尘埃。\
	弗蕾雅日，新鲜面包一碰到活人的嘴唇便会腐烂。\
	萨图恩日，盲鱼浮上王宫喷泉的水面，张嘴喘气。\
	日曜日，太阳定在正午，灼烧说谎的人。\
	六个黎明不过是奇闻，唯有一个会带来真正的悲痛。"
	possible_phrases = list(
		"Moon's Dae was and shall be an ill dae",
		"Truce's Dae was and shall be an ill dae",
		"Wedding's Dae was and shall be an ill dae",
		"Thunder's Dae was and shall be an ill dae",
		"Feast's Dae was and shall be an ill dae",
		"Psydon's Dae was and shall be an ill dae",
		"Sun's Dae was and shall be an ill dae"
	)

/datum/vision_quest/tier_1/seven_daes_of_wrath/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	if(!..())
		return FALSE
	if(target.STALUC > 12)
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/day_one_moon
	name = "虚假的倒影"
	description = "世间的镜子流下银泪，拒绝映照生者的面孔。"
	target_description = "未知"
	summary = "月曜日的潮汐之下，倒影与现实分离。"
	vision_text = "泉水化作水银，光滑如镜。\
	你俯身凑近，回望你的却是张陌生的脸，一具双眼盛满水银的空壳。\
	你退开时，倒影仍被困在镜框里，双手抵着镜面。\
	远方潮水高涨，异乎寻常的巨浪淹没了陆地。\
	这片土地上每一面镜子都在哀号，哭声困在玻璃后面。\
	就连海浪也变成了银色，一张张熟悉的面孔嵌在海里。\
	再小的水洼中都能看见手指拼命想钻出来，从下方扭曲了原本平静的水面。\
	月曜日带来一道窃取你容貌的影子。"
	possible_phrases = list(
		"Moon's Dae brings a drowned face, avoid the water",
		"On Moon's Dae your reflection rots, avoid that which mirrors",
		"You shant be yourself on Moon's Dae, avoid yourself"
	)

// Can't be past moon's dae
/datum/vision_quest/tier_1/day_one_moon/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 1)
		return FALSE
	if(!..())
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/day_two_truce
	name = "松脱的束缚"
	description = "要塞的锁链磨成尘埃，签过字的条约渗出鲜血，浸透羊皮纸。"
	target_description = "未知"
	summary = "蒂尔日破晓时，再无牢固的束缚与锁具。"
	vision_text = "地牢中沉重的铁镣滑落散开，仿佛锁链正在熔化。\
	金库大门悄然敞开，门闩崩解成细碎的红锈。\
	最高议事厅中，条约上的封蜡化作液体，散发出骨髓烧焦的气味。\
	船帆的绳结散成细长的黑虫，朝大海蠕动。\
	佣兵摆脱了雇主的约束，连束缚他们行为的那点道德也被吞噬殆尽。\
	鳏夫跪倒在地，溃烂的血在双手上爬动，其余皮肤苍白如羊皮纸。\
	背叛与疏忽在人群中蔓延，就像大鼠携带的疾病。\
	蒂尔日让每一个承诺都沦为空话。"
	possible_phrases = list(
		"Truce's Dae snaps every chain",
		"On Truce's Dae no secret stays bound",
		"Truce's Dae rejects promise",
		"Trust no oath made on Truce's Dae"
	)

/datum/vision_quest/tier_1/day_two_truce/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 2)
		return FALSE
	if(!..())
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/day_three_wedding
	name = "重叠的影子"
	description = "仪式触及的一切都生出了孪生之物，嘲弄着神圣的结合。"
	target_description = "未知"
	summary = "婚礼日，祭坛上的一切都离奇地成倍滋生。"
	vision_text = "钟声回响两次，第二声在牙齿间震颤，如同刮擦骨头。\
	被掏空的新娘迈步向前，第二道影子却走在她身后三步之处，脚下没有牵连。它自由了。\
	盛着烈酒的圣杯裂成两半，洒出的酒液像血一样凝固。\
	阿斯特拉塔与诺克一同低悬在小教堂的尖顶上，让四周陷入黑暗。两双盲眼俯视会众。\
	人群在笑。笑声里没有喜庆，只有阴影的手指高举匕首所预示的无尽悲剧，而他们无力阻止。\
	一名牧师不愿主持完这场注定不幸的婚礼，掐住他脖子的手却不肯松开。\
	婚礼日带来虚假的幸福。"
	possible_phrases = list(
		"Wedding's Dae spawns a second shadow",
		"On Wedding's Dae two gods will bicker",
		"Wedding's Dae brings false happiness",
		"Wedding's Dae unravels the union between lovers",
		"Wedding's Dae hollows the soul"
	)

// Since this is starting day three, let's start taking a spare day to decrease the chance the day is about to pass.
/datum/vision_quest/tier_1/day_three_wedding/is_valid_target(mob/living/carbon/human/target, mob/living/carbon/human/seeker)
	var/current_day = get_current_day_of_week()
	if(current_day > 2)
		return FALSE
	if(!..())
		return FALSE
	return TRUE

/datum/vision_quest/tier_1/fish_transformation
	name = "纵身一跃"
	description = "一个灵魂站在悬崖边。"
	target_description = "犹豫不决的人"
	summary = "最大的冒险带来真正的解脱。"
	vision_text = "你站在悬崖上，凝望下方拍岸的海浪。身后是你所熟悉的一切。你的家园，你的亲人，你熟悉的世界。如今全都被灼热吞没。起初也许还能忍受。空气并非一直干燥得令人难以忍受，阿斯特拉塔的光芒也曾温柔，如今却只剩灼烫。你的皮肉上遍布烧伤，那是你试图在一片越来越不适合自己的土地上坚持下去的痕迹。可暑热愈演愈烈，下方传来低语，呼唤着你。你脚下一绊，仿佛坠落了整整一世，才落入海浪温柔的怀抱。霎时间，你如释重负。强有力的鱼鳍推着你优雅地游向远方，鳞片顺滑地掠过水流。有生以来头一回，你感到了安宁。"
	possible_phrases = list(
		"let go of the past",
		"change will save you",
		"the abyss changes, but flame consumes"
	)
