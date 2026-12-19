// 回气沿用交锋和紧急避险的移动入口。代打只走到能断线的第一格，不另寻远处休息点。
/datum/z121_ai_fight
	var/list/rest_obstacles = list()
	var/list/rest_obstacle_totals = list()
	var/rest_break_steps = 0
	var/rest_side_steps = 0
	var/rest_emergency_steps = 0
	var/rest_extra_steps = 0
	var/turf/rest_last_retreat
	var/rest_shifted = FALSE
	var/rest_shift_round
	var/list/rest_escape_path
	var/turf/rest_escape_from
	var/turf/rest_escape_target
	var/rest_escape_revision
	var/rest_escape_until
	var/rest_escape_length
	var/rest_escape_check
	var/rest_escape_blocked
	var/rest_escape_rejected
	var/rest_rear_round
	var/list/rest_escape_totals = list("启动次数" = 0, "一步脱困" = 0, "两步脱困" = 0, "三步脱困" = 0, "实际步数" = 0, "成功断线" = 0, "剩余步数改道" = 0, "中途失效" = 0, "无路可走" = 0, "回看盲区" = 0, "发现背后出口" = 0)
	var/rest_blocked_at
	var/rest_blocked_time = 0
	var/conserve_until = 0
	var/conserved_actions = 0
	var/protected_fatigue
	var/protected_gains = 0

/datum/z121_ai_fight/proc/begin_rest_route()
	reset_rest_route()
	rest_shifted = FALSE
	rest_obstacles.Cut()
	switch_to_walk()

// 失联、换敌和撞停不能刷新本轮断线或低耐力还击额度。
/datum/z121_ai_fight/proc/reset_rest_route()
	reset_rest_escape()
	rest_last_retreat = null
	finish_blocked_wait()

// 已经走过第一步才算使用一次防守机会。清路线、重新观察、换敌都不能补发。
/datum/z121_ai_fight/proc/reset_rest_escape()
	if(length(rest_escape_path) && length(rest_escape_path) < rest_escape_length && !(moving && length(rest_escape_path) == 1 && fighter?.loc == rest_escape_path[1]))
		rest_escape_totals["中途失效"]++
	rest_escape_path = null
	rest_escape_from = null
	rest_escape_target = null
	rest_escape_check = null
	rest_escape_blocked = null

/datum/z121_ai_fight/proc/rest_escape_metrics()
	return rest_escape_totals.Copy()

/datum/z121_ai_fight/proc/finish_blocked_wait()
	if(!isnull(rest_blocked_at))
		rest_blocked_time += world.time - rest_blocked_at
		rest_blocked_at = null

/datum/z121_ai_fight/proc/note_rest_move(urgent, purpose, turf/from, turf/landing, turf/contact)
	finish_blocked_wait()
	// 以实际格距复核所有主动步行，避免只统计已经通过一次性校验的断线指令。
	if(!urgent && contact && purpose != "拾回武器" && purpose != "连续断线" && get_dist(landing, contact) > get_dist(from, contact))
		if(rest_last_retreat == contact)
			rest_extra_steps++
		rest_last_retreat = contact
	else
		rest_last_retreat = null
	if(urgent)
		rest_emergency_steps++
		return
	if(purpose == "一步断线" || purpose == "连续断线")
		if(purpose == "一步断线")
			rest_break_steps++
		rest_step_used = TRUE
		rest_retreat_target = is_searching() ? null : contact
	else if(purpose == "回气换角")
		rest_shifted = TRUE
		rest_shift_round = incoming_sequence
		rest_side_steps++
	else if(contact && !purpose && get_dist(landing, contact) < get_dist(from, contact))
		rest_walks++

/datum/z121_ai_fight/proc/conserve_action(reason)
	if(world.time >= conserve_until)
		conserved_actions++
		dummy_record?.event("保留耐力", reason)
	conserve_until = world.time + 0.5 SECONDS
	if(rest_gain_near())
		protected_fatigue = fighter.last_fatigued

/datum/z121_ai_fight/proc/note_protected_gain(previous_fatigue)
	if(!isnull(protected_fatigue) && protected_fatigue == previous_fatigue)
		protected_gains++
	protected_fatigue = null

/datum/z121_ai_fight/proc/rest_obstacle(reason)
	if(rest_obstacles[reason])
		return
	rest_obstacles[reason] = TRUE
	rest_obstacle_totals[reason]++
	dummy_record?.event("回气受阻", reason)

