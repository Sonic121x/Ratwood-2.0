// 回气不追踪某个固定目的地。只执行局部路线的第一步，移动就绪时重新核对所有可见威胁。
/datum/z121_ai_fight
	var/turf/rest_landing
	var/rest_before_step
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

// 射程以外不能用 attack_lane_clear 的失败推断有掩体。只沿可见地形检查阻断，
// 不把路过的生物当成墙，也不以假想的移动者触发家具交互。
/datum/z121_ai_fight/proc/rest_behind_cover(turf/from, turf/tile, list/visible)
	if(from.z != tile.z)
		return FALSE
	while(from != tile)
		var/direction = get_dir(from, tile)
		var/turf/next = get_step(from, direction)
		if(!next || !chase_tile_visible(next, visible))
			return FALSE
		if(!from.Adjacent(next, fighter))
			return TRUE
		if(next != tile && (next.density || !next.ClickCross(GLOB.reverse_dir[direction], FALSE, fighter) || !next.ClickCross(direction, FALSE, fighter)))
			return TRUE
		from = next
	return FALSE

// 所有可见威胁都已隔开才达到 goal。额外一分表示确有地形掩护，只用于同层候选排序。
// 非回气的拾取检查沿用两格上限和原有的射程内判定。
/datum/z121_ai_fight/proc/rest_clearance(turf/tile, reach, datum/intent/longest, exposed = 0, goal = 2, list/visible)
	var/margin = goal
	var/threats = 0
	var/covered = FALSE
	if(reach)
		var/gap = get_dist(tile, last_seen_tile) - reach
		if(gap > 0)
			if(visible && gap <= goal && rest_behind_cover(last_seen_tile, tile, visible))
				covered = TRUE
			else
				margin = min(margin, gap)
		else if(tile == last_seen_tile || (longest ? attack_lane_clear(last_seen_tile, tile, longest, enemy, fighter) : last_seen_tile.Adjacent(tile, fighter)))
			margin = gap
			threats++
		else if(visible && rest_behind_cover(last_seen_tile, tile, visible))
			covered = TRUE
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry == primary_foe || !entry.seen_now || entry.sighting?.z != tile.z)
				continue
			var/gap = get_dist(tile, entry.sighting) - entry.reach
			if(gap <= 0)
				if(tile != entry.sighting && !entry.covers(src, tile))
					if(visible && rest_behind_cover(entry.sighting, tile, visible))
						covered = TRUE
					continue
				threats++
			else if(visible && gap < goal && rest_behind_cover(entry.sighting, tile, visible))
				covered = TRUE
				continue
			margin = min(margin, gap)
	if(covered && margin == goal && !exposed)
		return goal + 1
	return margin - threats * 4 - exposed * 2

// 等到下一次能移动再比较，给追击者实际追回距离的时间。原地多拍只结算一次。
/datum/z121_ai_fight/proc/assess_rest_progress(turf/origin, current)
	if(rest_landing)
		if(rest_landing == origin && current <= rest_before_step)
			rest_stalled_steps++
			rest_stalled_dirs |= rest_last_direction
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
/datum/z121_ai_fight/proc/plan_rest_step(turf/origin, reach, datum/intent/longest, current, list/shooters, exposed, goal)
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/list/first = list()
	var/list/depth = list()
	first[origin] = origin
	depth[origin] = 0
	var/index = 1
	var/limit = 5
	var/turf/best
	var/current_risk = group_exposure(origin)
	var/best_score = current * 60 - current_risk
	var/seeking_cover = FALSE
	var/datum/z121_practice_round/combat_dummy/arena = duel
	var/at_edge = FALSE
	while(index <= length(first))
		if(index > 1 && TICK_CHECK)
			break
		var/turf/from = first[index++]
		if(depth[from] >= limit)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(from, direction)
			if(!step || first[step])
				continue
			if(istype(arena) && !arena.in_bounds(step))
				at_edge = TRUE
				continue
			if(!clear_chase_step(from, step, visible) || !rest_walk_edge(from, step) || steps_into_swing(from, step))
				continue
			var/next_exposed = ranged_exposure(step, shooters, visible)
			var/margin = rest_clearance(step, reach, longest, next_exposed, goal, visible)
			if(margin < current)
				continue
			var/turf/start = from == origin ? step : first[from]
			first[step] = start
			depth[step] = depth[from] + 1
			// 没有净收益时停止沿原方向逃跑，仍搜索新出口、墙角或能挡下射线的路线。
			if(rest_stalled_steps >= 3 && margin <= goal && next_exposed >= exposed && ((get_dir(origin, start) & rest_stalled_dirs) || margin <= current))
				continue
			if(margin >= goal)
				limit = depth[step]
			var/risk = group_exposure(step)
			// 允许沿同等危险的格子绕柱，但没有遮挡也没有降低威胁时不继续直退。
			if(exposed && margin == current && next_exposed >= exposed && risk >= current_risk)
				continue
			var/score = margin * 60 - depth[step] * 6 - risk
			if(start == last_footwork_origin)
				score -= 15
			if(!isnull(impacts?[start]))
				score -= 8
			if(istype(arena))
				score += clamp(arena_step_bias(origin, step), -20, 20)
			if(score <= best_score)
				continue
			if(margin >= goal && !footwork_score(step, from, null, 0))
				score -= 25
			if(score > best_score)
				best_score = score
				best = start
				seeking_cover = next_exposed < exposed
	if(at_edge)
		rest_obstacle("训练场边界")
	if(seeking_cover && !rest_cover_goal)
		ranged_count("回气找到掩体")
		ranged_event("掩体回气", "发现能减少远程威胁的路线")
	else if(rest_cover_goal && !seeking_cover && exposed)
		ranged_count("回气掩体路线失效")
	rest_cover_goal = seeking_cover
	return best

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
	else if(rest_bursts_used >= 2)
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
	if(rest_departed && !rest_reached_cover)
		rest_reached_cover = TRUE
		rest_cover_count++
		dummy_record?.event("脱离攻击线", "保持安全距离回气")

