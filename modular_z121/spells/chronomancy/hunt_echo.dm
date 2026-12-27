/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_summon()
	if(!hunt_images)
		hunt_images = list()
	hunt_images.Cut()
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
		var/obj/effect/E = new /obj/effect(chosen_turf)
		E.icon = src.icon
		E.icon_state = src.icon_state
		E.alpha = 135
		E.name = "时间残影"
		E.dir = dir
		E.desc = "一个短暂的时间残影，会参与敌人的攻击。"
		hunt_images += E
	addtimer(CALLBACK(src, PROC_REF(hunt_images_expire)), chapter_num == 2 ? 60 : 80)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_images_expire()
	if(!hunt_images)
		return
	for(var/obj/effect/E in hunt_images)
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
