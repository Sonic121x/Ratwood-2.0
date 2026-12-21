GLOBAL_LIST_EMPTY(dream_fragments) // list of paths, autopopulated at roundstart. will be picked from at random when a valid abyssorite sleeps.
GLOBAL_DATUM_INIT(dream_omens_handler, /datum/dream_omens_handler, new)
#define DREAM_BUFF_DURATION 15 MINUTES // not too short, but they're not very big buffs either
#define DEATH_OMEN_EXPIRY 20 MINUTES // no sense in telling you about someone that's already long recovered

/// simple singleton that stores a bunch of data for use in dream fragment template-filling
/datum/dream_omens_handler
	// death omen: keeps track of who died last, but doesn't give very accurate info
	var/last_death_species
	var/area/last_death_area
	var/last_death_time
	// drowning omen: much more rare than death omens, so you get a better description
	var/last_drown_desc
	var/area/last_drown_area
	var/datum/status_effect/effect

/datum/dream_omens_handler/proc/handle_death(mob/living/carbon/human/unfortunate_soul)
	last_death_time = world.time
	last_death_species = get_species_display_name(unfortunate_soul.dna?.species?.name)
	last_death_area = get_area(unfortunate_soul)

/datum/dream_omens_handler/proc/handle_drown(mob/living/carbon/human/unfortunate_soul)
	var/list/mob_descriptors = unfortunate_soul.get_mob_descriptors()
	var/trait_desc = "[capitalize(build_coalesce_description_nofluff(mob_descriptors, unfortunate_soul, list(MOB_DESCRIPTOR_SLOT_TRAIT), "%DESC1%"))]"
	var/stature_desc = "[capitalize(build_coalesce_description_nofluff(mob_descriptors, unfortunate_soul, list(MOB_DESCRIPTOR_SLOT_STATURE), "%DESC1%"))]"
	last_drown_desc = "[trait_desc] [stature_desc]" // you don't get a name, even if they're unmasked
	last_drown_area = get_area(unfortunate_soul)

/datum/status_effect/buff/dream_fragment
	id = "dream_fragment"
	alert_type = /atom/movable/screen/alert/status_effect/buff/dream_fragment
	duration = DREAM_BUFF_DURATION

/datum/status_effect/buff/dream_fragment/on_creation(mob/living/new_owner, list/stats_affected)
	effectedstats = stats_affected
	. = ..()

/atom/movable/screen/alert/status_effect/buff/dream_fragment
	name = "梦境指引"
	desc = "一线微光穿透梦境，照亮了你的前路。"
	icon_state = "buff"

/// component for abyssor dream fragments. each mob can only ever have one of these,
/datum/component/dream_fragment
	abstract_type = /datum/component/dream_fragment
	dupe_mode = COMPONENT_DUPE_HIGHLANDER			// applying a new fragment will remove the old
	can_transfer = TRUE								// this is how we handle the buffing
	var/active = FALSE								// this is set to true when an abyssorite bestows the component to someone else (transfers it); they don't get the buffs themselves just for dreaming it up
	var/dream_text									// this is generated in-round, as it depends on
	var/dream_blurb	= "神祇失手之梦"	// a short description of what the dream is about. should be reasonably esoteric for example a dream that gives a speed buff might be called "a dream of pursuit" and depict you fleeing a pale wolf or something

/// called when the fragment is picked by the dreamer to be their one-per-night. many dreams will just have static text here, but others might contain dynamic info such as a portent of doom telling you the area of the most recent death
/datum/component/dream_fragment/proc/generate_dream_text()
	return "你瞥见一位强大的存在坐在暗室中。对方碰了碰一台奇怪的装置，你顿觉不妙。你确信对方犯了个滔天大错，而你应该去‘向开发者报告此事’，尽管你压根不懂这句话的意思。" // this is not a typo

/datum/component/dream_fragment/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	dream_text = generate_dream_text()
	to_chat(parent, span_purple(dream_text))

