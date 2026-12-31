/datum/crafting_recipe/roguetown/survival/z121_cuisine_board
	display_category = ITEM_CAT_DECORATION
	name = "信义菜板（1 根小圆木）"
	category = "家居"
	result = /obj/item/kitchen/z121_cuisine_board
	reqs = list(/obj/item/grown/log/tree/small = 1)

/datum/crafting_recipe/roguetown/survival/z121_cuisine_board/build_display_cache()
	..()
	// 制作面板按缓存分组显示；这里与配方书的家居栏使用同一名称。
	cached_category = category

/obj/item/kitchen/z121_cuisine_board
	name = "信义菜板"
	desc = "一块厚实的木菜板，板边留着几道浅浅的刀痕。放在桌上，用主料点菜板选菜，再用工具和配料点菜板。留在菜板上的食材会保持当前的新鲜度。空手点击可取回食材。"
	icon = 'modular_z121/icon/food.dmi'
	icon_state = "xinyi_cutting_board"
	grid_width = 64
	grid_height = 32
	w_class = WEIGHT_CLASS_NORMAL
	drop_sound = 'sound/foley/dropsound/wooden_drop.ogg'
	var/obj/item/reagent_containers/food/snacks/food
	var/datum/z121_cuisine_preparation_recipe/recipe
	var/busy = FALSE

/obj/item/reagent_containers/food/snacks/process()
	if(istype(loc, /obj/item/kitchen/z121_cuisine_board))
		return
	return ..()

/obj/item/kitchen/z121_cuisine_board/update_overlays()
	. = ..()
	if(!QDELETED(food))
		var/mutable_appearance/topping = mutable_appearance(food.icon, food.icon_state)
		topping.color = food.color
		topping.transform = matrix().Scale(0.65, 0.65)
		topping.appearance_flags |= PIXEL_SCALE
		topping.pixel_y = 2
		. += topping

/obj/item/kitchen/z121_cuisine_board/Exited(atom/movable/gone, atom/newloc)
	. = ..()
	if(gone == food)
		food = null
		recipe = null
		update_icon()

/obj/item/kitchen/z121_cuisine_board/Destroy()
	var/turf/drop_turf = get_turf(src)
	if(drop_turf && !QDELETED(food))
		food.forceMove(drop_turf)
	return ..()

/obj/item/kitchen/z121_cuisine_board/proc/can_work(mob/living/user, obj/item/held)
	return !QDELETED(src) && !QDELETED(user) && !user.stat && !user.cmode && !QDELETED(held) && user.get_active_held_item() == held && isturf(loc) && user.Adjacent(src) && (locate(/obj/structure/table) in loc)

/obj/item/kitchen/z121_cuisine_board/proc/usable_food(obj/item/reagent_containers/food/snacks/base)
	if(!z121_cuisine_fresh(base))
		return FALSE
	if(istype(base, /obj/item/reagent_containers/food/snacks/rogue))
		var/obj/item/reagent_containers/food/snacks/rogue/rogue_food = base
		if(rogue_food.active_recipe)
			return FALSE
	if(base.z121_requires_bowl)
		var/obj/item/reagent_containers/glass/bowl/bowl = base.trash
		return istype(bowl) && !QDELETED(bowl) && bowl.loc == base && !bowl.reagents.total_volume
	return TRUE

/obj/item/kitchen/z121_cuisine_board/proc/load_food(obj/item/reagent_containers/food/snacks/base, mob/living/user)
	if(!istype(base) || !usable_food(base))
		to_chat(user, span_warning("请使用新鲜完整、尚未用于其他配方的主料，或取来可以续做的半成品。"))
		return
	var/datum/z121_cuisine_preparation_recipe/choice
	if(istype(base, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation))
		var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation/prep = base
		choice = prep.preparation_recipe
	else
		var/list/options = list()
		for(var/path in GLOB.z121_cuisine_recipes)
			var/datum/z121_cuisine_preparation_recipe/candidate = GLOB.z121_cuisine_recipes[path]
			if(base.type == candidate.base_type && (!candidate.requires_knowledge || HAS_TRAIT(user, TRAIT_Z121_CUISINE)))
				options[candidate.dish_name] = candidate
		if(length(options) == 1)
			choice = options[options[1]]
		else if(length(options) > 1)
			var/label = tgui_input_list(user, "用[base]做什么菜？", name, options)
			if(isnull(label))
				return
			choice = options[label]
	if(!can_work(user, base) || food || busy || user.doing || !usable_food(base))
		return
	if(!choice || (choice.requires_knowledge && !HAS_TRAIT(user, TRAIT_Z121_CUISINE)))
		to_chat(user, span_warning("你还没有学会用这份主料做的信义菜谱。"))
		return
	if(!user.transferItemToLoc(base, src))
		return
	food = base
	recipe = choice
	update_icon()
	to_chat(user, span_notice(step_hint()))

/obj/item/kitchen/z121_cuisine_board/proc/current_step()
	var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation/prep = food
	return recipe.steps[istype(prep) ? prep.preparation_step : 1]

