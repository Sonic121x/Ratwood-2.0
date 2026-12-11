/datum/z121_ai_fight
	var/datum/weakref/dropped_weapon
	var/dropped_from_active = FALSE
	var/needs_backup_hand = FALSE
	var/stepped_for_weapon = FALSE
	var/pickup_attempt_opening

// 原生缴械会先从手中落地，再将同一件物品掷出。收进容器、放入装备槽不经过这个入口。
/mob/living/carbon/human/dropItemToGround(obj/item/I, force = FALSE, silent = TRUE)
	var/datum/z121_ai_fight/session = client?.z121_fight
	var/hand
	var/was_active
	if(session && session.fighter == src && !QDELETED(I) && !I.obj_broken)
		hand = get_held_index_of_item(I)
		was_active = hand == active_hand_index
		if(hand && !session.intent_index(was_active ? possible_a_intents : possible_offhand_intents, I, null))
			hand = null
	. = ..()
	if(. && hand && !QDELETED(session) && client?.z121_fight == session && !QDELETED(I) && isturf(I.loc))
		session.note_dropped_weapon(I, was_active)

/datum/z121_ai_fight/proc/note_dropped_weapon(obj/item/weapon, was_active)
	if(was_active)
		needs_backup_hand = TRUE
	else if(dropped_from_active && dropped_weapon?.resolve())
		return
	forget_dropped_weapon()
	dropped_weapon = WEAKREF(weapon)
	dropped_from_active = was_active
	RegisterSignal(weapon, COMSIG_MOVABLE_MOVED, PROC_REF(check_weapon_move))
	RegisterSignal(weapon, COMSIG_ITEM_PICKUP, PROC_REF(forget_dropped_weapon))

/datum/z121_ai_fight/proc/check_weapon_move(obj/item/weapon, atom/old_loc)
	SIGNAL_HANDLER
	// 只跟随原生缴械的抛投。若被拿走、拖走、移层或收进容器，之后再落地也不认领。
	if(!weapon.throwing || !isturf(weapon.loc) || weapon.z != old_loc?.z)
		forget_dropped_weapon()

/datum/z121_ai_fight/proc/forget_dropped_weapon()
	SIGNAL_HANDLER
	var/obj/item/weapon = dropped_weapon?.resolve()
	if(weapon)
		UnregisterSignal(weapon, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_PICKUP))
	dropped_weapon = null
	dropped_from_active = FALSE
	stepped_for_weapon = FALSE
	pickup_attempt_opening = null

/datum/z121_ai_fight/proc/usable_melee_index(hand)
	var/obj/item/weapon = fighter.get_item_for_held_index(hand)
	if(weapon?.obj_broken || !fighter.has_hand_for_held_index(hand, !!weapon) || fighter.check_arm_grabbed(hand))
		return 0
	if(hand == fighter.active_hand_index)
		return intent_index(fighter.possible_a_intents, weapon, fighter.a_intent)
	return intent_index(fighter.possible_offhand_intents, weapon, fighter.o_intent)

/datum/z121_ai_fight/proc/ready_disarmed_hand()
	if(!needs_backup_hand)
		return FALSE
	if(pressed_intent)
		cancel_press()
	if(fighter.doing || fighter.is_swinging() || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	needs_backup_hand = FALSE
	var/other = fighter.get_inactive_hand_index()
	if(!usable_melee_index(other))
		return FALSE
	if(usable_melee_index(fighter.active_hand_index))
		if(fighter.get_active_held_item())
			return FALSE
		if(!fighter.get_inactive_held_item() && (fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) || !fighter.has_hand_for_held_index(other, TRUE)))
			return FALSE
	hands_changed = TRUE
	return fighter.swap_hand(other)

/datum/z121_ai_fight/proc/weapon_pickup_hand(obj/item/weapon)
	var/hand = fighter.active_hand_index
	var/obj/item/held = fighter.get_active_held_item()
	if(held?.wielded)
		return
	if(held || !fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand))
		hand = fighter.get_inactive_hand_index()
	if(fighter.get_item_for_held_index(hand) || !fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand))
		return
	if(weapon.twohands_required)
		var/other = 3 - hand
		if(fighter.get_item_for_held_index(other) || !fighter.has_hand_for_held_index(other, TRUE) || fighter.check_arm_grabbed(other))
			return
	return hand

/datum/z121_ai_fight/proc/weapon_recovery_safe(obj/item/weapon)
	if(QDELETED(weapon) || !isturf(weapon.loc) || weapon.throwing || weapon.pulledby || weapon.anchored || weapon.obj_broken)
		return FALSE
	if(!(weapon.interaction_flags_item & INTERACT_ITEM_ATTACK_HAND_PICKUP) || weapon.w_class >= WEIGHT_CLASS_GIGANTIC || (weapon.resistance_flags & ON_FIRE) || weapon.acid_level > 20)
		return FALSE
	if(!group_mindlink_visible(fighter, weapon))
		return FALSE
	var/turf/tile = weapon.loc
	if(warned_turfs[tile] || !tile.can_traverse_safely(fighter) || !safe_chase_surface(tile) || visible_trap_on(tile))
		return FALSE
	for(var/mob/living/occupant in tile)
		if(occupant != fighter)
			return FALSE
	return TRUE

