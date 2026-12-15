// 真实撞停按有向边记忆。短期角色堵路另走 stopped_edges，不能因起身清掉建筑记录。
/datum/z121_structure_stop
	var/datum/weakref/blocker
	var/turf/tile
	var/turf/origin
	var/turf/destination
	var/facing
	var/solid
	var/anchored
	var/locked
	var/opened
	var/at
	var/ran
	var/label

/datum/z121_structure_stop/New(obj/structure/obstacle, turf/from, turf/next_tile, running)
	..()
	blocker = WEAKREF(obstacle)
	tile = obstacle.loc
	origin = from
	destination = next_tile
	facing = obstacle.dir
	solid = obstacle.density
	anchored = obstacle.anchored
	if(istype(obstacle, /obj/structure/mineral_door))
		var/obj/structure/mineral_door/door = obstacle
		locked = door.locked
		opened = door.door_opened
	else if(istype(obstacle, /obj/structure/closet))
		var/obj/structure/closet/storage = obstacle
		opened = storage.opened
	at = world.time
	ran = running
	label = obstacle.building_label_display("name", initial(obstacle.name))

/datum/z121_structure_stop/proc/unchanged()
	var/obj/structure/current = blocker?.resolve()
	if(!current || current.loc != tile || current.dir != facing || current.density != solid || current.anchored != anchored)
		return FALSE
	var/obj/structure/mineral_door/door = current
	if(istype(door))
		return door.locked == locked && door.door_opened == opened
	var/obj/structure/closet/storage = current
	return !istype(storage) || storage.opened == opened

/datum/z121_ai_fight
	var/list/structure_stops
	var/turf/attempted_tile
	var/datum/z121_structure_stop/bump_sample
	var/obj/structure/mineral_door/door_action
	var/datum/z121_structure_stop/opening_door
	var/datum/z121_structure_stop/route_obstacle
	var/turf/obstacle_goal
	var/obstacle_waiting = FALSE
	var/list/recognized_obstacles = list()
	var/list/last_collisions = list()
	var/last_run_bump
	var/list/collision_fall
	var/list/collision_rise
	var/structure_detours = 0
	var/structure_waits = 0
	var/structure_brakes = 0
	var/structure_bumps = 0
	var/repeat_bumps = 0
	var/changed_after_rise = 0
	var/door_attempts = 0
	var/door_openings = 0
	var/door_failures = 0

/datum/z121_ai_fight/proc/clear_obstacle_memory()
	structure_stops = null
	attempted_tile = null
	bump_sample = null
	door_action = null
	opening_door = null
	last_run_bump = null
	collision_fall = null
	collision_rise = null
	clear_structure_route()

/datum/z121_ai_fight/proc/clear_structure_route()
	route_obstacle = null
	obstacle_goal = null
	obstacle_waiting = FALSE

/datum/z121_ai_fight/proc/blocked_by_structure(turf/from, turf/next_tile)
	var/list/exits = structure_stops?[from]
	var/datum/z121_structure_stop/stop = exits?[next_tile]
	if(!stop)
		return FALSE
	if(stop.unchanged())
		return TRUE
	exits -= next_tile
	if(!length(exits))
		structure_stops -= from
	return FALSE

/datum/z121_ai_fight/proc/block_structure_edge(datum/z121_structure_stop/stop)
	var/list/exits = structure_stops?[stop.origin]
	if(!exits)
		exits = list()
		LAZYSET(structure_stops, stop.origin, exits)
	exits[stop.destination] = stop
	forget_route()
	reset_rest_route()
	search_path = null
	search_retry_at = 0
	last_stop_at = world.time

// Bump 早于建筑 Bumped 的原生定身、伤害和切步行。这里只取样，移动返回后才撤销跑步。
/datum/z121_ai_fight/proc/observe_structure_bump(mob/living/mover, atom/obstacle)
	SIGNAL_HANDLER
	if(!moving || mover != fighter || !istype(obstacle, /obj/structure) || istype(obstacle, /obj/structure/stairs))
		return
	if(obstacle == door_action)
		opening_door = new(door_action, mover.loc, attempted_tile)
		door_attempts++
		return
	observe_bench_bump(mover, obstacle)
	if(!attempted_tile || mover.throwing || mover.force_moving || !isturf(mover.loc) || !isturf(obstacle.loc))
		return
	var/turf/from = mover.loc
	var/turf/next_tile = obstacle.loc == from ? attempted_tile : obstacle.loc
	if(from == next_tile || from.z != next_tile.z || get_dist(from, next_tile) != 1)
		return
	bump_sample = new(obstacle, from, next_tile, mover.m_intent == MOVE_INTENT_RUN)

