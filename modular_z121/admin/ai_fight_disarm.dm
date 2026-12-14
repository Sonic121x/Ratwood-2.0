/datum/z121_weapon_drop
	var/datum/weakref/weapon_ref
	var/hand
	var/stepped = FALSE
	var/skipped_unsafe = FALSE
	var/next_attempt = 0
	var/attempted_opening

/datum/z121_ai_fight
	var/datum/z121_weapon_drop/lost_main
	var/datum/z121_weapon_drop/lost_side
	var/needs_backup_hand = FALSE
	var/list/recap_weapon_drops = list(0, 0)
	var/list/recap_weapon_pickups = list(0, 0)
	var/list/recap_weapon_skips = list(0, 0)

// 原生缴械会先从手中落地，再将同一件物品掷出。收进容器、放入装备槽不经过这个入口。
/mob/living/carbon/human/dropItemToGround(obj/item/I, force = FALSE, silent = TRUE)
	var/datum/z121_ai_fight/session = z121_combat_ai
	var/hand
	var/was_active
	if(session && session.fighter == src && !QDELETED(I) && !I.obj_broken && (I in session.original_items))
		hand = get_held_index_of_item(I)
		was_active = hand == active_hand_index
		if(hand && !session.intent_index(was_active ? possible_a_intents : possible_offhand_intents, I, null))
			hand = null
	. = ..()
	if(. && hand && !QDELETED(session) && z121_combat_ai == session && !QDELETED(I) && isturf(I.loc))
		session.note_dropped_weapon(I, was_active)

/datum/z121_ai_fight/proc/note_dropped_weapon(obj/item/weapon, was_active)
	// 原生换手和再次拾取均可能改变当前手位。原武器始终按开战时所在的手登记。
	var/hand = original_items.Find(weapon)
	if(!hand || hand > 2 || (hand == original_hand ? lost_main : lost_side))
		return
	if(was_active)
		needs_backup_hand = TRUE
	var/datum/z121_weapon_drop/loss = new
	loss.weapon_ref = WEAKREF(weapon)
	loss.hand = hand
	if(hand == original_hand)
		lost_main = loss
	else
		lost_side = loss
	recap_weapon_drops[hand]++
	dummy_record?.weapon_change("武器掉落", weapon, hand == original_hand ? "开场主手" : "开场副手")
	RegisterSignal(weapon, COMSIG_MOVABLE_MOVED, PROC_REF(check_weapon_move))
	RegisterSignal(weapon, list(COMSIG_ITEM_PICKUP, COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(forget_dropped_weapon))

/datum/z121_ai_fight/proc/check_weapon_move(obj/item/weapon, atom/old_loc)
	SIGNAL_HANDLER
	// 只跟随原生缴械的抛投。若被拿走、拖走、移层或收进容器，之后再落地也不认领。
	if(!weapon.throwing || !isturf(weapon.loc) || weapon.z != old_loc?.z)
		forget_dropped_weapon(weapon)

/datum/z121_ai_fight/proc/forget_dropped_weapon(obj/item/weapon)
	SIGNAL_HANDLER
	// 单件物品的信号只清理自身。会话退出时无参调用，撤销两件武器的监听。
	for(var/datum/z121_weapon_drop/loss in list(lost_main, lost_side))
		var/obj/item/tracked = loss.weapon_ref.resolve()
		if(weapon && tracked && tracked != weapon)
			continue
		if(tracked)
			UnregisterSignal(tracked, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_PICKUP, COMSIG_ITEM_BROKEN, COMSIG_QDELETING))
		if(loss == lost_main)
			lost_main = null
		else
			lost_side = null

/datum/z121_ai_fight/proc/skip_unsafe_pickup(datum/z121_weapon_drop/loss)
	if(!loss.skipped_unsafe)
		loss.skipped_unsafe = TRUE
		recap_weapon_skips[loss.hand]++

/datum/z121_ai_fight/proc/weapon_recovery_recap()
	var/side = 3 - original_hand
	return "武器恢复　主手掉落 [recap_weapon_drops[original_hand]] 次，拾回 [recap_weapon_pickups[original_hand]] 次，安全放弃 [recap_weapon_skips[original_hand]] 次。副手掉落 [recap_weapon_drops[side]] 次，拾回 [recap_weapon_pickups[side]] 次，安全放弃 [recap_weapon_skips[side]] 次（每次掉落最多计一次放弃）。"

/datum/z121_ai_fight/proc/usable_melee_index(hand)
	var/obj/item/weapon = fighter.get_item_for_held_index(hand)
	if(weapon?.obj_broken || !fighter.has_hand_for_held_index(hand, !!weapon) || fighter.check_arm_grabbed(hand))
		return 0
	if(hand == fighter.active_hand_index)
		return intent_index(fighter.possible_a_intents, weapon, fighter.a_intent)
	return intent_index(fighter.possible_offhand_intents, weapon, fighter.o_intent)

