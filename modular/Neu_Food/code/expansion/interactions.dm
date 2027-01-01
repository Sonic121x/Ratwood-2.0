// Foods this file makes by hand are listed for the Encyclopedia in code/modules/crafting/recipe_books/encyclopedia_hand_made.dm: keep that table in step.
// Foods in this folder that need more than a recipe datum to work.

/*	..................   Shared toppings   ................... */
/// Finishes a dish with a topping. Moves over its reagents and tastes, improves the fare, and uses the topping up. Returns TRUE on success.
/obj/item/reagent_containers/food/snacks/rogue/proc/apply_topping(obj/item/reagent_containers/food/snacks/topping, mob/living/user)
	if(!isturf(loc) || !(locate(/obj/structure/table) in loc))
		to_chat(user, span_warning("你得先把[src]放到桌上才能加配料。"))
		return FALSE
	update_cooktime(user)
	playsound(src, 'sound/foley/dropsound/food_drop.ogg', 40, TRUE, -1)
	if(!do_after(user, short_cooktime, target = src) || QDELETED(topping))
		return FALSE
	add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * 0.5)
	topping.reagents?.trans_to(src, topping.reagents.total_volume)
	if(length(topping.tastes))
		tastes = (tastes || list()) | topping.tastes
	foodtype |= topping.foodtype
	faretype = min(faretype + 1, FARE_LAVISH)
	qdel(topping)
	return TRUE

/*	..................   Cornmeal   ................... */
/obj/item/reagent_containers/powder/cornmeal
	gender = PLURAL
	list_reagents = list(/datum/reagent/floure = 1)
	volume = 1
	sellprice = 0
	/// Whether water was worked in, making it ready to knead.
	var/water_added = FALSE

/obj/item/reagent_containers/powder/cornmeal/throw_impact(atom/hit_atom, datum/thrownthing/thrownthing)
	new /obj/effect/decal/cleanable/food/flour(get_turf(src))
	..()
	qdel(src)

/obj/item/reagent_containers/powder/cornmeal/attackby(obj/item/attacking_item, mob/living/user, params)
	if(istype(attacking_item, /obj/item/reagent_containers) && wet_for_kneading(attacking_item, user))
		name = "湿玉米粉"
		desc = "金黄湿润，可以动手揉面了。"
		color = "#d9d0cb"
		water_added = TRUE
		return TRUE
	return ..()

/obj/item/reagent_containers/powder/cornmeal/attack_hand(mob/living/user)
	if(!water_added)
		return ..()
	playsound(src, 'modular/Neu_Food/sound/kneading_alt.ogg', 90, TRUE, -1)
	if(do_after(user, short_cooktime, target = src))
		add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT)
		var/was_held = user.is_holding(src)
		var/obj/item/new_dough = new /obj/item/reagent_containers/food/snacks/rogue/corndough_base(drop_location())
		qdel(src)
		if(was_held)
			user.put_in_hands(new_dough)

/// Works 10 units of water from a container into this item. Returns TRUE once the water is in.
/obj/item/reagent_containers/proc/wet_for_kneading(obj/item/reagent_containers/water_source, mob/living/user)
	if(!water_source.reagents?.has_reagent(/datum/reagent/water, 10))
		return FALSE
	if(!isturf(loc) || !(locate(/obj/structure/table) in loc))
		to_chat(user, span_notice("需要一张桌子……"))
		return FALSE
	update_cooktime(user)
	to_chat(user, span_notice("加好水了，现在该动手揉了……"))
	playsound(src, 'modular/Neu_Food/sound/splishy.ogg', 100, TRUE, -1)
	if(!do_after(user, short_cooktime, target = src) || !water_source.reagents.has_reagent(/datum/reagent/water, 10))
		return FALSE
	water_source.reagents.remove_reagent(/datum/reagent/water, 10)
	add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * 0.8)
	return TRUE

/*	..................   Bulgur   ................... */
/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw
	/// Whether water was added, making it ready to wash by hand.
	var/water_added = FALSE

/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw/attackby(obj/item/attacking_item, mob/living/user, params)
	if(!water_added && istype(attacking_item, /obj/item/reagent_containers) && wet_for_kneading(attacking_item, user))
		name = "湿碎麦粒"
		color = "#d9d0cb"
		water_added = TRUE
		return TRUE
	return ..()