/// transfer handler: apply buffs here, instead of on creation, as we CREATE the component on the abyssorite but TRANSFER it to the recipient
/datum/component/dream_fragment/PostTransfer()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/debuff/mishap_blindness/abyssor) // instead of putting you to sleep we just blind you for a bit so it's less jarring/abusable (not that it's rly that abusable in the first place)
	to_chat(parent, span_purple(dream_text))
	apply_buff()
	QDEL_IN(src, DREAM_BUFF_DURATION) // only start the timer once the buff is actually applied

/atom/movable/screen/alert/status_effect/waking_dream
	name = "醒梦"
	desc = "一阵倦意袭来，一个梦境在我脑海中闪过……！"
	icon_state = "sleepy"

/datum/status_effect/debuff/mishap_blindness/abyssor
	id = "dream_blindness"
	duration = 3 SECONDS // it's just for aura
	alert_type = /atom/movable/screen/alert/status_effect/waking_dream

/datum/component/dream_fragment/Destroy(force, silent)
	STOP_PROCESSING(SSobj, src)
	to_chat(parent, span_warning("梦境的指引渐渐消散……"))
	remove_buff()
	return ..()

/datum/component/dream_fragment/proc/apply_buff()
	return

/datum/component/dream_fragment/proc/remove_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.remove_status_effect(/datum/status_effect/buff/dream_fragment)

// actual dream fragment definitions start here
/datum/component/dream_fragment/spd
	dream_blurb = "追逐之梦"

// good example of how the dream text works. if there's a relevant omen available (in this case, a recent death), a dreamer can pick up on it and get some vague information. if not, they'll get a generic dream, and can still give the buff out
/datum/component/dream_fragment/spd/generate_dream_text()
	if(GLOB.dream_omens_handler.last_death_time && (world.time < (GLOB.dream_omens_handler.last_death_time + DEATH_OMEN_EXPIRY)))
		return "你拼命奔过[GLOB.dream_omens_handler.last_death_area?.deathsight_message || "一片笼罩在浓雾中的无边平原"]。这身体用起来很陌生，你绊倒了。最后映入眼帘的是一副陌生的躯体，属于一名[GLOB.dream_omens_handler.last_death_species || "看不清面貌的生灵"]，随后苍白的狼一口咬住了你的喉咙。醒来时，灼人的恐惧仍历历在目，你只想拔腿逃命……" // 自定义修改：命中死亡预兆时直接返回，防止通用梦境覆盖预兆。
	return "你在陌生的林间狂奔，一头可怖的野兽紧追不舍。你脚下生风，跃过倒木，轻巧地扎进河里。水流将你送往远方，野兽再也追不上了……"

// the buffs aren't incredibly impactful, but they ARE nice to have
/datum/component/dream_fragment/spd/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_SPD = 1))

/datum/component/dream_fragment/per
	dream_blurb = "破败之梦"

// various things to "look" out for - hence the per boost. the realm's going bankrupt soon, or there are antags, or 'stuff is just going to go poorly in general be careful'
/datum/component/dream_fragment/per/generate_dream_text()
	if(SStreasury.discretionary_fund.balance < (SStreasury.get_expected_wage_outlay() * 2)) // abyssor can predict the stock market, because it's funny. this takes priority over 'the antag' because i say so
		return "你飞过费伦提亚的都城，满街的人都在哭泣。‘玛勒姆抛弃了我们，’他们哭喊道，‘辛劳再无回报，国库也见底了。’醒来后，你更善于把握良机了……"
	if(length(SSmapping.retainer.dreamwalkers)) // these uniquely get a special message as they're also connected to the Dream
		return "你目睹了一幕奇景。费伦提亚和其中熙攘的生灵，竟都沉在无光的深渊里。屋舍与居民如幻影般闪烁，一切都没入梦境。你怀着不祥的预感醒来……"
	var/major_antags = (SSmapping.retainer.vampire_lord || length(SSmapping.retainer.bandits) || length(SSmapping.retainer.werewolves) || length(SSmapping.retainer.liches))
	var/plural = (isnum(major_antags) && major_antags > 1)
	if(major_antags) // note that this doesn't tell you the type, or who they are. never said the omens would be USEFUL information!
		return "你眼前一片惨景，鲜血浸透了满城街道。[plural ? "一群模糊的人影" : "一道朦胧的身影"]踏着市民的尸身，引来滔天血潮。你怀着不祥的预感醒来……"
	return "无数画面掠过脑海。农夫清早下田，庄稼已被蝗虫啃光……战士躲过一击，却被石头绊倒……铁匠一锤落空，砸碎了自己的膝盖……你醒来时心生戒备。" // default

