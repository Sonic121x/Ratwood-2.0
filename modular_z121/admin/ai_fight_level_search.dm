// 搜索只在已经看见的入口之间选择。新楼层上搜索期间先记候选，搜完一轮才推断下一层。
/datum/z121_ai_fight/proc/remember_level_choices()
	var/list/visible = turn_view()
	for(var/obj/structure/structure in visible)
		if(!istype(structure, /obj/structure/stairs) && !istype(structure, /obj/structure/ladder))
			continue
		if(!isturf(structure.loc) || structure.z != search_anchor.z || get_dist(structure, search_anchor) > 4)
			continue
		if(!structure.alpha || structure.invisibility > fighter.see_invisible || !chase_tile_visible(structure.loc, visible))
			continue
		var/datum/weakref/key = WEAKREF(structure)
		if(level_excluded[key] || level_candidates[key])
			continue
		var/list/options = list()
		for(var/going_up in list(TRUE, FALSE))
			if(!isnull(level_confirmed_up) && going_up != level_confirmed_up)
				continue
			var/obj/structure/other = entrance_partner(structure, going_up)
			if(other)
				options += new /datum/z121_level_route(structure, other, going_up, "推断")
		if(length(options))
			level_candidates[key] = options

/datum/z121_ai_fight/proc/choose_level_route(datum/z121_level_route/avoid)
	var/datum/z121_level_route/best
	var/best_score = -INFINITY
	var/ambiguous = FALSE
	for(var/datum/weakref/key as anything in level_candidates)
		if(level_excluded[key] || key == avoid?.entrance)
			continue
		var/obj/structure/entrance = key.resolve()
		if(!entrance)
			continue
		var/list/options = level_candidates[key]
		// 双向通道的另一端即使有已知危险，也不是目标选择另一方向的证据。
		if(length(options) > 1 && isnull(level_witnessed_up) && isnull(level_confirmed_up))
			if(!istype(entrance, /obj/structure/stairs) || !(search_heading & (entrance.dir | REVERSE_DIR(entrance.dir))))
				continue
		for(var/datum/z121_level_route/route as anything in options)
			if((avoid && avoid.going_up != route.going_up) || (!isnull(level_witnessed_up) && route.going_up != level_witnessed_up))
				continue
			var/turf/tile = route.entry
			if(entrance.loc != tile || tile.z != fighter.z || !route.partner.resolve() || entrance_partner(entrance, route.going_up) != route.partner.resolve())
				continue
			var/distance = get_dist(search_anchor, tile)
			var/bearing = get_dir(search_anchor, tile)
			// 单凭视野中有梯子并不能推断对方换层。离开目击格还须有脚步或已确认的上下行方向。
			if(isnull(level_confirmed_up) && isnull(level_witnessed_up) && distance && !(bearing & search_heading))
				continue
			var/score = distance ? 12 - 2 * distance : 30
			if(search_heading && bearing == search_heading)
				score += 5
			if(istype(entrance, /obj/structure/stairs))
				var/direction = route.going_up ? entrance.dir : REVERSE_DIR(entrance.dir)
				if(direction & search_heading)
					score += 6
				else if(turn(direction, 180) & search_heading)
					score -= 6
			else
				score -= 3
			score -= abs(fighter.x - tile.x) + abs(fighter.y - tile.y)
			var/danger = level_entry_danger(route)
			if(danger)
				if(avoid)
					continue
				score -= 50
			if(score > best_score)
				best = route
				best_score = score
				ambiguous = FALSE
			else if(score == best_score && best && route.going_up != best.going_up)
				ambiguous = TRUE
	return ambiguous ? null : best

/datum/z121_ai_fight/proc/defer_level_route(datum/z121_level_route/route, reason)
	if(level_route != route)
		return
	level_recap_pause(route, reason)
	search_path = null
	if(reason == "目标已重新出现")
		schedule_extra_turn(urgent = TRUE)
		return
	route.retry_at = world.time + 1 SECONDS
	if(isnull(route.blocked_at))
		route.blocked_at = world.time
	if(reason == "耐力不足" || reason == "移动冷却")
		route.retry_at = world.time + SSfastprocess.wait
		return
	if(route.source_kind != "返回")
		var/invalid = reason == "入口已失效"
		if(invalid || world.time - route.blocked_at >= 1 SECONDS)
			remember_level_choices()
			var/datum/z121_level_route/alternative = choose_level_route(route)
			if(alternative || invalid)
				level_excluded[route.entrance] = TRUE
				level_recap_finish(route, reason)
				level_route = null
				if(alternative)
					select_level_route(alternative)
				return
	keep_watch()

