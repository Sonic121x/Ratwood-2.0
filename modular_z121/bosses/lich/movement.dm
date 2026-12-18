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
	var/list/failed_steps = list()
	var/last_blink_at
	var/blink_retry_at = 0
	var/list/melee_since = list()
	var/turf/blink_destination
	var/turf/blink_origin
	var/blink_due
	var/blink_restore_shot = FALSE
	var/obj/effect/z121_lich_warning/blink_mark

/datum/z121_lich_controller/proc/reset_movement()
	cancel_blink()
	last_blink_at = null
	blink_retry_at = 0
	melee_since.Cut()
	next_stride = 0
	stuck_since = null
	failed_steps.Cut()

// 火柱残留和普通火幕都使用 curtain_fire。只观察现存火格，不根据施法者或预警推算位置。
/datum/z121_lich_controller/proc/fire_at(turf/tile)
	for(var/obj/effect/curtain_fire/flame in tile)
		if(QDELETED(flame))
			continue
		if(tile == boss.loc || (flame.alpha && flame.invisibility <= boss.see_invisible && sight_clear(boss.loc, tile)))
			return TRUE
	return FALSE

/datum/z121_lich_controller/proc/can_stride()
	return !boss.anchored && !boss.buckled && (boss.mobility_flags & MOBILITY_MOVE)

/datum/z121_lich_controller/proc/pace_stride()
	next_stride = world.time + max(5, boss.move_to_delay - 2 * (phase - 1))

// 雕像等物体还会在离开地格时单向拦截。实际走不通的第一步暂时跳过，改走其他出口。
/datum/z121_lich_controller/proc/take_stride(turf/origin, turf/destination)
	if(!destination)
		return FALSE
	boss.Move(destination, get_dir(origin, destination))
	if(QDELETED(src) || !active())
		return FALSE
	if(boss.loc == origin)
		failed_steps[destination] = world.time + 3 SECONDS
		return FALSE
	failed_steps.Cut()
	return TRUE

/datum/z121_lich_controller/proc/escape_fire()
	if(!can_stride())
		return FALSE
	if(world.time < next_stride)
		return TRUE
	pace_stride()
	var/turf/origin = get_turf(boss)
	var/turf/destination = choose_stride(origin, null, TRUE, 4, null, TRUE)
	// 四邻都在燃烧时，优先闪现。冷却期间才沿最短逃生路线逐格移动，仍然承受沿路伤害。
	if(!destination || fire_at(destination))
		var/turf/goal = (focus || searching()) ? last_seen : null
		if(begin_blink(origin, goal, !focus, null, TRUE))
			return TRUE
	if(!destination)
		return FALSE
	if(take_stride(origin, destination))
		stuck_since = null
		return TRUE
	return QDELETED(src) || !active()

// 实扣的近战命中直接满足该玩家的贴身时间。离开视野后不保留上一次的请求。
/datum/z121_lich_controller/proc/note_melee_hit(mob/living/player)
	if(valid_player(player) && get_dist(boss, player) <= 2 && can_see_unit(player))
		melee_since[player] = world.time - 1 SECONDS

// 每拍只检查近身范围，不依赖每秒刷新的仇恨表，也不主动掷潜行侦测。
/datum/z121_lich_controller/proc/track_melee_pressure()
	var/list/current = list()
	var/pressured = FALSE
	for(var/mob/living/player in range(2, boss))
		if(!valid_player(player) || !can_see_unit(player))
			continue
		var/since = melee_since[player]
		current[player] = isnull(since) ? world.time : since
		if(world.time >= current[player] + 1 SECONDS)
			pressured = TRUE
	melee_since = current
	return pressured || length(current) >= 2

/datum/z121_lich_controller/proc/escape_melee()
	if(!blink_ready() || !length(melee_since))
		return FALSE
	var/list/threats = list()
	for(var/mob/living/player in (melee_since | visible_players))
		if(can_see_unit(player))
			threats += get_turf(player)
	if(!length(threats))
		return FALSE
	var/turf/goal = can_see_unit(focus) ? get_turf(focus) : threats[1]
	return begin_blink(boss.loc, goal, FALSE, threats, melee = TRUE)

// 先减少贴身人数，再拉开至四至七格。弹道和出口只用于同等安全的落点之间取舍。
/datum/z121_lich_controller/proc/melee_safety(turf/tile, list/threats)
	var/nearest = INFINITY
	var/nearby = 0
	for(var/turf/threat as anything in threats)
		var/distance = get_dist(tile, threat)
		nearest = min(nearest, distance)
		if(distance <= 2)
			nearby++
	return -100 * nearby - 4 * max(0, 4 - nearest, nearest - 7)

// 即使从未看见攻击者，也可在有限的搜索时间内探索附近盲区。
/datum/z121_lich_controller/proc/search_last_position()
	if(!searching() || world.time < next_stride)
		return
	search_visited |= boss.loc
	if(last_seen && (get_dist(boss, last_seen) <= 1 || !in_arena(last_seen)))
		last_seen = null
	maneuver(last_seen, TRUE)

