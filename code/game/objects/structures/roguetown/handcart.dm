/obj/structure/handcart
	name = "手推车"
	desc = "一辆用结实木材制成的简单而可靠的手推车，提供适中的储物空间，是搬运货物的实用之选。"
	icon = 'icons/roguetown/misc/structure.dmi'
	density = TRUE
	max_integrity = 600
	anchored = FALSE
	climbable = TRUE
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg', 'sound/combat/hits/onwood/woodimpact (2).ogg')
	break_sound = 'sound/combat/hits/onwood/destroywalldoor.ogg'

	/// A list of all the items and mobs currently stored in the cart. This is used to determine the current capacity of the cart and to display the contents when examined.
	var/list/stuff_shit = list()
	
	/// If true, the handcart is made of metal and can be repaired with metal repair kits. If false, it is made of wood and can be repaired with structure repair kits.
	var/is_metal_handcart = FALSE

	/// The current amount of weight in the cart. This is calculated based on the weight of the items and mobs inside the cart, as well as any upgrades that have been installed.
	var/current_capacity = 0
	
	/// arbitrary maximum amount of weight allowed in the cart before it says fuck off
	var/maximum_capacity = 60

	/// The arbitrary weight for any thing of a mob and living variety
	var/arbitrary_living_creature_weight = 10

	/// This is the carts upgrade level, capacity increases with upgrade level
	var/upgrade_level = 0

	/// A list of upgrades installed in the cart. This is used to determine the current capacity of the cart when an upgrade is added or removed.
	var/list/upgrades = list()

	/// The number of upgrade slots available for this cart. If the cart has no upgrade slots, it cannot be upgraded.
	var/upgrade_slot_count = 1

	/// A list of structures that can be loaded into the cart. This is used to determine if a structure can be added to the cart or not. If a structure is not in this list, it cannot be added to the cart.
	var/list/cartloadable_structures = list(/obj/structure/fermentation_keg, /obj/structure/closet/crate/chest)

	/// The arbitrary weight for any structure that is allowed to be loaded into the cart. This is used to calculate the current capacity of the cart when a structure is added or removed.
	var/structure_weight = 20

	/// If false, the cart cannot be upgraded. If true, it can be upgraded.
	var/can_upgrade = TRUE

	/// Icon state for empty cart
	var/cart_empty_state = "cart-empty"

	/// Icon state for full cart
	var/cart_full_state = "cart-full"

	facepull = FALSE // If true, the cart will face the direction of the user when they interact with it. If false, the cart will not change its facing direction when interacted with.

	throw_range = 1 // The range at which the cart can be thrown. This is used to determine how far the cart can be thrown when the user throws it. The default value is 1, which means the cart can be thrown to an adjacent tile.

/obj/structure/handcart/bronze
	name = "青铜手推车"
	desc = "一辆用青铜制成的宽敞手推车，储物空间充足，还留有升级余地。"
	icon = 'icons/roguetown/misc/reinforcedhandcart.dmi'
	cart_empty_state = "cart_bronze"
	cart_full_state = "cart_bronze_full"
	max_integrity = 800
	maximum_capacity = 240
	climbable = TRUE
	is_metal_handcart = TRUE
	attacked_sound = list('sound/combat/hits/onmetal/metalimpact (2).ogg', 'sound/combat/hits/onmetal/metalimpact (1).ogg')
	break_sound = 'sound/combat/hits/onmetal/sheet (1).ogg'
	throw_range = 1

/obj/structure/handcart/iron
	name = "铁制手推车"
	desc = "一辆用耐久铁材锻成的结实手推车，储物空间比木制版本略大。"
	icon = 'icons/roguetown/misc/reinforcedhandcart.dmi'
	cart_empty_state = "cart_iron"
	cart_full_state = "cart_iron_full"
	max_integrity = 1200
	maximum_capacity = 65
	climbable = TRUE
	is_metal_handcart = TRUE
	attacked_sound = list('sound/combat/hits/onmetal/metalimpact (2).ogg', 'sound/combat/hits/onmetal/metalimpact (1).ogg')
	break_sound = 'sound/combat/hits/onmetal/sheet (1).ogg'
	throw_range = 1

