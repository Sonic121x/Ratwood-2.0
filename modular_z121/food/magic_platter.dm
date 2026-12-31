// 仅由管理员生成。售价设为零，避免进入贤者之石的造物清单。
/obj/item/cooking/platter/magic
	name = "神奇餐盘"
	desc = "一只温热的金盘。盘沿刻着一行小字：“愿来客永不空腹。”"
	icon_state = "platter_gold"
	sellprice = 0
	possible_item_intents = list(/datum/intent/food)
	var/obj/item/serving
	var/mutable_appearance/serving_image

/obj/item/cooking/platter/magic/get_mechanics_examine(mob/user)
	return list(
		span_info("手持空盘点击使用，随机变出一人份料理。吃完或取走后，立刻就能再用。"),
		span_info("手持餐盘点击自己即可进食。切换到空手，右键点击餐盘可取走食物。汤粥请先取碗。"),
		span_info("变出的食物离盘后也不会自然腐烂，但仍会受到腐朽之咒和虫害的影响。"),
	)

/obj/item/cooking/platter/magic/attack_self(mob/user)
	if(user.get_active_held_item() != src || user.incapacitated())
		return FALSE
	if(length(contents))
		to_chat(user, span_notice("盘中还有[contents[1]]。吃完或切换到空手右键取走后，才能再用。"))
		return TRUE

	// 仅在首次使用时构建菜单，避免把整份清单编入全局初始化过程。每种料理各占一项。
	var/static/list/menu
	if(isnull(menu))
		menu = meal_menu() | special_menu() | soup_menu()
	var/dish_type = pick(menu)
	if(ispath(dish_type, /datum/reagent/consumable/soup))
		serving = make_soup(dish_type)
	else
		serving = make_meal(dish_type)
	if(QDELETED(serving))
		to_chat(user, span_warning("盘中的微光一闪而逝，没能变出料理。"))
		return TRUE
	update_icon()
	playsound(src, 'sound/foley/dropsound/food_drop.ogg', 40, TRUE, -1)
	to_chat(user, span_notice("金光一闪，盘中出现了[serving]。"))
	return TRUE

/obj/item/cooking/platter/magic/proc/make_meal(dish_type)
	var/obj/item/reagent_containers/food/snacks/meal = new dish_type(src)
	// 烹饪通常在成品初始化后才加入额外营养。
	if(length(meal.bonus_reagents))
		meal.reagents.add_reagent_list(meal.bonus_reagents)

	// 这两道熟肉从生肉继承了切出生培根或生肉糜的路径，本身就是一人份。
	if(istype(meal, /obj/item/reagent_containers/food/snacks/rogue/meat/fatty/roast) || istype(meal, /obj/item/reagent_containers/food/snacks/rogue/meat/spider/fried))
		meal.slices_num = 0
		meal.slice_path = null
	else if(meal.slices_num > 1 && meal.slice_path)
		// 只生成一片，沿用原菜的分量、馅料、名称和种族饮食判定。
		var/obj/item/reagent_containers/food/snacks/slice = new meal.slice_path(src)
		meal.initialize_slice(slice, meal.reagents.total_volume / meal.slices_num)
		qdel(meal)
		meal = slice

	// 熟甲虫肉继承了生肉的进食惩罚，仅对餐盘生成的熟食去掉这一项。
	if(meal.type == /obj/item/reagent_containers/food/snacks/rogue/meat/steak/beetle/cooked && meal.eat_effect == /datum/status_effect/debuff/uncookedfood)
		meal.eat_effect = null
	if(istype(meal, /obj/item/reagent_containers/food/snacks/rogue/timesoldier/ferenchow))
		var/obj/item/reagent_containers/food/snacks/rogue/timesoldier/ferenchow/can = meal
		can.opened = TRUE
		can.icon_state = "ferenchow_open"

	meal.bitecount = 0
	meal.z121_magic_serving = TRUE
	meal.rotprocess = FALSE
	STOP_PROCESSING(SSobj, meal)
	return meal

// 普通摆盘会改写额外营养和品质。魔法生成的料理仅复制外观，取走后仍保留原样。
/obj/item/cooking/platter/magic/update_icon()
	if(!serving)
		return ..()
	if(serving_image)
		cut_overlay(serving_image)
	serving_image = new
	serving_image.appearance = serving.appearance
	serving_image.layer = FLOAT_LAYER
	serving_image.plane = FLOAT_PLANE
	serving_image.transform = matrix().Scale(0.8, 0.8)
	serving_image.pixel_x = 0
	serving_image.pixel_y = 3
	add_overlay(serving_image)
	name = "[initial(name)]（[serving.name]）"

/obj/item/cooking/platter/magic/attack(mob/living/target, mob/living/user, def_zone)
	if(istype(serving, /obj/item/reagent_containers/glass/bowl))
		to_chat(user, span_notice("我得先切换到空手，右键点击餐盘取下汤碗。"))
		return
	return ..()

/obj/item/cooking/platter/magic/attack_right(mob/user)
	if(!serving)
		return ..()
	if(user.get_active_held_item())
		to_chat(user, span_warning("我得先空出一只手。"))
		return
	var/obj/item/dish = serving
	if(user.put_in_active_hand(dish))
		to_chat(user, span_notice("我从[initial(name)]上取下了[dish]。"))

/obj/item/cooking/platter/magic/Exited(atom/movable/gone, atom/newloc)
	. = ..()
	if(gone != serving)
		return
	serving = null
	cut_overlay(serving_image)
	serving_image = null
	name = initial(name)
	// 吃完时原食物会先在盘中留下空罐、沙拉碗或木棍，再移入空域。
	if(QDELETED(gone))
		for(var/obj/item/leftover in src)
			if(leftover != gone)
				leftover.forceMove(get_turf(src))

// 仅标记生成的实例，不修改同类普通食物的保质期或强制腐烂效果。
/obj/item/reagent_containers/food/snacks
	var/z121_magic_serving = FALSE

// 手馅饼咬第一口后会重设保质期并延迟调用此过程。
/obj/item/reagent_containers/food/snacks/begin_rotting()
	if(z121_magic_serving)
		rotprocess = FALSE
		return
	return ..()

// 拆开口粮会将保质期恢复到该类型的初始值。
/obj/item/ration/attack_self(mob/user)
	var/obj/item/reagent_containers/food/snacks/wrapped = food
	. = ..()
	if(!QDELETED(wrapped) && wrapped.z121_magic_serving)
		wrapped.rotprocess = FALSE
