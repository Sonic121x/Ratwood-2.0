/datum/z121_ai_fight
	var/list/recent_shield_hits = list()
	var/datum/weakref/shield_hit_part
	var/shield_hit_generation
	var/shield_hit_time
	var/datum/weakref/weapon_before_shield
	var/datum/weakref/raised_offhand_shield
	var/datum/z121_counter_window/shield_opening
	var/shield_wait_until = 0

// 物种伤害结算提供实际损伤，随后的近战肢体回调提供攻击者；两个出口必须属于同一击。
/datum/z121_ai_fight/proc/observe_shield_contact(obj/item/bodypart/part, mob/living/attacker, precise_zone, obj/item/weapon)
	if(!shield_hit_part)
		return
	var/confirmed = shield_hit_time == world.time && shield_hit_generation == fighter?.z121_damage_generation && shield_hit_part.resolve() == part
	shield_hit_part = null
	if(!confirmed || part.owner != fighter || attacker != enemy || (weapon && weapon.loc != attacker))
		return
	var/zone = part.body_zone
	if(zone == BODY_ZONE_TAUR)
		zone = check_zone(precise_zone)
	if(!(zone in list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)) || fighter.get_bodypart(zone) != part)
		return
	recent_shield_hits += list(list(zone, world.time))
	if(length(recent_shield_hits) > 4)
		recent_shield_hits.Cut(1, 2)

/datum/z121_ai_fight/proc/preferred_shield_zone(require_repeat = FALSE)
	var/list/scores = list()
	var/list/counts = list()
	for(var/index in length(recent_shield_hits) to 1 step -1)
		var/list/hit = recent_shield_hits[index]
		var/weight = (12 SECONDS) - (world.time - hit[2])
		if(weight <= 0)
			break
		scores[hit[1]] += weight
		counts[hit[1]]++
	var/best_zone = BODY_ZONE_CHEST
	var/best_score = 0
	for(var/zone in scores)
		if(scores[zone] > best_score && fighter.get_bodypart(zone))
			best_zone = zone
			best_score = scores[zone]
	return (!require_repeat || counts[best_zone] >= 2) ? best_zone : null

// 收招必须足够让半透明盾势真正生效；自己佯攻制造的暴露不能保证换手安全。
/datum/z121_ai_fight/proc/shield_opening_safe(opening, shield_hand)
	var/datum/status_effect/buff/clash/limbguard/guard_type = /datum/status_effect/buff/clash/limbguard
	if(opening < initial(guard_type.start_delay) + world.tick_lag || world.time < feint_opening_until || enemy_hand_may_answer() || enemy.atkswinging || enemy.is_swinging())
		return FALSE
	if(pressed_intent || releasing || fighter.atkswinging || fighter.is_swinging() || fighter.doing || fighter.pulledby || fighter.pulling || fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		return FALSE
	if(fighter.next_click >= world.time || world.time < max(fighter.next_move, shield_hand == 1 ? fighter.next_lmove : fighter.next_rmove, special_recovery_until, fighter.toggle_timer))
		return FALSE
	return !evading && !warned_turfs[fighter.loc] && fighter.Adjacent(enemy) && !fighter.has_status_effect(/datum/status_effect/buff/clash)

/datum/z121_ai_fight/proc/try_offhand_shield(opening, reserve)
	// 原生部位防护只拦人形持械/徒手命中；动物的直接撕咬不会触发该盾技。
	if(!opening || weapon_before_shield || !ishuman(enemy) || !length(recent_shield_hits) || recovering_stamina)
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || !istype(shield.special, /datum/special_intent/limbguard) || shield.obj_broken || shield.wielded)
		return FALSE
	var/shield_hand = fighter.get_inactive_hand_index()
	if(!weapon || istype(weapon, /obj/item/rogueweapon/shield) || weapon.wielded || !usable_melee_index(fighter.active_hand_index) || !fighter.has_hand_for_held_index(shield_hand, TRUE) || fighter.check_arm_grabbed(shield_hand))
		return FALSE
	if(!shield_opening_safe(opening, shield_hand) || isnull(ready_special_cost(shield.special, shield, reserve)) || !preferred_shield_zone(TRUE))
		return FALSE
	stop_short_chase()
	if(!validate() || react_to_warnings())
		return TRUE
	if(fighter.get_active_held_item() != weapon || fighter.get_inactive_held_item() != shield || !shield_opening_safe(opening_time_left(), shield_hand))
		return FALSE
	hands_changed = TRUE
	if(!fighter.swap_hand(shield_hand))
		return FALSE
	if(!validate())
		return TRUE
	weapon_before_shield = WEAKREF(weapon)
	raised_offhand_shield = WEAKREF(shield)
	if(fighter.get_active_held_item() == shield && fighter.get_inactive_held_item() == weapon && shield_opening_safe(opening_time_left(), shield_hand))
		shield_opening = counter_window
		shield_wait_until = enemy_opening_until + CLICK_CD_MELEE
		try_weapon_special(reserve, opening_time_left())
	if(!QDELETED(src))
		handle_offhand_shield()
	return TRUE

