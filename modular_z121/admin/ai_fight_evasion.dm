// null 表示非预警；0 表示只影响标记本格。旧陨星只标记中心，但原生冲击半径为三格。
/obj/effect/temp_visual
	var/z121_warning_radius
	/// 绝对命中时间，只由与实际结算共用延迟的预警填写。
	var/z121_impact_at

/obj/effect/temp_visual/telegraph
	z121_warning_radius = 0

// 这两种预警的创建者把同一段延迟传给地面标记和实际命中定时器。
/obj/effect/temp_visual/telegraph/wither_line/Initialize(mapload, custom_duration)
	. = ..()
	if(custom_duration > 0)
		z121_impact_at = world.time + custom_duration

/obj/effect/temp_visual/telegraph/thunderstrike/Initialize(mapload, custom_duration)
	. = ..()
	if(custom_duration > 0)
		z121_impact_at = world.time + custom_duration

/obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst
	z121_warning_radius = null

/obj/effect/temp_visual/grasp_telegraph
	z121_warning_radius = 0

/obj/effect/temp_visual/grasp_telegraph/long
	z121_warning_radius = null

/obj/effect/temp_visual/slick_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/lava_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/marker
	z121_warning_radius = 0

/obj/effect/temp_visual/target
	z121_warning_radius = 3

/obj/effect/temp_visual/target/ComponentInitialize()
	. = ..()
	z121_impact_at = world.time + duration // fall() 在这段时间后结算三格范围伤害。

/obj/effect/temp_visual/proc/z121_get_warning_radius(mob/living/viewer)
	return z121_warning_radius

// 战技的前摇和命中共用特效类型，有的连图标也相同。只在原生绘制前摇的入口标记来源；
// 多段招式每一波分别进入此处，沿用该波实际生成的地格与持续时间。
/datum/special_intent/_draw(list/turfs, newdelay)
	for(var/turf/tile in turfs)
		var/obj/effect/temp_visual/special_intent/warning = new(tile, delay)
		warning.icon = _icon
		warning.icon_state = pre_icon_state
		warning.z121_special_ref = WEAKREF(src)
		// newdelay 是本波绘制前已经等过的时间。画出后 _delay 才启动命中定时器。
		if(!use_doafter || is_doing)
			warning.z121_impact_at = world.time + delay

/obj/effect/temp_visual/special_intent
	var/datum/weakref/z121_special_ref

/obj/effect/temp_visual/special_intent/z121_get_warning_radius(mob/living/viewer)
	var/datum/special_intent/special = z121_special_ref?.resolve()
	if(special && !special.cancelled && special.howner != viewer)
		return 0
	return null

// 陨石与火球在地面标记消失后仍会下落；飞行阶段沿用此次施法的实际溅射范围。
/obj/effect/temp_visual/falling_boulder/ComponentInitialize()
	. = ..()
	z121_impact_at = world.time + duration // Initialize 用 duration 安排 do_impact。

/obj/effect/temp_visual/falling_boulder/z121_get_warning_radius(mob/living/viewer)
	var/datum/action/cooldown/spell/source_spell = on_impact?.object
	if(istype(source_spell, /datum/action/cooldown/spell/grenzel_meteor))
		var/datum/action/cooldown/spell/grenzel_meteor/meteor = source_spell
		return meteor.blast_radius
	if(istype(source_spell, /datum/action/cooldown/spell/fire_strike))
		var/datum/action/cooldown/spell/fire_strike/fireball = source_spell
		return fireball.blast_radius
	return 1

/datum/z121_ai_fight
	/// 值为该格所有可见预警中最早的命中时刻；-1 表示至少一道预警时间未知。
	var/list/warned_turfs = list()
	var/evading = FALSE
	var/moving = FALSE

