// 回气只走到能断线的第一格，不另寻远处休息点。实招与地形紧急撤离另行判断。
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
	var/rest_escape_seen_at
	var/rest_escape_reason
	var/rest_rear_failure
	var/rest_rear_suppressed = FALSE
	var/list/rest_escape_totals = list(
		"启动次数" = 0, "启动1步路线" = 0, "启动2步路线" = 0, "启动3步路线" = 0,
		"一步脱困" = 0, "两步脱困" = 0, "三步脱困" = 0, "实际步数" = 0, "成功断线" = 0,
		"剩余步数改道" = 0, "中途失效" = 0, "首步未完成" = 0, "部分位移" = 0, "无路可走" = 0, "回看盲区" = 0,
		"发现背后出口" = 0, "回看后移动" = 0, "避免重复回看" = 0, "回看后失联" = 0, "回看后放弃" = 0,
	)
	var/rest_blocked_at
	var/rest_blocked_time = 0
	var/conserve_until = 0
	var/conserved_actions = 0
	var/protected_fatigue
	var/protected_gains = 0

// 大师没有 dummy_level。不要放宽代打的资料读取权限，也不接管自主禁卫。
/datum/z121_ai_fight/proc/uses_rest_footwork()
	return !dummy_level?.basic && (uses_pawn_vision() || is_admin_pilot() || npc_pilot?.type == /datum/z121_npc_pilot)

/datum/z121_ai_fight/proc/rest_escape_priority()
	if(pilot_avoid_depletion())
		return TRUE
	return recovering_stamina && uses_rest_footwork() && (length(rest_escape_path) || fighter.max_stamina - fighter.stamina <= max(defense_reserve(0), 2 * recent_defense_cost()))

/datum/z121_ai_fight/proc/begin_rest_route()
	reset_rest_route()
	rest_shifted = FALSE
	rest_obstacles.Cut()
	switch_to_walk()

// 失联、换敌和撞停不能刷新本轮断线或低耐力还击额度。
/datum/z121_ai_fight/proc/reset_rest_route()
	reset_rest_escape()
	critical_holding = FALSE
	critical_hold_fatigue = null
	rest_last_retreat = null
	finish_blocked_wait()

// 已经走过第一步才算使用一次防守机会。清路线、重新观察、换敌都不能补发。
/datum/z121_ai_fight/proc/reset_rest_escape(reason = "交锋或控制状态变化")
	if(length(rest_escape_path) && length(rest_escape_path) < rest_escape_length)
		rest_escape_totals["中途失效"]++
		dummy_record?.event("回气断线中止", "[reason]，余 [length(rest_escape_path)] 步")
	rest_escape_path = null
	rest_escape_seen_at = null
	rest_escape_from = null
	rest_escape_target = null
	rest_escape_blocked = null

/datum/z121_ai_fight/proc/rest_escape_metrics()
	return rest_escape_totals.Copy()

/datum/z121_ai_fight/proc/finish_blocked_wait()
	if(!isnull(rest_blocked_at))
		rest_blocked_time += world.time - rest_blocked_at
		rest_blocked_at = null

/datum/z121_ai_fight/proc/note_rest_move(urgent, purpose, turf/from, turf/landing, turf/contact)
	finish_blocked_wait()
	if(length(rest_escape_path) && (urgent || (purpose != "一步断线" && purpose != "连续断线")))
		reset_rest_escape(urgent ? "紧急规避" : "改变移动目的")
	// 以实际格距复核所有主动步行，避免只统计已经通过一次性校验的断线指令。
	if(!urgent && contact && purpose != "拾回武器" && purpose != "争夺增益" && purpose != "连续断线" && get_dist(landing, contact) > get_dist(from, contact))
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
	if(!targeting_disabled() && (tile == last_seen_tile || (longest ? attack_lane_clear(last_seen_tile, tile, longest, enemy, fighter) : last_seen_tile.Adjacent(tile, fighter))))
		return 0
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.seen_now && (tile == entry.sighting || entry.covers(src, tile)))
				return 0
	return reach

