/obj/structure/chrono_prop
	parent_type = /obj/structure/chrono_construct
	layer = MOB_LAYER
	name = "拒签者的残影"
	desc = "击碎残影，便可截断它尚未出手的攻击。"
	max_integrity = 40
	alpha = 150
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/master

/obj/structure/chrono_prop/stag
	name = "昨日的鹿影"
	max_integrity = 30

/obj/structure/chrono_prop/crate
	name = "异时货箱"
	desc = "黄铜缆索微微颤动。趁船长收缆时砸破它！"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "chest3"
	alpha = 255

/obj/structure/chrono_prop/stone
	name = "拒签者的碑"
	desc = "碑面隐隐浮起你的名字。趁最后一笔落下前击碎它。"
	icon = 'modular_z121/spells/chronomancy/time_wall.dmi'
	icon_state = "wall"
	density = TRUE
	opacity = TRUE
	alpha = 255
	color = "#FFB593"

/obj/structure/chrono_prop/stone/page
	name = "折起的经页"
	desc = "成叠的经页在空中凝成薄墙，阻断两侧的视线。"
	max_integrity = 30
	color = "#FFF5CA"

/obj/structure/chrono_prop/well
	name = "拒签者的引力井"
	desc = "井壁正向外翻卷，井心却是一片寂静。"
	icon = 'modular_z121/spells/chronomancy/time_fx.dmi'
	icon_state = "gravity"
	alpha = 220

/obj/structure/chrono_prop/stone/page/obj_destruction(damage_flag)
	if(!QDELETED(master) && master.reading_due && !master.reading_broken)
		master.reading_broken = TRUE
		master.reading_due = 0
		master.casting_until = world.time + 12
		master.visible_message(span_notice("经页散落，[master]的吟诵戛然而止。"))
	return ..()

/obj/structure/chrono_prop/Destroy()
	if(!QDELETED(master))
		master.props -= src
		if(master.channel == src)
			master.break_link()
	master = null
	return ..()

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent
	var/list/extra_marks = list()
	var/cast_id = 0

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/place_prop(path, turf/T, lifetime)
	var/obj/structure/chrono_prop/P = new path(T)
	P.master = src
	props += P
	if(path == /obj/structure/chrono_prop || path == /obj/structure/chrono_prop/stag)
		P.icon = icon
		P.icon_state = path == /obj/structure/chrono_prop/stag ? "ribbons" : icon_state
		P.pixel_x = pixel_x
		P.add_overlay(overlays.Copy())
		P.dir = dir
	QDEL_IN(P, lifetime)
	return P

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/trace(turf/T, style, lifetime)
	var/obj/effect/time_fx/F = new(T)
	F.icon_state = style
	F.alpha = 130
	traces += F
	addtimer(CALLBACK(src, PROC_REF(expire_trace), F), lifetime)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/expire_trace(obj/effect/time_fx/F)
	traces -= F
	qdel(F)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/dusty(turf/T)
	for(var/obj/effect/time_fx/F in traces)
		if(F.loc == T && F.icon_state == "shards")
			return TRUE
	return FALSE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/ray(atom/from, turf/T, reach)
	var/list/tiles = list()
	for(var/turf/spot in time_ray_turfs(get_turf(from), T, reach))
		if(chrono_path_blocked(spot) || !time_clear(from, spot, reach))
			break
		tiles += spot
	return tiles

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/area_tiles(turf/T, radius = 1)
	var/list/tiles = list()
	for(var/turf/spot in range(radius, T))
		if(radius == 2 && abs(spot.x - T.x) == 2 && abs(spot.y - T.y) == 2)
			continue
		if(spot == T || (!chrono_path_blocked(spot) && time_clear(T, spot, radius)))
			tiles += spot
	return tiles

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/sweep(turf/T, depth)
	var/list/tiles = list()
	var/heading = get_dir(src, T)
	var/side = turn(heading, 90)
	var/turf/front = get_turf(src)
	for(var/i in 1 to depth)
		front = get_step(front, heading)
		if(!front)
			break
		for(var/turf/spot in list(front, get_step(front, side), get_step(front, turn(side, 180))))
			if(!chrono_path_blocked(spot) && time_clear(src, spot, depth + 1))
				tiles |= spot
	return tiles

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/flank_tiles(turf/T, steps)
	var/list/tiles = list()
	var/side = turn(get_dir(src, T), 90)
	for(var/heading in list(side, turn(side, 180)))
		var/turf/spot = get_ranged_target_turf(T, heading, steps)
		if(istype(spot, /turf/open/floor) && !spot.is_blocked_turf() && time_clear(src, spot, 10) && time_clear(T, spot, steps))
			tiles |= spot
	return tiles

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/safe_exit(turf/T, list/blocked)
	for(var/heading in GLOB.cardinals)
		var/turf/spot = get_step(T, heading)
		if(istype(spot, /turf/open/floor) && !(spot in blocked) && !spot.is_blocked_turf())
			return TRUE
	return FALSE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/cancel_cast()
	cast_id++
	skill_name = null
	channel = null
	QDEL_LIST(marks)
	QDEL_LIST(extra_marks)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/break_link()
	channel = null
	if(skill_name == "对射")
		QDEL_LIST(extra_marks)
		return
	var/pause = skill_name == "收缆" ? 15 : 6
	chain_due = 0
	visible_message(span_notice("[src]的[skill_name]被打断了！"))
	cancel_cast()
	casting_until = world.time + pause
	next_attack_at = casting_until

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/warn_tiles(list/tiles, list/storage, delay, datum/z121_fight_wave/chrono/wave)
	for(var/turf/T in tiles)
		var/obj/effect/time_fx/F = new(T)
		chrono_telegraph(F, delay)
		F.z121_time_wave = wave
		wave.wake_observers(T)
		storage += F
		QDEL_IN(F, delay + 2)

