// 回气先脱离当前攻击线，再根据追击速度、走位冷却和自然回耐时间决定是否继续拉距。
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
	var/rest_escape_control
	var/rest_escape_until
	var/rest_escape_length
	var/rest_escape_walked = 0
	var/rest_search_incomplete = FALSE
	var/rest_escape_check
	// 只有本拍完整查过退路且仍然暴露，才允许评估原地还击。
	var/rest_no_exit_at
	var/rest_escape_blocked
	var/rest_escape_rejected
	var/rest_escape_seen_at
	var/rest_escape_looked = FALSE
	var/list/pending_melee_exit
	var/list/observed_melee_exit
	var/list/rest_side_visits
	var/turf/rest_side_target
	var/rest_escape_reason
	var/rest_route_recheck = FALSE
	var/turf/rest_buffer_tile
	var/turf/rest_detour_tile
	var/rest_rear_failure
	var/rest_rear_suppressed = FALSE
	var/list/rest_escape_totals = list(
		"启动次数" = 0, "启动1步路线" = 0, "启动2步路线" = 0, "启动3步路线" = 0, "启动4步及以上路线" = 0,
		"一步脱困" = 0, "两步脱困" = 0, "三步脱困" = 0, "四步及以上脱困" = 0, "实际步数" = 0, "成功断线" = 0,
		"脱险后加退" = 0, "绕行步数" = 0, "按目击续走" = 0,
		"剩余步数改道" = 0, "中途失效" = 0, "首步未完成" = 0, "部分位移" = 0, "无路可走" = 0, "回看盲区" = 0,
		"发现背后出口" = 0, "回看后移动" = 0, "避免重复回看" = 0, "回看后失联" = 0, "回看后放弃" = 0,
	)
	var/rest_blocked_at
	var/rest_blocked_time = 0
	var/conserve_until = 0
	var/conserved_actions = 0
	var/protected_fatigue
	var/protected_gains = 0

// 大师没有 dummy_level。不要放宽代打的资料读取权限。
/datum/z121_ai_fight/proc/uses_rest_footwork()
	return !dummy_level?.basic && (uses_pawn_vision() || is_admin_pilot() || npc_pilot?.type == /datum/z121_npc_pilot || npc_pilot?.type == /datum/z121_npc_pilot/z121_hell)

// 进阶陪练也使用回气步法，只有完整决策会主动寻找突破口。
/datum/z121_ai_fight/proc/uses_full_rest_tactics()
	return !dummy_level && uses_rest_footwork()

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
	clear_rest_pressure()
	pending_melee_exit = null
	observed_melee_exit = null
	rest_side_visits = null
	rest_side_target = null
	rest_buffer_tile = null
	critical_holding = FALSE
	critical_hold_fatigue = null
	rest_last_retreat = null
	finish_blocked_wait()

// 已经走过第一步才算使用一次防守机会。清路线、重新观察、换敌都不能补发。
/datum/z121_ai_fight/proc/reset_rest_escape(reason = "交锋或控制状态变化")
	rest_no_exit_at = null
	rest_detour_tile = null
	if(length(rest_escape_path) && rest_escape_walked)
		rest_escape_totals["中途失效"]++
		dummy_record?.event("回气断线中止", "[reason]，余 [length(rest_escape_path)] 步")
	rest_escape_path = null
	rest_escape_walked = 0
	rest_escape_seen_at = null
	rest_escape_looked = FALSE
	rest_escape_from = null
	rest_escape_target = null
	rest_escape_blocked = null
	rest_route_recheck = FALSE