/datum/z121_ai_fight/proc/resolve_structure_bump(purpose)
	var/datum/z121_structure_stop/stop = bump_sample
	bump_sample = null
	if(!stop || fighter.loc != stop.origin)
		return FALSE
	var/repeated = blocked_by_structure(stop.origin, stop.destination)
	block_structure_edge(stop)
	recap_stopped_steps++
	structure_bumps++
	if(repeated)
		repeat_bumps++
	var/direction = get_direction_display(get_dir(stop.origin, stop.destination))
	var/list/detail = list("秒" = (stop.at - recap_clock_start) / (1 SECONDS), "建筑" = stop.label, "方向" = direction, "目的" = purpose || "接近寻路", "移动" = stop.ran ? "奔跑" : "步行", "重复" = repeated ? "是" : "否")
	last_collisions += list(detail)
	if(length(last_collisions) > 5)
		last_collisions.Cut(1, 2)
	last_run_bump = stop.ran ? stop.at : null
	collision_rise = null
	dummy_record?.event("建筑撞停", "[stop.label]·[detail["目的"]]·[detail["移动"]]·[direction]")
	stop_short_chase()
	return TRUE

// 仅记录时序相关性。原生延迟击倒与第三方攻击可能落在同一时间段。
/datum/z121_ai_fight/proc/mark_collision_fall()
	if(!isnull(last_run_bump) && world.time <= last_run_bump + 1.5 SECONDS)
		collision_fall = last_collisions[length(last_collisions)]
		collision_fall["随后倒地秒"] = (world.time - last_run_bump) / (1 SECONDS)
	last_run_bump = null

/datum/z121_ai_fight/proc/mark_collision_rise()
	collision_rise = collision_fall
	collision_fall = null

/datum/z121_ai_fight/proc/structure_step_taken(turf/from, turf/next_tile)
	if(collision_rise)
		collision_rise["起身后首步"] = get_direction_display(get_dir(from, next_tile))
		if(collision_rise["起身后首步"] != collision_rise["方向"])
			changed_after_rise++
		collision_rise = null
	if(!route_obstacle || from != route_obstacle.origin)
		return
	if(next_tile != route_obstacle.destination && route_obstacle.unchanged())
		structure_detours++
		dummy_record?.event("建筑改道", route_obstacle.label)
	clear_structure_route()

// 只记眼前直路或待走的缓存首步，不把寻路队列展开的每条边都算成事件。
/datum/z121_ai_fight/proc/observe_structure_route(turf/origin, turf/goal, datum/intent/intent)
	if(route_obstacle)
		if(obstacle_goal == goal && origin == route_obstacle.origin && route_obstacle.unchanged())
			return
		if(obstacle_goal == goal)
			path = null
			repath_at = 0
		clear_structure_route()
	var/turf/step = length(path) && path_goal == goal ? path[1] : get_step(origin, get_dir(origin, goal))
	if(!step || step == goal || attack_lane_clear(origin, goal, intent))
		return
	var/obj/structure/blocker = origin.z121_step_obstacle(fighter, step)
	if(!blocker || !sees(blocker))
		return
	route_obstacle = new(blocker, origin, step)
	obstacle_goal = goal
	recognized_obstacles[route_obstacle.label]++
	dummy_record?.event("建筑挡路", route_obstacle.label)
	if(fighter.m_intent == MOVE_INTENT_RUN)
		brake_at_structure(blocker)

/turf/proc/z121_step_obstacle(mob/living/walker, turf/next_tile)
	if(!next_tile || z != next_tile.z || get_dist(src, next_tile) != 1)
		return
	if(ISDIAGONALDIR(get_dir(src, next_tile)))
		var/turf/across = locate(next_tile.x, y, z)
		var/turf/along = locate(x, next_tile.y, z)
		return z121_structure_blocker(walker, across) || across.z121_structure_blocker(walker, next_tile) || z121_structure_blocker(walker, along) || along.z121_structure_blocker(walker, next_tile)
	return z121_structure_blocker(walker, next_tile)

