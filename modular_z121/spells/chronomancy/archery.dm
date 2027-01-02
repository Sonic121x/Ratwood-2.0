// 仅回收实物箭矢；魔法箭、绘梦箭与弩矢不进入归巢箭袋。
/proc/chrono_homing_arrow(obj/item/A)
	if(!A || QDELETED(A) || !istype(A, /obj/item/ammo_casing/caseless/rogue/arrow))
		return FALSE
	if(istype(A, /obj/item/ammo_casing/caseless/rogue/arrow/magic))
		return FALSE
	if(A.item_flags & DROPDEL)
		return FALSE
	return TRUE

// 只移动原物件，容量已满或未装备归巢箭袋时交回原落地逻辑。
/proc/chrono_homing_recover(mob/living/H, obj/item/A)
	if(!ishuman(H) || QDELETED(H) || !chrono_homing_arrow(A))
		return FALSE
	var/mob/living/carbon/human/W = H
	for(var/obj/item/quiver/Q in list(W.beltl, W.beltr, W.backl, W.backr))
		if(!istype(Q, /obj/item/quiver/homing) || QDELETED(Q))
			continue
		if(A.loc == Q && (A in Q.arrows))
			return TRUE
		if(length(Q.arrows) >= 25)
			continue
		if(Q.eatarrow(A))
			return TRUE
	return FALSE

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
	// 本体和残影的飞行距离可能不同，等同批弹体落地后统一预警。
	var/pending = 1
	var/list/impacts = list()
	var/list/struck_mimics = list()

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
		group.launch(H, origin, aim, P, power * 0.4 * weave_mult(), echo = TRUE)
	group.finish_flight(H)
	return TRUE

/datum/chrono_singularity_group/proc/launch(mob/living/H, turf/start, turf/aim, obj/projectile/P, power, obj/item/ammo = null, echo = FALSE)
	var/obj/projectile/chrono_singularity/S = new(start)
	S.group = src
	pending++
	S.firer = H
	S.destination = aim
	S.damage = round(power * 1.25 + 0.5)
	S.pulse_damage = round(power * 0.8 + 0.5)
	S.armor_penetration = P.armor_penetration
	S.npc_simple_damage_mult = echo ? min(3, P.npc_simple_damage_mult) : P.npc_simple_damage_mult
	S.def_zone = P.def_zone || H.zone_selected
	H.apply_spell_accuracy(S)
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
	var/obj/item/recovered = recoverable
	recoverable = null
	if(!QDELETED(recovered) && !chrono_homing_recover(firer, recovered))
		var/turf/landing = get_turf(src)
		if(!landing && firer)
			landing = get_turf(firer)
		if(landing)
			recovered.forceMove(landing)
		else
			recovered.moveToNullspace()
	if(!resolved && group)
		group.finish_flight(firer)
	group = null
	resolved = TRUE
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
	var/obj/item/recovered = recoverable
	recoverable = null
	if(!QDELETED(recovered) && !chrono_homing_recover(firer, recovered))
		recovered.forceMove(T)
	group.impacts[T] = max(group.impacts[T], pulse_damage)
	if(istype(struck, /mob/living/simple_animal/hostile/retaliate/rogue/mimic))
		group.struck_mimics |= struck
	group.finish_flight(firer)

/datum/chrono_singularity_group/proc/finish_flight(mob/living/H)
	if(--pending || !length(impacts) || QDELETED(H))
		return
	var/turf/first = impacts[1]
	first.visible_message(span_danger("奇点箭周围的光线骤然弯折，碎石正向箭尖飞去！"))
	var/datum/z121_fight_wave/chrono/wave = new(H, 6, "奇点收缩")
	for(var/turf/T as anything in impacts)
		time_fx(T, "gravity", 2, 6, wave)
	addtimer(CALLBACK(src, PROC_REF(pulse), H), 6)

/datum/chrono_singularity_group/proc/pulse(mob/living/H)
	for(var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/M in struck_mimics)
		if(!QDELETED(M) && M.stat == DEAD && M.icon != initial(M.icon))
			M.undisguise()
	if(QDELETED(H) || H.stat == DEAD)
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return
	// 先按收缩前的位置找出每个目标受到的最强一击，避免牵引导致重复命中。
	var/list/strongest = list()
	for(var/turf/T as anything in impacts)
		if(H.z != T.z)
			continue
		if(world.time >= C.next_singularity_sound)
			playsound(T, 'sound/magic/gravity.ogg', 58, TRUE)
			C.next_singularity_sound = world.time + 3
		time_fx(T, "pulse", 2, 3)
		for(var/mob/living/L in view(2, T))
			if(L == H || chrono_attuned(H, L) || L.stat == DEAD || !time_clear(T, get_turf(L), 2))
				continue
			var/turf/previous = strongest[L]
			if(!previous || impacts[T] > impacts[previous])
				strongest[L] = T
	for(var/mob/living/L as anything in strongest)
		var/turf/T = strongest[L]
		if(!time_hit(H, L, impacts[T], "blunt", 0, effect_name = "奇点收缩") || QDELETED(L) || L.stat == DEAD)
			continue
		if(time_shift(T, L, TRUE, 2, H))
			L.Immobilize(0.5 SECONDS)
			L.apply_status_effect(/datum/status_effect/chrono_shift_immune)
