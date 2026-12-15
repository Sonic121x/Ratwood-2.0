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
	var/rhythm_returns = 0
	var/rhythm_misses = 0
	var/turf/rhythm_origin
	var/turf/rhythm_landing
	var/turf/rhythm_target
	var/rhythm_return_at
	var/datum/status_effect/buff/clash/forecast_guard
	var/forecast_clashing = FALSE
	var/forecast_attempt_at
	var/forecast_retry_at = 0
	var/forecast_guards = 0
	var/forecast_counters = 0
	var/forecast_breaks = 0
	var/forecast_errors = 0
	var/followup_wakes = 0
	var/last_incoming_at

/datum/z121_ai_fight/proc/rhythm_metrics()
	return list(
		"节奏预测" = rhythm_forecasts, "按时出招" = rhythm_matches,
		"诱步" = rhythm_steps, "诱步期间确认挥空" = rhythm_misses, "主动回切" = rhythm_returns,
		"预判举架" = forecast_guards, "预判架反成功" = forecast_counters,
		"预判被破架或打断" = forecast_breaks, "举架预测失误" = forecast_errors
	)

/datum/z121_ai_fight/proc/forget_rhythm_step()
	rhythm_origin = null
	rhythm_landing = null
	rhythm_target = null
	rhythm_return_at = null

/datum/z121_ai_fight/proc/reset_attack_rhythm()
	forget_rhythm_step()
	rhythm_intent = null
	rhythm_last_at = null
	rhythm_interval = null
	rhythm_expected_at = null

// 只收集实际指向自己的可见出手。换武器、换握或改变招式时从头观察，同拍的双持追加不算新间隔。
/datum/z121_ai_fight/proc/observe_attack_rhythm(atom/victim, datum/intent/intent)
	forget_rhythm_step()
	if(victim == fighter)
		bind_incoming = intent.masteritem ? WEAKREF(intent.masteritem) : null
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
			dummy_record?.event("节奏验证", "按时出招")
		// 连续三个起手留下两个相近的间隔，才预测一次。变速后只保留最新的间隔。
		if(rhythm_interval && abs(elapsed - rhythm_interval) <= tolerance)
			rhythm_interval = round((elapsed + rhythm_interval) / 2, world.tick_lag)
			rhythm_expected_at = world.time + rhythm_interval
			rhythm_forecasts++
			dummy_record?.event("节奏预测", "预计 [rhythm_interval / (1 SECONDS)] 秒后出招")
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

// 预估不能产生破绽。真实来招、已确认的反击和低耐力脱困都优先于试探。
/datum/z121_ai_fight/proc/try_tempo_action(datum/z121_exchange_state/state)
	if(dummy_level && !uses_tempo_style())
		return FALSE
	if(!rhythm_origin && (world.time >= rhythm_expected_at || rhythm_expected_at - world.time > 0.3 SECONDS))
		return FALSE
	if(state.disabled || state.pressing || state.threatened || state.other_hand_ready || recovering_stamina || has_secondary_threat() || attack_unresolved() || prepared_guard || known_enemy_guard() || confirmed_parry_break() || !chase_available())
		forget_rhythm_step()
		return FALSE
	if(rhythm_origin)
		return finish_rhythm_step()
	var/ready_at = max(counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at)
	var/datum/z121_counter_window/window = pending_counter()
	if(window && (window.setup_spent || ready_at < window.deadline))
		return FALSE
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen || seen.cleave || retreating_enemy() || fighter.m_intent == MOVE_INTENT_RUN || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/turf/step = rhythm_escape_step(seen, ready_at)
	if(!step)
		return try_forecast_guard(seen, state.reserve)
	if(!uses_tempo_style() || (rhythm_step_at && world.time < rhythm_step_at + 1.5 SECONDS))
		return FALSE
	var/turf/home = fighter.loc
	var/turf/target = enemy.loc
	var/revision = vision_revision
	if(!move_one(step, purpose = "节奏诱招"))
		return QDELETED(src)
	if(fighter.loc == step && revision == vision_revision && enemy?.loc == target && !is_searching())
		rhythm_step_at = world.time
		rhythm_steps++
		set_pace_phase("预判攻防")
		path = null
		repath_at = 0
		blocked_since = null
		// 下一击仍在射程内时直接交给正常选招，无须让出当前的攻击机会。
		var/datum/intent/ours = spacing_attack_intent(visible_enemy_reach())
		if(!ours || !counter_lane_clear(step, target, list(ours)))
			rhythm_origin = home
			rhythm_landing = step
			rhythm_target = target
			rhythm_return_at = rhythm_expected_at
	return TRUE

