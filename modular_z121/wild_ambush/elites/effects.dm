/obj/effect/z121_elite_warning
	name = "攻击预兆"
	icon = 'modular_z121/wild_ambush/elites/icons/effects.dmi'
	icon_state = "warning"
	layer = ABOVE_MOB_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/warn_tile(turf/place, duration, outer = FALSE)
	if(!place || duration <= 0)
		return
	var/obj/effect/z121_elite_warning/indicator = new(place)
	if(outer)
		indicator.icon_state = "outer"
	LAZYADD(attack_warnings, indicator)
	QDEL_IN(indicator, duration)
	return indicator

// 每步同时检查边界和地格内的实体，防止沿对角线穿过封死的墙角。
/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/clear_line(turf/start, turf/finish)
	if(!start || !finish || start.z != finish.z)
		return FALSE
	var/turf/previous = start
	for(var/turf/tile as anything in get_line(start, finish))
		if(tile == start)
			continue
		if(tile.opacity || tile.is_blocked_turf(exclude_mobs = TRUE) || !previous.Adjacent(tile))
			return FALSE
		previous = tile
	return previous == finish

/mob/living/simple_animal/hostile/retaliate/rogue/z121_elite/proc/can_land(turf/place)
	if(!isopenturf(place) || place.z != z || place.is_blocked_turf() || !place.can_traverse_safely(src))
		return FALSE
	if(istype(place, /turf/open/water))
		var/turf/open/water/water = place
		if(water.water_level >= 3)
			return FALSE
	if(locate(/mob/living) in place)
		return FALSE
	return TRUE