/datum/z121_ai_fight/proc/rest_route_metrics()
	return list(
		"特殊反击" = critical_rest_replies.dummy_record_totals(),
		"一步断线" = rest_break_steps, "步行跟进" = rest_walks, "侧移" = rest_side_steps,
		"紧急避险" = rest_emergency_steps, "异常连续后退" = rest_extra_steps,
		"主动节省" = conserved_actions, "保住自然回耐" = protected_gains,
		"受阻等待秒数" = z121_dummy_record_seconds(rest_blocked_time, rest_blocked_at),
		"受阻原因（每轮回气去重）" = rest_obstacle_totals.Copy(),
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

/datum/z121_ai_fight/proc/rest_gain_near()
	if(fighter.stamina < 1 || fighter.climbing || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	var/delay = 2 SECONDS
	if(HAS_TRAIT(fighter, TRAIT_APRICITY))
		switch(GLOB.tod)
			if("day", "dawn")
				delay = 1.3 SECONDS
			if("night", "dusk")
				delay = 1.6 SECONDS
	var/due = fighter.last_fatigued + delay
	// 已过等待期仍可能在等下一次生命处理。限制延长时间，避免无法回耐时永久停手。
	return world.time + 0.5 SECONDS >= due && world.time <= due + 2 SECONDS

// 回气时按当前手实际能用的有效距离跟进，不为步行改变意图或握法。
/datum/z121_ai_fight/proc/rest_contact_intent()
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/best
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		if((best && candidate.reach <= best.reach) || !usable_attack_intent(candidate, weapon, check_cleave = FALSE))
			continue
		if(!protected_swing(candidate) && !range_penalty(candidate, candidate.reach))
			best = candidate
	return best || fighter.a_intent

// 原生斜移可能只完成前一个正交子步。通行、陷阱和预警由 z121_fight_path_step
// 检查两条路径，这里再排除两个中间格上的角色、冲刺、夹击和射线。
/datum/z121_ai_fight/proc/rest_diagonal_safe(turf/from, turf/tile, list/shooters, list/visible, shots)
	for(var/turf/middle as anything in list(locate(from.x, tile.y, from.z), locate(tile.x, from.y, from.z)))
		if(!tactical_step(from, middle) || group_exposure(middle) || phalanx_front[middle] || ranged_exposure(middle, shooters, visible) > shots || steps_into_swing(middle, tile))
			return FALSE
	return TRUE

/datum/z121_ai_fight/proc/rest_escape_edge(turf/from, turf/tile, list/shooters, list/visible, shots, risk)
	if(!tactical_step(from, tile) || !rest_walk_edge(from, tile) || phalanx_front[tile])
		return FALSE
	if(group_exposure(tile) > risk || ranged_exposure(tile, shooters, visible) > shots)
		return FALSE
	return from.x == tile.x || from.y == tile.y || rest_diagonal_safe(from, tile, shooters, visible, shots)

// 只有本轮已选路线的下一格能绕过“一步即断线”的限制。首步成功时消耗额度，
// 目标移动时先按剩余步数重算；换层、换敌或自身偏离路线使整次计划失效。
/datum/z121_ai_fight/proc/rest_escape_matches(turf/origin, turf/tile, turf/target)
	if(!length(rest_escape_path) || !recovering_stamina || !is_admin_pilot() || is_searching() || !target || enemy?.loc != target)
		return FALSE
	if(origin != rest_escape_from || target != rest_escape_target || tile != rest_escape_path[1] || vision_revision != rest_escape_revision || world.time > rest_escape_until)
		return FALSE
	return length(rest_escape_path) == rest_escape_length ? rest_cut_ready() : rest_step_used

// 已经挥出的攻击有硬期限。最后一步必须早于结算至少一拍，连走途中仍要复核。
/datum/z121_ai_fight/proc/rest_escape_deadline()
	if(primary_foe?.live_swing())
		return primary_foe.swing_ends - world.tick_lag
	if(committed_threat() && !isnull(observed_swing_at))
		var/datum/intent/strike = observed_intent?.resolve()
		if(strike && observed_swing_at + strike.swingdelay > world.time)
			return observed_swing_at + strike.swingdelay - world.tick_lag
	return INFINITY

// 逐层展开，任一层能完全断线就不再向远处搜。同层优先早到、有反击线的出口。
// 节奏预测只用来排序，不把预计来招视作已经命中。
/datum/z121_ai_fight/proc/plan_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, datum/intent/ours, list/shooters, list/visible, shots, risk, walk_only, remaining, taken, deadline)
	var/list/routes = list()
	var/list/delays = list()
	routes[origin] = list()
	delays[origin] = 0
	var/list/best
	var/best_score = -INFINITY
	var/turf/side
	var/angle = parry_angle(get_dir(target, origin))
	var/can_cut = taken || rest_cut_ready()
	for(var/index = 1, index <= length(routes), index++)
		var/turf/from = routes[index]
		var/list/path_here = routes[from]
		if((best && length(path_here) >= length(best)) || (index > 1 && TICK_CHECK))
			break
		for(var/direction in GLOB.alldirs)
			var/turf/tile = get_step(from, direction)
			if(!tile || tile == origin)
				continue
			var/list/earlier = routes[tile]
			if(earlier && length(earlier) <= length(path_here))
				continue
			if(!rest_escape_edge(from, tile, shooters, visible, shots, risk))
				continue
			if(rest_clearance(tile, reach, longest))
				if(!can_cut)
					continue
				var/score = -delays[from] - get_dist(tile, target)
				if(rhythm_expected_at > world.time && world.time + delays[from] >= rhythm_expected_at)
					score -= 100
				if(ours && attack_lane_clear(tile, target, ours))
					score += 4
				if(score > best_score)
					best_score = score
					best = path_here + tile
				continue
			if(from == origin && deadline == INFINITY && !walk_only && !rest_shifted && ours && get_dist(tile, target) == get_dist(origin, target) && attack_lane_clear(tile, target, ours))
				var/new_angle = parry_angle(get_dir(target, tile))
				if(new_angle > angle)
					side = tile
					angle = new_angle
			if(!can_cut || best || length(path_here) + 1 >= remaining || get_dist(tile, target) < get_dist(origin, target))
				continue
			var/elapsed = delays[from] + angle_interval(from, tile)
			if(world.time + elapsed > deadline || (earlier && delays[tile] <= elapsed))
				continue
			routes[tile] = path_here + tile
			delays[tile] = elapsed
	if(best)
		rest_escape_path = best
		rest_escape_length = taken + length(best)
		rest_escape_revision = vision_revision
		rest_escape_until = world.time
		if(taken)
			rest_escape_totals["剩余步数改道"]++
	else if(taken)
		reset_rest_escape()
	return side

// 代打使用客户端视锥。已见退路全部不合用才真的转身，只认本拍看清的相邻格。
// 先恢复面向和正面预警再提交步行，不沿盲区推算第二格，也不在转身中选招。
/datum/z121_ai_fight/proc/inspect_rest_rear(turf/origin, turf/target, reach, datum/intent/longest)
	if(!is_admin_pilot() || !rest_cut_ready() || pawn_rear_check_at > world.time || (!isnull(rest_rear_round) && rest_rear_round == incoming_sequence))
		return FALSE
	if(is_blind(fighter) || fighter.confused || has_secondary_threat() || enemy_attack_pending() || attack_unresolved() || reactive_guard_ref?.resolve() || !can_turn_to_look())
		return FALSE
	if((hand_ready() && rest_reply_opening()) || (world.time < rhythm_expected_at && rhythm_expected_at <= world.time + 0.3 SECONDS))
		return FALSE
	var/turf/behind = get_step(origin, turn(fighter.dir, 180))
	if(!behind || in_fight_cone(behind) || get_dist(behind, target) <= get_dist(origin, target) || pawn_ground_danger(behind))
		return FALSE
	if(!turn_pawn_to(behind, "代打回看退路"))
		return FALSE
	pawn_rear_check_at = world.time + 2 SECONDS
	rest_rear_round = incoming_sequence
	rest_escape_totals["回看盲区"]++
	refresh_warnings(observe_only = TRUE)
	var/clear = sees(behind) && !pawn_ground_danger(behind) && tactical_step(origin, behind) && rest_walk_edge(origin, behind) && !phalanx_front[behind]
	if(warned_turfs[origin] || known_trap_on(origin))
		react_to_warnings()
		clear = FALSE
	if(QDELETED(src) || QDELETED(fighter) || !pilot_can_act() || fighter.loc != origin)
		return FALSE
	face_last_contact()
	if(QDELETED(src) || !pilot_can_act() || is_searching())
		return FALSE
	refresh_warnings(observe_only = TRUE)
	if(!clear || target != last_seen_tile || !rest_cut_ready() || pawn_ground_danger(behind) || warned_turfs[origin] || !rest_clearance(behind, reach, longest))
		return FALSE
	rest_escape_totals["发现背后出口"]++
	rest_escape_path = list(behind)
	rest_escape_length = 1
	return TRUE

/datum/z121_ai_fight/proc/try_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, datum/intent/ours, list/shooters, list/visible, walk_only)
	if(rest_escape_check == world.time && origin == rest_escape_from && target == rest_escape_target)
		return FALSE
	var/shots = ranged_exposure(origin, shooters, visible)
	var/risk = group_exposure(origin)
	var/turf/step
	var/remaining = 3
	var/taken = 0
	var/deadline = rest_escape_deadline()
	if(length(rest_escape_path))
		if(origin != rest_escape_from || vision_revision != rest_escape_revision || world.time > rest_escape_until || !rest_step_used)
			reset_rest_escape()
		else
			// 同一敌人追上或临时封路时可以改道，但只能花掉本次计划原有的余步。
			var/valid_route = target == rest_escape_target
			var/turf/from = origin
			var/arrival = world.time
			for(var/turf/tile as anything in rest_escape_path)
				if(!valid_route || arrival > deadline || !rest_escape_edge(from, tile, shooters, visible, shots, risk))
					valid_route = FALSE
					break
				arrival += angle_interval(from, tile)
				from = tile
			if(!valid_route || !rest_clearance(from, reach, longest))
				remaining = length(rest_escape_path)
				taken = rest_escape_length - remaining
	if(taken || (!length(rest_escape_path) && (rest_cut_ready() || (!walk_only && !rest_shifted))))
		step = plan_rest_escape(origin, target, reach, longest, ours, shooters, visible, shots, risk, walk_only, remaining, taken, deadline)
	if(!step && !length(rest_escape_path) && !walk_only && !length(shooters) && !taken)
		inspect_rest_rear(origin, target, reach, longest)
		if(step_consumed_turn(origin) || !pilot_can_act())
			return TRUE
	rest_escape_check = world.time
	rest_escape_from = origin
	rest_escape_target = target
	var/left = length(rest_escape_path)
	if(left)
		step = rest_escape_path[1]
	if(!step)
		var/blocked = taken || rest_cut_ready()
		defensive_observation(blocked ? "无安全出口" : "等待新交锋", TRUE)
		if(blocked && (isnull(rest_escape_blocked) || rest_escape_blocked != incoming_sequence))
			rest_escape_blocked = incoming_sequence
			rest_escape_totals["无路可走"]++
			rest_obstacle("无安全断线或换角位置")
			if(isnull(rest_blocked_at))
				rest_blocked_at = world.time
		return FALSE
	defensive_observation(null, TRUE, !!left)
	var/purpose = !left ? "回气换角" : (rest_escape_length == 1 ? "一步断线" : "连续断线")
	var/size = rest_escape_length
	var/moved = move_one(step, purpose = purpose)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(!moved || fighter.loc != step)
		if(left && left == size && (isnull(rest_escape_rejected) || rest_escape_rejected != incoming_sequence))
			rest_escape_rejected = incoming_sequence
			rest_escape_totals["首步未完成"]++
			dummy_record?.event("代打避击", "[size]步路线首步未完成")
		reset_rest_escape()
		// 斜移被临时阻挡时，原生可能只走完一格。不能把真实位移当成重试许可。
		if(fighter.loc != origin && recovering_stamina)
			if(left)
				rest_step_used = TRUE
				rest_retreat_target = is_searching() ? null : target
				defensive_cutoff = incoming_sequence
			else
				rest_shifted = TRUE
				rest_shift_round = incoming_sequence
		defensive_observation("移动未完成", TRUE, !!left)
		return step_consumed_turn(origin)
	if(left)
		rest_escape_totals["实际步数"]++
		if(left == size)
			rest_escape_totals["启动次数"]++
			rest_escape_totals["启动[size]步路线"]++
			dummy_record?.event("代打避击", "启动[size]步路线")
		if(left == 1)
			rest_escape_totals[size == 1 ? "一步脱困" : (size == 2 ? "两步脱困" : "三步脱困")]++
			rest_escape_totals["成功断线"]++
		if(length(rest_escape_path))
			rest_escape_path.Cut(1, 2)
			rest_escape_from = step
			rest_escape_until = max(world.time, movement_ready_at()) + 0.5 SECONDS
			if(length(rest_escape_path))
				move_requested = TRUE
	return TRUE

