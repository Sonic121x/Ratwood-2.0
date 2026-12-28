#include "ai_fight_trap_types.dm"

#define Z121_TRAP_VINES (Z121_TRAP_VINE | Z121_TRAP_VINE_DORMANT)

// 只保存发现时的地格与类别，不持有机关实例，也不在失去视野后查询它的状态。
/datum/z121_trap_site
	var/mask = 0
	var/fire_avoided = FALSE
	var/list/concealed
	var/list/exposed
	var/list/vine_area

/datum/z121_ai_fight
	var/list/trap_sites = list()
	var/list/trap_tiles = list()
	/// 巨石只限制短跑，不能阻塞步行路线、触发撤离或计入陷阱复盘。
	var/list/known_boulders = list()
	var/trap_revision = 0
	var/trap_escape_retry = 0
	var/turf/trap_route_blocker
	var/turf/trap_route_goal
	var/trap_route_waiting = FALSE
	var/trap_route_fire = FALSE
	var/trap_route_reopened = FALSE
	var/recap_trap_sites = 0
	var/recap_trap_detours = 0
	var/recap_trap_waits = 0
	var/recap_trap_exits = 0

/proc/z121_trap_perception(mob/living/carbon/human/observer)
	return max(0, FLOOR((observer.STAPER - 4) / 4, 1))

/proc/z121_trap_risk(mask, mob/living/carbon/human/walker, running)
	// 尖刺的十秒保护来自角色自身，不能清掉对地面危险的记忆。提交移动时再查。
	if((mask & Z121_TRAP_INK_SPIKE) && walker)
		var/datum/status_effect/debuff/ink_spike/spikes = walker.has_status_effect(/datum/status_effect/debuff/ink_spike)
		if(spikes && spikes.duration > world.time + world.tick_lag)
			mask &= ~Z121_TRAP_INK_SPIKE
	// 记忆保留火源本身，免疫按实际行动者实时判断。生成前不借用挑战者的免疫。
	if((mask & Z121_TRAP_CONTACT_FIRE) && walker && (HAS_TRAIT(walker, TRAIT_NOFIRE) || ("lava" in walker.weather_immunities)))
		mask &= ~Z121_TRAP_CONTACT_FIRE
	if(isnull(running))
		running = walker?.m_intent == MOVE_INTENT_RUN
	if(!running)
		mask &= ~(Z121_TRAP_VINE_DORMANT | Z121_TRAP_MANEATER_RUN)
		if(walker?.m_intent == MOVE_INTENT_SNEAK)
			mask &= ~Z121_TRAP_MANEATER
	return mask

// 生成前只借用挑战者的视野。通行权与免疫始终按实际踩上去的人判断。
/proc/z121_practice_trap_at(turf/tile, mob/living/carbon/human/observer, mob/living/carbon/human/walker = null)
	if(!tile || QDELETED(observer) || observer.z != tile.z || is_blind(observer))
		return FALSE
	var/view_size = observer.client?.view || world.view
	for(var/obj/hazard in range(1, tile))
		if(!isturf(hazard.loc) || (hazard.loc != tile && !istype(hazard, /obj/structure/flora/grass/tangler/real)))
			continue
		if(!z121_trap_candidate(hazard) || !z121_visible_in_view(observer, hazard, view_size))
			continue
		if(z121_trap_hidden(hazard, observer) && get_dist(observer, hazard) > z121_trap_perception(observer))
			continue
		if(hazard.loc != tile && !(tile in view(1, hazard)))
			continue
		if(z121_trap_risk(z121_trap_kind(hazard, walker), walker))
			return TRUE
	return FALSE

