// Ratwood AI adapters for Superlagg's Coyote Bayou RTS commands (PR #5423).
#define COMSIG_Z121_RTS_COMMAND "z121_rts_command"
/mob/living
	var/datum/rts_move_order/rts_order
	// 非点化单位也可能正在执行带读条的手动攻击。选择单位本身不算操控。
	var/rts_strikes_in_progress = 0

/mob/living/proc/rts_eligible()
	if(QDELETED(src) || stat != CONSCIOUS || health <= 0 || !isturf(loc))
		return FALSE
	if(client || key || mind?.key || lastKnownIP || summoner || GetComponent(/datum/component/conjured_minion))
		return FALSE
	if(!rts_is_wild_unit())
		return FALSE
	// Older summoning spells record ownership only as "[caster's name]_faction".
	for(var/tag in faction)
		if(istext(tag) && copytext(tag, -8) == "_faction")
			return FALSE
	return TRUE

/mob/living/proc/rts_is_wild_unit()
	return FALSE

/mob/living/simple_animal/rts_is_wild_unit()
	if(owner || tame || ssaddle || has_buckled_mobs() || binded)
		return FALSE
	if(ai_controller?.blackboard[BB_HOSTILE_FRIEND] || ai_controller?.blackboard[BB_BASIC_MOB_TAMED])
		return FALSE
	return ai_controller || can_have_ai

/mob/living/simple_animal/pet/familiar/rts_is_wild_unit()
	return !familiar_summoner && ..()

/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser/rts_is_wild_unit()
	return !owner_mob && !conjurer_ckey && ..()

/mob/living/carbon/human/rts_is_wild_unit()
	return aggressive && initial(mode) != NPC_AI_OFF && mode != NPC_AI_OFF && !last_mind?.key

/mob/living/carbon/human/species/skeleton/npc/summoned/rts_is_wild_unit()
	return !caster && ..()

/mob/living/proc/rts_move(datum/rts_session/session, turf/destination)
	if(!session?.is_active() || !rts_eligible() || QDELETED(destination) || destination.z != z)
		return FALSE
	QDEL_NULL(rts_order)
	if(get_dist(src, destination) > 2)
		new /datum/rts_move_order(src, session, destination)
	return TRUE

/mob/living/proc/rts_cancel_move(datum/rts_session/session)
	if(rts_order && rts_order.commander == session)
		qdel(rts_order)

// Only outstanding orders are processed. Selection alone never wakes a unit.
/datum/rts_move_order
	var/mob/living/unit
	var/datum/rts_session/commander
	var/turf/destination
	var/turf/waypoint
	var/woke_controller = FALSE
	var/best_distance
	var/progress_deadline
	var/next_step_time

/datum/rts_move_order/New(mob/living/mover, datum/rts_session/session, turf/goal)
	unit = mover
	commander = session
	destination = goal
	unit.rts_order = src
	SEND_SIGNAL(unit, COMSIG_Z121_RTS_COMMAND)
	commander.ordered_units |= unit
	best_distance = get_dist(unit, goal)
	progress_deadline = world.time + 10 SECONDS
	RegisterSignal(unit, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOVABLE_BUCKLE), PROC_REF(end_order))
	RegisterSignal(goal, COMSIG_QDELETING, PROC_REF(end_order))
	walk(unit, 0)
	if(ishuman(unit))
		var/mob/living/carbon/human/human = unit
		human.z121_npc_pilot?.fight?.finish("指挥官已下达移动命令。")
		human.clear_path()
		human.handle_ai()
	else if(unit.ai_controller)
		unit.ai_controller.CancelActions()
		unit.ai_controller.movement_path = null
		unit.ai_controller.clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)
	else if(ishostile(unit))
		var/mob/living/simple_animal/hostile/hostile = unit
		hostile.LoseTarget()
	START_PROCESSING(SSfastprocess, src)

/datum/rts_move_order/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(destination)
		UnregisterSignal(destination, COMSIG_QDELETING)
	if(unit)
		UnregisterSignal(unit, list(COMSIG_QDELETING, COMSIG_MOB_DEATH, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOVABLE_BUCKLE))
		commander?.ordered_units.Remove(unit)
		if(unit.rts_order == src)
			unit.rts_order = null
			if(!QDELETED(unit))
				if(ishuman(unit))
					var/mob/living/carbon/human/human = unit
					human.clear_path()
				else if(unit.ai_controller)
					var/datum/ai_controller/controller = unit.ai_controller
					if(controller.movement_target_source == /datum/ai_behavior/travel_towards_atom/rts)
						controller.CancelActions()
						controller.movement_path = null
						controller.clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)
					if(woke_controller)
						controller.reset_ai_status()
	unit = null
	commander = null
	destination = null
	waypoint = null
	return ..()

