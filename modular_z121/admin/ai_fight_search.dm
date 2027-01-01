// 丢失视野后只保留本场锁定对象和最后亲眼看到的地格。警戒是搜索的静止阶段。
/datum/z121_ai_fight
	var/vision_revision = 0
	var/turf/last_seen_tile
	var/last_seen_direction
	var/last_seen_at
	/// 过层后以自身落点为起点搜索，不把新楼层的推断写回敌人的最后目击记录。
	var/turf/search_anchor
	var/search_heading
	var/lost_at
	var/watch_at
	var/next_look_at
	var/search_until
	var/search_started = FALSE
	var/list/search_points
	var/list/search_path
	var/list/search_barriers
	var/search_retry_at = 0
	var/recap_lost_count = 0
	var/recap_lost_time = 0
	var/recap_reacquired = 0
	var/recap_searches = 0
	var/recap_search_steps = 0
	var/recap_watches = 0
	var/recap_watch_time = 0
	var/recap_routes_resumed = 0
	var/recap_lost_attacks = 0

/datum/z121_ai_fight/proc/is_searching()
	return !isnull(lost_at)

/datum/z121_ai_fight/proc/remember_contact()
	if(uses_pawn_vision())
		if(pawn_cue)
			drop_pawn_cue()
		vision_contact(TRUE)
	if(last_seen_tile != enemy.loc)
		last_seen_direction = null
		rest_rear_failure = null
	last_seen_tile = enemy.loc
	last_seen_at = world.time
	recognize_enemy_species()
	if(can_track_levels())
		remember_level_entrance()

/datum/z121_ai_fight/proc/level_changed(mob/living/source, old_z, new_z)
	SIGNAL_HANDLER
	if(source == fighter || !is_searching())
		reset_rest_route()
	if(source == fighter && weapon_switch)
		recover_stowed_weapon(weapon_switch, keep_restore = TRUE)
	if(uses_pawn_vision())
		reset_pawn_observation()
	if(source == enemy)
		if(is_searching())
			return
		if(can_track_levels())
			enemy_changed_level(old_z, new_z)
	else if(source == fighter && can_track_levels())
		queue_level_landing()
	if(!is_searching())
		INVOKE_ASYNC(src, PROC_REF(lose_contact))

// 自身被推动、预警先于常规轮次到达时也要及时收手。重新交战只能从新一轮决策开始。
/datum/z121_ai_fight/proc/observe_displacement()
	if(QDELETED(src) || isnull(last_seen_at) || is_searching())
		return
	if(can_observe_enemy())
		remember_contact()
	else
		lose_contact()

// 横移时原生 Move 会先改变朝向。转回最后目击点再检查视锥，不朝墙后的真人转头。
/datum/z121_ai_fight/proc/face_last_contact()
	if(!is_searching() && last_seen_tile?.z == fighter.z)
		fighter.face_atom(last_seen_tile)
		observe_displacement()

/datum/z121_ai_fight/proc/forget_route()
	clear_fire_route()
	clear_trap_route()
	clear_bench_route()
	clear_structure_route()
	path = null
	path_goal = null
	path_intent = null
	failed_origin = null
	failed_positions = null
	failed_edges = null
	recheck_vault = FALSE
	repath_at = 0
	move_requested = FALSE
	pending_move_at = null
	clear_turn_cache()