// 只约束未承诺的主动步。紧急避险和逐步复查的断线计划可以穿过受威胁格。
// 遇到斜移必须同时考虑两个正交子步，防止原生移动只完成前半步。
/datum/z121_ai_fight/proc/defer_rest_entry(turf/origin, turf/destination)
	if(!last_seen_tile || is_searching() || !uses_rest_footwork())
		return FALSE
	// 寻路期间可能刚被扣耐、尚未进入回气。正常余量无需额外查防具和射程。
	if(!recovering_stamina && fighter.max_stamina - fighter.stamina > recent_defense_cost(pilot_payment(BASE_PARRY_STAMINA_DRAIN + 5)))
		return FALSE
	var/critical = preserve_last_defense()
	if(!critical && !awaiting_defense_gain())
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN)
		switch_to_walk()
		return TRUE
	if(!can_observe_enemy(turn_cache_valid() ? turn_view() : null) || enemy.loc != last_seen_tile)
		return TRUE
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/safe = rest_clearance(origin, reach, longest)
	if(worsens_rest_exposure(origin, destination, safe, reach, longest))
		return hold_defense_line(critical)
	if(origin.x != destination.x && origin.y != destination.y)
		if(worsens_rest_exposure(origin, locate(origin.x, destination.y, origin.z), safe, reach, longest) || worsens_rest_exposure(origin, locate(destination.x, origin.y, origin.z), safe, reach, longest))
			return hold_defense_line(critical)
	return FALSE

/datum/z121_ai_fight/proc/worsens_rest_exposure(turf/origin, turf/step, safe, reach, datum/intent/longest)
	if(!step)
		return TRUE
	if(rest_clearance(step, reach, longest))
		return FALSE
	return safe || get_dist(step, last_seen_tile) < get_dist(origin, last_seen_tile) || group_exposure(step) > group_exposure(origin)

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
	if(!length(rest_escape_path) || !recovering_stamina || !uses_rest_footwork() || is_searching() || !target || enemy?.loc != target)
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

// 回看只采样本拍实际看到的地形。背向对手期间不用 tactical_step，避免重新读取对手位置、意图或朝向。
/datum/z121_ai_fight/proc/observed_rear_step(turf/from, turf/tile)
	if(!pawn_floor_seen(tile) || pawn_ground_danger(tile) || phalanx_front[tile] || !rest_walk_edge(from, tile))
		return FALSE
	if(!from.z121_fight_path_step(fighter, tile, null) || (locate(/mob/living) in tile))
		return FALSE
	return TRUE