// Warnings and resolution share the same snapshot. Destroying an anchor invalidates its pending callback.
/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/begin(title, turf/T, list/tiles, delay, cooldown, amount = 0, kind = "blunt", pen = 0, mode = "ground", obj/structure/chrono_prop/P)
	if(!length(tiles))
		return
	skill_name = title
	channel = P
	cast_target = T
	cast_origin = get_turf(src)
	if(cooldown)
		hunt_cooldowns[title] = world.time + cooldown * 10
		hunt_next_cast = world.time + cast_gap
	casting_until = world.time + delay
	next_attack_at = max(next_attack_at, casting_until + 6)
	if(T != loc)
		dir = get_dir(src, T)
	visible_message(span_danger("[src]正在准备「[title]」！"))
	playsound(src, 'sound/magic/charged.ogg', 40, TRUE)
	var/datum/z121_fight_wave/chrono/wave = new(src, delay, title)
	if(mode == "weapon")
		wave.z121_blocked_by_antimagic = FALSE
	warn_tiles(tiles, marks, delay, wave)
	var/list/secondary = list()
	if(title == "收缆" && P)
		P.Beam(src, icon_state = "chain", time = delay, beam_color = "#DAA667", alpha = 210)
	if(title == "对射" && P)
		secondary = ray(P, T, 7)
		warn_tiles(secondary - tiles, extra_marks, delay, wave)
	if(title == "潮汐反转")
		for(var/turf/safe in area_tiles(T))
			trace(safe, "pulse", delay)
	else if(title == "吞时之环")
		var/turf/caster_tile = get_turf(src)
		if(caster_tile)
			for(var/turf/safe in area_tiles(caster_tile))
				trace(safe, "pulse", delay)
	cast_id++
	addtimer(CALLBACK(src, PROC_REF(strike), cast_id, tiles, secondary, amount, kind, pen, mode), delay)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/strike(serial, list/tiles, list/secondary, amount, kind, pen, mode)
	if(serial != cast_id || !hunt_owner || stat == DEAD || !skill_name)
		return
	var/title = skill_name
	var/obj/structure/chrono_prop/P = channel
	var/turf/center = cast_target
	var/turf/origin = cast_origin
	if(mode == "pull" || (title in list("刻名", "迟来一剑", "潮汐反转")))
		origin = center
	if(title == "收缆")
		origin = get_turf(P)
	cancel_cast()
	if(!origin || origin.z != z || !hunt_owner.hunt_inside(src))
		return
	// A newly erected wall at the focus must not transmit a blast to the far side.
	if(mode == "pull" && (!time_clear(cast_origin, center, 7) || chrono_path_blocked(center)))
		return
	var/list/impacts = list()
	for(var/turf/spot in tiles)
		if(spot == origin || (!chrono_path_blocked(spot) && time_clear(origin, spot, 10)))
			impacts |= spot
	if(title == "对射" && !QDELETED(P))
		for(var/turf/spot in secondary)
			if(!chrono_path_blocked(spot) && time_clear(P, spot, 7))
				impacts |= spot
	if(length(impacts))
		if(title == "倒读" || title == "逆流" || title == "昨日足迹")
			var/turf/end = impacts[length(impacts)]
			end.Beam(origin, time = 3)
		else if(title == "对射")
			cast_origin.Beam(center, time = 3)
			if(!QDELETED(P) && length(secondary))
				P.Beam(center, time = 3)
	visible_message(span_danger("[src]使出了「[title]」！"))
	playsound(origin, mode == "pull" ? 'sound/magic/gravity.ogg' : 'sound/magic/blade_burst.ogg', 45, TRUE)
	var/list/seen = list()
	var/effect = mode == "pull" || title == "潮汐反转" ? "gravity" : (mode == "weapon" ? "hit" : "shards")
	for(var/turf/spot in impacts)
		time_fx(spot, effect, 0, 5)
		if(title == "尘迹")
			trace(spot, "shards", 60)
		if(!amount)
			continue
		for(var/mob/living/carbon/human/H in spot)
			if((H in seen) || !is_valid_hunt_target(H))
				continue
			seen += H
			if(mode == "weapon")
				used_intent = a_intent
				if(H.checkmiss(src) || H.checkdefense(a_intent, src) || H.check_shields(src, amount, title, MELEE_ATTACK, pen))
					continue
			var/outer = title == "刻名" && get_dist(center, spot) > 1
			// time_hit applies the shared one-point reduction to pick wounds.
			var/hit = time_hit(src, H, outer ? 35 : amount, kind, (outer ? 1 : pen) + (kind == "stab" ? 1 : 0), src, effect_name = title, blockable_by_shield = (mode == "arrow"), magical = (mode != "weapon"))
			if(hit && mode == "pull" && !QDELETED(H) && H.stat != DEAD && H.loc != center)
				step_towards(H, center)
	switch(title)
		if("挑角")
			var/obj/structure/chrono_prop/echo = place_prop(/obj/structure/chrono_prop/stag, cast_origin, 16)
			begin("昨日足迹", center, replay, 14, 0, 38, "stab", 1, "ground", echo)
		if("借剑")
			for(var/obj/structure/chrono_prop/old in props.Copy())
				qdel(old)
			place_prop(/obj/structure/chrono_prop, cast_origin, 80)
		if("合卷", "立碑")
			if(!hunt_prey || !safe_exit(get_turf(hunt_prey), impacts))
				return
			for(var/turf/spot in impacts)
				if(!spot.is_blocked_turf())
					if(title == "合卷")
						place_prop(/obj/structure/chrono_prop/stone/page, spot, 40)
						if(phase_two)
							reading_due = world.time + 41
							reading_broken = FALSE
							casting_until = reading_due
							trace(spot, "paradox", 40)
					else
						place_prop(/obj/structure/chrono_prop/stone, spot, 90)
		if("提前卸货")
			for(var/turf/spot in impacts)
				if(length(props) < 2)
					place_prop(/obj/structure/chrono_prop/crate, spot, 120)
		if("落星")
			for(var/obj/structure/chrono_prop/old in props.Copy())
				qdel(old)
			place_prop(/obj/structure/chrono_prop/well, center, 70)
		if("收缆", "昨日足迹", "迟来一剑", "刻名", "潮汐反转")
			if(!QDELETED(P))
				qdel(P)
			if(title == "收缆" && phase_two && !chain_used && length(props))
				chain_due = world.time + 10
				hunt_next_cast = chain_due
				next_attack_at = chain_due + 1
				visible_message(span_warning("[src]反手握住了第二根锁链！"))
	after_strike(title, center, origin, impacts)

/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/proc/after_strike(title, turf/center, turf/origin, list/impacts)
	return
