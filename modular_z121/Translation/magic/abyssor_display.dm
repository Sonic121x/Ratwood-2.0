/proc/get_abyssal_ritual_display_name(ritual_name)
	var/static/list/labels = list(
		"Generic Ritual" = "普通仪式",
		"Cultivate Dream Seed" = "培育梦境种子",
		"Transmute Seed of Fortune" = "转化幸运之种",
		"Transmute Seed of Perception" = "转化感知之种",
		"Transmute Seed of Stealth" = "转化潜行之种",
		"Transmute Seed of Strength" = "转化力量之种",
		"Transmute Seed of Speed" = "转化速度之种",
		"Transmute Seed of Healing Geyser" = "转化疗愈涌泉之种",
		"Transmute Seed of Invigorating Geyser" = "转化振奋涌泉之种",
		"Transmute Seed of Spiked Geyser" = "转化尖刺涌泉之种",
		"Imagine Parchment" = "幻化羊皮纸",
		"Imagine Silvery Parchment" = "幻化水银羊皮纸",
		"Imagine Silvery Parchment (dream materials)" = "幻化水银羊皮纸（梦境材料）",
		"Imagine Golden Parchment" = "幻化金箔羊皮纸",
		"Imagine Dreamy Parchment" = "幻化西尔维里克羊皮纸",
		"Paint robes (Sea Pattern)" = "绘制长袍（海潮纹）",
		"Paint robes (Rain Pattern)" = "绘制长袍（雨幕纹）",
		"Commune Umbral Gift" = "共领幽影之赐",
		"Abyssal Inundation" = "深渊洪潮",
		"Create Dream Knife" = "制作梦绘小刀",
		"Create Sacred Paintbrush (Offense)" = "制作神圣画笔（攻击）",
		"Create Sacred Paintbrush (Healing)" = "制作神圣画笔（疗愈）",
		"Create Abyssal Tongue Scrolls" = "制作深渊语卷轴",
		"Imagine Painted Bait" = "幻化彩绘鱼饵",
		"Oneiric Sanctuary" = "梦境庇护所",
		"Imbue Abyssal Talisman" = "灌注深渊护符",
		"Dream Ripples" = "梦中涟漪"
	)
	return labels[ritual_name] || ritual_name

