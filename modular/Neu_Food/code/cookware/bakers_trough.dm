// Foods this file makes by hand are listed for the Encyclopedia in code/modules/crafting/recipe_books/encyclopedia_hand_made.dm: keep that table in step.
/*	..................   Baker's trough   ................... */
/obj/structure/bakers_trough
	name = "和面槽"
	desc = "面包师用来一次揉出许多面团的大木槽。要喂饱整个村子，一个个揉可来不及。"
	icon = 'modular/Neu_Food/icons/cookware/bakers_trough.dmi'
	icon_state = "through_empty"
	density = TRUE
	anchored = TRUE
	layer = TABLE_LAYER
	climbable = TRUE
	climb_offset = 10
	pass_flags = LETPASSTHROW
	resistance_flags = FLAMMABLE
	max_integrity = 70
	integrity_failure = 0.33
	destroy_sound = 'sound/combat/hits/onwood/destroyfurniture.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg', 'sound/combat/hits/onwood/woodimpact (2).ogg')
	blade_dulling = DULLING_BASHCHOP
	debris = list(/obj/item/grown/log/tree/small = 1)
	/// Handfuls of flour inside.
	var/flour_amount = 0
	/// Units of water inside.
	var/water_amount = 0
	/// Finished doughs inside.
	var/dough_amount = 0
	/// Most flour the trough can hold.
	var/max_flour = 40
	/// Most water the trough can hold.
	var/max_water = 200
	/// Flour used for each dough.
	var/flour_per_dough = 2
	/// Water used for each dough.
	var/water_per_dough = 10
	/// Time one dough takes to knead, before skill.
	var/base_knead_time = 2 SECONDS
	/// Whether someone is working the trough.
	var/busy = FALSE

/obj/structure/bakers_trough/examine(mob/user)
	. = ..()
	if(!flour_amount && !water_amount && !dough_amount)
		. += span_notice("槽里空空如也。")
		return
	if(flour_amount || water_amount)
		. += span_notice("槽里有[flour_amount]把面粉和[water_amount]打兰水。")
		var/water_short = floor(flour_amount / flour_per_dough) * water_per_dough - water_amount
		if(water_short > 0)
			. += span_warning("还需[water_short]打兰水才能把所有面粉揉成面团。")
	if(dough_amount)
		. += span_notice("有[dough_amount]个揉好的面团可以取出。")

/obj/structure/bakers_trough/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("用手加入面粉或直接从袋子里倒入面粉，然后加水。")
	. += span_info("空手左键点击，将面粉和水揉成面团。")
	. += span_info("右键点击，倒出面团和剩下的原料。")

/obj/structure/bakers_trough/update_icon()
	. = ..()
	cut_overlays()
	if(dough_amount)
		add_overlay("dough")
	else if(flour_amount)
		add_overlay(water_amount >= water_per_dough ? "wet_flour" : "flour")

/// How much more flour fits inside.
/obj/structure/bakers_trough/proc/flour_space_left()
	return max(0, max_flour - flour_amount - (dough_amount * flour_per_dough))

/// How much more water fits inside.
/obj/structure/bakers_trough/proc/water_space_left()
	return max(0, max_water - water_amount - (dough_amount * water_per_dough))

/// How many doughs can be kneaded from what is inside.
/obj/structure/bakers_trough/proc/available_dough_count()
	return min(floor(flour_amount / flour_per_dough), floor(water_amount / water_per_dough))

/// Uses up one handful of flour. Returns FALSE if there is no room for it.
/obj/structure/bakers_trough/proc/add_flour(obj/item/reagent_containers/powder/flour/added_flour)
	var/added_water = added_flour.water_added ? water_per_dough : 0
	if(!flour_space_left() || water_space_left() < added_water)
		return FALSE
	flour_amount++
	water_amount += added_water
	qdel(added_flour)
	return TRUE

