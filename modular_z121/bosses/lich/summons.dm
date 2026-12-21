// 前三波沿用原生骷髅攻击，末波的人形禁卫交由点化 AI 作战。
/mob/living/simple_animal/hostile/rogue/skeleton/z121_lich
	faction = list("lich")
	loot = list()
	wander = FALSE
	maxHealth = 150
	health = 150
	melee_damage_lower = 10
	melee_damage_upper = 25
	ai_controller = /datum/ai_controller/simple_skeleton/z121_lich

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich
	name = "骷髅守卫"
	faction = list("lich")
	loot = list()
	wander = FALSE
	maxHealth = 300
	health = 300
	melee_damage_lower = 25
	melee_damage_upper = 40
	ai_controller = /datum/ai_controller/simple_skeleton/z121_lich/elite

// 两种战斗控制器共用分区巡逻路线和每轮寻路预算。
/datum/z121_lich_guard_patrol
	var/patrol_zone = 0
	var/list/patrol_route = list()
	var/next_patrol_plan = 0

// 保留原生寻路和近战行为，取消自行索敌、反击、拆障碍及闲逛。
/datum/ai_controller/simple_skeleton/z121_lich
	var/datum/weakref/lich_ref
	var/datum/z121_lich_guard_patrol/patrol = new
	blackboard = list(BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/z121_lich())
	planning_subtrees = list(/datum/ai_planning_subtree/basic_melee_attack_subtree)
	idle_behavior = null

/datum/targetting_datum/basic/z121_lich/can_attack(mob/living/living_mob, atom/the_target)
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = living_mob.ai_controller
	return istype(guard_ai) && guard_ai.valid_order(the_target) && ..()

/datum/ai_controller/simple_skeleton/z121_lich/proc/can_fight()
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = pawn
	if(QDELETED(guard) || guard.client || guard.binded || !isturf(guard.loc) || guard.incapacitated())
		return FALSE
	return able_to_run() && !HAS_TRAIT(guard, TRAIT_PACIFISM)

/datum/ai_controller/simple_skeleton/z121_lich/proc/valid_order(atom/enemy)
	if(!isliving(enemy) || enemy != blackboard[BB_BASIC_MOB_CURRENT_TARGET] || ai_status == AI_STATUS_OFF || !can_fight())
		return FALSE
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = pawn
	return encounter && encounter.active() && get_dist(guard, enemy) <= guard.aggro_vision_range && !guard.faction_check_mob(enemy) && encounter.can_see_from(guard, enemy)

// 原生 process 在 CanReach 失败后仍会尝试侦测潜行。先撤掉已失去视野的目标。
/datum/ai_controller/simple_skeleton/z121_lich/process(delta_time)
	if(length(current_behaviors) && isliving(current_movement_target) && !valid_order(current_movement_target))
		order_attack(null)
		return
	return ..()

/datum/ai_controller/simple_skeleton/z121_lich/can_move()
	return ..() && valid_order(current_movement_target)

/datum/ai_controller/simple_skeleton/z121_lich/proc/order_attack(mob/living/enemy)
	if(QDELETED(pawn))
		return
	if(blackboard[BB_BASIC_MOB_CURRENT_TARGET] == enemy && (enemy || !length(current_behaviors)))
		if(enemy)
			wake_for_combat()
		return
	CancelActions()
	failed_sneak_check = 0
	movement_path = null
	clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)
	clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION)
	clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = pawn
	guard.LoseTarget()
	if(enemy)
		patrol.patrol_route.Cut()
		set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, enemy)
		wake_for_combat()

// 旧 hostile 受击时即使 AI_OFF 也会尝试侦测攻击者并追往弹道起点。
/mob/living/simple_animal/hostile/rogue/skeleton/z121_lich/FindTarget(list/possible_targets, HasTargetsList = 0)
	return null

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/FindTarget(list/possible_targets, HasTargetsList = 0)
	return null

/mob/living/simple_animal/hostile/rogue/skeleton/z121_lich/Goto(target, delay, minimum_distance)
	return FALSE

/mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/Goto(target, delay, minimum_distance)
	return FALSE

// 原生近战在挥击延时后再次调用 CanReach。此时若已经转火或脱战，旧挥击失效。
/mob/living/simple_animal/hostile/rogue/skeleton/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = ai_controller
	if(istype(guard_ai) && isliving(ultimate_target) && !guard_ai.valid_order(ultimate_target))
		return FALSE
	return ..()

/datum/z121_lich_controller
	var/list/guard_refs = list()
	var/guard_cursor = 0