// 原生 swap_hand 会打断挥击或触发破架，临时切盾、追加击期间也不能抢回活动手。
/datum/z121_ai_fight/proc/prefer_other_hand(obj/item/active, index)
	if(active?.wielded || weapon_before_shield || offhand_reply_active || pressed_intent || releasing || fighter.atkswinging || fighter.atkreleasing || fighter.dualwield_processing || fighter.doing || fighter.is_swinging() || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/other = fighter.get_inactive_hand_index()
	var/obj/item/backup = fighter.get_inactive_held_item()
	if(!usable_melee_index(other))
		return FALSE
	if(!index)
		return !istype(backup, /obj/item/rogueweapon/shield) || !prepared_guard
	if(!active)
		return backup || (!fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) && fighter.has_hand_for_held_index(other, TRUE))
	if(!istype(active, /obj/item/rogueweapon/shield) || !backup || backup.wielded || istype(backup, /obj/item/rogueweapon/shield))
		return FALSE
	for(var/datum/intent/candidate as anything in fighter.possible_offhand_intents)
		if(usable_attack_intent(candidate, backup, TRUE, FALSE))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/free_pickup_hand(hand)
	return !fighter.get_item_for_held_index(hand) && fighter.has_hand_for_held_index(hand, TRUE) && !fighter.check_arm_grabbed(hand)

/datum/z121_ai_fight/proc/weapon_pickup_hand(obj/item/weapon, preferred)
	var/obj/item/active = fighter.get_active_held_item()
	if(active?.wielded)
		return
	for(var/hand in list(preferred, 3 - preferred))
		if(!free_pickup_hand(hand) || counter_hand_ready_at(hand) > world.time)
			continue
		if(!weapon.twohands_required || free_pickup_hand(3 - hand))
			return hand

/datum/z121_ai_fight/proc/weapon_recovery_safe(obj/item/weapon)
	if(QDELETED(weapon) || !isturf(weapon.loc) || weapon.throwing || weapon.pulledby || weapon.anchored || weapon.obj_broken)
		return FALSE
	if(!(weapon.interaction_flags_item & INTERACT_ITEM_ATTACK_HAND_PICKUP) || weapon.w_class >= WEIGHT_CLASS_GIGANTIC || (weapon.resistance_flags & ON_FIRE) || weapon.acid_level > 20)
		return FALSE
	if(!sees(weapon))
		return FALSE
	var/turf/tile = weapon.loc
	if(warned_turfs[tile] || !tile.can_traverse_safely(fighter) || !safe_chase_surface(tile) || visible_trap_on(tile))
		return FALSE
	for(var/mob/living/occupant in tile)
		if(occupant != fighter)
			return FALSE
	return TRUE

