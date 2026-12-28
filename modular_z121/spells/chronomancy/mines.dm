// 同一次布置的五枚地雷共用命中记录。不同施法者、不同轮次互不影响。
/datum/chrono_mine_group
	var/list/last_hits = list()
	var/refreshes = 0
	var/next_sound = 0
	var/next_warning = 0

/datum/chrono_mine_group/proc/allow_hit(atom/target)
	var/key = REF(target)
	var/list/times = last_hits[key]
	if(!times)
		times = list()
		last_hits[key] = times
	while(length(times) && world.time >= times[1] + 5)
		times.Cut(1, 2)
	if(length(times) >= 2)
		return FALSE
	times += world.time
	return TRUE

/datum/component/chronomancy/proc/lay_mines(turf/center, pull = FALSE)
	if(!center)
		return FALSE
	var/datum/chrono_mine_group/group = new
	var/count = 0
	for(var/direction in list(0, NORTHWEST, NORTHEAST, SOUTHWEST, SOUTHEAST))
		var/turf/T = direction ? get_step(center, direction) : center
		if(!isopenturf(T) || T.density || !time_clear(parent, T, 8) || locate(/obj/structure/chrono_mine) in T)
			continue
		var/blocked = FALSE
		for(var/obj/O in T)
			if(O.density)
				blocked = TRUE
				break
		if(blocked)
			continue
		var/obj/structure/chrono_mine/M = new(T)
		M.group = group
		M.caster = src
		M.attract = pull
		M.name = pull ? "聚合地雷" : "排斥地雷"
		M.color = pull ? "#B8A1FF" : "#FFBB73"
		M.armed_at = world.time + 1 SECONDS
		M.z121_time_wave = new(parent, null, "空间地雷")
		for(var/turf/nearby in RANGE_TURFS(1, T))
			M.z121_time_wave.wake_observers(nearby)
		track(fields, M)
		time_fx(T, "warning", 0, 10)
		START_PROCESSING(SSfastprocess, M)
		QDEL_IN(M, mage ? 20 SECONDS : 48 SECONDS)
		count++
	if(!count)
		to_chat(parent, span_warning("此处没有空地布雷。"))
		return FALSE
	playsound(center, 'sound/magic/whiteflame.ogg', 44, TRUE)
	center.visible_message(span_warning("[count] 枚空间地雷正在成形，一秒后武装！"))
	return TRUE

/obj/structure/chrono_mine
	parent_type = /obj/structure/chrono_construct
	name = "空间地雷"
	desc = "除布雷者及其同调者外，接近一格就会引爆，波及两格内的生物。预警期间击碎也能解除。"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "mine"
	var/datum/chrono_mine_group/group
	var/datum/component/chronomancy/caster
	var/armed_at
	var/attract

/obj/structure/chrono_mine/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	caster = null
	group = null
	return ..()

/obj/structure/chrono_mine/process()
	var/mob/living/H = caster?.parent
	if(QDELETED(H) || H.stat == DEAD || H.z != z)
		qdel(src)
		return
	if(world.time < armed_at)
		return
	for(var/mob/living/L in view(1, src))
		if(L == H || chrono_attuned(H, L) || L.stat == DEAD || !time_clear(src, get_turf(L), 1))
			continue
		STOP_PROCESSING(SSfastprocess, src)
		time_fx(src, "danger", 2, 4, new /datum/z121_fight_wave/chrono(H, 4, "地雷爆炸"))
		if(world.time >= group.next_warning)
			group.next_warning = world.time + 4
			playsound(src, 'sound/items/stonestone.ogg', 45, TRUE)
			visible_message(span_danger("[L]触发了[src]，0.4 秒后爆炸！"))
		addtimer(CALLBACK(src, PROC_REF(explode_mine)), 4)
		return

/obj/structure/chrono_mine/proc/explode_mine()
	if(QDELETED(src) || obj_integrity <= 0)
		return
	var/mob/living/H = caster?.parent
	if(QDELETED(H) || H.stat == DEAD || H.z != z)
		qdel(src)
		return
	var/turf/T = get_turf(src)
	var/distance = caster.mage ? 2 : 4
	if(caster.material_path)
		scatter_chrono_dust(H, T, 1)
	else if(caster.mage)
		for(var/obj/effect/time_field/F in caster.fields)
			if(!F.well || F.expires_at <= world.time || !time_clear(F, T, 4))
				continue
			distance = 3
			if(!F.extended)
				F.extended = TRUE
				F.expires_at += 2 SECONDS
				time_fx(F, "gravity")
			break
	else if(group.refreshes < 2)
		var/obj/structure/time_echo/best
		for(var/obj/structure/time_echo/E in caster.echoes)
			if(!caster.echo_attack_ready(E) && (!best || get_dist(E, T) < get_dist(best, T)))
				best = E
		if(best)
			group.refreshes++
			caster.echo_cooldowns -= best
			caster.refresh_echo_brightness()
			time_fx(best, "pulse")
	time_fx(T, "hit", 2, 3)
	if(world.time >= group.next_sound)
		group.next_sound = world.time + 4
		playsound(T, 'sound/magic/gravity.ogg', 52, TRUE)
		visible_message(span_danger("[src]爆发，周围的空间骤然扭曲！"))
	for(var/turf/tile in range(2, T))
		if(time_clear(T, tile, 2) && group.allow_hit(tile))
			chrono_damage_buildings(H, tile, caster.mage ? 50 : 40, name)
	for(var/mob/living/L in view(2, T))
		if(L == H || chrono_attuned(H, L) || L.stat == DEAD || !time_clear(T, get_turf(L), 2) || !group.allow_hit(L))
			continue
		if(!time_hit(H, L, caster.mage ? 50 : 40, "blunt", 0, effect_name = name) || QDELETED(L) || L.stat == DEAD)
			continue
		if(time_shift(T, L, attract, distance, H))
			L.apply_status_effect(/datum/status_effect/chrono_shift_immune)
		L.Immobilize(0.5 SECONDS)
	qdel(src)
