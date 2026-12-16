// 护栏挡的是两格之间的一条边。起点的 on_exit 会触发 Bump，只读复现它的方向判断；
// 终点沿用实际 Cross 调用的 CanPass，包括木质转角、飞行和匍匐的例外。
/turf/proc/z121_rail_blocker(turf/destination, mob/living/walker)
	if(destination.x != x && destination.y != y)
		var/turf/across = locate(destination.x, y, z)
		var/turf/along = locate(x, destination.y, z)
		return z121_rail_blocker(across, walker) || across.z121_rail_blocker(destination, walker) || z121_rail_blocker(along, walker) || along.z121_rail_blocker(destination, walker)
	var/direction = get_dir(src, destination)
	for(var/obj/structure/fluff/railing/rail in src)
		if(rail.dir != direction || (rail.dir in CORNERDIRS))
			continue
		if((rail.pass_throwing && walker.throwing) || (rail.pass_crawl && !(walker.mobility_flags & MOBILITY_STAND)))
			continue
		return rail
	for(var/obj/structure/fluff/railing/rail in destination)
		if(!rail.CanPass(walker, src))
			return rail

// 长凳的 CanPass 读取移动者的真实位置，on_exit 还会触发 Bump。
// 规划时只用假定的起终点复现这两项判断。跳跃也不能穿过靠背。
/turf/proc/z121_bench_blocker(turf/destination, exit_only = FALSE)
	if(!destination || destination.z != z || get_dist(src, destination) != 1)
		return
	if(destination.x != x && destination.y != y)
		var/turf/across = locate(destination.x, y, z)
		var/turf/along = locate(x, destination.y, z)
		return z121_bench_blocker(across, exit_only) || across.z121_bench_blocker(destination, exit_only) || z121_bench_blocker(along, exit_only) || along.z121_bench_blocker(destination, exit_only)
	var/direction = get_dir(src, destination)
	for(var/obj/structure/chair/bench/seat in src)
		if(seat.dir == GLOB.reverse_dir[direction])
			return seat
	if(!exit_only)
		for(var/obj/structure/chair/bench/seat in destination)
			if(seat.density || seat.dir == direction)
				return seat

// 原生寻路允许攀爬，战斗移动只会走这一步。按假定的正交起终点判断，
// 不试撞、不调用可能掀翻木椅、触电或消耗防护的 Cross / CanPass。
// 长凳和护栏在外层单独判断，翻栏也必须通过这里。
/turf/proc/z121_structure_blocker(mob/living/walker, turf/destination, obj/structure/mineral_door/allowed_door)
	var/static/list/borders = typecacheof(list(
		/obj/structure/fluff/clock, /obj/structure/fluff/statue, /obj/structure/fluff/psycross,
		/obj/structure/fluff/canopy/booth, /obj/structure/flora/rogueshroom, /obj/structure/bondage/gloryhole))
	var/direction = get_dir(src, destination)
	var/back = GLOB.reverse_dir[direction]
	for(var/obj/structure/edge in src)
		if(edge.dir == direction && is_type_in_typecache(edge, borders))
			return edge
		if(edge.dir == back && istype(edge, /obj/structure/chair/wood/rogue))
			var/obj/structure/chair/wood/rogue/chair = edge
			if(chair.item_chair && (walker.mobility_flags & MOBILITY_STAND))
				return chair
	for(var/obj/structure/obstacle in destination)
		if(obstacle == allowed_door || istype(obstacle, /obj/structure/chair/bench) || istype(obstacle, /obj/structure/fluff/railing))
			continue
		if(is_type_in_typecache(obstacle, borders))
			if(istype(obstacle, /obj/structure/flora/rogueshroom) && (walker.pass_flags & PASSGRILLE))
				continue
			if(obstacle.dir == back || (istype(obstacle, /obj/structure/bondage/gloryhole) && obstacle.has_buckled_mobs()))
				return obstacle
			if(istype(obstacle, /obj/structure/fluff/clock) || istype(obstacle, /obj/structure/flora/rogueshroom) || istype(obstacle, /obj/structure/bondage/gloryhole))
				continue
		if(obstacle.dir == direction && istype(obstacle, /obj/structure/chair/wood/rogue))
			var/obj/structure/chair/wood/rogue/chair = obstacle
			if(chair.item_chair && (walker.mobility_flags & MOBILITY_STAND))
				return chair
		if(!obstacle.z121_walkable_from(walker, src, back))
			return obstacle

