/datum/abyssal_ritual/cultivate_dream_seed
	name = "Cultivate Dream Seed"
	desc = "将深渊的原始波动凝成有形的种子，可用来种植梦境晶柱。"
	base_channel_time = 50

	required_ingredients = list(
		/obj/item/dream_material/dream_spike = 3
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed = 5
	)
	invocation_phases	= list(
		"#深海的珊瑚啊，为我们绽放吧。"
	)

/datum/abyssal_ritual/cultivate_dream_seed/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	pool.visible_message(span_purple("周围的沸腾尖刺溶进泉水，涌入中央的漩涡，凝成了发光的种子！"))
	return ..()

/datum/abyssal_ritual/seed_transmutation/fortune
	name = "Transmute Seed of Fortune"
	desc = "将流光指环的力量注入基础梦境种子，招来财富与好运。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_ring = 2
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/fortune = 2
	)
	invocation_phases = list(
		"#埋藏无数失落财富的深海啊，捞些宝物上来吧。"
	)

/datum/abyssal_ritual/seed_transmutation/perception
	name = "Transmute Seed of Perception"
	desc = "将盘旋鳗群的力量注入基础梦境种子，使感知更敏锐。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_fishes = 2
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/perception = 2
	)
	invocation_phases = list(
		"#深海之眼啊，睁开吧，看穿这片黑水。"
	)

/datum/abyssal_ritual/seed_transmutation/stealth
	name = "Transmute Seed of Stealth"
	desc = "将闪光塑像的力量注入基础梦境种子，缚住暗影。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_effigy = 2
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/sneaky = 2
	)
	invocation_phases = list(
		"#深渊吞尽光芒，片缕不留。"
	)

/datum/abyssal_ritual/seed_transmutation/strength
	name = "Transmute Seed of Strength"
	desc = "将蒙冤之星的力量注入基础梦境种子，引来碾碎万物的巨力。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_star = 1
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/strength = 2
	)
	invocation_phases = list(
		"#以万里深海之重，将他们碾碎。"
	)

/datum/abyssal_ritual/seed_transmutation/speed
	name = "Transmute Seed of Speed"
	desc = "将遥远碎片的力量注入基础梦境种子，加快移动速度。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_shards = 1
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/speed = 2
	)
	invocation_phases = list(
		"#急流奔涌，如幽魂般劈波斩浪。"
	)

/datum/abyssal_ritual/seed_transmutation/healing_geyser
	name = "Transmute Seed of Healing Geyser"
	desc = "将沸腾尖刺的力量注入基础梦境种子，培育出能长成疗愈涌泉、愈合伤口的种子。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_spike = 2
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/geyser/healing = 2
	)
	invocation_phases = list(
		"#深海抚平破碎水面的涟漪。",
		"#阿比索尔的怀抱接骨续筋。",
		"#深渊平静的洋流啊，治愈我们吧。"
	)

/datum/abyssal_ritual/seed_transmutation/invigorating_geyser
	name = "Transmute Seed of Invigorating Geyser"
	desc = "将盘旋鳗群与沸腾尖刺的力量注入基础梦境种子，培育出能长成振奋涌泉、恢复精力的种子。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_fishes = 1,
		/obj/item/dream_material/dream_spike = 1
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/geyser/invigorating = 2
	)
	invocation_phases = list(
		"#潮水振奋疲惫的心灵。",
		"#愿洋流涌过倦者之身。",
		"#醒来吧，将清冽的甘泉倾入干渴者喘息的口中。"
	)

/datum/abyssal_ritual/seed_transmutation/spiked_geyser
	name = "Transmute Seed of Spiked Geyser"
	desc = "将沸腾尖刺的力量注入基础梦境种子，培育出能长成尖刺涌泉的种子。涌泉会攻击所有人，但与颜料共鸣的人受到的伤害较少。"
	required_ingredients = list(
		/obj/item/dream_material/dream_seed = 1,
		/obj/item/dream_material/dream_spike = 3
	)
	reward_items = list(
		/obj/item/dream_material/dream_seed/geyser/spiked = 3
	)
	invocation_phases = list(
		"#深渊翻涌着愤怒与苦痛。",
		"#愿海底的尖石百发百中。",
		"#涌起吧，被遗忘的溺亡者汇成的苦涩激流。"
	)

