// 回气沿用交锋和紧急避险的移动入口。普通断线只用一步，不另寻远处休息点。
/datum/z121_ai_fight
	var/list/rest_obstacles = list()
	var/list/rest_obstacle_totals = list()
	var/rest_break_steps = 0
	var/rest_side_steps = 0
	var/rest_emergency_steps = 0
	var/rest_extra_steps = 0
	var/turf/rest_last_retreat
	var/rest_shifted = FALSE
	var/rest_blocked_at
	var/rest_blocked_time = 0
	var/conserve_until = 0
	var/conserved_actions = 0
	var/protected_fatigue
	var/protected_gains = 0

/datum/z121_ai_fight/proc/begin_rest_route()
	reset_rest_route()
	rest_shifted = FALSE
	rest_obstacles.Cut()
	switch_to_walk()

// 失联、换敌和撞停不能刷新本轮断线或低耐力还击额度。
/datum/z121_ai_fight/proc/reset_rest_route()
	rest_last_retreat = null
	finish_blocked_wait()

/datum/z121_ai_fight/proc/finish_blocked_wait()
	if(!isnull(rest_blocked_at))
		rest_blocked_time += world.time - rest_blocked_at
		rest_blocked_at = null

/datum/z121_ai_fight/proc/note_rest_move(urgent, purpose, turf/from, turf/landing, turf/contact)
	finish_blocked_wait()
	// 以实际格距复核所有主动步行，避免只统计已经通过一次性校验的断线指令。
	if(!urgent && contact && purpose != "拾回武器" && get_dist(landing, contact) > get_dist(from, contact))
		if(rest_last_retreat == contact)
			rest_extra_steps++
		rest_last_retreat = contact
	else
		rest_last_retreat = null
	if(urgent)
		rest_emergency_steps++
		return
	if(purpose == "一步断线")
		rest_break_steps++
		rest_step_used = TRUE
		rest_retreat_target = is_searching() ? null : contact
	else if(purpose == "回气换角")
		rest_shifted = TRUE
		rest_side_steps++
	else if(contact && !purpose && get_dist(landing, contact) < get_dist(from, contact))
		rest_walks++

/datum/z121_ai_fight/proc/conserve_action(reason)
	if(world.time >= conserve_until)
		conserved_actions++
		dummy_record?.event("保留耐力", reason)
	conserve_until = world.time + 0.5 SECONDS
	if(rest_gain_near())
		protected_fatigue = fighter.last_fatigued

/datum/z121_ai_fight/proc/note_protected_gain(previous_fatigue)
	if(!isnull(protected_fatigue) && protected_fatigue == previous_fatigue)
		protected_gains++
	protected_fatigue = null

/datum/z121_ai_fight/proc/rest_obstacle(reason)
	if(rest_obstacles[reason])
		return
	rest_obstacles[reason] = TRUE
	rest_obstacle_totals[reason]++
	dummy_record?.event("回气受阻", reason)

/datum/z121_ai_fight/proc/rest_route_metrics()
	return list(
		"特殊反击" = critical_rest_replies.dummy_record_totals(),
		"一步断线" = rest_break_steps, "步行跟进" = rest_walks, "侧移" = rest_side_steps,
		"紧急避险" = rest_emergency_steps, "异常连续后退" = rest_extra_steps,
		"主动节省" = conserved_actions, "保住自然回耐" = protected_gains,
		"受阻等待秒数" = z121_dummy_record_seconds(rest_blocked_time, rest_blocked_at),
		"受阻原因（每轮回气去重）" = rest_obstacle_totals.Copy(),
	)

// 单人交锋时不一定有群战采样。仅在已识别装备的射程内取等长意图检查墙角。
/datum/z121_ai_fight/proc/rest_longest_intent(reach)
	if(reach <= 1)
		return
	if(turn_cache_valid() && cached_reach_intent?.reach == reach)
		return cached_reach_intent
	if(primary_foe?.seen_now && primary_foe.longest?.reach == reach)
		return primary_foe.longest
	for(var/hand in 1 to 2)
		var/obj/item/weapon = enemy.get_item_for_held_index(hand)
		if(!weapon || !weapon.force || weapon.obj_broken || (weapon.item_flags & (ABSTRACT|NOBLUDGEON)))
			continue
		var/list/options = hand == enemy.active_hand_index ? enemy.possible_a_intents : enemy.possible_offhand_intents
		for(var/datum/intent/intent as anything in options)
			if(intent.reach == reach && melee_intent(intent, weapon) && (intent.allow_offhand || (!enemy.get_item_for_held_index(3 - hand) && enemy.get_num_arms(FALSE) >= 2)))
				return intent

// 拾取只问此格现在能否受击，不能把回气的预留步数变成拾取门槛。
/datum/z121_ai_fight/proc/rest_clearance(turf/tile, reach, datum/intent/longest)
	if(tile == last_seen_tile || (longest ? attack_lane_clear(last_seen_tile, tile, longest, enemy, fighter) : last_seen_tile.Adjacent(tile, fighter)))
		return 0
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.seen_now && (tile == entry.sighting || entry.covers(src, tile)))
				return 0
	return reach

