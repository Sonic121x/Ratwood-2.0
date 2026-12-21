/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter //thanks to ket for other abyssor clothing sprites
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT|ITEM_SLOT_CLOAK
	name = "雨幕长袍"
	desc = "层层轻薄布料制成的长袍，即便浸水\
	也不会过于沉重。\
	追随绘梦之道的阿比索尔信徒常穿此袍。\
	据说它以祂梦中的颜料染成，纹样宛若落雨。"
	body_parts_covered = CHEST|GROIN|ARMS|LEGS|VITALS
	icon_state = "rain"
	icon = 'icons/roguetown/clothing/special/abyssor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/abyssor.dmi'
	boobed = TRUE
	color = null
	r_sleeve_status = SLEEVE_NORMAL
	l_sleeve_status = SLEEVE_NORMAL

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/storage/concrete/roguetown/cloak)

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter_sea
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT|ITEM_SLOT_CLOAK
	name = "海潮长袍"
	desc = "层层轻薄布料制成的长袍，即便浸水\
	也不会过于沉重。\
	追随绘梦之道的阿比索尔信徒常穿此袍。\
	据说它以祂梦中的颜料染成，纹样宛若碧海波涛。"
	body_parts_covered = CHEST|GROIN|ARMS|LEGS|VITALS
	icon_state = "sea"
	icon = 'icons/roguetown/clothing/special/abyssor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/abyssor.dmi'
	boobed = TRUE
	color = null
	r_sleeve_status = SLEEVE_NORMAL
	l_sleeve_status = SLEEVE_NORMAL

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter_sea/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/storage/concrete/roguetown/cloak)

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_leader
	slot_flags = ITEM_SLOT_ARMOR|ITEM_SLOT_SHIRT|ITEM_SLOT_CLOAK
	name = "西尔维里克长袍"
	desc = "层层轻薄布料制成的长袍，即便浸水\
	也不会过于沉重。\
	追随绘梦之道的崇高阿比索尔信徒常穿此袍。\
	据说它以祂梦中的颜料染成，纹样描绘着祂梦中的悲苦。"
	body_parts_covered = CHEST|GROIN|ARMS|LEGS|VITALS
	icon_state = "leaderrobe"
	icon = 'icons/roguetown/clothing/special/abyssor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/abyssor.dmi'
	boobed = TRUE
	color = null
	r_sleeve_status = SLEEVE_NORMAL
	l_sleeve_status = SLEEVE_NORMAL

/obj/item/clothing/suit/roguetown/shirt/robe/abyssor_leader/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/storage/concrete/roguetown/cloak)

/obj/item/clothing/head/roguetown/roguehood/abyssor_painter
	name = "水银兜帽"
	desc = "阿比索尔信徒所戴的兜帽，缠成独特的螺旋状。他们到底怎么看得见路？\
	相传梦境中的万千颜料里，效力最强的一种形似水银。\
	在特定仪式完成后……这种兜帽能收拢银色颜料散发的烟气。"
	color = null
	icon_state = "silverhood"
	item_state = "silverhood"
	icon = 'icons/roguetown/clothing/special/abyssor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/abyssor.dmi'
	blocksound = SOFTHIT
	body_parts_covered = NECK|HAIR|EARS|HEAD
	armor = ARMOR_PADDED //gambeson for head
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	dynamic_hair_suffix = ""
	edelay_type = 1
	toggle_icon_state = TRUE
	max_integrity = 180
	salvage_result = /obj/item/natural/cloth
	salvage_amount = 1

/obj/item/clothing/head/roguetown/helmet/heavy/abyssor_painter
	name = "西尔维里克头盔"
	desc = "与配套的长袍一样，这件西尔维里克造物也能遮掩佩戴者的真容。\
	或许传言属实，神秘的阿比索尔之声借此遮住了异变得骇人至极的面孔。\
	又或许藏在下面的是个英俊却毫无威严的黑暗精灵，露了脸便有损绘梦师的威信。\
	它似乎没有梦行者的造物那般坚固。\
	不知为何，佩戴者竟能透过它看清外界，但这薄如鳞片的金属恐怕也因此难以护身。"
	icon = 'icons/roguetown/clothing/special/abyssor.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/onmob/abyssor.dmi'
	icon_state = "leaderhelm"
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	body_parts_covered = FULL_HEAD
	smeltresult = null
	// Given it's dream-metal, allows dreamwalkers to repair this... should they pilfer it.
	item_flags = DREAM_ITEM
	armor_class = ARMOR_CLASS_LIGHT
	max_integrity = ARMOR_INT_HELMET_HARDLEATHER
	armor = ARMOR_PADDED
	block2add = null
	var/sleek = FALSE

/obj/item/clothing/head/roguetown/helmet/heavy/abyssor_painter/attack_self(mob/user)
	..()
	sleek = !sleek
	to_chat(user, span_notice("你将[src][sleek ? "调成轻巧式样" : "调回原来的式样"]。"))
	update_icon()
	if(loc == user && ishuman(user))
		var/mob/living/carbon/human/human_user = user
		human_user.update_inv_head()

