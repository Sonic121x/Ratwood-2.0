// 回气不追踪某个固定目的地。只执行局部路线的第一步，移动就绪时重新核对所有可见威胁。
/datum/z121_ai_fight
	var/turf/rest_landing
	var/rest_before_step
	var/rest_distance_before
	var/rest_gap_gain = 0
	var/rest_gap_samples = 0
	var/rest_safety_checks = 0
	var/rest_replans = 0
	var/rest_maps = 0
	var/rest_map_queries = 0
	var/rest_lost_reach
	var/rest_lost_goal
	var/rest_last_direction
	var/rest_stalled_steps = 0
	var/rest_stalled_dirs = 0
	var/rest_holding = FALSE
	var/rest_safe_serial
	var/rest_goal_label
	var/rest_sprint_dir
	var/rest_sprint_steps = 0
	var/rest_bursts_used = 0
	var/rest_burst_steps = 0
	var/rest_burst_end_serial = 0
	var/rest_departed = FALSE
	var/rest_reached_cover = FALSE
	var/list/rest_obstacles = list()
	var/list/rest_obstacle_totals = list()
	var/list/rest_goal_changes = list()
	var/rest_renewed_chases = 0
	var/rest_defensive_holds = 0
	var/rest_second_bursts = 0
	var/rest_second_steps = 0
	var/rest_walk_for_gain = 0
	var/rest_departures = 0
	var/rest_cover_count = 0
	var/rest_walked_out = 0
	var/rest_ran_out = 0
	var/rest_sprints = 0
	var/rest_distance_sum = 0
	var/rest_max_distance = 0
	var/rest_cover_goal = FALSE

/datum/z121_ai_fight/proc/begin_rest_route()
	reset_rest_route()
	rest_sprint_steps = 0
	rest_bursts_used = 0
	rest_burst_end_serial = 0
	rest_departed = FALSE
	rest_reached_cover = FALSE
	rest_obstacles.Cut()
	switch_to_walk()

// 换目标、失联、紧急避险不能刷新本轮短跑额度。
/datum/z121_ai_fight/proc/reset_rest_route()
	rest_landing = null
	rest_stalled_steps = 0
	rest_stalled_dirs = 0
	rest_holding = FALSE
	rest_safe_serial = null
	rest_goal_label = null
	rest_lost_reach = null
	rest_lost_goal = null
	rest_cover_goal = FALSE
	stop_rest_sprint()

/datum/z121_ai_fight/proc/stop_rest_sprint()
	if(!rest_sprint_dir)
		return
	rest_sprint_dir = null
	if(rest_burst_steps)
		rest_burst_end_serial = rest_pressure_serial
		rest_burst_steps = 0
	if(!QDELETED(fighter) && fighter.z121_combat_ai == src && fighter.m_intent == MOVE_INTENT_RUN && !fighter.get_buckled_animal_mount())
		// 失联也可能由同步攻击信号触发。原生切换可能触发表情，与归还移动控制时一样独立执行。
		INVOKE_ASYNC(fighter, TYPE_PROC_REF(/mob, toggle_rogmove_intent), MOVE_INTENT_WALK, TRUE)

/datum/z121_ai_fight/proc/rest_obstacle(reason)
	if(rest_obstacles[reason])
		return
	rest_obstacles[reason] = TRUE
	rest_obstacle_totals[reason]++
	dummy_record?.event("回气受阻", reason)

/datum/z121_ai_fight/proc/rest_route_metrics()
	var/steps = rest_walked_out + rest_ran_out
	return list(
		"主动脱离" = rest_departures, "脱离后取得安全位置" = rest_cover_count,
		"稳定脱离" = rest_safety_checks, "净距离复核" = rest_gap_samples, "累计净拉距" = rest_gap_gain,
		"三步受追重选出口" = rest_replans, "追击距离图" = rest_maps, "距离图查询" = rest_map_queries,
		"步行格数" = rest_walked_out, "短跑次数" = rest_sprints, "短跑格数" = rest_ran_out,
		"安全距离与原因（按变化）" = rest_goal_changes.Copy(), "安全后再次被追击" = rest_renewed_chases,
		"第一段短跑次数" = rest_sprints - rest_second_bursts, "第一段短跑格数" = rest_ran_out - rest_second_steps,
		"第二段短跑次数" = rest_second_bursts, "第二段短跑格数" = rest_second_steps,
		"临近回气改走格数" = rest_walk_for_gain, "受阻转入防守" = rest_defensive_holds,
		"低耗自救还击" = rest_replies.attempts,
		"平均落点距离" = steps ? round(rest_distance_sum / steps, 0.01) : null,
		"最大落点距离" = rest_max_distance, "受阻原因（每轮回气去重）" = rest_obstacle_totals.Copy(),
	)