/datum/z121_ai_fight/proc/rest_route_step(walk_only = FALSE, escape_only = FALSE)
	if(!recovering_stamina || !last_seen_tile || is_searching() || evading || warned_turfs[fighter.loc] || !switch_to_walk())
		return !escape_only
	if(!has_control() || is_searching() || !can_walk_for_combat() || fighter.pulledby || fighter.pulling || world.time < special_recovery_until)
		if(length(rest_escape_path))
			reset_rest_escape()
		defensive_observation("受控或动作未结束")
		return !escape_only
	if(world.time < movement_ready_at())
		defensive_observation("移动冷却")
		move_requested = TRUE
		return !escape_only || length(rest_escape_path)
	var/turf/origin = fighter.loc
	var/turf/target = last_seen_tile
	var/datum/intent/ours = rest_contact_intent()
	var/in_range = ours && attack_lane_clear(origin, target, ours)
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/exposed = !targeting_disabled() && !rest_clearance(origin, reach, longest)
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	if(length(shooters) && try_rest_cover(shooters, visible, !exposed && !escape_only))
		return TRUE
	if(is_admin_pilot())
		if(exposed)
			return try_rest_escape(origin, target, reach, longest, ours, shooters, visible, walk_only) || !escape_only
		if(length(rest_escape_path))
			reset_rest_escape()
	if(escape_only)
		return FALSE
	if(!in_range && ours && !walk_only && !enemy_attack_pending() && rest_retreat_target != target && !exposed)
		approach(ours)
		return TRUE
	if(!exposed)
		finish_blocked_wait()
		return TRUE
	var/allow_cut = rest_cut_ready()
	var/turf/cut
	var/turf/side
	var/distance = get_dist(origin, target)
	var/angle = parry_angle(get_dir(target, origin))
	var/risk = group_exposure(origin)
	var/shots = ranged_exposure(origin, shooters, visible)
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(!tactical_step(origin, tile) || !rest_walk_edge(origin, tile))
			continue
		if(group_exposure(tile) > risk || ranged_exposure(tile, shooters, visible) > shots)
			continue
		var/lane = ours && attack_lane_clear(tile, target, ours)
		if(rest_clearance(tile, reach, longest))
			cut = tile
			if(allow_cut && lane)
				break
			continue
		if(!walk_only && !rest_shifted && lane && get_dist(tile, target) <= distance && parry_angle(get_dir(target, tile)) > angle)
			side = tile
	var/reason = !cut ? "无安全出口" : (allow_cut ? null : "等待新交锋")
	defensive_observation(reason, TRUE, !!cut)
	if(!allow_cut)
		cut = null
	if(cut || side)
		if(move_one(cut || side, purpose = cut ? "一步断线" : "回气换角") || step_consumed_turn(origin))
			return TRUE
		defensive_observation("移动未完成", TRUE, !!cut)
	if(allow_cut && !walk_only && check_rear_ground("一步断线"))
		return TRUE
	if(!in_range && !walk_only && ours && !enemy_attack_pending() && target != rest_retreat_target)
		approach(ours)
		return TRUE
	if(allow_cut && !walk_only && hand_ready())
		rest_obstacle("无安全断线或换角位置")
		if(isnull(rest_blocked_at))
			rest_blocked_at = world.time
	return TRUE