/datum/z121_ai_fight/proc/approach_level_route(datum/z121_level_route/route, reserve)
	if(world.time < route.retry_at)
		return
	if(!can_walk_for_combat() || fighter.buckled || fighter.has_buckled_mobs() || fighter.confused || fighter.restrained() || fighter.pulling || fighter.pulledby)
		defer_level_route(route, "行动受限")
		return
	if(world.time < max(special_recovery_until, movement_ready_at()) || evading || moving || warned_turfs[fighter.loc])
		return
	if(should_conserve_stamina(reserve) && !switch_to_walk())
		return
	var/obj/structure/entrance = route.entrance.resolve()
	if(!entrance || entrance.loc != route.entry || !route.partner.resolve() || entrance_partner(entrance, route.going_up) != route.partner.resolve())
		defer_level_route(route, "入口已失效")
		return
	var/turf/origin = fighter.loc
	if(origin != route.entry && search_turn(route.entry))
		return
	if(level_route != route || level_landing_timer || !session_valid() || can_observe_enemy())
		return
	var/reason = level_entry_danger(route)
	if(reason)
		defer_level_route(route, reason)
		return
	var/near = get_dist(origin, route.entry) <= 1
	if(near && !isnull(route.observe_until))
		if(!route.observe_until)
			route.observe_until = world.time + 1 SECONDS
			level_recap_watch()
		if(world.time < route.observe_until)
			return
	var/ladder = istype(entrance, /obj/structure/ladder)
	if(origin == route.entry || (ladder && near && fighter.Adjacent(entrance) && fighter.CanReach(entrance)))
		if(recovering_stamina)
			defer_level_route(route, "耐力不足")
			return
		if(!sees(entrance))
			defer_level_route(route, "入口不可见")
			return
		attempt_level_travel(route)
		return

	// 沿用失联时的可见地格寻路。实际迈步前仍走完整的火焰、护栏与预警检查。
	var/list/visible = turn_view()
	if(!length(search_path) || get_dist(origin, search_path[1]) != 1 || !search_passage(origin, search_path[1], visible))
		if(TICK_CHECK)
			return
		search_path = find_search_path(visible, route.entry, ladder)
		if(!length(search_path))
			defer_level_route(route, "入口堵塞")
			return
	var/turf/next = search_path[1]
	if(search_turn(next) || level_route != route || !session_valid() || fighter.loc != origin || can_observe_enemy() || evading || moving || warned_turfs[origin])
		return
	if(handle_route_door(origin, next))
		return
	if(!move_one(next))
		if(!QDELETED(src) && !level_landing_timer)
			defer_level_route(route, "入口堵塞")
		return
	if(QDELETED(src) || level_landing_timer || fighter.loc != next)
		return
	leave_watch()
	resume_approach()
	route.blocked_at = null
	recap_search_steps++
	search_path?.Cut(1, 2)
	if(!search_started)
		search_started = TRUE
		recap_searches++
	if(can_observe_enemy())
		schedule_extra_turn(urgent = TRUE)

// 返回 TRUE 表示本轮已用于跟进、等待通道或返程。FALSE 交还原同层搜索。
/datum/z121_ai_fight/proc/track_level_step(reserve)
	if(level_sight_timer || level_in_flight || level_landing_timer)
		return TRUE
	var/done = length(search_points) >= 3 || (search_until && world.time >= search_until)
	if(level_watch_only)
		if(search_until && !done)
			return FALSE
		keep_watch()
		return TRUE
	if(!level_route && level_return)
		if(!done)
			return FALSE
		level_recap_lost_trail()
		select_level_route(level_return)
		level_return = null
	if(!level_route)
		if((!isnull(watch_at) && world.time < next_look_at) || TICK_CHECK)
			return FALSE
		remember_level_choices()
		if(!isnull(level_confirmed_up) && !done)
			return FALSE
		var/datum/z121_level_route/route = choose_level_route()
		if(!route)
			return FALSE
		select_level_route(route)
	approach_level_route(level_route, reserve)
	return TRUE