// 逐层展开，最短的安全出口优先。同层比较到达时间与回击机会，节奏预测不代替实际出手期限。
/datum/z121_ai_fight/proc/plan_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, datum/intent/ours, list/shooters, list/visible, shots, risk, walk_only, remaining, taken, deadline, looking = FALSE)
	var/list/routes = list()
	var/list/delays = list()
	routes[origin] = list()
	delays[origin] = 0
	var/list/best
	var/best_score = -INFINITY
	var/turf/side
	var/angle = looking ? 0 : parry_angle(get_dir(target, origin))
	var/can_cut = taken || rest_cut_ready()
	var/list/directions = looking ? GLOB.cardinals : GLOB.alldirs
	var/distance = get_dist(origin, target)
	var/slow = world.time > deadline
	var/unsafe = FALSE
	var/short = FALSE
	for(var/index = 1, index <= length(routes) && world.time <= deadline, index++)
		var/turf/from = routes[index]
		var/list/path_here = routes[from]
		if((best && length(path_here) >= length(best)) || (index > 1 && TICK_CHECK))
			break
		for(var/direction in directions)
			var/turf/tile = get_step(from, direction)
			if(!tile || tile == origin || tile == target)
				continue
			var/list/earlier = routes[tile]
			if(earlier && length(earlier) <= length(path_here))
				continue
			if(pawn_ground_danger(tile) || phalanx_front[tile])
				unsafe = TRUE
				continue
			if(looking)
				if(!observed_rear_step(from, tile))
					continue
			else if(!rest_escape_edge(from, tile, shooters, visible, shots, risk))
				continue
			// 背向时只用刚才见到的位置、射程。回正后还会按实际攻击线复核。
			var/clear = looking ? get_dist(tile, target) > reach : rest_clearance(tile, reach, longest)
			if(clear)
				if(!can_cut)
					continue
				var/score = -delays[from] - get_dist(tile, target)
				if(rhythm_expected_at > world.time && world.time + delays[from] >= rhythm_expected_at)
					score -= 100
				if(!looking && ours && attack_lane_clear(tile, target, ours))
					score += 4
				if(score > best_score)
					best_score = score
					best = path_here + tile
				continue
			if(from == origin)
				short = TRUE
				if(!looking && deadline == INFINITY && !walk_only && !rest_shifted && get_dist(tile, target) <= distance)
					var/lane = ours && attack_lane_clear(tile, target, ours)
					var/new_angle = parry_angle(get_dir(target, tile))
					if((lane && (new_angle > angle || !attack_lane_clear(origin, target, ours))) || group_exposure(tile) < risk || ranged_exposure(tile, shooters, visible) < shots)
						side = tile
						angle = max(angle, new_angle)
			if(!can_cut || best || length(path_here) + 1 >= remaining || get_dist(tile, target) < distance)
				continue
			var/elapsed = delays[from] + angle_interval(from, tile)
			// 第一步执行前会恢复正面，不能把回看方向当作步行朝向。
			if(looking && from == origin && fighter.dir == direction)
				elapsed += 0.2 SECONDS
			if(world.time + elapsed > deadline || (looking && elapsed > 2 SECONDS))
				slow = TRUE
				continue
			if(earlier && delays[tile] <= elapsed)
				continue
			routes[tile] = path_here + tile
			delays[tile] = elapsed
	if(best)
		rest_escape_path = best
		rest_escape_length = taken + length(best)
		rest_escape_revision = vision_revision
		rest_escape_until = world.time
		rest_escape_seen_at = looking ? world.time : null
		if(taken)
			rest_escape_totals["剩余步数改道"]++
		return
	rest_escape_reason = slow ? "结算前来不及" : (short ? "一步不足且无安全短路" : (unsafe ? "出口有危险" : "地形或通行受阻"))
	if(taken)
		reset_rest_escape(rest_escape_reason)
	return side

// 只在邻近已见出口或威胁位置改变时重试。交锋编号和回看冷却均不能单独解除失败记忆。
/datum/z121_ai_fight/proc/rear_exit_context(turf/origin, turf/target, reach, list/visible)
	var/exits = 0
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(tile && tile != target && chase_tile_visible(tile, visible) && observed_rear_step(origin, tile))
			exits |= direction
	return "[REF(origin)]/[REF(target)]/[reach]/[fighter.dir]/[exits]"

