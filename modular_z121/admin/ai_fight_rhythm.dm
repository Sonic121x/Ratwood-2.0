// 节奏只用来预估下一次威胁，不能产生反击窗口或让慢招获得额外的安全时间。
/datum/z121_ai_fight
	var/datum/weakref/rhythm_intent
	var/rhythm_last_at
	var/rhythm_interval
	var/rhythm_expected_at
	var/rhythm_step_at
	var/rhythm_steps = 0
	var/rhythm_forecasts = 0
	var/rhythm_matches = 0
	var/followup_wakes = 0
	var/last_incoming_at

/datum/z121_ai_fight/proc/reset_attack_rhythm()
	rhythm_intent = null
	rhythm_last_at = null
	rhythm_interval = null
	rhythm_expected_at = null

// 只收集实际指向自己的可见出手。换武器、换握或改变招式时从头观察，同拍的双持追加不算新间隔。
/datum/z121_ai_fight/proc/observe_attack_rhythm(atom/victim, datum/intent/intent)
	if(victim == fighter)
		begin_shield_round()
	if(!isnull(rhythm_last_at) && rhythm_last_at == world.time)
		return
	var/obj/item/weapon = intent.masteritem
	if(victim != fighter || !enemy_has_controls() || !ishuman(enemy) || enemy_has_two_melee_weapons() || (weapon && (!weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, enemy)))))
		reset_attack_rhythm()
		return
	var/elapsed = world.time - rhythm_last_at
	if(rhythm_intent?.resolve() != intent || elapsed < 0.3 SECONDS || elapsed > 2.5 SECONDS)
		reset_attack_rhythm()
		rhythm_intent = WEAKREF(intent)
	else
		var/tolerance = max(2 * world.tick_lag, rhythm_interval * 0.2)
		if(rhythm_expected_at && abs(world.time - rhythm_expected_at) <= tolerance)
			rhythm_matches++
		// 连续三个起手留下两个相近的间隔，才预测一次。变速后只保留最新的间隔。
		if(rhythm_interval && abs(elapsed - rhythm_interval) <= tolerance)
			rhythm_interval = round((elapsed + rhythm_interval) / 2, world.tick_lag)
			rhythm_expected_at = world.time + rhythm_interval
			rhythm_forecasts++
		else
			rhythm_interval = elapsed
			rhythm_expected_at = null
	rhythm_last_at = world.time

/datum/z121_ai_fight/proc/expected_enemy_strike()
	if(world.time >= rhythm_expected_at || !enemy.cmode || enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_STAND))
		return
	var/datum/intent/seen = rhythm_intent?.resolve()
	if(!seen || !(seen in enemy.possible_a_intents) || seen.masteritem != enemy.get_active_held_item() || seen.masteritem?.obj_broken || enemy_has_two_melee_weapons())
		reset_attack_rhythm()
		return
	if(!(enemy.dir & get_dir(enemy, fighter)) || !attack_lane_clear(enemy.loc, fighter.loc, seen, enemy, fighter))
		return
	return seen

// 快攻能在预计来招前落下时，减少把自己锁在长前摇或定身里的机会。预测不排除任何招式。
/datum/z121_ai_fight/proc/weigh_attack_rhythm(list/plans)
	if(!length(plans) || world.time >= rhythm_expected_at || enemy_attack_pending() || world.time < enemy_opening_until)
		return
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen)
		return
	var/impact = rhythm_expected_at - world.time + (seen.swingdelay_type ? seen.swingdelay : 0)
	for(var/list/plan as anything in plans)
		var/datum/special_intent/special = plan["special"]
		var/datum/intent/paired = plan["paired"]
		var/duration = plan["windup"]
		if(paired?.swingdelay_type)
			duration += paired.swingdelay
		if(special)
			duration = max(duration, special.z121_movement_lock(), special.z121_vulnerability())
		if(duration > 0 && duration + world.tick_lag >= impact)
			plan["score"] *= 0.7
			plan["rhythm_risk"] = TRUE