/datum/z121_ai_fight/proc/rest_gain_near()
	if(fighter.stamina < 1 || fighter.climbing || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	var/delay = 2 SECONDS
	if(HAS_TRAIT(fighter, TRAIT_APRICITY))
		switch(GLOB.tod)
			if("day", "dawn")
				delay = 1.3 SECONDS
			if("night", "dusk")
				delay = 1.6 SECONDS
	var/due = fighter.last_fatigued + delay
	// 已过等待期仍可能在等下一次生命处理。限制延长时间，避免无法回耐时永久停手。
	return world.time + 0.5 SECONDS >= due && world.time <= due + 2 SECONDS

// 回气时按当前手实际能用的有效距离跟进，不为步行改变意图或握法。
/datum/z121_ai_fight/proc/rest_contact_intent()
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/best
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		if((best && candidate.reach <= best.reach) || !usable_attack_intent(candidate, weapon, check_cleave = FALSE))
			continue
		if(!protected_swing(candidate) && !range_penalty(candidate, candidate.reach))
			best = candidate
	return best || fighter.a_intent

/datum/z121_ai_fight/proc/rest_route_step(walk_only = FALSE)
	if(!recovering_stamina || !last_seen_tile || is_searching() || evading || warned_turfs[fighter.loc] || !switch_to_walk())
		return TRUE
	if(!has_control() || is_searching() || !can_walk_for_combat() || fighter.pulledby || fighter.pulling || world.time < special_recovery_until)
		defensive_observation("受控或动作未结束")
		return TRUE
	if(world.time < movement_ready_at())
		defensive_observation("移动冷却")
		move_requested = TRUE
		return TRUE
	var/turf/origin = fighter.loc
	var/turf/target = last_seen_tile
	var/datum/intent/ours = rest_contact_intent()
	var/in_range = ours && attack_lane_clear(origin, target, ours)
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	var/exposed = !targeting_disabled() && !rest_clearance(origin, reach, longest)
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	if(length(shooters) && try_rest_cover(shooters, visible, !exposed))
		return TRUE
	if(!in_range && ours && !walk_only && !enemy_attack_pending() && rest_retreat_target != target && !exposed)
		approach(ours)
		return TRUE
	if(!exposed)
		finish_blocked_wait()
		return TRUE
	var/allow_cut = rest_cut_ready()
	var/turf/cut
	var/turf/side
	var/distance = get_dist(origin, target)
	var/angle = parry_angle(get_dir(target, origin))
	var/risk = group_exposure(origin)
	var/shots = ranged_exposure(origin, shooters, visible)
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(!tactical_step(origin, tile) || !rest_walk_edge(origin, tile))
			continue
		if(group_exposure(tile) > risk || ranged_exposure(tile, shooters, visible) > shots)
			continue
		var/lane = ours && attack_lane_clear(tile, target, ours)
		if(rest_clearance(tile, reach, longest))
			cut = tile
			if(allow_cut && lane)
				break
			continue
		if(!walk_only && !rest_shifted && lane && get_dist(tile, target) <= distance && parry_angle(get_dir(target, tile)) > angle)
			side = tile
	var/reason = !cut ? "无安全出口" : (allow_cut ? null : "等待新交锋")
	defensive_observation(reason, TRUE, !!cut)
	if(!allow_cut)
		cut = null
	if(cut || side)
		if(move_one(cut || side, purpose = cut ? "一步断线" : "回气换角") || step_consumed_turn(origin))
			return TRUE
		defensive_observation("移动未完成", TRUE, !!cut)
	if(allow_cut && !walk_only && check_rear_ground("一步断线"))
		return TRUE
	if(!in_range && !walk_only && ours && !enemy_attack_pending() && target != rest_retreat_target)
		approach(ours)
		return TRUE
	if(allow_cut && !walk_only && hand_ready())
		rest_obstacle("无安全断线或换角位置")
		if(isnull(rest_blocked_at))
			rest_blocked_at = world.time
	return TRUE

// 只有近期确实飞向自己的来弹才允许连续找掩体。单纯持弓和反复拉弓不算。
/datum/z121_ai_fight/proc/try_rest_cover(list/contacts, list/visible, can_hold)
	var/in_cover = FALSE
	for(var/mob/living/shooter as anything in contacts)
		var/datum/z121_ranged_contact/contact = contacts[shooter]
		if(isnull(contact.last_threat_at) || world.time > contact.last_threat_at + 1 SECONDS)
			continue
		if(ranged_sheltered(fighter.loc, shooter, contact, visible))
			in_cover = TRUE
			continue
		var/list/route = ranged_entry_route(shooter, contacts, visible, possible_weapon_impacts(), null, TRUE)
		if(!length(route))
			continue
		var/turf/step = route[1]
		if(!move_one(step, urgent = TRUE, purpose = "来弹掩体") || QDELETED(src))
			return TRUE
		if(fighter.loc == step && length(route) == 1)
			ranged_rest_origin = step
			switch_ranged_rest("掩体")
			ranged_count("回气抵达掩体")
		return TRUE
	// 不在刚躲过来弹的下一拍走回射线。射手停火、失去视野或近战威胁追上时立即重评。
	return can_hold && in_cover