/obj/structure/proc/z121_walkable_from(mob/living/walker, turf/from, back)
	if(istype(src, /obj/structure/glowshroom))
		return walker.get_mountable_mount() || HAS_TRAIT(walker, TRAIT_KNEESTINGER_IMMUNITY) || HAS_TRAIT(walker, TRAIT_BOGWALKER)
	if(istype(src, /obj/structure/plasticflaps))
		return !density && (!(walker.mobility_flags & MOBILITY_STAND) || walker.ventcrawler || walker.mob_size == MOB_SIZE_TINY)
	if(istype(src, /obj/structure/bars) || istype(src, /obj/structure/rack) || istype(src, /obj/structure/vine))
		return CanPass(walker, from)
	if(!density)
		return !istype(src, /obj/structure/flora/roguegrass/bush) || CanAStarPass(null, back, walker)
	if(istype(src, /obj/structure/mineral_door))
		return FALSE
	if(istype(src, /obj/structure/roguewindow))
		return climbable && (walker.pass_flags & PASSTABLE)
	if(istype(src, /obj/structure/table) || istype(src, /obj/structure/flora/roguetree/stump))
		return (walker.pass_flags & PASSTABLE) || (walker.movement_type & FLYING) || has_table_surface(from)
	if(istype(src, /obj/structure/barricade))
		return !!(locate(/obj/structure/barricade) in from)
	if(istype(src, /obj/structure/closet/crate))
		if(istype(src, /obj/structure/closet/crate/chest/autosmither) || istype(src, /obj/structure/closet/crate/chest/autogrinder))
			return TRUE
		var/obj/structure/closet/crate/next = src
		var/obj/structure/closet/crate/current = locate(/obj/structure/closet/crate) in from
		return current && (next.opened || !current.opened)
	if(istype(src, /obj/structure/closet) || istype(src, /obj/structure/arrow_ward))
		return CanPass(walker, from)
	// 法墙只认确定的通行资格，不在寻路试算中触发 anti_magic_check 的装备回执。
	if(istype(src, /obj/structure/forcefield_weak))
		var/obj/structure/forcefield_weak/wall = src
		return HAS_TRAIT(walker, TRAIT_ANTIMAGIC) || (istype(wall, /obj/structure/forcefield_weak/shelter_wall) && walker == wall.caster)
	if(istype(src, /obj/structure/arcyne_wall/caster))
		var/obj/structure/arcyne_wall/caster/wall = src
		return HAS_TRAIT(walker, TRAIT_ANTIMAGIC) || structureclimber == walker || walker == wall.caster?.resolve()
	if(istype(src, /obj/structure/arcyne_wall/greater/caster))
		var/obj/structure/arcyne_wall/greater/caster/wall = src
		return HAS_TRAIT(walker, TRAIT_ANTIMAGIC) || structureclimber == walker || walker == wall.caster?.resolve()
	return (walker.pass_flags & pass_flags_self) || (walker in buckled_mobs)

// 路线、对手落点预测、对练出生选点共用。开门只允许正交接近，斜步不传递例外。
/turf/proc/z121_walk_edge(mob/living/walker, turf/destination, id, obj/structure/mineral_door/allowed_door, mob/living/vacating)
	if(!destination || destination.z != z || get_dist(src, destination) != 1)
		return FALSE
	if(destination.x != x && destination.y != y)
		// 斜移实际可能只走一个正交子步。两种次序都要通，不能斜穿栏角。
		var/turf/across = locate(destination.x, y, z)
		var/turf/along = locate(x, destination.y, z)
		return z121_walk_edge(walker, across, id, null, vacating) && across.z121_walk_edge(walker, destination, id, null, vacating) && z121_walk_edge(walker, along, id, null, vacating) && along.z121_walk_edge(walker, destination, id, null, vacating)
	if(z121_rail_blocker(destination, walker) || z121_bench_blocker(destination))
		return FALSE
	return z121_check_destination(walker, destination, id, allowed_door, vacating)