/datum/z121_ai_fight/proc/lose_contact(switching = FALSE)
	if(QDELETED(src) || is_searching() || QDELETED(fighter) || (!switching && QDELETED(enemy)) || isnull(last_seen_at))
		return
	mark_pilot_fatigue(switching ? "切换敌人" : "失联")
	cancel_special_wait("目标变化")
	rest_rear_failure = null
	clear_pilot_focus()
	if(!switching && weapon_switch)
		recover_stowed_weapon(weapon_switch, keep_restore = TRUE)
	finish_stall(switching ? "切换目标" : "失去视野")
	ready_opportunity = null
	reset_contact_pressure()
	if(switching)
		forget_enemy_guard()
		clear_guard_entry()
	else
		reset_guard_contact()
		lost_at = world.time
		recap_lost_count++
		dummy_record?.event("失去目标视野")
		search_anchor = last_seen_tile
		search_heading = last_seen_at + 2 SECONDS >= lost_at ? last_seen_direction : null
		if(uses_pawn_vision())
			vision_contact(FALSE)
			search_heading = pawn_course_at + 2 SECONDS >= lost_at ? pawn_course : null
			predict_pawn_turn()
	vision_revision++
	forget_field_options(switching ? "改换目标" : "失去目标视野")
	search_started = FALSE
	search_points = list()
	search_retry_at = 0
	next_look_at = world.time
	forget_route()
	cancel_extra_turn()
	discard_enemy_opening(lost = TRUE)
	reset_parry_step()
	confirmed_hobble = null
	clear_pursuit()
	reset_attack_rhythm()
	reset_duel_exchange()
	own_feint_effect = null
	feint_effect_until = null
	consuming_feint_special = null
	last_offhand_opening = null
	last_feint_at = null
	repeated_feint_until = 0
	windup_seen_at = null
	windup_intent = null
	released_windup_intent = null
	control_seen_at = null
	guard_broken_at = null
	last_approached_guard = null
	last_kicked_guard = null
	guard_until = null
	entry_wait_until = null
	swift_deadline = 0
	intercepted_step_at = null
	chase_departure = FALSE
	chase_departure_until = 0
	pressure_feint_effect = null
	straight_steps = 0
	alternating_steps = FALSE
	observed_step_at = null
	observed_step_interval = 0
	observed_step_dir = null
	previous_step_dir = null
	return_tile = null
	// 已命中后引发的击退也可能让目标离开视野，不能把已结算的攻击算成取消。
	if(cancel_unseen_cast() && !switching)
		recap_lost_attacks++
	if(!switching && ((pressed_intent && !releasing) || (releasing && !swing_interrupted && outcome_intent)))
		recap_lost_attacks++
	if(releasing)
		swing_interrupted = TRUE
		fighter.swing_state = FALSE
	cancel_press()
	release_reactive_guard()
	if(!switching)
		reset_shield_contact()
	else
		shield_hit_part = null
		shield_root = null
		shield_round_at = null
		shield_punch_at = null
	if(!isnull(pre_chase_intent))
		INVOKE_ASYNC(src, PROC_REF(stop_short_chase))

/datum/z121_ai_fight/proc/leave_watch()
	if(!isnull(watch_at))
		recap_watch_time += world.time - watch_at
		watch_at = null

/datum/z121_ai_fight/proc/end_contact_search()
	leave_watch()
	var/duration = world.time - lost_at
	recap_lost_time += duration
	lost_at = null
	// 搜索中禁止换装。只补回失联耗时，反复失联不能刷新取回期限。
	if(weapon_switch?.restoring)
		weapon_switch.expires += duration

/datum/z121_ai_fight/proc/refresh_contact()
	if(!can_observe_enemy())
		lose_contact()
		return
	if(is_searching())
		// 爬梯尚未提交时立刻作废路线，记下这一拍的目击点，即使读条退出时敌人又已离开。
		if(level_in_flight && !level_in_flight.committed)
			level_in_flight.interrupted = "目标已重新出现"
			level_in_flight = null
		// 其他原生挥击、换手和移动仍须等调用栈退出，旧 validate 不能凭重见目标放行。
		else if(busy || moving || evading)
			return
		if(can_track_levels())
			end_level_search()
		end_contact_search()
		recap_reacquired++
		dummy_record?.event("重新发现目标")
		search_until = null
		search_path = null
		search_points = null
		search_barriers = null
		search_anchor = null
		search_heading = null
		last_seen_direction = null
		forget_route()
	remember_contact()

/datum/z121_ai_fight/proc/search_recap()
	var/lost = recap_lost_time + (is_searching() ? world.time - lost_at : 0)
	var/watched = recap_watch_time + (isnull(watch_at) ? 0 : world.time - watch_at)
	return list(
		"持续锁定　丢失视野 [recap_lost_count] 次，共 [round(lost / (1 SECONDS), 0.01)] 秒，重新发现 [recap_reacquired] 次，因失去视野取消攻击 [recap_lost_attacks] 次。",
		"搜索　主动搜索 [recap_searches] 次，移动 [recap_search_steps] 格，进入警戒 [recap_watches] 次，警戒 [round(watched / (1 SECONDS), 0.01)] 秒，受阻后恢复追击 [recap_routes_resumed] 次。",
	)