// 完整 AI 在攻击线内可以继续找路，横向包抄、换敌或改握也可能让安全格重新暴露。
/datum/z121_ai_fight/proc/rest_exit_ready()
	if(rest_cut_ready())
		return TRUE
	if(recovering_stamina && uses_full_rest_tactics())
		return TRUE
	if(!recovering_stamina || !uses_rest_footwork() || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		return FALSE
	return !rest_step_used || (rest_chased_since_step && world.time <= rest_closing_at + 2 SECONDS)

/datum/z121_ai_fight/proc/rest_escape_metrics()
	return rest_escape_totals.Copy()

/datum/z121_ai_fight/proc/finish_blocked_wait()
	if(!isnull(rest_blocked_at))
		rest_blocked_time += world.time - rest_blocked_at
		rest_blocked_at = null

/datum/z121_ai_fight/proc/recent_rest_side(turf/tile, turf/target)
	return target == rest_side_target && !isnull(rest_side_visits?[tile]) && world.time <= rest_side_visits[tile] + 2 SECONDS

/datum/z121_ai_fight/proc/note_rest_move(urgent, purpose, turf/from, turf/landing, turf/contact)
	finish_blocked_wait()
	observed_melee_exit = null
	if(urgent && pending_melee_exit && (purpose == "规避挥击" || purpose == "避开兽击" || purpose == "脱离夹击"))
		if(pending_melee_exit["at"] == world.time && pending_melee_exit["origin"] == from && pending_melee_exit["from"] == landing)
			observed_melee_exit = pending_melee_exit
	pending_melee_exit = null
	// 只记实际到达的等距过渡步。退到安全格、对手换位或被推走后，旧路径不影响选路。
	var/lateral = contact && get_dist(landing, contact) == get_dist(from, contact)
	if(!lateral || contact != rest_side_target)
		rest_side_visits = null
		rest_side_target = contact
	if(lateral && (urgent || purpose == "连续断线" || purpose == "回气绕行" || purpose == "回气换角"))
		LAZYSET(rest_side_visits, from, world.time)
	if(length(rest_escape_path) && (urgent || (purpose != "一步断线" && purpose != "连续断线")))
		reset_rest_escape(urgent ? "紧急规避" : "改变移动目的")
	if(purpose == "回气加退" && landing == rest_buffer_tile && !urgent)
		rest_escape_totals["脱险后加退"]++
		rest_last_retreat = null
		rest_chased_since_step = FALSE
		rest_retreat_target = is_searching() ? null : contact
		return
	if(purpose == "回气绕行" && !urgent)
		rest_escape_totals["绕行步数"]++
		rest_last_retreat = null
		rest_side_steps++
		return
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
		rest_chased_since_step = FALSE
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
	if(!recovering_stamina && !critical && !awaiting_defense_gain())
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN)
		switch_to_walk()
		return TRUE
	if(!can_observe_enemy(turn_cache_valid() ? turn_view() : null) || enemy.loc != last_seen_tile)
		return TRUE
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/safe = rest_clearance(origin, reach, longest)
	var/blocked = worsens_rest_exposure(origin, destination, safe, reach, longest)
	if(origin.x != destination.x && origin.y != destination.y)
		if(worsens_rest_exposure(origin, locate(origin.x, destination.y, origin.z), safe, reach, longest) || worsens_rest_exposure(origin, locate(destination.x, origin.y, origin.z), safe, reach, longest))
			blocked = TRUE
	if(!blocked)
		return FALSE
	if(critical || awaiting_defense_gain())
		return hold_defense_line(critical)
	note_rest_hold("回气中不主动进入攻击线")
	return TRUE

/datum/z121_ai_fight/proc/worsens_rest_exposure(turf/origin, turf/step, safe, reach, datum/intent/longest)
	if(!step)
		return TRUE
	if(rest_clearance(step, reach, longest))
		return FALSE
	return safe || get_dist(step, last_seen_tile) < get_dist(origin, last_seen_tile) || group_exposure(step) > group_exposure(origin)