// 单人交锋时不一定有群战采样。仅在已识别装备的射程内取等长意图检查墙角。
/datum/z121_ai_fight/proc/rest_longest_intent(reach)
	if(reach <= 1)
		return
	if(turn_cache_valid() && cached_reach_intent?.reach == reach)
		return cached_reach_intent
	if(primary_foe?.seen_now && primary_foe.longest?.reach == reach)
		return primary_foe.longest
	for(var/hand in 1 to 2)
		var/obj/item/weapon = enemy.get_item_for_held_index(hand)
		if(!weapon || !weapon.force || weapon.obj_broken || (weapon.item_flags & (ABSTRACT|NOBLUDGEON)))
			continue
		var/list/options = hand == enemy.active_hand_index ? enemy.possible_a_intents : enemy.possible_offhand_intents
		for(var/datum/intent/intent as anything in options)
			if(intent.reach == reach && melee_intent(intent, weapon) && (intent.allow_offhand || (!enemy.get_item_for_held_index(3 - hand) && enemy.get_num_arms(FALSE) >= 2)))
				return intent

// 拾取只问此格现在能否受击，不能把回气的预留步数变成拾取门槛。
/datum/z121_ai_fight/proc/rest_clearance(turf/tile, reach, datum/intent/longest)
	if(tile == last_seen_tile || (longest ? attack_lane_clear(last_seen_tile, tile, longest, enemy, fighter) : last_seen_tile.Adjacent(tile, fighter)))
		return 0
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.seen_now && (tile == entry.sighting || entry.covers(src, tile)))
				return 0
	return reach

// 距离图只活在一次选步中。按原生人形的正交步逐层展开，首次找到能打到
// 候选格的位置就停止。其它落点从已有的层次继续，不逐格重新寻路。
/datum/z121_rest_pursuit
	var/mob/living/pursuer
	var/reach
	var/list/depth = list()
	var/front = 1

/datum/z121_rest_pursuit/New(turf/start, range_seen, mob/living/observed)
	..()
	pursuer = observed
	reach = range_seen
	depth[start] = 0

// 在视野外只按开阔地估算。可见的临时人墙也不能作为稳定掩体。
/datum/z121_ai_fight/proc/rest_lane_open(turf/from, turf/tile, list/known, list/visible)
	while(from != tile)
		var/direction = get_dir(from, tile)
		var/turf/next = get_step(from, direction)
		if(!next || !rest_known_tile(from, known, visible) || !rest_known_tile(next, known, visible))
			return TRUE
		if(!from.Adjacent(next, fighter))
			return FALSE
		if(next != tile && (next.density || !next.ClickCross(GLOB.reverse_dir[direction], FALSE, fighter) || !next.ClickCross(direction, FALSE, fighter)))
			return FALSE
		from = next
	return TRUE

/datum/z121_ai_fight/proc/rest_known_tile(turf/tile, list/known, list/visible)
	if(isnull(known[tile]))
		known[tile] = !!chase_tile_visible(tile, visible)
	return known[tile]

// 只估算追击者的最短通路。可推开的门按能通过估计，既不操作门也不预支开门耗时。
/datum/z121_ai_fight/proc/rest_pursuit_edge(turf/from, turf/destination, mob/living/walker)
	var/obj/structure/mineral_door/door = locate() in destination
	if(door && (door.locked || !door.anchored || door.brokenstate))
		door = null
	var/mob/living/occupant = locate() in destination
	return from.z121_walk_edge(walker || fighter, destination, allowed_door = door, vacating = occupant)

