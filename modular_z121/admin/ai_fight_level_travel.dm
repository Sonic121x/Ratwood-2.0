// 弧形楼梯也以 dir 为准。get_transit_destination 在缺少配对时会返回平地，
// 这里只认真实的跨层出口；同格楼梯都会收到 EXIT，不能挑一个有利的结果。
/datum/z121_ai_fight/proc/entrance_partner(obj/structure/entrance, going_up)
	if(QDELETED(entrance) || !isturf(entrance.loc) || !entrance.anchored || entrance.obj_broken)
		return
	var/turf/entry = entrance.loc
	var/turf/other_level = going_up ? GET_TURF_ABOVE(entry) : GET_TURF_BELOW(entry)
	if(!other_level)
		return
	if(istype(entrance, /obj/structure/stairs))
		var/obj/structure/stairs/stairs = entrance
		if(!(stairs.dir in GLOB.cardinals))
			return
		var/direction = going_up ? stairs.dir : REVERSE_DIR(stairs.dir)
		var/turf/landing = stairs.get_target_loc(direction)
		if(!landing || landing != get_step(other_level, direction))
			return
		for(var/obj/structure/stairs/other in entry)
			if(other != stairs && other.get_target_loc(direction))
				return
		var/obj/structure/stairs/partner
		for(var/obj/structure/stairs/candidate in landing)
			if(candidate.dir != stairs.dir)
				continue
			if(partner || QDELETED(candidate) || !candidate.anchored || candidate.obj_broken)
				return
			partner = candidate
		if(partner && partner.get_target_loc(REVERSE_DIR(direction)) == entry)
			return partner
		return
	// 按编号配对的梯子可能通往远处。只接受同一竖井、相邻层、可原路返回的固定梯。
	var/obj/structure/ladder/ladder = entrance
	if(!istype(ladder))
		return
	var/obj/structure/ladder/other_end = going_up ? ladder.up : ladder.down
	if(QDELETED(other_end) || other_end.loc != other_level || !other_end.anchored || other_end.obj_broken)
		return
	if((going_up ? other_end.down : other_end.up) == ladder)
		return other_end

/datum/z121_ai_fight/proc/level_travel_blocker(datum/z121_level_route/route, obj/structure/partner, turf/origin, hand)
	if(hand && (level_in_flight != route || route.interrupted))
		return route.interrupted || "爬梯中断"
	if(!can_track_levels())
		return "场地限制"
	if(!is_searching() || can_observe_enemy())
		if(hand && is_searching())
			refresh_contact()
		return "目标已重新出现"
	var/obj/structure/entrance = route.entrance?.resolve()
	if(QDELETED(entrance) || entrance.loc != route.entry || QDELETED(partner) || partner.loc != route.exit_tile || entrance_partner(entrance, route.going_up) != partner)
		return "入口已失效"
	if(fighter.loc != origin || !isturf(origin) || origin.z != route.entry.z)
		return "离开入口"
	if(fighter.pulledby || fighter.pulling || fighter.buckled || fighter.has_buckled_mobs())
		return "抓握、拖带或骑乘"
	if(!can_walk_for_combat() || fighter.incapacitated() || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.confused || fighter.zfalling)
		return "行动受限"
	if(fighter.has_status_effect(STATUS_EFFECT_IMMOBILIZED) || fighter.has_status_effect(/datum/status_effect/ice_slide))
		return "定身或滑行"
	var/danger = level_entry_danger(route)
	if(danger)
		return danger
	if(evading || (origin != route.entry && (warned_turfs[origin] || fire_at_step(origin) || visible_trap_on(origin))))
		return "脚下危险"
	if(moving || last_stop_at == world.time || world.time < movement_ready_at())
		return "移动冷却"
	// do_after 在读条期间自行占用 doing。手位仍要单独检查，双手都空时换手也应中断。
	if((!hand && fighter.doing) || pressed_intent || releasing || fighter.is_swinging() || world.time < special_recovery_until)
		return "动作未结束"
	var/cost = route.going_up ? 10 : 0
	if(istype(entrance, /obj/structure/stairs))
		if(origin != route.entry)
			return "未站到楼梯上"
		// 楼梯在离开起点时换层，不经过本层前方格。
		var/direction = route.going_up ? entrance.dir : REVERSE_DIR(entrance.dir)
		if(origin.z121_bench_blocker(get_step(origin, direction), exit_only = TRUE))
			return "入口堵塞"
		if(fighter.m_intent == MOVE_INTENT_RUN)
			cost += 2
	else
		if(!in_range(entrance, fighter) || !fighter.Adjacent(entrance) || !fighter.CanReach(entrance))
			return "梯子无法触及"
		if((hand && fighter.active_hand_index != hand) || !(fighter.mobility_flags & MOBILITY_USE) || !fighter.has_active_hand() || !hand_ready())
			return "手部不可用"
	if(!can_spend_stamina(cost, defense_reserve(0)))
		return "耐力不足"

