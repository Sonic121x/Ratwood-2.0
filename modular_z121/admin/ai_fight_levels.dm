// 一条路线只描述入口及其原生配对，不持有失联目标的实时位置。
/datum/z121_level_route
	var/datum/weakref/entrance
	var/datum/weakref/partner
	var/turf/entry
	var/turf/exit_tile
	var/going_up
	var/source_kind
	var/committed = FALSE
	var/interrupted
	var/retry_at = 0
	var/blocked_at
	var/observe_until

/datum/z121_level_route/New(obj/structure/start, obj/structure/other, upward, kind)
	..()
	if(!start || !other)
		return
	entrance = WEAKREF(start)
	partner = WEAKREF(other)
	entry = start.loc
	exit_tile = other.loc
	going_up = upward
	source_kind = kind

#include "ai_fight_level_sight.dm"
#include "ai_fight_level_travel.dm"
#include "ai_fight_level_recap.dm"
#include "ai_fight_level_search.dm"

/datum/z121_ai_fight
	var/datum/z121_level_route/level_route
	var/datum/z121_level_route/level_in_flight
	/// 推断只准一次。反向路线在出发前保存，不能因入口损坏改走其他楼层。
	var/datum/z121_level_route/level_return
	var/level_landing_timer
	var/turf/level_landing
	var/level_unexpected = FALSE
	/// 仍在原层找入口时，只允许与目击方向一致的替代通道。
	var/level_witnessed_up
	/// 已抵达目击楼层时，必须先搜索，随后才可同向试探一层。
	var/level_confirmed_up
	var/level_watch_only = FALSE
	var/last_level_up
	var/last_level_at
	var/last_reversal_at
	var/list/level_candidates = list()
	var/list/level_excluded = list()
	var/list/known_level_traps = list()
	var/list/known_level_impacts = list()

/datum/z121_ai_fight/proc/can_track_levels()
	return !istype(duel, /datum/z121_practice_round/combat_dummy)

// 旅行地格在 Crossed 中就会开始传送，不能用它绕开专用通道或人偶场地边界。
/turf/proc/z121_automatic_transfer()
	for(var/obj/structure/fluff/traveltile/gate in src)
		if(gate.aportalgoesto)
			return TRUE
	return FALSE

// 只记曾看清的明夹。即使两层的梯子配对，也不能借此查询另一层上的物件。
/datum/z121_ai_fight/proc/remember_level_traps(list/visible)
	for(var/turf/tile as anything in known_level_traps)
		if(tile.z == fighter.z && chase_tile_visible(tile, visible) && !visible_trap_on(tile))
			known_level_traps -= tile
	for(var/obj/item/restraints/legcuffs/beartrap/trap in visible)
		if(isturf(trap.loc) && trap.armed && !known_level_traps[trap.loc] && visible_trap_on(trap.loc))
			known_level_traps[trap.loc] = TRUE

/datum/z121_ai_fight/proc/level_entry_danger(datum/z121_level_route/route)
	var/turf/tile = route.entry
	var/turf/landing = route.exit_tile
	if(!tile || !landing || tile.z != fighter.z)
		return "入口已失效"
	if(fire_at_step(tile) || burning_tiles[landing])
		return "火焰"
	if(warned_turfs[tile] || warned_turfs[landing] || (known_level_impacts[landing] && known_level_impacts[landing] >= world.time))
		return "预警"
	if(known_level_traps[landing] || known_level_traps[tile] || visible_trap_on(tile))
		return "明夹"
	if((tile == fighter.loc || sees(tile)) && (tile.z121_automatic_transfer() || !tile.can_traverse_safely(fighter) || !safe_chase_surface(tile)))
		return "入口堵塞"

/datum/z121_ai_fight/proc/clear_level_tracking()
	if(level_landing_timer)
		deltimer(level_landing_timer)
		level_landing_timer = null
	level_route = null
	level_in_flight = null
	level_return = null
	level_landing = null
	level_candidates.Cut()
	level_excluded.Cut()
	known_level_traps.Cut()
	known_level_impacts.Cut()

/datum/z121_ai_fight/proc/end_level_search()
	if(level_route)
		level_recap_finish(level_route, "目标已重新出现")
	level_recap_reacquired()
	level_route = null
	level_return = null
	level_witnessed_up = null
	level_confirmed_up = null
	level_watch_only = FALSE
	level_candidates.Cut()
	level_excluded.Cut()

/datum/z121_ai_fight/proc/select_level_route(datum/z121_level_route/route)
	if(level_route)
		level_recap_finish(level_route, "改走其他入口")
	level_route = route
	search_path = null
	search_retry_at = 0
	search_barriers = null
	leave_watch()
	level_recap_selected(route)