// 只用自己出招冷却中的空档诱一次。优先站在己方仍能打到的位置；短兵退出一格时须来得及回切。
/datum/z121_ai_fight/proc/try_rhythm_step()
	if(world.time >= rhythm_expected_at || rhythm_expected_at - world.time > 0.3 SECONDS || (rhythm_step_at && world.time < rhythm_step_at + 1.5 SECONDS))
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN || !chase_available() || retreating_enemy() || world.time < movement_ready_at())
		return FALSE
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen || seen.cleave)
		return FALSE
	var/expected_impact = rhythm_expected_at + (seen.swingdelay_type ? seen.swingdelay : 0)
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/other_reach = visible_enemy_reach()
	var/datum/intent/ours = spacing_attack_intent(other_reach)
	if(!other_reach || protected_swing(ours) || !attack_lane_clear(origin, target, ours))
		return FALSE
	var/ready_at = counter_hand_ready_at(fighter.active_hand_index)
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!clear_chase_step(origin, step, visible) || telegraph_path_blocked(step, target))
			continue
		var/distance = get_dist(step, target)
		if(distance <= other_reach || distance > ours.reach + 1 || !can_open_distance(origin, step))
			continue
		var/keeps_reach = counter_lane_clear(step, target, list(ours))
		if(!keeps_reach)
			// 太早退会在来招前自动走回，太晚退会错过自己的下一击。只用正常走路的冷却错开这一拍。
			var/return_at = world.time + evasion_step_interval(origin, direction)
			if(return_at <= expected_impact || return_at + world.tick_lag > ready_at || !safe_chase_surface(origin) || !step.Adjacent(origin, null, fighter))
				continue
			if(!step.z121_fight_path_step(fighter, origin, null) || range_penalty(ours, get_dist(origin, target)))
				continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= 12)
			continue
		var/score = (keeps_reach ? 16 : 0) - risk - abs(weapon_spacing(ours) - distance) + arena_step_bias(origin, step)
		if(score > best_score)
			best = step
			best_score = score
	if(!best || !move_one(best, purpose = "节奏诱招"))
		return QDELETED(src)
	if(fighter.loc == best)
		rhythm_step_at = world.time
		rhythm_steps++
		path = null
		repath_at = 0
		blocked_since = null
	return TRUE

// 连攻只在确认实伤且对方还未重新起手时提早复查自己的冷却，不保存出招指令。
/datum/z121_ai_fight/proc/followup_ready_at()
	if(!length(recent_attack_intents) || recovering_stamina || pressed_intent || releasing || counter_wake_timer || fighter.pulledby || fighter.doing)
		return
	var/datum/z121_melee_attempt/last = recent_attack_intents[length(recent_attack_intents)]
	if(isnull(last.damage_confirmed_at) || world.time >= last.damage_confirmed_at + 2 SECONDS || (!isnull(last_incoming_at) && last_incoming_at >= last.damage_confirmed_at))
		return
	var/obj/item/main = fighter.get_active_held_item()
	var/obj/item/side = fighter.get_inactive_held_item()
	if(last.weapon_ref)
		var/obj/item/previous = last.weapon_ref.resolve()
		if(!previous || (previous != main && previous != side))
			return
	else if(main || side)
		return
	if(get_dist(fighter, enemy) > max(1, fighter.a_intent?.reach, fighter.o_intent?.reach) + 1 || enemy_attack_pending())
		return
	var/due = counter_hand_ready_at(fighter.active_hand_index)
	if(main && side && !main.wielded && !side.wielded && !istype(side, /obj/item/rogueweapon/shield) && usable_melee_index(fighter.get_inactive_hand_index()))
		due = min(due, counter_hand_ready_at(fighter.get_inactive_hand_index()))
	if(due > world.time)
		return due

// 在普攻冷却将尽时，侧移也要兼顾下一击。一次预测供所有候选格复用，实际就绪时重新选招。
/datum/z121_ai_fight/proc/followup_tiles(datum/intent/intent)
	var/due = followup_ready_at()
	if(!due || due > world.time + 0.5 SECONDS || due < counter_hand_ready_at(fighter.active_hand_index) || protected_swing(intent))
		return
	var/delay = due - world.time + attack_windup(intent)
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!usable_attack_intent(intent, weapon, check_cleave = FALSE) || !can_spend_stamina(next_attack_cost(intent, weapon, delay = delay), defense_reserve(0)))
		return
	return impact_tiles(delay)

/datum/z121_ai_fight/proc/covers_followup(turf/position, list/expected, datum/intent/intent)
	if(!length(expected))
		return FALSE
	for(var/turf/tile as anything in expected)
		if(!counter_lane_clear(position, tile, list(intent)))
			return FALSE
	return TRUE
