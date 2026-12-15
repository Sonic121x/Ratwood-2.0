/// How much longer smoking takes than cooking the same food over a fire.
#define SMOKE_COOKING_TIME_MULTIPLIER 3

/*	..................   Smoker   ................... */
/obj/structure/smoker
	name = "熏炉"
	desc = "一座小巧可爱的木制熏炉，用柴火烟熏肉食。别误会，侏儒可不住在里面。"
	icon = 'modular/Neu_Food/icons/cookware/smoker.dmi'
	icon_state = "smoker"
	density = TRUE
	anchored = TRUE
	max_integrity = 100
	blade_dulling = DULLING_BASHCHOP
	destroy_sound = 'sound/combat/hits/onwood/destroyfurniture.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg', 'sound/combat/hits/onwood/woodimpact (2).ogg')
	/// Icon state prefix for this kind of smoker.
	var/base_state = "smoker"
	/// Most items that fit inside.
	var/max_food = 6
	/// Whether the door stands open.
	var/door_open = FALSE
	/// Whether there is a log inside to burn.
	var/has_log = FALSE
	/// Whether the log is burning.
	var/lit = FALSE
	/// The last person to handle the smoker. Their skill sets the speed, and they get the experience.
	var/datum/weakref/last_user_ref
	/// Progress of the current batch, in deciseconds.
	var/smoke_progress = 0

/obj/structure/smoker/wheeled
	name = "带轮熏炉"
	desc = "一座小巧可爱的木制熏炉，用柴火烟熏肉食。底下装了轮子，方便推着走。"
	icon_state = "w_smoker"
	base_state = "w_smoker"
	anchored = FALSE

/obj/structure/smoker/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/turf/drop_turf = get_turf(src)
	for(var/obj/item/hung_item in contents)
		hung_item.forceMove(drop_turf)
	last_user_ref = null
	return ..()

/obj/structure/smoker/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("左键点击打开炉门，右键点击关上炉门。")
	. += span_info("打开炉门，放入一根小原木并点燃，再挂入食物，最多可挂[max_food]份。")
	. += span_info("点火并关上炉门后，炉中的食物就会一同开始烟熏。每熏完一炉会耗尽一根原木。")

/obj/structure/smoker/examine(mob/user)
	. = ..()
	if(is_smoking())
		. += span_notice("烟缕从炉门缝里飘出。")
	else if(door_open)
		. += span_notice("炉中挂着[length(contents)]份食物，[has_log ? (lit ? "还有一根正在燃烧的原木" : "还有一根尚未点燃的原木") : "没有燃料"]。")

/obj/structure/smoker/update_icon()
	. = ..()
	cut_overlays()
	if(!door_open)
		icon_state = is_smoking() ? "[base_state]_smoking" : base_state
		return
	if(lit)
		icon_state = "[base_state]_burn"
	else
		icon_state = has_log ? "[base_state]_fuel" : "[base_state]_open"
	var/hook_offset = 0
	for(var/obj/item/hung_item in contents)
		var/mutable_appearance/hung_overlay = new(hung_item)
		hung_overlay.transform = matrix() * 0.35
		hung_overlay.pixel_x = -2 + hook_offset
		hung_overlay.pixel_y = -2
		hung_overlay.layer = FLOAT_LAYER
		hung_overlay.plane = FLOAT_PLANE
		add_overlay(hung_overlay)
		hook_offset++

/// Whether a batch is being smoked right now.
/obj/structure/smoker/proc/is_smoking()
	return !door_open && lit && length(contents)

/// Opens or shuts the door, starting or pausing the batch.
/obj/structure/smoker/proc/set_door(opened, mob/living/user)
	if(door_open == opened)
		return
	door_open = opened
	last_user_ref = WEAKREF(user)
	user.visible_message(span_notice("[user][opened ? "打开" : "关上"]了[src]的门。"))
	if(is_smoking())
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
	update_icon()

/// Average time the hung food needs, in deciseconds. Returns 0 if nothing inside can be smoked.
/obj/structure/smoker/proc/get_smoke_time()
	var/total_time = 0
	var/smokable_items = 0
	for(var/obj/item/reagent_containers/food/snacks/hung_food in contents)
		if(!hung_food.smoked_type)
			continue
		total_time += hung_food.cooktime || 10 SECONDS
		smokable_items++
	return smokable_items ? (total_time / smokable_items * SMOKE_COOKING_TIME_MULTIPLIER) : 0

