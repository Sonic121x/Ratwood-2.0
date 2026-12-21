/obj/item/dream_material
	name = "梦境物品"
	desc = "你不该看到这个。"
	w_class = WEIGHT_CLASS_TINY
	icon =	'icons/roguetown/misc/dream_materials.dmi'
	var/is_parchment = FALSE
	var/examine_blurb

/obj/item/dream_material/examine(mob/user)
	. = ..()
	if(examine_blurb)
		. += span_notice("[examine_blurb]")

/obj/item/dream_material/attack_self(mob/user)
	. = ..()
	if(.)
		return

	if(!is_parchment)
		return

	var/obj/structure/roguemachine/ritual_rune/focal_rune = locate() in range(1, user)
	if(!focal_rune)
		to_chat(user, span_warning("附近没有能引导这张羊皮纸力量的聚能符文。"))
		return

	focal_rune.try_activate_rune(user, src)

// Tier 1
/obj/item/dream_material/dream_spike
	name = "沸腾尖刺"
	desc = "尖刺内部仿佛在沸腾，翻涌着不属于这个世界的花纹。看起来很脆。"
	icon_state = "spike"

/obj/item/dream_material/parchment_raw
	name = "幻化羊皮纸"
	desc = "用阿比索尔信徒的秘法处理过的羊皮纸。据说纸上的文字能唤起朦胧的影像。"
	icon_state = "paper"

/obj/item/dream_material/dream_ring
	name = "流光指环"
	desc = "这枚指环没多少金属质感，却亮得出奇。摸起来有点像珊瑚。看起来很脆。"
	icon_state = "ring"

// Tier 2
/obj/item/dream_material/dream_effigy
	name = "闪光塑像"
	desc = "据说这尊塑像出自梦中生灵之手。看起来可以加工。"
	icon_state = "effigy"

/obj/item/dream_material/dream_fishes
	name = "盘旋鳗群"
	desc = "一群一动不动的鳗鱼，直到你试着挪动其中一条。它们似乎铁了心要维持队形。这材料看起来可以加工。"
	icon_state = "fishes"

/obj/item/dream_material/dream_blade
	name = "破碎刀刃"
	desc = "一堆拼成刀刃模样的碎片，却怎么也合不到一起，仿佛这材料宁愿永远破碎。看起来可以加工。"
	icon_state = "blade"

// Tier 3
/obj/item/dream_material/dream_shards
	name = "遥远碎片"
	desc = "这些碎片乍看近在眼前，盯着看时却渐渐远去。可它们分明还在你掌心，怎能既近又远？看来是上乘的材料。"
	icon_state = "shards"

/obj/item/dream_material/dream_star
	name = "蒙冤之星"
	desc = "握住这颗星，耳语便充斥脑海。它说自己曾在天上闪耀，后来见我们把这里弄得一团糟，便自愿从大梦的天穹坠落。‘只要你肯，我能修好这一切。’看来是上乘的材料。"
	icon_state = "star"

// Tierless
/obj/item/dream_material/parchment_silver
	name = "水银羊皮纸"
	desc = "用形似水银的颜料处理过的羊皮纸。据说这种颜料能留住异象。"
	icon_state = "tier1_open"
	is_parchment = TRUE
	examine_blurb = "在梦泉旁的仪式符文上或附近使用，可领受异象。仅限阿比索尔信徒，或经其信徒引导而与神圣颜料共鸣的人。"

/obj/item/dream_material/parchment_gold
	name = "金箔羊皮纸"
	desc = "用金箔般的薄片处理过的羊皮纸。据说即使承载更宏大的异象，字迹也不会扭曲。"
	icon_state = "tier2_open"
	is_parchment = TRUE
	examine_blurb = "在梦泉旁的仪式符文上或附近使用，可领受异象。仅限阿比索尔信徒，或经其信徒引导而与神圣颜料共鸣的人。"

/obj/item/dream_material/parchment_dream
	name = "西尔维里克羊皮纸"
	desc = "用西尔维里克颜料处理过的羊皮纸。这是构成梦境的物质。据说它能将现在、过去与未来搅在一起，呈现在我们眼前……在梦里。"
	icon_state = "tier3_open"
	is_parchment = TRUE
	examine_blurb = "在梦泉旁的仪式符文上或附近使用，可领受异象。仅限阿比索尔信徒，或经其信徒引导而与神圣颜料共鸣的人。"