/datum/abyssal_ritual/imagine_parchment
	name = "Imagine Parchment"
	desc = "历经阿比索尔信徒数百年的摸索，也迫于生计，萨拉塞特借出一分力量，让任何信徒都能凭空想出……羊皮纸。"
	base_channel_time = 100

	required_ingredients = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/driedfishfilet = 3
	)
	reward_items = list(
		/obj/item/dream_material/parchment_raw = 3
	)
	invocation_phases	= list(
		"阿比索尔，哈维亚阿迦巴！",
		"伊呀！伊呀！阿比索尔，弗坦！"
	)

/datum/abyssal_ritual/imagine_parchment/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	pool.visible_message(span_purple("材料舒展开来，干成了薄而坚韧的东西。羊皮纸……摸起来有种奇怪的皮革质感，仿佛异域生灵的皮。"))
	return ..()

/datum/abyssal_ritual/imagine_parchment/silver
	name = "Imagine Silvery Parchment"
	desc = "用银色颜料涂染的羊皮纸，并未掺入真银。可用文字记下最常见的几种异象。"

	required_ingredients = list(
		/obj/item/dream_material/parchment_raw = 4
	)
	reward_items = list(
		/obj/item/dream_material/parchment_silver = 3
	)

/datum/abyssal_ritual/imagine_parchment/silver_alt
	name = "Imagine Silvery Parchment (dream materials)"
	desc = "另一种制法，用流光指环就能轻松给一张幻化羊皮纸染上银色。"
	required_ingredients = list(
		/obj/item/dream_material/parchment_raw = 1,
		/obj/item/dream_material/dream_ring = 2
	)
	reward_items = list(
		/obj/item/dream_material/parchment_silver = 2
	)

/datum/abyssal_ritual/imagine_parchment/gold
	name = "Imagine Golden Parchment"
	desc = "精心处理过的羊皮纸，表面仿佛缀着金箔。可抄录更加离奇难解的异象。"
	required_ingredients = list(
		/obj/item/dream_material/parchment_silver = 1,
		/obj/item/dream_material/dream_ring = 3
	)
	reward_items = list(
		/obj/item/dream_material/parchment_gold = 2
	)

/datum/abyssal_ritual/imagine_parchment/dream
	name = "Imagine Dreamy Parchment"
	desc = "深渊书法的巅峰之作，镶有梦境金属西尔维里克。可承载源自阿比索尔心念深处的原初之梦。"
	base_channel_time = 150
	required_ingredients = list(
		/obj/item/dream_material/parchment_gold = 1,
		/obj/item/dream_material/dream_fishes = 2
	)
	reward_items = list(
		/obj/item/dream_material/parchment_dream = 1
	)
	invocation_phases	= list(
		"阿比索尔，哈维亚阿迦巴！",
		"伊呀！伊呀！阿比索尔，弗坦！",
		"深海应我召唤而起！",
		"以海盐与潮汐之名，醒来吧！"
	)

/datum/abyssal_ritual/robes
	name = "Paint robes (Sea Pattern)"
	desc = "献上三件朴素的内衫，让梦泉中的颜料为它们换上新貌。"
	base_channel_time = 150
	required_ingredients = list(
		/obj/item/clothing/suit/roguetown/shirt/undershirt/priest = 3,
		/obj/item/dream_material/parchment_raw = 3
	)
	reward_items = list(
		/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter_sea = 3,
		/obj/item/clothing/head/roguetown/roguehood/abyssor_painter = 3
	)
	invocation_phases	= list(
		"颜料旋转，颜料翻涌。",
		"重绘长袍，一式三件。",
		"阿比索尔为沙滩带来新的恐惧。"
	)

/datum/abyssal_ritual/robes/rain
	name = "Paint robes (Rain Pattern)"
	desc = "献上三件朴素的内衫，让梦泉中的颜料为它们换上新貌。"
	base_channel_time = 150
	reward_items = list(
		/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter = 3,
		/obj/item/clothing/head/roguetown/roguehood/abyssor_painter = 3
	)

/datum/abyssal_ritual/communal_viscosity
	name = "Commune Umbral Gift"
	desc = "在附近所有引导者的心中低诉深渊的真理。赐予在场清醒且尚未掌握「唤梦者之弓」的人一次施放该法术的机会。"
	base_channel_time = 300

	required_ingredients = list(
		/obj/item/dream_material/dream_spike = 2,
		/obj/item/dream_material/dream_ring = 1
	)

	invocation_phases = list(
		"畅饮靛蓝的潮水……",
		"让深海的墨汁浸染你的思绪！",
		"醒来吧，向深渊祈求之人！"
	)
	success_sound = 'sound/magic/abyssor_splash.ogg'

