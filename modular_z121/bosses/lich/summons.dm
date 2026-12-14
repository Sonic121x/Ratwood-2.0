// 两种护卫沿用各自原生的外观、攻击意图和死亡流程。战斗结束时只清理本次召来的实例。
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
	ai_controller = /datum/ai_controller/simple_skeleton/z121_lich

// 保留原生寻路和近战行为，取消自行索敌、反击、拆障碍及闲逛。
/datum/ai_controller/simple_skeleton/z121_lich
	var/datum/weakref/lich_ref
	blackboard = list(BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/z121_lich())
	planning_subtrees = list(/datum/ai_planning_subtree/basic_melee_attack_subtree)
	idle_behavior = null

/datum/targetting_datum/basic/z121_lich/can_attack(mob/living/living_mob, atom/the_target)
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = living_mob.ai_controller
	return istype(guard_ai) && guard_ai.valid_order(the_target) && ..()

/datum/ai_controller/simple_skeleton/z121_lich/proc/valid_order(atom/enemy)
	if(!isliving(enemy) || enemy != blackboard[BB_BASIC_MOB_CURRENT_TARGET] || QDELETED(pawn))
		return FALSE
	var/datum/z121_lich_controller/encounter = lich_ref?.resolve()
	return encounter && encounter.active() && encounter.focus && encounter.in_arena(pawn) && encounter.can_see_unit(enemy)

/datum/ai_controller/simple_skeleton/z121_lich/can_move()
	return ..() && valid_order(current_movement_target)

/datum/ai_controller/simple_skeleton/z121_lich/proc/order_attack(mob/living/enemy)
	if(enemy && blackboard[BB_BASIC_MOB_CURRENT_TARGET] == enemy)
		return
	CancelActions()
	movement_path = null
	clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)
	clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION)
	clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = pawn
	guard.LoseTarget()
	if(enemy)
		set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, enemy)
		wake_for_combat()

// 旧 hostile 受击时即使 AI_OFF 也会尝试追往弹道起点，护卫仅使用上面的控制器。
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
	var/ordinary_spawned = 0
	var/elite_spawned = 0

/datum/z121_lich_controller/proc/summon_wave(elite, amount)
	if(!active() || amount <= 0)
		return 0
	var/count = 0
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(guard && guard.stat != DEAD && istype(guard, /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich) == elite)
			count++
	var/quota = elite ? min(2 - count, 4 - elite_spawned) : min(4 - count, 10 - ordinary_spawned)
	amount = min(amount, quota)
	if(amount <= 0)
		return 0
	var/list/places = list()
	var/turf/origin = get_turf(boss)
	for(var/turf/open/floor/tile in range(5, origin))
		if(get_dist(origin, tile) >= 2 && vacant(tile) && clear_path(origin, tile))
			places += tile
	var/guard_type = elite ? /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich : /mob/living/simple_animal/hostile/rogue/skeleton/z121_lich
	var/created = 0
	while(created < amount && length(places))
		var/turf/tile = pick_n_take(places)
		if(!vacant(tile))
			continue
		var/mob/living/simple_animal/hostile/rogue/skeleton/guard = new guard_type(tile)
		if(QDELETED(guard))
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
		guard_ai.lich_ref = WEAKREF(src)
		guard.mark_contract_spawned(dust_corpse = FALSE)
		guard_refs += WEAKREF(guard)
		RegisterSignal(guard, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(check_guard_step))
		RegisterSignal(guard, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(check_guard_attack))
		created++
	if(elite)
		elite_spawned += created
	else
		ordinary_spawned += created
	return created

/datum/z121_lich_controller/proc/check_guard_step(mob/living/guard, atom/destination)
	SIGNAL_HANDLER
	if(!in_arena(destination))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/datum/z121_lich_controller/proc/check_guard_attack(mob/living/guard, atom/enemy)
	SIGNAL_HANDLER
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
	if(!istype(guard_ai) || !guard_ai.valid_order(enemy))
		return COMPONENT_HOSTILE_NO_PREATTACK

/datum/z121_lich_controller/proc/command_guards()
	if(!length(guard_refs))
		return
	var/list/enemies = list()
	if(active() && focus)
		for(var/mob/living/player in visible_players)
			if(can_see_unit(player))
				enemies += player
		if(!(focus in enemies) && can_see_unit(focus))
			enemies += focus
		// 挑战者仍在场时，也可拦截其派到大巫妖身边的召唤物。
		for(var/mob/living/unit in range(3, boss))
			if(!valid_player(unit) && !(unit in enemies) && can_see_unit(unit))
				enemies += unit
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(!guard || guard.stat == DEAD || guard.client)
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
		if(!istype(guard_ai))
			continue
		// 普通骷髅就近追击，精英拦截最接近大巫妖的敌人。
		var/mob/living/defended = istype(guard, /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich) ? boss : guard
		var/mob/living/chosen
		var/closest = INFINITY
		for(var/mob/living/enemy in enemies)
			var/distance = get_dist(defended, enemy)
			if(distance < closest || (distance == closest && enemy == focus))
				chosen = enemy
				closest = distance
		guard_ai.order_attack(chosen)

/datum/z121_lich_controller/proc/clear_guards()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(guard)
			qdel(guard)
	guard_refs.Cut()
	ordinary_spawned = 0
	elite_spawned = 0