// 只在核对过靠背和护栏后调用。建筑已核对实际通行条件，不能再由通用 A* 否决。
/turf/proc/z121_check_destination(mob/living/walker, turf/destination, id, obj/structure/mineral_door/allowed_door, mob/living/vacating)
	if(destination.density || !destination.can_traverse_safely(walker) || z121_structure_blocker(walker, destination, allowed_door))
		return FALSE
	var/back = get_dir(destination, src)
	for(var/obj/obstacle in destination)
		if(istype(obstacle, /obj/structure))
			continue
		if(!obstacle.CanAStarPass(id, back, walker))
			return FALSE
	for(var/mob/living/occupant in destination)
		if(occupant != walker && occupant != vacating && !occupant.CanPass(walker, src))
			return FALSE
	return TRUE

/datum/z121_ai_fight
	var/list/stopped_edges
	var/last_stop_at
	var/recap_stopped_steps = 0
	var/recap_vaults = 0
	var/recap_vault_attempts = 0
	var/recheck_vault = FALSE
	var/turf/bench_origin
	var/turf/bench_step
	var/turf/bench_goal
	var/bench_avoided = FALSE
	var/bench_waiting = FALSE
	var/bench_vault_skipped = FALSE
	var/last_bench_bump
	var/bench_warning_reported = FALSE
	var/recap_bench_blocks = 0
	var/recap_bench_avoids = 0
	var/recap_bench_detours = 0
	var/recap_bench_waits = 0
	var/recap_bench_vaults_skipped = 0
	var/recap_bench_bumps = 0
	var/recap_bench_exits = 0

/datum/z121_ai_fight/proc/clear_bench_route()
	bench_origin = null
	bench_step = null
	bench_goal = null
	bench_avoided = FALSE
	bench_waiting = FALSE
	bench_vault_skipped = FALSE

// 只追踪眼前的直进方向或即将执行的缓存首步。远处试算过的边不计入复盘。
/datum/z121_ai_fight/proc/observe_bench_route(turf/origin, turf/goal, datum/intent/intent)
	if(bench_origin)
		if(bench_goal != goal)
			clear_bench_route()
		else if(bench_origin.z121_bench_blocker(bench_step))
			return
		else
			// 等待或绕行期间出现缺口，允许马上改走更短的路线。
			path = null
			repath_at = 0
			clear_bench_route()
	var/turf/next = length(path) && path_goal == goal ? path[1] : null
	var/obj/structure/chair/bench/seat = next ? origin.z121_bench_blocker(next) : null
	if(!seat && get_dist(origin, goal) > 1)
		next = get_step(origin, get_dir(origin, goal))
		seat = origin.z121_bench_blocker(next)
	if(!seat || attack_lane_clear(origin, goal, intent) || !sees(seat))
		return
	bench_origin = origin
	bench_step = next
	bench_goal = goal
	recap_bench_blocks++
	dummy_record?.event("长凳阻路", seat.density && seat.loc == next ? "凳面被占用" : "靠背挡路")

/datum/z121_ai_fight/proc/bench_route_advanced()
	if(is_searching() || last_seen_tile != bench_goal || !bench_origin.z121_bench_blocker(bench_step))
		clear_bench_route()
		return
	if(fighter.loc == bench_origin)
		return
	if(!bench_avoided)
		bench_avoided = TRUE
		recap_bench_avoids++
	if(fighter.a_intent && attack_lane_clear(fighter.loc, bench_goal, fighter.a_intent) && fighter.CanReach(enemy, fighter.get_active_held_item()))
		recap_bench_detours++
		dummy_record?.event("绕过长凳", "已进入攻击范围")
		clear_bench_route()