/obj/structure/handcart/steel
	name = "钢制手推车"
	desc = "一辆用钢材制成的格外耐久的手推车，储物容量比铁制型号更大。"
	icon = 'icons/roguetown/misc/reinforcedhandcart.dmi'
	cart_empty_state = "cart_steel"
	cart_full_state = "cart_steel_full"
	max_integrity = 2000
	maximum_capacity = 260
	upgrade_slot_count = 2
	climbable = TRUE
	is_metal_handcart = TRUE
	attacked_sound = list('sound/combat/hits/onmetal/metalimpact (2).ogg', 'sound/combat/hits/onmetal/metalimpact (1).ogg')
	break_sound = 'sound/combat/hits/onmetal/sheet (1).ogg'
	throw_range = 1

/obj/effect/decal/cleanable/debris/handcart/metal
	name = "金属碎屑"
	icon = 'icons/effects/debris.dmi'
	icon_state = "tiny"

/obj/effect/decal/cleanable/debris/handcart/wood
	name = "木屑"
	icon = 'icons/effects/debris.dmi'
	icon_state = "paper_shreds"

/obj/structure/handcart/examine(mob/user)
	. = ..()
	if(Adjacent(user))
		. += span_info("<font color='#FFFFFF'>容量：[current_capacity]/[maximum_capacity]。</font>")
		if(length(stuff_shit))
			. += span_info("<font color='#FFFFFF'>其中装有：[counting_english_list(stuff_shit)]</font>")
	if(length(upgrades)) /// A list of descriptions for the upgrades installed in the cart. This is used to display the upgrades when the cart is examined.
		var/list/upgrade_descriptions = list()
		for(var/obj/item/roguegear/wood/cog as anything in upgrades)
			upgrade_descriptions += "[icon2html(cog, user)] <b>[cog.name]</b>"
		if(length(upgrades) == 1)
			. += span_smallnotice("已安装[upgrade_descriptions[1]]升级。")
		else
			. += span_smallnotice("已安装[english_list(upgrade_descriptions)]升级。")

/obj/structure/handcart/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("空手左键点击手推车，可一次取出一件物品。")
	. += span_info("左键拖拽一件物品到手推车上，可把该格子上的所有物品都存入车中；对倒地的生物逐一重复此操作可将其放入车中，此外你自己也能进入车中。")
	. += span_info("空手右键点击手推车，可把所有内容物倾倒到它所在的格子上。")
	. += span_info("手持物品左键点击手推车，可把该物品存入车中。")
	. += span_info("中键点击手推车，可把车所在格子上的所有物品都存入车中。")
	if(is_metal_handcart)
		. += span_info("手持装甲板或金属废料工具包左键点击可修理此车，也可以手持锤子左键点击修理；右键点击可收起锤子。")
	else
		. += span_info("手持建筑修理工具包左键点击可修理此车。手持锤子左键点击也可修理；右键点击可收起锤子。")

/obj/structure/handcart/Initialize(mapload)
	if(mapload)		// if closed, any item at the crate's loc is put in the contents
		addtimer(CALLBACK(src, PROC_REF(take_contents)), 0)
	. = ..()
	update_icon()

/obj/structure/handcart/container_resist(mob/living/user)
	var/atom/L = drop_location()
	for(var/atom/movable/AM in stuff_shit)
		if(AM == user)
			remove_from(AM)
			AM.forceMove(L)
			break

/obj/structure/handcart/dump_contents()
	var/atom/L = drop_location()
	var/list/cart_contents = stuff_shit.Copy()
	for(var/atom/movable/AM as anything in cart_contents)
		remove_from(AM)
		AM.forceMove(L)
	stuff_shit = list()
	current_capacity = 0
	update_icon()

