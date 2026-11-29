/datum/action/cooldown/spell/z121/self/illusory_food
	name = "幻觉食物"
	desc = "在空手中随机变出一道可分两口品尝的五级佳肴，蛋糕、派和面包除外。滋味能舒缓心情，却填不饱肚子。五分钟后，剩下的食物便会消散。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "illusory_food"
	point_cost = 1
	spell_tier = 1
	primary_resource_cost = 1
	charge_time = 0
	cooldown_time = 30 SECONDS
	spell_requirements = SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN
	invocations = list("借一缕香，成一席宴。")
	invocation_type = INVOCATION_WHISPER
	spell_color = GLOW_COLOR_ARCANE
	glow_intensity = GLOW_INTENSITY_LOW
	var/static/list/dish_flavors = list(
		/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/dongpo = "肥肉入口即化，甜酱里透出一缕酒香。",
		/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/sixi = "一咬开酱香的外层，鲜甜肉汁便从松软的肉馅里渗出来。",
		/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/buddha_serving = "先尝到醇厚的肉汤，咽下后舌根还留着海味的鲜甜。",
		/obj/item/reagent_containers/food/snacks/grown/rogue/chocolate_spiced = "巧克力在舌尖化开，浓甜过后，香料留下一点辛意。",
	)

/datum/action/cooldown/spell/z121/self/illusory_food/proc/pick_dish()
	var/static/list/eligible_dishes
	if(isnull(eligible_dishes))
		eligible_dishes = list()
		var/list/excluded_types = typecacheof(list(
			/obj/item/reagent_containers/food/snacks/rogue/pie,
			/obj/item/reagent_containers/food/snacks/rogue/pieslice,
			/obj/item/reagent_containers/food/snacks/rogue/handpie,
			/obj/item/reagent_containers/food/snacks/rogue/bun,
			/obj/item/reagent_containers/food/snacks/rogue/cheesebun,
			/obj/item/reagent_containers/food/snacks/rogue/sandwich,
		))
		// 书形面包、十字面包及其切片、抹酱版本各自有独立类型，没有共同的面包父类。
		var/regex/bread_family = regex(@"/[a-z_]*(bread(slice)?|crossbun)(_|/|$)")
		for(var/obj/item/reagent_containers/food/snacks/dish as anything in subtypesof(/obj/item/reagent_containers/food/snacks))
			if(initial(dish.faretype) != FARE_LAVISH || excluded_types[dish])
				continue
			// 各口味蛋糕和切片使用专用图集；海鲜料理里的蟹饼使用独立图集。
			if(initial(dish.icon) == 'modular/Neu_Food/icons/cooked/cooked_cakes.dmi' || bread_family.Find("[dish]"))
				continue
			eligible_dishes += dish
	return length(eligible_dishes) ? pick(eligible_dishes) : null

/datum/action/cooldown/spell/z121/self/illusory_food/proc/find_serving_hand(mob/living/carbon/human/caster)
	if(caster.has_active_hand() && !caster.get_active_held_item())
		return caster.active_hand_index
	for(var/hand_index in caster.get_empty_held_indexes())
		if(caster.has_hand_for_held_index(hand_index))
			return hand_index
	to_chat(caster, span_warning("我得先腾出一只手来盛菜。"))
	return null

/datum/action/cooldown/spell/z121/self/illusory_food/before_cast(atom/cast_on)
	. = ..()
	if(. & SPELL_CANCEL_CAST)
		return
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || caster != cast_on || !find_serving_hand(caster))
		return . | SPELL_CANCEL_CAST

/datum/action/cooldown/spell/z121/self/illusory_food/z121_apply(atom/cast_on)
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || caster != cast_on)
		return FALSE
	var/hand_index = find_serving_hand(caster)
	if(!hand_index)
		return FALSE
	var/dish = pick_dish()
	if(!dish)
		to_chat(caster, span_warning("我没能唤出合适的佳肴。"))
		return FALSE
	var/obj/item/reagent_containers/food/illusory_food/meal = new(null, dish, dish_flavors[dish])
	if(!caster.put_in_hand(meal, hand_index))
		qdel(meal)
		to_chat(caster, span_warning("我没能腾出手，指间的香气散去了。"))
		return FALSE
	caster.visible_message(span_notice("[meal]在[caster]的掌心成形。"), span_notice("[meal]在我的掌心成形。"))
	return TRUE