/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw/attack_hand(mob/living/user)
	if(!water_added)
		return ..()
	playsound(src, 'modular/Neu_Food/sound/kneading_alt.ogg', 90, TRUE, -1)
	if(do_after(user, short_cooktime, target = src))
		add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * 0.8)
		new /obj/item/reagent_containers/food/snacks/rogue/bulgur_wet(loc)
		qdel(src)

/*	..................   Grilled corn   ................... */
/obj/item/reagent_containers/food/snacks/rogue/grilledcorn
	/// Whether butter was spread on it.
	var/buttered = FALSE

/obj/item/reagent_containers/food/snacks/rogue/grilledcorn/attackby(obj/item/attacking_item, mob/living/user, params)
	if(buttered || !istype(attacking_item, /obj/item/reagent_containers/food/snacks/butterslice))
		return ..()
	if(apply_topping(attacking_item, user))
		buttered = TRUE
		name = "黄油烤玉米"
		desc += "上面抹满了正在融化的黄油。"
		add_overlay("butterforcorn")
	return TRUE

/*	..................   Griddles   ................... */
/obj/item/reagent_containers/food/snacks/rogue/griddle
	/// Icon state of the syrup poured on top, if any. Only one kind fits.
	var/syrup_state
	/// Whether butter was melted on top.
	var/buttered = FALSE

/obj/item/reagent_containers/food/snacks/rogue/griddle/attackby(obj/item/attacking_item, mob/living/user, params)
	var/topping_state
	if(istype(attacking_item, /obj/item/reagent_containers/food/snacks/chocolate/slice))
		topping_state = "griddle_chocolatesyrup"
	else if(istype(attacking_item, /obj/item/reagent_containers/food/snacks/rogue/honey))
		topping_state = "griddle_honeysyrup"
	else if(istype(attacking_item, /obj/item/reagent_containers/food/snacks/butterslice))
		topping_state = "griddle_butter"
	if(!topping_state)
		return ..()
	var/is_butter = (topping_state == "griddle_butter")
	if(is_butter ? buttered : syrup_state)
		to_chat(user, span_warning("再好的东西也得适可而止。"))
		return TRUE
	if(!apply_topping(attacking_item, user))
		return TRUE
	if(is_butter)
		buttered = TRUE
	else
		syrup_state = topping_state
	// Butter always sits on top of the syrup
	cut_overlays()
	if(syrup_state)
		add_overlay(syrup_state)
	if(buttered)
		add_overlay("griddle_butter")
	return TRUE

/obj/item/reagent_containers/food/snacks/rogue/griddle/On_Consume(mob/living/eater)
	. = ..()
	if(syrup_state)
		eater.apply_status_effect(/datum/status_effect/buff/sweet)

/*	..................   Griddlewiener   ................... */
/obj/item/reagent_containers/food/snacks/rogue/foodbase/griddlewiener_raw
	name = "生松饼香肠串"
	desc = "裹上松饼面糊的香肠串，还得下油锅炸透。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddlewiener_step2"
	deep_fried_type = /obj/item/reagent_containers/food/snacks/rogue/griddlewiener

/*	..................   Challah   ................... */
/obj/item/reagent_containers/food/snacks/rogue/challah/update_icon()
	. = ..()
	icon_state = slices_num >= 2 ? "challah[min(slices_num, 4)]" : "challah_slice"

/*	..................   Westleach tar   ................... */
/obj/item/reagent_containers/food/snacks/grown/tar_brick/update_icon()
	. = ..()
	icon_state = slices_num >= 2 ? "tar_brick[min(slices_num, 4)]" : "tar_slice"

/*	..................   Huskbuns and saigaitas   ................... */
/// Smothers a dish in cocaumole or drowsbane jam, switching to the matching sprite. Returns TRUE if the item was a fitting spread.
/obj/item/reagent_containers/food/snacks/rogue/proc/smother(obj/item/spread, mob/living/user, state_suffix)
	var/spread_name
	var/new_state
	if(istype(spread, /obj/item/reagent_containers/food/snacks/rogue/cocaumole))
		spread_name = "椰果酱"
		new_state = "cocaudo_[state_suffix]"
	else if(istype(spread, /obj/item/reagent_containers/food/snacks/rogue/drowsbanejam))
		spread_name = "卓尔克星菇酱"
		new_state = "drowsbane_[state_suffix]"
	if(!spread_name)
		return FALSE
	if(icon_state != initial(icon_state))
		to_chat(user, span_warning("[src]已经抹满酱了。"))
		return TRUE
	if(apply_topping(spread, user))
		name = "抹满[spread_name]的[name]"
		icon_state = new_state
	return TRUE