/datum/z121_ai_fight/proc/rest_pursuit_steps(datum/z121_rest_pursuit/chase, turf/tile, goal, list/known, list/visible)
	var/list/depth = chase.depth
	var/turf/source = depth[1]
	var/gap = get_dist(source, tile) - chase.reach
	if(gap >= goal)
		return goal
	rest_map_queries++
	// 开阔地斜对时也保留完整的格距，不能把两个轴的追击步数相加后提前停步。
	// 距离小于目标时，只有真实阻断才能用绕行路程代替直线余量。
	if(gap > 0 && min(abs(source.x - tile.x), abs(source.y - tile.y)) > chase.reach && rest_lane_open(source, tile, known, visible))
		return gap
	var/index = 1
	while(index <= length(depth))
		var/turf/from = depth[index]
		var/walked = depth[from]
		if(get_dist(from, tile) <= chase.reach && rest_lane_open(from, tile, known, visible))
			return walked ? walked : min(0, gap)
		if(index++ != chase.front || walked + 1 >= goal)
			continue
		if(TICK_CHECK)
			// 本轮预算不足只采用保守的距离下界，不能把未展开的格子当作安全。
			return gap
		chase.front++
		var/known_from = rest_known_tile(from, known, visible)
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(from, direction)
			if(!next || !isnull(depth[next]))
				continue
			if(rest_known_tile(next, known, visible))
				if(next.density || (known_from && !rest_pursuit_edge(from, next, chase.pursuer)))
					continue
			depth[next] = walked + 1
	return goal

/datum/z121_ai_fight/proc/rest_margins(turf/tile, list/chasers, exposed, goal, list/known, list/visible)
	var/margin = goal
	var/threats = 0
	for(var/datum/z121_rest_pursuit/chase as anything in chasers)
		var/steps = rest_pursuit_steps(chase, tile, goal, known, visible)
		if(steps <= 0)
			threats++
		margin = min(margin, steps)
	return margin - threats * 4 - exposed * 2

// 等到下一次能移动再比较，给追击者实际追回距离的时间。原地多拍只结算一次。
/datum/z121_ai_fight/proc/assess_rest_progress(turf/origin, current)
	if(rest_landing)
		if(rest_landing == origin)
			rest_gap_samples++
			rest_gap_gain += get_dist(origin, last_seen_tile) - rest_distance_before
		if(rest_landing == origin && current <= rest_before_step)
			rest_stalled_steps++
			rest_stalled_dirs |= rest_last_direction
			if(rest_stalled_steps == 3)
				rest_replans++
				dummy_record?.event("回气重选出口", "连续三步未扩大安全余量，优先侧绕")
		else
			rest_stalled_steps = 0
			rest_stalled_dirs = 0
		rest_landing = null
	if(rest_stalled_steps >= 3 && !rest_chased_recently() && !rest_interrupted_recently())
		rest_stalled_steps = 0
		rest_stalled_dirs = 0

/datum/z121_ai_fight/proc/rest_hold_position(reason)
	stop_rest_sprint()
	if(rest_holding)
		return
	rest_holding = TRUE
	rest_defensive_holds++
	dummy_record?.event("回气转入防守", reason)

// 只扩展五步内的正交格。找到可休息的位置后只比较同层候选，绕柱时允许先横走。
/datum/z121_ai_fight/proc/plan_rest_step(turf/origin, list/chasers, current, list/shooters, exposed, goal, list/known, list/visible)
	var/searching = is_searching()
	var/list/impacts = searching ? null : possible_weapon_impacts()
	var/list/first = list()
	var/list/depth = list()
	first[origin] = origin
	depth[origin] = 0
	var/index = 1
	var/limit = 5
	var/list/best
	var/current_risk = searching ? 0 : group_exposure(origin)
	var/best_score = -INFINITY
	var/list/lateral
	var/lateral_score = -INFINITY
	var/under_pressure = !searching && (rest_chased_recently() || rest_interrupted_recently())
	var/bearing = get_dir(origin, last_seen_tile)
	var/seeking_cover = FALSE
	while(index <= length(first))
		if(index > 1 && TICK_CHECK)
			break
		var/turf/from = first[index++]
		if(depth[from] >= limit)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(from, direction)
			if(!step || first[step] || (searching && step == last_seen_tile))
				continue
			if(!clear_chase_step(from, step, visible) || !rest_walk_edge(from, step) || (!searching && steps_into_swing(from, step)))
				continue
			var/next_exposed = ranged_exposure(step, shooters, visible)
			var/margin = rest_margins(step, chasers, next_exposed, goal, known, visible)
			if(margin < current)
				continue
			var/risk = searching ? 0 : group_exposure(step)
			if(from == origin)
				// 终点每多一格安全余量值 60 分。首步能立即断线或脱距时优先，仍允许先横移绕柱。
				var/priority = 0
				if(!searching && risk <= current_risk && next_exposed <= exposed)
					if(next_exposed < exposed || (current < 0 && margin > 0))
						priority = 18
					else if(margin > current)
						priority = 8
				if(step == last_footwork_origin)
					priority -= 35
				if(rest_stalled_steps >= 2 && (direction & rest_stalled_dirs) && next_exposed >= exposed)
					priority -= rest_stalled_steps >= 3 ? 48 : 24
				if(!isnull(impacts?[step]))
					priority -= 8
				first[step] = list("tile" = step, "margin" = margin, "exposed" = next_exposed, "priority" = priority)
				// 只排相邻四格。同一终点只访问一次，让更安全的等长路线先到。
				var/slot = length(first)
				while(slot > 2 && first[first[slot - 1]]["priority"] < priority)
					first.Swap(slot - 1, slot)
					slot--
			else
				first[step] = first[from]
			depth[step] = depth[from] + 1
			if(margin >= goal)
				limit = depth[step]
			// 能拉开时优先绕行。没有更优终点时，保留能迫使追击者转向或多走一个轴的侧步，
			// 不走回头路，不在对手停止追击后继续绕圈。
			if(margin == current && next_exposed >= exposed && risk >= current_risk)
				if(under_pressure && from == origin && risk == current_risk && next_exposed == exposed && step != last_footwork_origin && !(direction & bearing) && isnull(impacts?[step]))
					var/side_score = footwork_score(step, origin, null, 0)
					if(side_score)
						if(direction & rest_stalled_dirs)
							side_score -= 10
						if(side_score > lateral_score)
							lateral = first[step]
							lateral_score = side_score
				continue
			var/list/start = first[step]
			var/score = margin * 60 - depth[step] * 6 - risk + start["priority"]
			if(score <= best_score)
				continue
			if(margin >= goal && !footwork_score(step, from, null, 0))
				score -= 25
			if(score > best_score)
				best_score = score
				best = start
				seeking_cover = next_exposed < exposed
	if(seeking_cover && !rest_cover_goal)
		ranged_count("回气找到掩体")
		ranged_event("掩体回气", "发现能减少远程威胁的路线")
	else if(rest_cover_goal && !seeking_cover && exposed)
		ranged_count("回气掩体路线失效")
	rest_cover_goal = seeking_cover
	return best || lateral

