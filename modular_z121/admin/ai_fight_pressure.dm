/datum/z121_ai_fight
	var/datum/z121_intent_recap/long_swings = new
	var/datum/z121_intent_recap/fatigue_attacks = new
	var/datum/z121_intent_recap/control_attacks = new
	var/datum/z121_intent_recap/refocused_attacks = new
	var/datum/z121_intent_recap/swift_extras = new
	var/list/cast_context
	var/planned_quick_wear = FALSE
	var/planned_swift_gain = 0
	var/swift_deadline = 0
	var/swift_hand
	var/recap_swift_plans = 0
	var/recap_quick_wear = 0
	var/recap_worn_hits = 0
	var/recap_worn_followups = 0
	var/recap_range_steps = 0
	var/recap_range_cancels = 0
	var/recap_range_penalties = 0

/datum/z121_melee_attempt
	var/quick_wear = FALSE
	var/swift_gain = 0
	var/list/strike_context

// 归属在原生出手时确定。命中或实伤回执可能晚于定身结束，不再按回执时的状态判断。
/datum/z121_ai_fight/proc/pursuit_context()
	var/list/stats = list()
	if(deflected_opening && deflected_opening == guard_opening_effect && guard_reply_available())
		stats += deflect_followups
	if(is_fatigue_pursuit())
		stats += fatigue_attacks
	if((shield_root && stable_marker == shield_root && stable_target_time()) || (counter_window?.shield_reply && guard_reply_available()))
		stats += shield_replies
	else if(is_skill_pursuit())
		stats += control_attacks
	if(axe_pursuit_active())
		stats += axe_followups
	add_parry_followup_stats(stats)
	return stats

/datum/z121_ai_fight/proc/rest_reply_metrics()
	return list(
		"出手轮数" = rest_reply_rounds,
		"超限轮数" = rest_reply_overruns,
		"冻结回耐应急还击次数" = frozen_rest_replies,
		"两次防守后最小预计余量" = isnull(min_rest_reply_margin) ? "无" : min_rest_reply_margin,
	)

// 普攻信号和接收方提前拦截互斥。仅在其中一个入口确认本轮还击，追加击不重记。
/datum/z121_ai_fight/proc/record_rest_commit(list/stats, datum/intent/intent)
	if(!rest_reply_active || fighter.dualwield_processing)
		return
	reset_rest_route()
	refund_reply_until = 0
	rest_reply_used = TRUE
	stats += rest_replies
	if(rest_strike_plan?["critical"])
		critical_rest_used = TRUE
		stats += critical_rest_replies
	if(!dummy_level && rest_strike_plan)
		// 冻结自然回耐时可能长期无法结束回气，原有应急出手单列，不混入普通回气的每轮上限。
		if(rest_strike_plan["pressured"])
			rest_round_replies++
			if(rest_round_replies == 1)
				rest_reply_rounds++
			else if(rest_round_replies == 2)
				rest_reply_overruns++
		else
			frozen_rest_replies++
		var/margin = rest_strike_plan["margin"]
		if(isnum(margin) && (isnull(min_rest_reply_margin) || margin < min_rest_reply_margin))
			min_rest_reply_margin = margin
	rest_reply_reasons[rest_reply_active]++
	if(!dummy_level?.basic)
		dummy_record?.event("回气自救还击", "[rest_reply_active]，原地使用[intent.name]，继续回气")

/datum/z121_ai_fight/proc/record_strike_context(datum/z121_melee_attempt/attempt, datum/intent/intent)
	var/list/stats = pursuit_context()
	var/key = "[attempt.distance]格"
	var/datum/z121_intent_recap/range_stats = distance_attacks[key]
	if(!range_stats)
		range_stats = new
		distance_attacks[key] = range_stats
	stats += range_stats
	if(!fighter.dualwield_processing)
		note_actual_commit(attempt.started_at)
		resumed_attack(stats, attempt.started_at)
		mark_spell_resume(stats, attempt.started_at, attempt.counter_window)
	note_duel_strike(attempt, stats)
	note_angle_strike(attempt, stats)
	if(mutual_exchange())
		attempt.exchange_id = retreat_id
		stats += rejoined_strikes
	record_rest_commit(stats, intent)
	add_strike_stats(stats, attempt, intent)
	add_shield_strike_stats(stats, attempt, intent)
	if(protected_swing(intent))
		stats += long_swings
	if(ispath(attempt.mode_type, /datum/rmb_intent/aimed) && attempt.aimed_zone && attempt.aimed_zone == missed_aim_zone(intent, attempt.distance))
		stats += refocused_attacks
	if(attempt.quick_wear)
		recap_quick_wear++
	if(!fighter.dualwield_processing)
		// 只有同一手在普通姿态本应仍处于冷却时真正再次出招，才计为迅捷争取到的额外攻击。
		if(world.time < swift_deadline && fighter.active_hand_index == swift_hand)
			stats += swift_extras
		swift_deadline = 0
		if(attempt.swift_gain > world.time && ispath(attempt.mode_type, /datum/rmb_intent/swift))
			recap_swift_plans++
			swift_hand = fighter.active_hand_index
			swift_deadline = min(attempt.swift_gain, world.time + estimate_action_cooldown(intent.clickcd))
	attempt.strike_context = stats
	for(var/datum/z121_intent_recap/entry as anything in stats)
		entry.attempts++