// 只规划当前看得见的安全地面。护栏、楼梯、明夹和已撞停的边与正常接近共用检查。
/datum/z121_ai_fight/proc/search_passage(turf/from, turf/step, list/visible)
	return step && chase_tile_visible(step, visible) && from.z121_fight_path_step(fighter, step, null, plan_door = TRUE) && (recovering_stamina && !dummy_level?.basic ? rest_walk_edge(from, step) : safe_chase_surface(step))

// 给出口拐角、岔路和门口加分。同向优先，后续观察点尽量与已走过的位置拉开。
/datum/z121_ai_fight/proc/lookout_score(turf/tile, exits, steps)
	var/score = get_dist(search_anchor, tile) - steps
	var/heading = get_dir(search_anchor, tile)
	if(search_heading)
		if(heading == search_heading)
			score += 7
		else if(heading & search_heading)
			score += 4
		else if(heading & turn(search_heading, 180))
			score -= 4
	if((exits & (NORTH | SOUTH)) && (exits & (EAST | WEST)) && exits != (NORTH | SOUTH | EAST | WEST))
		score += 5
	if((locate(/obj/structure/mineral_door) in tile) || (locate(/obj/structure/fence/door) in tile))
		score += 5
	for(var/turf/visited as anything in search_points)
		if(get_dist(visited, tile) <= 1)
			score -= 6
	return score

// 一次广搜只走正交格。到目击点前可逐段接近，抵达后路径本身也不能走出四格范围。
/datum/z121_ai_fight/proc/find_search_path(list/visible, turf/entrance, ladder = FALSE)
	var/turf/start = fighter.loc
	var/turf/goal = entrance || search_anchor
	var/check_points = !entrance && search_until
	var/list/frontier = list(start)
	var/list/parent = list()
	var/list/depth = list()
	depth[start] = 0
	var/turf/best
	var/best_score = check_points ? -INFINITY : -get_dist(start, goal)
	var/index = 1
	search_barriers = list()
	while(index <= length(frontier) && index <= 256)
		if(TICK_CHECK)
			break
		var/turf/tile = frontier[index++]
		if(!check_points && (tile == goal || (ladder && get_dist(tile, goal) == 1 && tile.Adjacent(goal))))
			best = tile
			break
		var/exits = 0
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(tile, direction)
			if(!next || !(next in visible) || (check_points && get_dist(next, goal) > 4))
				continue
			if(!search_passage(tile, next, visible))
				if(!next.density && chase_tile_visible(next, visible))
					search_barriers[tile] |= direction
				continue
			exits |= direction
			if(isnull(depth[next]))
				depth[next] = depth[tile] + 1
				parent[next] = tile
				frontier += next
		if(tile == start || tile == goal || (!entrance && (tile in search_points)))
			continue
		var/score = check_points ? lookout_score(tile, exits, depth[tile]) : -get_dist(tile, goal)
		if(score > best_score)
			best_score = score
			best = tile
	if(!best)
		return
	var/list/route = list()
	while(best != start)
		route += best
		best = parent[best]
	return reverseRange(route)

/datum/z121_ai_fight/proc/search_route_opened(list/visible)
	for(var/turf/tile as anything in search_barriers)
		if(!chase_tile_visible(tile, visible))
			continue
		for(var/direction in GLOB.cardinals)
			if((search_barriers[tile] & direction) && search_passage(tile, get_step(tile, direction), visible))
				return TRUE
	return FALSE

// 转向会改变能看见的预警。先按新视锥检查危险，再决定是否继续走这一步。
/datum/z121_ai_fight/proc/search_turn(turf/tile)
	if(!tile)
		return FALSE
	if(uses_pawn_vision())
		if(pawn_look_at == world.time || (pawn_cue && pawn_cue_time == world.time))
			return TRUE
		if(!turn_pawn_to(tile, "搜索"))
			return FALSE
		// 旧路径仍在本轮调用栈中。只看新方向的危险，重获目标由下一轮 refresh_contact 接手。
		if(!react_to_warnings() && !QDELETED(src) && can_observe_enemy())
			vision_contact(TRUE)
		return TRUE
	var/old_dir = fighter.dir
	fighter.face_atom(tile)
	if(old_dir == fighter.dir)
		return FALSE
	clear_turn_cache()
	if(react_to_warnings() || QDELETED(src) || evading || moving)
		return TRUE
	if(can_observe_enemy())
		schedule_extra_turn(urgent = TRUE)
		return TRUE
	return FALSE