/datum/z121_ai_fight/proc/brake_at_structure(obj/structure/blocker)
	stop_rest_sprint()
	if(!switch_to_walk())
		return FALSE
	structure_brakes++
	dummy_record?.event("建筑前停跑", blocker.building_label_display("name", initial(blocker.name)))
	return TRUE

// 普通接近和搜索可以把推门作为独立的一步。不能向原生 myPath 填假路径，
// 也不能让有撞门特质的角色借步行触发 force_open。
/datum/z121_ai_fight/proc/walkable_door(turf/tile)
	var/obj/structure/mineral_door/door = locate() in tile
	if(!door?.density || !door.anchored || door.locked || door.door_opened || door.brokenstate)
		return
	if(door.isSwitchingStates)
		return door
	if(fighter.handcuffed || fighter.confused || fighter.buckled || (!fighter.client && !length(fighter.myPath)) || HAS_TRAIT(fighter, TRAIT_BASHDOORS))
		return
	return door

// 仅对正交步开放。其他移动仍把关门视为阻挡，开门期间不会把门格当成落点。
/datum/z121_ai_fight/proc/handle_route_door(turf/origin, turf/next_tile)
	if(!next_tile || get_dist(origin, next_tile) != 1 || !(get_dir(origin, next_tile) in GLOB.cardinals))
		return FALSE
	var/obj/structure/mineral_door/door = walkable_door(next_tile)
	if(!door)
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN && !brake_at_structure(door))
		return TRUE
	if(!session_valid() || fighter.loc != origin || door.loc != next_tile || !origin.z121_fight_path_step(fighter, next_tile, null, plan_door = TRUE))
		return FALSE
	if(opening_door || door.isSwitchingStates || world.time < door.last_bump + 2 SECONDS)
		return TRUE
	move_one(next_tile, purpose = "步行推门", push_door = door)
	return TRUE

/datum/z121_ai_fight/proc/check_opening_door()
	if(!opening_door || moving)
		return
	var/obj/structure/mineral_door/door = opening_door.blocker.resolve()
	if(door?.isSwitchingStates)
		return
	if(door && door.loc == opening_door.tile && !door.density && door.door_opened)
		door_openings++
		dummy_record?.event("步行推门", "确认打开")
	else
		door_failures++
		dummy_record?.event("推门失败", "重新选路")
		if(opening_door.unchanged())
			block_structure_edge(opening_door)
	opening_door = null

/datum/z121_ai_fight/proc/obstacle_metrics()
	return list(
		"发现建筑" = recognized_obstacles.Copy(), "提前停跑" = structure_brakes, "改道" = structure_detours, "无路等待" = structure_waits,
		"撞停" = structure_bumps, "同向重复碰撞" = repeat_bumps, "起身后改变方向" = changed_after_rise,
		"步行推门" = door_attempts, "确认打开" = door_openings, "推门失败" = door_failures, "最近五次撞停" = last_collisions.Copy(),
	)

/datum/z121_ai_fight/proc/obstacle_recap_lines()
	var/list/lines = list()
	if(length(recognized_obstacles) || structure_brakes || structure_bumps || door_attempts)
		lines += "建筑避障　[format_recap_counts(recognized_obstacles)]。提前停跑 [structure_brakes] 次，改道 [structure_detours] 次，无路等待 [structure_waits] 次。步行推门 [door_attempts] 次，打开 [door_openings] 次，失败 [door_failures] 次。"
	if(structure_bumps)
		lines += "建筑撞停 [structure_bumps] 次，同向重复 [repeat_bumps] 次，起身后改变方向 [changed_after_rise] 次。最近五次记录如下。"
		for(var/list/sample as anything in last_collisions)
			var/recovery = isnull(sample["随后倒地秒"]) ? "" : "，[sample["随后倒地秒"]] 秒后倒地，起身后首步 [sample["起身后首步"] || "未记录"]"
			lines += "+[sample["秒"]]秒　[sample["目的"]]·[sample["移动"]]向[sample["方向"]]，撞到[html_encode(sample["建筑"])][recovery]"
	return lines