// 一次同步地形采样。转回最后目击方向后才复核接触，不把自己暂时背向敌人视作敌人消失。
/datum/z121_ai_fight/proc/inspect_rest_rear(turf/origin, turf/target, reach, list/visible)
	if((!uses_pawn_vision() && !is_admin_pilot()) || !rest_cut_ready() || pawn_rear_check_at > world.time)
		return
	if(is_blind(fighter) || fighter.confused || has_secondary_threat() || enemy_attack_pending() || attack_unresolved() || reactive_guard_ref?.resolve() || !can_turn_to_look())
		return
	if((hand_ready() && rest_reply_opening()) || (world.time < rhythm_expected_at && rhythm_expected_at <= world.time + 0.3 SECONDS))
		return
	var/turf/behind = get_step(origin, turn(fighter.dir, 180))
	if(!behind || in_fight_cone(behind) || get_dist(behind, target) <= get_dist(origin, target) || pawn_ground_danger(behind))
		return
	var/context = rear_exit_context(origin, target, reach, visible)
	if(rest_rear_failure == context)
		if(!rest_rear_suppressed)
			rest_rear_suppressed = TRUE
			rest_escape_totals["避免重复回看"]++
		return
	var/revision = vision_revision
	var/control = control_revision
	var/mob/living/opponent = enemy
	if(!turn_pawn_to(behind, "回看退路"))
		return
	pawn_rear_check_at = world.time + 2 SECONDS
	rest_escape_totals["回看盲区"]++
	rest_rear_failure = context
	rest_rear_suppressed = FALSE
	dummy_record?.event("核对退路", "回看 [get_direction_display(get_dir(origin, behind))]，当前 [get_dist(origin, target)] 格，对方射程 [reach] 格")
	refresh_warnings(observe_only = TRUE, rear_check = TRUE)
	if(QDELETED(src) || QDELETED(fighter) || fighter.loc != origin || control_revision != control || !pilot_can_act())
		return TRUE
	var/danger = pawn_ground_danger(origin)
	if(!danger && revision == vision_revision && enemy == opponent && !is_searching())
		plan_rest_escape(origin, target, reach, null, null, null, null, 0, 0, TRUE, 3, 0, INFINITY, looking = TRUE)
	if(revision == vision_revision && enemy == opponent && !is_searching())
		face_last_contact()
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(danger && control_revision == control && pilot_can_act())
		rest_escape_totals["回看后放弃"]++
		dummy_record?.event("放弃退路", "身后出现紧急威胁")
		respond_to_warnings(under_warning)
		return TRUE
	if(is_searching() || revision != vision_revision || enemy != opponent)
		rest_escape_totals["回看后失联"]++
		reset_rest_escape("回看后失联或换敌")
		return TRUE
	refresh_warnings(observe_only = TRUE)
	if(pawn_ground_danger(origin))
		reset_rest_escape("回看发现紧急危险")
		rest_escape_totals["回看后放弃"]++
		respond_to_warnings(under_warning)
		return TRUE
	if(!length(rest_escape_path) || !has_control() || control_revision != control || fighter.loc != origin || target != last_seen_tile || !rest_cut_ready() || enemy_attack_pending())
		rest_escape_totals["回看后放弃"]++
		dummy_record?.event("放弃退路", length(rest_escape_path) ? "回看后战况变化" : rest_escape_reason)
		reset_rest_escape("回看后战况变化")
		return
	rest_escape_totals["发现背后出口"]++

// 路线可以比当下看到的更长，但未知格不能用来接着寻路。每拍只向实际可见或刚核实的下一格提交。
/datum/z121_ai_fight/proc/rest_route_problem(turf/origin, turf/target, reach, datum/intent/longest, list/shooters, list/visible, shots, risk, deadline)
	if(target != rest_escape_target)
		return "目标移动"
	var/turf/from = origin
	var/arrival = world.time
	for(var/turf/tile as anything in rest_escape_path)
		if(arrival > deadline)
			return "结算前来不及"
		if(!tile || tile.z != origin.z || pawn_ground_danger(tile) || phalanx_front[tile])
			return "路线出现危险"
		var/remembered = !isnull(rest_escape_seen_at) && (!chase_tile_visible(tile, visible) || (from != origin && !chase_tile_visible(from, visible)))
		if(remembered)
			if(arrival > rest_escape_seen_at + 2 SECONDS || ISDIAGONALDIR(get_dir(from, tile)))
				return "退路记忆过期"
			if(group_exposure(tile) > risk || ranged_exposure(tile, shooters, visible) > shots || enters_charge_lane(from, tile, visible) || steps_into_swing(from, tile))
				return "退路受到威胁"
			if(from == origin && (!rest_escape_matches(origin, tile, target) || (uses_pawn_vision() && !pawn_memory_edge(origin, tile))))
				return "相邻落点失效"
		else if(!rest_escape_edge(from, tile, shooters, visible, shots, risk))
			return "地形或通行受阻"
		arrival += angle_interval(from, tile)
		from = tile
	if(!rest_clearance(from, reach, longest))
		return "终点仍在攻击线内"