/datum/z121_ai_fight/proc/keep_watch()
	if(isnull(watch_at))
		recap_watches++
		watch_at = world.time
		search_path = null
	if(world.time < next_look_at || fighter.incapacitated() || fighter.doing)
		return
	next_look_at = world.time + 1 SECONDS
	return search_turn(get_step(fighter, turn(fighter.dir, 90)))

/datum/z121_ai_fight/proc/search_step()
	if(!isnull(grounded_at))
		recover_on_ground()
		return
	if(fighter.doing || fighter.incapacitated(ignore_restraints = TRUE) || fighter.notransform || releasing || fighter.is_swinging())
		return
	var/mob/living/puller = fighter.pulledby
	var/reserve = defense_reserve(0)
	if(isliving(puller) && puller != fighter)
		if(can_resist_grab(puller, reserve))
			resist_combat_grab()
		return
	var/resting = !dummy_level?.basic && should_conserve_stamina(reserve)
	if(avoid_running_charge(reserve))
		return
	// 失联也可以在安全时取回自己的装备。
	if(world.time >= dummy_level?.open_until && restore_combat_loadout(0, searching = TRUE))
		return
	// 失联后只按目击线索搜索，不再按旧射程倒退。
	if(resting && (!switch_to_walk() || !has_control() || !is_searching()))
		return
	// 刚绕过拐角脱离视线时不要立刻循原路追敌。冻结回耐时保留原搜索，避免无限等待。
	if(resting && uses_full_rest_tactics() && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		keep_watch()
		return
	if(level_landing_timer || !search_anchor || fighter.z != search_anchor.z || is_blind(fighter))
		keep_watch()
		return
	if(can_track_levels() && track_level_step(reserve))
		return
	if(length(search_points) >= 3)
		keep_watch()
		return
	var/expired = search_until && world.time >= search_until
	if(expired || !isnull(watch_at))
		if(keep_watch())
			return
		// 搜索完毕后仅在实际受阻的出口重新开放时再走一轮，沿用三个点的总限额。
		if(expired && (!search_retry_at || !length(search_barriers)))
			return
		if((expired || world.time < search_retry_at) && !search_route_opened(turn_view()))
			return
		if(expired)
			search_until = world.time + 6 SECONDS
	if(dummy_level?.basic && should_conserve_stamina(reserve) && !switch_to_walk())
		return
	if(!can_walk_for_combat() || fighter.buckled || fighter.confused || fighter.restrained() || fighter.pulling || fighter.pulledby || world.time < max(special_recovery_until, movement_ready_at()))
		return

	var/turf/origin = fighter.loc
	if(!search_until && origin == search_anchor)
		search_until = world.time + 6 SECONDS
		search_path = null
		search_retry_at = 0
	if(!search_started)
		search_started = TRUE
		recap_searches++
	var/turf/next = length(search_path) ? search_path[1] : null
	if(!next && !search_until && isnull(watch_at))
		next = search_anchor
	if(next && next != origin && search_turn(next))
		return
	var/list/visible = turn_view()
	if(!length(search_path) || !search_passage(origin, next, visible))
		if(TICK_CHECK)
			return
		search_path = find_search_path(visible)
		if(!length(search_path))
			if(!route_obstructed)
				failed_routes++
				route_obstructed = TRUE
			search_retry_at = world.time + 1 SECONDS
			keep_watch()
			return
		next = search_path[1]
	leave_watch()
	search_retry_at = 0
	search_barriers = null
	if(!session_valid() || evading || moving || warned_turfs[origin] || fighter.loc != origin)
		return
	if(handle_route_door(origin, next))
		return
	if(!move_one(next))
		if(!QDELETED(src))
			search_path = null
		return
	if(fighter.loc != next)
		search_path = null
		return
	recap_search_steps++
	resume_approach()
	search_path?.Cut(1, 2)
	if(can_observe_enemy())
		schedule_extra_turn(urgent = TRUE)
		return
	if(fighter.loc == search_anchor && !search_until)
		search_until = world.time + 6 SECONDS
	else if(search_until && search_path && !length(search_path))
		search_points |= next
		// 在路口转身观察，下一轮再按实际视锥选点。
		search_turn(get_step(fighter, turn(fighter.dir, 90)))