/datum/z121_lich_controller/proc/spawn_guard(turf/tile, guard_type)
	var/mob/living/guard = new guard_type(tile)
	if(QDELETED(guard))
		return FALSE
	var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/royal = guard
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
	if((!istype(royal) && !istype(guard_ai)) || guard.loc != tile || guard.stat == DEAD || !battle_open())
		qdel(guard)
		return FALSE
	guard.mark_contract_spawned(dust_corpse = FALSE)
	guard_refs += WEAKREF(guard)
	RegisterSignal(guard, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(check_guard_step))
	if(istype(royal))
		royal.lich_ref = WEAKREF(src)
		royal.patrol.patrol_zone = guard_zone_by_tile[tile] || 1
		return TRUE
	guard_ai.lich_ref = WEAKREF(src)
	guard_ai.patrol.patrol_zone = guard_zone_by_tile[tile] || 1
	RegisterSignal(guard, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(check_guard_attack))
	if(istype(guard_ai, /datum/ai_controller/simple_skeleton/z121_lich/elite))
		// 原生 AI 用横纵距离之和取消追击。斜向九格可达 18，实际追击范围仍由 valid_order 限制。
		var/mob/living/simple_animal/hostile/rogue/skeleton/skeleton = guard
		guard_ai.max_target_distance = 2 * skeleton.aggro_vision_range
		RegisterSignal(guard, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_elite_damage))
	// 刚出现就能接战。潜行侦测仍只在每秒的常规索敌时进行。
	if(active() && guard_ai.can_fight())
		guard_ai.order_attack(choose_guard_target(guard, null, FALSE))
	return TRUE

/datum/z121_lich_controller/proc/check_guard_step(mob/living/guard, atom/destination)
	SIGNAL_HANDLER
	if(!in_arena(destination))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/z121_lich_controller/proc/check_guard_attack(mob/living/guard, atom/enemy)
	SIGNAL_HANDLER
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
	if(!istype(guard_ai) || !guard_ai.valid_order(enemy))
		return COMPONENT_HOSTILE_NO_PREATTACK

