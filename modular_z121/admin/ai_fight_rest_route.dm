// 回气不追踪某个固定目的地。只执行局部路线的第一步，移动就绪时重新核对所有可见威胁。
/datum/z121_ai_fight
	var/turf/rest_landing
	var/rest_landed_at
	var/rest_landing_distance
	var/rest_sprint_dir
	var/rest_sprint_steps = 0
	var/rest_departed = FALSE
	var/rest_reached_cover = FALSE
	var/list/rest_obstacles = list()
	var/list/rest_obstacle_totals = list()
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
	rest_departed = FALSE
	rest_reached_cover = FALSE
	rest_obstacles.Cut()
	switch_to_walk()

// 换目标、失联、紧急避险不能刷新本轮短跑额度。
/datum/z121_ai_fight/proc/reset_rest_route()
	rest_landing = null
	rest_landed_at = null
	rest_landing_distance = null
	rest_cover_goal = FALSE
	stop_rest_sprint()

/datum/z121_ai_fight/proc/stop_rest_sprint()
	if(!rest_sprint_dir)
		return
	rest_sprint_dir = null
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

// 2 表示有掩体或比近战射程多两格，1 表示对手再走一步就能触及。
// 攻击线仍然畅通时，优先减少能同时出手的敌人数，再比较最近敌人的距离。
/datum/z121_ai_fight/proc/rest_clearance(turf/tile, reach, datum/intent/longest, exposed = 0)
	var/margin = 2
	var/threats = 0
	if(reach)
		var/gap = get_dist(tile, last_seen_tile) - reach
		if(gap > 0)
			margin = min(margin, gap)
		else if(tile == last_seen_tile || (longest ? attack_lane_clear(last_seen_tile, tile, longest, enemy, fighter) : last_seen_tile.Adjacent(tile, fighter)))
			margin = gap
			threats++
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry == primary_foe || !entry.seen_now || entry.sighting?.z != tile.z)
				continue
			var/gap = get_dist(tile, entry.sighting) - entry.reach
			if(gap <= 0)
				if(tile != entry.sighting && !entry.covers(src, tile))
					continue
				threats++
			margin = min(margin, gap)
	// 可见射线仍覆盖时，单纯离开近战范围不能视为安全。普通间距收益在两格外封顶。
	return margin - threats * 4 - exposed * 2

// 只扩展五步内的正交格。找到可休息的位置后只比较同层候选，绕柱时允许先横走。
/datum/z121_ai_fight/proc/plan_rest_step(turf/origin, reach, datum/intent/longest, current, list/shooters, exposed)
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
			if(from == origin && istype(arena) && !arena.in_bounds(step))
				at_edge = TRUE
				continue
			if(!clear_chase_step(from, step, visible) || !rest_walk_edge(from, step) || steps_into_swing(from, step))
				continue
			var/next_exposed = ranged_exposure(step, shooters, visible)
			var/margin = rest_clearance(step, reach, longest, next_exposed)
			if(margin < current)
				continue
			var/turf/start = from == origin ? step : first[from]
			first[step] = start
			depth[step] = depth[from] + 1
			if(margin >= 2)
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
			if(margin >= 2 && !footwork_score(step, from, null, 0))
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

// 先走再跑。必须确实观察到对手追回步行取得的距离，且下一格能改善处境。
/datum/z121_ai_fight/proc/rest_sprint_allowed(turf/origin, turf/step, pursued_now, improves)
	if(!improves || (!rest_sprint_dir && (!pursued_now || rest_sprint_steps)) || rest_sprint_steps >= 3)
		return FALSE
	if(rest_sprint_dir && rest_sprint_dir != get_dir(origin, step))
		return FALSE
	if(fighter.fixedeye || fighter.tempfixeye || fighter.confused || fighter.restrained() || fighter.legcuffed || fighter.get_buckled_animal_mount() || HAS_TRAIT(fighter, TRAIT_NORUN) || !fighter.check_armor_skill())
		return FALSE
	if(enemy_attack_pending() || fighter.energy <= 3 || !can_spend_stamina(2, defense_reserve(0)))
		return FALSE
	return !trap_blocks_step(origin, step, TRUE, TRUE) && !boulder_on_step(origin, step, live = TRUE)