/datum/z121_ai_fight/proc/stamina_regen_due()
	if(fighter.stamina < 1 || fighter.climbing || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return null
	var/delay = 2 SECONDS
	if(HAS_TRAIT(fighter, TRAIT_APRICITY))
		switch(GLOB.tod)
			if("day", "dawn")
				delay = 1.3 SECONDS
			if("night", "dusk")
				delay = 1.6 SECONDS
	return fighter.last_fatigued + delay

/datum/z121_ai_fight/proc/rest_gain_near()
	var/due = stamina_regen_due()
	if(isnull(due))
		return FALSE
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
	// 已知的相邻格仍可能被临时挡住。改道时不能把刚复核失败的退路原样选回来。
	if(from == fighter.loc && !chase_tile_visible(tile, visible) && (tile.z121_automatic_transfer() || !from.z121_walk_edge(fighter, tile)))
		return FALSE
	if(group_exposure(tile) > risk || ranged_exposure(tile, shooters, visible) > shots)
		return FALSE
	return from.x == tile.x || from.y == tile.y || rest_diagonal_safe(from, tile, shooters, visible, shots)

// 只有本轮已选路线的下一格能绕过“一步即断线”的限制。首步成功时消耗额度，
// 目标移动时保留已走步数并重算；换层、换敌或自身偏离路线使整次计划失效。
/datum/z121_ai_fight/proc/rest_escape_matches(turf/origin, turf/tile, turf/target)
	if(!length(rest_escape_path) || !recovering_stamina || !uses_rest_footwork() || is_searching() || !target || enemy?.loc != target)
		return FALSE
	if(origin != rest_escape_from || target != rest_escape_target || tile != rest_escape_path[1] || vision_revision != rest_escape_revision || control_revision != rest_escape_control || world.time > rest_escape_until)
		return FALSE
	return rest_escape_walked ? rest_step_used : rest_exit_ready()

// 尚未脱险的过渡步只在本次选路内有效。它不授予后续任意后退或穿过预警的权限。
/datum/z121_ai_fight/proc/rest_detour_matches(turf/origin, turf/tile, turf/target)
	if(!tile || tile != rest_detour_tile || rest_escape_check != world.time || vision_revision != rest_escape_revision)
		return FALSE
	if(!recovering_stamina || !uses_full_rest_tactics() || is_searching() || length(rest_escape_path) || enemy_attack_pending())
		return FALSE
	if(origin != fighter.loc || origin != rest_escape_from || !target || target != rest_escape_target || target != enemy?.loc)
		return FALSE
	if(pawn_ground_danger(tile) || phalanx_front[tile] || get_dist(tile, target) < get_dist(origin, target))
		return FALSE
	var/reach = max(1, visible_enemy_reach())
	return !rest_clearance(origin, reach, rest_longest_intent(reach))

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

// 起步立即落地，后续格按前一步的实际冷却排序。只扩展已见地形，回看还受地面记忆期限限制。
/datum/z121_ai_fight/proc/plan_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, list/shooters, list/visible, shots, risk, walk_only, taken, deadline, looking = FALSE, probe_only = FALSE)
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/z121_evasion/start = new(origin, null, 0, 0, 0)
	frontier.Insert(start)
	var/list/delays = list()
	delays[origin] = 0
	var/datum/PathNode/best
	var/best_time = INFINITY
	var/best_quality = -INFINITY
	var/turf/side
	var/can_cut = taken || rest_exit_ready()
	var/full_rest = uses_full_rest_tactics()
	var/remaining = full_rest ? INFINITY : (taken ? length(rest_escape_path) : 3)
	var/can_detour = !looking && full_rest && deadline == INFINITY && !enemy_attack_pending()
	var/best_progress = 0
	var/best_delay = INFINITY
	var/side_failed = FALSE
	var/incomplete = FALSE
	var/list/directions = looking ? GLOB.cardinals : GLOB.alldirs
	var/distance = get_dist(origin, target)
	var/slow = world.time > deadline
	var/unsafe = FALSE
	var/short = FALSE
	while(length(frontier.L) && world.time <= deadline)
		var/datum/PathNode/z121_evasion/node = frontier.Pop()
		var/turf/from = node.source
		if(node.g > best_time)
			break
		if(node.g != delays[from])
			continue
		if(full_rest ? !retreat_search_available(deadline != INFINITY) : (from != origin && TICK_CHECK))
			incomplete = TRUE
			// 预算耗尽仍核对眼前的落点，不把没检查的方向当成死路。
			if(from != origin)
				break
		for(var/direction in directions)
			var/turf/tile = get_step(from, direction)
			if(!tile || tile == origin || tile == target || (!isnull(delays[tile]) && delays[tile] <= node.g))
				continue
			if(pawn_ground_danger(tile) || phalanx_front[tile])
				unsafe = TRUE
				continue
			if(looking)
				if(!observed_rear_step(from, tile))
					continue
			else if(!rest_escape_edge(from, tile, shooters, visible, shots, risk))
				continue
			var/turf/first = node.first_step || tile
			var/separation = get_dist(tile, target)
			// 回看时只用上一次目击的数据，转回后复核实际攻击线。
			if(looking ? separation > reach : rest_clearance(tile, reach, longest))
				if(!can_cut)
					continue
				var/quality = get_dist(first, target)
				if(full_rest && !looking)
					quality -= group_exposure(tile) + ranged_exposure(tile, shooters, visible)
					if(rest_retreat_failed(origin, first))
						quality -= 2
				// 一步能脱险或必须赶在来招前避开时，原路折返也有价值。否则让没有进展的
				// 折返多算一步，只影响选择，不改变实际到达时间或排除唯一的可行路线。
				var/priority = node.g
				if(!looking && deadline == INFINITY && from != origin && recent_rest_side(first, target) && group_exposure(first) >= risk && ranged_exposure(first, shooters, visible) >= shots)
					priority += angle_interval(origin, first)
				if(priority < best_time || (priority == best_time && (quality > best_quality || (quality == best_quality && node.nodes_traversed + 1 < best.nodes_traversed))))
					best_time = priority
					best_quality = quality
					best = new(tile, node, node.g, 0, node.nodes_traversed + 1)
				continue
			if(from == origin)
				short = TRUE
				if(!full_rest && !looking && deadline == INFINITY && !walk_only && !rest_shifted && separation == distance && (group_exposure(tile) < risk || ranged_exposure(tile, shooters, visible) < shots))
					side = tile
			// 找不到完整出口时，只走能增距或减轻暴露的路线，避免原地左右反复。
			if(can_detour && !best && separation >= distance)
				if(chase_tile_visible(first, visible) && (!recent_rest_side(first, target) || group_exposure(first) < risk || ranged_exposure(first, shooters, visible) < shots))
					var/gain = separation - distance
					if(group_exposure(tile) < risk || ranged_exposure(tile, shooters, visible) < shots)
						gain++
					var/failed = rest_retreat_failed(origin, first)
					if(gain > 0 && (gain > best_progress || (gain == best_progress && (failed != side_failed ? !failed : node.g < best_delay))))
						side = first
						best_progress = gain
						best_delay = node.g
						side_failed = failed
			if(!can_cut || node.g >= best_time || incomplete || separation < distance)
				continue
			// 记忆只能用作当前相邻出口，禁止从视锥外推演另一条路径。
			if(!looking && !chase_tile_visible(tile, visible))
				continue
			// 进阶陪练仍使用原有短路线，完整 AI 的上限取决于可达性与来招期限。
			if(node.nodes_traversed + 1 >= remaining)
				continue
			var/elapsed = node.g + angle_interval(from, tile)
			if(looking && from == origin && fighter.dir == direction)
				elapsed += 0.2 SECONDS
			if(elapsed > best_time || (!isnull(delays[tile]) && delays[tile] <= elapsed))
				continue
			if(world.time + elapsed > deadline || (looking && elapsed > 2 SECONDS))
				slow = TRUE
				continue
			delays[tile] = elapsed
			var/datum/PathNode/z121_evasion/next = new(tile, node, elapsed, 0, node.nodes_traversed + 1)
			next.first_step = first
			frontier.Insert(next)
	// 挥击取消后正面可能只剩很远的折返出口。用相同的到达时限比较已见急退余路，仍优先一步脱险。
	var/list/tail = observed_melee_exit?["route"]
	var/continue_exit = FALSE
	if(!looking && !taken && can_cut && length(tail) > 1 && length(tail) <= remaining && (!best || best.nodes_traversed > 1))
		if(rest_memory_edge(origin, tail[1]))
			var/cutoff = best ? min(deadline, world.time + best_time) : deadline
			continue_exit = !rest_route_problem(origin, target, reach, longest, shooters, visible, shots, risk, cutoff, observed_melee_exit)
	// 控制动作结算时只核对是否能脱身。检查未完成也暂缓出手，不写入任何路线或还击许可。
	if(probe_only)
		return continue_exit || !!best || incomplete || (side && !side_failed)
	rest_search_incomplete = incomplete
	if(continue_exit || best)
		rest_no_exit_at = null
		if(continue_exit)
			rest_escape_path = tail.Copy()
		else
			var/list/route = list()
			while(best.prevNode)
				route += best.source
				best = best.prevNode
			rest_escape_path = reverseRange(route)
		rest_escape_length = taken + length(rest_escape_path)
		rest_escape_revision = vision_revision
		rest_escape_control = control_revision
		rest_escape_until = world.time
		// 正面找到的出口也可能在第一步后落到背后。使用原目击时间，不能在转身后续期。
		rest_escape_looked = looking
		rest_escape_seen_at = (looking || length(rest_escape_path) > 1) ? world.time : null
		if(continue_exit)
			rest_escape_seen_at = observed_melee_exit["seen_at"]
		else if(!looking && length(rest_escape_path) > 1)
			for(var/turf/observed as anything in rest_escape_path)
				if(!sees(observed))
					rest_escape_seen_at = null
					break
		if(taken)
			rest_escape_totals["剩余步数改道"]++
		return
	rest_escape_reason = slow ? "结算前来不及" : (short ? "没有更安全的落点" : (unsafe ? "出口有危险" : "地形或通行受阻"))
	if(taken)
		reset_rest_escape(rest_escape_reason)
	if(full_rest && !side && (taken || rest_search_incomplete))
		rest_escape_reason = "等待重新检查退路"
		rest_no_exit_at = null
		move_requested = TRUE
	else if(full_rest && !walk_only && !looking && can_cut && !side && !slow && deadline == INFINITY && !enemy_attack_pending())
		rest_no_exit_at = world.time
	return side