// 正常走位后仍可起手施法。搜索时只用最后已知位置，不能因目标藏在墙后就跟着它转向。
/datum/z121_lich_controller/proc/maneuver(turf/goal, searching)
	if((goal && !in_arena(goal)) || world.time < next_stride || !can_stride())
		return searching
	var/turf/origin = get_turf(boss)
	var/distance = goal ? get_dist(origin, goal) : 0
	// 仇恨表每秒更新，走位前重新确认视野，以免引用已经离场或潜行的玩家坐标。
	var/list/threats = list()
	var/nearby = 0
	for(var/mob/living/player in visible_players)
		if(!can_see_unit(player))
			continue
		threats += get_turf(player)
		if(get_dist(origin, player) <= 2)
			nearby++
	var/blocked_shot = !searching && !bolt_clear(origin, goal)
	if(!searching && !nearby && distance >= 4 && distance <= 7 && !blocked_shot)
		stuck_since = null
		return FALSE

	pace_stride()
	var/stuck = !isnull(stuck_since) && world.time >= stuck_since + 3 SECONDS
	// 被包围时优先保命。仅为重新取得射线而闪现时，不能把冷却浪费在另一处死角。
	var/restore_shot = blocked_shot && !nearby && distance > 2
	if(stuck && blocked_shot && begin_blink(origin, goal, searching, threats, restore_shot = restore_shot))
		return TRUE

	// 相距五格时，绕过紧贴目标的五格宽力墙需要横移三格、前进五格。
	// 墙与目标同格时不存在通射角度，不为此扩大寻路范围。
	var/max_steps = (stuck || searching) ? 4 : 1
	if(blocked_shot && !(locate(/obj/structure/forcefield_weak) in goal))
		max_steps = 8
	var/turf/destination = choose_stride(origin, goal, searching, max_steps, threats)
	if(searching && goal && !destination)
		// 旧位置已无法接近，利用本轮剩余时间探索可见范围以外的拐角。
		last_seen = null
		goal = null
		destination = choose_stride(origin, goal, TRUE, 4, threats)
	var/moved = take_stride(origin, destination)
	// 踩入玩家布设的火幕后可能就在本次 Move 内死亡或失去行动能力。
	if(QDELETED(src) || !active())
		return TRUE
	if(moved)
		if(blocked_shot && !bolt_clear(get_turf(boss), goal))
			if(isnull(stuck_since))
				stuck_since = world.time
		else if(!stuck || searching || position_score(destination, goal, FALSE, threats) > position_score(origin, goal, FALSE, threats))
			// 绕路第一步可能暂时远离目标，此时下一步仍需向前搜索四格。
			stuck_since = null
		return searching
	if(isnull(stuck_since))
		stuck_since = world.time
	if(stuck)
		if(begin_blink(origin, goal, searching, threats, restore_shot = restore_shot))
			return TRUE
	return searching

// 取有限步数内最优落点的第一步，不从 SSfastprocess 调用可能休眠的全图寻路。
/datum/z121_lich_controller/proc/choose_stride(turf/origin, turf/goal, searching, max_steps, list/threats, escaping = FALSE)
	var/list/queue = list(origin)
	var/list/depth = list()
	var/list/first_step = list()
	depth[origin] = 0
	var/turf/chosen
	var/best = escaping ? 0 : position_score(origin, goal, searching, threats)
	var/index = 1
	while(index <= length(queue))
		var/turf/current = queue[index++]
		if(depth[current] >= max_steps)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(current, direction)
			if(!tile || !isnull(depth[tile]) || (current == origin && world.time < failed_steps[tile]))
				continue
			if(!vacant(tile) || !tile.can_traverse_safely(boss) || !current.reachableTurftest(boss, tile))
				continue
			var/burning = fire_at(tile)
			if(burning && !escaping)
				continue
			queue += tile
			depth[tile] = depth[current] + 1
			first_step[tile] = current == origin ? tile : first_step[current]
			if(escaping)
				if(!burning)
					return first_step[tile]
				continue
			var/score = position_score(tile, goal, searching, threats) - 0.05 * depth[tile]
			if(score > best)
				chosen = first_step[tile]
				best = score
	return chosen

/datum/z121_lich_controller/proc/position_score(turf/tile, turf/goal, searching, list/threats)
	if(searching && !goal)
		// 优先探索能揭开新视野的拐角，空旷地带也避免在相邻两格反复折返。
		var/revealed = (tile in search_visited) ? -5 : 0
		for(var/direction in GLOB.cardinals)
			var/turf/edge = get_step(tile, direction)
			if(open_tile(edge, path_sight) && !sight_clear(boss.loc, edge))
				revealed++
		return revealed
	var/distance = get_dist(tile, goal)
	var/axis_distance = abs(tile.x - goal.x) + abs(tile.y - goal.y)
	if(searching)
		return -axis_distance
	// 斜向接近时，走一步可能仍在同一格距上，用两轴距离打破平局。
	var/score = -8 * abs(distance - 5) + 0.25 * (distance < 4 ? axis_distance : -axis_distance)
	if(bolt_clear(tile, goal, tile))
		score += 36
	for(var/turf/threat as anything in threats)
		score -= 15 * max(0, 3 - get_dist(tile, threat))
	return score

