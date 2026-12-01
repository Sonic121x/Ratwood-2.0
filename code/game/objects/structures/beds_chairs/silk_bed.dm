/obj/structure/bed/rogue/silk
	name = "蛛丝床"
	desc = "地上铺着一层柔软的蛛丝。再织一次，就能添上丝帐，让床铺更舒适。"
	icon = 'icons/roguetown/misc/silk_bed.dmi'
	icon_state = "basic"
	sleepy = 2
	max_integrity = 60
	opacity = FALSE
	debris = list(/obj/item/natural/silk = 1)
	metalizer_result = null
	attacked_sound = 'sound/foley/cloth_rip.ogg'
	break_sound = 'sound/foley/cloth_rip.ogg'
	/// A second weave adds the overhead silk veil and ordinary-bed comfort.
	var/upgraded = FALSE
	/// Translucent silk rendered above occupants after the second weave.
	var/mutable_appearance/web_foreground

/obj/structure/bed/rogue/silk/Initialize(mapload)
	. = ..()
	if(prob(50))
		static_debris = list(/obj/item/natural/silk = 1)
	refresh_silk_appearance()

/obj/structure/bed/rogue/silk/ComponentInitialize()
	// Keep bed rotation without the parent bed's under-bed hiding spot.
	AddComponent(/datum/component/simple_rotation, ROTATION_ALTCLICK | ROTATION_CLOCKWISE, CALLBACK(src, PROC_REF(can_user_rotate)), CALLBACK(src, PROC_REF(can_be_rotated)), null)

/obj/structure/bed/rogue/silk/proc/upgrade()
	if(upgraded)
		return FALSE
	upgraded = TRUE
	sleepy = 3
	refresh_silk_appearance()
	return TRUE

/// Both layers tile seamlessly; neighboring beds need no shared state or processing.
/obj/structure/bed/rogue/silk/proc/refresh_silk_appearance()
	icon_state = upgraded ? "complete" : "basic"
	if(upgraded && !web_foreground)
		// Like chair armrests: escape the structure's lower plane without raising the floor silk.
		web_foreground = mutable_appearance(icon, "complete_front", ABOVE_ALL_MOB_LAYER, GAME_PLANE_UPPER)
		web_foreground.appearance_flags |= KEEP_APART
		overlays += web_foreground

/obj/structure/bed/rogue/silk/examine(mob/user)
	. = ..()
	if(upgraded)
		. += span_notice("丝帐罩着柔软的床铺，睡起来和普通床一样舒服。")
	else
		. += span_notice("这层铺丝睡起来和铺盖卷一样舒服。再织一次蛛丝床就能添上丝帐，睡得更好些。")

/obj/structure/bed/rogue/silk/handle_layer()
	layer = BELOW_OBJ_LAYER

/obj/structure/bed/rogue/silk/post_buckle_mob(mob/living/M)
	. = ..()
	M.reset_offsets("bed_buckle")

// Silk has no wooden mattress to wear out independently of its integrity.
/obj/structure/bed/rogue/silk/damage_bed(dam_value)
	return

/obj/structure/bed/rogue/silk/attackby(obj/item/W, mob/user, params)
	if(W.tool_behaviour == TOOL_WRENCH)
		to_chat(user, span_notice("蛛丝上没有螺栓。用能剪切的工具就能把丝收回来。"))
		return TRUE
	return ..()

/obj/structure/bed/rogue/silk/attacked_by(obj/item/I, mob/living/user)
	if(user.used_intent?.type != /datum/intent/snip)
		return ..()
	var/snip_time = max(1 SECONDS, 5 SECONDS - user.get_skill_level(/datum/skill/craft/sewing) * 1 SECONDS)
	if(!do_after(user, snip_time, target = src))
		return TRUE
	if(QDELETED(src) || QDELETED(I) || !user.Adjacent(src) || user.get_active_held_item() != I)
		return TRUE
	var/turf/T = get_turf(src)
	var/amount = rand(1, 2)
	user.visible_message(span_notice("[user]剪开[src]，收起了蛛丝。"))
	user.mind?.add_sleep_experience(/datum/skill/craft/sewing, user.STAINT / 2)
	playsound(src, 'sound/items/flint.ogg', 100, TRUE)
	qdel(src)
	for(var/i in 1 to amount)
		new /obj/item/natural/silk(T)
	return TRUE

/obj/structure/bed/rogue/silk/CanPass(atom/movable/mover, turf/target)
	if(mover in buckled_mobs)
		return TRUE
	if(isliving(mover))
		if(!HAS_TRAIT(mover, TRAIT_WEBWALK) && prob(50))
			to_chat(mover, span_warning("蛛丝绊住了我，一时动弹不得。"))
			return FALSE
	else if(istype(mover, /obj/projectile))
		return prob(30)
	return TRUE

/obj/structure/bed/rogue/silk/fire_act(added, maxstacks)
	var/turf/T = get_turf(src)
	visible_message(span_warning("[src]着火了！"))
	qdel(src)
	if(T)
		new /obj/effect/hotspot(T)
