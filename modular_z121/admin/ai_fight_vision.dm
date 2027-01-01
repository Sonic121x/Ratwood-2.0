// 只补足对练副本缺失的客户端视锥。点化 NPC 也没有客户端，不能仅据此启用。
/datum/z121_ai_fight/proc/uses_pawn_vision()
	return duel && !npc_pilot && !QDELETED(fighter) && !fighter.client && duel.pawn == fighter && fighter.z121_combat_ai == src

/proc/z121_pawn_opening_sight(mob/living/carbon/human/pawn, mob/living/target)
	pawn.update_fov_angles()
	return z121_pawn_direction_visible(pawn, target, pawn.dir) && z121_visible_in_view(pawn, target, world.view)

// 正斜角同时落在前方和侧方的锥内。生成前只预估装备遮挡，最终仍以穿戴后和倒计时结束时为准。
/datum/z121_practice_config/proc/opening_side_mask()
	var/sides = 0
	for(var/key in list("[SLOT_HEAD]", "[SLOT_WEAR_MASK]"))
		if(!equipment[key])
			continue
		var/datum/z121_practice_config/combat_dummy/mirror/copy = src
		if(istype(copy) && (key in copy.using_copy))
			var/datum/z121_mirror_gear/gear = copy.gear[key]
			sides |= gear?.values?["block2add"]
			continue
		var/obj/item/clothing/path = text2path(equipment[key])
		if(ispath(path, /obj/item/clothing))
			sides |= initial(path.block2add)
	return sides & (FOV_LEFT|FOV_RIGHT)

// 对应客户端 update_cone_show / can_see_cone。NPC 原生招架有独立的正面限制，不改动它。
/proc/z121_pawn_direction_visible(mob/living/carbon/human/pawn, atom/subject, facing)
	if(QDELETED(subject) || subject.z != pawn.z || pawn.stat >= UNCONSCIOUS)
		return FALSE
	if(!(pawn.mobility_flags & MOBILITY_STAND) || pawn.viewcone_override || !pawn.fovangle || !get_dist(pawn, subject))
		return TRUE
	var/back = turn(facing, 180)
	var/sides = pawn.fovangle & (FOV_LEFT|FOV_RIGHT)
	if(((pawn.fovangle & FOV_BEHIND) && sides != (FOV_LEFT|FOV_RIGHT)) ? subject.BehindAtom(pawn, back) : subject.InCone(pawn, back))
		return FALSE
	if((sides & FOV_RIGHT) && subject.InCone(pawn, turn(facing, -90)))
		return FALSE
	if((sides & FOV_LEFT) && subject.InCone(pawn, turn(facing, 90)))
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/pawn_cone_contains(atom/subject)
	return z121_pawn_direction_visible(fighter, subject, pawn_step_facing || fighter.dir)

/datum/z121_ai_fight/proc/in_fight_cone(atom/subject)
	return uses_pawn_vision() ? pawn_cone_contains(subject) : z121_in_view_cone(fighter, subject)

/datum/z121_ai_fight
	var/pawn_step_facing
	var/pawn_look_at = -1
	var/pawn_cue
	var/pawn_cue_direction
	var/pawn_cue_time
	var/pawn_look_timer
	var/pawn_course
	var/pawn_course_at
	var/list/pawn_ground
	var/list/pawn_ground_view
	var/turf/pawn_ground_origin
	var/pawn_ground_at
	var/pawn_rear_check_at = -1
	var/pawn_escape_look_at = -1

/datum/z121_ai_fight/proc/drop_pawn_cue()
	if(pawn_look_timer)
		deltimer(pawn_look_timer)
		pawn_look_timer = null
	pawn_cue = null
	pawn_cue_direction = null
	pawn_cue_time = null

/datum/z121_ai_fight/proc/reset_pawn_observation()
	drop_pawn_cue()
	pawn_ground = null
	pawn_ground_view = null
	pawn_ground_origin = null
	pawn_course = null
	pawn_course_at = null
	pawn_step_facing = null
	pawn_escape_look_at = -1
	pawn_rear_check_at = -1

// 只在声响/接触发生时取一次方向。斜向归到一个主轴，绝不保存声源地格。
/datum/z121_ai_fight/proc/notice_direction(atom/source, reason)
	if(!uses_pawn_vision() || QDELETED(source) || !own_condition || finishing || knockout_pending() || !z121_fight_enemy_awake(fighter))
		return
	var/turf/origin = get_turf(source)
	if(!origin || origin.z != fighter.z || origin == fighter.loc || can_observe_enemy())
		return
	queue_pawn_look(origin, reason)