/obj/item/kitchen/z121_cuisine_board/proc/amount_needed(list/step)
	var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation/prep = food
	return step["amount"] - (istype(prep) ? prep.preparation_reagent_amount : 0)

/obj/item/kitchen/z121_cuisine_board/proc/step_hint()
	if(!recipe)
		if(istype(food, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw))
			return "[food]已经备好，空手点击菜板取出下锅。"
		return "[food]已经做好，空手点击菜板取出。"
	var/list/step = current_step()
	var/hint = "正在做[recipe.dish_name]，下一步需[step["text"]]。"
	if(step["kind"] == "reagent")
		hint += "还需[amount_needed(step)]单位。"
	return hint

/obj/item/kitchen/z121_cuisine_board/examine(mob/user)
	. = ..()
	if(food)
		. += span_notice(step_hint())

/obj/item/kitchen/z121_cuisine_board/attack_hand(mob/user)
	if(!food || !isliving(user) || !isturf(loc))
		return ..()
	if(!busy && !user.stat && user.Adjacent(src) && !user.get_active_held_item())
		user.put_in_active_hand(food)
	return TRUE

/obj/item/kitchen/z121_cuisine_board/attackby(obj/item/I, mob/living/user, params)
	if(user.cmode)
		return ..()
	if(!can_work(user, I))
		to_chat(user, span_warning("先把信义菜板放在身旁的桌上。"))
		return TRUE
	if(busy || user.doing)
		return TRUE
	if(!food)
		load_food(I, user)
		return TRUE
	if(!recipe)
		to_chat(user, span_notice(step_hint()))
		return TRUE
	var/list/step = current_step()
	if(!step_valid(user, I, food, step))
		to_chat(user, span_warning("请确认食材新鲜完整，且你熟悉这道菜的做法。[step_hint()]"))
		return TRUE
	var/obj/item/reagent_containers/food/snacks/base = food
	busy = TRUE
	var/success = do_after(user, get_cooking_do_time(user, step["time"]), target = src, extra_checks = CALLBACK(src, PROC_REF(step_valid), user, I, base, step))
	if(QDELETED(src))
		return TRUE
	if(success && step_valid(user, I, base, step))
		apply_step(user, I, step)
	busy = FALSE
	return TRUE

/obj/item/kitchen/z121_cuisine_board/proc/step_valid(mob/living/user, obj/item/I, obj/item/reagent_containers/food/snacks/base, list/step)
	if(!can_work(user, I) || food != base || !usable_food(base) || base.loc != src || !recipe || current_step() != step)
		return FALSE
	if(recipe.requires_knowledge && !HAS_TRAIT(user, TRAIT_Z121_CUISINE))
		return FALSE
	var/amount = step["amount"]
	if(step["kind"] == "reagent" && istype(base, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation))
		amount = min(amount_needed(step), I.reagents?.get_reagent_amount(step["item"]) || 0)
		if(amount <= 0)
			return FALSE
	return z121_cuisine_ingredient_check(I, step["item"], step["kind"], amount)

/obj/item/kitchen/z121_cuisine_board/proc/apply_step(mob/living/user, obj/item/I, list/step)
	var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_preparation/prep = food
	if(!istype(prep))
		prep = new(src)
		prep.preparation_recipe = recipe
		prep.name = recipe.prep_name
		prep.icon_state = recipe.prep_icon
		prep.z121_requires_bowl = recipe.keeps_bowl
		if(recipe.prep_cooked)
			prep.eat_effect = null
		if(step["kind"] == "bowl")
			if(!user.transferItemToLoc(I, prep))
				qdel(prep)
				return
			prep.trash = I
		var/obj/item/reagent_containers/food/snacks/base = food
		z121_cuisine_transfer(base, prep)
		food = prep
		qdel(base)
	if(step["kind"] == "reagent")
		var/amount = min(amount_needed(step), I.reagents.get_reagent_amount(step["item"]))
		I.reagents.remove_reagent(step["item"], amount)
		prep.preparation_reagent_amount += amount
		if(amount_needed(step) > 0)
			to_chat(user, span_notice("你添入了[amount]单位。[step_hint()]"))
			return
		prep.preparation_reagent_amount = 0
	else if(step["kind"] == "food")
		z121_cuisine_transfer(I, prep)
		qdel(I)
	if(step["icon"])
		prep.icon_state = step["icon"]
	if(step["name"])
		prep.name = step["name"]
	prep.preparation_step++
	if(prep.preparation_step > length(recipe.steps))
		var/obj/item/reagent_containers/food/snacks/result = new recipe.result_type(src)
		// 洗净的米自带 1 单位生面粉。米粒加工完再扣除，保留另加的成分和污染。
		if(recipe.base_type == /obj/item/reagent_containers/food/snacks/rogue/ricewet)
			prep.reagents.remove_reagent(/datum/reagent/floure, 1)
		z121_cuisine_transfer(prep, result, TRUE)
		food = result
		recipe = null
		qdel(prep)
	update_icon()
	if(user.mind)
		add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * 0.5)
	to_chat(user, span_notice(step_hint()))