// 与 update_stamina 使用同一个疲劳时间戳，力竭的额外等待已经计入 last_fatigued。
// 达到恢复时间后还需等待原生更新，期间不以短跑重置计时。
/datum/z121_ai_fight/proc/rest_gain_near()
	var/delay = 2 SECONDS
	if(HAS_TRAIT(fighter, TRAIT_APRICITY))
		switch(GLOB.tod)
			if("day", "dawn")
				delay = 1.3 SECONDS
			if("night", "dusk")
				delay = 1.6 SECONDS
	return world.time + 0.5 SECONDS > fighter.last_fatigued + delay

// 第二段必须等上一段收步后出现新证据，不能靠转身、失联或反复决策复用一次追击。
/datum/z121_ai_fight/proc/rest_sprint_allowed(turf/origin, turf/step)
	if(rest_sprint_steps >= 5 || rest_burst_steps >= 3)
		return FALSE
	if(!rest_chased_recently(rest_burst_end_serial) && !rest_interrupted_recently(rest_burst_end_serial))
		return FALSE
	if(rest_sprint_dir)
		if(rest_sprint_dir != get_dir(origin, step) || fighter.m_intent != MOVE_INTENT_RUN)
			return FALSE
	else if(rest_bursts_used >= 2 || (!rest_stalled_steps && !rest_sustained_pursuit() && !rest_interrupted_recently(rest_burst_end_serial)))
		return FALSE
	if(fighter.fixedeye || fighter.tempfixeye || fighter.confused || fighter.restrained() || fighter.legcuffed || fighter.get_buckled_animal_mount() || HAS_TRAIT(fighter, TRAIT_NORUN) || !fighter.check_armor_skill())
		return FALSE
	if(enemy_attack_pending() || fighter.energy <= 3 || !can_spend_stamina(2, defense_reserve(0)))
		return FALSE
	return !trap_blocks_step(origin, step, TRUE, TRUE) && !boulder_on_step(origin, step, live = TRUE)

// 移动中失去视野可能先触发 stop_rest_sprint。按出发前的段内格数和实际跑步回执扣额度。
/datum/z121_ai_fight/proc/count_rest_sprint(previous_steps, reason)
	if(!previous_steps)
		rest_bursts_used++
		rest_sprints++
		if(rest_bursts_used == 2)
			rest_second_bursts++
		dummy_record?.event("短跑脱困", "第 [rest_bursts_used] 段，[reason]")
	rest_sprint_steps++
	rest_ran_out++
	if(rest_bursts_used == 2)
		rest_second_steps++
	if(rest_sprint_dir)
		rest_burst_steps = previous_steps + 1
	else
		rest_burst_end_serial = rest_pressure_serial