/obj/item/dream_material/dream_seed
	name = "智力之种"
	desc = "一颗轻轻搏动的晶体种子，散发着深海中摄人心魄的微光。可用于培育梦境晶柱或为其充能。"
	icon_state = "seed"

	/// How many charges this seed restores when used on a pylon (or starting charge when creating one)
	var/charge_grant = 100
	/// The max charge capacity this seed configures on the target pylon
	var/max_charge_grant = 100
	/// The status effect infusion typepath this seed conveys
	var/datum/status_effect/infusion/infusion_type = /datum/status_effect/infusion/intelligence
	/// Color hex code applied to the seed, pylon overlay, and outline filters.
	var/pylon_color
	/// The geyser pylon structure type spawned by this seed (if this is a geyser seed)
	var/obj/structure/dream_pylon/geyser/pylon_type
	/// The trail/paint type associated with this geyser seed
	var/obj/effect/ink_trail/trail_type
	/// Amount of puddles differing from the default to override on geyser pylons.
	var/ink_puddle_spawn_amount

/obj/item/dream_material/dream_seed/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("用梦境种子可以种出梦境晶柱。只要留在晶柱范围内，获得的增益就会缓慢衰减。")
	. += span_info("对已有的晶柱使用可为其充能。")

/obj/item/dream_material/dream_seed/Initialize(mapload)
	. = ..()
	if(pylon_color)
		icon_state = "seed_grey"
		color = pylon_color

/obj/item/dream_material/dream_seed/proc/apply_to_pylon(obj/structure/dream_pylon/pylon, mob/user)
	// Geyser Seed Logic
	if(pylon_type)
		if(!istype(pylon, /obj/structure/dream_pylon/geyser))
			to_chat(user, span_warning("[src]只能用于涌泉晶柱！"))
			return FALSE

		var/obj/structure/dream_pylon/geyser/geyser_pylon = pylon

		// Recharging the exact same geyser type
		if(geyser_pylon.trail_type == trail_type)
			if(geyser_pylon.charge >= geyser_pylon.max_charge)
				to_chat(user, span_warning("[geyser_pylon]的能量已经充满了！"))
				return FALSE

			geyser_pylon.charge = min(geyser_pylon.max_charge, geyser_pylon.charge + charge_grant)
			geyser_pylon.update_pylon_appearance()
			to_chat(user, span_notice("你将[src]的力量注入[geyser_pylon]，为它补充能量。"))
			qdel(src)
			return TRUE

		// Reconfigure existing geyser in-place
		geyser_pylon.set_geyser_type(trail_type, max_charge_grant, charge_grant, pylon_color, ink_puddle_spawn_amount)
		to_chat(user, span_notice("你用[src]的精华改变了[geyser_pylon]的性质！"))
		qdel(src)
		return TRUE

	// Standard Infusion Seed Logic
	if(istype(pylon, /obj/structure/dream_pylon/geyser))
		to_chat(user, span_warning("[src]无法用于涌泉晶柱！"))
		return FALSE

	if(pylon.infusion_payload == infusion_type)
		if(pylon.charge >= pylon.max_charge)
			to_chat(user, span_warning("[pylon]的能量已经充满了！"))
			return FALSE

		pylon.charge = min(pylon.max_charge, pylon.charge + charge_grant)
		pylon.update_pylon_appearance()
		to_chat(user, span_notice("你将[src]的力量注入[pylon]，为它补充能量。"))
	else
		pylon.set_infusion(infusion_type, max_charge_grant, charge_grant, pylon_color)
		to_chat(user, span_notice("你用[src]的精华重塑了[pylon]的核心！"))

	qdel(src)
	return TRUE

/obj/item/dream_material/dream_seed/attack_self(mob/user)
	. = ..()
	plant_pylon(user)

/obj/item/dream_material/dream_seed/proc/plant_pylon(mob/user)
	var/turf/target_turf = get_step(user, user.dir)
	if(!target_turf || !isopenturf(target_turf) || target_turf.density)
		to_chat(user, span_warning("你面前需要有一片空地才能种下梦境晶柱！"))
		return

	for(var/obj/structure/blocking_structure in target_turf)
		if(blocking_structure.density)
			to_chat(user, span_warning("有东西挡住了。"))
			return

	for(var/obj/machinery/blocking_machine in target_turf)
		if(blocking_machine.density)
			to_chat(user, span_warning("有东西挡住了。"))
			return

	if(!do_after(user, 6.5 SECONDS))
		to_chat(user, span_warning("我被打断了！"))
		return

	to_chat(user, span_purple("你借[src]引导能量，一根晶柱逐渐显现……"))

	if(pylon_type)
		var/obj/structure/dream_pylon/geyser/new_geyser = new pylon_type(target_turf)
		new_geyser.charge = charge_grant
		new_geyser.max_charge = max_charge_grant
		new_geyser.update_pylon_appearance()
	else
		var/obj/structure/dream_pylon/new_pylon = new /obj/structure/dream_pylon(target_turf)
		new_pylon.set_infusion(infusion_type, max_charge_grant, charge_grant, pylon_color)

	qdel(src)

/obj/item/dream_material/dream_seed/perception
	name = "感知之种"
	charge_grant = 75
	max_charge_grant = 75
	infusion_type = /datum/status_effect/infusion/perception
	pylon_color = "#017514"

