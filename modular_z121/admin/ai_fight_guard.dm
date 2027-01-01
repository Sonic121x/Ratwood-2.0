/datum/z121_ai_fight
	var/datum/weakref/reactive_guard_ref
	var/datum/weakref/rest_guard_ref
	var/rest_guard_attempts = 0
	var/rest_guard_refunds = 0
	var/rest_guard_restored = 0
	var/reactive_guard_swing_at
	var/reactive_guard_attempt_at
	var/datum/weakref/guard_opening_effect
	var/guard_counter_press = FALSE
	var/interrupt_swing_at
	var/datum/intent/kick/guard_kick
	var/kick_strike_sequence
	var/datum/weakref/last_kicked_guard
	var/datum/weakref/last_approached_guard
	var/datum/weakref/kick_opportunity
	var/datum/weakref/feint_opportunity
	var/turf/planned_kick_landing
	var/kick_guard_verified = FALSE
	var/datum/intent/before_kick_middle
	var/datum/intent/before_kick_used
	var/guard_broken_at
	var/guard_broken_by_kick = FALSE
	var/guard_followup_landed = FALSE
	var/recap_guard_kick_options = 0
	var/recap_guard_feint_options = 0
	var/recap_guard_kicks = 0
	var/recap_guard_feints = 0
	var/recap_kick_hits = 0
	var/recap_feint_hits = 0
	var/recap_kick_damage = 0
	var/recap_feint_damage = 0
	var/recap_guard_exposed = 0
	var/recap_guard_vulnerable = 0
	var/recap_guard_rooted = 0

/datum/z121_ai_fight/proc/guard_break_recap()
	return list(
		"破架　踢击机会 [recap_guard_kick_options] 次，破架 [recap_guard_kicks] 次，后续命中 [recap_kick_hits] 次，实伤 [recap_kick_damage] 次。佯攻机会 [recap_guard_feint_options] 次，破架 [recap_guard_feints] 次，后续命中 [recap_feint_hits] 次，实伤 [recap_feint_damage] 次。",
		"佯攻破架效果　确认暴露 [recap_guard_exposed] 次，易伤 [recap_guard_vulnerable] 次，定身 [recap_guard_rooted] 次。"
	)

/datum/z121_ai_fight/proc/handle_enemy_guard(datum/status_effect/buff/clash/guard, distance, reserve)
	if(QDELETED(guard) || visible_enemy_guard(/datum/status_effect/buff/clash) != guard)
		return FALSE
	var/list/plans
	var/list/cast
	if(hand_ready() && world.time >= special_recovery_until && !enemy_hand_may_answer() && guard_safe_special(held_special(fighter.get_active_held_item())))
		plans = weapon_special_plans(reserve, 0)
		if(length(plans))
			cast = choose_safe_attack(plans)
			var/pressure = valuable_art(cast) && (cast["stationary_special"] || cast["control_followup"])
			if(!cast?["special"] || cast["uncertain"] || (!pressure && !feint_reply_fits(cast, TRUE)))
				cast = null
		note_stationary_decision(cast, plans)
	if(!fighter.Adjacent(enemy))
		if(cast)
			return try_weapon_special(reserve, 0, remember_attack_choice(cast, plans))
		return distance == 2 && step_to_break_guard(guard, reserve)
	// 只统计真正到达发动位置的机会。同一次举架只为每种可用手段记一次。
	var/list/feint = feint_plan(null, reserve)
	var/list/kick = guard_kick_plan(guard, reserve, fighter.loc)
	if(kick && kick_opportunity?.resolve() != guard)
		kick_opportunity = WEAKREF(guard)
		recap_guard_kick_options++
	if(feint && feint_opportunity?.resolve() != guard)
		feint_opportunity = WEAKREF(guard)
		recap_guard_feint_options++
	if(cast && cast["score"] * 0.9 > max(kick?["score"] || 0, feint?["score"] || 0))
		return try_weapon_special(reserve, 0, remember_attack_choice(cast, plans))
	if(kick && (!feint || kick["score"] > feint["score"]))
		return try_guard_kick(guard, kick["landing"])
	if(!feint)
		return FALSE
	remember_attack_choice(feint)
	return try_offensive_feint(guard)