// 只记录 AI 自己迈步或起跳时的原生碰撞。规划失败、冷却等待和被击退都不算撞凳。
/datum/z121_ai_fight/proc/observe_bench_bump(mob/living/mover, atom/obstacle)
	SIGNAL_HANDLER
	if(moving && mover == fighter && istype(obstacle, /obj/structure/chair/bench) && last_bench_bump != world.time)
		last_bench_bump = world.time
		recap_bench_bumps++
		dummy_record?.event("移动撞到长凳")

// 只记本场实际撞停的有向边，不封整格或反方向。下一次撞停时回收过期记录。
/datum/z121_ai_fight/proc/step_recently_stopped(turf/origin, turf/destination)
	if(structure_stops && blocked_by_structure(origin, destination))
		return TRUE
	var/list/exits = stopped_edges?[origin]
	return exits && world.time < exits[destination]

/datum/z121_ai_fight/proc/remember_stopped_step(turf/origin, turf/destination)
	last_stop_at = world.time
	recap_stopped_steps++
	path = null
	repath_at = 0
	for(var/turf/tile as anything in stopped_edges)
		var/list/old = stopped_edges[tile]
		for(var/turf/exit_tile as anything in old)
			if(world.time >= old[exit_tile])
				old -= exit_tile
		if(!length(old))
			stopped_edges -= tile
	var/list/exits = stopped_edges?[origin]
	if(!exits)
		exits = list()
		LAZYSET(stopped_edges, origin, exits)
	// 重甲角色撞停同样会支付完整移动冷却。恢复移动后再保留一秒，确保有机会改道。
	exits[destination] = max(world.time, movement_ready_at()) + 1 SECONDS

// 同一处阻挡每秒重试。目标、可见障碍或预警变化仍能让路线提前失效。
/datum/z121_ai_fight/proc/approach_stalled()
	route_obstructed = TRUE
	repath_at = world.time + 1 SECONDS
	if(npc_pilot && targeting_disabled())
		primary_foe.route_retry_at = repath_at

/datum/z121_ai_fight/proc/resume_approach()
	if(bench_origin)
		bench_route_advanced()
	if(fire_route_blocker && fighter.a_intent)
		fire_route_advanced(fighter.a_intent)
	if(trap_route_blocker && fighter.a_intent)
		trap_route_advanced(fighter.a_intent)
	if(route_obstructed)
		recap_routes_resumed++
		route_obstructed = FALSE

// 只有普通接近的路线可以包含一次翻越。分开保存已翻越和仍可翻越的路径代价。
/datum/PathNode/z121_fight
	var/past_rail = FALSE

// 结构的 do_climb 只会向结构所在格走一步，还会把非密实的护栏改成密实。
// 改走玩家原生的步行跳跃，限制在相邻一格；跑跳会多落一格，不能用于这里。
/datum/z121_ai_fight/proc/rail_vault_ready()
	if(!chase_available() || fighter.m_intent != MOVE_INTENT_WALK || !(INTENT_JUMP in fighter.possible_mmb_intents) || !hand_ready())
		return FALSE
	if(recovering_stamina || fighter.buckled || fighter.has_buckled_mobs() || fighter.get_num_legs() < 2 || fighter.IsOffBalanced() || fighter.legcuffed || fighter.check_leg_grabbed(1) || fighter.check_leg_grabbed(2))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) || fighter.has_status_effect(/datum/status_effect/debuff/exposed))
		return FALSE
	// jump_action 的步行消耗是 20，get_jump_stam_cost 的估值偏低。留下一次快攻和防御储备。
	var/jump_cost = min(100, 20 + fighter.get_complex_pain() / 50 + (fighter.check_armor_skill() ? 0 : 50))
	var/obj/item/weapon = fighter.get_active_held_item()
	var/cheapest = INFINITY
	for(var/datum/intent/intent as anything in fighter.possible_a_intents)
		if(!protected_swing(intent) && usable_attack_intent(intent, weapon, check_cleave = FALSE))
			cheapest = min(cheapest, next_attack_cost(intent, weapon))
	if(cheapest == INFINITY || !can_spend_stamina(jump_cost + cheapest, defense_reserve(0)))
		return FALSE
	var/total = jump_cost + cheapest
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		total = ceil(total * 1.5)
	return HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_ENERGY) || fighter.energy > total