// 复用本轮地面预警的视野，但不把陷阱写进 warned_turfs。踩入才触发的机关不能撤回已经挥出的动作。
/datum/z121_ai_fight/proc/observe_ground_traps(list/visible, list/inspect)
	// 混乱改向前只复核机关，常规轮次则直接使用预警分类时收集到的地格。
	if(isnull(inspect))
		inspect = list()
		for(var/obj/hazard in visible)
			if(isturf(hazard.loc) && hazard.alpha && (istype(hazard, /obj/item/natural/rock) || z121_trap_candidate(hazard)))
				inspect[hazard.loc] = TRUE
	for(var/turf/tile as anything in trap_sites)
		if(tile.z == fighter.z)
			inspect[tile] = TRUE
	for(var/turf/tile as anything in known_boulders)
		if(tile.z == fighter.z)
			inspect[tile] = TRUE
	var/changed = FALSE
	for(var/turf/tile as anything in inspect)
		if(tile.alpha && tile.invisibility <= fighter.see_invisible && chase_tile_visible(tile, visible))
			observe_boulders(tile, visible)
			if(observe_trap_site(tile, visible))
				changed = TRUE
	// 战阵同时落下整排符文时只合并一次范围、作废一次路线。
	if(changed)
		rebuild_trap_tiles()
	sample_contact_fire()

// 只在看清地格时更新。矿石巨石同样能绊倒跑者，小石子和角色携带的物品不参与。
/datum/z121_ai_fight/proc/observe_boulders(turf/tile, list/visible)
	for(var/obj/item/natural/rock/boulder in tile)
		if(QDELETED(boulder) || !boulder.alpha || boulder.invisibility > fighter.see_invisible || (visible && !(boulder in visible)))
			continue
		known_boulders[tile] = TRUE
		return TRUE
	if(known_boulders[tile])
		known_boulders -= tile
	return FALSE

/datum/z121_ai_fight/proc/boulder_at(turf/tile, live)
	if(live && tile.z == fighter.z && in_fight_cone(tile) && (known_boulders[tile] || (locate(/obj/item/natural/rock) in tile)) && z121_visible_in_view(fighter, tile, combat_view()))
		return observe_boulders(tile)
	return known_boulders[tile]

// 选路只查记忆。提交短跑前再看起点、落点及原生斜移可能经过的两个正交格。
/datum/z121_ai_fight/proc/boulder_on_step(turf/origin, turf/destination, live = FALSE, check_confusion = FALSE)
	if(!origin || !destination || (!live && !length(known_boulders)))
		return FALSE
	if(boulder_at(origin, live) || boulder_at(destination, live))
		return TRUE
	if(origin.z == destination.z && origin.x != destination.x && origin.y != destination.y)
		if(boulder_at(locate(destination.x, origin.y, origin.z), live) || boulder_at(locate(origin.x, destination.y, origin.z), live))
			return TRUE
	if(check_confusion && player && fighter.confused)
		var/planned = get_dir(origin, destination)
		for(var/direction in GLOB.alldirs)
			if(confusion_can_redirect(planned, direction) && boulder_on_step(origin, get_step(origin, direction), live))
				return TRUE
	return FALSE

/datum/z121_ai_fight/proc/observe_trap_site(turf/tile, list/visible)
	var/datum/z121_trap_site/site = trap_sites[tile]
	var/close = get_dist(fighter, tile) <= z121_trap_perception(fighter)
	// 距离不够时，看到空地不能证明暗夹已经移走。同格的明符文仍然独立更新。
	var/list/concealed = !close ? site?.concealed?.Copy() : null
	var/list/exposed
	var/mask = 0
	var/seen_vines = 0
	for(var/obj/hazard in tile)
		if(!hazard.alpha || hazard.invisibility > fighter.see_invisible || QDELETED(hazard) || !z121_trap_candidate(hazard))
			continue
		if(visible && !(hazard in visible))
			continue
		var/hidden = z121_trap_hidden(hazard, fighter)
		if(hidden && !close)
			// 个人揭示或压板闪光结束、明夹盖土后，只沿用已知类别，不能读取当前的布设状态。
			if(site?.exposed)
				var/id = REF(hazard)
				if(site.exposed[id])
					LAZYSET(concealed, id, site.exposed[id])
			continue
		var/kind = z121_trap_kind(hazard, fighter)
		if(length(concealed))
			concealed -= REF(hazard)
		if(!kind)
			continue
		if(hidden)
			LAZYSET(concealed, REF(hazard), kind)
		else if(kind & (Z121_TRAP_PLATE | Z121_TRAP_BEAR | Z121_TRAP_WIRE | Z121_TRAP_BLOOD | Z121_TRAP_FAE | Z121_TRAP_VINES | Z121_TRAP_MANEATER | Z121_TRAP_MANEATER_RUN))
			LAZYSET(exposed, REF(hazard), kind)
		mask |= kind
		seen_vines |= kind & Z121_TRAP_VINES
	for(var/key in concealed)
		mask |= concealed[key]
	if(!site)
		if(!mask)
			return
		site = new
		trap_sites[tile] = site
	if((mask & ~Z121_TRAP_CONTACT_FIRE) && !(site.mask & ~Z121_TRAP_CONTACT_FIRE))
		recap_trap_sites++
	var/new_ink = mask & ~site.mask & Z121_TRAP_INK
	if(new_ink & Z121_TRAP_INK_SPIKE)
		spell_tally["发现尖刺墨汁"]++
	if(new_ink & Z121_TRAP_INK_CLOG)
		spell_tally["发现减速墨迹"]++
	var/new_fires = mask & ~site.mask & Z121_TRAP_CONTACT_FIRE
	if(new_fires)
		observe_contact_fire(new_fires)
	if(!(mask & Z121_TRAP_CONTACT_FIRE))
		site.fire_avoided = FALSE
	site.concealed = concealed
	site.exposed = exposed
	var/list/area_tiles = site.vine_area
	if(seen_vines)
		area_tiles = list()
		for(var/turf/nearby in view(1, tile))
			area_tiles += nearby
	else if(!(mask & Z121_TRAP_VINES))
		area_tiles = null
	if(mask == site.mask && length(area_tiles) == length(site.vine_area) && (!length(area_tiles) || !length(area_tiles - site.vine_area)))
		return
	if(!mask)
		trap_sites -= tile
	else
		site.mask = mask
		site.vine_area = area_tiles
	return TRUE