// 异象保留原文作为传话凭据。提示与发言判定共用此表，未收录的异象仍可按原文完成。
/proc/get_vision_phrase_display(phrase)
	var/static/list/labels = list(
		"Ignorance is bliss" = "无知是福",
		"We are but a speck" = "我们不过是一粒微尘",
		"Reality is greater than us" = "真实的世界远比我们宏大",
		"The serpent lurks" = "巨蛇潜伏着",
		"Psydon is dead" = "普赛顿已死",
		"The seas sing a somber dirge for him" = "大海为祂唱起悲凉的挽歌",
		"Psydon is dead, I saw it in a dream" = "普赛顿已死，我在梦中亲眼看到了",
		"The faithful do not bleed upon corrupt soil" = "信徒不在腐坏的土地上流血",
		"Bury whom wounds or suffer their grief" = "埋葬伤人者，否则就得承受他们的悲痛",
		"You must wash your left foot" = "你必须洗净左脚",
		"You must wash your right foot" = "你必须洗净右脚",
		"You must take a bath" = "你必须洗个澡",
		"The realm requires you cleanse yourself" = "为了领地，你必须洗净自身",
		"A bath will save your lyfe" = "洗个澡能救你的命",
		"The deepfather sees you" = "深海之父看得见你",
		"We are chosen by Abyssor" = "我们是阿比索尔选中之人",
		"The waves will not harm us" = "海浪不会伤害我们",
		"The waves spare us for now" = "海浪暂且饶过了我们",
		"Take my hand and dance" = "牵起我的手，跳支舞吧",
		"We are meant to be" = "我们是天生一对",
		"You and I, two peas in a pie" = "你我就像一张馅饼里的两颗豌豆",
		"Saigas wish they had our moves" = "赛加羚羊也羡慕我们的舞步",
		"you are hunger itself" = "你就是饥饿本身",
		"feast not so greedily" = "别再如此贪食",
		"you starve in a palace of plenty" = "你在丰饶的宫殿里挨饿",
		"the work of the gods surrounds us" = "众神的造物就在我们身边",
		"doubt is the root of evil" = "怀疑是万恶之源",
		"the ten shaped these lands" = "十神塑造了这片土地",
		"when have you last baked a loaf" = "你上次烤面包是什么时候",
		"even the sharpest blade needs a sheath" = "再锋利的刀也需要鞘",
		"a true warrior creates" = "真正的战士懂得创造",
		"flowers will wilt in your rough grip" = "花朵会在你粗暴的紧握下枯萎",
		"there is a world beyond battle" = "战场之外还有一整个世界",
		"when have you last planted a seed" = "你上次种下一颗种子是什么时候",
		"you forged these chains yourself" = "这些锁链是你亲手锻造的",
		"learn to carry your sins" = "学会背负你的罪孽",
		"The ocean holds His echo" = "大海留住了祂的回声",
		"Psydon's song endures" = "普赛顿的歌声永不消逝",
		"Listen to the shell, Psydon calls" = "听听贝壳，普赛顿正在呼唤",
		"The white stag watches you sleep" = "白鹿注视着熟睡的你",
		"The white stag wishes for your demise" = "白鹿渴望你死去",
		"The white stag will pursue you" = "白鹿将追逐你",
		"The white stag will end you" = "白鹿将取你性命",
		"The White Stag marks you guilty" = "白鹿判你有罪",
		"Moon's Dae was and shall be an ill dae" = "月曜日从前是凶日，今后也将如此",
		"Truce's Dae was and shall be an ill dae" = "蒂尔日从前是凶日，今后也将如此",
		"Wedding's Dae was and shall be an ill dae" = "婚礼日从前是凶日，今后也将如此",
		"Thunder's Dae was and shall be an ill dae" = "图勒日从前是凶日，今后也将如此",
		"Feast's Dae was and shall be an ill dae" = "弗蕾雅日从前是凶日，今后也将如此",
		"Psydon's Dae was and shall be an ill dae" = "萨图恩日从前是凶日，今后也将如此",
		"Sun's Dae was and shall be an ill dae" = "日曜日从前是凶日，今后也将如此",
		"Moon's Dae brings a drowned face, avoid the water" = "月曜日将带来溺亡者的面孔，远离水边",
		"On Moon's Dae your reflection rots, avoid that which mirrors" = "月曜日你的倒影将会腐烂，远离能映出你的东西",
		"You shant be yourself on Moon's Dae, avoid yourself" = "月曜日的你已不再是你，避开你自己",
		"Truce's Dae snaps every chain" = "蒂尔日将扯断所有锁链",
		"On Truce's Dae no secret stays bound" = "蒂尔日没有秘密守得住",
		"Truce's Dae rejects promise" = "蒂尔日容不下承诺",
		"Trust no oath made on Truce's Dae" = "别相信蒂尔日立下的誓言",
		"Wedding's Dae spawns a second shadow" = "婚礼日将生出第二道影子",
		"On Wedding's Dae two gods will bicker" = "婚礼日两位神明将起争执",
		"Wedding's Dae brings false happiness" = "婚礼日带来虚假的幸福",
		"Wedding's Dae unravels the union between lovers" = "婚礼日将拆散相爱的两人",
		"Wedding's Dae hollows the soul" = "婚礼日将掏空灵魂",
		"let go of the past" = "放下过去",
		"change will save you" = "改变将拯救你",
		"the abyss changes, but flame consumes" = "深渊带来变化，烈焰吞噬一切",
		"do not dream too deep" = "别陷入梦境太深",
		"seek not forbidden knowledge" = "莫要探求禁忌的知识",
		"do not wander the mind" = "莫在心灵深处游荡",
		"The siren wears a borrowed face" = "塞壬戴着借来的面孔",
		"Not all songs come from the deepfather" = "并非所有歌声都来自深海之父",
		"Beware the voice that knows too much" = "当心那个知道得太多的声音",
		"A fiend wears His voice" = "有邪魔冒用了祂的声音",
		"Psydon is alive" = "普赛顿还活着",
		"Dendor cares for Him" = "登多尔照料着祂",
		"Psydon stirs" = "普赛顿正在苏醒",
		"we gave them the city" = "是我们把那座城给了他们",
		"shal'ghur trades" = "沙尔古尔仍在交易",
		"the damned of shal'ghur endure" = "沙尔古尔受诅咒的人仍在苦撑",
		"we abandoned them" = "我们抛弃了他们",
		"greed will be your downfall" = "贪婪将毁了你",
		"shed your rings before it is too late" = "趁还来得及，摘下你的戒指",
		"fool's gold" = "愚人金",
		"introspection will save you" = "自省将拯救你",
		"look within, not outside" = "向内审视，莫向外求",
		"perfection is a devil" = "完美是个魔鬼",
		"nurture the seed" = "悉心培育种子",
		"wait for greatness" = "静候伟大降临",
		"the time is not yet right" = "时机尚未成熟",
		"Thunder's Dae strikes without a sound" = "图勒日的雷霆无声降临",
		"On Thunder's Dae the mouth remains silent" = "图勒日众口无声",
		"Thunder's Dae vows to silence" = "图勒日立下缄默之誓",
		"Thunder's Dae punishes pride" = "图勒日惩戒傲慢",
		"Feast's Dae denounces the greedy" = "弗蕾雅日谴责贪婪之人",
		"On Feast's Dae the rich shall starve" = "弗蕾雅日富人将挨饿",
		"Touch no grain on Feast's Dae" = "弗蕾雅日莫碰一粒谷物",
		"do not believe whispers of salvation" = "别相信许诺救赎的低语",
		"dreamfiends eat more than dreams" = "梦魇魔吞食的远不止梦境",
		"they are not all simple beasts" = "它们并非全是寻常野兽",
		"naledi speaks of daemons, the dream speaks of fiends" = "纳莱迪讲述恶魔，梦境诉说邪魔",
		"The deepfather is ill" = "深海之父病了",
		"Abyssor requires your faith" = "阿比索尔需要你的信仰",
		"Some tumors are pure" = "有些肿瘤是纯净的",
		"His sleep is pained" = "祂在睡梦中备受折磨",
		"angels held by his hand" = "天使尽在祂掌中",
		"the deepfather shelters his children" = "深海之父庇护祂的孩子",
		"leviathans desire to invade the land" = "利维坦渴望入侵陆地",
		"the depths are not our domain" = "深海并非我们的领地",
		"sing a prayer for those lost to the waves" = "为葬身海浪的人唱一曲祷歌",
		"ships do not tame the seas" = "船只驯服不了大海",
		"faith gives us purpose" = "信仰赋予我们使命",
		"the waves will embrace you" = "海浪将拥抱你",
		"seek meaning in the salt" = "去盐中寻找意义",
		"Psydon's Dae shall reveal old secrets" = "萨图恩日将揭开古老的秘密",
		"On Psydon's Dae hidden truths of the past must be spoken" = "萨图恩日必须说出往昔隐藏的真相",
		"On Psydon's Dae, the guilty shall confess" = "萨图恩日有罪之人将会招认",
		"Drink no water on Psydon's Dae" = "萨图恩日切莫饮水",
		"Sun's Dae shall burn away the rot" = "日曜日将焚尽腐朽",
		"On Sun's Dae the old iron is forged anew" = "日曜日旧铁将重新锻造",
		"On Sun's Dae, the weak shall wither in the blaze" = "日曜日弱者将在烈焰中枯萎",
		"The zenith sun shall spare only the tempered" = "当空烈日只会放过历经淬炼之人"
	)
	return labels[phrase] || phrase

