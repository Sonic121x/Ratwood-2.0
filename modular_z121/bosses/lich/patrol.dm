// 巡搜只记地形和巫妖自己的足迹。路线与最后目击地格分离，不能用于瞄准或破墙。
/datum/z121_lich_controller
	var/list/patrol_path = list()
	var/list/patrol_seen = list()
	var/list/patrol_walked = list()
	var/next_patrol_plan = 0

/datum/z121_lich_controller/proc/reset_patrol()
	patrol_path.Cut()
	patrol_seen.Cut()
	patrol_walked.Cut()
	next_patrol_plan = 0

/datum/z121_lich_controller/proc/patrol_arena()
	if(world.time < next_stride || !can_stride())
		return
	var/turf/origin = boss.loc
	if(!length(patrol_path))
		if(world.time < next_patrol_plan)
			return
		next_patrol_plan = world.time + 1 SECONDS
		plan_patrol(origin)
		if(!length(patrol_path))
			return

	// 路径倒序保存。位移、新墙、火幕或占位都可能使缓存的下一步失效。
	var/turf/step_tile = patrol_path[length(patrol_path)]
	if(!step_tile || get_dist(origin, step_tile) != 1 || !(get_dir(origin, step_tile) in GLOB.cardinals))
		patrol_path.Cut()
		return
	if(!vacant(step_tile) || !origin.reachableTurftest(boss, step_tile) || fire_at(step_tile))
		failed_steps[step_tile] = world.time + 3 SECONDS
		patrol_path.Cut()
		return
	pace_stride()
	patrol_seen[origin] = world.time
	patrol_walked[origin] = world.time
	patrol_path.len--
	if(!take_stride(origin, step_tile) && !QDELETED(src))
		patrol_path.Cut()

// reachableTurftest 还会询问格上所有角色能否通行。远处只查地形，避免搜索路线暴露隐藏者。
/datum/z121_lich_controller/proc/search_passage(mob/living/walker, turf/from, turf/tile)
	if(!open_tile(tile, path_occupy) || !tile.can_traverse_safely(walker))
		return FALSE
	var/direction = get_dir(from, tile)
	for(var/obj/structure/fluff/statue/statue in from)
		if(direction == statue.dir)
			return FALSE
	for(var/obj/obstacle in tile)
		if(!obstacle.CanAStarPass(null, REVERSE_DIR(direction), walker))
			return FALSE
	return TRUE

// 用有上限的广度优先搜索绕过长墙。只有即将踏入的相邻格需要检查角色占位。
/datum/z121_lich_controller/proc/plan_patrol(turf/origin)
	var/list/queue = list(origin)
	var/list/depth = list()
	var/list/parent = list()
	depth[origin] = 0
	patrol_seen[origin] = world.time
	var/index = 1
	while(index <= length(queue) && length(depth) < patrol_tile_limit)
		var/turf/current = queue[index++]
		if(depth[current] >= patrol_step_limit)
			break
		for(var/direction in GLOB.cardinals)
			if(length(depth) >= patrol_tile_limit)
				break
			var/turf/tile = get_step(current, direction)
			if(!tile || !isnull(depth[tile]))
				continue
			// 不可通行的地格也计入本轮预算。
			depth[tile] = -1
			if(world.time < failed_steps[tile] || !search_passage(boss, current, tile) || fire_at(tile))
				continue
			depth[tile] = depth[current] + 1
			parent[tile] = current
			queue += tile
			if(sight_clear(origin, tile))
				patrol_seen[tile] = world.time

	var/turf/goal
	var/best = -INFINITY
	for(var/turf/tile as anything in queue)
		if(tile == origin)
			continue
		// 优先探索从未见过的区域和能打开新视野的转角。大厅全可见时走向较远的空地。
		var/visible = patrol_seen[tile] == world.time
		var/score = visible ? depth[tile] * 0.5 : -depth[tile] * 0.5
		score += isnull(patrol_seen[tile]) ? 40 : min(30, (world.time - patrol_seen[tile]) / (1 SECONDS))
		if(!isnull(patrol_walked[tile]))
			score -= max(0, 20 - (world.time - patrol_walked[tile]) / (1 SECONDS))
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(tile, direction)
			if(!neighbor || isnull(depth[neighbor]) || depth[neighbor] < 0)
				continue
			if(patrol_seen[neighbor] != world.time)
				score += 2
			else if(!visible)
				score += 3
		if(score > best)
			best = score
			goal = tile
	while(goal && goal != origin)
		patrol_path += goal
		goal = parent[goal]