/obj/item/clothing/head/roguetown/helmet/heavy/abyssor_painter/build_worn_icon(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, icon/clip_mask)
	if(sleek)
		female = TRUE // the 'sleek' sprite is a _f sprite, but mob/living/carbon/human/update_inv_head always passes FALSE to 'female' and therefore never uses it!
	return ..()

/obj/item/rogueweapon/huntingknife/paint
	name = "梦绘小刀"
	desc = "颜料凝固成锋利的刀刃，制成了这把简朴实用的小刀。它似乎能与魔法颜料产生共鸣。"
	icon_state = "paint_dagger"
	icon = 'icons/roguetown/weapons/dream_weapons.dmi'
	item_state = "paint_dagger"
	COOLDOWN_DECLARE(enchant_cooldown)

/obj/item/rogueweapon/huntingknife/paint/attack_self(mob/user)
	. = ..()
	if(.)
		return TRUE

	if(!COOLDOWN_FINISHED(src, enchant_cooldown))
		var/time_left = COOLDOWN_TIMELEFT(src, enchant_cooldown) / (1 MINUTES)
		var/minutes_left = round(time_left, 0.1)
		to_chat(user, span_warning("[src]毫无反应。大约还要 [minutes_left] 分钟才能再次为它注入力量。"))
		return TRUE

	if(AddComponent(/datum/component/umbral_enchant, user))
		visible_message(span_purple("[src]泛起紫光，渗出一滴滴浓稠的颜料。"), span_purple("我手中的[src]开始渗出深渊颜料。"))
		COOLDOWN_START(src, enchant_cooldown, 2 MINUTES)
		return TRUE
	else
		to_chat(user, span_warning("[src]未能承受深渊附魔！"))
		return FALSE

/obj/item/rogueweapon/huntingknife/paint/examine(mob/user)
	. = ..()
	if(!COOLDOWN_FINISHED(src, enchant_cooldown))
		var/time_left = COOLDOWN_TIMELEFT(src, enchant_cooldown) / (1 MINUTES)
		var/minutes_left = round(time_left, 0.1)
		. += span_notice("它毫无反应。大约还要 [minutes_left] 分钟才能再次渗出颜料。")
	else
		. += span_notice("凝神注视它，似乎就能将深渊之力注入刀刃。")

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint
	name = "神圣画笔"
	desc = "大得滑稽的神圣画笔。钝头很适合用来打人，笔锋则能让阿比索尔的绘梦师施展奇迹。"
	icon_state = "brush"
	icon = 'icons/roguetown/weapons/dream_weapons64.dmi'
	item_state = "brush"
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff, /datum/intent/spear/cut, /datum/intent/spear/cut/glaive/sweep)
	alt_grips = list(/datum/alt_grip/painting)
	// Meant to be slightly better than a normal steel Qstaff, worse than silver/bsteel however.
	max_integrity = 225
	special = /datum/special_intent/ground_smash/paint_line

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal
	name = "神圣画笔"
	desc = "大得滑稽的神圣画笔。钝头很适合用来打人，笔锋则能让阿比索尔的绘梦师施展奇迹。"
	icon_state = "brush_heal"
	icon = 'icons/roguetown/weapons/dream_weapons64.dmi'
	item_state = "brush_heal"
	gripped_intents = list(/datum/intent/spear/bash/ranged/quarterstaff, /datum/intent/spear/thrust/quarterstaff, /datum/intent/spear/cut, /datum/intent/spear/cut/glaive/sweep)
	alt_grips = list(/datum/alt_grip/painting)
	// More defense oriented than the other one.
	force_wielded = 22
	max_integrity = 275
	special = /datum/special_intent/ground_smash/paint_line/healing

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	var/datum/intent/spear/cast/paint/paint_intent = user.used_intent
	if(!istype(paint_intent))
		return ..()
	paint_intent.start_painting(user, target, proximity_flag)

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	var/datum/intent/spear/cast/paint/paint_intent = user.used_intent
	if(!istype(paint_intent))
		return ..()
	paint_intent.start_painting(user, target, proximity_flag)

/obj/effect/spawner/lootdrop/roguetown/random_paint_staff
	icon_state = "cot"
	loot = list(
		/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint = 1,
		/obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal = 1
	)
	lootcount = 1

/datum/special_intent/ground_smash/paint_line
	name = "颜料浪潮"
	desc = "向下挥笔，深渊颜料向前直冲 6 格。命中的目标会失去平衡并减速。沿途留下尖刺墨汁，刺穿踏上去的人。"
	// 6 tiles straight ahead with 0.1s staggering
	tile_coordinates = list(
		list(0, 0, 0 SECONDS),
		list(0, 1, 0.1 SECONDS),
		list(0, 2, 0.2 SECONDS),
		list(0, 3, 0.3 SECONDS),
		list(0, 4, 0.4 SECONDS),
		list(0, 5, 0.5 SECONDS)
	)
	var/trail_type = /obj/effect/ink_trail/evil