// 按来源合并覆盖范围，避免移除一株藤蔓时把旁边另一株或同格符文一起放行。
/datum/z121_ai_fight/proc/rebuild_trap_tiles()
	trap_tiles.Cut()
	for(var/turf/tile as anything in trap_sites)
		var/datum/z121_trap_site/site = trap_sites[tile]
		trap_tiles[tile] |= site.mask
		for(var/turf/nearby as anything in site.vine_area)
			trap_tiles[nearby] |= site.mask & Z121_TRAP_VINES
	trap_revision++
	trap_escape_retry = 0
	next_escape_retry = 0
	repath_at = 0
	search_retry_at = 0
	// 只有先前确实堵路的火源熄灭、同格无其他危险且随后实际前进才记恢复。
	if(trap_route_blocker)
		if(trap_route_fire && !(trap_tiles[trap_route_blocker] & Z121_TRAP_CONTACT_FIRE))
			if(trap_route_waiting && !known_trap_on(trap_route_blocker) && !burning_tiles[trap_route_blocker])
				trap_route_reopened = TRUE
			else
				clear_trap_route()
		else if(!known_trap_on(trap_route_blocker))
			clear_trap_route()
		else
			trap_route_reopened = FALSE
	if(trap_on_route(path))
		path = null
	if(trap_on_route(search_path))
		search_path = null

/datum/z121_ai_fight/proc/trap_on_route(list/route)
	var/turf/from = fighter.loc
	for(var/turf/step as anything in route)
		var/turf/blocked = trap_blocks_step(from, step)
		if(blocked)
			note_contact_fire_avoidance(blocked)
			return TRUE
		from = step
	return FALSE

// 展开寻路节点只读位图；即使转身、失明或跨层也保留上次看清的结果。
/datum/z121_ai_fight/proc/known_trap_on(turf/tile, running = null)
	var/mask = trap_tiles[tile]
	// 只有踩入时触发。泼洒或转色落在脚下无需打断战斗，离开后照常禁止回踩。
	if((mask & Z121_TRAP_INK) && tile == fighter?.loc)
		mask &= ~Z121_TRAP_INK
	return mask ? z121_trap_risk(mask, fighter, running) : 0

/datum/z121_ai_fight/proc/contact_fire_on(turf/tile)
	return known_trap_on(tile) & Z121_TRAP_CONTACT_FIRE

// 已经站在营火上不会重复点燃。仅禁止再踏入，不能因此停用格挡、反击和恢复判定。
/datum/z121_ai_fight/proc/other_trap_on(turf/tile)
	return known_trap_on(tile) & ~Z121_TRAP_CONTACT_FIRE

