#define Z121_FIRE_CURTAIN 1
#define Z121_FIRE_GROUND 2
#define Z121_FIRE_SPECIAL 4

#include "ai_fight_fire_recap.dm"
#include "ai_fight_fire_escape.dm"

/datum/z121_ai_fight
	/// 只记亲眼见过的有害火格。失去视野后保留，重新看到空地才移除。
	var/list/burning_tiles = list()
	/// 同一片火系预警可能有不同起火时间，不能用标记的默认寿命推断命中时间。
	var/list/fire_warnings = list()
	var/list/other_unknown_warnings = list()
	var/fire_revision = 0
	var/list/avoided_fires = list()
	var/turf/fire_route_blocker
	var/turf/fire_route_origin
	var/turf/fire_route_goal
	var/fire_route_waiting = FALSE
	var/fire_route_gap = FALSE

/datum/z121_ai_fight/proc/fire_hazard(obj/effect/flame)
	if(QDELETED(flame) || !flame.alpha || flame.invisibility > fighter.see_invisible)
		return 0
	// 灼烧烈焰另施加剧痛。普通抗火、悬浮或被抛入火幕时的短暂宽限都不是免疫。
	if(istype(flame, /obj/effect/hotspot/timesoldier_fire))
		return (HAS_TRAIT(fighter, TRAIT_NOFIRE) && HAS_TRAIT(fighter, TRAIT_NOPAIN)) ? 0 : Z121_FIRE_SPECIAL
	if(HAS_TRAIT(fighter, TRAIT_NOFIRE))
		return 0
	if(istype(flame, /obj/effect/curtain_fire))
		return Z121_FIRE_CURTAIN
	var/obj/effect/hotspot/vampiric/wall = flame
	if(istype(wall))
		return fighter.clan == wall.owner_clan ? 0 : Z121_FIRE_SPECIAL
	return Z121_FIRE_GROUND

/datum/z121_ai_fight/proc/observe_ground_fire(list/visible)
	var/list/seen = list()
	for(var/obj/effect/flame in visible)
		if(!istype(flame, /obj/effect/curtain_fire) && !istype(flame, /obj/effect/hotspot))
			continue
		if(!isturf(flame.loc) || !chase_tile_visible(flame.loc, visible))
			continue
		var/kind = fire_hazard(flame)
		if(kind)
			seen[flame.loc] |= kind
	for(var/turf/tile as anything in burning_tiles)
		if(!seen[tile] && chase_tile_visible(tile, visible))
			set_fire_tile(tile, 0)
	for(var/turf/tile as anything in seen)
		set_fire_tile(tile, seen[tile])

/datum/z121_ai_fight/proc/mark_ground_fire()
	for(var/turf/tile as anything in burning_tiles)
		warned_turfs[tile] = -1
	recap_fire_position(burning_tiles[fighter.loc])

/datum/z121_ai_fight/proc/set_fire_tile(turf/tile, mask)
	var/old = burning_tiles[tile] || 0
	if(old == mask)
		return
	if(mask)
		burning_tiles[tile] = mask
		recap_fire_seen(mask & ~old)
		warned_turfs[tile] = -1
	else
		burning_tiles -= tile
		avoided_fires -= tile
		// 落脚前的实时复核也可能在一轮预警扫描之间发现熄火。保留其它来源的预警。
		if(!fire_warnings[tile] && !other_unknown_warnings[tile])
			var/list/hits = warning_impacts[tile]
			if(length(hits))
				warned_turfs[tile] = hits[1]
			else
				warned_turfs -= tile
	if(old && mask)
		return
	fire_revision++
	next_escape_retry = 0
	if(mask)
		if(tile in path)
			note_fire_avoidance(tile)
			path = null
			repath_at = 0
		if(tile in search_path)
			search_path = null
	else
		// 一面火墙出现缺口，即使熄灭的不是最初挡住直线的那一格也可重新靠近。
		var/on_boundary = FALSE
		for(var/direction in GLOB.cardinals)
			var/turf/from = get_step(tile, direction)
			if(from && (failed_edges?[from] & GLOB.reverse_dir[direction]))
				on_boundary = TRUE
				break
		if(on_boundary || (fire_route_blocker && tile.z == fire_route_blocker.z && get_dist(tile, fire_route_blocker) <= 1))
			fire_route_gap = fire_route_waiting
			repath_at = 0
			path = null