/datum/z121_ai_fight/proc/rail_vault_clear(turf/from, turf/landing, obj/structure/fluff/railing/rail)
	if(!from || !landing || from.z != landing.z || get_dist(from, landing) != 1 || !(get_dir(from, landing) in GLOB.cardinals))
		return FALSE
	if(!rail)
		rail = from.z121_rail_blocker(landing, fighter)
	if(!rail?.climbable || !rail.pass_throwing || rail.density || step_recently_stopped(from, landing) || enters_charge_lane(from, landing))
		return FALSE
	if(!isfloorturf(landing) || landing.z121_automatic_transfer() || istype(from, /turf/open/water) || warned_turfs[from] || warned_turfs[landing] || known_trap_on(landing) || !sees(landing) || !sees(rail))
		return FALSE
	if(from.z121_bench_blocker(landing))
		if(!bench_vault_skipped && from == fighter.loc && from == bench_origin && landing == bench_step)
			bench_vault_skipped = TRUE
			recap_bench_vaults_skipped++
			dummy_record?.event("长凳阻挡翻栏")
		return FALSE
	if(!safe_chase_surface(from) || !safe_chase_surface(landing) || !from.Adjacent(landing) || (locate(/obj/structure/stairs) in from))
		return FALSE
	if(!from.z121_check_destination(fighter, landing, null))
		return FALSE
	// 同格可能叠放多段护栏；木栅和其他密实障碍不可借跳跃穿过。
	for(var/obj/structure/fluff/railing/edge in from)
		if(edge.dir == get_dir(from, landing) && (!edge.climbable || !edge.pass_throwing || edge.density))
			return FALSE
	for(var/atom/movable/obstacle as anything in landing)
		if(obstacle.density || isliving(obstacle) || istype(obstacle, /obj/structure/stairs))
			return FALSE
		var/obj/structure/fluff/railing/edge = obstacle
		if(istype(edge) && !edge.CanPass(fighter, from) && (!edge.climbable || !edge.pass_throwing))
			return FALSE
	var/reach = max(1, visible_enemy_reach())
	if(get_dist(from, enemy) <= reach || get_dist(landing, enemy) <= reach)
		return FALSE
	var/list/impacts = possible_weapon_impacts()
	return isnull(impacts?[landing]) && step_exposure(from, landing, impacts) < 12

/datum/z121_ai_fight/proc/try_rail_vault(turf/landing)
	if(!validate() || moving || evading || world.time < movement_ready_at() || react_to_warnings())
		return FALSE
	var/turf/origin = fighter.loc
	if(!rail_vault_ready())
		return FALSE
	// 原生跳跃不经过 move_one。寻路可能已让出执行权，起跳前重新确认落点。
	var/turf/blocked_fire = blocking_fire(origin, landing)
	if(blocked_fire)
		note_fire_avoidance(blocked_fire)
		path = null
		repath_at = 0
		return FALSE
	if(visible_trap_on(landing) || !rail_vault_clear(origin, landing))
		return FALSE
	path = null
	repath_at = 0
	moving = TRUE
	recap_vault_attempts++
	attempted_tile = landing
	var/launched = fighter.jump_action(landing)
	if(QDELETED(src))
		return TRUE
	moving = FALSE
	attempted_tile = null
	if(resolve_structure_bump("翻越护栏"))
		return TRUE
	clear_turn_cache()
	// 原生跳跃会面向落点。侧向翻越后先恢复面敌，再按视锥复核目标。
	if(has_control())
		face_last_contact()
	if(!validate())
		return TRUE
	if(fighter.loc == landing)
		recap_vaults++
		resume_approach()
		last_footwork_origin = origin
	else if(fighter.loc == origin && launched)
		remember_stopped_step(origin, landing)
		approach_stalled()
	if(!QDELETED(src))
		react_to_warnings()
	return TRUE