/obj/structure/handcart/Destroy()
	var/turf/debris_turf = get_turf(src)
	if(debris_turf)
		if(is_metal_handcart)
			new /obj/effect/decal/cleanable/debris/handcart/metal(debris_turf)
		else
			new /obj/effect/decal/cleanable/debris/handcart/wood(debris_turf)
	dump_contents()
	for(var/obj/item/roguegear/wood/cog as anything in upgrades)
		qdel(cog)
	upgrades.Cut()
	return ..()

/obj/structure/handcart/proc/delete_stored_items()
	var/turf/drop_turf = get_turf(src)
	var/list/stored_items = stuff_shit.Copy()
	for(var/atom/movable/stored_item as anything in stored_items)
		remove_from(stored_item)
		if(isliving(stored_item))
			stored_item.forceMove(drop_turf)
			continue
		for(var/atom/movable/nested_item as anything in stored_item.GetAllContents())
			if(QDELETED(nested_item))
				continue
			if(isliving(nested_item))
				nested_item.forceMove(drop_turf)
			else
				qdel(nested_item)
		qdel(stored_item)
	stuff_shit.Cut()
	current_capacity = 0
	update_icon()

/obj/structure/handcart/steel/proc/has_unstable_upgrade()
	for(var/obj/item/roguegear/wood/unstable/cog as anything in upgrades)
		if(!QDELETED(cog))
			return TRUE
	return FALSE

/obj/effect/temp_visual/handcart_cog_sparks
	icon = 'icons/effects/effects.dmi'
	icon_state = "sparks"
	randomdir = FALSE
	duration = 0.5 SECONDS
	fade_time = 0.2 SECONDS

/obj/effect/temp_visual/handcart_cog_electricity
	icon = 'icons/effects/effects.dmi'
	icon_state = "electricity"
	randomdir = FALSE
	duration = 0.5 SECONDS
	fade_time = 0.2 SECONDS

/obj/structure/handcart/steel/proc/handle_unstable_cog_event(obj/item/roguegear/wood/cog, mob/user)
	if(!has_unstable_upgrade())
		return FALSE
	if(istype(cog, /obj/item/roguegear/wood/basic) && prob(15))
		visible_message(span_warning("The steel handcart's metal cracks and spits electricity as [cog] shatters!"))
		qdel(cog)
		playsound(src, pick('sound/items/Upgradefail1.ogg', 'sound/items/Upgradefail2.ogg'), 100, FALSE)
		Shake(2, 2, 3)
		shake_camera(user, 3, 1)
		var/turf/effect_turf = get_turf(src)
		new /obj/effect/temp_visual/handcart_cog_sparks(effect_turf)
		new /obj/effect/temp_visual/handcart_cog_electricity(effect_turf)
		var/damage = min(round(max_integrity * 0.25), max(obj_integrity - 1, 0))
		if(damage)
			take_damage(damage, BRUTE, "blunt", FALSE)
		return TRUE
	if(istype(cog, /obj/item/roguegear/wood/reliable) && prob(20))
		trigger_cog_explosion(cog, user, FALSE)
		return TRUE
	if(istype(cog, /obj/item/roguegear/wood/unstable) && prob(45))
		trigger_cog_explosion(cog, user, TRUE)
		return TRUE
	return FALSE