/obj/item/reagent_containers/food/snacks/rogue/huskbun/attackby(obj/item/attacking_item, mob/living/user, params)
	if(smother(attacking_item, user, "huskbun"))
		return TRUE
	return ..()

/obj/item/reagent_containers/food/snacks/rogue/saigaita_cooked/attackby(obj/item/attacking_item, mob/living/user, params)
	if(smother(attacking_item, user, "lilsaiga"))
		return TRUE
	return ..()

/*	..................   Sun-crackers   ................... */
/obj/item/reagent_containers/food/snacks/rogue/chippile
	slices_num = 5
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/chip

/obj/item/reagent_containers/food/snacks/rogue/chippile/cocaumole
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/chip_cocaumole

/obj/item/reagent_containers/food/snacks/rogue/chippile/drowsbane
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/chip_drowsbane

/*	..................   Salad   ................... */
/obj/item/reagent_containers/food/snacks/rogue/salad
	name = "蔬菜沙拉"
	desc = "切好的新鲜蔬菜，农民和注重养生的贵族都很爱吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bowl"
	bitesize = 5
	dropshrink = 0.8
	foodtype = VEGETABLES
	faretype = FARE_NEUTRAL
	portable = FALSE
	rotprocess = SHELFLIFE_LONG
	trash = /obj/item/reagent_containers/glass/bowl
	tastes = list("新鲜卷心菜" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	/// Whether something was already scattered over the greens.
	var/topped = FALSE

/obj/item/reagent_containers/food/snacks/rogue/salad/Initialize(mapload)
	. = ..()
	add_overlay("salad_base")

/obj/item/reagent_containers/food/snacks/rogue/salad/attackby(obj/item/attacking_item, mob/living/user, params)
	/// Toppings and the overlay each one adds.
	var/static/list/salad_toppings = list(
		/obj/item/reagent_containers/food/snacks/rogue/preserved/onion_fried = "onion_salad",
		/obj/item/reagent_containers/food/snacks/rogue/preserved/potato_fried = "potato_salad",
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak/fried = "meat_salad",
		/obj/item/reagent_containers/food/snacks/grown/maize = "corn_salad",
		/obj/item/reagent_containers/food/snacks/rogue/grilledcorn = "corn_salad",
		/obj/item/reagent_containers/food/snacks/rogue/fruit/apple_sliced = "fruit_salad",
		/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced = "fruit_salad",
	)
	for(var/topping_type in salad_toppings)
		if(!istype(attacking_item, topping_type))
			continue
		if(topped)
			to_chat(user, span_warning("[src]已经加过配料了。"))
			return TRUE
		var/topping_name = attacking_item.name
		if(apply_topping(attacking_item, user))
			topped = TRUE
			name = "[name]配[topping_name]"
			add_overlay(salad_toppings[topping_type])
		return TRUE
	return ..()

/*	..................   Tarts and pies   ................... */
/obj/item/reagent_containers/food/snacks/rogue/raw_tart
	/// Icon state prefix of the filling overlay.
	var/overlay_state = "fill_tart"
	/// Colour of the glaze.
	var/glaze_color = "#ffffff"

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/Initialize(mapload)
	. = ..()
	add_overlay("[overlay_state]3")
	var/mutable_appearance/glaze = mutable_appearance(icon, "tartuncooked_glaze")
	glaze.color = glaze_color
	add_overlay(glaze)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/borowiki_pie_open
	name = "未封口的牛肝菌派"
	desc = "派底塞满了牛肝菌，还缺一层盖在上面的派皮。"
	icon = 'modular/Neu_Food/icons/raw/raw_pies.dmi'
	icon_state = "piebottom"
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/foodbase/borowiki_pie_open/Initialize(mapload)
	. = ..()
	add_overlay("fill_pot3")

/obj/item/reagent_containers/food/snacks/rogue/raw_pie/borowiki
	icon = 'modular/Neu_Food/icons/raw/raw_pies.dmi'
	icon_state = "pieuncooked"
	w_class = WEIGHT_CLASS_NORMAL
	cooked_smell = /datum/pollutant/food/pot_pie

/*	..................   Solyanka   ................... */
/obj/item/reagent_containers/food/snacks/rogue/solyanka_fixings
	name = "酸杂拌汤配料"
	desc = "切碎的肉干、番茄、柠檬和盐渍橄榄。丢进一锅沸水里就行。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mett_minced"
	color = "#e0a080"
	tastes = list("酸咸的肉" = 1)
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/*	..................   Cocaudo   ................... */
/obj/item/natural/cocaudo
	name = "椰果"
	desc = "一种奇特的异域蔬果，外壳硬得几乎敲不开。使劲砸几下应该就行。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaudo"
	dropshrink = 0
	throwforce = 15
	throw_range = 2
	force = 10
	resistance_flags = FIRE_PROOF
	obj_flags = CAN_BE_HIT
	w_class = WEIGHT_CLASS_NORMAL
	blade_dulling = DULLING_BASH
	max_integrity = 50
	destroy_sound = 'sound/foley/smash_rock.ogg'
	attacked_sound = 'sound/foley/hit_rock.ogg'

/obj/item/natural/cocaudo/deconstruct(disassembled)
	if(!disassembled)
		var/turf/drop_turf = get_turf(src)
		for(var/half in 1 to 2)
			new /obj/item/reagent_containers/food/snacks/rogue/veg/cocaudo_half(drop_turf)
	return ..()

/obj/item/reagent_containers/food/snacks/rogue/veg/cocaudo_half/attackby(obj/item/attacking_item, mob/living/user, params)
	if(!istype(attacking_item, /obj/item/kitchen/spoon))
		return ..()
	update_cooktime(user)
	playsound(src, 'sound/items/wood_sharpen.ogg', 100, TRUE, -1)
	to_chat(user, span_notice("正在挖出[src]的果肉……"))
	if(do_after(user, short_cooktime, target = src))
		var/turf/drop_turf = get_turf(src)
		new /obj/item/reagent_containers/glass/cup/cocaudo_husk(drop_turf)
		new /obj/item/seeds/cocaudo(drop_turf)
		new /obj/item/seeds/cocaudo(drop_turf)
		new /obj/item/reagent_containers/food/snacks/rogue/cocaumole(drop_turf)
		add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * 0.5)
		qdel(src)
	return TRUE