// 与普通 snacks 分属不同类型，锅具、食谱和切分逻辑无法把幻象变成真食材。
/obj/item/reagent_containers/food/illusory_food
	name = "幻觉食物"
	desc = "魔力织出的佳肴，边缘透着微光。它能留下滋味，却无法果腹。"
	experimental_inhand = TRUE
	possible_item_intents = list(/datum/intent/food)
	reagent_flags = NONE
	volume = 0
	sellprice = 0
	var/bites_left = 2
	var/flavor

/obj/item/reagent_containers/food/illusory_food/Initialize(mapload, obj/item/reagent_containers/food/snacks/dish, dish_flavor)
	. = ..(mapload)
	if(!ispath(dish, /obj/item/reagent_containers/food/snacks))
		return INITIALIZE_HINT_QDEL
	name = "幻现的[initial(dish.name)]"
	icon = initial(dish.icon)
	icon_state = initial(dish.icon_state)
	color = initial(dish.color)
	w_class = initial(dish.w_class)
	flavor = dish_flavor
	if(!flavor)
		var/list/tastes = initial(dish.tastes)
		flavor = length(tastes) ? "我尝到了[pickweight(tastes)]，余味在舌尖萦绕。" : "[initial(dish.name)]的滋味在舌尖散开，令人回味。"
	QDEL_IN(src, 5 MINUTES)

/obj/item/reagent_containers/food/illusory_food/examine(mob/user)
	. = ..()
	. += span_notice("这是奢华佳肴的幻象，还能品尝[bites_left]口。")

/obj/item/reagent_containers/food/illusory_food/can_craft_with()
	return FALSE

/obj/item/reagent_containers/food/illusory_food/proc/can_take_bite(mob/living/carbon/eater, mob/living/user, silent = TRUE)
	if(QDELETED(src) || QDELETED(eater) || QDELETED(user) || eater.stat == DEAD || user.incapacitated() || user.get_active_held_item() != src)
		return FALSE
	if(user.cmode || user.used_intent?.type == INTENT_HARM || !canconsume(eater, user, silent))
		return FALSE
	if(user != eater)
		if(!user.Adjacent(eater))
			return FALSE
		var/obj/item/bodypart/head = eater.get_bodypart(BODY_ZONE_HEAD)
		if(eater.nutrition >= NUTRITION_LEVEL_FAT || (eater.cmode && head && !head.grabbedby))
			if(!silent)
				to_chat(user, span_warning("[eater]没能吃下这一口。"))
			return FALSE
	return TRUE

/obj/item/reagent_containers/food/illusory_food/attack(mob/living/target, mob/living/user)
	if(user.cmode || user.used_intent?.type == INTENT_HARM)
		return ..()
	if(!iscarbon(target) || !can_take_bite(target, user, FALSE))
		return FALSE
	if(target != user)
		target.visible_message(span_notice("[user]试着喂[target]吃一口[src]。"), span_notice("[user]试着喂我吃一口[src]。"))
		if(!do_mob(user, target, extra_checks = CALLBACK(src, PROC_REF(can_take_bite), target, user), double_progress = TRUE, can_move = FALSE))
			return FALSE
		if(!can_take_bite(target, user))
			return FALSE
		log_combat(user, target, "fed", src)

	bites_left--
	playsound(target, 'sound/misc/eat.ogg', 45, TRUE)
	target.visible_message(span_notice("[target]尝了一口[src]。"), ignored_mobs = list(target))
	to_chat(target, span_green(flavor))
	target.add_stress(/datum/stressevent/illusory_food)
	if(!bites_left)
		qdel(src)
	else if(user.client?.prefs.autoconsume && do_after(user, CLICK_CD_MELEE, target = target) && can_take_bite(target, user))
		INVOKE_ASYNC(src, PROC_REF(attack), target, user)
	return TRUE

/datum/stressevent/illusory_food
	stressadd = -2
	timer = 5 MINUTES
	desc = span_green("佳肴余味犹在，想起来就让人心情愉快。")