/obj/structure/handcart/steel/proc/trigger_cog_explosion(obj/item/roguegear/wood/cog, mob/user, severe)
	var/turf/epicenter = get_turf(src)
	if(!epicenter)
		return FALSE
	if(severe)
		visible_message(span_reallybigredtext("<B><font color='#bb0000'>不稳定的齿轮爆炸了！猛烈的冲击把[user]掀飞出去，钢制手推车被炸得粉碎，车上的东西也一并化为乌有！</font></B>"))
	else
		visible_message(span_redtextbig("<B><font color='#bb0000'>可靠的齿轮爆炸了！冲击把[user]掀飞出去，钢制手推车也被炸得粉碎！</font></B>"))
	qdel(cog)
	delete_stored_items()
	if(severe)
		explosion(epicenter, heavy_impact_range = 2, light_impact_range = 3, flash_range = 3, smoke = TRUE, soundin = pick('sound/misc/explode/explosionclose (1).ogg', 'sound/misc/explode/explosionclose (2).ogg', 'sound/misc/explode/explosionclose (3).ogg'))
	else
		explosion(epicenter, light_impact_range = 2, flash_range = 2, smoke = TRUE, soundin = pick('sound/misc/explode/explosionclose (1).ogg', 'sound/misc/explode/explosionclose (2).ogg', 'sound/misc/explode/explosionclose (3).ogg'))
	var/installer_in_heavy_range = apply_cog_explosion_effects(epicenter, severe, user)
	if(isliving(user))
		var/mob/living/initiator = user
		var/knockback_distance = severe ? 2 : 1
		var/knockback_direction = get_dir(src, initiator)
		if(!knockback_direction)
			knockback_direction = initiator.dir
		var/turf/knockback_target = get_ranged_target_turf(initiator, knockback_direction, knockback_distance)
		if(knockback_target)
			initiator.throw_at(knockback_target, knockback_distance, 7)
		var/incapacitation_duration = installer_in_heavy_range ? 8 SECONDS : 4 SECONDS
		initiator.Knockdown(incapacitation_duration)
		initiator.Stun(incapacitation_duration)
		shake_camera(initiator, 4, severe ? 2 : 1)
	obj_integrity = 0
	obj_break("explosion")
	obj_destruction("explosion")
	return TRUE

/obj/structure/handcart/steel/proc/apply_cog_explosion_wound(mob/living/target, damage, wound_class)
	var/zone = BODY_ZONE_CHEST
	var/damage_flag = wound_class == BCLASS_CUT ? "slash" : "blunt"
	var/def_zone = zone
	var/obj/item/bodypart/affected_bodypart
	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		affected_bodypart = carbon_target.get_bodypart(zone)
		if(affected_bodypart)
			def_zone = affected_bodypart
	var/armor_block = target.run_armor_check(zone, damage_flag, damage = damage)
	if(!target.apply_damage(damage, BRUTE, def_zone, armor_block))
		return
	if(affected_bodypart)
		affected_bodypart.bodypart_attacked_by(wound_class, damage, zone_precise = zone, silent = TRUE, armor = armor_block)
		if(wound_class == BCLASS_CUT)
			var/datum/wound/dynamic/slash/cut_wound = affected_bodypart.has_wound(/datum/wound/dynamic/slash)
			if(cut_wound && cut_wound.bleed_rate < 1)
				cut_wound.set_bleed_rate(1)
	else
		var/datum/wound/cut_wound = target.simple_woundcritroll(wound_class, max(damage - armor_block, 0), null, zone, silent = TRUE)
		if(wound_class == BCLASS_CUT && cut_wound && cut_wound.bleed_rate < 1)
			cut_wound.set_bleed_rate(1)

/obj/structure/handcart/steel/proc/apply_cog_explosion_effects(turf/epicenter, severe, mob/installer)
	var/installer_in_heavy_range = FALSE
	for(var/mob/living/target in range(4, epicenter))
		var/in_heavy_range = severe && get_dist(target, epicenter) < 2
		var/cut_damage = in_heavy_range ? 40 : 20
		var/blunt_damage = in_heavy_range ? 60 : 40
		apply_cog_explosion_wound(target, cut_damage, BCLASS_CUT)
		apply_cog_explosion_wound(target, blunt_damage, BCLASS_BLUNT)
		if(target == installer)
			installer_in_heavy_range = in_heavy_range
			continue
		var/incapacitation_duration = in_heavy_range ? 8 SECONDS : 4 SECONDS
		target.Knockdown(incapacitation_duration)
		target.Stun(incapacitation_duration)
	for(var/obj/nearby_object in range(4, epicenter))
		if(nearby_object == src || QDELETED(nearby_object))
			continue
		var/distance = get_dist(nearby_object, epicenter)
		var/integrity_damage = severe ? (distance < 2 ? 150 : 75) : 50
		nearby_object.take_damage(integrity_damage, BRUTE, "blunt", FALSE)
	return installer_in_heavy_range