// 同一次举架只主动补近一次。保留原路退回的能力，不能为破架走进预警、明夹或死角。
/datum/z121_ai_fight/proc/step_to_break_guard(datum/status_effect/buff/clash/guard, reserve)
	if(dummy_level || guard == last_approached_guard?.resolve() || world.time < max(movement_ready_at(), special_recovery_until) || !can_walk_for_combat())
		return FALSE
	if(moving || fighter.pulledby || fighter.pulling || fighter.doing || fighter.confused || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND))
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/turf/expected = forecast_enemy_tile(world.tick_lag)
	if(!expected)
		return FALSE
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/turf/best_step
	var/best_risk = INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!engagement_step(origin, step, target, visible) || !safe_footwork_step(step, origin))
			continue
		if(!step.Adjacent(target, enemy, fighter) || !step.Adjacent(expected, enemy, fighter) || step == expected)
			continue
		if(forecast_exit_steps(step, impacts, evasion_step_interval(origin, direction)) == INFINITY)
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(risk >= best_risk)
			continue
		// 只为确有后招的破架补步。到位后重新选择，不预支破绽或控制。
		if((feint_blocker(step) || !feint_followup(reserve, step, TRUE)) && !guard_kick_plan(guard, reserve, step))
			continue
		best_step = step
		best_risk = risk
	if(!best_step)
		return FALSE
	if(!validate() || evading || react_to_warnings() || fighter.loc != origin || enemy.loc != target || visible_enemy_guard(/datum/status_effect/buff/clash) != guard)
		return FALSE
	var/revision = vision_revision
	last_approached_guard = WEAKREF(guard)
	if(move_one(best_step, purpose = "破架贴近") && !QDELETED(src) && revision == vision_revision)
		path = null
	return TRUE

// 普通架势被打断不等于产生破绽。只有佯攻实际施加状态后才使用原有的反击唤醒。
/datum/z121_ai_fight/proc/record_guard_break(kicked, datum/status_effect/opened, during_stationary)
	stationary_guard_followup = during_stationary
	if(during_stationary)
		stationary_breaks++
	if(kicked)
		recap_guard_kicks++
	else
		recap_guard_feints++
		if(istype(opened, /datum/status_effect/debuff/exposed))
			recap_guard_exposed++
		else if(istype(opened, /datum/status_effect/debuff/vulnerable))
			recap_guard_vulnerable++
		if(opened && new_root_attempt == world.time && !(enemy.mobility_flags & MOBILITY_MOVE) && pursuit_marker(STATUS_EFFECT_IMMOBILIZED))
			recap_guard_rooted++
	guard_broken_at = world.time
	guard_broken_by_kick = kicked
	guard_followup_landed = FALSE
	if(!opened)
		// 与移动共用可撤销的唤醒，失去目击后不再单独唤醒旧的破架反击。
		schedule_extra_turn(urgent = TRUE)

// 以一次有效破架为单位，后续命中与实伤各记一次。护甲完全吸收也能确认命中。
/datum/z121_ai_fight/proc/record_guard_followup(attack_started_at, damage = TRUE)
	if(isnull(guard_broken_at) || isnull(attack_started_at) || attack_started_at < guard_broken_at || world.time >= guard_broken_at + 2 SECONDS)
		return
	if(!guard_followup_landed)
		guard_followup_landed = TRUE
		if(stationary_guard_followup)
			stationary_break_hits++
		if(guard_broken_by_kick)
			recap_kick_hits++
		else
			recap_feint_hits++
	if(!damage)
		return
	if(stationary_guard_followup)
		stationary_break_damage++
	if(guard_broken_by_kick)
		recap_kick_damage++
	else
		recap_feint_damage++
	guard_broken_at = null