/datum/component/dream_fragment/per/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_PER = 1))

/datum/component/dream_fragment/swimming
	dream_blurb = "深海猎食之梦"

/datum/component/dream_fragment/swimming/generate_dream_text()
	if(GLOB.dream_omens_handler.last_drown_desc)
		return "你在[GLOB.dream_omens_handler.last_drown_area?.deathsight_message || "一座海底城市"]附近被拖下水，拼命挣扎着想浮上去换气。一条巨鳗绕着你游动，卷起的漩涡把你拖向更深处。你拼尽全力，眼看就要挣脱，它却追了上来。你从它眼中看到了自己的倒影——不，那是一个[GLOB.dream_omens_handler.last_drown_desc]的身影。你猛然惊醒。" // 自定义修改：命中溺水预兆时直接返回，保留地点和体貌提示。
	return "你被拖入水下，拼命挣扎着想浮上去换气。一条巨鳗绕着你游动，卷起的漩涡把你拖向更深处。你奋力游动，幸好攀上了一股水流，险险脱身……"

/datum/status_effect/buff/dream_fragment/swim
	alert_type = /atom/movable/screen/alert/status_effect/buff/dream_fragment/swim

/atom/movable/screen/alert/status_effect/buff/dream_fragment/swim
	name = "梦境指引"
	desc = "一线微光穿透梦境，照亮了你的前路。水流在你面前分开。"
	icon_state = "buff"

/datum/component/dream_fragment/swimming/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment/swim, list())
	ADD_TRAIT(parent, TRAIT_ABYSSOR_SWIM, TRAIT_MIRACLE)

/datum/component/dream_fragment/swimming/remove_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.remove_status_effect(/datum/status_effect/buff/dream_fragment/swim)
	REMOVE_TRAIT(parent, TRAIT_ABYSSOR_SWIM, TRAIT_MIRACLE)

/datum/component/dream_fragment/lck
	dream_blurb = "神祇干预之梦"