/datum/z121_ai_fight/proc/note_rest_safety()
	rest_holding = FALSE
	if(isnull(rest_safe_serial))
		rest_safe_serial = rest_pressure_serial
		rest_safety_checks++
		dummy_record?.event("回气距离稳定", rest_goal_label)
	if(rest_departed && !rest_reached_cover)
		rest_reached_cover = TRUE
		rest_cover_count++

// 只在来不及走出攻击线时考虑预判。优先利用已有选区交缠，缺少把握时不赌架反回耐。
/datum/z121_ai_fight/proc/rest_contact_defense()
	if(dummy_level || world.time >= rhythm_expected_at || rhythm_expected_at - world.time > 0.2 SECONDS || is_searching() || has_secondary_threat())
		return FALSE
	if(enemy_attack_pending() || attack_unresolved() || known_enemy_guard() || prepared_guard || recovering_from_clash())
		return FALSE
	if(brace_for_bind())
		return TRUE
	// 双手剑的出手间隔可以超过一秒。按上一击是否实际扣费判断，不套用一秒追击窗口。
	if(!rest_repeated_interruptions() || rest_interruption_at < rhythm_last_at || fighter.stamina <= fighter.max_stamina * 0.5)
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/adrenaline_rush) || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen || seen.cleave)
		return FALSE
	var/reserve = max(BASE_PARRY_STAMINA_DRAIN, defense_reserve(0) - fighter.max_stamina * BAD_GUARD_FATIGUE_DRAIN / 100)
	if(!try_forecast_guard(seen, reserve))
		return FALSE
	rest_guard_ref = reactive_guard_ref
	rest_guard_attempts++
	stop_rest_sprint()
	return TRUE