// 落脚前只重看相关格及其相邻藤蔓，不在 A* 展开时反复扫描视野。
/datum/z121_ai_fight/proc/visible_trap_on(turf/tile, running = null)
	if(!tile)
		return FALSE
	if(tile.z == fighter.z && !is_blind(fighter))
		var/changed = FALSE
		for(var/turf/source in RANGE_TURFS(1, tile))
			if(!in_fight_cone(source))
				continue
			var/datum/z121_trap_site/site = trap_sites[source]
			if(source == tile)
				if(!site)
					var/candidate = FALSE
					for(var/obj/hazard in source)
						if(z121_trap_candidate(hazard))
							candidate = TRUE
							break
					if(!candidate)
						continue
			else if(!site?.vine_area && !(locate(/obj/structure/flora/grass/tangler/real) in source))
				continue
			if(z121_visible_in_view(fighter, source, combat_view()) && observe_trap_site(source))
				changed = TRUE
		if(changed)
			rebuild_trap_tiles()
	return known_trap_on(tile, running)

/datum/z121_ai_fight/proc/trap_blocks_step(turf/origin, turf/destination, running = null, live = FALSE)
	if(!origin || !destination)
		return FALSE
	if(live ? visible_trap_on(destination, running) : known_trap_on(destination, running))
		return destination
	if(origin.x == destination.x || origin.y == destination.y || origin.z != destination.z)
		return FALSE
	var/turf/across = locate(destination.x, origin.y, origin.z)
	var/turf/along = locate(origin.x, destination.y, origin.z)
	if(live ? visible_trap_on(across, running) : known_trap_on(across, running))
		return across
	if(live ? visible_trap_on(along, running) : known_trap_on(along, running))
		return along

// client.Move 轻度混乱时会偏转 45° 或 90°，重度混乱时可能走向任一方向。
/datum/z121_ai_fight/proc/trap_move_risk(turf/origin, turf/destination)
	var/turf/blocked
	if(player && fighter.confused)
		// 所有偏转方向共用一次实时视野，不能为每个斜向子步各扫一遍。
		if(!is_blind(fighter))
			observe_ground_traps(dview(combat_view(), origin, fighter.see_invisible))
		blocked = trap_blocks_step(origin, destination) || confused_trap_risk(origin, destination)
	else
		blocked = trap_blocks_step(origin, destination, live = TRUE)
	if(blocked)
		note_contact_fire_avoidance(blocked)
	return blocked

/datum/z121_ai_fight/proc/confusion_can_redirect(planned, direction)
	return direction != planned && (fighter.confused > 40 || (direction & planned) || direction == turn(planned, 90) || direction == turn(planned, -90))

/datum/z121_ai_fight/proc/confused_trap_risk(turf/origin, turf/destination)
	var/planned = get_dir(origin, destination)
	for(var/direction in GLOB.alldirs)
		if(confusion_can_redirect(planned, direction))
			var/turf/blocked = trap_blocks_step(origin, get_step(origin, direction))
			if(blocked)
				return blocked
	return FALSE

// 与主动决策分开调度。保留已经松键的挥击、踢击和已发动的战技，起身和挣脱照常处理。
/datum/z121_ai_fight/proc/prioritize_trap_exit()
	if(QDELETED(src) || !known_trap_on(fighter.loc) || level_landing_timer || releasing || guard_kick)
		return FALSE
	if(!isnull(grounded_at) || !isnull(rising_hand) || fighter.pulledby || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND))
		return FALSE
	// 营火只在进入时触发。先找到实际退路再占用本轮，无路时允许正常防守、出手。
	var/turf/exit
	if(!other_trap_on(fighter.loc))
		if(busy || moving || evading || cast_pending || (started_special?.howner == fighter && started_special.is_doing))
			return FALSE
		if(!trap_exit_ready() || (!pressed_intent && attack_unresolved()))
			return FALSE
		exit = choose_trap_exit(TRUE)
		if(!exit)
			trap_escape_retry = world.time + 0.3 SECONDS
			if(!contact_fire_cornered)
				contact_fire_cornered = TRUE
				record_contact_fire("无安全出口")
			return FALSE
	if(!busy && !moving && !evading)
		turn_control_revision = control_revision
		busy = TRUE
		INVOKE_ASYNC(src, PROC_REF(escape_floor_trap), exit, fighter.loc, control_revision)
	return TRUE