// a glimpse at the workings of the gods brings fortune. this one's a long one because we basically have to check one by one for the god intervention events. this gets run very rarely though at least
/datum/component/dream_fragment/lck/generate_dream_text()
	var/god_intervention_text = ""
	if(has_world_trait(/datum/world_trait/dendor_fertility))
		god_intervention_text = "你梦见一片生机盎然的森林。登多尔降下祝福，枝叶越发青翠……"

	else if(has_world_trait(/datum/world_trait/dendor_drought))
		god_intervention_text = "你梦见一片生机盎然的森林。登多尔降下诅咒，枝叶尽数枯萎……"

	else if(has_world_trait(/datum/world_trait/pestra_mercy))
		god_intervention_text = "你梦见一间挤满死者的医馆。佩斯特拉降下祝福，暂且收手，为医师们多争取了一点时间……"

	else if(has_world_trait(/datum/world_trait/necra_requiem))
		god_intervention_text = "你梦见一片战场，尸骨未寒的死者遍地皆是。内克拉降下祝福，许久过去，倒下的人无一再度起身……"

	else if(has_world_trait(/datum/world_trait/zizo_defilement))
		god_intervention_text = "你梦见教堂的医馆，信徒们正在圣地上照料死者。齐佐的力量降临，一声尖叫响起，死者一个接一个地站了起来……"

	else if(has_world_trait(/datum/world_trait/zizo_pet_cementery))
		god_intervention_text = "你梦见一队猎人刚刚放倒一头巨兽。他们正要把猎物拖走分割，齐佐的力量骤然涌现，巨兽起身将他们尽数杀死……"

	else if(has_world_trait(/datum/world_trait/abyssor_rage))
		god_intervention_text = "你梦见自己裹在一颗气泡里，在大漩涡中得以暂时安身。阿比索尔的目光一转，巨浪拍下，吞没了岸边的许多人……"

	else if(has_world_trait(/datum/world_trait/malum_diligence))
		god_intervention_text = "你梦见地底深处的一座矿井。玛勒姆的祝福闪耀着光芒，引你找到一条珍贵的矿脉……"

	else if(has_world_trait(/datum/world_trait/baotha_revelry))
		god_intervention_text = "你梦见一间酒馆，疲惫的人们挤在里面，盼着能暂时忘却苦楚。巴奥莎的祝福落在他们身上，烦恼烟消云散……"

	if(god_intervention_text)
		return god_intervention_text + "你醒来时若有所悟。"

	// if there's no god interventions, we can check which god is the most influential right now instead
	var/most_influential
	var/highest_influence = -1

	for(var/storyteller_name in SSgamemode.storytellers)
		var/datum/storyteller/initialized_storyteller = SSgamemode.storytellers[storyteller_name]
		if(!initialized_storyteller)
			continue

		var/influence = SSgamemode.calculate_storyteller_influence(initialized_storyteller.type)
		if(influence > highest_influence)
			highest_influence = influence
			most_influential = initialized_storyteller.name

	if(most_influential)
		return "你梦见十神议事，四神密谋，普赛顿安眠……潮汐将你带向[z121_storyteller_display_name(most_influential)]，祂的光芒似乎盖过了其余诸神。醒来后，你隐约明白了些什么……"
	return "你梦见十神议事，四神密谋，普赛顿安眠……微风悄然拂过，片刻间，诸神似乎平起平坐。你醒来时若有所悟。" // default; probably won't be reached?

/datum/component/dream_fragment/lck/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_LCK = 3)) // equivalent to a luck potion, which are easy to make - and FOR isn't really impactful beyond 1-2 anyway

// tells you what category of thing has been killed most, like the roundend "blood toll" chronicle. useful? no. potentially interesting? yes. this gives you WIL because you're inspired to courage, or something
/datum/component/dream_fragment/wil
	dream_blurb = "坚守之梦"

/datum/component/dream_fragment/wil/generate_dream_text()
	var/static/list/pretty_names = list(
		STATS_KILLED_HIGHWAYMEN = "拦路强盗",
		STATS_KILLED_BOGMEN = "沼泽人",
		STATS_KILLED_LESSER_BEASTS = "小型野兽",
		STATS_KILLED_GREATER_BEASTS = "大型野兽",
		STATS_KILLED_TROLLMINOTAUR = "巨魔与牛头人",
		STATS_KILLED_DRAKKYN = "龙兽",
		STATS_KILLED_GOBLINS = "哥布林",
		STATS_KILLED_ORCS = "兽人",
		STATS_KILLED_GRONNMEN = "格隆人",
		STATS_KILLED_DROWS = "卓尔",
		STATS_KILLED_DEADITES = "尸鬼",
		STATS_KILLED_INFERNALS = "炼狱生物",
		STATS_KILLED_ELEMENTALS = "元素生物",
		STATS_KILLED_FAE = "妖精",
		STATS_KILLED_LIVESTOCK = "牲畜", // it's going to be REALLY funny if this one ever procs but it shows up on the blood toll chronicle so it counts
	)

	var/highest
	var/highest_toll = 0

	for(var/id in pretty_names)
		if(GLOB.dream_omens_handler.get_death_toll(id) > highest_toll) // 自定义修改：回合未登记此类击杀时读取梦境内的死亡计数。
			highest = id
			highest_toll = GLOB.dream_omens_handler.get_death_toll(id) // 自定义修改：比较和保存使用同一数据来源。

	if(!highest)
		highest = "笼罩在迷雾中的黑影"
	else
		highest = pretty_names[highest]

	return "你梦见[highest]如潮水般涌向山峰。一队战士挡在敌群与城池之间。你叫不出他们的名字，看不清他们的脸，却见他们寸步不退。他们率先发起冲锋，一举冲散了敌群……你醒来时，胸中也多了一分他们的勇气。"