/obj/item/dream_material/dream_seed/fortune
	name = "幸运之种"
	charge_grant = 125
	max_charge_grant = 125
	infusion_type = /datum/status_effect/infusion/fortune
	pylon_color = "#bdb001"

/obj/item/dream_material/dream_seed/strength
	name = "力量之种"
	charge_grant = 50
	max_charge_grant = 50
	infusion_type = /datum/status_effect/infusion/strength
	pylon_color = "#b8681d"

/obj/item/dream_material/dream_seed/speed
	name = "速度之种"
	charge_grant = 50
	max_charge_grant = 50
	infusion_type = /datum/status_effect/infusion/speed
	pylon_color = "#1db891"

/obj/item/dream_material/dream_seed/sneaky
	name = "潜行之种"
	charge_grant = 100
	max_charge_grant = 100
	infusion_type = /datum/status_effect/infusion/ambush_trait
	pylon_color = "#001611"

/obj/item/dream_material/dream_seed/geyser
	name = "涌泉之种"
	desc = "一颗充盈着原始颜料之力的晶体种子。可用于培育或改变涌泉晶柱。"
	infusion_type = null
	pylon_color = "#333749"
	pylon_type = /obj/structure/dream_pylon/geyser
	trail_type = /obj/effect/ink_trail
	charge_grant = 300
	max_charge_grant = 300

/obj/item/dream_material/dream_seed/geyser/healing
	name = "疗愈涌泉之种"
	desc = "一颗散发出温暖、柔和绿光的晶体种子。"
	pylon_color = "#b6e6b6"
	pylon_type = /obj/structure/dream_pylon/geyser/healing
	trail_type = /obj/effect/ink_trail/healing
	ink_puddle_spawn_amount = 12
	charge_grant = 150
	max_charge_grant = 150

/obj/item/dream_material/dream_seed/geyser/invigorating
	name = "振奋涌泉之种"
	desc = "一颗泛着明亮蓝光、嗡嗡作响的晶体种子。"
	pylon_color = "#3a86ff"
	pylon_type = /obj/structure/dream_pylon/geyser/invigorating
	trail_type = /obj/effect/ink_trail/invigorating
	charge_grant = 125
	max_charge_grant = 125

/obj/item/dream_material/dream_seed/geyser/spiked
	name = "尖刺涌泉之种"
	desc = "一颗阴暗不祥的种子，正渗出猩红的颜料。"
	pylon_color = "#580000"
	pylon_type = /obj/structure/dream_pylon/geyser/spiked
	trail_type = /obj/effect/ink_trail/evil
	ink_puddle_spawn_amount = 15
	charge_grant = 100
	max_charge_grant = 100

/obj/effect/spawner/lootdrop/roguetown/dream_material
	name = "梦境材料生成器"
	icon_state = "cot"
	lootcount = 1
	loot = list(
		/obj/item/dream_material/parchment_raw = 50,
		/obj/item/dream_material/parchment_silver = 25,
	)

// Tier 1 Dream Materials Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/tier1
	name = "一阶梦境材料生成器"
	loot = list(
		/obj/item/dream_material/dream_spike = 40,
		/obj/item/dream_material/parchment_raw = 30,
		/obj/item/dream_material/dream_ring = 30
	)

// Tier 2 Dream Materials Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/tier2
	name = "二阶梦境材料生成器"
	loot = list(
		/obj/item/dream_material/dream_effigy = 40,
		/obj/item/dream_material/dream_fishes = 30,
		/obj/item/dream_material/dream_blade = 30
	)

// Tier 3 Dream Materials Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/tier3
	name = "三阶梦境材料生成器"
	loot = list(
		/obj/item/dream_material/dream_shards = 50,
		/obj/item/dream_material/dream_star = 50
	)

// Dream Seeds Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/seeds
	name = "梦境种子生成器"
	loot = list(
		/obj/item/dream_material/dream_seed = 20, // Intelligence
		/obj/item/dream_material/dream_seed/perception = 20,
		/obj/item/dream_material/dream_seed/fortune = 20,
		/obj/item/dream_material/dream_seed/strength = 15,
		/obj/item/dream_material/dream_seed/speed = 15,
		/obj/item/dream_material/dream_seed/sneaky = 10
	)

// Geyser Seeds Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/geyser
	name = "涌泉种子生成器"
	loot = list(
		/obj/item/dream_material/dream_seed/geyser = 5,
		/obj/item/dream_material/dream_seed/geyser/healing = 25,
		/obj/item/dream_material/dream_seed/geyser/invigorating = 25,
		/obj/item/dream_material/dream_seed/geyser/spiked = 15
	)

// Parchments Spawner
/obj/effect/spawner/lootdrop/roguetown/dream_material/parchment
	name = "梦境羊皮纸生成器"
	loot = list(
		/obj/item/dream_material/parchment_silver = 60,
		/obj/item/dream_material/parchment_gold = 30,
		/obj/item/dream_material/parchment_dream = 10
	)