// 看不见的临时阻挡也会消失。完整 AI 仍在受威胁时可在回看冷却结束后重新核实。
/datum/z121_ai_fight/proc/rear_exit_context(turf/origin, turf/target, reach, list/visible)
	var/exits = 0
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(tile && tile != target && chase_tile_visible(tile, visible) && observed_rear_step(origin, tile))
			exits |= direction
	return "[REF(origin)]/[REF(target)]/[reach]/[fighter.dir]/[exits]"

// 一次同步地形采样。转回最后目击方向后才复核接触，不把自己暂时背向敌人视作敌人消失。
/datum/z121_ai_fight/proc/inspect_rest_rear(turf/origin, turf/target, reach, list/visible, buffer = FALSE)
	if((!uses_pawn_vision() && !uses_full_rest_tactics()) || (!buffer && !rest_exit_ready()) || pawn_rear_check_at > world.time)
		return
	if(is_blind(fighter) || fighter.confused || has_secondary_threat() || enemy_attack_pending() || attack_unresolved() || reactive_guard_ref?.resolve() || !can_turn_to_look())
		return
	if(world.time < rhythm_expected_at && rhythm_expected_at <= world.time + 0.3 SECONDS)
		return
	var/turf/behind = get_step(origin, turn(fighter.dir, 180))
	if(!behind || in_fight_cone(behind) || get_dist(behind, target) <= get_dist(origin, target) || pawn_ground_danger(behind))
		return
	var/context = rear_exit_context(origin, target, reach, visible)
	if(rest_rear_failure == context && !uses_full_rest_tactics())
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
		if(buffer)
			// 记忆中的地面只允许正交移动。斜向回看也只选当下确实能看到的一格。
			for(var/direction in GLOB.cardinals)
				var/turf/tile = get_step(origin, direction)
				if(tile && get_dist(tile, target) > get_dist(origin, target) && observed_rear_step(origin, tile))
					rest_buffer_tile = tile
					break
		else
			plan_rest_escape(origin, target, reach, null, null, null, 0, 0, TRUE, 0, INFINITY, looking = TRUE)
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
	// 回正只补充新危险，不能抹掉回看刚才发现的火格或锁定。
	refresh_warnings(observe_only = TRUE, rear_check = uses_full_rest_tactics())
	if(QDELETED(src) || QDELETED(fighter) || control_revision != control || revision != vision_revision || fighter.loc != origin || !has_control() || enemy != opponent)
		return TRUE
	if(pawn_ground_danger(origin))
		reset_rest_escape("回看发现紧急危险")
		rest_escape_totals["回看后放弃"]++
		respond_to_warnings(under_warning)
		return TRUE
	var/ready = buffer ? !!rest_buffer_tile : (length(rest_escape_path) && rest_exit_ready())
	if(!ready || !has_control() || control_revision != control || fighter.loc != origin || target != last_seen_tile || enemy_attack_pending())
		rest_escape_totals["回看后放弃"]++
		dummy_record?.event("放弃退路", ready ? "回看后战况变化" : (buffer ? "身后不能加退" : rest_escape_reason))
		rest_buffer_tile = null
		reset_rest_escape("回看后战况变化")
		return
	rest_escape_totals["发现背后出口"]++