// 原生踢击可推移敌人；身后的落点被第三人占用时，改用佯攻或绕位。
/datum/z121_ai_fight/proc/guard_kick_landing(turf/position, mob/living/target = enemy)
	if(position == fighter.loc)
		if(!fighter.can_kick(target, FALSE))
			return
	else if(fighter.get_num_legs() < 2 || fighter.IsOffBalanced() || !position.Adjacent(target.loc, target))
		return
	if(fighter.IsKnockdown() || fighter.legcuffed || fighter.check_leg_grabbed(1) || fighter.check_leg_grabbed(2) || get_dist(position, target) != 1)
		return
	if(fighter.pulledby || fighter.pulling || fighter.doing || fighter.restrained() || fighter.notransform || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return
	var/direction = get_dir(position, target)
	var/turf/landing = target.loc
	var/steps = HAS_TRAIT(fighter, TRAIT_LAMIAN_TAIL) ? 2 : 1
	for(var/i in 1 to steps)
		var/turf/tile = get_step(landing, direction)
		if(!tile || !sees(tile) || (locate(/mob/living) in tile))
			return
		if(!landing.z121_walk_edge(target, tile))
			break
		landing = tile
	return landing

// 按踢击的共享冷却和失衡代价折算后招。对手可能未被推开，两种落点都必须够得到。
/datum/z121_ai_fight/proc/kick_followup_value(turf/position, turf/landing, cost, reserve)
	var/datum/intent/kick/kick_type = INTENT_KICK
	var/step_delay = position == fighter.loc ? 0 : world.tick_lag
	var/start_after = step_delay + max(initial(kick_type.swingdelay), CEILING(estimate_action_cooldown(initial(kick_type.clickcd)), world.tick_lag))
	var/horizon = step_delay + initial(kick_type.swingdelay) + 2 SECONDS
	var/list/options = list()
	var/list/ratings = turn_ratings()
	for(var/swapping in list(FALSE, TRUE))
		var/list/choices = counter_plans(horizon, reserve + cost, swapping, ratings, start_after, require_contact = TRUE, position = position, allow_shield_strike = TRUE)
		for(var/list/choice as anything in choices)
			var/datum/intent/intent = choice["intent"]
			if(!feint_reply_fits(choice, TRUE) || !counter_lane_clear(position, landing, list(intent)))
				continue
			var/datum/intent/paired = choice["paired"]
			if(paired && !counter_lane_clear(position, landing, list(paired)))
				continue
			options += list(choice)
	var/list/best = pressure_choice(options)
	if(!best)
		return 0
	// 贴墙或强力踢击有额外击倒机会，普通击退则要承担自己失衡期间被反击的风险。
	var/can_knock_down = landing == enemy.loc || HAS_TRAIT(fighter, TRAIT_STRONGKICK)
	return best["score"] * attack_stamina_weight(cost, reserve) * (can_knock_down ? 1.25 : 0.75)

/datum/z121_ai_fight/proc/guard_kick_plan(datum/status_effect/buff/clash/guard, reserve, turf/position)
	if(dummy_level || !ishuman(enemy) || !(INTENT_KICK in fighter.possible_mmb_intents) || HAS_TRAIT(fighter, TRAIT_PACIFISM) || guard == last_kicked_guard?.resolve())
		return
	var/datum/intent/kick/kick_type = INTENT_KICK
	var/cost = max(15, initial(kick_type.misscost))
	if(!hand_ready() || world.time < special_recovery_until || !can_spend_stamina(cost, reserve))
		return
	var/delay = initial(kick_type.swingdelay) + (position == fighter.loc ? 0 : world.tick_lag)
	if(enemy_attack_pending() || !safe_chase_surface(position) || forecast_enemy_tile(delay) != enemy.loc)
		return
	var/turf/landing = guard_kick_landing(position)
	if(!landing)
		return
	var/value = kick_followup_value(position, landing, cost, reserve)
	if(value > 0)
		return list("landing" = landing, "score" = value)

/datum/z121_ai_fight/proc/try_guard_kick(datum/status_effect/buff/clash/guard, turf/landing, datum/z121_cast_sighting/channel, push_out = FALSE, breakout = FALSE)
	if(dummy_level || !validate() || evading || react_to_warnings() || visible_enemy_guard(/datum/status_effect/buff/clash) != guard || guard_kick_landing(fighter.loc) != landing)
		return FALSE
	if(channel && (!can_interrupt_cue(enemy, channel) || landing == enemy.loc))
		return FALSE
	if(push_out && !ward_push_safe(landing))
		return FALSE
	if(breakout && (!rest_control_plan?["kick"] || !rest_control_ready(rest_control_plan)))
		return FALSE
	ward_kick = push_out
	planned_kick_landing = landing
	aim_at_zone(BODY_ZONE_CHEST)
	// try_kick 在前摇后检查意图是否仍存在，因此只传本会话的临时意图，接回或出现预警可立即撤销。
	guard_kick = new(fighter)
	if(channel)
		kick_channel = channel
		interrupt_attempt = channel
	else if(!push_out && !breakout)
		last_kicked_guard = WEAKREF(guard)
	before_kick_middle = fighter.mmb_intent
	before_kick_used = fighter.used_intent
	fighter.mmb_intent = guard_kick
	pressed_intent = guard_kick
	press_attack(enemy, MIDDLE_CLICK)
	if(QDELETED(src) || !guard_kick)
		return TRUE
	var/during_stationary = !!stationary_pressure()
	if(pilot_can_act() && fighter.atkswinging == MIDDLE_CLICK && fighter.used_intent == guard_kick)
		RegisterSignal(fighter, COMSIG_MOB_ON_KICK, PROC_REF(guard_kick_started))
		if(push_out || channel?.staff)
			RegisterSignal(fighter, COMSIG_MOB_KICKED, PROC_REF(spell_kick_result))
		fighter.ClickOn(enemy, "middle=1")
	if(!QDELETED(src) && channel)
		finish_interrupt_attempt(channel)
	if(!QDELETED(src) && guard_kick)
		// 前摇期间自然消失的架势不会通过 checkmiss 前的复核。踢击即使被招架也可能已破架。
		var/broken = !channel && !push_out && !breakout && kick_guard_verified && QDELETED(guard)
		if(broken)
			record_guard_break(TRUE, null, during_stationary)
		if(push_out && ward_kick_landed && can_observe_enemy() && enemy.loc == landing && !known_star_ward(landing) && known_star_ward(fighter.loc))
			spell_event("众生不朽", "踢出保护区", "踢击通过招架判定，确认对手移至保护区外")
		if(kick_strike_sequence)
			var/datum/z121_fight_watch/watch = feedback_watch()
			if(channel?.confirmed)
				watch?.show_strike_result(kick_strike_sequence, "已打断施法")
			else if(broken)
				watch?.show_strike_result(kick_strike_sequence, "已破架")
		cancel_press()
	return TRUE

/datum/z121_ai_fight/proc/guard_kick_started(mob/living/source)
	SIGNAL_HANDLER
	if(guard_kick && source.used_intent == guard_kick)
		if(player)
			var/datum/z121_fight_watch/watch = feedback_watch()
			kick_strike_sequence = watch?.show_strike("踢击·胸部", "结果未确认")
		if(kick_channel)
			record_cast_attack(kick_channel)
		if(ward_kick)
			spell_event("众生不朽", "尝试击退", "在保护边缘踢击，击退结果待原生结算")
		reset_parry_step()

/datum/z121_ai_fight/proc/cancel_guard_kick()
	if(!guard_kick)
		return
	if(!QDELETED(fighter))
		UnregisterSignal(fighter, COMSIG_MOB_ON_KICK)
		if(ward_kick || kick_channel?.staff)
			UnregisterSignal(fighter, COMSIG_MOB_KICKED)
		if(fighter.mmb_intent == guard_kick)
			fighter.mmb_intent = QDELETED(before_kick_middle) ? null : before_kick_middle
		if(fighter.used_intent == guard_kick)
			fighter.used_intent = QDELETED(before_kick_used) ? fighter.a_intent : before_kick_used
	before_kick_middle = null
	before_kick_used = null
	planned_kick_landing = null
	kick_strike_sequence = null
	kick_guard_verified = FALSE
	kick_channel = null
	ward_kick = FALSE
	ward_kick_landed = FALSE
	QDEL_NULL(guard_kick)

// checkmiss 是原生踢击在前摇后、通知目标破架前的最后一次检查。
/datum/z121_ai_fight/proc/guard_kick_still_valid()
	if(!validate() || targeting_disabled() || !fighter.cmode || evading || react_to_warnings() || !guard_kick || !planned_kick_landing || guard_kick_landing(fighter.loc) != planned_kick_landing)
		return FALSE
	if(rest_control_plan?["kick"])
		if(!rest_control_ready(rest_control_plan, verify_route = TRUE) || fighter.used_intent != guard_kick || enemy.pulling || !(INTENT_KICK in fighter.possible_mmb_intents))
			return FALSE
		return planned_kick_landing == rest_push_landing(HAS_TRAIT(fighter, TRAIT_LAMIAN_TAIL) ? 2 : 1, TRUE) && can_spend_stamina(max(15, guard_kick.misscost), rest_control_budget())
	if(!can_spend_stamina(max(15, guard_kick.misscost), defense_reserve(0)))
		return FALSE
	if(kick_channel)
		kick_guard_verified = can_interrupt_cue(enemy, kick_channel) && !known_enemy_guard() && !warned_turfs[planned_kick_landing]
		return kick_guard_verified
	if(ward_kick)
		return can_observe_enemy() && ward_push_safe(planned_kick_landing)
	var/datum/status_effect/buff/clash/guard = last_kicked_guard?.resolve()
	kick_guard_verified = guard && visible_enemy_guard(/datum/status_effect/buff/clash) == guard
	return kick_guard_verified

// 普通架势真正接住这一击时，原生 process_clash 会消费架势并施加破绽。
// 双方同时举架会走独立的拼刀流程，架空或管理员本来就有的架势也不登记。
/mob/living/carbon/human/process_clash(mob/user, obj/item/IM, obj/item/IU, is_bite = FALSE)
	var/datum/z121_ai_fight/session = z121_combat_ai
	var/revision = session?.vision_revision
	var/datum/status_effect/buff/clash/guard = session?.reactive_guard_ref?.resolve()
	var/mob/living/carbon/human/opponent = user
	// 在原生消费架势前保存目击情况。双方同时举架会进入拼刀，不算单方反制。
	var/datum/z121_ai_fight/attacking = user?.z121_combat_ai
	var/entry = attacking?.match_guard_entry(src, IU)
	// 盾护挡下徒手也会调用 process_clash。只有原生实际消费普通架势才归入架反。
	var/datum/status_effect/buff/clash/consumed
	var/seen_at
	var/datum/status_effect/prior_exposure
	var/datum/status_effect/prior_lock
	if(entry && !is_bite && !opponent.has_status_effect(/datum/status_effect/buff/clash))
		consumed = has_status_effect(/datum/status_effect/buff/clash)
		if(consumed && attacking.known_enemy_guard() == consumed)
			seen_at = attacking.guard_seen_at
		prior_exposure = opponent.has_status_effect(/datum/status_effect/debuff/exposed)
		prior_lock = opponent.has_status_effect(/datum/status_effect/debuff/clickcd)
	var/observed = guard && guard.owner == src && ishuman(opponent) && session.enemy == opponent
	var/datum/z121_incoming_round/intercept
	if(guard && guard.owner == src && !is_bite && ishuman(opponent) && !opponent.has_status_effect(/datum/status_effect/buff/clash))
		intercept = session.intercept_snapshot(opponent, IU)
	// 接收者的举架信号先于攻击者的起手信号，预判命中无法依赖 observed_swing_at。
	var/guard_contact = guard && guard == session.melee_guard && guard.owner == src && istype(opponent) && opponent != src && !opponent.has_status_effect(/datum/status_effect/buff/clash)
	var/forecast_contact = guard_contact && session.forecast_guard == guard
	var/predicted = observed && forecast_contact && !is_bite
	if(guard_contact)
		session.resolving_melee_guard = TRUE
	if(observed && !predicted)
		observed = IU && IU == session.observed_weapon?.resolve() && session.observed_victim?.resolve() == src && session.reactive_guard_swing_at == session.observed_swing_at && !opponent.has_status_effect(/datum/status_effect/buff/clash)
	// 肾上腺激涌在原生架反内直接改写已耗耐力，普通 stamina_add 回执不会触发。
	var/rest_spent
	if(guard && guard.owner == src && istype(opponent) && !opponent.has_status_effect(/datum/status_effect/buff/clash) && !has_status_effect(/datum/status_effect/buff/adrenaline_rush))
		rest_spent = stamina
	var/datum/z121_dummy_safety/counter = istype(opponent) ? opponent.z121_dummy_safety?.enter_counter(src) : null
	. = ..()
	if(!isnull(rest_spent) && QDELETED(guard) && !QDELETED(session) && z121_combat_ai == session && stamina < rest_spent && has_status_effect(/datum/status_effect/buff/adrenaline_rush))
		session.start_stamina_sample()
		session.rest_guard_refunds++
		session.rest_guard_restored += rest_spent - stamina
		session.observe_own_stamina(rest_spent, FALSE, 0)
		session.note_defense_refund(opponent, "架反", rest_spent - stamina)
	counter?.leave_counter()
	if(consumed && QDELETED(consumed) && !QDELETED(attacking) && attacking.guard_entry_active(entry))
		attacking.confirm_enemy_clash(seen_at, prior_exposure, prior_lock)
	if(guard_contact && !QDELETED(session))
		session.resolving_melee_guard = FALSE
		if(QDELETED(guard) && session.melee_guard == guard)
			// 原生也能反制撕咬，但这不能证明预判的持械招式按时出现。
			session.finish_melee_guard(guard, z121_combat_ai == session)
		if(forecast_contact && QDELETED(guard) && session.forecast_guard == guard)
			// 旁人消耗了架势也能获得激涌，但不能记成对主目标的预判成功或被破架。
			session.finish_forecast_guard(predicted && z121_combat_ai == session && revision == session.vision_revision && !QDELETED(opponent) && session.can_observe_enemy())
	if(intercept && QDELETED(guard) && !QDELETED(session) && session == z121_combat_ai)
		session.confirm_incoming_round(opponent, "架反", intercept)
	if(observed && QDELETED(guard) && !QDELETED(opponent) && !QDELETED(session) && z121_combat_ai == session && revision == session.vision_revision && session.can_observe_enemy())
		session.dummy_record?.defended("架反")
		session.finish_exchange("架反")
		session.record_guard_opening(opponent)

/datum/z121_ai_fight/proc/record_guard_opening(mob/living/carbon/human/opponent)
	var/datum/status_effect/exposed = opponent.has_status_effect(/datum/status_effect/debuff/exposed)
	if(!exposed)
		return
	// 只按亲手架反后原生破绽的三秒上限估算，不查询对方共享冷却及其修正。
	guard_opening_effect = WEAKREF(exposed)
	enemy_opening_until = world.time + 3 SECONDS
	recovery_intent = null
	feint_opening_until = 0
	counter_ready = TRUE
	record_counter_window()

/datum/z121_ai_fight/proc/guard_reply_available()
	var/datum/status_effect/opened = guard_opening_effect?.resolve()
	return opened && opened.owner == enemy && world.time < enemy_opening_until

/datum/z121_ai_fight/proc/remaining_press_windup()
	var/remaining = pressed_intent.swingdelay_type ? pressed_intent.swingdelay : 0
	if(is_charging() && charge_percent() < 100)
		remaining += max(world.tick_lag, pressed_intent.get_chargetime() - (world.time - charge_started_at()))
	return remaining

/datum/z121_ai_fight/proc/guard_charge_still_fits()
	if(!guard_counter_press)
		return TRUE
	if(!pressed_intent)
		return FALSE
	var/remaining = remaining_press_windup()
	return guard_reply_available() && remaining < opening_time_left() && strong_reply_reaches(pressed_intent, remaining)

// 观察到的定向挥击必须仍是原武器和原招式，且有原生可打断状态。
/datum/z121_ai_fight/proc/interrupt_swing_active()
	var/datum/intent/incoming = observed_intent?.resolve()
	return interrupt_swing_at == observed_swing_at && incoming && enemy.swing_state && enemy.is_swinging(disrupt_only = TRUE) && enemy.a_intent == incoming && enemy.get_active_held_item() == incoming.masteritem && observed_victim?.resolve() == fighter

/datum/z121_ai_fight/proc/holding_reactive_guard()
	var/datum/status_effect/buff/clash/guard = reactive_guard_ref?.resolve()
	if(!guard || guard.owner != fighter)
		return FALSE
	// 提前起架后不能以“尚无挥击”为由直接撤架。由原生反制、破架或自然到期结算。
	if(guard == forecast_guard || holds_charge_guard(guard))
		return TRUE
	if(guard == spell_guard && guarded_spell?.in_area && !guarded_spell.wave.resolved)
		return TRUE
	if(reactive_guard_swing_at == observed_swing_at && enemy.swing_state && enemy.is_swinging() && enemy.a_intent && enemy.a_intent == observed_intent?.resolve() && enemy.get_active_held_item() == observed_weapon?.resolve())
		if(rest_guard_ref != reactive_guard_ref || (observed_victim?.resolve() == fighter && attack_lane_clear(enemy.loc, fighter.loc, enemy.a_intent, enemy, fighter)))
			return TRUE
	release_reactive_guard()
	return FALSE

/datum/z121_ai_fight/proc/release_reactive_guard()
	var/datum/status_effect/buff/clash/guard = reactive_guard_ref?.resolve()
	forget_spell_guard()
	if(melee_guard)
		finish_melee_guard(melee_guard)
	if(forecast_guard)
		forecast_guard = null
	resolving_melee_guard = FALSE
	reactive_guard_ref = null
	rest_guard_ref = null
	reactive_guard_swing_at = null
	// 只撤下本次会话举起的架势。原生 on_remove 仍结算举架冷却。
	if(guard && guard.owner == fighter && fighter.has_status_effect(/datum/status_effect/buff/clash) == guard)
		qdel(guard)

// 定向普攻会在前摇结束后重新检查目标的触及距离，单纯在武器范围内横移仍会被击中。
/datum/z121_ai_fight/proc/step_out_of_strike(datum/intent/incoming, deadline)
	if(!can_walk_for_combat() || fighter.pulledby || fighter.confused)
		return null
	// 有明确落点时按移动就绪拍唤醒，不把每一步都向上取整到常规决策间隔。
	var/start_at = melee_step_ready_at()
	if(start_at > deadline)
		return null
	if(uses_full_rest_tactics())
		return melee_escape_step(start_at, deadline, incoming)
	var/turf/origin = fighter.loc
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/z121_evasion/start = new(origin, null, start_at, 0, 0)
	frontier.Insert(start)
	var/list/earliest = list()
	earliest[origin] = start_at
	// 人偶只可用两秒内看过的相邻安全格作为终点，不能从视锥外接着找路。
	var/use_memory = !dummy_level?.basic && uses_pawn_vision()
	var/list/sight = use_memory ? null : turn_view()
	var/turf/best
	var/datum/PathNode/best_parent
	var/turf/best_exit
	var/best_score = -INFINITY
	var/exit_at = INFINITY
	while(length(frontier.L))
		var/datum/PathNode/z121_evasion/node = frontier.Pop()
		if(node.g > exit_at)
			break
		if(node.g != earliest[node.source])
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(node.source, direction)
			if(!step || (!isnull(earliest[step]) && earliest[step] <= node.g))
				continue
			var/seen = use_memory ? pawn_floor_seen(step) : chase_tile_visible(step, sight)
			if(!seen && (!use_memory || !pawn_memory_edge(node.source, step)))
				continue
			if(!safe_footwork_step(node.source, step) || steps_into_swing(node.source, step))
				continue
			var/turf/first = node.first_step || step
			if(!attack_lane_clear(enemy.loc, step, incoming, enemy, fighter))
				var/risk = group_exposure(step)
				var/charge = enters_charge_lane(origin, first)
				// 旧落点被堵时同轮继续比较其他出口。提交时 move_one 仍会复核并切回步行。
				if(!seen && (risk >= 20 || charge || step.z121_automatic_transfer() || !origin.z121_walk_edge(fighter, step)))
					continue
				var/score = -risk - get_dist(step, enemy)
				// 同拍能避开挥击的出口优先取不迎面撞上另一人的方向。
				if(charge)
					score -= 30
				if(fighter.a_intent && attack_lane_clear(step, enemy.loc, fighter.a_intent))
					score += 6
				if(score > best_score)
					exit_at = node.g
					best_score = score
					best = first
					best_parent = node
					best_exit = step
				continue
			if(!seen)
				continue
			var/ready_at = node.g + max(evasion_step_interval(node.source, direction), dummy_level?.decision_interval)
			if(ready_at > min(exit_at, deadline) || (!isnull(earliest[step]) && earliest[step] <= ready_at))
				continue
			earliest[step] = ready_at
			var/datum/PathNode/z121_evasion/next = new(step, node, ready_at, 0, node.nodes_traversed + 1)
			next.first_step = first
			frontier.Insert(next)
	if(recovering_stamina && (!best || best_parent.prevNode))
		var/turf/next_exit = continue_melee_exit(start_at, min(exit_at, deadline), incoming)
		if(next_exit)
			return next_exit
	remember_melee_exit(best, best_parent, best_exit)
	return best

/datum/z121_ai_fight/proc/react_to_committed_strike(datum/intent/incoming, reserve)
	// 进阶仍可撤步及举架，只禁用针对前摇的抢攻和打断。
	if(dummy_level?.basic || !incoming || !ishuman(enemy) || observed_victim?.resolve() != fighter || observed_intent?.resolve() != incoming || isnull(observed_swing_at))
		return FALSE
	var/obj/item/weapon = observed_weapon?.resolve()
	if(!weapon || incoming.masteritem != weapon || enemy.get_active_held_item() != weapon || enemy.a_intent != incoming || !enemy.is_swinging() || !enemy.swing_state || enemy.incapacitated())
		return FALSE
	if(incoming.noaa || !incoming.swingdelay_type || incoming.swingdelay <= 0)
		return FALSE
	var/rigid = (incoming.swingdelay_type == SWINGDELAY_CANCEL || incoming.swingdelay_type == SWINGDELAY_CANCELSLOW) && enemy.is_swinging(disrupt_only = TRUE)
	var/guardable = incoming.parriable_intent && !incoming.cleave
	var/heavy = weapon.wbalance == WBALANCE_HEAVY || incoming.clickcd >= CLICK_CD_HEAVY
	var/deadline = observed_swing_at + incoming.swingdelay - world.tick_lag
	var/distance = get_dist(fighter, enemy)
	// 同一击已经够不到就守住安全位置。对手跟进后仍按最新攻击线重新判断。
	if(distance && !attack_lane_clear(enemy.loc, fighter.loc, incoming, enemy, fighter))
		cancel_press()
		return !recovering_stamina
	// 原生 swingdelay 在结算后仍短暂保留，不能让残留标记吃掉可撤离的最后一拍。
	if(releasing || evading || moving || fighter.doing || (fighter.swing_state && fighter.is_swinging()) || warned_turfs[fighter.loc] || world.time < special_recovery_until)
		return FALSE
	if(world.time > deadline)
		if(rigid)
			cancel_press()
		// 移动来不及时仍可调整交缠选区，不改变尚待结算的攻击。
		prefer_bind_now()
		return TRUE
	if(rigid && pressed_intent)
		cancel_press()
	var/turf/escape_origin = fighter.loc
	var/turf/escape_target = enemy.loc
	var/escape_revision = vision_revision
	var/turf/escape = step_out_of_strike(incoming, deadline)
	// 能确定躲开重击时先走，不能把抢攻、打断或交缠的预期收益当成已经防住。
	var/dangerous = heavy || !guardable || incoming.swingdelay >= 0.8 SECONDS
	var/needs_exit = rest_escape_priority() || (recovering_stamina && uses_rest_footwork())
	if(!needs_exit && (escape ? !dangerous : rigid))
		var/rushed = try_duel_rush(incoming, escape, deadline, reserve, equal_combat_reach())
		if(QDELETED(src) || is_searching())
			return TRUE
		if(rushed)
			// 出手会产生原生回执、换位或反制。下一合法拍再从实际位置重新规划，不在同拍移动。
			schedule_extra_turn(urgent = TRUE)
			return TRUE
		// 抢攻复核可能因来招消失、换敌或紧急预警而失败，不能再提交原退路。
		if(evading || warned_turfs[fighter.loc] || observed_intent?.resolve() != incoming || !committed_threat())
			return TRUE
	if(escape)
		// 普通快攻击中前的短窗口才比较交缠。即将自然回耐或无法回耐时，有退路就走。
		if(!dangerous && !needs_exit && conserve_by_binding() && prefer_bind_now())
			return TRUE
		cancel_press()
		if(QDELETED(src) || !pilot_can_act() || evading || is_searching() || vision_revision != escape_revision || fighter.loc != escape_origin || enemy?.loc != escape_target || warned_turfs[escape_origin] || world.time > deadline || !committed_threat() || observed_intent?.resolve() != incoming)
			return TRUE
		move_requested = TRUE
		if(movement_ready_at() > world.time)
			return TRUE
		if(move_one(escape, purpose = "规避挥击", urgent = TRUE) || QDELETED(src))
			return TRUE
		if(world.time > deadline || !enemy.swing_state || observed_victim?.resolve() != fighter || observed_intent?.resolve() != incoming)
			return FALSE
	// 已按实际步间冷却搜过所有出口，不再为同一记挥击尝试没有时间走完的侧移。
	if(recovering_stamina && needs_exit && deadline >= world.time && rest_route_step(escape_only = TRUE))
		return TRUE
	if(prefer_bind_now())
		return TRUE
	// 提前举架会直接消费原生拦截，连交缠的判定都进不去。等到命中前才做最后取舍。
	// 原生持械前摇后的架反不要求重武器。退路和交缠均不可用时，也比较已确认的普通挥击。
	if(guardable && deadline - world.time <= max(0.3 SECONDS - world.tick_lag, dummy_level?.decision_interval) && !has_secondary_threat() && committed_threat())
		if(saving_stamina())
			try_rest_guard(deadline, reserve)
		else
			try_raise_guard(max(reserve, last_defense_budget(incoming) + 1))
	return TRUE

// 已确认挥击按结算时刻举架，稳定的瞬发连攻须在下一次出手前举架。
// 原生激涌最多将剩余耐力补至一半，已生效时不赌重复触发。失败仍必须付得起破架代价。
/datum/z121_ai_fight/proc/try_rest_guard(deadline, reserve, datum/intent/forecast)
	if(deadline - world.time > max(0.3 SECONDS, dummy_level?.decision_interval) || has_secondary_threat() || known_enemy_guard() || rest_gain_near())
		return FALSE
	if(fighter.stamina <= fighter.max_stamina * 0.5 || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || fighter.has_status_effect(/datum/status_effect/buff/adrenaline_rush))
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!weapon || weapon.obj_broken || fighter.check_arm_grabbed(fighter.active_hand_index) || prepared_guard || (!forecast && !committed_threat()))
		return FALSE
	// 此处正是在支付防御预算。预留破架损耗后至少还能支付一次普通招架，不能重复扣除整份储备。
	var/remaining = max(last_defense_budget(forecast || observed_intent?.resolve()) + 1, reserve - fighter.max_stamina * BAD_GUARD_FATIGUE_DRAIN / 100)
	if(!try_raise_guard(remaining, forecast = !!forecast))
		return FALSE
	rest_guard_ref = reactive_guard_ref
	rest_guard_attempts++
	dummy_record?.event("回气举架", forecast ? "连攻节奏稳定，无法及时撤离" : "来招即将命中，无法及时撤离")
	return TRUE

