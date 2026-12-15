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
		if(get_dist(origin, tile) >= 2 && vacant(tile) && !fire_at(tile) && clear_path(origin, tile))
			places += tile
	var/guard_type = elite ? /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich : /mob/living/simple_animal/hostile/rogue/skeleton/z121_lich
	var/created = 0
	while(created < amount && length(places))
		var/turf/tile = pick_n_take(places)
		if(!vacant(tile) || fire_at(tile))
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

/datum/z121_lich_controller/proc/guards_engaged()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard?.ai_controller
		if(istype(guard_ai) && guard_ai.valid_order(guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
			return TRUE
	return FALSE

/datum/z121_lich_controller/proc/command_guards()
	if(!length(guard_refs))
		return
	var/can_command = active()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/simple_animal/hostile/rogue/skeleton/guard = guard_ref.resolve()
		if(!guard || guard.stat == DEAD || guard.client)
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
		if(!istype(guard_ai))
			continue
		if(!can_command || !guard_ai.can_fight() || !in_arena(guard))
			guard_ai.order_attack(null)
			continue
		// 普通骷髅就近追击，精英拦截最接近大巫妖的敌人。
		var/mob/living/defended = istype(guard, /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich) ? boss : guard
		var/mob/living/current = guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
		var/mob/living/chosen
		var/chosen_player = FALSE
		var/closest = INFINITY
		// 各自发现七格内的敌人，只有原目标可以续追到九格。仅此处主动侦测。
		for(var/mob/living/enemy in hearers(guard.aggro_vision_range, guard))
			if(enemy != current && get_dist(guard, enemy) > initial(guard.vision_range))
				continue
			if(guard.faction_check_mob(enemy) || !can_see_from(guard, enemy, TRUE))
				continue
			var/is_player = enemy.client && !is_summon(enemy)
			if(chosen_player && !is_player)
				continue
			var/distance = get_dist(defended, enemy)
			if((is_player && !chosen_player) || distance < closest || (distance == closest && enemy == current))
				chosen = enemy
				chosen_player = is_player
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