// 晶柱保存的是状态类型，名称与玩家身上的状态提示共用同一来源。
/proc/get_pylon_infusion_display_name(datum/status_effect/infusion/payload)
	if(payload == /datum/status_effect/infusion)
		return "晶柱灌注"
	var/atom/movable/screen/alert/status_effect/indicator = initial(payload.alert_type)
	if(ispath(indicator, /atom/movable/screen/alert/status_effect) && indicator != /atom/movable/screen/alert/status_effect)
		return initial(indicator.name) || initial(payload.id)
	return initial(payload.id)

/proc/abyssor_discipline_display(key)
	var/static/list/names = list("alchemy" = "炼金", "diligence" = "勤工", "eloquence" = "雄辩", "Abyssor's bounty" = "阿比索尔的馈赠", "Dendor's toil" = "登多尔的耕耘")
	return names[key] || key

/proc/abyssor_blessing_label(list/options, label)
	var/base = label
	var/index = 1
	while(label in options)
		label = "[base]（[++index]）"
	return label

/proc/abyssor_fragment_choice(mob/user, list/options)
	var/list/labels = list()
	var/keep = "保留当前碎片"
	for(var/key in options)
		var/display = key == "Keep current fragment." ? keep : key
		labels[abyssor_blessing_label(labels, display)] = key
	var/choice = tgui_input_list(user, "哪个梦境吸引着你？", "探入深海", labels, keep, 30 SECONDS)
	return choice ? labels[choice] : null

/proc/abyssor_confirm(mob/user, message, title)
	var/answer = alert(user, message, title, "是", "否")
	return answer == "是" ? "Yes" : "No"
