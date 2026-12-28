/obj/structure/time_echo/hunt
	desc = "一道短暂的残影，会配合主人出击。趁它凝聚时击碎它。"
	alpha = 135
	layer = MOB_LAYER
	plane = GAME_PLANE

/obj/structure/time_echo/hunt/Destroy()
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/foe = owner
	if(istype(foe))
		foe.hunt_images -= src
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_summon()
	hunt_images_expire()
	var/list/turf_candidates = list()
	for(var/turf/T in view(3, src))
		if(T.density)
			continue
		if(T == get_turf(src))
			continue
		if(T.is_blocked_turf())
			continue
		if(!istype(T, /turf/open/floor))
			continue
		turf_candidates += T
	if(!turf_candidates.len)
		return
	visible_message("[src] 唤起了时间残影！")
	for(var/i in 1 to 2)
		if(!turf_candidates.len)
			break
		var/turf/chosen_turf = pick_n_take(turf_candidates)
		var/obj/structure/time_echo/hunt/E = new(chosen_turf)
		E.owner = src
		E.icon = icon
		E.icon_state = icon_state
		E.dir = dir
		hunt_images += E
	addtimer(CALLBACK(src, PROC_REF(hunt_images_expire)), chapter_num == 2 ? 60 : 80)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_images_expire()
	if(!hunt_images)
		return
	for(var/obj/structure/time_echo/hunt/E in hunt_images.Copy())
		if(!QDELETED(E))
			qdel(E)
	hunt_images.Cut()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_heal()
	visible_message("[src] 运转起倒流的时间！")
	casting_until = world.time + 20
	time_fx(src, "pulse", 0, 20)
	addtimer(CALLBACK(src, PROC_REF(hunt_heal_apply)), 20)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_heal_apply()
	if(QDELETED(src) || stat == DEAD)
		return
	adjustHealth(-80)