// 这里只接受本次失联前目击并由换层回执核实的入口。正常搜索返回不参与折返计数。
/datum/z121_ai_fight/proc/confirm_level_exit(obj/structure/entrance, going_up)
	if(!can_track_levels() || !is_searching() || level_landing_timer || level_in_flight || QDELETED(entrance) || entrance.z != fighter.z)
		return
	var/obj/structure/other = entrance_partner(entrance, going_up)
	if(!other)
		return
	var/datum/z121_level_route/route = new(entrance, other, going_up, "目击")
	if(!isnull(last_level_at) && world.time - last_level_at <= 3 SECONDS && going_up != last_level_up)
		if(!isnull(last_reversal_at) && world.time - last_reversal_at <= 3 SECONDS)
			route.observe_until = 0
			level_recap_reversal()
		last_reversal_at = world.time
	else
		last_reversal_at = null
	last_level_at = world.time
	last_level_up = going_up
	level_witnessed_up = going_up
	select_level_route(route)
	schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/begin_level_travel(datum/z121_level_route/route)
	leave_watch()
	level_in_flight = route
	route.committed = FALSE
	route.interrupted = null
	level_recap_attempt(route)

/datum/z121_ai_fight/proc/end_level_travel(datum/z121_level_route/route, reason)
	if(level_in_flight != route || level_landing_timer)
		return
	if(reason)
		level_in_flight = null
		level_recap_finish(route, reason)
		defer_level_route(route, reason)
		return
	// 楼梯会阻止原本的平移。Move 返回 FALSE 不能证明失败，等同次跨层通知。
	level_landing_timer = addtimer(CALLBACK(src, PROC_REF(check_level_arrival)), world.tick_lag, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/queue_level_landing()
	if(level_landing || !level_in_flight?.committed || fighter.loc != level_in_flight.exit_tile)
		level_unexpected = TRUE
		if(level_in_flight)
			level_in_flight.interrupted = "非计划移层"
	level_landing = get_turf(fighter)
	// 只携带旧楼层已观察到的、有明确结算时间的预警。持续火格有独立记忆。
	for(var/turf/tile as anything in known_level_impacts)
		if(known_level_impacts[tile] < world.time || tile.z == fighter.z)
			known_level_impacts -= tile
	for(var/turf/tile as anything in warning_impacts)
		var/list/hits = warning_impacts[tile]
		if(length(hits) && tile.z != fighter.z)
			known_level_impacts[tile] = hits[length(hits)]
	if(!level_landing_timer)
		level_landing_timer = addtimer(CALLBACK(src, PROC_REF(check_level_arrival)), world.tick_lag, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/check_level_arrival()
	level_landing_timer = null
	if(!session_valid())
		return
	var/datum/z121_level_route/route = level_in_flight
	if(!level_landing && !level_unexpected && route)
		end_level_travel(route, "未能换层")
		return
	var/success = !level_unexpected && route?.committed && level_landing == route.exit_tile && fighter.z == route.exit_tile.z
	level_landing = null
	level_unexpected = FALSE
	level_in_flight = null
	if(level_route)
		level_recap_finish(level_route, success ? null : "非计划移层")
	level_route = null
	level_candidates.Cut()
	level_excluded.Cut()
	level_confirmed_up = null
	level_return = null
	level_watch_only = FALSE
	if(!success)
		level_recap_interrupt()
		last_level_at = null
		last_reversal_at = null
		// 被推下或传送到另一层时从实际位置开始搜索，不沿旧方向继续猜层。
		level_watch_only = TRUE
	else if(!isnull(level_witnessed_up))
		level_confirmed_up = route.going_up
	else if(route.source_kind == "推断")
		level_return = new
		level_return.entrance = route.partner
		level_return.partner = route.entrance
		level_return.entry = route.exit_tile
		level_return.exit_tile = route.entry
		level_return.going_up = !route.going_up
		level_return.source_kind = "返回"
	else
		level_watch_only = TRUE
	level_witnessed_up = null

	vision_revision++
	leave_watch()
	forget_route()
	search_anchor = get_turf(fighter)
	search_heading = null
	var/obj/structure/stairs/stairs = route?.entrance?.resolve()
	if(success && istype(stairs))
		search_heading = route.going_up ? stairs.dir : REVERSE_DIR(stairs.dir)
	search_until = (success && level_watch_only) ? 0 : world.time + 6 SECONDS
	search_points = list()
	search_path = null
	search_barriers = null
	search_retry_at = 0
	search_started = FALSE
	next_look_at = world.time
	stopped_edges = null
	last_footwork_origin = null
	blocked_since = null
	next_escape_retry = 0
	forget_old_level_warnings()
	// 先由正常轮次复核视野和脚下危险，不能在原生移动调用栈中直接出手。
	if(!busy && !moving && !evading && last_combat_turn_at != world.time)
		poll_fight("level")
	else
		react_to_warnings()
		schedule_extra_turn(urgent = TRUE)