/obj/structure/handcart/MouseDrop_T(atom/movable/O, mob/living/user)
	if(!istype(O) || !isturf(O.loc) || istype(O, /atom/movable/screen))
		return
	if(!istype(user) || user.incapacitated())
		return
	if(!Adjacent(user) || !user.Adjacent(O))
		return
	if(user == O) //try to climb into or onto it
		if(!(user.mobility_flags & MOBILITY_STAND))
			if(!do_after(user, 20, target = src))
				return FALSE
			if(put_in(O, user))
				playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)
			return TRUE
		return ..()
	if(user.used_intent.type == INTENT_HELP || user.used_intent.type == /datum/intent/grab/move)
		if(isliving(O))
			if(!insertion_allowed(O))
				return
			var/list/targets = list(O, src)
			if(!do_after_mob(user, targets, 20))
				return FALSE
			if(put_in(O, user))
				playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)
			return TRUE
		if(!isitem(O) && !is_cartloadable_structure(O))
			return
		if(scoop_from_turf(get_turf(O), user))
			playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)
		return TRUE

/obj/structure/handcart/should_click_on_mouse_up(atom/original_object)
	return original_object == src

/obj/structure/handcart/MiddleClick(mob/user, params)
	if(!Adjacent(user) || user.incapacitated())
		return
	user.changeNext_move(CLICK_CD_MELEE)
	if(scoop_from_turf(get_turf(src), user))
		playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)

/obj/structure/handcart/proc/scoop_from_turf(turf/T, mob/user)
	if(!T)
		return FALSE
	var/inserted_anything = FALSE
	for(var/atom/movable/AM_on_ground in T)
		if(AM_on_ground == src || (!isitem(AM_on_ground) && !is_cartloadable_structure(AM_on_ground)))
			continue
		if(!insertion_allowed(AM_on_ground))
			continue
		if(put_in(AM_on_ground, user))
			inserted_anything = TRUE
	return inserted_anything

/obj/structure/handcart/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/rogueweapon/hammer))
		if(user.cmode)
			return ..()
		return repair_with_hammer(user, I)
	if(istype(I, /obj/item/repair_kit/metal))
		if(is_metal_handcart)
			return repair_with_kit(I, user)
		return
	if(istype(I, /obj/item/construction/repairkit/structure))
		if(!is_metal_handcart)
			return repair_with_structure_kit(I, user)
		return
	if(istype(I, /obj/item/roguegear/wood))
		if(!can_upgrade)
			to_chat(user, span_warning("[src]无法升级。"))
			return
		var/obj/item/roguegear/wood/cog = I
		var/upgrade_slot = get_upgrade_slot(cog)
		if(isnull(upgrade_slot))
			to_chat(user, span_warning("[src]没有空余升级槽位可安装[I]。"))
			return
		if(istype(src, /obj/structure/handcart/steel))
			var/obj/structure/handcart/steel/steel_cart = src
			if(steel_cart.handle_unstable_cog_event(cog, user))
				return TRUE
		if(!user.transferItemToLoc(cog, src))
			return
		if(!install_upgrade(cog, upgrade_slot))
			cog.forceMove(user.loc)
			to_chat(user, span_warning("[src] has no room for another upgrade."))
			return
		playsound(src, pick('sound/combat/hits/onwood/fence_hit1.ogg', 'sound/combat/hits/onwood/fence_hit2.ogg', 'sound/combat/hits/onwood/fence_hit3.ogg'), 100, FALSE)
		shake_camera(user, 1, 1)
		to_chat(user, span_warning("[cog]已装入！"))
		return
	if(!user.cmode)
		if(!insertion_allowed(I))
			return
		if(put_in(I, user))
			playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)
		return
	..()