/datum/z121_ai_fight/proc/can_prepare_pickup()
	if(fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || !(fighter.mobility_flags & MOBILITY_PICKUP))
		return FALSE
	if(pressed_intent || releasing || fighter.atkswinging || fighter.is_swinging() || fighter.pulledby || fighter.pulling || fighter.doing || fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	return !evading && !warned_turfs[fighter.loc] && world.time >= max(fighter.next_move, special_recovery_until) && fighter.next_click < world.time

/datum/z121_ai_fight/proc/needs_first_weapon()
	if(fighter.get_active_held_item() && usable_melee_index(fighter.active_hand_index))
		return FALSE
	return !fighter.get_inactive_held_item() || !usable_melee_index(fighter.get_inactive_hand_index())

// 只有手边没有可用武器时才允许在普通空档伸手拾取。补步和补捡都需要真实的收招时间。
/datum/z121_ai_fight/proc/pickup_window(opening, first_only)
	if(enemy_attack_pending() || enemy_hand_may_answer())
		return FALSE
	return first_only || (opening > SSfastprocess.wait && world.time >= feint_opening_until)

/datum/z121_ai_fight/proc/try_recover_weapon(opening, first_only = FALSE)
	if((!lost_main && !lost_side) || is_searching() || !can_prepare_pickup() || first_only != needs_first_weapon())
		return FALSE
	var/datum/z121_weapon_drop/approach_loss
	var/turf/landing
	var/safe_window = pickup_window(opening, FALSE)
	for(var/datum/z121_weapon_drop/loss in list(lost_main, lost_side))
		var/obj/item/weapon = loss.weapon_ref.resolve()
		if(!weapon)
			continue
		if(weapon.obj_broken || !isturf(weapon.loc) || weapon.z != fighter.z)
			forget_dropped_weapon(weapon)
			continue
		if(weapon.throwing || get_dist(fighter, weapon) > 2 || world.time < loss.next_attempt)
			continue
		if(!first_only && !isnull(loss.attempted_opening) && loss.attempted_opening == enemy_opening_until)
			continue
		var/hand = weapon_pickup_hand(weapon, loss.hand)
		if(!hand)
			continue
		var/adjacent = fighter.Adjacent(weapon)
		if(!safe_window && !(first_only && adjacent && pickup_window(opening, TRUE)))
			if(enemy_attack_pending() || enemy_hand_may_answer())
				skip_unsafe_pickup(loss)
			continue
		if(!weapon_recovery_safe(weapon) || (adjacent && !fighter.CanReach(weapon)))
			skip_unsafe_pickup(loss)
			continue
		// 先按开战手位比较所有可直接拾取的物品，不能为了原主手绕过脚下的另一件。
		if(adjacent)
			return pick_up_lost_weapon(loss, weapon, hand, first_only)
		if(landing || loss.stepped || world.time < movement_ready_at() || !can_walk_for_combat() || fighter.m_intent == MOVE_INTENT_RUN)
			continue
		landing = weapon_recovery_step(weapon, opening)
		if(landing)
			approach_loss = loss
		else
			skip_unsafe_pickup(loss)
	if(!landing)
		return FALSE
	if(!move_one(landing))
		return QDELETED(src)
	approach_loss.stepped = TRUE
	path = null
	repath_at = 0
	blocked_since = null
	return TRUE

/datum/z121_ai_fight/proc/weapon_recovery_step(obj/item/weapon, opening)
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/turf/best
	var/best_range = -1
	var/turf/predicted = forecast_enemy_tile(SSfastprocess.wait)
	if(predicted == weapon.loc)
		return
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
	return best

/datum/z121_ai_fight/proc/pick_up_lost_weapon(datum/z121_weapon_drop/loss, obj/item/weapon, hand, first_only)
	var/previous_hand = fighter.active_hand_index
	var/obj/item/backup = fighter.get_active_held_item()
	var/prefer_recovered = first_only || loss == lost_main
	loss.next_attempt = world.time + 1 SECONDS
	loss.attempted_opening = enemy_opening_until
	hands_changed = TRUE
	if(hand != previous_hand && !fighter.swap_hand(hand))
		return FALSE
	if(!validate())
		return TRUE
	if(!react_to_warnings() && can_prepare_pickup() && fighter.active_hand_index == hand && first_only == needs_first_weapon() && still_can_pick_up(loss, weapon, hand, first_only))
		touch_dropped_weapon(loss, weapon, first_only)
	if(!validate())
		return TRUE
	var/obj/item/current = fighter.get_active_held_item()
	if(!QDELETED(weapon) && current == weapon)
		// 原生 pickup 信号早于放入手中，必须检查实际拾取结果后再记成功。
		recap_weapon_pickups[loss.hand]++
		dummy_record?.weapon_change("拾回武器", weapon, loss.hand == original_hand ? "开场主手" : "开场副手")
		if(prefer_recovered)
			// 拾取点击仍有原生冷却。由下一次共同决策复查空手与换握资格。
			return TRUE
	if(hand != previous_hand && fighter.get_inactive_held_item() == backup && !current?.wielded && !fighter.has_status_effect(/datum/status_effect/buff/clash))
		fighter.swap_hand(previous_hand)
	return TRUE

/datum/z121_ai_fight/proc/still_can_pick_up(datum/z121_weapon_drop/loss, obj/item/weapon, hand, first_only)
	if(evading || warned_turfs[fighter.loc] || fighter.resting || fighter.active_hand_index != hand || (loss != lost_main && loss != lost_side))
		return FALSE
	if(loss.weapon_ref.resolve() != weapon || !weapon_recovery_safe(weapon))
		return FALSE
	return pickup_window(opening_time_left(), first_only) && weapon_pickup_hand(weapon, hand) == hand && fighter.Adjacent(weapon) && fighter.CanReach(weapon)

// 战斗模式下用拳击点击物品会损坏它。走与玩家相同的触碰/抓取点击，保留拾取限制与原生冷却。
/datum/z121_ai_fight/proc/touch_dropped_weapon(datum/z121_weapon_drop/loss, obj/item/weapon, first_only)
	var/datum/intent/touch = locate(/datum/intent/unarmed/help) in fighter.possible_a_intents
	if(!touch)
		touch = locate(/datum/intent/unarmed/grab) in fighter.possible_a_intents
	if(!touch)
		return
	var/previous_index = fighter.possible_a_intents.Find(fighter.a_intent)
	var/hand = fighter.active_hand_index
	fighter.rog_intent_change(fighter.possible_a_intents.Find(touch))
	pressed_intent = touch
	press_attack(weapon)
	if(validate() && pressed_intent == touch && fighter.atkswinging == LEFT_CLICK && fighter.used_intent == touch && still_can_pick_up(loss, weapon, hand, first_only))
		fighter.ClickOn(weapon, "left=1")
	if(!validate())
		return
	cancel_press()
	if(previous_index && fighter.active_hand_index == hand && !fighter.get_active_held_item() && fighter.a_intent == touch)
		fighter.rog_intent_change(previous_index)
