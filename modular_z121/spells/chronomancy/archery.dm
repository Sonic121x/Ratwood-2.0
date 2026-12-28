// 发射信号发生在原弹进入移动循环之前。先走原生回收，只转交本体的一份弹药。
/proc/chrono_convert_shot(obj/projectile/P)
	var/obj/item/recovered = P.handle_drop()
	P.dropped = null
	P.ammo_type = null
	P.fired_from = null
	P.damage = 0
	P.nodamage = TRUE
	P.embedchance = 0
	P.range = 0
	P.invisibility = 101
	P.pass_flags |= PASSMOB
	return recovered

/datum/chrono_singularity_group
	var/list/pulled = list()
	var/next_notice = 0

/datum/component/chronomancy/proc/fire_singularity(obj/projectile/P, turf/aim)
	var/mob/living/H = parent
	var/turf/start = get_turf(H)
	if(!start || !aim || aim == start || aim.z != start.z || P.damage <= 0)
		return FALSE
	if(get_dist(start, aim) > 7)
		var/list/path = time_ray_turfs(start, aim, 7)
		if(!length(path))
			return FALSE
		aim = path[length(path)]
	var/datum/chrono_singularity_group/group = new
	var/power = P.damage
	var/list/participants = ready_echoes(aim, 7)
	var/obj/item/ammo = chrono_convert_shot(P)
	group.launch(H, start, aim, P, power, ammo)
	for(var/obj/structure/time_echo/E in participants)
		var/turf/origin = get_turf(E)
		if(!origin || origin == aim || !echo_attack_ready(E))
			continue
		mark_echo_attack(E)
		time_fx(E, "pulse")
		group.launch(H, origin, aim, P, power * CHRONO_ECHO_SHOT_MULT * weave_mult())
	return TRUE

/datum/chrono_singularity_group/proc/launch(mob/living/H, turf/start, turf/aim, obj/projectile/P, power, obj/item/ammo)
	var/obj/projectile/chrono_singularity/S = new(start)
	S.group = src
	S.firer = H
	S.destination = aim
	S.damage = round(power * 1.25 + 0.5)
	S.pulse_damage = round(power * 0.8 + 0.5)
	S.armor_penetration = P.armor_penetration
	S.npc_simple_damage_mult = P.npc_simple_damage_mult
	S.def_zone = check_zone(H.zone_selected)
	S.true_aim = TRUE
	S.recoverable = ammo
	if(ammo)
		ammo.forceMove(S)
	S.preparePixelProjectile(aim, start)
	S.fire()

/obj/projectile/chrono_singularity
	name = "奇点箭"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "vortex"
	nondirectional_sprite = TRUE
	flag = "piercing"
	woundclass = BCLASS_PIERCE
	damage_type = BRUTE
	speed = 0.6
	// 斜射按像素距离消耗射程，落点按格数限制。
	hitsound = 'sound/combat/hits/hi_arrow2.ogg'
	range = 11
	var/turf/destination
	var/datum/chrono_singularity_group/group
	var/pulse_damage
	var/obj/item/recoverable
	var/resolved = FALSE

/obj/projectile/chrono_singularity/Destroy()
	if(!QDELETED(recoverable) && get_turf(src))
		recoverable.forceMove(get_turf(src))
	recoverable = null
	group = null
	return ..()

/obj/projectile/chrono_singularity/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(chrono_attuned(firer, target))
		return FALSE
	return ..()

/obj/projectile/chrono_singularity/prehit(atom/target)
	if(isliving(target))
		var/mob/living/L = target
		if(L.stat == DEAD || chrono_attuned(firer, L))
			return FALSE
	return ..()

/obj/projectile/chrono_singularity/Move(atom/newloc, dir = NONE)
	. = ..()
	if(!. || QDELETED(src) || !fired || resolved)
		return
	for(var/mob/living/L in loc)
		if(L.stat != DEAD && can_hit_target(L, permutated, TRUE))
			process_hit(get_turf(src), L)
			if(QDELETED(src) || resolved)
				return
	if(get_turf(src) == destination)
		collapse(destination)
		qdel(src)

/obj/projectile/chrono_singularity/on_range()
	collapse(get_turf(src))
	qdel(src)

/obj/projectile/chrono_singularity/resolve_impact(atom/target, pointblank = FALSE)
	var/turf/T = isliving(target) ? get_turf(target) : get_turf(src)
	. = ..()
	if(. == BULLET_ACT_MISS || QDELETED(src))
		return
	if(. == BULLET_ACT_HIT && isliving(target) && !QDELETED(target))
		var/mob/living/L = target
		if(L.stat != DEAD && !L.anti_magic_check())
			L.Immobilize(1.5 SECONDS)
	collapse(T, target)
	return BULLET_ACT_HIT

/obj/projectile/chrono_singularity/proc/collapse(turf/T, atom/struck)
	if(resolved || !T)
		return
	resolved = TRUE
	if(!QDELETED(recoverable))
		recoverable.forceMove(T)
		recoverable = null
	time_fx(T, "gravity", 2, 6, new /datum/z121_fight_wave/chrono(firer, 6, "奇点收缩"))
	if(world.time >= group.next_notice)
		group.next_notice = world.time + 3
		T.visible_message(span_danger("奇点箭将在 0.6 秒后收缩，周围两格的空间开始扭曲！"))
	addtimer(CALLBACK(group, TYPE_PROC_REF(/datum/chrono_singularity_group, pulse), firer, T, pulse_damage, struck), 6)

/datum/chrono_singularity_group/proc/pulse(mob/living/H, turf/T, amount, atom/struck)
	// 伪装中死亡的宝箱怪仍在使用宝箱图集。
	if(istype(struck, /mob/living/simple_animal/hostile/retaliate/rogue/mimic) && !QDELETED(struck))
		var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/M = struck
		if(M.stat == DEAD && M.icon != initial(M.icon))
			M.undisguise()
	if(QDELETED(H) || H.stat == DEAD || !T || H.z != T.z)
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return
	if(world.time >= C.next_singularity_sound)
		playsound(T, 'sound/magic/gravity.ogg', 58, TRUE)
		C.next_singularity_sound = world.time + 3
	time_fx(T, "pulse", 2, 3)
	for(var/mob/living/L in view(2, T))
		if(L == H || chrono_attuned(H, L) || L.stat == DEAD || !time_clear(T, get_turf(L), 2))
			continue
		if(!time_hit(H, L, amount, "blunt", 0, effect_name = "奇点收缩") || QDELETED(L) || L.stat == DEAD || (L in pulled))
			continue
		if(time_shift(T, L, TRUE, 2, H))
			pulled |= L
			L.Immobilize(0.5 SECONDS)
			L.apply_status_effect(/datum/status_effect/chrono_shift_immune)