/datum/z121_ai_fight/proc/rest_edge_threatened(turf/from, turf/tile, list/shooters, list/visible, shots, risk)
	var/exposure = group_exposure(tile)
	return exposure >= 20 || exposure > risk || ranged_exposure(tile, shooters, visible) > shots || enters_charge_lane(from, tile, visible) || steps_into_swing(from, tile) || leaves_spell_cover(tile, visible)

// 路线可以比当下看到的更长，但未知格不能用来接着寻路。每拍只向实际可见或刚核实的下一格提交。
/datum/z121_ai_fight/proc/rest_route_problem(turf/origin, turf/target, reach, datum/intent/longest, list/shooters, list/visible, shots, risk, deadline, list/observed, arrival = world.time)
	if(target != (observed ? observed["target"] : rest_escape_target))
		return "目标移动"
	var/list/route = observed ? observed["route"] : rest_escape_path
	var/seen_at = observed ? observed["seen_at"] : rest_escape_seen_at
	var/turf/from = origin
	for(var/turf/tile as anything in route)
		if(arrival > deadline)
			return "结算前来不及"
		if(!tile || tile.z != origin.z || get_dist(from, tile) != 1)
			return "路线地格已变化"
		if(pawn_ground_danger(tile) || phalanx_front[tile])
			return "路线出现危险"
		var/seen = chase_tile_visible(tile, visible)
		if(!seen || (from != origin && !chase_tile_visible(from, visible)))
			if(isnull(seen_at) || ISDIAGONALDIR(get_dir(from, tile)))
				return "退路离开视野"
			if(arrival > seen_at + 2 SECONDS)
				return "退路记忆过期"
			if(rest_edge_threatened(from, tile, shooters, visible, shots, risk))
				return "退路受到威胁"
			if(from == origin && !rest_memory_edge(origin, tile))
				return "相邻落点失效"
			if(from == origin && (!rest_walk_edge(origin, tile) || step_recently_stopped(origin, tile) || tile.z121_automatic_transfer() || !origin.z121_walk_edge(fighter, tile)))
				return "地形或通行受阻"
		else if(!rest_escape_edge(from, tile, shooters, visible, shots, risk))
			if(locate(/mob/living) in tile)
				return "退路被占用"
			if(rest_edge_threatened(from, tile, shooters, visible, shots, risk))
				return "退路受到威胁"
			return "地形或通行受阻"
		arrival += angle_interval(from, tile)
		from = tile
	if(!rest_clearance(from, reach, longest))
		return "终点仍在攻击线内"

