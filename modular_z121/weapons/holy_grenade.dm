/obj/item/holy_grenade
	name = "神圣手雷"
	desc = "一枚金色的手雷，拔栓后倒数三秒，不要多数一秒，也不要少数一秒，三秒后圣光会吞没周围的一切。"
	icon = 'modular_z121/icon/holygrenade.dmi'
	icon_state = "holygrenade"
	item_state = "holygrenade"
	lefthand_file = 'modular_z121/icon/holygrenade.dmi'
	righthand_file = 'modular_z121/icon/holygrenade.dmi'
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 0
	throw_speed = 1
	throw_range = 6
	slot_flags = ITEM_SLOT_HIP
	grid_width = 32
	grid_height = 32
	dropshrink = 0.7
	var/fuse_time = 3 SECONDS
	var/blast_radius = 2
	var/heavy_radius = 1
	var/armed = FALSE
	var/timer_id
	var/icon_state_lit = "holy_grenade_lit"
	var/damage_multiplier = 3

/obj/item/holy_grenade/attack_self(mob/user)
	..()
	if(armed)
		return
	armed = TRUE
	playsound(src, 'modular_z121/sound/hlly.ogg', 100)
	user.visible_message(span_warning("[user]拔除了[src]的圣栓！"))
	timer_id = addtimer(CALLBACK(src, PROC_REF(detonate)), fuse_time, TIMER_STOPPABLE)
	update_icon()
	if(ismob(loc))
		var/mob/M = loc
		M.update_inv_hands()

/obj/item/holy_grenade/Destroy()
	if(timer_id)
		deltimer(timer_id)
	return ..()

/obj/item/holy_grenade/update_icon()
	..()
	if(armed && icon_exists(icon, icon_state_lit))
		icon_state = icon_state_lit
		item_state = icon_state_lit
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)

/obj/item/holy_grenade/proc/detonate()
	if(QDELETED(src))
		return
	timer_id = null
	var/turf/center = get_turf(src)
	if(!center)
		return
	qdel(src)
	playsound(center, 'sound/misc/explode/explosion.ogg', 100, TRUE)
	new /obj/effect/temp_visual/explosion(center)
	for(var/turf/T in RANGE_TURFS(blast_radius, center))
		var/severity = get_dist(center, T) <= heavy_radius ? EXPLODE_HEAVY : EXPLODE_LIGHT
		// Impact ranges are damage coefficients in ex_act, while RANGE_TURFS keeps the blast at 5x5.
		T.ex_act(severity, null, center, 0, 1 * damage_multiplier, 2 * damage_multiplier, 2 * damage_multiplier)
