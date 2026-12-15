/datum/z121_lich_controller
	var/datum/weakref/blocked_wall
	var/blocked_since
	var/turf/breach_memory
	var/breach_search_until = 0
	var/shelter_attempted = FALSE

/datum/z121_lich_controller/proc/reset_barrier()
	blocked_wall = null
	blocked_since = null
	breach_memory = null
	breach_search_until = 0
	shelter_attempted = FALSE

// 只处理有召唤来源的指定类型。地图预置墙、管理员囚笼和其它特殊子类型都不能成为目标。
/datum/z121_lich_controller/proc/breachable_wall(turf/tile, allow_shelter)
	if(!in_arena(tile))
		return null
	for(var/obj/structure/forcefield_weak/wall in tile)
		if(QDELETED(wall) || !wall.caster || !wall.density || (wall.resistance_flags & INDESTRUCTIBLE))
			continue
		if(wall.type != /obj/structure/forcefield_weak && wall.type != /obj/structure/forcefield_weak/ice)
			if(!allow_shelter || wall.type != /obj/structure/forcefield_weak/shelter_wall)
				continue
		// 仅在检查这段墙所在的地格时排除墙本身，不能穿透同格的其它屏障。
		if(open_tile(tile, path_breach, breach_target = wall))
			return wall
	return null

// 沿实际射线找到首个阻挡点。斜向两侧同时封死时，只能破坏靠近巫妖的一侧。
/datum/z121_lich_controller/proc/first_barrier(turf/origin, turf/goal, allow_shelter)
	if(!in_arena(origin) || !in_arena(goal))
		return null
	var/turf/previous = origin
	for(var/turf/tile as anything in get_line(origin, goal))
		if(tile == origin)
			continue
		if(get_dist(origin, tile) > 10)
			break
		if(tile.x != previous.x && tile.y != previous.y)
			var/turf/side = locate(previous.x, tile.y, tile.z)
			var/turf/other = locate(tile.x, previous.y, tile.z)
			if(!open_tile(side, path_breach) && !open_tile(other, path_breach))
				var/obj/structure/forcefield_weak/wall = breachable_wall(side, allow_shelter)
				if(wall)
					return wall
				return breachable_wall(other, allow_shelter)
		if(!open_tile(tile, path_breach))
			return breachable_wall(tile, allow_shelter)
		previous = tile
	return null

/datum/z121_lich_controller/proc/track_barrier()
	// 搜索走位可能清掉 last_seen。只在本轮搜索开始时保存之前亲眼见过的地格。
	if(focus)
		if(breach_search_until)
			reset_barrier()
	else if(!searching())
		reset_barrier()
		return
	else if(breach_search_until != search_until)
		reset_barrier()
		breach_search_until = search_until
		breach_memory = last_seen
	var/turf/goal = focus ? last_seen : breach_memory
	var/obj/structure/forcefield_weak/wall = first_barrier(boss.loc, goal, !focus && !shelter_attempted)
	if(!wall)
		blocked_wall = null
		blocked_since = null
		return
	// 绕向墙端时可能对准相邻墙段，同一堵墙仍在持续阻挡。换墙或通路恢复则重新计时。
	var/obj/structure/forcefield_weak/previous = blocked_wall?.resolve()
	if(previous == wall)
		return
	if(!previous || previous.type != wall.type || previous.caster != wall.caster || get_dist(previous, wall) > 1)
		blocked_since = world.time
	blocked_wall = WEAKREF(wall)

/datum/z121_lich_controller/proc/try_breach()
	if(isnull(blocked_since) || world.time < blocked_since + 3 SECONDS)
		return FALSE
	var/obj/structure/forcefield_weak/wall = blocked_wall?.resolve()
	if(!wall || !begin_spell(/datum/z121_lich_cast/breach, get_turf(wall)))
		return FALSE
	if(wall.type == /obj/structure/forcefield_weak/shelter_wall)
		shelter_attempted = TRUE
	return TRUE

/datum/z121_lich_cast/breach
	label = "奥术崩解"
	warning = "大巫妖正在撕裂屏障！"
	harmless = TRUE
	major = FALSE
	windup = 1.5 SECONDS
	cooldown = 12 SECONDS
	var/datum/weakref/marked_wall

/datum/z121_lich_cast/breach/select_tiles()
	var/obj/structure/forcefield_weak/wall = controller.blocked_wall?.resolve()
	if(!wall || wall.loc != aim || controller.first_barrier(origin, aim, TRUE) != wall)
		return
	marked_wall = WEAKREF(wall)
	tiles += aim

/datum/z121_lich_cast/breach/release()
	// 结算时只认预警的原实例。墙已移除、被替换或前方出现新屏障都视为落空。
	var/obj/structure/forcefield_weak/wall = marked_wall?.resolve()
	if(!wall || wall.loc != aim || controller.first_barrier(origin, aim, TRUE) != wall)
		return
	remember_effect(new /obj/effect/temp_visual/zizo_crack(aim))
	wall.take_damage(200, BRUTE)
