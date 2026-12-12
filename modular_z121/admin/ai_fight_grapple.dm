/datum/z121_ai_fight/proc/can_resist_grab(mob/living/puller, reserve)
	if(!puller || fighter.pulledby != puller || fighter.surrendering || HAS_TRAIT(fighter, TRAIT_PARALYSIS) || !fighter.can_resist())
		return FALSE
	if(fighter.doing && ((fighter.handcuffed?.item_flags & BEING_REMOVED) || (fighter.legcuffed?.item_flags & BEING_REMOVED)))
		return FALSE
	// 和 execute_resist 的抓握分支保持一致，避免误触解铐等其他动作。
	if(fighter.restrained(ignore_grab = TRUE) && !puller.compliance)
		return FALSE
	return can_spend_stamina(15, reserve) // 原生每次尝试最多扣 15 点，过热由耐力预算计入。

/datum/z121_ai_fight/proc/grab_threatens_breathing()
	if(enemy.grab_state >= GRAB_NECK || HAS_TRAIT(fighter, TRAIT_GARROTED))
		return TRUE
	for(var/obj/item/grabbing/grab in fighter.grabbedby)
		if(grab.chokehold && grab.grabbee == enemy)
			return TRUE
	return FALSE

// 锁定敌人抓住本体时，区分能继续贴身还击的轻抓、控手和危及呼吸的抓握。
/datum/z121_ai_fight/proc/respond_to_grab()
	blocked_since = null // 手臂或身体受控的时间不计入寻路失败。
	if(fighter.notransform || fighter.doing || releasing || evading || fighter.incapacitated(ignore_restraints = TRUE))
		cancel_press()
		return
	var/arm_unavailable = fighter.check_arm_grabbed(fighter.active_hand_index) || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!fighter.get_active_held_item())
	var/choking = grab_threatens_breathing()
	var/bound = fighter.restrained(ignore_grab = TRUE)
	var/reserve = defense_reserve(0)
	var/guarded = visible_enemy_guard(/datum/status_effect/buff/clash)
	if(pressed_intent)
		if(!guarded && !arm_unavailable && !choking && !bound && pressed_intent == fighter.a_intent && can_afford_attack() && get_dist(fighter, enemy) <= pressed_intent.reach && fighter.CanReach(enemy, fighter.get_active_held_item()))
			if(hand_ready())
				fighter.face_atom(enemy)
				attack()
			return
		cancel_press()
	if(world.time < max(fighter.next_move, special_recovery_until))
		return
	// 轻抓时允许主手等到一击能落下；控手时只考虑另一手能马上发起的短招。
	if(!guarded && !bound && !choking && !should_conserve_stamina(reserve))
		var/can_wait = !arm_unavailable && enemy.grab_state == GRAB_PASSIVE
		var/window = can_wait ? CLICK_CD_RESIST : CLICK_CD_MELEE
		var/list/reply = best_attack_plan(counter_plans(window, reserve, swapping = arm_unavailable, other_hand_ready = enemy_hand_may_answer(), grabbed = TRUE))
		if(can_wait && reply && reply["start_delay"])
			return
		if(reply && !reply["start_delay"] && arm_unavailable)
			if(use_offhand_counter(reply["index"], world.time + window) || !validate() || evading || warned_turfs[fighter.loc])
				return
		else if(reply && !reply["start_delay"])
			var/datum/intent/intent = fighter.possible_a_intents[reply["index"]]
			fighter.face_atom(enemy)
			if(intent != fighter.a_intent || intent != fighter.used_intent)
				hands_changed = TRUE
				fighter.rog_intent_change(reply["index"])
			if(validate() && fighter.pulledby == enemy && fighter.used_intent == intent && fighter.CanReach(enemy, fighter.get_active_held_item()) && can_afford_attack(reply["mode"]))
				attack(reply["zone"], reply["mode"])
				return
			if(QDELETED(src))
				return
	if(can_resist_grab(enemy, reserve))
		stop_short_chase()
		fighter.execute_resist()