/datum/component/dream_fragment/int
	dream_blurb = "大贤者之梦"

/datum/component/dream_fragment/int/generate_dream_text()
	var/alch_sage = get_sage_name(FEATURED_STATS_ALCHEMISTS)
	var/craft_sage = get_sage_name(FEATURED_STATS_CRAFTERS)
	var/fish_sage = get_sage_name(FEATURED_STATS_FISHERS)
	var/farm_sage = get_sage_name(FEATURED_STATS_FARMERS)
	var/cha_sage = get_sage_name(FEATURED_STATS_SPEAKERS)
	var/list/sages = list("alchemy" = alch_sage, "diligence" = craft_sage, "eloquence" = cha_sage, "Abyssor's bounty" = fish_sage, "Dendor's toil" = farm_sage)
	var/list/names = list()
	for(var/key in sages) // unlikely as it is, we might actually have a round where this fires before anyone farms/fishes/alchemy...iess...? whatever
		if(!sages[key])
			sages -= key
		if(sages[key] in names)
			sages -= key // no duplicates
		names += sages[key]
	if(!LAZYLEN(sages)) // VERY VERY UNLIKELY this means nobody has  crafteed/fished/farmed/spoken/etc this round
		return "你梦见一位贤者悬于虚空，悲伤地摇了摇头。未见双唇开合，你却听见了话语。‘诺克的智慧与玛勒姆的勤勉都已离你们而去。去填补这片虚空吧，去求知，去创造，去看清世间的真相。’你醒来时，一抹月光从眼底掠过……"
	. = "你梦见一位贤者悬于虚空。未见双唇开合，你却听见了话语。‘"
	for(var/sage_index in 1 to min(3, LAZYLEN(sages)))
		var/discipline = pick(sages)
		. += "若想领悟「[abyssor_discipline_display(discipline)]」，就去向[sages[discipline]]求教…… "
		sages -= discipline
	. = copytext(., 1, -1) + "’你醒来时，一抹月光从眼底掠过……" // trim the trailing space, finish the quote

/datum/component/dream_fragment/int/proc/get_sage_name(stat)
	if(!GLOB.featured_stats[stat] || !LAZYLEN(GLOB.featured_stats[stat]["entries"]))
		return
	var/list/stat_data = GLOB.featured_stats[stat]
	var/list/entries = list()
	for(var/key in stat_data["entries"])
		entries += list(list("name" = key, "count" = stat_data["entries"][key]))

	sortTim(entries, GLOBAL_PROC_REF(cmp_stat_count_desc))

	return splittext(entries[1]["name"], "(")[1] // basicaly we just trim off the (job title) here bcs we just want the name

/datum/component/dream_fragment/int/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_INT = 1))

/datum/component/dream_fragment/con
	dream_blurb = "边界之梦"

// no round info in this one! just a big wall built "glacially" (which doesn't necessarily mean it's maid of ice)
/datum/component/dream_fragment/con/generate_dream_text()
	return "你梦见一堵高墙从旷野上升起。工人们排成一列，每人往墙上垒一块石头。墙一点一点地长高。有人走向天际，有人攀上墙头，开始站岗。这活儿又慢又不讨好，可墙一天天高起来，任凭墙外风吹雨打也岿然不动。你醒来时心意已定，世间万物的轮廓愈发分明。"