/datum/z121_ai_fight/proc/can_recover_during(opening)
	// 佯攻只干扰防守，对方仍然可以直接出手。
	if(opening <= SSfastprocess.wait || world.time < feint_opening_until || enemy.atkswinging || enemy.is_swinging() || enemy_hand_may_answer())
		return FALSE
	if(pressed_intent || releasing || fighter.atkswinging || fighter.is_swinging() || fighter.pulledby || fighter.pulling || fighter.doing || fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	return !evading && !warned_turfs[fighter.loc] && world.time >= max(fighter.next_move, special_recovery_until) && fighter.next_click < world.time && (fighter.mobility_flags & MOBILITY_PICKUP)

/datum/z121_ai_fight/proc/try_recover_weapon(opening)
	if(!dropped_weapon || pickup_attempt_opening == enemy_opening_until || !can_recover_during(opening))
		return FALSE
	var/obj/item/weapon = dropped_weapon.resolve()
	if(!weapon || get_dist(fighter, weapon) > 2 || !weapon_recovery_safe(weapon))
		return FALSE
	var/hand = weapon_pickup_hand(weapon)
	if(!hand || (hand == 1 ? fighter.next_lmove : fighter.next_rmove) > world.time)
		return FALSE
	if(!fighter.Adjacent(weapon))
		if(stepped_for_weapon || world.time < player.move_delay || !can_walk_for_combat() || fighter.m_intent == MOVE_INTENT_RUN)
			return FALSE
		var/turf/origin = fighter.loc
		var/list/visible = view(player.view, fighter)
		var/turf/best
		var/best_range = -1
		var/turf/predicted = forecast_enemy_tile(SSfastprocess.wait)
		if(predicted == weapon.loc)
			return FALSE
		// 只走一格可见的正交地面，避免斜移分步时擦过火面或停在障碍旁。
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(origin, direction)
			var/move_time = evasion_step_interval(origin, direction)
			if(!step || step == predicted || opening <= max(SSfastprocess.wait, move_time) + SSfastprocess.wait)
				continue
			if(!step.Adjacent(weapon.loc, weapon, fighter) || !clear_chase_step(origin, step, visible) || !step.can_traverse_safely(fighter))
				continue
			var/enemy_range = get_dist(step, enemy)
			if(enemy_range > best_range)
				best_range = enemy_range
				best = step
		if(!best || !move_one(best))
			return QDELETED(src)
		stepped_for_weapon = TRUE
		path = null
		repath_at = 0
		blocked_since = null
		return TRUE
	return pick_up_lost_weapon(weapon, hand)

/datum/z121_ai_fight/proc/pick_up_lost_weapon(obj/item/weapon, hand)
	var/previous_hand = fighter.active_hand_index
	var/obj/item/backup = fighter.get_active_held_item()
	var/prefer_recovered = dropped_from_active
	pickup_attempt_opening = enemy_opening_until
	hands_changed = TRUE
	if(hand != previous_hand && !fighter.swap_hand(hand))
		return FALSE
	if(!validate())
		return TRUE
	if(!react_to_warnings() && can_recover_during(opening_time_left()) && weapon_recovery_safe(weapon) && dropped_weapon?.resolve() == weapon && fighter.active_hand_index == hand && weapon_pickup_hand(weapon) == hand && fighter.Adjacent(weapon) && fighter.CanReach(weapon) && hand_ready())
		touch_dropped_weapon(weapon)
	if(!validate())
		return TRUE
	var/obj/item/current = fighter.get_active_held_item()
	if(prefer_recovered && !QDELETED(weapon) && current == weapon)
		if(!gripped_weapon)
			prepare_starting_grip()
	else if(hand != previous_hand && fighter.get_inactive_held_item() == backup && !current?.wielded && !fighter.has_status_effect(/datum/status_effect/buff/clash))
		fighter.swap_hand(previous_hand)
	return TRUE

// 战斗模式下用拳击点击物品会损坏它。走与玩家相同的触碰/抓取点击，保留拾取限制与原生冷却。
/datum/z121_ai_fight/proc/touch_dropped_weapon(obj/item/weapon)
	var/datum/intent/touch = locate(/datum/intent/unarmed/help) in fighter.possible_a_intents
	if(!touch)
		touch = locate(/datum/intent/unarmed/grab) in fighter.possible_a_intents
	if(!touch)
		return
	var/previous_index = fighter.possible_a_intents.Find(fighter.a_intent)
	var/hand = fighter.active_hand_index
	fighter.rog_intent_change(fighter.possible_a_intents.Find(touch))
	pressed_intent = touch
	player.handle_left_click(weapon, weapon.loc, SKIN_MAPWINDOW_MAP, "left=1", list(LEFT_CLICK = TRUE))
	if(validate() && pressed_intent == touch && fighter.atkswinging == LEFT_CLICK && fighter.used_intent == touch && dropped_weapon?.resolve() == weapon && weapon_recovery_safe(weapon))
		fighter.ClickOn(weapon, "left=1")
	if(!validate())
		return
	cancel_press()
	if(previous_index && fighter.active_hand_index == hand && !fighter.get_active_held_item() && fighter.a_intent == touch)
		fighter.rog_intent_change(previous_index)