/datum/z121_ai_fight/proc/try_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, datum/intent/ours, list/shooters, list/visible, walk_only)
	// 省耐分支会先试撤离、再看反击。无论拒绝、改道或重置路线，本拍只规划和提交一次。
	if(rest_escape_check == world.time)
		return FALSE
	rest_escape_check = world.time
	var/shots = ranged_exposure(origin, shooters, visible)
	var/risk = group_exposure(origin)
	var/turf/step
	var/remaining = 3
	var/taken = 0
	var/deadline = rest_escape_deadline()
	rest_escape_reason = null
	if(length(rest_escape_path))
		if(origin != rest_escape_from || vision_revision != rest_escape_revision || world.time > rest_escape_until || !rest_step_used)
			reset_rest_escape("离开预定落点或路线过期")
		else
			var/problem = rest_route_problem(origin, target, reach, longest, shooters, visible, shots, risk, deadline)
			if(problem)
				remaining = length(rest_escape_path)
				taken = rest_escape_length - remaining
				dummy_record?.event("复核退路", "[problem]，最多改道 [remaining] 步")
	if(taken || (!length(rest_escape_path) && (rest_cut_ready() || (!walk_only && !rest_shifted))))
		step = plan_rest_escape(origin, target, reach, longest, ours, shooters, visible, shots, risk, walk_only, remaining, taken, deadline)
	if(!step && !length(rest_escape_path) && !walk_only && !length(shooters) && !taken && deadline == INFINITY)
		if(inspect_rest_rear(origin, target, reach, visible))
			return TRUE
		if(step_consumed_turn(origin) || !has_control() || last_seen_tile != target || pawn_ground_danger(origin))
			return TRUE
	rest_escape_from = origin
	rest_escape_target = target
	if(!isnull(rest_escape_seen_at) && rest_escape_seen_at == world.time && length(rest_escape_path))
		var/problem = rest_route_problem(origin, target, reach, longest, shooters, turn_view(), shots, risk, rest_escape_deadline())
		if(problem)
			rest_escape_reason = problem
			rest_escape_totals["回看后放弃"]++
			dummy_record?.event("放弃退路", problem)
			reset_rest_escape(problem)
	var/left = length(rest_escape_path)
	if(left)
		step = rest_escape_path[1]
	if(!step)
		var/blocked = taken || rest_cut_ready()
		var/reason = blocked ? (rest_escape_reason || "无安全出口") : "等待新交锋"
		note_rest_hold(reason)
		defensive_observation(reason, TRUE)
		if(blocked && (isnull(rest_escape_blocked) || rest_escape_blocked != incoming_sequence))
			rest_escape_blocked = incoming_sequence
			rest_escape_totals["无路可走"]++
			rest_obstacle(reason)
			if(isnull(rest_blocked_at))
				rest_blocked_at = world.time
		return FALSE
	defensive_observation(null, TRUE, !!left)
	var/purpose = !left ? "回气换角" : (rest_escape_length == 1 ? "一步断线" : "连续断线")
	var/size = rest_escape_length
	var/list/plan = rest_escape_path
	var/looked = !isnull(rest_escape_seen_at) && left == size
	var/revision = vision_revision
	var/moved = move_one(step, purpose = purpose)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(!moved || fighter.loc != step)
		if(left && left == size && (isnull(rest_escape_rejected) || rest_escape_rejected != incoming_sequence))
			rest_escape_rejected = incoming_sequence
			rest_escape_totals["首步未完成"]++
			dummy_record?.event("回气避击", "[size]步路线首步未完成")
		if(looked)
			rest_escape_totals["回看后放弃"]++
		if(rest_escape_path == plan)
			reset_rest_escape("移动未完成")
		// 原生斜移可能只完成一个正交子步。按实际位移扣机会，不把未到达的终点记为脱困。
		if(fighter.loc != origin && recovering_stamina)
			if(left)
				rest_step_used = TRUE
				rest_retreat_target = is_searching() ? null : target
				defensive_cutoff = incoming_sequence
				rest_escape_totals["部分位移"]++
			else
				rest_shifted = TRUE
				rest_shift_round = incoming_sequence
		note_rest_hold("移动未完成")
		defensive_observation("移动未完成", TRUE, !!left)
		return TRUE
	if(!left)
		return TRUE
	rest_escape_totals["实际步数"]++
	if(left == size)
		if(looked)
			rest_escape_totals["回看后移动"]++
		rest_escape_totals["启动次数"]++
		rest_escape_totals["启动[size]步路线"]++
		dummy_record?.event("回气避击", "[looked ? "回看后" : "攻击线内"]启动 [size] 步路线")
	// 移动回调可能已经触发真正失联或中止会话。记录实际一步，不重建已取消的计划。
	if(rest_escape_path != plan || revision != vision_revision || is_searching() || !has_control())
		if(left == size)
			rest_escape_totals["中途失效"]++
			dummy_record?.event("回气断线中止", "首步后失联或控制中断")
		if(rest_escape_path == plan)
			reset_rest_escape("移动后失联或控制中断")
		return TRUE
	if(last_seen_tile == target && rest_clearance(step, reach, longest))
		var/count = size - left + 1
		note_defensive_landing(origin, step, target, purpose, revision)
		rest_escape_totals[count == 1 ? "一步脱困" : (count == 2 ? "两步脱困" : "三步脱困")]++
		rest_escape_totals["成功断线"]++
		dummy_record?.event("回气断线", "[count] 步已脱险，距离 [get_dist(step, target)] 格")
		rest_escape_path = null
		reset_rest_escape()
	else if(left > 1)
		rest_escape_path.Cut(1, 2)
		rest_escape_from = step
		rest_escape_until = max(world.time, movement_ready_at()) + 0.5 SECONDS
		move_requested = TRUE
	else
		if(size == 1)
			rest_escape_totals["中途失效"]++
			dummy_record?.event("回气断线中止", "到达后仍有威胁")
		reset_rest_escape("落点仍有威胁")
	return TRUE