/datum/z121_ai_fight/proc/level_climb_valid(datum/z121_level_route/route, obj/structure/ladder/partner, turf/origin, hand)
	if(QDELETED(route) || level_route != route || !session_valid())
		return FALSE
	route.interrupted = level_travel_blocker(route, partner, origin, hand)
	return !route.interrupted

/datum/z121_ai_fight/proc/attempt_level_travel(datum/z121_level_route/route)
	if(QDELETED(route) || level_route != route || level_in_flight || level_landing_timer || !session_valid())
		return FALSE
	var/turf/origin = fighter.loc
	var/obj/structure/entrance = route.entrance?.resolve()
	var/obj/structure/partner = route.partner?.resolve()
	var/reason = level_travel_blocker(route, partner, origin)
	if(reason)
		defer_level_route(route, reason)
		return FALSE
	begin_level_travel(route)
	if(istype(entrance, /obj/structure/stairs))
		// 只向本层提交正常的正交移动。原生 on_exit 会拦下平移并异步发起跨层。
		var/direction = route.going_up ? entrance.dir : REVERSE_DIR(entrance.dir)
		var/turf/step = get_step(origin, direction)
		moving = TRUE
		route.committed = TRUE
		move_actor(origin, step)
		moving = FALSE
	else
		// 原生 ladder.use 的双向选择会弹窗，travel 的读条又无法注入接管检查。
		// 保持相同的读条、头盔特例和结算入口，读条期间仍允许预警撤离打断攀爬。
		var/obj/structure/ladder/ladder = entrance
		var/hand = fighter.active_hand_index
		var/heavy_descent = !route.going_up && istype(fighter.get_item_by_slot(SLOT_HEAD), /obj/item/clothing/head/roguetown/helmet/heavy/absolver)
		ladder.add_fingerprint(fighter)
		playsound(ladder, heavy_descent ? 'sound/foley/ladder_ardeo.ogg' : 'sound/foley/ladder.ogg', 100, FALSE)
		var/completed = do_after(fighter, heavy_descent ? 5 SECONDS : 3 SECONDS, TRUE, ladder, extra_checks = CALLBACK(src, PROC_REF(level_climb_valid), route, partner, origin, hand))
		if(QDELETED(src) || QDELETED(route) || level_route != route || !session_valid())
			return TRUE
		// 相邻梯格产生的新预警未必触发脚下信号，提交前再复核一次。
		if(completed)
			refresh_warnings()
		reason = level_travel_blocker(route, partner, origin, hand)
		if(!reason && !completed)
			reason = "爬梯中断"
		if(!reason)
			ladder.show_fluff_message(route.going_up, fighter)
			partner.add_fingerprint(fighter)
			route.committed = TRUE
			movable_travel_z_level(fighter, route.exit_tile)
	if(!QDELETED(src) && !QDELETED(route) && level_route == route)
		end_level_travel(route, reason)
	return TRUE
