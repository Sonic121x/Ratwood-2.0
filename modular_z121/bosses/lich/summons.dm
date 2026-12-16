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
	ai_controller = /datum/ai_controller/simple_skeleton/z121_lich/elite

// 保留原生寻路和近战行为，取消自行索敌、反击、拆障碍及闲逛。
/datum/ai_controller/simple_skeleton/z121_lich
	var/datum/weakref/lich_ref
	var/regrouping = FALSE
	var/taking_rally_step = FALSE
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
	var/next_rally = 0

/datum/z121_lich_controller/proc/spawn_guard(turf/tile, guard_type)
	var/mob/living/simple_animal/hostile/rogue/skeleton/guard = new guard_type(tile)
	if(QDELETED(guard))
		return FALSE
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
	if(!istype(guard_ai) || guard.loc != tile || guard.stat == DEAD || !active())
		qdel(guard)
		return FALSE
	guard_ai.lich_ref = WEAKREF(src)
	guard.mark_contract_spawned(dust_corpse = FALSE)
	guard_refs += WEAKREF(guard)
	RegisterSignal(guard, COMSIG_MOVABLE_PRE_MOVE, PROC_REF(check_guard_step))
	RegisterSignal(guard, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, PROC_REF(check_guard_attack))
	if(istype(guard_ai, /datum/ai_controller/simple_skeleton/z121_lich/elite))
		// 原生 AI 用横纵距离之和取消追击。斜向九格可达 18，实际追击范围仍由 valid_order 限制。
		guard_ai.max_target_distance = 2 * guard.aggro_vision_range
		RegisterSignal(guard, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_elite_damage))
	// 刚出现就能接战。潜行侦测仍只在每秒的常规索敌时进行。
	if(guard_ai.can_fight())
		guard_ai.order_attack(choose_guard_target(guard, null, FALSE))
	return TRUE

/datum/z121_lich_controller/proc/check_guard_step(mob/living/guard, atom/destination)
	SIGNAL_HANDLER
	if(!in_arena(destination))
		return COMPONENT_MOVABLE_BLOCK_PRE_MOVE
	var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
	if(!istype(guard_ai) || !guard_ai.taking_rally_step)
		return
	var/turf/step = destination
	if(!isturf(step) || !vacant(step) || !step.can_traverse_safely(guard) || (locate(/obj/effect/curtain_fire) in step))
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

// 普通骷髅就近追击，精英拦截最接近大巫妖的敌人。只有原目标可以续追到九格。
/datum/z121_lich_controller/proc/choose_guard_target(mob/living/simple_animal/hostile/rogue/skeleton/guard, mob/living/current, detect_sneak)
	var/mob/living/defended = istype(guard, /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich) ? boss : guard
	var/mob/living/chosen
	var/chosen_player = FALSE
	var/closest = INFINITY
	for(var/mob/living/enemy in hearers(guard.aggro_vision_range, guard))
		if(enemy != current && get_dist(guard, enemy) > initial(guard.vision_range))
			continue
		if(guard.faction_check_mob(enemy) || !can_see_from(guard, enemy, detect_sneak))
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

/datum/z121_lich_controller/proc/command_guards()
	if(!length(guard_refs))
		return
	var/can_command = active()
	var/can_rally = can_command && phase >= 2 && world.time >= next_rally && world.time >= recover_until
	can_rally = can_rally && !pending && !blink_destination && !boss.swinging && health_phase() <= phase
	var/issued_rally = FALSE
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/simple_animal/hostile/rogue/skeleton/guard = guard_ref.resolve()
		if(!guard || guard.stat == DEAD || guard.client)
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/guard_ai = guard.ai_controller
		if(!istype(guard_ai))
			continue
		var/datum/ai_controller/simple_skeleton/z121_lich/elite/elite_ai = guard_ai
		if(!can_command || !guard_ai.can_fight() || !in_arena(guard))
			if(istype(elite_ai))
				elite_ai.forget_target()
			guard_ai.regrouping = FALSE
			guard_ai.order_attack(null)
			continue
		var/mob/living/chosen = choose_guard_target(guard, guard_ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET], TRUE)
		guard_ai.order_attack(chosen)
		if(chosen || get_dist(guard, boss) <= 2 || (istype(elite_ai) && elite_ai.search_until > world.time))
			guard_ai.regrouping = FALSE
			continue
		if(guard.anchored || guard.buckled || guard.pulledby || guard.swinging || !(guard.mobility_flags & MOBILITY_MOVE))
			continue
		// 失去目标时远处的仆从自行回靠。号令只召回闲置者，重新发现敌人就能恢复追击。
		if(can_rally && !guard_ai.regrouping)
			if(!issued_rally)
				issue_rally()
				issued_rally = TRUE
			guard_ai.regrouping = TRUE
		if(guard_ai.regrouping || get_dist(guard, boss) > 4)
			// 单步绕障，不把主人写入近战目标，也不留下脱战后继续执行的移动指令。
			guard_ai.taking_rally_step = TRUE
			step_to(guard, boss, guard_ai.regrouping ? 2 : 4, guard_ai.movement_delay)
			guard_ai.taking_rally_step = FALSE

/datum/z121_lich_controller/proc/issue_rally()
	next_rally = world.time + 6 SECONDS
	announce(span_warning("亡者号令！大巫妖喝道：“归阵，护卫我的王座！”"))
	track_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7(boss.loc, 1 SECONDS, GLOW_COLOR_ZIZO))
	track_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(boss.loc))
	playsound(boss, 'sound/magic/magnet.ogg', 65, TRUE)

/datum/z121_lich_controller/proc/clear_guards()
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(guard)
			qdel(guard)
	guard_refs.Cut()