/datum/z121_ai_fight/proc/rest_route_step()
	if(!recovering_stamina || is_searching() || !last_seen_tile || evading || warned_turfs[fighter.loc])
		stop_rest_sprint()
		return TRUE
	var/turf/origin = fighter.loc
	var/reach = targeting_disabled() ? 0 : max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/list/shooters = ranged_proactive() ? ranged_contacts() : null
	var/list/visible = turn_view()
	var/exposed = ranged_exposure(origin, shooters, visible)
	var/goal = rest_pressure_gap()
	var/label = "[reach + goal] 格（射程 [reach] + [goal]，[rest_pressure_reason()]）"
	if(rest_goal_label != label)
		rest_goal_label = label
		rest_goal_changes[label]++
		dummy_record?.event("回气目标距离", label)
	var/current = rest_clearance(origin, reach, longest, exposed, goal, visible)
	if(current >= goal)
		stop_rest_sprint()
		set_pace_phase("安全回气")
		note_rest_safety()
		if(world.time >= movement_ready_at())
			rest_landing = null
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
	if(world.time < movement_ready_at())
		move_requested = TRUE
		return TRUE
	assess_rest_progress(origin, current)
	var/turf/step = plan_rest_step(origin, reach, longest, current, shooters, exposed, goal)
	// 视锥遮住正后方且两侧无路时，先转身确认退路。不能因为转头而忘记刚才看见的来敌。
	if(!step && fighter.cone_showing && !fighter.fixedeye && !fighter.tempfixeye && !enemy_attack_pending())
		var/turf/rear = get_step(origin, turn(fighter.dir, 180))
		if(rear && !z121_in_view_cone(fighter, rear))
			fighter.face_atom(rear)
			var/list/rear_view = turn_view()
			if(clear_chase_step(origin, rear, rear_view) && rest_walk_edge(origin, rear) && !steps_into_swing(origin, rear))
				var/rear_exposed = ranged_exposure(rear, shooters, rear_view)
				var/rear_margin = rest_clearance(rear, reach, longest, rear_exposed, goal, rear_view)
				var/stalled = rest_stalled_steps >= 3 && (get_dir(origin, rear) & rest_stalled_dirs) && rear_margin <= goal && rear_exposed >= exposed
				if(!stalled && rear_margin > current)
					step = rear
					visible = rear_view
			if(!step)
				face_last_contact()
	if(!step)
		var/reason = rest_stalled_steps >= 3 ? "连续三步未扩大安全距离" : "无更安全的通路"
		rest_hold_position(reason)
		if(exposed)
			rest_obstacle("远程威胁下暂无有效掩体")
		rest_obstacle(reason)
		return current > 0 || is_searching()
	var/next_exposed = ranged_exposure(step, shooters, visible)
	var/next_margin = rest_clearance(step, reach, longest, next_exposed, goal, visible)
	var/can_run = next_margin > current && rest_sprint_allowed(origin, step)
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
	if(!has_control() || fighter.loc != origin || !recovering_stamina || is_searching())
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
	if(!is_searching() && contact == last_seen_tile)
		rest_landing = step
		rest_before_step = current
		rest_last_direction = get_dir(origin, step)
		if(next_margin >= goal)
			note_rest_safety()
	if(rest_burst_steps >= 3 || rest_sprint_steps >= 5 || next_margin >= goal || fighter.m_intent != MOVE_INTENT_RUN || is_searching())
		stop_rest_sprint()
	move_requested = next_margin < goal && !is_searching()
	return TRUE
