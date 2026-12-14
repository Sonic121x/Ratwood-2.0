// 旧版 bullet_act() 即使没有锁定攻击者，也会直接 Goto 发射点。
/mob/living/simple_animal/hostile/boss/lich/Goto(target, delay, minimum_distance)
	if(z121_lich && !client)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/Move(atom/newloc, dir, step_x, step_y)
	if(z121_lich && !client && !z121_lich.in_arena(newloc))
		return FALSE
	return ..()

/datum/z121_lich_controller
	var/next_stride = 0
	var/stuck_since
	var/next_blink_at = 0
	var/turf/blink_destination
	var/turf/blink_origin
	var/blink_due
	var/obj/effect/z121_lich_warning/blink_mark

/datum/z121_lich_controller/proc/reset_movement()
	cancel_blink()
	next_blink_at = 0
	next_stride = 0
	stuck_since = null

// 接近最后可见位置后，向能看到拐角后方的邻格移动。只检查地形，绝不向隐藏目标寻路。
/datum/z121_lich_controller/proc/search_last_position()
	if(!last_seen || world.time >= search_until)
		last_seen = null
		return
	if(world.time < next_stride)
		return
	var/turf/origin = get_turf(boss)
	if(get_dist(origin, last_seen) > 1)
		maneuver(last_seen, TRUE)
		return
	var/turf/best
	var/most_revealed = 0
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!vacant(step) || get_dist(step, last_seen) > 2 || !origin.reachableTurftest(boss, step))
			continue
		var/revealed = 0
		for(var/turf/open/tile in range(2, last_seen))
			if(clear_path(step, tile) && !clear_path(origin, tile))
				revealed++
		if(revealed > most_revealed)
			most_revealed = revealed
			best = step
	if(best)
		maneuver(best, TRUE)
	else if(origin != last_seen)
		maneuver(last_seen, TRUE)
	else
		last_seen = null

// 正常走位后仍可起手施法。搜索时只用最后已知位置，不能因目标藏在墙后就跟着它转向。
/datum/z121_lich_controller/proc/maneuver(turf/goal, searching)
	if(!in_arena(goal) || world.time < next_stride || boss.anchored || boss.buckled || !(boss.mobility_flags & MOBILITY_MOVE))
		return searching
	var/turf/origin = get_turf(boss)
	var/distance = get_dist(origin, goal)
	// 仇恨表每秒更新，走位前重新确认视野，以免引用已经离场或潜行的玩家坐标。
	var/list/threats = list()
	var/nearby = 0
	for(var/mob/living/player in visible_players)
		if(!can_see_unit(player))
			continue
		threats += get_turf(player)
		if(get_dist(origin, player) <= 2)
			nearby++
	if(searching ? origin == goal : (!nearby && distance >= 4 && distance <= 7 && clear_path(origin, goal)))
		stuck_since = null
		return searching

	next_stride = world.time + max(5, boss.move_to_delay - 2 * (phase - 1))
	var/stuck = !isnull(stuck_since) && world.time >= stuck_since + 3 SECONDS
	if(nearby >= 2 && begin_blink(origin, goal, searching, threats))
		return TRUE

	var/turf/destination = choose_stride(origin, goal, searching, stuck || searching, threats)
	var/moved = destination && boss.Move(destination, get_dir(origin, destination))
	// 踩入玩家布设的火幕后可能就在本次 Move 内死亡或失去行动能力。
	if(QDELETED(src) || !active())
		return TRUE
	if(moved)
		if(!stuck || position_score(destination, goal, searching, threats) > position_score(origin, goal, searching, threats))
			stuck_since = null
		return searching
	if(isnull(stuck_since))
		stuck_since = world.time
	if(stuck || nearby || (!searching && distance <= 2))
		if(begin_blink(origin, goal, searching, threats))
			return TRUE
	return searching