// 只在实际落脚前复查少量地格。普通寻路展开节点时直接用本轮扫描和已有记忆。
/datum/z121_ai_fight/proc/fire_at_step(turf/tile)
	if(!tile)
		return 0
	if(!burning_tiles[tile] && !(locate(/obj/effect/curtain_fire) in tile) && !(locate(/obj/effect/hotspot) in tile))
		return 0
	if(!sees(tile))
		return burning_tiles[tile]
	var/mask = 0
	for(var/obj/effect/curtain_fire/curtain in tile)
		mask |= fire_hazard(curtain)
	for(var/obj/effect/hotspot/flame in tile)
		mask |= fire_hazard(flame)
	set_fire_tile(tile, mask)
	return mask

/datum/z121_ai_fight/proc/blocking_fire(turf/from, turf/destination, live = TRUE)
	if(!destination || !from)
		return
	if(live ? fire_at_step(destination) : burning_tiles[destination])
		return destination
	// 原生斜移可能停在任一个正交格。
	if(from.x != destination.x && from.y != destination.y)
		var/turf/vertical = locate(from.x, destination.y, from.z)
		var/turf/horizontal = locate(destination.x, from.y, from.z)
		if(live ? fire_at_step(vertical) : burning_tiles[vertical])
			return vertical
		if(live ? fire_at_step(horizontal) : burning_tiles[horizontal])
			return horizontal

// 混乱会使原生 client.Move 随机转向。普通走位先排除可能偏入火区的输入，
// 不拦截原生位移或预判随机结果，紧急撤离仍按实际落点重算。
/datum/z121_ai_fight/proc/confused_fire_risk(turf/origin, turf/destination)
	var/planned = get_dir(origin, destination)
	for(var/direction in GLOB.alldirs)
		if(direction == planned || (fighter.confused <= 40 && !(direction & planned) && direction != turn(planned, 90) && direction != turn(planned, -90)))
			continue
		var/turf/risk = blocking_fire(origin, get_step(origin, direction), FALSE)
		if(risk)
			return risk

/datum/z121_ai_fight/proc/note_fire_avoidance(turf/destination)
	if(!destination || avoided_fires[destination])
		return
	avoided_fires[destination] = TRUE
	recap_fire_avoid()

/datum/z121_ai_fight/proc/clear_fire_route()
	fire_route_blocker = null
	fire_route_origin = null
	fire_route_goal = null
	fire_route_waiting = FALSE
	fire_route_gap = FALSE

// 只跟踪实际追击方向上妨碍进入射程的火，不能把隔火仍可命中的目标当成受阻。
/datum/z121_ai_fight/proc/observe_fire_route(turf/origin, turf/goal, datum/intent/intent)
	if(fire_route_goal && (fire_route_goal != goal || (!fire_route_gap && !burning_tiles[fire_route_blocker])))
		clear_fire_route()
	if(!length(burning_tiles) || fire_route_blocker || !origin || !goal || origin.z != goal.z)
		return
	var/turf/step = origin
	while(step && get_dist(step, goal) > max(1, intent.reach))
		var/turf/next = get_step(step, get_dir(step, goal))
		fire_route_blocker = blocking_fire(step, next, FALSE)
		if(fire_route_blocker)
			fire_route_origin = origin
			fire_route_goal = goal
			note_fire_avoidance(fire_route_blocker)
			return
		step = next

/datum/z121_ai_fight/proc/fire_route_stalled()
	// 转角后的火不一定在直线上。只认本次寻路确实遇到、朝目标推进且除火以外能走的边。
	if(!fire_route_blocker && length(burning_tiles) && length(failed_edges))
		for(var/turf/tile as anything in burning_tiles)
			if(tile.z != path_goal.z || get_dist(tile, path_goal) >= get_dist(failed_origin, path_goal))
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/from = get_step(tile, direction)
				if(!from || !(failed_edges[from] & GLOB.reverse_dir[direction]) || !from.z121_walk_edge(fighter, tile, null) || visible_trap_on(tile))
					continue
				fire_route_blocker = tile
				fire_route_goal = path_goal
				note_fire_avoidance(tile)
				break
			if(fire_route_blocker)
				break
	if(!fire_route_blocker || fire_route_waiting)
		return
	fire_route_origin = fighter.loc
	fire_route_waiting = TRUE
	recap_fire_blocked()

/datum/z121_ai_fight/proc/fire_route_advanced(datum/intent/intent)
	if(!fire_route_blocker || QDELETED(src))
		return
	if(is_searching() || last_seen_tile != fire_route_goal)
		clear_fire_route()
		return
	if(fighter.loc == fire_route_origin)
		return
	if(fire_route_gap)
		recap_fire_resumed()
	else if(!attack_lane_clear(fighter.loc, fire_route_goal, intent))
		return
	else if(burning_tiles[fire_route_blocker])
		recap_fire_detour()
	clear_fire_route()

#undef Z121_FIRE_CURTAIN
#undef Z121_FIRE_GROUND
#undef Z121_FIRE_SPECIAL
