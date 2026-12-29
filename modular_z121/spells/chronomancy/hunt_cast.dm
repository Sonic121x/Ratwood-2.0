/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_cast(mob/living/L, skill)
	if(!L || casting_until > world.time)
		return FALSE
	var/dmg
	var/kind
	var/pen
	var/delay
	var/pull = FALSE
	switch(skill)
		if("时序撕裂")
			dmg = 35
			kind = "stab"
			pen = 2
			delay = 12
		if("交错扑杀")
			dmg = 35
			kind = "piercing"
			pen = 1
			delay = 12
		if("千刃回响")
			dmg = 45
			kind = "slash"
			pen = 2
			delay = 15
		if("针型聚焦")
			dmg = 55
			kind = "piercing"
			pen = 0
			delay = 15
		if("土归土")
			dmg = 65
			kind = "stab"
			pen = 2
			delay = 15
		if("引力坍缩")
			dmg = 45
			kind = "blunt"
			pen = 0
			delay = 15
			pull = TRUE
		if("破碎的明日")
			dmg = 60
			kind = "stab"
			pen = 2
			delay = 15
		else
			return FALSE
	var/list/pattern = hunt_pattern(L, skill)
	if(!pattern || !pattern.len)
		return FALSE
	var/turf/locked_center = skill == "千刃回响" ? get_turf(src) : get_turf(L)
	casting_until = world.time + delay
	visible_message("<span class='danger'>[src]开始施展[skill]！</span>")
	var/datum/z121_fight_wave/chrono/wave = new(src, delay)
	// 中心格只有魔法伤害，周围格还可能被强制拉向中心。
	var/datum/z121_fight_wave/chrono/drag
	if(pull && locked_center)
		drag = new(src, delay, "引力坍缩")
		drag.z121_blocked_by_antimagic = FALSE
	for(var/turf/T in pattern)
		if(T)
			time_fx(T, "danger", 0, delay, (drag && T != locked_center) ? drag : wave)
	var/turf/warning_turf = (skill == "时序撕裂" || skill == "千刃回响") ? get_turf(src) : locked_center
	if(warning_turf)
		playsound(warning_turf, 'sound/magic/charged.ogg', 50, TRUE)
	addtimer(CALLBACK(src, PROC_REF(hunt_cast_resolve), pattern, locked_center, skill, dmg, kind, pen, pull), delay)
	return TRUE

/mob/living/simple_animal/hostile/rogue/chrono_interferer/proc/hunt_cast_resolve(list/pattern, turf/locked_center, skill, dmg, kind, pen, pull)
	if(QDELETED(src) || stat == DEAD || !hunt_owner)
		return
	var/impact = "shards"
	switch(skill)
		if("千刃回响", "交错扑杀", "时序撕裂")
			impact = "hit"
		if("针型聚焦", "土归土")
			impact = "pulse"
		if("引力坍缩")
			impact = "gravity"
		if("破碎的明日")
			impact = "paradox"
	var/resolved = FALSE
	var/list/seen = list()
	for(var/turf/T in pattern)
		if(!T)
			continue
		// 预警只锁定范围，残影被击碎后撤销由它提供的攻击。
		if(skill == "千刃回响" && get_dist(locked_center, T) > 1)
			var/has_echo = FALSE
			for(var/obj/structure/time_echo/hunt/E in hunt_images)
				if(!QDELETED(E) && get_dist(E, T) <= 1)
					has_echo = TRUE
					break
			if(!has_echo)
				continue
		// 只在通过残影存活检查的格子播放，即使玩家及时躲开也能看到攻击。
		time_fx(T, impact, 0, 5)
		if(!resolved)
			resolved = TRUE
			playsound(T, pull ? 'sound/magic/gravity.ogg' : 'sound/magic/blade_burst.ogg', 45, TRUE)
		var/hits = pattern[T]
		if(skill == "交错扑杀" && !length(hunt_images))
			hits = 1
		if(hits < 1)
			hits = 1
		if(hits > 2)
			hits = 2
		for(var/mob/living/carbon/human/H in T)
			if(!H || QDELETED(H) || H.stat == DEAD || !is_valid_hunt_target(H) || (H in seen))
				continue
			for(var/i = 1, i <= hits, i++)
				if(!H || QDELETED(H) || H.stat == DEAD || !is_valid_hunt_target(H))
					break
				record_contribution(H)
				time_hit(src, H, dmg, kind, pen, src, null, null, skill)
			seen += H
			if(pull && locked_center && H && !QDELETED(H) && H.stat != DEAD && is_valid_hunt_target(H) && get_turf(H) != locked_center)
				step_towards(H, locked_center)
	if(resolved)
		visible_message("<span class='danger'>[src]的[skill]在锁定区域爆发！</span>")
	casting_until = 0