/datum/abyssal_ritual/communal_viscosity/can_commence_ritual(obj/structure/roguemachine/dream_pool/pool, mob/living/leader)
	var/list/turf/outer_rim = pool.get_outer_rim_turfs()
	var/list/mob/living/eligible_targets = list()

	for(var/mob/living/channeler in range(2, pool))
		if(channeler.stat != CONSCIOUS)
			continue
		if(channeler == leader || (get_turf(channeler) in outer_rim))
			if(!channeler.mind?.has_spell(/datum/action/cooldown/spell/dreamwakers_bow) && !channeler.mind?.has_spell(/datum/action/cooldown/spell/dreamwakers_bow/single_use))
				eligible_targets += channeler

	if(!length(eligible_targets))
		to_chat(leader, span_warning("漩涡在这里找不到需要幽影之赐的心灵！仪式无法开始。"))
		return FALSE

	return TRUE

/datum/abyssal_ritual/communal_viscosity/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	..()

	var/list/turf/outer_rim = pool.get_outer_rim_turfs()
	var/dolphins_blessed = 0

	for(var/mob/living/channeler in range(2, pool))
		if(channeler.stat != CONSCIOUS)
			continue
		if(channeler == leader || (get_turf(channeler) in outer_rim))
			if(!channeler.mind?.has_spell(/datum/action/cooldown/spell/dreamwakers_bow) && !channeler.mind?.has_spell(/datum/action/cooldown/spell/dreamwakers_bow/single_use))
				var/datum/action/cooldown/spell/dreamwakers_bow/bow_spell = new /datum/action/cooldown/spell/dreamwakers_bow/single_use()
				channeler.mind.AddSpell(bow_spell, channeler)
				to_chat(channeler, span_purple("油彩般的异象漫过你的心灵！你获赐了幽影颜料。"))
				channeler.visible_message(span_purple("[channeler]眼中闪过一道墨汁般的深紫色光芒。"))
				dolphins_blessed++

	pool.visible_message(span_purple("泉水猛烈喷涌，将深渊的恩赐刻入 [dolphins_blessed] 个灵魂！"))
	return TRUE

/datum/abyssal_ritual/beach_inundation
	name = "Abyssal Inundation"
	desc = "借群星之重撕开通往海岸的裂隙。主持者可以窥视海岸线，引导巨浪将附近所有引导者和水下潜伏之物冲上海滩。找到合适的地格后，使用职业专属指令「掀起巨浪」完成仪式。"
	base_channel_time = 250

	required_ingredients = list(
		/obj/item/dream_material/dream_star = 1,
		/obj/item/dream_material/dream_shards = 1,
		/obj/item/dream_material/parchment_gold = 1
	)

	invocation_phases = list(
		"群星在深渊的墨汁中连成一线……",
		"锋利的碎片刺穿祂的梦境边缘……",
		"涌起吧，被遗忘的深海之潮，漫过干涸的大地！",
		"带我们走！走吧！走吧！",
		"潮汐啊，拥抱我们！将我们卷走！"
	)

/datum/abyssal_ritual/beach_inundation/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	var/list/water_turfs = list()

	for(var/area/beach_area in world)
		if(!istype(beach_area, /area/rogue/outdoors/beach))
			continue
		for(var/turf/shore_turf in beach_area.contents)
			if(istype(shore_turf, /turf/open/water/ocean) && !istype(shore_turf, /turf/open/water/ocean/deep/thermalwater))
				water_turfs |= shore_turf
			for(var/dir_check in GLOB.cardinals)
				var/turf/neighbor = get_step(shore_turf, dir_check)
				if(neighbor && istype(neighbor, /turf/open/water/ocean) && !istype(neighbor, /turf/open/water/ocean/deep/thermalwater))
					water_turfs |= neighbor

	if(!length(water_turfs))
		for(var/turf/open/water/ocean/ocean_turf in world)
			if(istype(ocean_turf, /turf/open/water/ocean/deep/thermalwater))
				continue
			water_turfs += ocean_turf

	if(!length(water_turfs))
		to_chat(leader, span_warning("潮水未能找到通往海岸的路……"))
		return ..()

	var/turf/starting_turf = pick(water_turfs)
	var/mob/dead/observer/eye/arcane/beach/eye = leader.scry_ghost(/mob/dead/observer/eye/arcane/beach)
	if(!eye)
		return ..()

	pool.visible_message(span_purple("泉水沸腾四溢，群星击碎帷幕，撕开了通往海岸的裂隙！"))

	eye.forceMove(starting_turf)
	eye.scry_center_turf = starting_turf
	eye.source_pool = pool

	to_chat(leader, span_purple("你的视野延伸到了海岸！沿海岸线移动，选中一格水域，掀起巨浪。"))
	return ..()