// 两格对两格必须退到第三格或确实断线。只走一步，出射程时先验证能从同一条安全路线赶回。
/datum/z121_ai_fight/proc/rhythm_escape_step(datum/intent/seen, ready_at)
	if(world.time < movement_ready_at() || !retreat_ready())
		return
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/other_reach = visible_enemy_reach()
	var/datum/intent/ours = spacing_attack_intent(other_reach)
	if(!other_reach || !ours || protected_swing(ours) || !counter_lane_clear(origin, target, list(ours)))
		return
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!clear_chase_step(origin, step, visible) || telegraph_path_blocked(step, target))
			continue
		var/distance = get_dist(step, target)
		if(distance > ours.reach + 1 || !can_open_distance(origin, step, "节奏诱招"))
			continue
		if(distance <= other_reach && (distance > seen.reach || attack_lane_clear(target, step, seen, enemy, fighter)))
			continue
		var/keeps_reach = counter_lane_clear(step, target, list(ours))
		if(!keeps_reach)
			// 自己能出手时，最多暂缓 0.3 秒。冷却中可利用已知空档，但须赶得上预估收招。
			var/return_at = max(rhythm_expected_at, world.time + evasion_step_interval(origin, direction), dummy_level?.next_decision_at)
			if(return_at > max(ready_at, world.time + 0.3 SECONDS) || max(return_at + world.tick_lag, ready_at) >= rhythm_expected_at + shortest_observed_recovery(seen))
				continue
			if(!safe_footwork_step(step, origin))
				continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= 12 && risk != 24)
			continue
		var/score = (keeps_reach ? 16 : 0) - risk - abs(weapon_spacing(ours) - distance) + arena_step_bias(origin, step)
		if(score > best_score)
			best = step
			best_score = score
	return best

// 敌人追上、折返或站位发生变化时立即重选。试探落空只回切，不虚构反击窗口。
/datum/z121_ai_fight/proc/finish_rhythm_step()
	var/datum/intent/seen = rhythm_intent?.resolve()
	if(!seen || !(seen in enemy.possible_a_intents) || seen.masteritem != enemy.get_active_held_item() || fighter.loc != rhythm_landing || enemy.loc != rhythm_target || world.time > rhythm_return_at + 0.5 SECONDS)
		forget_rhythm_step()
		return FALSE
	if(world.time < rhythm_return_at || world.time < movement_ready_at())
		move_requested = TRUE
		return TRUE
	var/turf/home = rhythm_origin
	forget_rhythm_step()
	var/datum/intent/ours = spacing_attack_intent(visible_enemy_reach())
	if(!ours || protected_swing(ours) || !engagement_step(fighter.loc, home, enemy.loc, turn_view()) || !counter_lane_clear(home, enemy.loc, list(ours)))
		return FALSE
	// 尚未施放的环扫只影响落点评分。仍有两步可撤时，可以回到原来的攻击位。
	var/risk = step_exposure(fighter.loc, home, possible_weapon_impacts())
	if(risk >= 12 && risk != 24)
		return FALSE
	if(!move_one(home, purpose = "节奏回切"))
		return QDELETED(src)
	if(fighter.loc == home)
		rhythm_returns++
		schedule_extra_turn(urgent = TRUE)
	return TRUE

// aftermiss 还包括普通失准和闪避。仅在诱步落点亲眼见到同招从射程外挥空时归入这一项。
/datum/z121_ai_fight/proc/observe_rhythm_miss(datum/intent/actual)
	if(!rhythm_origin || !actual || actual != rhythm_intent?.resolve() || fighter.loc != rhythm_landing || enemy.loc != rhythm_target || observed_intent || world.time > rhythm_return_at + 0.3 SECONDS)
		return
	if(get_dist(fighter, enemy) <= actual.reach)
		return
	rhythm_misses++
	dummy_record?.event("节奏诱步", "观察到脱距挥空")
	reset_attack_rhythm()

// 只对可信的瞬发来招预判举架。已经挥出的慢招继续由正常的撤步、架反流程处理。
/datum/z121_ai_fight/proc/try_forecast_guard(datum/intent/seen, reserve)
	if(dummy_level || world.time < forecast_retry_at || rhythm_expected_at - world.time > 0.2 SECONDS || !seen.masteritem || !seen.parriable_intent || has_swing_delay(seen))
		return FALSE
	if(!defense_available() || !try_raise_guard(reserve, forecast = TRUE))
		return FALSE
	forecast_guard = reactive_guard_ref?.resolve()
	if(!forecast_guard)
		return FALSE
	RegisterSignal(forecast_guard, COMSIG_QDELETING, PROC_REF(forecast_guard_ended))
	forecast_guards++
	set_pace_phase("预判攻防")
	dummy_record?.event("预判举架", "预计 [(rhythm_expected_at - world.time) / (1 SECONDS)] 秒后出招")
	return TRUE

/datum/z121_ai_fight/proc/forecast_guard_ended(datum/status_effect/buff/clash/guard)
	SIGNAL_HANDLER
	if(guard != forecast_guard || forecast_clashing)
		return
	finish_forecast_guard(FALSE, !guard.expired_naturally && !guard.deflected_spell)

/datum/z121_ai_fight/proc/finish_forecast_guard(success, disrupted = FALSE)
	if(!forecast_guard)
		return
	UnregisterSignal(forecast_guard, COMSIG_QDELETING)
	forecast_guard = null
	reactive_guard_ref = null
	reactive_guard_swing_at = null
	if(success)
		forecast_counters++
		dummy_record?.event("预判举架", "实际架反")
	if(!success || enemy.used_intent != rhythm_intent?.resolve() || abs(world.time - rhythm_expected_at) > max(2 * world.tick_lag, rhythm_interval * 0.2))
		forecast_errors++
		if(disrupted)
			forecast_breaks++
		forecast_retry_at = world.time + 8 SECONDS
		dummy_record?.event("预判举架", disrupted ? "提前破架或打断" : "出招预测失误")
	else
		rhythm_matches++
	reset_attack_rhythm()
	schedule_extra_turn(urgent = TRUE)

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