/datum/special_intent/ground_smash/paint_line/healing
	desc = "向下挥笔，深渊颜料向前直冲 6 格。命中的目标会失去平衡并减速。沿途留下疗愈墨汁，即使与颜料不亲和的人也能得到治疗。"
	trail_type = /obj/effect/ink_trail/healing

/datum/special_intent/ground_smash/paint_line/apply_hit(turf/target_turf)
	. = ..()

	if(!isopenturf(target_turf))
		return

	var/obj/effect/ink_trail/old_trail = locate(/obj/effect/ink_trail) in target_turf
	if(old_trail)
		qdel(old_trail)

	var/obj/effect/ink_trail/trail = new trail_type(target_turf, howner)
	if(howner)
		trail.caster_ref = WEAKREF(howner)
		trail.duration = HAS_TRAIT(howner, TRAIT_INK_AFFINITY) ? 15 SECONDS : 8 SECONDS

/datum/alt_grip/painting
	name = "执笔姿势"
	two_handed = TRUE
	grip_intents = list(
		/datum/intent/spear/cast/paint/paint_harm,
		/datum/intent/spear/cast/paint/paint_heal,
		/datum/intent/spear/cast/paint/paint_restore
	)

/datum/intent/spear/cast/paint
	var/trail_type = /obj/effect/ink_trail/evil
	var/paint_delay = 2 SECONDS
	var/paint_cost = 25
	var/painting = FALSE

/datum/intent/spear/cast/paint/proc/start_painting(mob/living/user, atom/target, proximity_flag)
	if(painting || !proximity_flag)
		return
	var/turf/T = get_turf(target)
	if(!isopenturf(T))
		return
	painting = TRUE
	user.visible_message(span_notice("[user]开始用[masteritem]在地上作画。"), span_notice("我站定不动，开始在地上作画……"))
	var/completed = do_after(user, paint_delay)
	painting = FALSE
	if(!completed || !isopenturf(T))
		return
	user.stamina_add(paint_cost)
	var/obj/effect/ink_trail/old_trail = locate(/obj/effect/ink_trail) in T
	if(old_trail)
		qdel(old_trail)
	var/obj/effect/ink_trail/trail = new trail_type(T, user)
	trail.caster_ref = WEAKREF(user)
	trail.duration = HAS_TRAIT(user, TRAIT_INK_AFFINITY) ? 15 SECONDS : 8 SECONDS

/datum/intent/spear/cast/paint/paint_harm
	name = "尖刺笔触"
	icon_state = "inimpale"
	desc = "站定不动，在目标地格画出一滩尖刺墨汁。此举颇费体力，移动会中断作画。"
	trail_type = /obj/effect/ink_trail/evil

/datum/intent/spear/cast/paint/paint_heal
	name = "疗愈笔触"
	icon_state = "inbless"
	desc = "站定不动，在目标地格画出一滩疗愈墨汁。此举颇费体力，移动会中断作画。"
	trail_type = /obj/effect/ink_trail/healing

/datum/intent/spear/cast/paint/paint_restore
	name = "振奋笔触"
	icon_state = "insplash"
	desc = "站定不动，在目标地格画出一滩振奋墨汁。此举颇费体力，移动会中断作画。"
	trail_type = /obj/effect/ink_trail/invigorating

/obj/item/dream_material/parchment_abyssal
	name = "深渊羊皮纸"
	desc = "纸上刻着的文字打着旋儿，宛如一个个漩涡。"
	icon_state = "scroll"

/obj/item/dream_material/parchment_abyssal/attack_self(mob/user)
	. = ..()
	if(.)
		return TRUE

	if(!ishuman(user))
		return

	var/mob/living/carbon/human/human_user = user
	if(human_user.can_speak_in_language(/datum/language/abyssal))
		to_chat(human_user, span_warning("你已经能读懂[src]上的深渊文字了。"))
		return TRUE

	to_chat(human_user, span_purple("你开始研读卷轴，字句仿佛自行刻进了你的脑海。"))
	if(!do_after(human_user, 8 SECONDS))
		to_chat(human_user, span_warning("你研读卷轴时分了心。"))
		return TRUE

	human_user.grant_language(/datum/language/abyssal)
	to_chat(human_user, span_purple("研读深渊文字时，你突然听懂了深渊语那低沉的喉音。"))
	visible_message(span_notice("[human_user]研读着[src]，汲取卷轴中知识的一瞬间，双眼闪过一道光芒。"))
	qdel(src)
	return TRUE

/obj/item/dream_material/parchment_abyssal/examine(mob/user)
	. = ..()
	. += span_purple("使用此物即可破译上面的古老文字，学会深渊语。")

/obj/item/natural/worms/dream
	name = "彩绘鱼饵"
	desc = "如梦似幻的鱼饵，阿比索尔的神圣颜料在其上熠熠生辉。"
	baitpenalty = 5
	isbait = TRUE
	fishingMods = list(
		"commonFishingMod" = 0.8,
		"rareFishingMod" = 1.2,
		"treasureFishingMod" = 1.1,
		"trashFishingMod" = 0.5,
		"dangerFishingMod" = 1.2,
		"ceruleanFishingMod" = 0
	)