/datum/z121_ai_fight/proc/escape_floor_trap(turf/planned, turf/origin, revision)
	if(session_valid(evacuating = TRUE) && fighter.loc == origin && control_revision == revision)
		world.PushUsr(fighter, CALLBACK(src, PROC_REF(step_out_of_trap), planned, origin, revision))
	if(QDELETED(src))
		return
	busy = FALSE
	pending_move_at = movement_ready_at() > world.time ? movement_ready_at() : null
	schedule_extra_turn()

/datum/z121_ai_fight/proc/trap_exit_ready()
	return world.time >= max(trap_escape_retry, movement_ready_at(), special_recovery_until) && can_walk_for_combat() && !fighter.incapacitated() && !fighter.buckled && !fighter.doing

/datum/z121_ai_fight/proc/step_out_of_trap(turf/planned, turf/origin, revision)
	if(releasing || cast_pending || evading || moving || control_revision != revision || fighter.loc != origin || (started_special?.howner == fighter && started_special.is_doing))
		return
	if(planned && (!visible_trap_on(fighter.loc) || !trap_exit_ready() || !safe_footwork_step(fighter.loc, planned) || (locate(/mob/living) in planned)))
		return
	if(pressed_intent)
		interrupt_counter_setup(planned ? "脚下火源" : "脚下陷阱")
		cancel_press()
	stop_short_chase()
	if(QDELETED(src) || !pilot_can_act() || revision != control_revision || fighter.loc != origin || !known_trap_on(origin) || attack_unresolved() || !trap_exit_ready())
		return
	var/contact_only = !other_trap_on(origin)
	var/turf/step = planned && !uses_full_rest_tactics() ? planned : choose_trap_exit(contact_only)
	if(!step && !contact_only && look_for_pawn_exit() && known_trap_on(origin))
		step = choose_trap_exit(!other_trap_on(origin))
	if(QDELETED(src) || !pilot_can_act() || revision != control_revision || fighter.loc != origin || evading || moving || !known_trap_on(origin))
		return
	if(!step || !move_one(step, escaping_trap = TRUE))
		trap_escape_retry = world.time + 0.3 SECONDS

/datum/z121_ai_fight/proc/choose_trap_exit(contact_only = FALSE)
	var/turf/origin = fighter.loc
	var/turf/best
	var/best_cost = INFINITY
	var/list/visible = turn_view()
	var/dynamic_exit = uses_full_rest_tactics()
	var/engaged = (contact_only || dynamic_exit) && !is_searching() && !knockout_pending() && group_can_see(enemy, visible)
	var/list/contacts = dynamic_exit && engaged ? ranged_contacts(visible) : null
	var/list/impacts = dynamic_exit && engaged ? possible_weapon_impacts() : null
	var/check_visible = dynamic_exit && !is_blind(fighter)
	// 机关不能作为过渡格，第一块无机关的地面就已脱险。优先选能继续让开来招的出口。
	for(var/direction in GLOB.alldirs)
		var/turf/step = get_step(origin, direction)
		if(check_visible ? !urgent_walk_edge(origin, step, visible) : (!safe_footwork_step(origin, step) || (locate(/mob/living) in step)))
			continue
		var/cost = evasion_step_interval(origin, direction)
		if(engaged)
			var/exposure = group_exposure(step)
			var/into_swing = steps_into_swing(origin, step)
			if(contact_only && (into_swing || exposure >= 20))
				continue
			if(dynamic_exit)
				cost += step_exposure(origin, step, impacts) + ranged_exposure(step, contacts, visible) * 16
				if(leaves_spell_cover(step, visible))
					cost += 80
				if(into_swing || (committed_threat() && enemy_lane_to(step)))
					cost += 80
				if(enters_charge_lane(origin, step, visible))
					cost += 30
			else
				cost += exposure
		if(is_blind(fighter) || !chase_tile_visible(step, visible))
			if(contact_only)
				continue
			cost += 10
		if(!knockout_pending() && last_seen_tile && last_seen_tile.z == origin.z)
			cost += get_dist(step, last_seen_tile)
		if(cost >= best_cost)
			continue
		best_cost = cost
		best = step
	return best