/// Lights the log inside. Returns TRUE if it caught fire.
/obj/structure/smoker/proc/light_log()
	if(!door_open || !has_log || lit)
		return FALSE
	lit = TRUE
	update_icon()
	return TRUE

/obj/structure/smoker/fire_act(added, maxstacks)
	if(light_log())
		visible_message(span_notice("[src]里的燃料燃起来了！"))
		return
	return ..()

/obj/structure/smoker/attack_right(mob/user)
	. = ..()
	if(.)
		return
	set_door(FALSE, user)
	return TRUE

/obj/structure/smoker/attack_hand(mob/living/user, params)
	. = ..()
	if(.)
		return
	if(!door_open)
		set_door(TRUE, user)
		return TRUE
	if(!length(contents))
		to_chat(user, span_warning("[src]里什么也没挂。"))
		return TRUE
	var/obj/item/hung_item = contents[length(contents)]
	user.put_in_hands(hung_item)
	update_icon()
	return TRUE

/obj/structure/smoker/attackby(obj/item/attacking_item, mob/living/user, params)
	if(user.cmode)
		return ..()
	if(!door_open)
		set_door(TRUE, user)
		return TRUE
	last_user_ref = WEAKREF(user)
	if(istype(attacking_item, /obj/item/grown/log/tree/small))
		if(has_log)
			to_chat(user, span_warning("[src]里已经有一根原木了！"))
			return TRUE
		if(!user.transferItemToLoc(attacking_item, src))
			return TRUE
		qdel(attacking_item)
		has_log = TRUE
		smoke_progress = 0
		to_chat(user, span_notice("我往[src]里放了一根原木。"))
		update_icon()
		return TRUE
	if(attacking_item.get_temperature())
		if(!has_log)
			to_chat(user, span_warning("[src]里没有可供点燃的燃料！"))
		else if(light_log())
			user.visible_message(span_notice("[user]点燃了[src]里的原木。"))
		else
			to_chat(user, span_warning("[src]已经点着了！"))
		return TRUE
	if(!istype(attacking_item, /obj/item/reagent_containers/food/snacks))
		return ..()
	if(length(contents) >= max_food)
		to_chat(user, span_warning("[src]已经满了！"))
		return TRUE
	if(!user.transferItemToLoc(attacking_item, src))
		return TRUE
	playsound(src, 'sound/items/wood_sharpen.ogg', 50)
	user.visible_message(span_notice("[user]把[attacking_item]挂进了[src]。"))
	update_icon()
	return TRUE

/obj/structure/smoker/process()
	if(!is_smoking())
		return PROCESS_KILL
	var/mob/living/last_user = last_user_ref?.resolve()
	smoke_progress += SSobj.wait * get_cooktime_divisor(last_user?.get_skill_level(/datum/skill/craft/cooking)) * 0.5
	var/needed_time = get_smoke_time()
	if(needed_time && smoke_progress >= needed_time)
		finish_batch(last_user)

/// Turns everything that can be smoked into its smoked version and uses up the log.
/obj/structure/smoker/proc/finish_batch(mob/living/last_user)
	var/items_smoked = 0
	for(var/obj/item/reagent_containers/food/snacks/hung_food in contents)
		if(!hung_food.smoked_type)
			continue
		var/obj/item/reagent_containers/food/snacks/smoked_food = new hung_food.smoked_type(src)
		hung_food.initialize_cooked_food(smoked_food, 1)
		qdel(hung_food)
		items_smoked++
	if(last_user?.mind && items_smoked)
		last_user.mind.add_sleep_experience(/datum/skill/craft/cooking, last_user.STAINT * items_smoked * 0.5)
	has_log = FALSE
	lit = FALSE
	smoke_progress = 0
	visible_message(span_notice("[src]里飘出一阵浓郁的烟熏香气！"))
	update_icon()

/datum/crafting_recipe/roguetown/structure/smoker
	name = "熏炉"
	result = /obj/structure/smoker
	reqs = list(
		/obj/item/natural/wood/plank = 2,
		/obj/item/natural/stone = 1,
		/obj/item/rope = 1,
	)
	verbage_simple = "建造"
	verbage = "建造"
	skillcraft = /datum/skill/craft/carpentry
	craftdiff = 2

/datum/crafting_recipe/roguetown/structure/smoker/wheeled
	name = "带轮熏炉"
	result = /obj/structure/smoker/wheeled
	reqs = list(
		/obj/item/natural/wood/plank = 3,
		/obj/item/natural/stone = 1,
		/obj/item/rope = 2,
	)
	craftdiff = 3

#undef SMOKE_COOKING_TIME_MULTIPLIER