/datum/z121_intent_recap/proc/attack_summary()
	return "出手 [attempts]，命中 [results["hit"] || 0]，实伤 [damaging_hits]"

/datum/z121_ai_fight/proc/pressure_recap()
	return list(
		"长前摇　[long_swings.attack_summary()]，脱距 [long_swings.results["range"] || 0]，连续失败暂停 [recap_swing_pauses] 次。",
		"快攻磨甲　出手 [recap_quick_wear] 次，确认损耗 [recap_worn_hits] 次，击坏后同部位实伤 [recap_worn_followups] 次。",
		range_duel_recap(),
		"有效距离　受罚命中 [recap_range_penalties] 次，蓄力中调整 [recap_range_steps] 次，放弃低收益蓄力 [recap_range_cancels] 次。",
		"控制战技　确认控制 [recap_skill_controls] 次，追击[control_attacks.attack_summary()]。",
		"精疲力竭　观察 [recap_fatigue_seen] 次，确认定身 [recap_fatigue_roots] 次，追击[fatigue_attacks.attack_summary()]。",
		"姿态选择　迅捷预计可追加 [recap_swift_plans] 次，实际提前[swift_extras.attack_summary()]。精准校准[refocused_attacks.attack_summary()]。",
	)

// 只有迅捷能把同招的下一击也放进已观察到的窗口，才让它在近分时胜过低耗姿态。
// 这里不预支尚未命中的控制、自然回气或等待期间可能出现的新破绽。
/datum/z121_ai_fight/proc/swift_followup_gain(datum/intent/intent, cost, reserve, impact, recovery, ordinary, turf/position)
	var/window = max(opening_time_left(), stable_target_time())
	if(!window || protected_swing(intent) || !can_spend_stamina(cost * 2, reserve + fighter.max_stamina * 0.05))
		return 0
	var/next_impact = impact + attack_windup(intent)
	var/early = next_impact + CEILING(recovery, world.tick_lag)
	if(early + world.tick_lag > window || next_impact + CEILING(ordinary, world.tick_lag) < window)
		return 0
	if(strike_coverage(intent, early, position = position || fighter.loc) != 1)
		return 0
	return world.time + window

// 猛砸的击退可能把对手送出己方射程。受压且需要拉开时才给控距收益。
/datum/z121_ai_fight/proc/smash_spacing_weight(distance)
	if(fighter.STASTR < 10 || !(enemy.mobility_flags & MOBILITY_STAND))
		return 1
	if(pursuit_time_left() || retreating_enemy())
		return 0.5
	if(distance <= 1 && (enemy_attack_pending() || fighter.stamina > fighter.max_stamina * 0.45))
		return 1.3
	return 0.85

// 敌人贴入精确射程内侧时，用已经蓄好的进度与重新起手比较。沿用原生松键时的半威力和零穿甲。
/datum/z121_ai_fight/proc/should_replace_charge(distance, reserve)
	if(!is_charging() || offhand_reply_active || guard_counter_press || !isnull(interrupt_swing_at) || !ishuman(enemy))
		return FALSE
	var/datum/intent/current = pressed_intent
	var/remaining = remaining_press_windup()
	var/opening = charged_reply ? opening_time_left() : 0
	var/list/ratings = turn_ratings()
	var/list/modes = normal_attack_modes()
	var/mode = fighter.rmb_intent?.type
	if(!mode || !(mode in modes))
		return FALSE
	var/list/held
	for(var/list/option as anything in score_attack_modes(current, distance, remaining, opening, reserve, modes, ratings, FALSE))
		if(option["mode"] == mode)
			held = option
			break
	var/list/options = list()
	for(var/list/option as anything in rank_attack_intents(fighter.possible_a_intents, current.masteritem, distance, FALSE, opening, reserve, FALSE, ratings, start_after = world.tick_lag, require_contact = TRUE))
		var/datum/intent/other = option["intent"]
		if(other == current || option["gap"] || option["uncertain"] || range_penalty(other, distance))
			continue
		if(opening && option["windup"] + world.tick_lag >= opening)
			continue
		options += list(option)
	var/list/alternative = pressure_choice(options)
	if(!alternative)
		return FALSE
	if(!held || (held["armor_stops"] && !alternative["armor_stops"]))
		return TRUE
	return !alternative["armor_stops"] && held["score"] < alternative["score"] * 0.9