/datum/z121_ai_fight/proc/clear_trap_route()
	trap_route_goal = null
	trap_route_blocker = null
	trap_route_waiting = FALSE
	trap_route_fire = FALSE
	trap_route_reopened = FALSE

// 复盘只追踪确实挡在射程外的机关。能隔格出手时不需要走到对方脚下。
/datum/z121_ai_fight/proc/observe_trap_route(turf/origin, turf/goal, datum/intent/intent)
	if(trap_route_goal && (trap_route_goal != goal || (!trap_route_reopened && !known_trap_on(trap_route_blocker))))
		clear_trap_route()
	if(!length(trap_tiles) || trap_route_blocker || !origin || !goal || origin.z != goal.z)
		return
	while(origin && get_dist(origin, goal) > max(1, intent.reach))
		var/turf/next = get_step(origin, get_dir(origin, goal))
		trap_route_blocker = trap_blocks_step(origin, next)
		if(trap_route_blocker)
			trap_route_goal = goal
			trap_route_fire = !!contact_fire_on(trap_route_blocker)
			if(trap_route_fire)
				note_contact_fire_avoidance(trap_route_blocker)
			return
		origin = next

/datum/z121_ai_fight/proc/trap_route_stalled()
	if(trap_route_reopened)
		clear_trap_route()
	if(trap_route_waiting || !length(trap_tiles))
		return
	// 同一段等待只计一次，不能把寻路遍历的每条边或每秒重试算成新的阻挡。
	for(var/turf/tile as anything in trap_tiles)
		if(tile.z != path_goal.z || get_dist(tile, path_goal) >= get_dist(failed_origin, path_goal) || !known_trap_on(tile))
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/from = get_step(tile, direction)
			if(from && (failed_edges[from] & GLOB.reverse_dir[direction]) && from.z121_walk_edge(fighter, tile, null))
				trap_route_blocker = tile
				trap_route_goal = path_goal
				trap_route_waiting = TRUE
				trap_route_fire = !!contact_fire_on(tile)
				if(trap_route_fire)
					note_contact_fire_avoidance(tile)
					record_contact_fire("火源阻路")
				else
					recap_trap_waits++
					dummy_record?.event("陷阱阻路")
				return

/datum/z121_ai_fight/proc/trap_route_advanced(datum/intent/intent)
	if(is_searching() || last_seen_tile != trap_route_goal)
		clear_trap_route()
	else if(trap_route_reopened && !known_trap_on(trap_route_blocker) && !burning_tiles[trap_route_blocker] && !warned_turfs[trap_route_blocker])
		record_contact_fire("火灭后恢复通行")
		clear_trap_route()
	else if(!known_trap_on(trap_route_blocker))
		clear_trap_route()
	else if(attack_lane_clear(fighter.loc, trap_route_goal, intent))
		if(trap_route_fire)
			record_contact_fire("成功绕行")
		else
			recap_trap_detours++
			dummy_record?.event("成功绕过陷阱")
		clear_trap_route()

#include "ai_fight_contact_fire.dm"

#undef Z121_TRAP_VINES
#undef Z121_TRAP_RUNE
#undef Z121_TRAP_BLOOD
#undef Z121_TRAP_BEAR
#undef Z121_TRAP_PLATE
#undef Z121_TRAP_FAE
#undef Z121_TRAP_SPIKE
#undef Z121_TRAP_WIRE
#undef Z121_TRAP_MINE
#undef Z121_TRAP_ICE
#undef Z121_TRAP_THORN
#undef Z121_TRAP_VINE
#undef Z121_TRAP_VINE_DORMANT
#undef Z121_TRAP_MANEATER
#undef Z121_TRAP_MANEATER_RUN
#undef Z121_TRAP_CAMPFIRE
#undef Z121_TRAP_MAGIC_CAMPFIRE
#undef Z121_TRAP_FIRE_FIXTURE
#undef Z121_TRAP_CONTACT_FIRE
#undef Z121_TRAP_INK
#undef Z121_TRAP_INK_SPIKE
#undef Z121_TRAP_INK_CLOG