/datum/z121_ai_fight/proc/refresh_warnings()
	warned_turfs.Cut()
	if(is_blind(fighter))
		return
	for(var/obj/effect/temp_visual/warning in view(player.view, fighter))
		var/radius = warning.z121_get_warning_radius(fighter)
		if(isnull(radius) || QDELETED(warning) || !isturf(warning.loc))
			continue
		var/turf/center = warning.loc
		if(warning.invisibility > fighter.see_invisible || !z121_in_view_cone(fighter, warning))
			continue
		if(!warning.alpha)
			var/obj/effect/temp_visual/telegraph/fading = warning
			if(!istype(fading) || !initial(fading.alpha))
				continue
			// 动能爆发自行播放淡入动画，未使用通用预警的 fade_in 开关。
			if(!fading.fade_in && !istype(fading, /obj/effect/temp_visual/telegraph/kinesis))
				continue
		if(warning.plane != ABOVE_LIGHTING_PLANE && fighter.lighting_alpha && get_dist(fighter, center) > fighter.see_in_dark && center.get_lumcount() <= 0)
			continue
		var/deadline = warning.z121_impact_at || -1
		if(radius)
			for(var/turf/tile in RANGE_TURFS(radius, center))
				warned_turfs[tile] = min(warned_turfs[tile] || deadline, deadline)
		else
			warned_turfs[center] = min(warned_turfs[center] || deadline, deadline)

// A* 搜索和实际落脚共用判定；已处于预警区时则由撤离逻辑单独控制。
/turf/proc/z121_fight_path_step(mob/living/carbon/human/mover, turf/destination, id, crossing_warning = FALSE)
	var/datum/z121_ai_fight/session = mover.client?.z121_fight
	if(!session || !destination || destination.z != z || (!crossing_warning && session.warned_turfs[destination]))
		return FALSE
	var/obj/structure/stairs/stairs = locate() in src
	if(stairs && stairs.get_transit_destination(get_dir(src, destination)) != destination)
		return FALSE
	if(destination.x != x && destination.y != y)
		// 原生斜移可能只迈出一个正交子步，因此两侧都不能是预警格。
		if(session.warned_turfs[locate(destination.x, y, z)] || session.warned_turfs[locate(x, destination.y, z)])
			return FALSE
	return reachableTurftest(mover, destination, id)

/datum/z121_ai_fight/proc/evade_warning()
	if(!validate())
		return
	if(warned_turfs[fighter.loc])
		var/turf/step
		if((fighter.mobility_flags & MOBILITY_MOVE) && !fighter.incapacitated() && !fighter.restrained())
			step = escape_step()
		if(step && move_one(step))
			blocked_since = null
		else if(QDELETED(src))
			return
		else if(isnull(blocked_since))
			blocked_since = world.time
		else if(world.time >= blocked_since + 3 SECONDS)
			finish("已连续三秒无法离开预警区。")
			return
	evading = FALSE

// 每次评估都在同一批可走的地格中比较。死角、失去视线的格子只作为后备。
/datum/z121_ai_fight/proc/footwork_score(turf/tile, turf/entered_from, list/enemy_sight, preferred_range)
	var/exits = 0
	for(var/direction in GLOB.cardinals)
		var/turf/onward = get_step(tile, direction)
		if(onward && onward != entered_from && onward != enemy.loc && tile.z121_fight_path_step(fighter, onward, null))
			exits++
	var/distance = get_dist(tile, enemy)
	var/turf/target = enemy.loc
	var/in_sight = (tile in enemy_sight) && (!fighter.lighting_alpha || distance <= fighter.see_in_dark || target.get_lumcount() > 0)
	// 先保证仍有下一步，再保留视线；其余条件相同时选能发挥武器距离的落点。
	return (exits ? 64 : 0) + (in_sight ? 32 : 0) - 4 * min(7, abs(distance - preferred_range)) + min(exits, 3)

/datum/z121_ai_fight/proc/weapon_spacing()
	var/datum/intent/intent = fighter.a_intent
	var/reach = max(1, intent?.reach)
	if(intent?.effective_range && (enemy.mobility_flags & MOBILITY_STAND))
		return clamp(intent.effective_range, 1, reach)
	return reach

/datum/z121_ai_fight/proc/spacing_step(limit)
	var/turf/origin = fighter.loc
	var/distance = get_dist(origin, enemy)
	var/list/enemy_sight = dview(player.view, enemy.loc)
	var/best_score = telegraph_path_blocked(origin, enemy.loc) ? -INFINITY : footwork_score(origin, null, enemy_sight, limit)
	var/turf/best_step
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!can_step(step) || step == enemy.loc || telegraph_path_blocked(step, enemy.loc))
			continue
		var/separation = get_dist(step, enemy)
		if(separation > limit || separation < distance)
			continue
		var/score = footwork_score(step, origin, enemy_sight, limit)
		if(score > best_score)
			best_score = score
			best_step = step
	return best_step

/datum/PathNode/z121_evasion
	var/turf/first_step
	var/time_to_spare = INFINITY