/datum/z121_ai_fight/proc/try_rest_escape(turf/origin, turf/target, reach, datum/intent/longest, list/shooters, list/visible, walk_only)
	// 无论拒绝、改道或重置路线，本拍只提交一次。
	if(rest_escape_check == world.time)
		return FALSE
	rest_escape_check = world.time
	rest_no_exit_at = null
	rest_search_incomplete = FALSE
	var/shots = ranged_exposure(origin, shooters, visible)
	var/risk = group_exposure(origin)
	var/turf/step
	var/taken = 0
	var/deadline = rest_escape_deadline()
	var/recheck = rest_route_recheck
	var/replan
	var/chased = rest_step_used && rest_chased_since_step
	rest_escape_reason = null
	if(length(rest_escape_path))
		if(control_revision != rest_escape_control || vision_revision != rest_escape_revision || origin != rest_escape_from)
			reset_rest_escape("接触、控制权或自身位置变化")
			recheck = FALSE
		else if(world.time > rest_escape_until || !rest_step_used)
			if(recheck)
				rest_step_used = FALSE
				replan = "接招后路线过期"
			reset_rest_escape("路线过期或防守步变化")
		else
			var/problem = rest_route_problem(origin, target, reach, longest, shooters, visible, shots, risk, deadline)
			if(problem)
				replan = problem
				taken = rest_escape_walked
				dummy_record?.event("复核退路", "[problem]，已走 [taken] 步，重新选路")
	if(taken || (!length(rest_escape_path) && (rest_exit_ready() || (!walk_only && !rest_shifted))))
		step = plan_rest_escape(origin, target, reach, longest, shooters, visible, shots, risk, walk_only, taken, deadline)
		// 接招后未走完的原路线没有合适的替代终点，下一拍仍能使用这次防守步重新规划。
		if(taken && recheck && !length(rest_escape_path))
			rest_no_exit_at = null
			rest_step_used = FALSE
			move_requested = TRUE
	if(!length(rest_escape_path) && !walk_only && !length(shooters) && !taken && deadline == INFINITY && !rest_search_incomplete)
		if(inspect_rest_rear(origin, target, reach, visible))
			return TRUE
		if(step_consumed_turn(origin) || !has_control() || last_seen_tile != target || pawn_ground_danger(origin))
			return TRUE
	rest_escape_from = origin
	rest_escape_target = target
	if(rest_escape_looked && rest_escape_seen_at == world.time && length(rest_escape_path))
		var/problem = rest_route_problem(origin, target, reach, longest, shooters, turn_view(), shots, risk, rest_escape_deadline())
		if(problem)
			rest_escape_reason = problem
			rest_escape_totals["回看后放弃"]++
			dummy_record?.event("放弃退路", problem)
			reset_rest_escape(problem)
			// 若正面仍有候选过渡步，重新核实这一步。回看失效不能保留出手许可。
			rest_search_incomplete = TRUE
			move_requested = TRUE
			if(step && rest_escape_edge(origin, step, shooters, turn_view(), shots, risk))
				rest_escape_from = origin
				rest_escape_target = target
			else
				step = null
	var/left = length(rest_escape_path)
	if(left)
		step = rest_escape_path[1]
	if(!step)
		var/blocked = taken || rest_exit_ready()
		var/reason = blocked ? (rest_escape_reason || "无安全出口") : "等待新交锋"
		note_rest_hold(reason)
		defensive_observation(reason, TRUE)
		if(blocked && (!uses_full_rest_tactics() || rest_no_exit_at == world.time) && (isnull(rest_escape_blocked) || rest_escape_blocked != incoming_sequence))
			rest_escape_blocked = incoming_sequence
			rest_escape_totals["无路可走"]++
			note_rest_decision("无出口", reason)
			rest_obstacle(reason)
			if(isnull(rest_blocked_at))
				rest_blocked_at = world.time
		return FALSE
	if(!walk_only && uses_full_rest_tactics() && !rest_search_incomplete && deadline == INFINITY && try_ineffective_rest_control(origin, target, step, rest_escape_path))
		return TRUE
	defensive_observation(null, TRUE, !!left)
	var/detour = !left && uses_full_rest_tactics()
	var/purpose = !left ? (detour ? "回气绕行" : "回气换角") : (rest_escape_length == 1 ? "一步断线" : "连续断线")
	if(detour)
		rest_detour_tile = step
		rest_escape_revision = vision_revision
	var/size = rest_escape_length
	var/list/plan = rest_escape_path
	var/looked = rest_escape_looked && left == size
	var/revision = vision_revision
	var/control = control_revision
	var/moved = move_one(step, purpose = purpose)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	rest_detour_tile = null
	if(!moved || fighter.loc != step)
		if(left && left == size && (isnull(rest_escape_rejected) || rest_escape_rejected != incoming_sequence))
			rest_escape_rejected = incoming_sequence
			rest_escape_totals["首步未完成"]++
			dummy_record?.event("回气避击", "[size]步路线首步未完成")
		if(looked)
			rest_escape_totals["回看后放弃"]++
		// 撞停回执可能提前清掉路线。仍在原位且未失去控制时，保留刚接招所得的一次机会。
		if(recheck && recovering_stamina && fighter.loc == origin && revision == vision_revision && control == control_revision && !is_searching() && !evading && has_control())
			rest_step_used = FALSE
		if(rest_escape_path == plan)
			reset_rest_escape("移动未完成")
		// 原生斜移可能只完成一个正交子步。按实际位移扣机会，不把未到达的终点记为脱困。
		if(fighter.loc != origin && recovering_stamina && control_revision == control && vision_revision == revision && has_control())
			if(left)
				rest_step_used = TRUE
				rest_chased_since_step = FALSE
				rest_retreat_target = is_searching() ? null : target
				defensive_cutoff = incoming_sequence
				rest_escape_totals["部分位移"]++
			else
				rest_shifted = TRUE
				rest_shift_round = incoming_sequence
		note_rest_hold("移动未完成")
		defensive_observation("移动未完成", TRUE, !!left)
		return TRUE
	if(recovering_stamina && revision == vision_revision && control == control_revision && !is_searching() && has_control() && uses_full_rest_tactics() && last_seen_tile == target)
		note_rest_retreat_progress(origin, step, target, detour)
	if(!left)
		if(detour)
			move_requested = TRUE
			note_rest_decision("绕行", "脱离受压位置后重新寻找出口")
		return TRUE
	if(replan)
		note_rest_decision("改道", replan)
	else if(recheck)
		note_rest_decision("续走", "接招后退路仍安全")
	else if(left == size)
		note_rest_decision("撤退", chased ? "被追进攻击范围" : "离开近战攻击范围")
	rest_route_recheck = FALSE
	rest_escape_totals["实际步数"]++
	if(left == size)
		if(looked)
			rest_escape_totals["回看后移动"]++
		rest_escape_totals["启动次数"]++
		rest_escape_totals[size >= 4 ? "启动4步及以上路线" : "启动[size]步路线"]++
		dummy_record?.event("回气避击", "[looked ? "回看后" : "攻击线内"]启动 [size] 步路线")
	// 移动回调可能已经触发真正失联或中止会话。记录实际一步，不重建已取消的计划。
	if(rest_escape_path != plan || revision != vision_revision || control != control_revision || is_searching() || !has_control() || !recovering_stamina)
		if(left == size)
			rest_escape_totals["中途失效"]++
			dummy_record?.event("回气断线中止", "首步后失联或控制中断")
		if(rest_escape_path == plan)
			reset_rest_escape("移动后失联或控制中断")
		return TRUE
	// 移动回调可能伴随对方换武器、改变握法或收起武器。
	reach = max(1, visible_enemy_reach())
	longest = rest_longest_intent(reach)
	rest_escape_walked++
	if(last_seen_tile == target && rest_clearance(step, reach, longest))
		note_defensive_landing(origin, step, target, purpose, revision)
		finish_rest_escape(step, target)
	else if(left > 1)
		rest_escape_path.Cut(1, 2)
		rest_escape_from = step
		rest_escape_until = max(world.time, movement_ready_at()) + 0.5 SECONDS
		move_requested = TRUE
	else
		reset_rest_escape("落点仍有威胁")
	return TRUE