/datum/component/dream_fragment/con/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_CON = 1))

/datum/component/dream_fragment/wil/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_WIL = 1))

/datum/component/dream_fragment/str
	dream_blurb = "交锋之梦"
	var/mob/living/carbon/human/rival
	var/removed = FALSE // we can end up calling remove_buff twice if you find your target and fight them, then the duration expires. so we add a check to prevent double debuffing

// instead of giving you esoteric world-knowledge fragments this one actually just assigns you a quest to go fight someone, like the graggar god's chosen but less evil-flavor; it tries to give you an equal matchup, thanks ravox. also this text here is just for the abyssorite, we personalize it to the fated rivals once it's bestowed
/datum/component/dream_fragment/str/generate_dream_text()
	return "你梦见……一片空白。四周或许有景物，你却早已无从察觉。面对劲敌，你心如擂鼓，浑身绷紧，整个世界只剩眼前这一线刀锋。你们一次次交锋，招招致命，心中唯有痛快。你疾风骤雨般出招，对方也以同样的攻势回敬，彼此逼着对方越过极限……醒来时，你精神振奋。"

// unlike most dream datums, we actually change the dream desc here. this is because when we assign a rival, we want to measure them up to the recipient of the boon
// we DO NOT call parent here, as we want this one to have a different del timer attached
/datum/component/dream_fragment/str/PostTransfer()
	var/mob/living/carbon/human/dreamer = parent
	if(!ishuman(parent)) // should be impossible but just in case admins do something weird
		return COMPONENT_INCOMPATIBLE
	// tldr for this algo is we take your statweight and adjust it by whether you have a combat trait (armor training, dexpert, etc) and what your highest wskill is to get a general 'power level'
	// then we pick a batch of players, find the one closest to your 'power level', and send you at each other
	var/target_weight = estimate_power(dreamer)
	var/closest_diff = 300 // arbitrary high number
	var/mob/living/carbon/human/closest
	for(var/mob/living/carbon/human/candidate in GLOB.player_list)
		if(candidate == dreamer || candidate.stat) // 自定义修改：排除受赐者本人，避免把自己选为宿敌。
			continue
		if(candidate.contents && candidate.contents.len < 4) // they're probably ERPing
			continue
		if(istype(get_area(candidate), /area/rogue/indoors/town/bath)) // if they're not ERPing they almost certainly don't want to go duel you
			continue
		var/weight = estimate_power(candidate)
		if(weight == target_weight)
			closest = candidate
			break
		if(abs(weight - target_weight) < closest_diff)
			closest = candidate
			closest_diff = abs(weight - target_weight)
	if(!closest) // how
		return ..() // 自定义修改：找不到合格宿敌时沿用普通碎片的属性增益与到期清理。
	dream_text = "你梦见……一片空白。四周或许有景物，你却早已无从察觉。面对劲敌，你心如擂鼓，浑身绷紧，整个世界只剩眼前这一线刀锋。你认得那张脸，也知道对方的名字。[closest.real_name]，与你一样的战士。你们一次次交锋，招招致命，心中唯有痛快。你疾风骤雨般出招，对方也以同样的攻势回敬，彼此逼着对方越过极限……醒来时，你精神振奋。脑海里仍有低语，诉说着[dreamer.patron?.associated_faith == /datum/faith/inhumen ? "在浴血的欢愉中变强的机会" : "在玛勒姆与拉沃克斯的注视下磨炼武艺的机会"]，引你前往[closest.prepare_deathsight_message(dreamer)]。"
	to_chat(closest, span_info("一阵倦意涌来，你恍惚间坠入一场醒梦……"))
	to_chat(closest, span_purple("你梦见……一片空白。四周或许有景物，你却早已无从察觉。面对劲敌，你心如擂鼓，浑身绷紧，整个世界只剩眼前这一线刀锋。你认得那张脸，也知道对方的名字。[dreamer.real_name]，与你一样的战士。你们一次次交锋，招招致命，心中唯有痛快。你疾风骤雨般出招，对方也以同样的攻势回敬，彼此逼着对方越过极限……醒来时，你精神振奋。脑海里仍有低语，诉说着[closest.patron?.associated_faith == /datum/faith/inhumen ? "在浴血的欢愉中变强的机会" : "在玛勒姆与拉沃克斯的注视下磨炼武艺的机会"]，引你前往[dreamer.prepare_deathsight_message(closest)]。"))
	closest.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_STR = 1))
	rival = closest
	dreamer.lastattacker_weakref = null
	closest.lastattacker_weakref = null
	START_PROCESSING(SSobj, src)
	dreamer.Sleeping(3 SECONDS) // aura
	to_chat(parent, span_purple(dream_text))
	apply_buff()
	addtimer(CALLBACK(src, PROC_REF(remove_buff)), DREAM_BUFF_DURATION) // the buff fades after the usual timer, but we keep the datum around for the rival quest!