/obj/structure/handcart/proc/get_repair_skill(mob/living/user)
	if(is_metal_handcart)
		return max(user.get_skill_level(/datum/skill/craft/blacksmithing), user.get_skill_level(/datum/skill/craft/engineering))
	return user.get_skill_level(/datum/skill/craft/carpentry)

/obj/structure/handcart/proc/repair_integrity(mob/living/user, repair_fraction)
	var/repair_skill = get_repair_skill(user)
	var/repair_amount = max_integrity * repair_fraction * (1 + repair_skill * 0.25)
	obj_integrity = min(obj_integrity + repair_amount, max_integrity)
	if(obj_broken && obj_integrity >= max_integrity)
		obj_fix()

/obj/structure/handcart/proc/repair_with_hammer(mob/living/user, obj/item/rogueweapon/hammer/hammer)
	if(obj_integrity >= max_integrity)
		to_chat(user, span_warning("[src]并未受损。"))
		return TRUE
	while(obj_integrity < max_integrity && user.is_holding(hammer) && Adjacent(user))
		if(!do_after(user, CLICK_CD_MELEE, target = src))
			return TRUE
		repair_integrity(user, 0.025)
		if(is_metal_handcart)
			playsound(hammer, pick('sound/items/bsmith1.ogg','sound/items/bsmith2.ogg','sound/items/bsmith3.ogg','sound/items/bsmith4.ogg'), 100, FALSE)
		else
			playsound(hammer, pick('sound/items/hammerwood1.ogg','sound/items/hammerwood2.ogg','sound/items/hammerwood3.ogg','sound/items/hammerwood4.ogg','sound/items/hammerwood5.ogg'), 100, FALSE)
		user.visible_message(span_info("[user] repairs [src]!"))
	return TRUE

/obj/structure/handcart/proc/repair_with_kit(obj/item/repair_kit/metal/kit, mob/living/user)
	if(!is_metal_handcart || !kit.can_repair)
		return FALSE
	if(kit.obj_integrity <= 0)
		kit.self_del()
		return TRUE
	if(obj_integrity >= max_integrity)
		to_chat(user, span_warning("[src]并未受损。"))
		return TRUE
	while(obj_integrity < max_integrity && kit.obj_integrity > 0 && user.is_holding(kit) && Adjacent(user))
		user.visible_message(span_notice("[user]开始修理[src]。"), \
			span_notice("我开始修理[src]。"))
		if(!do_after(user, 2 SECONDS, target = src))
			return TRUE
		repair_integrity(user, 0.1)
		kit.obj_integrity = max(kit.obj_integrity - 10, 0)
		playsound(kit, 'sound/items/bsmith3.ogg', 100, TRUE, -2)
		user.visible_message(span_info("[user]修好了[src]！"))
	if(kit.obj_integrity <= 0)
		kit.self_del()
	return TRUE

/obj/structure/handcart/proc/repair_with_structure_kit(obj/item/construction/repairkit/structure/kit, mob/living/user)
	if(is_metal_handcart)
		return FALSE
	if(kit.obj_integrity <= 0)
		qdel(kit)
		return TRUE
	if(obj_integrity >= max_integrity)
		to_chat(user, span_warning("[src]并未受损。"))
		return TRUE
	while(obj_integrity < max_integrity && kit.obj_integrity > 0 && user.is_holding(kit) && Adjacent(user))
		user.visible_message(span_notice("[user]开始修理[src]。"), \
			span_notice("我开始修理[src]。"))
		playsound(user, 'sound/misc/wood_saw.ogg', 100, TRUE)
		if(!do_after(user, 2 SECONDS, target = src))
			return TRUE
		repair_integrity(user, 0.1)
		kit.obj_integrity = max(kit.obj_integrity - 1, 0)
		playsound(user, 'sound/misc/wood_saw.ogg', 100, TRUE)
		user.visible_message(span_info("[user]修好了[src]！"))
	if(kit.obj_integrity <= 0)
		qdel(kit)
	return TRUE