/obj/structure/bakers_trough/attackby(obj/item/attacking_item, mob/living/user, params)
	if(user.cmode)
		return ..()
	if(busy)
		to_chat(user, span_warning("已经有人在用[src]了。"))
		return TRUE
	if(istype(attacking_item, /obj/item/reagent_containers/powder/flour))
		if(add_flour(attacking_item))
			to_chat(user, span_notice("我把面粉放进了[src]。"))
			update_icon()
		else
			to_chat(user, span_warning("[src]已经装满了。"))
		return TRUE
	if(istype(attacking_item, /obj/item/storage/roguebag))
		var/flour_added = 0
		var/flour_found = FALSE
		for(var/obj/item/reagent_containers/powder/flour/sack_flour in attacking_item.contents)
			flour_found = TRUE
			if(!add_flour(sack_flour))
				break
			flour_added++
		if(!flour_found)
			return ..()
		if(!flour_added)
			to_chat(user, span_warning("[src]已经装满了。"))
			return TRUE
		user.visible_message(span_notice("[user]把面粉倒进了[src]。"), span_notice("我往[src]里倒了[flour_added]把面粉。"))
		update_icon()
		return TRUE
	if(istype(attacking_item, /obj/item/reagent_containers))
		var/water_available = attacking_item.reagents?.get_reagent_amount(/datum/reagent/water)
		if(!water_available)
			return ..()
		var/water_to_add = min(water_space_left(), water_available)
		if(!water_to_add)
			to_chat(user, span_warning("[src]里已经加不下水了。"))
			return TRUE
		attacking_item.reagents.remove_reagent(/datum/reagent/water, water_to_add)
		water_amount += water_to_add
		playsound(src, 'modular/Neu_Food/sound/splishy.ogg', 100, TRUE, -1)
		to_chat(user, span_notice("我往[src]里倒了[water_to_add]打兰水。"))
		update_icon()
		return TRUE
	return ..()

/obj/structure/bakers_trough/attack_hand(mob/living/user, params)
	if(user.cmode)
		return ..()
	if(busy)
		to_chat(user, span_warning("已经有人在用[src]了。"))
		return TRUE
	var/dough_to_make = available_dough_count()
	if(!dough_to_make)
		to_chat(user, span_warning("[src]里至少得有[flour_per_dough]把面粉和[water_per_dough]打兰水才能揉面。"))
		return TRUE
	to_chat(user, span_notice("我开始在[src]里揉面。"))
	playsound(src, 'modular/Neu_Food/sound/kneading_alt.ogg', 90, TRUE, -1)
	busy = TRUE
	var/knead_time = base_knead_time * dough_to_make / get_cooktime_divisor(user.get_skill_level(/datum/skill/craft/cooking))
	if(do_after(user, knead_time, target = src))
		flour_amount -= dough_to_make * flour_per_dough
		water_amount -= dough_to_make * water_per_dough
		dough_amount += dough_to_make
		add_sleep_experience(user, /datum/skill/craft/cooking, user.STAINT * dough_to_make)
		user.visible_message(span_notice("[user]揉好了[src]里的面团。"), span_notice("我揉好了[src]里的面团。"))
		update_icon()
	busy = FALSE
	return TRUE

/obj/structure/bakers_trough/attack_right(mob/user)
	. = ..()
	if(.)
		return
	if(busy)
		to_chat(user, span_warning("已经有人在用[src]了。"))
		return TRUE
	if(!flour_amount && !water_amount && !dough_amount)
		to_chat(user, span_warning("[src]已经空了。"))
		return TRUE
	user.visible_message(span_notice("[user]开始倒空[src]。"), span_notice("我开始倒空[src]。"))
	playsound(src, 'modular/Neu_Food/sound/kneading.ogg', 100, TRUE, -1)
	busy = TRUE
	if(do_after(user, 3 SECONDS, target = src))
		empty_trough()
	busy = FALSE
	return TRUE

/// Drops the dough and leftover flour on the floor. Leftover water is lost.
/obj/structure/bakers_trough/proc/empty_trough()
	var/turf/drop_turf = get_turf(src)
	for(var/dough_index in 1 to dough_amount)
		new /obj/item/reagent_containers/food/snacks/rogue/dough(drop_turf)
	for(var/flour_index in 1 to flour_amount)
		new /obj/item/reagent_containers/powder/flour(drop_turf)
	flour_amount = 0
	water_amount = 0
	dough_amount = 0
	update_icon()

/datum/crafting_recipe/roguetown/structure/bakers_trough
	name = "和面槽"
	result = /obj/structure/bakers_trough
	reqs = list(/obj/item/grown/log/tree/small = 2)
	verbage_simple = "建造"
	verbage = "建造"
	skillcraft = /datum/skill/craft/carpentry
	craftdiff = SKILL_LEVEL_NOVICE
