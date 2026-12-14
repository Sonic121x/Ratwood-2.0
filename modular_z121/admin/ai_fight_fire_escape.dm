// 火幕预警没有统一的起火时刻。只把尚未点燃的预警格当作撤离途中的过渡格，
// 迷雾、移动刃圈等持续伤害区也只能作为过渡格，不能作为撤离终点。
// 已经身陷火中时才允许穿过连续的火格，且必须先找到一条通往安全格的完整路线。
/datum/z121_ai_fight/proc/fire_escape_step()
	var/turf/origin = get_turf(fighter)
	if(!origin || (!burning_tiles[origin] && !fire_warnings[origin] && !spell_fields[origin]))
		return null
	var/const/search_radius = 8
	var/const/node_limit = 512
	var/expanded = 0
	var/margin = world.tick_lag
	var/start_at = max(world.time, movement_ready_at())
	var/datum/PathNode/z121_evasion/start = new(origin, null, start_at, 0, 0)
	start.safe_until = start_at
	// 堆内按下一次可移动的时刻排序。每多踩一格实火就延后一层，
	// 同层还有干地出口时，不会为了更快贴回目标而选择另一条穿火路线。
	var/datum/path_minheap/frontier = new
	var/datum/path_minheap/deeper = new
	frontier.Insert(start)
	var/list/earliest = list()
	var/list/enemy_sight = is_searching() ? null : dview(combat_view(), enemy.loc)
	var/preferred_range = enemy_sight ? weapon_spacing() : 0
	var/turf/best_step
	var/best_arrival = INFINITY
	var/best_score = -INFINITY
	while(expanded < node_limit && (length(frontier.L) || length(deeper.L)))
		if(!length(frontier.L))
			if(best_step)
				break
			frontier = deeper
			deeper = new
		var/datum/PathNode/z121_evasion/current = frontier.Pop()
		if(current.g > best_arrival)
			break
		expanded++
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current.source, direction)
			if(!next || next == origin || get_dist(origin, next) > search_radius || other_unknown_warnings[next])
				continue
			var/burning = !!burning_tiles[next]
			if(burning && (!burning_tiles[current.source] || best_step))
				continue
			// 不以反复穿过同一格的方式拖到另一波结算。
			var/datum/PathNode/previous = current.prevNode
			while(previous && previous.source != next)
				previous = previous.prevNode
			if(previous)
				continue
			if(!evasion_passage(current.source, next, burning) || !safe_chase_surface(next))
				continue
			var/turf/first = current.first_step || next
			var/transit = burning || fire_warnings[next] || spell_fields[next]
			var/step_interval = evasion_step_interval(current.source, direction)
			var/arrive_at = current.g
			var/list/hits = warning_impacts[next]
			for(var/window in 1 to (length(hits) + 1))
				if(arrive_at > min(current.safe_until, best_arrival))
					break
				var/last_window = window > length(hits)
				if(last_window && !transit)
					var/score = footwork_score(next, current.source, enemy_sight, preferred_range) + spell_exit_bonus(first)
					if(first == last_footwork_origin)
						score--
					if(arrive_at < best_arrival || score > best_score)
						best_arrival = arrive_at
						best_score = score
						best_step = first
					break
				// 即使本格的火掩盖了最早预警，也要留够这一波之前再次起步的时间。
				var/ready_at = arrive_at + step_interval
				var/safe_until = last_window ? INFINITY : hits[window] - margin
				if(!last_window)
					arrive_at = max(arrive_at, hits[window] + margin)
				if(ready_at > safe_until || ready_at > best_arrival)
					continue
				var/list/windows = earliest[next]
				if(!windows)
					windows = new /list(length(hits) + 1)
					earliest[next] = windows
				if(transit && length(warning_impacts))
					// 火中不能停等。稍晚抵达同一过渡格的另一条路线，可能刚好避开下一格的冲击。
					var/list/departures = windows[window]
					if(!departures)
						departures = list()
						windows[window] = departures
					if(ready_at in departures)
						continue
					departures += ready_at
				else
					if(!isnull(windows[window]) && ready_at >= windows[window])
						continue
					windows[window] = ready_at
				var/datum/PathNode/z121_evasion/node = new(next, current, ready_at, 0, 0)
				node.first_step = first
				// 只在没有火的时序预警间隙允许等待。实火及待燃格一能移动就走。
				node.safe_until = transit ? ready_at : safe_until
				if(burning)
					deeper.Insert(node)
				else
					frontier.Insert(node)
	return best_step