/obj/structure/handcart/proc/install_upgrade(obj/item/roguegear/wood/cog, upgrade_slot = null)
	if(!can_upgrade)
		return FALSE
	var/available_upgrade_slot = get_upgrade_slot(cog)
	if(isnull(available_upgrade_slot) || (!isnull(upgrade_slot) && upgrade_slot != available_upgrade_slot))
		return FALSE
	upgrade_slot = available_upgrade_slot
	if(upgrade_slot)
		var/obj/item/roguegear/wood/old_upgrade = upgrades[upgrade_slot]
		qdel(old_upgrade)
		upgrades[upgrade_slot] = cog
	else
		upgrades += cog
	update_upgrade_capacity()
	update_icon()
	return TRUE

/obj/structure/handcart/proc/get_upgrade_slot(obj/item/roguegear/wood/cog)
	if(length(upgrades) < upgrade_slot_count)
		return 0
	var/lowest_upgrade_level
	var/replace_slot
	for(var/slot in 1 to length(upgrades))
		var/obj/item/roguegear/wood/installed_upgrade = upgrades[slot]
		if(cog.ulevel <= installed_upgrade.ulevel)
			continue
		if(isnull(lowest_upgrade_level) || installed_upgrade.ulevel < lowest_upgrade_level)
			lowest_upgrade_level = installed_upgrade.ulevel
			replace_slot = slot
	return replace_slot

/obj/structure/handcart/proc/update_upgrade_capacity()
	maximum_capacity = initial(maximum_capacity)
	upgrade_level = 0
	for(var/obj/item/roguegear/wood/cog as anything in upgrades)
		maximum_capacity += cog.cart_capacity
		upgrade_level = max(upgrade_level, cog.ulevel + 1)

/obj/structure/handcart/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!length(stuff_shit))
		to_chat(user, span_warning("手推车是空的。"))
		return TRUE
	var/list/targets = list()
	for(var/atom/movable/AM as anything in stuff_shit)
		var/display_name = AM.name
		var/duplicate_number = 2
		while(targets[display_name])
			display_name = "[AM.name] ([duplicate_number])"
			duplicate_number++
		targets[display_name] = AM
	var/selected_name = tgui_input_list(user, "你要取走什么？", name, targets)
	if(!selected_name)
		return TRUE
	var/atom/movable/selected_item = targets[selected_name]
	if(!selected_item || !(selected_item in stuff_shit) || !Adjacent(user))
		return TRUE
	remove_from(selected_item)
	if(isitem(selected_item))
		if(!user.put_in_hands(selected_item))
			selected_item.forceMove(get_turf(user))
	else
		selected_item.forceMove(user.loc)
	return TRUE

/obj/structure/handcart/proc/put_in(atom/movable/O, mob/user)
	if(O in stuff_shit)
		return FALSE
	var/weight = get_atom_weight(O)
	if(current_capacity + weight > maximum_capacity)
		if(user)
			to_chat(user, span_warning("[name]已经满了。"))
		return FALSE
	if(user && user.is_holding(O))
		if(!user.transferItemToLoc(O, src))
			return FALSE
	else
		O.forceMove(src)
	RegisterSignal(O, COMSIG_QDELETING, PROC_REF(remove_from_signal))
	current_capacity += weight
	stuff_shit += O
	update_icon()
	return TRUE