// 一条路线只要能在每个中转格命中前离开，就优先于任何必须硬吃预警的路线。
/datum/z121_ai_fight/proc/escape_step()
	var/turf/origin = get_turf(fighter)
	var/const/search_radius = 8
	var/exposure_cost = (2 * search_radius + 1) ** 2 // 大于搜索范围内任意简单路径的步数。
	var/start_at = max(world.time, player.move_delay)
	var/move_delay = fighter.cached_multiplicative_slowdown
	if(fighter.fixedeye || fighter.tempfixeye)
		move_delay += 2 // 固定朝向侧移、后撤有额外延迟，按较慢方向预留。
	var/process_interval = max(world.tick_lag, SSfastprocess.wait)
	var/step_interval = max(process_interval, CEILING(move_delay, process_interval))
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/z121_evasion/start = new(origin, null, 0, 0, 0)
	var/list/reached = list()
	reached[origin] = start
	frontier.Insert(start)
	var/list/enemy_sight = dview(player.view, enemy.loc)
	var/preferred_range = weapon_spacing()
	var/best_cost = INFINITY
	var/best_time_to_spare = -INFINITY
	var/best_score = -INFINITY
	var/turf/best_step
	var/later_than = max(warned_turfs[origin], start_at + step_interval)
	var/turf/later_step
	while(length(frontier.L))
		var/datum/PathNode/z121_evasion/current = frontier.Pop()
		if(current.g >= best_cost)
			break
		var/steps = current.nodes_traversed + 1
		var/leave_at = start_at + steps * step_interval
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current.source, direction)
			if(!next || next == origin || next == enemy.loc || get_dist(origin, next) > search_radius || !current.source.z121_fight_path_step(fighter, next, null, TRUE))
				continue
			var/turf/first = current.first_step || next
			var/cost = current.g + 1
			var/time_to_spare = current.time_to_spare
			var/deadline = warned_turfs[next]
			if(!deadline)
				if(cost > best_cost || (cost == best_cost && time_to_spare < best_time_to_spare))
					continue
				var/score = footwork_score(next, current.source, enemy_sight, preferred_range)
				if(cost < best_cost || time_to_spare > best_time_to_spare || score > best_score)
					best_step = first
					best_cost = cost
					best_time_to_spare = time_to_spare
					best_score = score
				continue
			if(current == start && deadline > later_than)
				later_than = deadline
				later_step = next
			time_to_spare = min(time_to_spare, deadline < 0 ? -INFINITY : deadline - leave_at)
			if(deadline <= leave_at)
				cost += exposure_cost
			if(cost >= best_cost)
				continue
			var/datum/PathNode/z121_evasion/known = reached[next]
			if(known)
				if(cost > known.g || (cost == known.g && time_to_spare <= known.time_to_spare))
					continue
				known.setp(null, cost, 0, steps)
				frontier.ReSort(known)
			else
				known = new(next, null, cost, 0, steps)
				reached[next] = known
				frontier.Insert(known)
			known.first_step = first
			known.time_to_spare = time_to_spare
	// 范围内完全没有无预警落点时，只往确实能多争取时间的相邻格走。
	return best_step || later_step

// 原生 attempt_dodge 允许后方与两侧三个正交方向。保留默认落点作为同分首选。
/datum/z121_ai_fight/proc/dodge_step(turf/native_step)
	var/turf/origin = fighter.loc
	var/toward = get_dir(origin, enemy)
	toward &= (abs(origin.x - enemy.x) < abs(origin.y - enemy.y)) ? (NORTH|SOUTH) : (EAST|WEST)
	var/native_dir = get_dir(origin, native_step)
	if(native_dir == toward || !(native_dir in GLOB.cardinals))
		return native_step
	var/list/enemy_sight = dview(player.view, enemy.loc)
	var/preferred_range = weapon_spacing()
	var/turf/best = native_step
	var/best_score = footwork_score(best, origin, enemy_sight, preferred_range)
	for(var/direction in GLOB.cardinals)
		if(direction == toward)
			continue
		var/turf/candidate = get_step(origin, direction)
		if(candidate == best || !fighter.check_dodge_turf(candidate))
			continue
		var/score = footwork_score(candidate, origin, enemy_sight, preferred_range)
		if(score > best_score)
			best_score = score
			best = candidate
	return best

/mob/living/carbon/human/check_dodge_turf(turf/destination)
	if(!..())
		return FALSE
	var/datum/z121_ai_fight/session = client?.z121_fight
	return !session || session.can_step(destination)