// 只有近期确实飞向自己的来弹才允许连续找掩体。单纯持弓和反复拉弓不算。
/datum/z121_ai_fight/proc/try_rest_cover(list/contacts, list/visible, can_hold)
	var/in_cover = FALSE
	for(var/mob/living/shooter as anything in contacts)
		var/datum/z121_ranged_contact/contact = contacts[shooter]
		if(isnull(contact.last_threat_at) || world.time > contact.last_threat_at + 1 SECONDS)
			continue
		if(ranged_sheltered(fighter.loc, shooter, contact, visible))
			in_cover = TRUE
			continue
		var/list/route = ranged_entry_route(shooter, contacts, visible, possible_weapon_impacts(), null, TRUE)
		if(!length(route))
			continue
		var/turf/step = route[1]
		var/turf/origin = fighter.loc
		if(!move_one(step, urgent = TRUE, purpose = "来弹掩体") || QDELETED(src))
			return QDELETED(src) || !is_admin_pilot() || step_consumed_turn(origin)
		if(fighter.loc == step && length(route) == 1)
			ranged_rest_origin = step
			switch_ranged_rest("掩体")
			ranged_count("回气抵达掩体")
		return TRUE
	// 不在刚躲过来弹的下一拍走回射线。射手停火、失去视野或近战威胁追上时立即重评。
	return can_hold && in_cover