#define MOVESPEED_ID_WATERLOG_SLOW "movespeed_waterlog_slow"

/datum/status_effect/debuff/waterlogged
	id = "waterlogged"
	duration = 15 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/debuff/waterlogged

/atom/movable/screen/alert/status_effect/debuff/waterlogged
	name = "浑身湿透"
	desc = "浸透的水沉甸甸地拖着我。我的速度大幅降低了！"
	icon_state = "debuff"

/datum/status_effect/debuff/waterlogged/on_apply()
	. = ..()
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		human_owner.add_movespeed_modifier(MOVESPEED_ID_WATERLOG_SLOW, update=TRUE, priority=11, multiplicative_slowdown=1.2)

/datum/status_effect/debuff/waterlogged/on_remove()
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		human_owner.remove_movespeed_modifier(MOVESPEED_ID_WATERLOG_SLOW)
	return ..()

/datum/abyssal_ritual/dream_knife
	name = "Create Dream Knife"
	desc = "从阿比索尔的梦境边缘抽取锋芒，融入小刀的刀刃。"
	base_channel_time = 50

	required_ingredients = list(
		/obj/item/dream_material/dream_blade = 1,
		/obj/item/rogueweapon/huntingknife = 1,

	)
	reward_items = list(
		/obj/item/rogueweapon/huntingknife/paint = 1
	)
	invocation_phases	= list(
		"#割破寂静。"
	)

/datum/abyssal_ritual/create_paintbrush
	name = "Create Sacred Paintbrush (Offense)"
	desc = "将梦泉的精华注入长棍，使其化为神圣画笔，可发动蕴含颜料之力的攻击。"
	base_channel_time = 80

	required_ingredients = list(
		/obj/item/rogueweapon/woodstaff/quarterstaff/steel = 1,
		/obj/item/dream_material/dream_effigy = 1,
		/obj/item/dream_material/dream_blade = 1
	)
	reward_items = list(
		/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint = 1
	)
	invocation_phases = list(
		"#让画笔在尘世开辟一条道路。",
		"#朴素的工具，如今已成信徒手中的圣器。",
		"#在他们的阵形中撕开一道裂口。"
	)

/datum/abyssal_ritual/create_paintbrush/healing
	name = "Create Sacred Paintbrush (Healing)"
	desc = "将能疗伤的深渊颜料注入长棍，使其化为能愈合伤口的画笔，也不失为一件趁手的武器。"

	reward_items = list(
		/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal = 1
	)
	invocation_phases = list(
		"#阿比索尔的轻抚带来救赎。",
		"#以潮汐之名，愿痛苦退去。",
		"#治愈伤者，坚固信徒。"
	)

/datum/abyssal_ritual/abyssal_scrolls
	name = "Create Abyssal Tongue Scrolls"
	desc = "为幻化羊皮纸灌注力量。"
	base_channel_time = 80

	required_ingredients = list(
		/obj/item/dream_material/parchment_raw = 3,
		/obj/item/dream_material/dream_effigy = 1
	)
	reward_items = list(
		/obj/item/dream_material/parchment_abyssal = 3
	)
	invocation_phases = list(
		"#真理隐于海底。",
		"#古老的语言来自遥远的往昔。",
		"#铭记这些话语，敬重这些话语。"
	)

/datum/abyssal_ritual/painted_bait
	name = "Imagine Painted Bait"
	desc = "令神圣颜料凝结成形，吸引深渊中的生灵。"
	required_ingredients = list(
		/obj/item/dream_material/dream_ring = 1,
		/obj/item/dream_material/dream_fishes = 1
	)
	reward_items = list(/obj/item/natural/worms/dream = 6)
	invocation_phases = list(
		"#万物皆感深海的召唤。",
		"#莫让沉眠于彼处之物遭人遗忘。",
		"阿比索尔！赐我们丰饶吧！"
	)