// 盾势的撤下会触发原生战技冷却。只为新的可靠普攻收盾，不用截止时间的长短区分两次机会。
/datum/z121_ai_fight/proc/can_lower_shield_for_counter(opening, reserve)
	if(!opening || !counter_window || counter_window == shield_opening || counter_window.attacked || world.time >= counter_window.deadline)
		return FALSE
	if(pressed_intent || fighter.atkswinging || fighter.pulling || moving || evading || warned_turfs[fighter.loc])
		return FALSE
	if(enemy_hand_may_answer() || visible_enemy_guard(/datum/status_effect/buff/clash))
		return FALSE
	if((enemy.atkswinging || enemy.is_swinging()) && (enemy.swing_state || !guard_reply_available()))
		return FALSE
	// 原主手现在是非活动手。冷却中继续持盾，到了可操作的那一拍再检查距离和护甲。
	var/ready_at = max(fighter.toggle_timer, counter_hand_ready_at(fighter.get_inactive_hand_index()))
	if(ready_at > world.time)
		counter_window.miss_reason = "冷却未结束"
		if(ready_at < world.time + opening)
			schedule_counter_wake(ready_at)
		return FALSE
	// 传入实际站位，让反击评分同时核对所有预计落点及顺势劈误伤。
	var/list/plans = counter_plans(opening, reserve, swapping = TRUE, require_contact = TRUE, position = fighter.loc, lowering_shield = TRUE)
	for(var/list/plan as anything in plans)
		if(!plan["start_delay"] && plan["windup"] < opening && counter_strike_reliable(plan) && counter_lane_clear(fighter.loc, enemy.loc, list(plan["intent"])))
			return TRUE
	counter_window.miss_reason = counter_obstacle(opening, reserve)
	return FALSE

// 只维持到对手有机会回一击。超过等候时限时只等已经挥出的那一击，不被反复假蓄力拖住。
/datum/z121_ai_fight/proc/handle_offhand_shield()
	if(!weapon_before_shield)
		return FALSE
	var/obj/item/rogueweapon/shield/shield = raised_offhand_shield?.resolve()
	var/obj/item/weapon = weapon_before_shield.resolve()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	var/ours = !QDELETED(guard) && guard.owner == fighter && guard.shield_origin == shield && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) == guard
	if(ours && weapon && shield && !shield.obj_broken && fighter.get_active_held_item() == shield && fighter.get_inactive_held_item() == weapon)
		var/has_time = world.time < shield_wait_until
		var/datum/intent/swing = observed_intent?.resolve()
		if(!has_time && swing && observed_victim?.resolve() == fighter && enemy.is_swinging() && !isnull(observed_swing_at) && observed_swing_at <= shield_wait_until)
			has_time = world.time <= observed_swing_at + swing.swingdelay + world.tick_lag
		var/can_hold = !fighter.pulledby && !fighter.restrained() && !fighter.incapacitated() && fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) && !fighter.check_arm_grabbed(fighter.active_hand_index)
		if(has_time && can_hold && fighter.Adjacent(enemy))
			fighter.face_atom(enemy)
			var/opening = opening_time_left()
			var/reserve = defense_reserve(opening)
			if(!should_conserve_stamina(reserve) && !can_lower_shield_for_counter(opening, reserve))
				return TRUE
	// 已失效的原盾势不能清除后来补上的同类效果。remove_self 走原生 on_remove 并施加冷却。
	if(ours)
		lower_prepared_guard()
		if(!validate())
			return TRUE
	var/obj/item/current = fighter.get_active_held_item()
	if(weapon && fighter.get_inactive_held_item() == weapon && (!current || current == shield))
		// 松盾后若正在挣脱抓握或另一架势刚建立，先交给相应流程；装备未变才择机换回。
		if(fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.pulledby || fighter.doing || fighter.is_swinging() || pressed_intent)
			return FALSE
		if(fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
			return FALSE
		if(!current?.wielded && usable_melee_index(fighter.get_inactive_hand_index()))
			if(!fighter.swap_hand(fighter.get_inactive_hand_index()) || !validate() || fighter.get_active_held_item() != weapon)
				return TRUE
	weapon_before_shield = null
	raised_offhand_shield = null
	shield_opening = null
	// 换手重建了意图，原生动作也可能让出执行权。安全时由同一轮 combat_step 重新选招。
	return !validate() || react_to_warnings()

/datum/z121_ai_fight/proc/lower_prepared_guard()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	prepared_guard = null
	if(!QDELETED(guard) && guard.owner == fighter && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) == guard)
		guard.remove_self()
