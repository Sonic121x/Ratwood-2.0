/datum/action/cooldown/spell/z121_spatial_barrier/proc/raise_wall(turf/center, mob/living/caster)
	var/turf/origin = get_turf(caster)
	if(!origin || !center || origin.z != center.z || get_dist(origin, center) > SPELL_RANGE_GROUND)
		return FALSE

	// 射程按中心计算，两端可再向外延伸两格，但仍须在视线内。
	var/list/visible = view(SPELL_RANGE_GROUND + 2, caster)
	if(!(center in visible))
		return FALSE
	var/list/wall_step = dir2offset(turn(caster.dir, 90))
	var/placed = FALSE
	for(var/offset in -2 to 2)
		var/turf/tile = locate(center.x + offset * wall_step[1], center.y + offset * wall_step[2], center.z)
		if(!(tile in visible) || !can_place_wall(tile))
			continue
		new /obj/effect/forcefield/z121_spatial_barrier(tile)
		placed = TRUE
	return placed

/datum/action/cooldown/spell/z121_spatial_barrier/proc/can_place_wall(turf/tile)
	if(!isopenturf(tile) || tile.density)
		return FALSE
	for(var/atom/movable/occupant as anything in tile.contents)
		if(occupant.density || isliving(occupant))
			return FALSE
	return TRUE

/obj/effect/forcefield/z121_spatial_barrier
	name = "空间屏障"
	desc = "一层透明的空间壁隔开两侧，透过它仍能看清对面。"
	icon_state = "arcynewall"
	alpha = 180
	timeleft = 5 SECONDS

// 普通力场的父类会在爆炸中直接删除特效。
/obj/effect/forcefield/z121_spatial_barrier/ex_act(severity, target)
	return

/obj/effect/forcefield/z121_spatial_barrier/deconstruct(disassembled = TRUE)
	return