/datum/rts_move_order/proc/end_order(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/rts_move_order/proc/is_current()
	return !QDELETED(src) && !QDELETED(unit) && unit.rts_order == src && commander?.is_active() && unit.rts_eligible() && !QDELETED(destination) && unit.z == destination.z

/datum/rts_move_order/process()
	if(!is_current())
		qdel(src)
		return
	var/distance = get_dist(unit, destination)
	if(distance < best_distance)
		best_distance = distance
		progress_deadline = world.time + 10 SECONDS
	if(distance <= 2 || world.time >= progress_deadline)
		qdel(src)
		return
	if(ishuman(unit))
		var/mob/living/carbon/human/human = unit
		human.handle_ai()
		return
	if(unit.ai_controller)
		var/datum/ai_controller/controller = unit.ai_controller
		if(controller.ai_status != AI_STATUS_ON)
			woke_controller = TRUE
			controller.set_ai_status(AI_STATUS_ON)
		var/turf/leg = get_waypoint(controller.max_target_distance)
		if(controller.movement_target_source != /datum/ai_behavior/travel_towards_atom/rts || controller.current_movement_target != leg)
			controller.CancelActions()
			controller.queue_behavior(/datum/ai_behavior/travel_towards_atom/rts, leg)
		return
	if(world.time < next_step_time || unit.incapacitated() || !(unit.mobility_flags & MOBILITY_MOVE) || unit.buckled || unit.is_move_blocked_by_grab())
		return
	var/delay = unit.cached_multiplicative_slowdown
	if(ishostile(unit))
		var/mob/living/simple_animal/hostile/hostile = unit
		delay = hostile.move_to_delay
	next_step_time = world.time + max(1, delay)
	step_to(unit, destination, 2, delay)

/datum/ai_behavior/travel_towards_atom/rts
	required_distance = 2

// Bound each leg to the native planner's search radius, including diagonal travel.
/datum/rts_move_order/proc/get_waypoint(max_distance)
	if(!QDELETED(waypoint) && get_dist(unit, waypoint) > 2 && get_dist_3d(unit, waypoint) <= max_distance)
		return waypoint
	if(get_dist_3d(unit, destination) <= max_distance)
		waypoint = destination
	else
		for(var/turf/along as anything in getline(unit, destination))
			if(get_dist_3d(unit, along) > max_distance)
				break
			waypoint = along
	return waypoint

/datum/rts_move_order/proc/advance_human(mob/living/carbon/human/human)
	if(!is_current() || get_dist(human, destination) <= 2 || human.IsDeadOrIncap() || human.IsStandingStill())
		return
	var/turf/leg = get_waypoint(24)
	if(human.pathfinding_target != leg)
		human.clear_path()
	if(!length(human.myPath) && !human.start_pathing_to(leg))
		return
	if(!is_current())
		return
	human.steps_moved_this_turn = 0
	human.move_along_path()

/mob/living/proc/rts_strike(atom/aim, ranged_order, datum/rts_session/session)
	set waitfor = FALSE
	if(!session?.is_active() || !rts_eligible() || QDELETED(aim) || aim == src || z != aim.z || incapacitated() || next_move > world.time)
		return
	var/mob/living/carbon/human/human = src
	var/datum/z121_npc_pilot/pilot = istype(human) ? human.z121_npc_pilot : null
	if(pilot?.rts_attacking)
		return
	if(pilot)
		pilot.rts_attacking = TRUE
	// 指挥读条中可以解除点化。对手是否仍受指挥由身体记录，独立于点化对象。
	rts_strikes_in_progress++
	try
		SEND_SIGNAL(src, COMSIG_Z121_RTS_COMMAND)
		pilot?.fight?.finish("指挥官已下达攻击命令。")
		rts_execute_strike(aim, ranged_order, session)
	catch(var/exception/error)
		rts_strikes_in_progress--
		if(!QDELETED(pilot))
			pilot.rts_attacking = FALSE
		throw error
	rts_strikes_in_progress--
	if(!QDELETED(pilot))
		pilot.rts_attacking = FALSE

/mob/living/proc/rts_execute_strike(atom/aim, ranged_order, datum/rts_session/session)
	if(ranged_order)
		rts_use_ranged(aim, session)
		return
	var/turf/nearby = get_step(src, get_dir(src, aim))
	if(!nearby || !Adjacent(nearby))
		return
	var/atom/victim
	if(isliving(aim) && Adjacent(aim))
		victim = aim
	else
		for(var/mob/living/other in nearby)
			if(other != src && other.stat != DEAD && Adjacent(other))
				victim = other
				break
	if(!victim)
		victim = nearby
	face_atom(victim)
	rts_use_melee(victim)

/mob/living/proc/rts_use_melee(atom/victim)
	return

/mob/living/simple_animal/rts_use_melee(atom/victim)
	if(isliving(victim) && melee_damage_upper > 0 && melee_cooldown <= world.time)
		changeNext_move(CLICK_CD_MELEE)
		used_intent = a_intent
		UnarmedAttack(victim, TRUE)

/mob/living/simple_animal/hostile/rts_use_melee(atom/victim)
	if(isturf(victim) && environment_smash)
		changeNext_move(CLICK_CD_MELEE)
		DestroyObjectsInDirection(get_dir(src, victim))
		return
	var/atom/previous_target = target
	. = ..()
	if(target == victim)
		target = previous_target

/mob/living/carbon/human/rts_use_melee(atom/victim)
	if(isliving(victim))
		var/mob/living/previous_target = target
		target = victim
		monkey_attack(victim)
		if(target == victim)
			target = previous_target
		return
	var/obj/item/weapon = get_active_held_item()
	if(!weapon?.force)
		return
	for(var/obj/structure/structure in victim)
		if(structure.density && Adjacent(structure))
			rog_intent_change(1)
			weapon.melee_attack_chain(src, structure)
			return

/mob/living/proc/rts_use_ranged(atom/aim, datum/rts_session/session)
	return FALSE

/mob/living/simple_animal/hostile/rts_use_ranged(atom/aim, datum/rts_session/session)
	var/datum/action/cooldown/mob_cooldown/ability = ai_controller?.blackboard[BB_TARGETED_ACTION]
	if(ability?.IsAvailable() && !ability.action_disabled)
		var/ability_range = 0
		if(istype(ability, /datum/action/cooldown/mob_cooldown/fire_breath))
			var/datum/action/cooldown/mob_cooldown/fire_breath/breath = ability
			ability_range = breath.fire_range
		else if(istype(ability, /datum/action/cooldown/mob_cooldown/stone_throw))
			var/datum/action/cooldown/mob_cooldown/stone_throw/stone = ability
			ability_range = stone.range - 1
		if(ability_range && get_dist(src, aim) <= ability_range && can_see(src, aim, ability_range))
			face_atom(aim)
			return ability.Trigger(target = aim)
	if(!ranged || ranged_cooldown > world.time || get_dist(src, aim) > aggro_vision_range || (!ranged_ignores_vision && !can_see(src, aim, aggro_vision_range)))
		return FALSE
	face_atom(aim)
	OpenFire(aim)
	return TRUE

/mob/living/carbon/human/rts_use_ranged(atom/aim, datum/rts_session/session)
	var/obj/item/gun/weapon = get_active_held_item()
	if(!istype(weapon) || !weapon.can_trigger_gun(src) || !weapon.can_shoot() || !weapon.chambered?.BB)
		return FALSE
	var/shot_range = weapon.chambered.BB.range
	if(get_dist(src, aim) > shot_range || !can_see(src, aim, shot_range))
		return FALSE
	for(var/datum/intent/shoot_intent as anything in possible_a_intents)
		if(!shoot_intent.tranged || !shoot_intent.can_charge(aim))
			continue
		rog_intent_change(possible_a_intents.Find(shoot_intent))
		face_atom(aim)
		var/charge_time = shoot_intent.get_chargetime()
		if(charge_time)
			if(doing)
				return FALSE
			shoot_intent.prewarning()
			shoot_intent.z121_observe_ranged_start()
			changeNext_move(charge_time)
			if(!do_after(src, charge_time, progress = FALSE))
				return FALSE
		if(!session?.is_active() || !rts_eligible() || incapacitated() || QDELETED(aim) || z != aim.z || !can_see(src, aim, shot_range))
			return FALSE
		if(get_active_held_item() != weapon || used_intent != shoot_intent || !weapon.can_shoot())
			return FALSE
		if(!stamina_add(shoot_intent.get_releasedrain()))
			return FALSE
		changeNext_move(shoot_intent.clickcd)
		return weapon.afterattack(aim, src, Adjacent(aim), null)
	return FALSE