/datum/z121_ai_fight/proc/queue_pawn_look(turf/point, reason)
	if(!point || point.z != fighter.z || !isturf(fighter.loc))
		return
	var/axis = abs(point.x - fighter.x) < abs(point.y - fighter.y) ? (NORTH|SOUTH) : (EAST|WEST)
	var/heading = get_dir(fighter, point) & axis
	if(!heading)
		return
	var/static/list/priority = list("目击轨迹" = 1, "回看对手" = 2, "脚步" = 3, "挥击" = 4, "受击" = 5)
	if(pawn_cue && (reason == "目击轨迹" || (pawn_cue_time == world.time && priority[reason] <= priority[pawn_cue])))
		return
	pawn_cue = reason
	pawn_cue_direction = heading
	pawn_cue_time = world.time
	if(!pawn_look_timer)
		pawn_look_timer = addtimer(CALLBACK(src, PROC_REF(pawn_look_wake)), world.tick_lag, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/can_turn_to_look(escape = FALSE)
	if(pawn_look_at == world.time || moving || releasing || pressed_intent || level_landing_timer || finishing || !z121_fight_enemy_awake(fighter))
		return FALSE
	if(!escape && (evading || knockout_pending() || warned_turfs[fighter.loc] || other_trap_on(fighter.loc)))
		return FALSE
	if(!fighter.cmode || fighter.doing || fighter.notransform || fighter.fixedeye || fighter.tempfixeye || fighter.incapacitated() || fighter.is_swinging())
		return FALSE
	if(fighter.z121_dash || fighter.channeling_spell || world.time < special_recovery_until || started_special?.is_doing || cast_pending)
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/turn_pawn_to(turf/tile, reason, escape = FALSE)
	if(!tile || !can_turn_to_look(escape))
		return FALSE
	var/before = fighter.dir
	fighter.face_atom(tile)
	if(before == fighter.dir)
		return FALSE
	pawn_look_at = world.time
	last_group_scan = null
	clear_turn_cache()
	vision_turned(reason)
	return TRUE

// 观察回调不调用 poll_fight / take_turn，不提前松键，也不刷新下一轮行动时间。
/datum/z121_ai_fight/proc/pawn_look_wake()
	pawn_look_timer = null
	if(!pawn_cue || QDELETED(src) || !uses_pawn_vision() || !has_control() || busy || moving || evading || finishing)
		return
	refresh_contact()
	if(QDELETED(src) || !is_searching() || !follow_pawn_cue())
		return
	if(!QDELETED(src))
		refresh_warnings(observe_only = TRUE)

/datum/z121_ai_fight/proc/follow_pawn_cue()
	if(!pawn_cue || !uses_pawn_vision() || busy || pawn_cue_time == world.time || !can_turn_to_look())
		return FALSE
	var/reason = pawn_cue
	var/heading = pawn_cue_direction
	var/age = world.time - pawn_cue_time
	drop_pawn_cue()
	if(age > 0.5 SECONDS || !turn_pawn_to(get_step(fighter, heading), reason))
		return FALSE
	refresh_contact()
	return TRUE

/datum/z121_ai_fight/proc/predict_pawn_turn()
	if(pawn_course && pawn_course_at + 2 SECONDS >= world.time && last_seen_tile?.z == fighter.z)
		var/turf/predicted = get_step(last_seen_tile, pawn_course)
		queue_pawn_look(predicted == fighter.loc ? get_step(fighter, pawn_course) : predicted, "目击轨迹")
	pawn_course = null
	pawn_course_at = null

// 预警扫描提供未按朝向裁切的墙体视线。只在原格、同一拍复用，逐次重新核对当前视锥。
/datum/z121_ai_fight/proc/pawn_floor_seen(turf/tile)
	if(!tile || tile.z != fighter.z || is_blind(fighter))
		return FALSE
	if(pawn_ground_origin != fighter.loc || pawn_ground_at != world.time || !pawn_ground_view)
		pawn_ground_origin = fighter.loc
		pawn_ground_at = world.time
		pawn_ground_view = view(combat_view(), fighter)
	return tile.alpha && tile.invisibility <= fighter.see_invisible && chase_tile_visible(tile, pawn_ground_view)

/datum/z121_ai_fight/proc/remember_pawn_ground(list/visible)
	if(!isturf(fighter.loc))
		return
	pawn_ground_view = visible
	pawn_ground_origin = fighter.loc
	pawn_ground_at = world.time
	LAZYINITLIST(pawn_ground)
	for(var/turf/old as anything in pawn_ground)
		if(QDELETED(old) || old.z != fighter.z || world.time > pawn_ground[old] + 2 SECONDS)
			pawn_ground -= old
	for(var/direction in GLOB.alldirs)
		var/turf/tile = get_step(fighter, direction)
		if(!pawn_floor_seen(tile))
			continue
		if(tile.density || tile.z121_automatic_transfer() || !safe_chase_surface(tile) || !pawn_ground_origin.z121_walk_edge(fighter, tile))
			pawn_ground -= tile
		else
			pawn_ground[tile] = world.time

// 只许沿记忆迈出自身相邻的一步，不从这个未知格展开下一层搜索。
/datum/z121_ai_fight/proc/pawn_memory_edge(turf/from, turf/tile)
	if(from != fighter.loc || !tile)
		return FALSE
	if(tile.z != fighter.z || get_dist(from, tile) != 1 || ISDIAGONALDIR(get_dir(from, tile)))
		return FALSE
	if(pawn_ground_danger(tile))
		return FALSE
	if(!isnull(pawn_ground?[tile]) && world.time <= pawn_ground[tile] + 2 SECONDS)
		return TRUE
	return rest_memory_edge(from, tile)

// 从当选终点沿父节点回溯。只保留亲眼看过的连贯路线，第一步真正落地后才启用余下部分。
/datum/z121_ai_fight/proc/remember_melee_exit(turf/first, datum/PathNode/parent, turf/exit)
	pending_melee_exit = null
	if(!parent?.prevNode || !recovering_stamina || !uses_rest_footwork() || is_searching() || !sees(exit))
		return
	var/list/route = list(exit)
	while(parent.prevNode)
		if(!sees(parent.source))
			return
		if(parent.source != first)
			route += parent.source
		parent = parent.prevNode
	queue_melee_exit(first, reverseRange(route), world.time)

/datum/z121_ai_fight/proc/queue_melee_exit(turf/first, list/route, seen_at)
	pending_melee_exit = list("origin" = fighter.loc, "from" = first, "route" = route, "target" = last_seen_tile,
		"vision" = vision_revision, "control" = control_revision, "at" = world.time, "seen_at" = seen_at)

// 即使第二格仍在长兵范围内，也能核实原先看见的第三格。每次只授权下一步，不重置目击时间。
/datum/z121_ai_fight/proc/continue_melee_exit(start_at, deadline, datum/intent/incoming)
	var/list/route = observed_melee_exit?["route"]
	var/seen_at = observed_melee_exit?["seen_at"]
	if(!length(route))
		route = rest_escape_path
		seen_at = rest_escape_seen_at
	if(length(route) < 2 || isnull(seen_at) || !rest_memory_edge(fighter.loc, route[1]))
		return
	// 普通回气路线可以斜走，紧急避击每次只走正交步。不能用下一拍无法执行的斜步估算脱险时间。
	if(!observed_melee_exit)
		var/turf/from = fighter.loc
		for(var/turf/tile as anything in route)
			if(!tile || ISDIAGONALDIR(get_dir(from, tile)))
				return
			from = tile
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	var/shots = ranged_exposure(fighter.loc, shooters, visible)
	if(rest_route_problem(fighter.loc, last_seen_tile, incoming.reach, incoming, shooters, visible, shots, 0, deadline, observed_melee_exit, start_at))
		return
	if(attack_lane_clear(enemy.loc, route[length(route)], incoming, enemy, fighter))
		return
	queue_melee_exit(route[1], route.Copy(2), seen_at)
	return route[1]

// 不写入通用地面记忆。只允许从实际站位迈出刚目击过的一个正交步，不能借此延伸搜索。
/datum/z121_ai_fight/proc/rest_memory_edge(turf/from, turf/tile)
	if(!recovering_stamina || (!observed_melee_exit && isnull(rest_escape_seen_at)) || !from || !tile || from != fighter.loc)
		return FALSE
	if(!uses_rest_footwork() || is_searching() || is_blind(fighter))
		return FALSE
	if(tile.z != from.z || get_dist(from, tile) != 1 || ISDIAGONALDIR(get_dir(from, tile)) || pawn_ground_danger(tile))
		return FALSE
	if(!isnull(rest_escape_seen_at) && world.time <= rest_escape_seen_at + 2 SECONDS && rest_escape_matches(from, tile, last_seen_tile))
		return TRUE
	var/list/seen = observed_melee_exit
	if(!seen || from != seen["from"] || tile != seen["route"][1] || world.time > seen["seen_at"] + 2 SECONDS)
		return FALSE
	return last_seen_tile == seen["target"] && enemy?.loc == last_seen_tile && vision_revision == seen["vision"] && control_revision == seen["control"]

/datum/z121_ai_fight/proc/pawn_return_known(turf/from, turf/tile)
	return pawn_ground && from && !warned_turfs[from] && !known_trap_on(from) && !burning_tiles[from] && pawn_memory_edge(from, tile) && !pawn_floor_seen(tile)

// 从记忆中的一步退路只能试算原路回到脚下，不能借此从视锥外继续拓展路径。
// 真正回切时出发格已是当前格，照常走 tactical_step 和 move_one 的完整校验。
/datum/z121_ai_fight/proc/reversible_exit(turf/home, turf/step)
	if(home != fighter.loc || !uses_pawn_vision() || !pawn_return_known(home, step))
		return tactical_step(step, home)
	if(pawn_ground_danger(home) || step_recently_stopped(step, home) || step.z121_automatic_transfer() || home.z121_automatic_transfer())
		return FALSE
	for(var/obj/structure/stairs/stairs in step)
		if(stairs.get_target_loc(get_dir(step, home)))
			return FALSE
	return home.z121_walk_edge(fighter, step) && step.z121_walk_edge(fighter, home) && !steps_into_swing(step, home) && !enters_charge_lane(step, home)

/datum/z121_ai_fight/proc/pawn_ground_danger(turf/tile)
	return warned_turfs[tile] || stasis_tiles[tile] || burning_tiles[tile] || known_trap_on(tile)

// 失效的预警不会把更早的安全记录重新变成通行凭据。
/datum/z121_ai_fight/proc/prune_pawn_ground()
	for(var/turf/tile as anything in pawn_ground)
		if(pawn_ground_danger(tile))
			pawn_ground -= tile

// 当前出口全部受阻时允许回看。只刷新感知，不能从这里再次调度撤离或发起攻击。
/datum/z121_ai_fight/proc/look_for_pawn_exit()
	if((!uses_pawn_vision() && !uses_full_rest_tactics()) || pawn_escape_look_at > world.time || is_blind(fighter) || fighter.pulledby || !can_walk_for_combat())
		return FALSE
	var/turf/origin = fighter.loc
	var/control = control_revision
	var/turf/behind = get_step(fighter, turn(fighter.dir, 180))
	if(!behind || !turn_pawn_to(behind, "避险回看", escape = TRUE))
		return FALSE
	pawn_escape_look_at = world.time + 1 SECONDS
	observe_displacement()
	if(QDELETED(src) || QDELETED(fighter) || !has_control(FALSE) || fighter.loc != origin || control_revision != control)
		return FALSE
	refresh_warnings(observe_only = TRUE, rear_check = uses_full_rest_tactics())
	return !QDELETED(src) && !QDELETED(fighter) && control_revision == control && fighter.loc == origin && has_control(FALSE) && session_valid(evacuating = TRUE)

// 普通控距沿用原有观察流程。回气短路单独在 inspect_rest_rear 中采样并复核。
/datum/z121_ai_fight/proc/check_rear_ground(purpose)
	if(!uses_pawn_vision() || is_searching() || !last_seen_tile || pawn_rear_check_at > world.time || world.time < movement_ready_at())
		return FALSE
	if(is_blind(fighter) || enemy_attack_pending() || reactive_guard_ref?.resolve() || fighter.pulledby || fighter.pulling || !can_walk_for_combat() || pending_counter() || !can_turn_to_look())
		return FALSE
	var/turf/behind = get_step(fighter, turn(fighter.dir, 180))
	if(!behind || pawn_floor_seen(behind) || pawn_memory_edge(fighter.loc, behind) || known_trap_on(behind) || warned_turfs[behind] || burning_tiles[behind])
		return FALSE
	if(get_dist(behind, last_seen_tile) <= get_dist(fighter, last_seen_tile) || !can_open_distance(fighter.loc, behind, purpose))
		return FALSE
	if(!turn_pawn_to(behind, "回看退路"))
		return FALSE
	pawn_rear_check_at = world.time + 2 SECONDS
	observe_displacement()
	if(!QDELETED(src))
		if(is_searching())
			queue_pawn_look(last_seen_tile, "回看对手")
		react_to_warnings()
	return TRUE