/obj/item/reagent_containers/glass/cup/cocaudo_husk
	name = "椰果壳"
	desc = "挖空了果肉的半个椰果，可以盛放液体。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaudo_empty"
	dropshrink = 1

/obj/item/trash/mangosteenshell
	name = "山竹壳"
	desc = "厚厚的山竹皮，里面已经空了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangosteen_shell"

/*	..................   Herbs and spices   ................... */
/obj/item/reagent_containers/powder/herbs
	name = "混合香料"
	desc = "一把捣碎后混在一起的香草和香辛料，用来给肉调味。"
	icon_state = "flour"
	gender = PLURAL
	volume = 1
	list_reagents = list(/datum/reagent/ash = 1)
	sellprice = 5
	color = "#afbfa3"

/*	..................   Drowsbane   ................... */
/datum/reagent/poison/drowsbane
	name = "卓尔克星菇精华"
	description = "火辣灼人的小红菇精华。黑暗精灵最好离它远点。"
	reagent_state = LIQUID
	color = "#810e0e"
	taste_description = "每一颗味蕾都被单独烤焦了"
	metabolization_rate = 0.1

/datum/reagent/poison/drowsbane/on_mob_life(mob/living/carbon/drinker)
	if(isdarkelf(drinker))
		drinker.adjustToxLoss(1)
		drinker.adjustOxyLoss(4)
	else if(volume > 5)
		drinker.adjustOxyLoss(1.5)
	if(prob(10))
		to_chat(drinker, span_warning("我的舌头像着了火一样！"))
		if(volume > 5)
			drinker.blur_eyes(2)
			drinker.emote("cough")
	return ..()