/datum/z121_lich_controller/proc/guards_engaged()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/royal = guard
		if(istype(royal) && royal.z121_npc_pilot?.fight && royal.should_target(royal.z121_npc_pilot.fight.enemy))
			return TRUE
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard?.ai_controller
		if(istype(guard_ai) && guard_ai.valid_order(guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
			return TRUE
	return FALSE

// 普通骷髅就近追击，精英拦截最接近大巫妖的敌人。只有原目标可以续追到九格。
/datum/z121_lich_controller/proc/choose_guard_target(mob/living/guard, mob/living/current, detect_sneak)
	var/mob/living/simple_animal/hostile/rogue/skeleton/skeleton = guard
	var/vision = istype(skeleton) ? initial(skeleton.vision_range) : 7
	var/pursuit = istype(skeleton) ? skeleton.aggro_vision_range : vision
	var/mob/living/defended = istype(guard, /mob/living/simple_animal/hostile/rogue/skeleton/z121_lich) ? guard : boss
	var/mob/living/chosen
	var/chosen_player = FALSE
	var/closest = INFINITY
	for(var/mob/living/enemy in hearers(pursuit, guard))
		if(enemy != current && get_dist(guard, enemy) > vision)
			continue
		if(guard.faction_check_mob(enemy) || !can_see_from(guard, enemy, detect_sneak))
			continue
		if(ishuman(guard))
			var/mob/living/carbon/human/royal = guard
			if(!royal.should_target(enemy) || !z121_visible_in_view(royal, enemy, world.view))
				continue
		var/is_player = enemy.client && !is_summon(enemy)
		if(chosen_player && !is_player)
			continue
		var/distance = get_dist(defended, enemy)
		if((is_player && !chosen_player) || distance < closest || (distance == closest && enemy == current))
			chosen = enemy
			chosen_player = is_player
			closest = distance
	return chosen

/datum/ai_controller/simple_skeleton/z121_lich/proc/stand_down()
	patrol.patrol_route.Cut()
	patrol.next_patrol_plan = 0
	order_attack(null)

/datum/ai_controller/simple_skeleton/z121_lich/elite/stand_down()
	forget_target()
	return ..()

/datum/z121_lich_controller/proc/stop_guards()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/royal = guard
		if(istype(royal) && !royal.client)
			royal.stand_down()
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard?.ai_controller
		if(istype(guard_ai) && !guard.client)
			guard_ai.stand_down()

/datum/z121_lich_controller/proc/command_guards()
	if(!length(guard_refs))
		return
	if(!active())
		stop_guards()
		return
	// 每轮最多替两名仆从规划新路线，轮换起点以免堵路时总是同一批仆从占用预算。
	var/plans_left = 2
	var/count = length(guard_refs)
	guard_cursor = (guard_cursor % count) + 1
	for(var/i in 1 to count)
		var/datum/weakref/guard_ref = guard_refs[((guard_cursor + i - 2) % count) + 1]
		var/mob/living/guard = guard_ref.resolve()
		if(!guard || guard.stat == DEAD || guard.client)
			continue
		var/datum/z121_lich_guard_patrol/patrol
		var/mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal/royal = guard
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
		if(istype(royal))
			if(!royal.ready_to_patrol(src))
				continue
			patrol = royal.patrol
		else if(istype(guard_ai))
			if(!guard_ai.can_fight() || !in_arena(guard))
				guard_ai.stand_down()
				continue
			var/mob/living/chosen = choose_guard_target(guard, guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET], TRUE)
			guard_ai.order_attack(chosen)
			var/datum/ai_controller/simple_skeleton/z121_lich/elite/elite_ai = guard_ai
			var/mob/living/simple_animal/skeleton = guard
			if(chosen || (istype(elite_ai) && elite_ai.search_until > world.time) || skeleton.swinging || !COOLDOWN_FINISHED(guard_ai, movement_cooldown))
				continue
			patrol = guard_ai.patrol
		else
			continue
		if(guard.anchored || guard.buckled || guard.pulledby || !(guard.mobility_flags & MOBILITY_MOVE))
			continue
		if(!length(patrol.patrol_route))
			if(!plans_left || !length(guard_zones) || world.time < patrol.next_patrol_plan)
				continue
			plans_left--
			plan_guard_patrol(guard, patrol)
		guard_patrol_step(guard, patrol, guard_ai)

/datum/z121_lich_controller/proc/guard_patrol_step(mob/living/guard, datum/z121_lich_guard_patrol/patrol, datum/ai_controller/simple_skeleton/z121_lich/guard_ai)
	var/list/route = patrol.patrol_route
	if(!length(route))
		return
	var/turf/origin = guard.loc
	var/turf/tile = route[length(route)]
	if(!tile || get_dist(origin, tile) != 1 || !(get_dir(origin, tile) in GLOB.cardinals) || !vacant(tile) || (locate(/obj/effect/curtain_fire) in tile) || !origin.reachableTurftest(guard, tile))
		route.Cut()
		return
	if(istype(guard_ai))
		COOLDOWN_START(guard_ai, movement_cooldown, guard_ai.movement_delay)
	route.len--
	guard.Move(tile, get_dir(origin, tile))
	if(!QDELETED(guard) && guard.loc != tile)
		route.Cut()

// 从各自出生的分区出发循环巡查。只读取地形，下一步才检查角色，避免借寻路追踪潜行者。
/datum/z121_lich_controller/proc/plan_guard_patrol(mob/living/guard, datum/z121_lich_guard_patrol/patrol)
	patrol.next_patrol_plan = world.time + 2 SECONDS
	var/turf/origin = guard.loc
	if(guard_zone_by_tile[origin] == patrol.patrol_zone)
		patrol.patrol_zone = patrol.patrol_zone % length(guard_zones) + 1
	var/list/sector = guard_zones[patrol.patrol_zone]
	if(!length(sector))
		patrol.patrol_zone = patrol.patrol_zone % length(guard_zones) + 1
		return
	var/turf/goal = pick(sector)
	var/list/queue = list(origin)
	var/list/parent = list()
	parent[origin] = origin
	var/index = 1
	var/turf/best
	var/best_distance = INFINITY
	while(index <= length(queue) && best_distance)
		var/turf/current = queue[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(current, direction)
			if(!tile || !guard_zone_by_tile[tile] || parent[tile] || !search_passage(guard, current, tile) || (locate(/obj/effect/curtain_fire) in tile))
				continue
			if(current == origin && (locate(/mob/living) in tile))
				continue
			parent[tile] = current
			queue += tile
			if(guard_zone_by_tile[tile] != patrol.patrol_zone)
				continue
			var/distance = get_dist(tile, goal)
			if(distance < best_distance)
				best_distance = distance
				best = tile
	if(!best)
		// 整片区域被封锁时先巡查下一区，下一轮仍可回访。
		patrol.patrol_zone = patrol.patrol_zone % length(guard_zones) + 1
		return
	while(best != origin)
		patrol.patrol_route += best
		best = parent[best]

/datum/z121_lich_controller/proc/clear_guards()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(guard)
			qdel(guard)
	guard_refs.Cut()
	guard_cursor = 0