/datum/z121_ai_fight/proc/rest_route_step(walk_only = FALSE)
	if(!recovering_stamina || !last_seen_tile || last_seen_tile.z != fighter.z || evading || warned_turfs[fighter.loc])
		stop_rest_sprint()
		return TRUE
	// 到达预定格不代表已经甩开追击。下一次合法移动时再采样，冷却中不反复展开同一条路线。
	var/move_at = movement_ready_at()
	if(world.time < move_at)
		move_requested = TRUE
		if(!walk_only && rhythm_expected_at && move_at >= rhythm_expected_at)
			rest_contact_defense()
		return TRUE
	var/searching = is_searching()
	var/turf/origin = fighter.loc
	var/reach = searching ? rest_lost_reach : (targeting_disabled() ? 0 : max(1, visible_enemy_reach()))
	var/list/shooters = !searching && ranged_proactive() ? ranged_contacts() : null
	var/list/visible = turn_view()
	var/exposed = ranged_exposure(origin, shooters, visible)
	var/goal = searching ? rest_lost_goal : rest_pressure_gap()
	var/label = "开阔地 [reach + goal] 格，绕障至少 [goal] 步（射程 [reach]，[searching ? "最后目击位置" : rest_pressure_reason()]）"
	if(rest_goal_label != label)
		rest_goal_label = label
		rest_goal_changes[label]++
		dummy_record?.event("回气目标距离", label)
	var/list/known = list()
	var/list/chasers = list()
	if(reach)
		chasers += new /datum/z121_rest_pursuit(last_seen_tile, reach, searching ? null : enemy)
	if(!searching && has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.seen_now && entry.sighting?.z == origin.z)
				chasers += new /datum/z121_rest_pursuit(entry.sighting, max(1, entry.reach), entry.body.resolve())
	rest_maps += length(chasers)
	var/current = rest_margins(origin, chasers, exposed, goal, known, visible)
	assess_rest_progress(origin, current)
	if(current >= goal)
		stop_rest_sprint()
		set_pace_phase("安全回气")
		note_rest_safety()
		rest_stalled_steps = 0
		rest_stalled_dirs = 0
		return TRUE
	if(!isnull(rest_safe_serial))
		if(rest_chased_recently(rest_safe_serial))
			rest_renewed_chases++
			dummy_record?.event("回气再次受追击", label)
		rest_safe_serial = null
	if(rest_chased_recently())
		rest_obstacle("对手持续追击")
	set_pace_phase("脱离回气")
	if(current <= -8)
		rest_obstacle("多人包围")
	if(!can_walk_for_combat() || fighter.pulledby || fighter.pulling || fighter.resting || fighter.incapacitated() || fighter.doing || !(fighter.mobility_flags & MOBILITY_STAND))
		stop_rest_sprint()
		rest_obstacle("受控或行动受限")
		return FALSE
	var/list/choice = plan_rest_step(origin, chasers, current, shooters, exposed, goal, known, visible)
	var/turf/step = choice?["tile"]
	var/next_exposed = choice?["exposed"]
	var/next_margin = choice?["margin"]
	// 视锥遮住正后方且两侧无路时，先转身确认退路。不能因为转头而忘记刚才看见的来敌。
	if(!step && !searching && fighter.cone_showing && !fighter.fixedeye && !fighter.tempfixeye && !enemy_attack_pending())
		var/turf/rear = get_step(origin, turn(fighter.dir, 180))
		if(rear && !z121_in_view_cone(fighter, rear))
			fighter.face_atom(rear)
			var/list/rear_view = turn_view()
			if(clear_chase_step(origin, rear, rear_view) && rest_walk_edge(origin, rear) && !steps_into_swing(origin, rear))
				var/rear_exposed = ranged_exposure(rear, shooters, rear_view)
				known[rear] = TRUE
				var/rear_margin = rest_margins(rear, chasers, rear_exposed, goal, known, rear_view)
				if(rear_margin > current)
					step = rear
					next_exposed = rear_exposed
					next_margin = rear_margin
			if(!step)
				face_last_contact()
	if(!walk_only && !searching && !exposed && current < 0 && (!step || next_margin < 0) && rest_contact_defense())
		return TRUE
	if(!step)
		var/reason = rest_stalled_steps >= 3 ? "连续三步未扩大安全距离" : "无更安全的通路"
		rest_hold_position(reason)
		if(exposed)
			rest_obstacle("远程威胁下暂无有效掩体")
		rest_obstacle(reason)
		return current > 0 || is_searching()
	var/can_run = !walk_only && !searching && next_margin > current && rest_sprint_allowed(origin, step)
	var/walk_for_gain = can_run && rest_gain_near()
	var/burst_reason
	if(can_run && !walk_for_gain)
		if(!rest_sprint_dir)
			burst_reason = rest_chased_recently(rest_burst_end_serial) ? "对手主动接近" : "防御打断回气"
			rest_sprint_dir = get_dir(origin, step)
			fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
	else
		stop_rest_sprint()
		if(!switch_to_walk())
			return TRUE
	if(QDELETED(src))
		return TRUE
	if(!has_control() || fighter.loc != origin || !recovering_stamina || searching != is_searching())
		stop_rest_sprint()
		return TRUE
	// 原生面敌后退不能跑。转身前完成威胁评估，move_one 落地后会转回最后目击点。
	if(rest_sprint_dir && fighter.m_intent == MOVE_INTENT_RUN)
		fighter.face_atom(step)
	var/before_run = ran_steps
	var/previous_steps = rest_burst_steps
	var/turf/contact = last_seen_tile
	var/moved = move_one(step, purpose = "脱离回气")
	if(QDELETED(src))
		return TRUE
	if(!moved || fighter.loc != step)
		face_last_contact()
		stop_rest_sprint()
		rest_obstacle("落点受阻")
		return moved || is_searching()
	if(exposed && !next_exposed)
		rest_cover_goal = FALSE
		ranged_rest_origin = fighter.loc
		switch_ranged_rest("掩体")
		ranged_count("回气抵达掩体")
		ranged_event("掩体回气", "到达能挡住已见射线的位置")
	if(!rest_departed)
		rest_departed = TRUE
		rest_departures++
		dummy_record?.event("主动脱离", "开始移动回气")
	rest_holding = FALSE
	var/after = get_dist(step, contact)
	rest_distance_sum += after
	rest_max_distance = max(rest_max_distance, after)
	if(ran_steps > before_run)
		count_rest_sprint(previous_steps, burst_reason)
	else
		rest_walked_out++
		if(walk_for_gain)
			rest_walk_for_gain++
			dummy_record?.event("临近回气", "放弃短跑，步行以保留回气进度")
	if(searching == is_searching() && contact == last_seen_tile)
		rest_landing = step
		rest_before_step = current
		rest_distance_before = get_dist(origin, contact)
		rest_last_direction = get_dir(origin, step)
	if(rest_burst_steps >= 3 || rest_sprint_steps >= 5 || next_margin >= goal || fighter.m_intent != MOVE_INTENT_RUN || is_searching())
		stop_rest_sprint()
	move_requested = !is_searching()
	return TRUE