/datum/z121_ai_fight/proc/finish_rest_escape(turf/landing, turf/target)
	rest_side_visits = null
	var/count = rest_escape_walked
	if(count)
		var/category = count >= 4 ? "四步及以上脱困" : (count == 3 ? "三步脱困" : (count == 2 ? "两步脱困" : "一步脱困"))
		rest_escape_totals[category]++
		rest_escape_totals["成功断线"]++
		dummy_record?.event("回气断线", "[count] 步已脱险，距离 [get_dist(landing, target)] 格")
	rest_escape_path = null
	reset_rest_escape()

// 估计追兵最早能重新出手的时间。获得实际回耐后只考虑下次移动的冷却，不再预支整段等待时间。
/datum/z121_ai_fight/proc/rest_buffer_stop(turf/origin, turf/target, reach)
	if(!target || target != last_seen_tile || enemy?.loc != target || !recovering_stamina || !uses_rest_footwork() || is_searching() || targeting_disabled() || enemy_attack_pending())
		return "接触或来招变化"
	if(HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		return "回耐冻结，守住安全格"
	var/gap = get_dist(origin, target) - reach
	if(!uses_full_rest_tactics())
		return gap == 1 && rest_buffer_reason() ? null : "已在攻击线外"
	if(gap <= 0)
		return "掩体已阻断攻击线"
	if(!rest_last_step_closer || !rest_chased_recently() || isnull(rest_closing_at) || world.time > rest_closing_at + 1 SECONDS || !(enemy.mobility_flags & MOBILITY_MOVE))
		return "未见持续追近"
	var/interval = max(world.tick_lag, observed_step_interval || SSfastprocess.wait)
	if(isnull(observed_step_at) || world.time - observed_step_at > max(0.5 SECONDS, interval * 1.5))
		return "追击脚步中断"
	var/due = stamina_regen_due()
	if(isnull(due))
		return "无法自然回耐，守住安全格"
	var/ready = max(movement_ready_at(), world.time + evasion_step_interval(origin, get_dir(target, origin)))
	if(last_gain_fatigue != fighter.last_fatigued && (rest_sustained_pursuit() || rest_buffer_reason()))
		// 原生 update_stamina 只在严格晚于疲劳期限后恢复。
		ready = max(ready, due + world.tick_lag)
	if(observed_step_at + gap * interval > ready)
		return "预计追兵赶到前可回耐或再次移动"

/datum/z121_ai_fight/proc/rest_buffer_needed(turf/origin, turf/target, reach)
	return !rest_buffer_stop(origin, target, reach)

// 只放行本拍实际选中的加退落点。已在攻击线外时，斜移的两个可能中间格也必须安全。
/datum/z121_ai_fight/proc/rest_buffer_matches(turf/origin, turf/tile, turf/target)
	if(!tile || tile != rest_buffer_tile || origin != fighter.loc || rest_escape_check != world.time || pawn_ground_danger(tile) || phalanx_front[tile])
		return FALSE
	var/reach = max(1, visible_enemy_reach())
	if(!rest_buffer_needed(origin, target, reach) || get_dist(tile, target) <= get_dist(origin, target))
		return FALSE
	var/datum/intent/longest = rest_longest_intent(reach)
	return rest_clearance(origin, reach, longest) && rest_clearance(tile, reach, longest)

/datum/z121_ai_fight/proc/try_rest_buffer(turf/origin, turf/target, reach, datum/intent/longest, list/shooters, list/visible)
	if(rest_escape_check == world.time || !rest_buffer_needed(origin, target, reach))
		return FALSE
	rest_escape_check = world.time
	var/shots = ranged_exposure(origin, shooters, visible)
	var/risk = group_exposure(origin)
	var/delay = INFINITY
	rest_buffer_tile = null
	for(var/direction in GLOB.alldirs)
		var/turf/tile = get_step(origin, direction)
		if(!tile || get_dist(tile, target) <= get_dist(origin, target) || pawn_ground_danger(tile))
			continue
		if(!rest_escape_edge(origin, tile, shooters, visible, shots, risk) || !rest_clearance(tile, reach, longest))
			continue
		if(ISDIAGONALDIR(direction) && (!rest_clearance(locate(origin.x, tile.y, origin.z), reach, longest) || !rest_clearance(locate(tile.x, origin.y, origin.z), reach, longest)))
			continue
		var/interval = angle_interval(origin, tile)
		if(interval < delay || (interval == delay && rest_retreat_failed(origin, rest_buffer_tile) && !rest_retreat_failed(origin, tile)))
			delay = interval
			rest_buffer_tile = tile
	var/looked = !rest_buffer_tile && !length(shooters)
	if(looked)
		if(inspect_rest_rear(origin, target, reach, visible, buffer = TRUE))
			if(!QDELETED(src))
				rest_buffer_tile = null
			return TRUE
		if(rest_buffer_tile && (enters_charge_lane(origin, rest_buffer_tile) || steps_into_swing(origin, rest_buffer_tile) || group_exposure(rest_buffer_tile) > risk))
			rest_buffer_tile = null
	if(!rest_buffer_tile)
		return FALSE
	var/reason = rest_buffer_reason() || "预计追兵将在下一次移动或回耐前追上"
	var/turf/destination = rest_buffer_tile
	var/revision = vision_revision
	var/control = control_revision
	var/mob/living/opponent = enemy
	var/moved = move_one(destination, purpose = "回气加退")
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	rest_buffer_tile = null
	if(control_revision != control || vision_revision != revision || enemy != opponent || !recovering_stamina || !has_control() || is_searching())
		return TRUE
	if(fighter.loc != origin)
		rest_chase_buffer_at = null
		rest_parry_buffer_at = null
		rest_chased_since_step = FALSE
	if(moved && fighter.loc == destination)
		if(uses_full_rest_tactics() && last_seen_tile == target)
			note_rest_retreat_progress(origin, destination, target, FALSE)
			move_requested = TRUE
		if(looked)
			rest_escape_totals["回看后移动"]++
		note_rest_decision("加退", reason)
		return TRUE
	if(looked)
		rest_escape_totals["回看后放弃"]++
	return step_consumed_turn(origin)

/datum/z121_ai_fight/proc/rest_route_step(walk_only = FALSE, escape_only = FALSE)
	if(!recovering_stamina || !last_seen_tile || is_searching() || evading || warned_turfs[fighter.loc] || !switch_to_walk())
		return !escape_only
	if(!has_control() || is_searching() || !can_walk_for_combat() || fighter.pulledby || fighter.pulling || world.time < special_recovery_until || fighter.doing || attack_unresolved())
		if(length(rest_escape_path))
			reset_rest_escape("受控或动作未结束")
		note_rest_hold("受控或动作未结束")
		defensive_observation("受控或动作未结束")
		return !escape_only
	if(world.time < movement_ready_at() || (uses_full_rest_tactics() && (moving || last_stop_at == world.time || opening_door)))
		defensive_observation("移动冷却")
		move_requested = TRUE
		return !escape_only || (length(rest_escape_path) && !committed_threat())
	var/turf/origin = fighter.loc
	var/turf/target = last_seen_tile
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/exposed = !rest_clearance(origin, reach, longest)
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	if(length(shooters) && try_rest_cover(shooters, visible, !exposed && !escape_only))
		return TRUE
	if(uses_rest_footwork())
		if(exposed)
			return try_rest_escape(origin, target, reach, longest, shooters, visible, walk_only) || !escape_only
		if(length(rest_escape_path))
			if(origin == rest_escape_from && vision_revision == rest_escape_revision && world.time <= rest_escape_until)
				finish_rest_escape(origin, target)
			else
				reset_rest_escape("脱离路线后已在攻击线外")
		if(escape_only && !uses_full_rest_tactics())
			return FALSE
		finish_blocked_wait()
		// 持架不阻止步行加退，inspect_rest_rear 仍会拦下需要转身的盲区回看。
		if(try_rest_buffer(origin, target, reach, longest, shooters, visible))
			return TRUE
		if(escape_only)
			return FALSE
		var/critical = preserve_last_defense()
		if(critical || awaiting_defense_gain())
			return hold_defense_line(critical)
		note_rest_hold(rest_buffer_stop(origin, target, reach) || "加退受阻，守住安全格")
		return TRUE
	if(escape_only)
		return FALSE
	var/datum/intent/ours = rest_contact_intent()
	var/in_range = ours && attack_lane_clear(origin, target, ours)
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
		var/control = control_revision
		var/revision = vision_revision
		if(!move_one(step, urgent = TRUE, purpose = "来弹掩体") || QDELETED(src))
			return QDELETED(src) || !uses_rest_footwork() || step_consumed_turn(origin)
		if(control != control_revision || revision != vision_revision || !recovering_stamina || is_searching() || !has_control())
			return TRUE
		if(fighter.loc == step && length(route) > 1 && uses_full_rest_tactics())
			move_requested = TRUE
		if(fighter.loc == step && length(route) == 1)
			ranged_rest_origin = step
			switch_ranged_rest("掩体")
			ranged_count("回气抵达掩体")
		return TRUE
	// 不在刚躲过来弹的下一拍走回射线。射手停火、失去视野或近战威胁追上时立即重评。
	return can_hold && in_cover