/datum/z121_ai_fight/proc/try_raise_guard(reserve, forecast = FALSE, datum/z121_spell_sighting/spell, running_charge = FALSE)
	if(!pilot_can_act())
		return FALSE
	// 真正挥出以后才举架，会由原生 attack 的前摇后分支拦截，那个分支要求防守者当前手持物品。
	if(prepared_guard || !fighter.get_active_held_item() || !(fighter.mobility_flags & MOBILITY_STAND) || !can_spend_stamina(fighter.max_stamina * BAD_GUARD_FATIGUE_DRAIN / 100, reserve))
		return FALSE
	if(!spell && !running_charge && (attack_unresolved() || predict_bind(FALSE, preview = TRUE)))
		return FALSE
	if(spell)
		spell.attempted_guard = TRUE
	else if(forecast)
		if(forecast_attempt_at == rhythm_expected_at)
			return FALSE
		forecast_attempt_at = rhythm_expected_at
	else if(!running_charge)
		if(reactive_guard_attempt_at == observed_swing_at)
			return FALSE
		reactive_guard_attempt_at = observed_swing_at
	if(!fighter.try_guard())
		return FALSE
	var/datum/status_effect/buff/clash/guard = fighter.has_status_effect(/datum/status_effect/buff/clash)
	if(!guard)
		return FALSE
	reactive_guard_ref = WEAKREF(guard)
	reactive_guard_swing_at = (forecast || spell || running_charge) ? null : observed_swing_at
	if(!spell && !running_charge)
		melee_guard = guard
		melee_guard_broken = FALSE
		melee_guard_raises++
		RegisterSignal(guard, COMSIG_QDELETING, PROC_REF(melee_guard_ended))
		var/datum/z121_fight_watch/watch = feedback_watch()
		guard_tactic_sequence = watch?.show_tactic(forecast ? "预判举架·等候来招" : "迎击举架·等候来招")
		if(!forecast)
			dummy_record?.event("迎击举架", "已见持械挥击")
	cancel_press()
	stop_short_chase()
	return TRUE

