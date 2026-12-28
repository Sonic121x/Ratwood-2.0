// 火幕预警没有统一的起火时刻。只把尚未点燃的预警格当作撤离途中的过渡格，
// 迷雾、移动刃圈等持续伤害区也只能作为过渡格，不能作为撤离终点。
// 已经身陷火中时才允许穿过连续的火格，且必须先找到一条通往安全格的完整路线。
/datum/z121_ai_fight/proc/timed_escape_step(full = FALSE)
	var/turf/origin = get_turf(fighter)
	if(!origin)
		return null
	var/urgent = burning_tiles[origin] || fire_warnings[origin] || spell_fields[origin]
	if(!full && !urgent)
		return null
	var/const/search_radius = 8
	var/const/node_limit = 512
	var/expanded = 0
	var/margin = world.tick_lag
	var/start_at = max(world.time, movement_ready_at())
	var/datum/PathNode/z121_evasion/start = new(origin, null, start_at, 0, 0)
	start.safe_until = start_at
	var/list/visible = full ? turn_view() : null
	var/locks = full && length(visible_spell_locks)
	var/locks_only = locks && only_tracking_spells()
	if(full && !urgent && !locks && warned_turfs[origin] > start_at)
		start.safe_until = warned_turfs[origin] - margin
	// 堆内按下一次可移动的时刻排序。每多踩一格实火就延后一层，
	// 同层还有干地出口时，不会为了更快贴回目标而选择另一条穿火路线。
	var/datum/path_minheap/frontier = new
	var/datum/path_minheap/deeper = new
	frontier.Insert(start)
	var/list/earliest = list()
	var/target_seen = !is_searching() && (!full || can_observe_enemy(visible))
	var/list/others = list()
	if(full && has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.seen_now && group_can_see(entry.body?.resolve(), visible))
				others += entry
	var/list/enemy_sight = target_seen ? dview(combat_view(), enemy.loc) : null
	var/preferred_range = enemy_sight ? weapon_spacing() : 0
	var/reach = full && target_seen ? max(1, visible_enemy_reach()) : 0
	if(length(others) || (reach && (enemy_attack_pending() || get_dist(origin, enemy) <= reach)))
		start.safe_until = start_at
	var/turf/best_step
	var/best_arrival = INFINITY
	var/cutoff = INFINITY
	var/best_score = -INFINITY
	var/best_risk = INFINITY
	var/best_missed = INFINITY
	var/best_margin = -INFINITY
	var/turf/cover
	var/datum/z121_spell_sighting/covered
	var/depth
	var/turf/fallback
	var/fallback_margin = margin
	var/fallback_risk = INFINITY
	while(length(frontier.L) || length(deeper.L))
		if(!length(frontier.L))
			if(best_step)
				break
			frontier = deeper
			deeper = new
		var/datum/PathNode/z121_evasion/current = frontier.Pop()
		if(current.g > cutoff)
			break
		if(full && !retreat_search_available(TRUE))
			escape_budget_limited = TRUE
			break
		if(!full && expanded >= node_limit)
			break
		expanded++
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current.source, direction)
			if(!next || next == origin || other_unknown_warnings[next])
				continue
			if(full)
				if(!chase_tile_visible(next, visible) && !(current == start && uses_pawn_vision() && pawn_memory_edge(origin, next)))
					continue
			else if(get_dist(origin, next) > search_radius)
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
			if(!evasion_passage(current.source, next, burning, target_seen) || !safe_chase_surface(next))
				continue
			if(full && current == start && player && fighter.confused && length(burning_tiles) && confused_fire_risk(origin, next))
				continue
			var/transit = burning || fire_warnings[next] || spell_fields[next]
			var/step_interval = evasion_step_interval(current.source, direction)
			var/arrive_at = current.g
			var/list/hits = warning_impacts[next]
			var/risk = current.route_exposure
			if(full)
				var/exposure = phalanx_front[next] || 0
				if(target_seen && get_dist(next, enemy) <= reach && enemy_lane_to(next))
					exposure += 12
					if(committed_threat() || primary_foe?.live_swing())
						exposure += 45
				// 副敌即使单独覆盖正面格也会造成威胁，回看时不借主敌的视野读取其他人。
				for(var/datum/z121_fight_foe/entry as anything in others)
					if(entry.covers(src, next))
						exposure += 12
					if(entry.covers(src, next, TRUE))
						exposure += 45 * escape_strike_severity(entry.live_swing())
				if(enters_charge_lane(current.source, next, visible))
					exposure += 64
				risk = max(risk, exposure)
			// 锁定跟随本人，不能用脚下这一格的倒计时推断另一格就安全。
			// 逐个检查此步到下一次可动之前的结算，已经在途中错过的锁定不能由终点补救。
			var/missed = current.missed_locks
			var/list/early_hits = current.early_soul_hits
			var/uncovered = missed
			var/can_improve = FALSE
			var/datum/z121_spell_sighting/stopped
			if(locks)
				for(var/datum/z121_spell_sighting/event as anything in visible_spell_locks)
					var/due = visible_spell_locks[event]
					var/freeze = event.wave.z121_cover_rule == "freeze"
					if(current != start && (due < arrive_at || (early_hits && (event in early_hits))))
						continue
					// 停滞命中同拍仍留在掩体内。上一格已经计入的失误不能重复扣分。
					if(current != start && due == arrive_at && (!freeze || !cover_stops_spell(event, current.source, visible)))
						continue
					var/keep_cover = freeze && due == arrive_at && (current != start || !(event in spell_threats))
					if((due > arrive_at || keep_cover) && cover_stops_spell(event, next, visible))
						if(!stopped && (event in spell_threats))
							stopped = event
						continue
					uncovered++
					if(due <= arrive_at + step_interval)
						missed++
					else if(event.wave.z121_cover_rule == "soul" && event.z121_flight_from && world.time + soul_arrival_delay(event.z121_flight_from, next) <= arrive_at + step_interval)
						// 迎着光球走会提前相撞。只标记本条路径，后续格不能重复计入或靠远处掩体挽回。
						early_hits = early_hits ? early_hits + event : list(event)
						missed++
					else
						can_improve = TRUE
			if(full && current == start && !locks && !transit && length(hits) && hits[1] > warned_turfs[origin])
				var/gain = hits[1] - (start_at + step_interval)
				if(gain > margin && (risk < fallback_risk || (risk == fallback_risk && gain > fallback_margin)))
					fallback_margin = gain
					fallback_risk = risk
					fallback = next
			for(var/window in 1 to (length(hits) + 1))
				if(arrive_at > min(current.safe_until, cutoff))
					break
				var/turf/first = current.first_step || (arrive_at > start_at ? origin : next)
				var/last_window = window > length(hits)
				var/spare = full ? min(current.time_to_spare, current.safe_until - arrive_at) : 0
				if(last_window && !transit)
					// 只有锁定时，至少解除一重才值得移动。混合威胁仍可先离开实火和地面打击。
					if((!locks_only || uncovered < length(spell_threats)) && uncovered <= best_missed)
						if(full && !stopped)
							for(var/datum/z121_spell_sighting/event as anything in spell_threats)
								if(event.impact_here > arrive_at && !visible_spell_locks[event] && cover_stops_spell(event, next, visible))
									stopped = event
									break
						var/score = footwork_score(next, current.source, enemy_sight, preferred_range, visible) + spell_exit_bonus(first)
						if(first == last_footwork_origin)
							score--
						if(stopped)
							score += 128
						// 先比剩余锁定和途中最大暴露。只有同级风险才比较到达时间、余量与站位。
						var/improved = uncovered < best_missed || risk < best_risk
						if(!improved && risk == best_risk)
							improved = arrive_at < best_arrival || (arrive_at == best_arrival && (spare > best_margin || (spare == best_margin && score > best_score)))
						if(improved)
							best_arrival = arrive_at
							best_missed = uncovered
							best_risk = risk
							// 暂时只躲开一重、或必须经过近战攻击线，不能阻止继续搜索更安全的路线。
							if(!uncovered && !risk)
								cutoff = arrive_at
							best_score = score
							best_margin = spare
							best_step = first
							covered = stopped
							cover = next
							depth = current.nodes_traversed + 1
					if(!can_improve)
						break
				// 即使本格的火掩盖了最早预警，也要留够这一波之前再次起步的时间。
				var/ready_at = arrive_at + step_interval
				var/safe_until = last_window ? INFINITY : hits[window] - margin
				if(!last_window)
					arrive_at = max(arrive_at, hits[window] + margin)
				if(ready_at > safe_until || ready_at > cutoff)
					continue
				var/list/windows = earliest[next]
				if(!windows)
					windows = new /list(length(hits) + 1)
					earliest[next] = windows
				var/list/departures
				var/datum/PathNode/z121_evasion/known
				if((transit && length(warning_impacts)) || locks)
					// 火中不能停等。稍晚抵达同一过渡格的另一条路线，可能刚好避开下一格的冲击。
					departures = windows[window]
					if(!departures)
						departures = list()
						windows[window] = departures
					known = departures["[ready_at]"]
				else
					known = windows[window]
				// 同一安全时间段内，较早到达的路线只有在损失也不更高时才可取代后来的绕路。
				if(known && known.g <= ready_at && (known.missed_locks < missed || (known.missed_locks == missed && known.route_exposure <= risk)))
					continue
				var/datum/PathNode/z121_evasion/node = new(next, current, ready_at, 0, current.nodes_traversed + 1)
				if(departures)
					departures["[ready_at]"] = node
				else
					windows[window] = node
				node.first_step = first
				node.route_exposure = risk
				node.early_soul_hits = early_hits
				node.time_to_spare = spare
				node.missed_locks = missed
				// 只在没有火的时序预警间隙允许等待。实火及待燃格一能移动就走。
				node.safe_until = transit || locks ? ready_at : safe_until
				if(burning)
					deeper.Insert(node)
				else
					frontier.Insert(node)
	if(covered)
		select_spell_cover(covered, cover, depth)
	if(best_step || !full || !expanded)
		return best_step
	if(fallback)
		return fallback
	if(!burning_tiles[origin])
		return escape_collapse(origin)
	// 找不到完整路线时不能再迈进实火，只允许离开火焰到尚未点燃、没有其他威胁的格子。
	for(var/direction in GLOB.cardinals)
		var/turf/next = get_step(origin, direction)
		if(!next || !fire_warnings[next] || burning_tiles[next] || other_unknown_warnings[next] || warning_impacts[next] || spell_fields[next])
			continue
		if(!chase_tile_visible(next, visible) || !evasion_passage(origin, next, check_enemy = target_seen) || !safe_chase_surface(next))
			continue
		if(player && fighter.confused && confused_fire_risk(origin, next))
			continue
		recap_fire_difficulty("重叠预警")
		return next