/datum/z121_ai_fight/proc/rest_route_step(walk_only = FALSE, escape_only = FALSE)
	if(!recovering_stamina || !last_seen_tile || is_searching() || evading || warned_turfs[fighter.loc] || !switch_to_walk())
		return !escape_only
	if(!has_control() || is_searching() || !can_walk_for_combat() || fighter.pulledby || fighter.pulling || world.time < special_recovery_until || fighter.doing || attack_unresolved())
		if(length(rest_escape_path))
			reset_rest_escape("受控或动作未结束")
		note_rest_hold("受控或动作未结束")
		defensive_observation("受控或动作未结束")
		return !escape_only
	if(world.time < movement_ready_at())
		defensive_observation("移动冷却")
		move_requested = TRUE
		return !escape_only || (length(rest_escape_path) && !committed_threat())
	var/turf/origin = fighter.loc
	var/turf/target = last_seen_tile
	var/datum/intent/ours = rest_contact_intent()
	var/in_range = ours && attack_lane_clear(origin, target, ours)
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/exposed = !rest_clearance(origin, reach, longest)
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	if(length(shooters) && try_rest_cover(shooters, visible, !exposed && !escape_only))
		return TRUE
	if(uses_rest_footwork())
		if(exposed)
			if(try_rest_escape(origin, target, reach, longest, ours, shooters, visible, walk_only))
				return TRUE
			// 对方主动退出短兵射程后，找不到出口也要能步行接敌。自己刚退开的距离不能立刻走回去。
			if(!escape_only && !walk_only && !in_range && ours && rest_retreat_target != target && !enemy_attack_pending() && !has_secondary_threat() && (first_chase_step() || retreating_enemy()))
				var/critical = preserve_last_defense()
				if(critical || awaiting_defense_gain())
					return hold_defense_line(critical)
				approach(ours)
			return !escape_only
		if(length(rest_escape_path))
			reset_rest_escape("已经脱离攻击线")
	if(escape_only)
		return FALSE
	// 在射程外一格守住已争取的恢复窗口。对方真正拉远后仍可步行跟进。
	if(uses_rest_footwork() && !exposed && !in_range && !targeting_disabled() && get_dist(origin, target) <= reach + 1)
		var/critical = preserve_last_defense()
		if(critical || awaiting_defense_gain())
			return hold_defense_line(critical)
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
			return QDELETED(src) || !uses_rest_footwork() || step_consumed_turn(origin)
		if(fighter.loc == step && length(route) == 1)
			ranged_rest_origin = step
			switch_ranged_rest("掩体")
			ranged_count("回气抵达掩体")
		return TRUE
	// 不在刚躲过来弹的下一拍走回射线。射手停火、失去视野或近战威胁追上时立即重评。
	return can_hold && in_cover