/obj/structure/handcart/proc/get_atom_weight(atom/movable/AM)
	var/weight = 0
	if(isitem(AM))
		var/obj/item/I = AM
		weight = I.w_class
	if(isliving(AM))
		var/mob/living/living_atom = AM
		weight = arbitrary_living_creature_weight * living_atom.mob_size
	if(is_cartloadable_structure(AM))
		weight = max(weight, structure_weight)
	return weight

/obj/structure/handcart/proc/is_cartloadable_structure(atom/movable/AM)
	for(var/path in cartloadable_structures)
		if(istype(AM, path))
			return TRUE
	return FALSE

/obj/structure/handcart/proc/remove_from_signal(atom/movable/source)
	SIGNAL_HANDLER
	remove_from(source, FALSE)

/obj/structure/handcart/proc/remove_from(atom/movable/AM, unregister_signal = TRUE)
	if(!(AM in stuff_shit))
		return FALSE
	if(unregister_signal)
		UnregisterSignal(AM, COMSIG_QDELETING)
	stuff_shit -= AM
	current_capacity = max(current_capacity - get_atom_weight(AM), 0)
	update_icon()
	return TRUE

/obj/structure/handcart/proc/take_contents()
	var/atom/L = drop_location()
	for(var/atom/movable/AM in L)
		if(AM != src && put_in(AM)) // limit reached
			break

/obj/structure/handcart/update_icon()
	. = ..()
	cut_overlays()
	if(upgrade_level)
		if(upgrade_level == 2)
			add_overlay(image(icon = 'icons/roguetown/misc/structure.dmi', icon_state = "ov_upgrade", dir = dir))
		if(upgrade_level == 3)
			add_overlay(image(icon = 'icons/roguetown/misc/structure.dmi', icon_state = "ov_upgrade2", dir = dir))
	if(stuff_shit.len)
		icon_state = cart_full_state
	else
		icon_state = cart_empty_state

/obj/structure/handcart/attack_right(mob/user)
	var/obj/item/held_item = user.get_active_held_item()
	if(istype(held_item, /obj/item/rogueweapon/hammer))
		if(insertion_allowed(held_item) && put_in(held_item, user))
			playsound(loc, 'sound/foley/cartadd.ogg', 100, FALSE, -1)
		return TRUE
	. = ..()
	if(.)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	if(stuff_shit.len)
		dump_contents()
		visible_message(span_info("[user]把[src]里的东西全倒了出来！"))
		playsound(loc, 'sound/foley/cartdump.ogg', 100, FALSE, -1)
	update_icon()

/obj/structure/handcart/get_crafting_contents()
	return stuff_shit.Copy()

/obj/structure/handcart/proc/insertion_allowed(atom/movable/AM)
	if(ismob(AM))
		if(!isliving(AM)) //let's not put ghosts or camera mobs inside closets...
			return FALSE
		var/mob/living/L = AM
		if(L.anchored || (L.buckled && L.buckled != src) || L.incorporeal_move || L.has_buckled_mobs())
			return FALSE
		if(L.mob_size > MOB_SIZE_TINY) // Tiny mobs are treated as items.
			if(L.density)
				return FALSE
		L.stop_pulling()

	else if(isobj(AM))
		if(is_cartloadable_structure(AM))
			if(AM.anchored || AM.has_buckled_mobs())
				return FALSE
		else if((AM.density) || AM.anchored || AM.has_buckled_mobs())
			return FALSE
		if(isitem(AM))
			var/obj/item/I = AM
			if(HAS_TRAIT(I, TRAIT_NODROP) || I.item_flags & ABSTRACT)
				return FALSE
	else // not a mob or object
		return FALSE

	return TRUE

/obj/structure/handcart/Move(atom/newloc, direct, glide_size_override)
	. = ..()
	if (. && pulledby && dir != pulledby.dir)
		setDir(pulledby.dir)
		update_icon()