// 取最短路径的第一步。平时只看相邻格，受阻或搜索时向四周扩展至多四步，
// 允许绕开柱子或护卫。避免从 SSfastprocess 调用可能休眠的全图寻路。
/datum/z121_lich_controller/proc/choose_stride(turf/origin, turf/goal, searching, detour, list/threats)
	var/list/queue = list(origin)
	var/list/depth = list()
	var/list/first_step = list()
	depth[origin] = 0
	var/turf/chosen
	var/best = position_score(origin, goal, searching, threats)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		if(depth[current] >= (detour ? 4 : 1))
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(current, direction)
			if(!tile || !isnull(depth[tile]) || !vacant(tile) || !current.reachableTurftest(boss, tile))
				continue
			queue += tile
			depth[tile] = depth[current] + 1
			first_step[tile] = current == origin ? tile : first_step[current]
			var/score = position_score(tile, goal, searching, threats) - 0.05 * depth[tile]
			if(score > best)
				chosen = first_step[tile]
				best = score
	return chosen

/datum/z121_lich_controller/proc/position_score(turf/tile, turf/goal, searching, list/threats)
	var/distance = get_dist(tile, goal)
	var/axis_distance = abs(tile.x - goal.x) + abs(tile.y - goal.y)
	if(searching)
		return -axis_distance
	// 斜向接近时，走一步可能仍在同一格距上，用两轴距离打破平局。
	var/score = -8 * abs(distance - 5) + 0.25 * (distance < 4 ? axis_distance : -axis_distance)
	if(clear_path(tile, goal))
		score += 12
	for(var/turf/threat as anything in threats)
		score -= 15 * max(0, 3 - get_dist(tile, threat))
	return score

/datum/z121_lich_controller/proc/blink_allowed(turf/origin, turf/tile)
	if(!vacant(tile) || !tile.can_traverse_safely(boss))
		return FALSE
	var/distance = get_dist(origin, tile)
	return distance >= 3 && distance <= 6 && clear_path(origin, tile)

/datum/z121_lich_controller/proc/begin_blink(turf/origin, turf/goal, searching, list/threats)
	if(world.time < next_blink_at || HAS_TRAIT(boss, TRAIT_NO_TELEPORT))
		return FALSE
	var/best = position_score(origin, goal, searching, threats)
	var/turf/chosen
	for(var/turf/open/tile in range(6, origin))
		if(!blink_allowed(origin, tile))
			continue
		var/score = position_score(tile, goal, searching, threats)
		if(score + 0.8 <= best)
			continue
		var/exits = 0
		for(var/direction in GLOB.cardinals)
			if(vacant(get_step(tile, direction)))
				exits++
		if(!exits)
			continue
		score += exits * 0.2
		if(score > best)
			chosen = tile
			best = score
	next_blink_at = world.time + 1 SECONDS
	if(!chosen)
		return FALSE
	blink_origin = origin
	blink_destination = chosen
	blink_due = world.time + 0.6 SECONDS
	blink_mark = new(chosen)
	blink_mark.name = "大巫妖的闪现落点"
	blink_mark.color = GLOW_COLOR_ZIZO
	boss.visible_message(span_warning("大巫妖的身影逐渐淡去，紫色的雾气在远处凝聚！"))
	return TRUE

/datum/z121_lich_controller/proc/advance_blink()
	if(!active() || boss.loc != blink_origin || boss.anchored || boss.buckled || !(boss.mobility_flags & MOBILITY_MOVE))
		cancel_blink()
		return
	if(world.time < blink_due)
		return
	var/turf/origin = blink_origin
	var/turf/destination = blink_destination
	cancel_blink()
	// 玩家可以抢占预警格阻止闪现，不能在结算时改换一个未经预告的落点。
	if(!blink_allowed(origin, destination))
		return
	if(!do_teleport(boss, destination, channel = TELEPORT_CHANNEL_MAGIC) || QDELETED(boss) || boss.loc != destination)
		return
	new /obj/effect/temp_visual/small_smoke/halfsecond(origin)
	new /obj/effect/temp_visual/small_smoke/halfsecond(destination)
	playsound(destination, 'sound/magic/blink.ogg', 65, TRUE)
	next_blink_at = world.time + 12 SECONDS
	stuck_since = null
	recover_until = max(recover_until, world.time + 0.4 SECONDS)

/datum/z121_lich_controller/proc/cancel_blink()
	QDEL_NULL(blink_mark)
	blink_destination = null
	blink_origin = null
	blink_due = null