// 原生架反在 process_clash 内消费架势。删除本身也可能是换手、主动撤架、失效或偏转。
/datum/z121_ai_fight
	var/datum/status_effect/buff/clash/melee_guard
	var/resolving_melee_guard = FALSE
	var/melee_guard_broken = FALSE
	var/guard_tactic_sequence
	var/melee_guard_raises = 0
	var/list/melee_guard_results = list()

/datum/z121_ai_fight/proc/melee_guard_ended(datum/status_effect/buff/clash/guard)
	SIGNAL_HANDLER
	if(guard != melee_guard || resolving_melee_guard)
		return
	finish_melee_guard(guard)
	if(guard == forecast_guard)
		if(guard.expired_naturally)
			forecast_expired++
		finish_forecast_guard(FALSE, melee_guard_broken)

/datum/z121_ai_fight/proc/finish_melee_guard(datum/status_effect/buff/clash/guard, intercepted = FALSE)
	UnregisterSignal(guard, COMSIG_QDELETING)
	melee_guard = null
	var/result = "未确认"
	if(melee_guard_broken)
		result = "被破架"
	else if(guard.expired_naturally)
		result = "自然到期"
	else if(intercepted && !guard.deflected_spell)
		result = "架反成功"
	melee_guard_results[result]++
	if(guard_tactic_sequence)
		var/datum/z121_fight_watch/watch = feedback_watch()
		watch?.show_tactic("[guard == forecast_guard ? "预判举架" : "迎击举架"]·[result]", guard_tactic_sequence)
	dummy_record?.event("近战举架结算", result)