/datum/z121_lich_controller/proc/blink_allowed(turf/origin, turf/tile)
	if(!vacant(tile) || !tile.can_traverse_safely(boss) || (locate(/obj/effect/curtain_fire) in tile))
		return FALSE
	var/distance = get_dist(origin, tile)
	return distance >= 3 && distance <= 6 && clear_path(origin, tile)

/datum/z121_lich_controller/proc/blink_ready()
	// 换阶段后按当前阶段重算上次成功闪现的冷却，依次为 8、7、6、5 秒。
	return world.time >= blink_retry_at && (isnull(last_blink_at) || world.time >= last_blink_at + (9 - phase) SECONDS)

/datum/z121_lich_controller/proc/can_blink()
	if(boss.swinging || echo_swap_due || casting_auxiliary() || (pending && !pending.allows_blink()))
		return FALSE
	return can_stride() && !arena.noteleport && !boss.has_buckled_mobs() && !HAS_TRAIT(boss, TRAIT_NO_TELEPORT)

/datum/z121_lich_controller/proc/begin_blink(turf/origin, turf/goal, searching, list/threats, escaping = FALSE, restore_shot = FALSE, melee = FALSE)
	if(blink_destination || !blink_ready() || !can_blink() || !fits_before_judgment(1 SECONDS) || (pending && !melee))
		return FALSE
	var/start_safety = melee ? melee_safety(origin, threats) : 0
	var/best = (melee || escaping || restore_shot) ? -INFINITY : position_score(origin, goal, searching, threats)
	var/turf/chosen
	for(var/turf/open/tile in range(6, origin))
		if(!blink_allowed(origin, tile))
			continue
		if(restore_shot && !bolt_clear(tile, goal, tile))
			continue
		var/score
		if(melee)
			score = melee_safety(tile, threats)
			if(score <= start_safety)
				continue
			if(bolt_clear(tile, goal, tile))
				score++
		else
			score = position_score(tile, goal, searching, threats)
		if(score + 0.8 <= best)
			continue
		var/exits = 0
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(tile, direction)
			if(vacant(neighbor) && !fire_at(neighbor))
				exits++
		if(!exits)
			continue
		score += exits * 0.2
		if(score > best)
			chosen = tile
			best = score
	if(!chosen)
		blink_retry_at = world.time + 1 SECONDS
		return FALSE
	blink_origin = origin
	blink_destination = chosen
	blink_due = world.time + 0.6 SECONDS
	addtimer(CALLBACK(src, PROC_REF(wake_blink), blink_due), 0.6 SECONDS, TIMER_DELETE_ME)
	blink_restore_shot = restore_shot
	blink_mark = new(chosen)
	blink_mark.name = "大巫妖的闪现落点"
	blink_mark.color = GLOW_COLOR_ZIZO
	boss.visible_message(span_warning("大巫妖的身影逐渐淡去，紫色的雾气在远处凝聚！"))
	return TRUE

/datum/z121_lich_controller/proc/wake_blink(expected_due)
	if(blink_destination && expected_due == blink_due && world.time >= blink_due)
		process()

/datum/z121_lich_controller/proc/advance_blink()
	if(!active() || boss.loc != blink_origin || !can_blink())
		cancel_blink()
		return
	if(world.time < blink_due)
		return
	var/turf/origin = blink_origin
	var/turf/destination = blink_destination
	var/restore_shot = blink_restore_shot
	cancel_blink()
	// 玩家可以抢占预警格阻止闪现，不能在结算时改换一个未经预告的落点。
	if(!blink_allowed(origin, destination))
		return
	if(restore_shot && (!can_see_unit(focus) || bolt_clear(origin, focus.loc) || !bolt_clear(destination, focus.loc, destination)))
		return
	if(!do_teleport(boss, destination, channel = TELEPORT_CHANNEL_MAGIC) || QDELETED(src) || !active() || boss.loc != destination)
		return
	if(pending?.allows_blink() && pending.caster_tile == origin)
		pending.caster_tile = destination
	track_effect(new /obj/effect/temp_visual/small_smoke/halfsecond(origin))
	track_effect(new /obj/effect/temp_visual/small_smoke/halfsecond(destination))
	playsound(destination, 'sound/magic/blink.ogg', 65, TRUE)
	last_blink_at = world.time
	blink_retry_at = 0
	melee_since.Cut()
	stuck_since = null
	failed_steps.Cut()
	var/blink_recovery = world.time + 0.4 SECONDS
	recover_until = max(recover_until, blink_recovery)
	auxiliary_pause_until = max(auxiliary_pause_until, blink_recovery)

/datum/z121_lich_controller/proc/cancel_blink()
	if(blink_destination)
		blink_retry_at = world.time + 1 SECONDS
	QDEL_NULL(blink_mark)
	blink_destination = null
	blink_origin = null
	blink_due = null
	blink_restore_shot = FALSE