/datum/z121_ai_fight/proc/rest_route_step()
	if(!recovering_stamina || is_searching() || !last_seen_tile || evading || warned_turfs[fighter.loc])
		stop_rest_sprint()
		return TRUE
	var/turf/origin = fighter.loc
	var/reach = targeting_disabled() ? 0 : max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/list/shooters = ranged_proactive() ? ranged_contacts() : null
	var/list/visible = length(shooters) ? turn_view() : null
	var/exposed = ranged_exposure(origin, shooters, visible)
	var/current = rest_clearance(origin, reach, longest, exposed)
	if(current >= 2)
		stop_rest_sprint()
		set_pace_phase("安全回气")
		if(rest_departed && !rest_reached_cover)
			rest_reached_cover = TRUE
			rest_cover_count++
			dummy_record?.event("脱离攻击线", "保持安全距离回气")
		return TRUE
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
	var/turf/step = plan_rest_step(origin, reach, longest, current, shooters, exposed)
	// 视锥遮住正后方且两侧无路时，先转身确认退路。不能因为转头而忘记刚才看见的来敌。
	if(!step && fighter.cone_showing && !fighter.fixedeye && !fighter.tempfixeye && !enemy_attack_pending())
		var/turf/rear = get_step(origin, turn(fighter.dir, 180))
		if(rear && !z121_in_view_cone(fighter, rear))
			fighter.face_atom(rear)
			if(clear_chase_step(origin, rear, turn_view()) && rest_walk_edge(origin, rear) && !steps_into_swing(origin, rear) && rest_clearance(rear, reach, longest, ranged_exposure(rear, shooters, visible)) > current)
				step = rear
			else
				face_last_contact()
	if(!step)
		stop_rest_sprint()
		if(exposed)
			rest_obstacle("远程威胁下暂无有效掩体")
		rest_obstacle("无更安全的通路")
		return current > 0 || is_searching()
	var/distance = get_dist(origin, last_seen_tile)
	var/pursued_now = origin == rest_landing && !isnull(observed_step_at) && observed_step_at >= rest_landed_at && distance < rest_landing_distance
	if(pursued_now)
		rest_obstacle("对手持续追击")
	var/next_exposed = ranged_exposure(step, shooters, visible)
	var/next_margin = rest_clearance(step, reach, longest, next_exposed)
	if(rest_sprint_allowed(origin, step, pursued_now, next_margin > current))
		if(!rest_sprint_dir)
			rest_sprint_dir = get_dir(origin, step)
			fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
	else
		stop_rest_sprint()
	if(QDELETED(src))
		return TRUE
	if(!has_control() || fighter.loc != origin || !recovering_stamina || is_searching())
		stop_rest_sprint()
		return TRUE
	// 原生面敌后退不能跑。转身前完成威胁评估，move_one 落地后会转回最后目击点。
	if(rest_sprint_dir && fighter.m_intent == MOVE_INTENT_RUN)
		fighter.face_atom(step)
	var/before_run = ran_steps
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
	var/after = get_dist(step, contact)
	rest_distance_sum += after
	rest_max_distance = max(rest_max_distance, after)
	if(!is_searching() && contact == last_seen_tile)
		rest_landed_at = world.time
		rest_landing = step
		rest_landing_distance = after
	if(ran_steps > before_run)
		rest_ran_out++
		if(!rest_sprint_steps)
			rest_sprints++
			dummy_record?.event("短跑脱困", "步行后仍被追上")
		rest_sprint_steps++
	else
		rest_walked_out++
	if(rest_sprint_steps >= 3 || next_margin >= 2 || fighter.m_intent != MOVE_INTENT_RUN || is_searching())
		stop_rest_sprint()
	move_requested = next_margin < 2 && !is_searching()
	return TRUE