/datum/abyssal_ritual/oneiric_sanctuary
	name = "Oneiric Sanctuary"
	desc = "向利维坦献上厚礼，换取进入其领域的许可。获得一道一次性法术，可将施法者及其抓住且同意同行的目标暂时拉入梦境。"
	base_channel_time = 250

	required_ingredients = list(
		/obj/item/dream_material/dream_star = 1,
		/obj/item/dream_material/dream_shards = 1,
		/obj/item/reagent_containers/food/snacks/fish/angler = 1
	)

	invocation_phases = list(
		"群星在深渊的墨汁中连成一线……",
		"锋利的碎片刺穿祂的梦境边缘……",
		"利维坦啊，赐我们庇护！",
		"容我们叨扰片刻！",
		"潮汐啊，拥抱我们！梦境啊，吞没我们！"
	)

/datum/abyssal_ritual/oneiric_sanctuary/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	..()

	to_chat(leader, span_purple("原始的恐惧漫过全身，又悄然退去……你获准通行了！"))
	var/datum/action/cooldown/spell/oneiric_sanctuary/spell = new /datum/action/cooldown/spell/oneiric_sanctuary()
	leader.mind.AddSpell(spell, leader)

	pool.visible_message(span_purple("泉水猛烈喷涌，将深渊的恩赐刻入[leader]的灵魂！"))
	return TRUE

/datum/abyssal_ritual/imbue_abyssal_talisman
	name = "Imbue Abyssal Talisman"
	desc = "将自己的精魄注入护符。把护符抛入波涛，就能以水精之形将你召来。若你本就会投射水精，护符在任何水域都能生效，否则仅限海水。"

	required_ingredients = list(
		/obj/item/dream_material/dream_ring = 1,
		/obj/item/dream_material/parchment_raw = 1
	)

	invocation_phases = list(
		"我将自己倾入深海……",
		"我在此起誓，必将回应它们的呼唤……",
		"让潮汐系住我的命运！",
	)

/datum/abyssal_ritual/imbue_abyssal_talisman/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	..()

	var/talisman_type = (leader.mind.has_spell(/datum/action/cooldown/spell/undine_projection) ? /obj/item/abyssal_talisman/greater : /obj/item/abyssal_talisman)
	pool.visible_message(span_purple("一枚深渊护符凝聚成形，与[leader]的灵魂相连！"))
	var/obj/item/abyssal_talisman/talisman = new talisman_type(leader.drop_location())
	talisman.creator = leader
	return TRUE

/datum/abyssal_ritual/dream_ripples
	name = "Dream Ripples"
	desc = "短暂潜入梦境，向一位相识的人投去异象。对方下次入睡时便会看见它。"
	base_channel_time = 50

	required_ingredients = list(
		/obj/item/dream_material/dream_effigy = 1,
		/obj/item/dream_material/parchment_raw = 1,
	)

	invocation_phases = list(
		"借梦传去吧！",
	)
	var/dream_messages = list() // alist: mob ref → dream message

/datum/abyssal_ritual/dream_ripples/on_success(obj/structure/roguemachine/dream_pool/pool, mob/living/leader, list/mob/living/channelers)
	..()

	if(!leader.mind.known_people.len)
		to_chat(leader, span_warning("我谁也不认识。"))
		return FALSE

	var/list/eligible_players = list()
	for(var/people in leader.mind.known_people)
		eligible_players += people
	eligible_players = sortList(eligible_players)

	var/input = tgui_input_list(leader, "你想寻找谁？", "投射异象", eligible_players)
	if(isnull(input))
		to_chat(leader, span_warning("未选择目标。"))
		return FALSE

	var/mob/living/carbon/human/target
	for(var/mob/living/carbon/human/HL in GLOB.human_list)
		if(HL.real_name == input)
			target = HL
			break

	if(!target)
		return FALSE

	var/message = input(leader, "请输入你的异象（别忘了句末标点！）", "借梦传讯") as text
	if(!message || !length(message))
		return FALSE

	dream_messages[target] = message
	log_game("[key_name(leader)] 向 [key_name(target)] 传递了梦中异象，内容为 [message]")
	RegisterSignal(target, COMSIG_LIVING_STATUS_SLEEP, PROC_REF(on_sleep))
	pool.visible_message(span_purple("[pool]泛起柔光，将你的讯息带向远方！"))
	return TRUE

/datum/abyssal_ritual/dream_ripples/proc/on_sleep(mob/source)
	if(source in dream_messages)
		to_chat(source, span_purple("你的梦变得离奇，随即化作一道异象……[dream_messages[source]]"))
		dream_messages -= source
	UnregisterSignal(source, COMSIG_LIVING_STATUS_SLEEP)

#undef MOVESPEED_ID_WATERLOG_SLOW