/datum/component/dream_fragment/str/process()
	if(QDELETED(rival))
		return PROCESS_KILL
	var/mob/living/carbon/human/dreamer = parent
	if(rival.lastattacker_weakref?.resolve() == dreamer || dreamer.lastattacker_weakref?.resolve() == rival) // let's die.
		handle_clash()
		return PROCESS_KILL

/datum/component/dream_fragment/str/proc/handle_clash()
	var/mob/living/carbon/human/dreamer = parent
	to_chat(list(dreamer, rival), span_green("命中注定，你与宿敌交锋了。诸神赞许这场较量！"))
	dreamer.adjust_triumphs(3) // decent boon, because it's often _hard_ to track people down for this kind of thing. ik from experience playing graggarite
	rival.adjust_triumphs(3)
	QDEL_IN(src, 5 MINUTES) // don't end immediately, we want you to have the buff for the actual fight!

/datum/component/dream_fragment/str/proc/estimate_power(mob/living/carbon/human/contestant)
	var/statweight = contestant.STACON + contestant.STAINT + contestant.STALUC + contestant.STAPER + contestant.STASPD * 2 + contestant.STASTR * 2 + contestant.STAWIL - 90 // standard statweight calc, each stat - 10 added up except str and spd count for 2 pts each
	var/combat_trait_weight = 0
	if(HAS_TRAIT(contestant, TRAIT_MEDIUMARMOR) || HAS_TRAIT(contestant, TRAIT_HEAVYARMOR) || HAS_TRAIT(contestant, TRAIT_DODGEEXPERT) || HAS_TRAIT(contestant, TRAIT_CRITICAL_RESISTANCE) || HAS_TRAIT(contestant, TRAIT_BLOOD_RESISTANCE) || HAS_TRAIT(contestant, TRAIT_NOPAIN) || HAS_TRAIT(contestant, TRAIT_NOPAINSTUN))
		combat_trait_weight = 5
	var/highest_wskill_weight = 0
	for(var/combat_skill in subtypesof(/datum/skill/combat))
		if((contestant.get_skill_level(combat_skill) * 2) > highest_wskill_weight)
			highest_wskill_weight = (contestant.get_skill_level(combat_skill) * 2)
	return statweight + combat_trait_weight + highest_wskill_weight

/datum/component/dream_fragment/str/apply_buff()
	var/mob/living/carbon/human/dreamer = parent
	dreamer.apply_status_effect(/datum/status_effect/buff/dream_fragment, list(STATKEY_STR = 1))

/datum/component/dream_fragment/str/remove_buff()
	if(removed)
		return
	removed = TRUE
	var/mob/living/carbon/human/dreamer = parent
	dreamer.remove_status_effect(/datum/status_effect/buff/dream_fragment)
	if(rival)
		rival.remove_status_effect(/datum/status_effect/buff/dream_fragment)

#undef DREAM_BUFF_DURATION
#undef DEATH_OMEN_EXPIRY
