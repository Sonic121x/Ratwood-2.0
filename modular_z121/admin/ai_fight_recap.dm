#include "ai_fight_species_recap.dm"
#include "ai_fight_stationary_recap.dm"
#include "ai_fight_stamina_metrics.dm"

/client/var/z121_last_fight_recap

/client/proc/z121_ai_fight_recap()
	set name = "AI代打复盘"
	set category = "MOD"
	set desc = "查看本次连接最近一场结束的代打。"
	if(check_rights_for(src, R_ADMIN))
		to_chat(src, z121_last_fight_recap || span_notice("还没有已结束的代打记录。"))

/datum/z121_ai_fight
	var/recap_target
	var/list/recap_intents = list()
	var/list/recap_by_intent = list()
	var/list/recap_slow_skips = list()
	var/list/last_slow_skip_turn = list()
	var/list/recap_attack_modes = list()
	var/last_strike_mode
	var/recap_mode_changes = 0
	var/recap_parry_switches = 0
	var/list/recap_aim = list()
	var/list/recap_hits = list()
	var/list/recap_special_hits = list()
	var/list/recap_results = list()
	var/recap_damaging_attacks = 0
	var/recap_main_damage = 0
	var/recap_side_damage = 0
	var/recap_pressure_swaps = 0
	var/recap_paired_attacks = 0
	var/recap_double_hits = 0
	var/recap_shield_pressure = 0
	var/recap_armor_focus = 0
	var/switched_cast = FALSE
	var/switched_strike = FALSE
	var/datum/weakref/planned_pressure_gear
	var/recap_offensive_casts = 0
	var/recap_casts_stopped = 0
	var/recap_casts_on_target = 0
	var/list/recap_parry_responses = list()
	var/list/recap_dodge_responses = list()
	var/datum/z121_intent_recap/dodge_strikes = new
	var/datum/z121_intent_recap/dodge_mode_changes = new
	var/datum/z121_intent_recap/dodge_casts = new
	var/list/recap_special_skips = list()
	var/list/special_evaluation
	var/planned_special_skip
	var/cast_after_parries = FALSE
	var/cast_after_dodges = FALSE
	var/cast_damage_confirmed = FALSE
	var/recap_unsafe_attacks = 0
	var/recap_intercepts = 0
	var/recap_wave_turns = 0
	var/list/recap_counter_methods = list("立即" = 0, "补步" = 0, "等待" = 0)
	var/list/recap_counter_actions = list("主手" = 0, "副手" = 0, "战技" = 0)
	var/list/recap_counter_misses = list()
	var/recap_counter_hits = 0
	var/datum/special_intent/unhit_cast
	var/datum/z121_counter_window/cast_counter_window
	var/recap_cast_started_at
	var/cast_pending = FALSE
	var/feints_attempted = 0
	var/feints_succeeded = 0
	var/list/choice_history = list()
	var/list/turn_choice
	var/list/pressed_choice
	var/list/cast_choice
	var/list/cast_row

/datum/z121_melee_attempt
	var/datum/weakref/recorded_enemy
	var/side_hand = FALSE
	var/paired_first_hit = FALSE
	var/datum/z121_intent_recap/intent_recap
	var/datum/z121_intent_recap/mode_recap
	var/after_dodges = FALSE
	var/changed_after_dodges = FALSE
	var/list/choice_row
	var/list/choice_result

/datum/z121_intent_recap
	var/label
	var/attempts = 0
	var/damaging_hits = 0
	var/list/results = list()

// 按原生出手时的意图归类。双持追加击和延迟返回的伤害回执都沿用各自的出手记录。
/datum/z121_ai_fight/proc/record_intent_attempt(datum/z121_melee_attempt/attempt, datum/intent/intent)
	var/basis = attempt.after_death ? (curtain_strike ? "帷幕补斩" : "死亡后普通攻击") : (profile_strike_reason || "常规判断")
	if(pilot_choices)
		record_pilot_choice(basis)
	attempt.recorded_enemy = WEAKREF(enemy)
	if(!dummy_level && !attempt.after_death && !attempt.disabled_target && can_observe_enemy())
		attempt.learning_owner = WEAKREF(learning_for(primary_foe, enemy, turn_ratings()))
	if(!attempt.after_death && primary_foe?.awaiting_followup)
		attempt.after_switch = TRUE
		primary_foe.awaiting_followup = FALSE
	if(!attempt.after_death)
		record_species_strike(attempt)
		record_strike_context(attempt, intent)
		record_stationary_strike(attempt, intent)
	var/datum/z121_intent_recap/stats = recap_by_intent[attempt.intent_type]
	if(!stats)
		stats = new
		stats.label = intent.name
		recap_by_intent[attempt.intent_type] = stats
	stats.attempts++
	attempt.intent_recap = stats
	// 追加击和首击来自同一选择。首击刚被闪避不能倒算为这次选择的依据。
	if(fighter.dualwield_processing && length(recent_attack_intents))
		var/datum/z121_melee_attempt/first = recent_attack_intents[length(recent_attack_intents)]
		attempt.after_dodges = first.after_dodges
	else
		attempt.after_dodges = !attempt.after_death && !!frequent_defense_intent("dodge")
		if(attempt.after_dodges && attempt.mode_type)
			var/failed_mode = failed_dodge_mode(intent)
			if(failed_mode && failed_mode != attempt.mode_type)
				attempt.changed_after_dodges = TRUE
				dodge_mode_changes.attempts++
	if(attempt.after_dodges)
		dodge_strikes.attempts++
	// 只比较普攻真正采用的姿态，右键动作和取消蓄力不制造切换记录。
	var/datum/rmb_intent/mode = fighter.rmb_intent
	if(mode)
		var/datum/z121_intent_recap/stance = recap_attack_modes[mode.type]
		if(!stance)
			stance = new
			stance.label = mode.name
			recap_attack_modes[mode.type] = stance
		stance.attempts++
		attempt.mode_recap = stance
		if(last_strike_mode && last_strike_mode != mode.type)
			recap_mode_changes++
		last_strike_mode = mode.type
	dummy_record?.strike(attempt, intent, fighter.dualwield_processing && length(recent_attack_intents))
	if(attempt.dummy_strike)
		if(attempt.after_death || pilot_choices)
			attempt.dummy_strike["战术依据"] = basis
		stationary_decision_fields(attempt.dummy_strike)
		if((normal_steps.replies in attempt.strike_context) || (recovery_steps.replies in attempt.strike_context))
			attempt.dummy_strike["避击后首击"] = "是"
		if(stationary_heavies in attempt.strike_context)
			attempt.dummy_strike["站桩重招"] = "是"
	if(attempt.choice_row)
		// 一次决策可能对应两个原生出手，各自只写自己的回执，复盘不保留身体或装备引用。
		attempt.choice_result = list("kind" = "unknown")
		if(ishuman(enemy) && attempt.aimed_zone)
			attempt.choice_result["aim"] = parse_zone(attempt.aimed_zone)
		var/list/strikes = attempt.choice_row["strikes"]
		strikes += list(attempt.choice_result)
	record_wear_trial(attempt, intent)

// 同轮可能比较多种姿态、双手和多个落点，每个放弃原因只算一次。
/datum/z121_ai_fight/proc/note_slow_skip(reason)
	if(!busy || !reason || isnull(last_combat_turn_at) || last_slow_skip_turn[reason] == last_combat_turn_at)
		return
	last_slow_skip_turn[reason] = last_combat_turn_at
	recap_slow_skips[reason]++

// 换手后按接管时的左右手归类，原生第三击不会把两次伤害都记给主手。
/datum/z121_ai_fight/proc/record_pressure_damage(datum/z121_melee_attempt/attempt)
	group_strike(null, TRUE, !!attempt.counter_window, attempt.recorded_enemy?.resolve(), attempt)
	attempt.learned_move?.revise(1)
	confirm_learned_choice(attempt.choice_row, "确认实伤")
	if(attempt.dummy_strike)
		attempt.dummy_strike["确认实伤"] = "是"
		dummy_record?.weapon_stat(attempt.dummy_strike, "普攻实伤")
	if(attempt.species_head_hit)
		recap_head_damage++
		if(attempt.species_weak)
			recap_head_weak.damaging_hits++
	clear_slow_pause(attempt)
	for(var/datum/z121_intent_recap/entry as anything in attempt.strike_context)
		entry.damaging_hits++
	attempt.intent_recap.damaging_hits++
	if(attempt.mode_recap)
		attempt.mode_recap.damaging_hits++
	if(attempt.after_dodges)
		dodge_strikes.damaging_hits++
	if(attempt.changed_after_dodges)
		dodge_mode_changes.damaging_hits++
	if(attempt.choice_result)
		attempt.choice_result["damage"] = TRUE
	if(attempt.side_hand)
		recap_side_damage++
	else
		recap_main_damage++
	if(!attempt.after_death)
		record_guard_followup(attempt.started_at)

/datum/z121_ai_fight/proc/clear_pressure_plan()
	profile_strike_reason = null
	planned_stationary_heavy = FALSE
	planned_wear_trial = FALSE
	pressed_choice = null
	planned_feint_skip = null
	planned_strike_kind = null
	planned_follow_kind = null
	planned_head_weak = null
	planned_follow_head_weak = null
	planned_quick_wear = FALSE
	planned_swift_gain = 0
	switched_strike = FALSE
	planned_pressure_gear = null
	planned_special_skip = null

// 只读取同一拍、同一件武器的即时评估。候选地格、佯攻后招、蓄力取消均不累计。
/datum/z121_ai_fight/proc/current_special_skip()
	if(!special_evaluation || special_evaluation["at"] != world.time || special_evaluation["weapon"] != REF(fighter.get_active_held_item()))
		return
	if(recap_unsafe_attacks > special_evaluation["unsafe"])
		return "收招风险高"
	return special_evaluation["reason"]

/datum/z121_ai_fight/proc/record_defense_response(action)
	if(frequent_defense_intent("parry"))
		recap_parry_responses[action]++
	if(frequent_defense_intent("dodge"))
		recap_dodge_responses[action]++

/datum/z121_ai_fight/proc/track_pressure_plan(list/plan)
	snapshot_pressure_options()
	clear_pressure_plan()
	if(pilot_choices)
		profile_strike_reason = pilot_choice_reason(plan)
	planned_wear_trial = plan?["wear_trial"]
	planned_stationary_heavy = plan?["stationary_heavy"]
	planned_feint_skip = feint_skip_reason(plan)
	track_strike_kinds(plan)
	planned_quick_wear = plan?["quick_wear"]
	planned_swift_gain = plan?["swift_gain"]
	pressed_choice = take_attack_choice(fighter.a_intent.type, fighter.rmb_intent?.type)
	planned_special_skip = current_special_skip()
	switched_strike = plan?["switch_hand"]
	var/obj/item/gear
	if(plan?["shield_pressure"])
		gear = pressure_shield()
	else if(plan?["focus"])
		gear = focus_armor()
	if(gear)
		planned_pressure_gear = WEAKREF(gear)

/datum/z121_ai_fight/proc/track_strike_kinds(list/aim)
	planned_strike_kind = strike_kind(aim?["first_chance"], aim?["first_wear"])
	planned_follow_kind = strike_kind(aim?["second_chance"], aim?["second_wear"])
	planned_head_weak = aim?["first_head_weak"]
	planned_follow_head_weak = aim?["second_head_weak"]

// 只在真实出手信号里登记，取消蓄力、选招或主动换手失败都不算一次攻击。
/datum/z121_ai_fight/proc/record_pressure_strike(datum/z121_melee_attempt/attempt)
	attempt.stationary_heavy = planned_stationary_heavy
	attempt.wear_trial = planned_wear_trial
	attempt.species_weak = planned_head_weak
	attempt.follow_species_weak = planned_follow_head_weak
	. = log_actual_choice(pressed_choice, world.time)
	reset_parry_step()
	note_skill_level(outcome_weapon)
	if(planned_feint_skip)
		recap_feint_skips[planned_feint_skip]++
	if(planned_special_skip)
		recap_special_skips[planned_special_skip]++
	if(switched_strike)
		recap_pressure_swaps++
	var/obj/item/gear = planned_pressure_gear?.resolve()
	if(gear && gear.loc == enemy && !gear.obj_broken)
		if(istype(gear, /obj/item/rogueweapon/shield) && world.time < pressure_until && gear == resisting_gear?.resolve())
			recap_shield_pressure++
		else if(focusing_armor(gear))
			recap_armor_focus++
	clear_pressure_plan()

// 候选只保留同一招式在同一手上的最高分，多个姿态和战技落点不挤占其他招式的位置。
/datum/z121_ai_fight/proc/choice_label(list/plan)
	var/datum/intent/intent = plan["intent"]
	var/datum/special_intent/special = plan["special"]
	var/hand = (plan["offhand"] || plan["switch_hand"]) ? fighter.get_inactive_hand_index() : fighter.active_hand_index
	var/label = plan["feint"] ? "佯攻后招" : "[hand == 1 ? "左" : "右"]·[special ? "战技·[special.name]" : intent.name]"
	var/datum/rmb_intent/mode = plan["mode"]
	if(intent && mode)
		label += "（姿态[initial(mode.name)]）"
	var/datum/intent/paired = plan["paired"]
	if(paired)
		label += "（预计追加[paired.name]）"
	if(plan["rhythm_risk"])
		label += "（预计撞上反击）"
	var/delay = round((plan["windup"] + plan["start_delay"]) / (1 SECONDS), 0.01)
	return "[html_encode(label)] [round(plan["score"], 0.01)]分/[delay]秒"

/datum/z121_ai_fight/proc/alternative_label(list/selected, list/other)
	var/label = choice_label(other)
	if(other["armor_stops"] && !selected["armor_stops"])
		return "[label]（预计挡下）"
	if(other["switch_hand"] && !selected["switch_hand"] && other["score"] >= selected["score"])
		return "[label]（换手收益不足）"
	if(other["score"] < selected["score"] * 0.9)
		return "[label]（评分较低）"
	if(other["windup"] + other["start_delay"] > selected["windup"] + selected["start_delay"])
		return "[label]（命中较晚）"
	if(other["cost"] > selected["cost"])
		return "[label]（更耗耐力）"
	return label

// 只在本轮确定操作后取样。不保存武器、意图、候选表或地格引用，不把补步及主动等待算成出招。
/datum/z121_ai_fight/proc/remember_attack_choice(list/selection, list/plans)
	. = selection
	turn_choice = null
	var/list/chosen = selection?["try_sidestep"] ? selection["fallback"] : selection
	if(!chosen || chosen["gap"] || chosen["step"] || chosen["utility"] || (!chosen["feint"] && chosen["start_delay"]) || chosen["score"] <= 0)
		return
	if(construct_policy)
		compare_species_choice(chosen, plans)
	var/datum/intent/strike = chosen["intent"]
	var/datum/special_intent/cast = chosen["special"]
	var/list/first
	var/list/second
	var/list/other_stance
	var/first_move
	var/has_special = !!cast
	for(var/list/option as anything in plans)
		if(option["gap"] || option["utility"] || option["score"] <= 0)
			continue
		if(option["special"])
			has_special = TRUE
		var/move = option["intent"] || option["special"] || option["feint"]
		if(strike && move == strike && option["mode"] && option["mode"] != chosen["mode"] && option["paired"] == chosen["paired"] && option["start_delay"] == chosen["start_delay"])
			if(!other_stance || option["score"] > other_stance["score"])
				other_stance = option
		if(!move || move == strike || move == cast || (chosen["feint"] && option["feint"]))
			continue
		if(!first || option["score"] > first["score"])
			if(move != first_move)
				second = first
			first = option
			first_move = move
		else if(move != first_move && (!second || option["score"] > second["score"]))
			second = option
	var/summary = choice_label(chosen) + pressure_details(chosen)
	if(other_stance)
		var/datum/rmb_intent/alternative = other_stance["mode"]
		summary += "　同招[html_encode(initial(alternative.name))] [round(other_stance["score"], 0.01)]分"
	if(first)
		summary += "　备选 [alternative_label(chosen, first)]"
	if(second)
		summary += "、[alternative_label(chosen, second)]"
	if(!has_special && !chosen["offhand"] && !chosen["switch_hand"])
		var/reason = current_special_skip()
		if(reason)
			summary += "　未用战技（[html_encode(reason)]）"
	var/ability = chosen["feint"] ? /datum/rmb_intent/feint : (cast ? cast.type : strike.type)
	var/obj/item/weapon = cast ? chosen["weapon"] : strike?.masteritem
	var/datum/intent/paired = chosen["paired"]
	turn_choice = list("turn" = last_combat_turn_at, "ability" = ability, "mode" = chosen["mode"], "weapon" = REF(weapon), "paired" = paired?.type, "summary" = summary)
	if(!dummy_level && chosen["learned_reason"] && primary_foe)
		turn_choice["learned_reason"] = chosen["learned_reason"]
		turn_choice["learned_foe"] = primary_foe.number
		turn_choice["summary"] += "　交手经验·[html_encode(chosen["learned_reason"])]"
	if(dummy_record)
		turn_choice["评分"] = round(chosen["score"], 0.01)
		turn_choice["预计命中用时秒"] = round((chosen["windup"] + chosen["start_delay"]) / (1 SECONDS), 0.01)
	if(construct_policy)
		turn_choice["species"] = species_snapshot(chosen)

/datum/z121_ai_fight/proc/ranked_reaction_choice(list/plans)
	return remember_attack_choice(best_attack_plan(plans), plans)

// 换手会重建意图。仅在动作、姿态和实际装备都一致时才沿用原评分。
/datum/z121_ai_fight/proc/take_attack_choice(ability, mode)
	var/list/choice = turn_choice
	turn_choice = null
	if(!choice || choice["turn"] != last_combat_turn_at || choice["ability"] != ability || choice["mode"] != mode)
		return
	if(ability != /datum/rmb_intent/feint && choice["weapon"] != REF(fighter.get_active_held_item()))
		return
	if(ispath(ability, /datum/intent))
		var/datum/intent/paired = planned_paired_intent(fighter.get_active_held_item(), FALSE, attack_windup(fighter.a_intent))
		if(choice["paired"] != paired?.type)
			return
	return choice

/datum/z121_ai_fight/proc/log_actual_choice(list/choice, started, outcome)
	if(!choice)
		return
	var/list/row = list("summary" = "[wave_recap_time(started)]　[choice["summary"]]", "outcome" = outcome, "strikes" = list())
	if(choice["learned_reason"])
		row["learned_counts"] = record_learned_choice(choice)
	if(dummy_record)
		row["评分"] = choice["评分"]
		row["预计命中用时秒"] = choice["预计命中用时秒"]
	if(choice["species"])
		log_species_choice(choice, row)
	choice_history += list(row)
	if(length(choice_history) > 5)
		choice_history.Cut(1, 2)
	return row

/datum/z121_ai_fight/proc/choice_outcome(list/row, list/result_names)
	if(row["outcome"])
		return row["outcome"]
	var/list/parts = list()
	for(var/list/strike as anything in row["strikes"])
		var/detail = result_names[strike["kind"]]
		if(strike["zone"])
			detail += html_encode(strike["zone"])
		if(strike["damage"])
			detail += "（实伤）"
		if(strike["aim"] && strike["aim"] != strike["zone"])
			detail = "瞄准[html_encode(strike["aim"])]，[detail]"
		parts += detail
	return length(parts) ? jointext(parts, "，追加击·") : "结果未确认"

/datum/z121_counter_window
	var/hit = FALSE
	var/missed = FALSE
	var/bind_advantage = FALSE

/datum/z121_ai_fight/proc/record_counter_attack(datum/z121_counter_window/window, action)
	if(!window || window.attacked || window.missed)
		return
	window.attacked = TRUE
	if(window.is_feint)
		feint_replies_sent++
	if(fighter.has_status_effect(/datum/status_effect/buff/weapon_binded))
		window.bind_advantage = TRUE
		bind_counters++
	if(window.parry_broken)
		recap_broken_attacks++
	mark_counter_feasible(window)
	recap_counter_attacked++
	recap_counter_methods[window.method]++
	recap_counter_actions[action]++
	if(window == counter_window)
		cancel_counter_wake()

/datum/z121_ai_fight/proc/record_counter_hit(datum/z121_counter_window/window)
	if(window?.attacked && !window.hit)
		window.hit = TRUE
		if(window.bind_advantage)
			bind_counter_hits++
		if(window.parry_broken)
			recap_broken_hits++
		recap_counter_hits++

/datum/z121_ai_fight/proc/finish_counter_recap(datum/z121_counter_window/window)
	if(!window || window.attacked || window.missed)
		return
	// 原生 do_after 返回前窗口可能已关闭。等到确定施放成败后再统计，避免同一机会既出手又错失。
	if(cast_pending && cast_counter_window == window)
		return
	window.missed = TRUE
	recap_counter_misses[window.miss_reason]++

/datum/z121_ai_fight/proc/note_attack_result(kind, zone)
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	if(attempt.result)
		return
	attempt.result = kind
	if(attempt.learning_owner)
		learn_melee_outcome(attempt, kind)
	if(attempt.strike_sequence)
		show_melee_result(attempt, zone)
	if(interrupt_attempt?.attempted && !interrupt_attempt.confirmed && !interrupt_attempt.result)
		interrupt_attempt.result = kind
	if(attempt.disabled_target)
		record_disabled_outcome(kind)
	group_strike(kind == "hit", FALSE, !!attempt.counter_window, attempt.recorded_enemy?.resolve(), attempt)
	if(attempt.wear_trial)
		attempt.trial_result_at = world.time
	learn_parry_shift(attempt, kind)
	if(attempt.exchange_id && (kind == "hit" || kind == "parry" || (kind == "dodge" && !iscarbon(enemy))))
		finish_exchange("近身出手", attempt.exchange_id)
	if(attempt.dummy_strike)
		var/list/names = z121_fight_result_names()
		attempt.dummy_strike["结果"] = names[kind] || "未确认"
		dummy_record?.weapon_stat(attempt.dummy_strike, "普攻[attempt.dummy_strike["结果"]]")
		attempt.dummy_strike["实际回执用时秒"] = (world.time - attempt.started_at) / (1 SECONDS)
		if(zone)
			attempt.dummy_strike["落点"] = parse_zone(zone)
	if(attempt.choice_result)
		attempt.choice_result["kind"] = kind
		if(zone && ishuman(enemy))
			attempt.choice_result["zone"] = parse_zone(zone)
	learn_swing_result(attempt, kind)
	for(var/datum/z121_intent_recap/entry as anything in attempt.strike_context)
		entry.results[kind]++
	attempt.intent_recap.results[kind]++
	if(attempt.mode_recap)
		attempt.mode_recap.results[kind]++
	recap_results[kind]++
	if(kind == "parry" && outcome_defensive_parry)
		defensive_parries++
		defensive_parry_until = world.time + 1 SECONDS
	if(kind == "hit")
		confirm_learned_choice(attempt.choice_row, "命中")
		if(istype(duel, /datum/z121_practice_round/combat_dummy))
			var/datum/z121_practice_round/combat_dummy/practice = duel
			practice.record_incoming_hit(zone, attempt)
		if(zone && ishuman(enemy))
			record_aim_hit(attempt, zone)
		if(ishuman(enemy) && outcome_intent && range_penalty(outcome_intent, get_dist(fighter, enemy)))
			recap_range_penalties++
		if(attempt.after_dodges)
			dodge_strikes.results["hit"]++
		if(attempt.changed_after_dodges)
			dodge_mode_changes.results["hit"]++
		if(attempt.paired_first_hit)
			recap_double_hits++
		if(!attempt.after_death)
			record_counter_hit(attempt.counter_window)
			record_feint_followup()
			record_guard_followup(attempt.started_at, FALSE)
		if(zone && ishuman(enemy))
			recap_hits[parse_zone(zone)]++

/datum/z121_ai_fight/proc/attack_position_penalty(datum/intent/intent, distance)
	var/penalty = 2 * range_penalty(intent, distance)
	if(distance > 1 && distance == intent.reach && recent_resistance(intent.masteritem) == "range")
		penalty += 2
	return penalty

/datum/z121_ai_fight/proc/format_recap_counts(list/counts)
	if(!length(counts))
		return "无"
	var/list/entries = list()
	for(var/label in counts)
		entries += "[html_encode(label)] × [counts[label]]"
	return jointext(entries, "、")

/datum/z121_ai_fight/proc/finish_recap_actions()
	close_weapon_memory()
	reset_stationary_target()
	// 会话在持续施放中结束时，没有原生成功回执或命中的动作仍是未出手。
	if(cast_pending)
		finish_offensive_cast(unhit_cast, FALSE)
	finish_counter_recap(counter_window)

/proc/z121_fight_result_names()
	var/static/list/result_names = list("hit" = "命中", "parry" = "被招架", "clash" = "被主动架反", "limbguard" = "被盾护拦截", "dodge" = "被闪避", "range" = "目标脱离射程", "blocked" = "攻击线受阻", "miss" = "落空", "disrupted" = "受击打断", "interrupted" = "AI 主动取消", "unknown" = "结果未确认")
	return result_names

/datum/z121_ai_fight/proc/build_recap(reason)
	finish_recap_actions()
	var/list/result_names = z121_fight_result_names()
	var/list/results = list()
	for(var/kind in recap_results)
		results[result_names[kind]] = recap_results[kind]
	var/list/lines = list(
		"<b>[duel ? "战斗人偶复盘" : "AI代打复盘"] · [html_encode(recap_target)]</b>　[html_encode(reason)]",
		"普攻意图：[format_recap_counts(recap_intents)]",
		"普攻右键姿态　从开战姿态起变更 [recap_mode_changes] 次。应对来招切入防御 [recap_parry_switches] 次，单独发动的右键动作另计。",
		"普攻结果：[format_recap_counts(results)]",
		"普攻确认造成伤害 [recap_damaging_attacks] 次，按开战时的手位统计，主手 [recap_main_damage] 次，副手 [recap_side_damage] 次。",
	)
	if(length(finisher_counts))
		lines += "失能终结　[format_recap_counts(finisher_counts)]"
		if(finisher_deaths)
			lines += "确认死亡前的可见失能平均时长 [pursuit_metrics["失能至死亡平均秒"]] 秒，击杀归属按原生伤害回执另计。"
	for(var/mode in recap_attack_modes)
		var/datum/z121_intent_recap/stance = recap_attack_modes[mode]
		lines += "姿态·[html_encode(stance.label)]　出手 [stance.attempts]，命中 [stance.results["hit"] || 0]，实伤 [stance.damaging_hits]，被闪避 [stance.results["dodge"] || 0]，被招架 [stance.results["parry"] || 0]。"
	for(var/intent_type in recap_by_intent)
		var/datum/z121_intent_recap/stats = recap_by_intent[intent_type]
		var/list/outcomes = stats.results
		lines += "<b>[html_encode(stats.label)]</b>　出手 [stats.attempts]，命中 [outcomes["hit"] || 0]，实伤 [stats.damaging_hits]，受击打断 [outcomes["disrupted"] || 0]，脱距 [outcomes["range"] || 0]，攻击线受阻 [outcomes["blocked"] || 0]。"
	lines += list(
		"放弃慢招（每轮同一原因只计一次）　[format_recap_counts(recap_slow_skips)]",
		"双持　主动换手出招 [recap_pressure_swaps] 次，双重打击 [recap_paired_attacks] 次，两击均命中 [recap_double_hits] 次。",
		"护甲完全吸收（已计入命中）：[format_recap_counts(recap_armor_blocks)]",
		"进攻战技施放 [recap_offensive_casts] 次，其中 [recap_casts_on_target] 次命中锁定目标，因旁人进入范围中止后续结算 [recap_casts_stopped] 次。",
		"普攻或佯攻出手时放弃当前手战技的原因　[format_recap_counts(recap_special_skips)]",
		"频繁被招架后的实际出招　[format_recap_counts(recap_parry_responses)]",
		"频繁被闪避后的实际出招　[format_recap_counts(recap_dodge_responses)]",
		"反闪避　普攻 [dodge_strikes.attempts] 击，命中 [dodge_strikes.results["hit"] || 0]，实伤 [dodge_strikes.damaging_hits]。进攻战技 [dodge_casts.attempts] 次，命中 [dodge_casts.results["hit"] || 0]，确认实伤 [dodge_casts.damaging_hits]。",
		"同武器同招连续被闪避后更换姿态 [dodge_mode_changes.attempts] 次，首击命中 [dodge_mode_changes.results["hit"] || 0] 次，实伤 [dodge_mode_changes.damaging_hits] 次。",
		"走位与反制：放弃高风险战技 [recap_unsafe_attacks] 次，成功截步 [recap_intercepts] 次，多段战技结算后额外决策 [recap_wave_turns] 次。",
	)
	lines += timing_recap_lines()
	lines += stall_recap_lines()
	lines += mobility_recap_lines()
	lines += bind_recap_lines()
	lines += stamina_recap_lines()
	var/holds = pace_detail_text(critical_hold_metrics())
	if(holds)
		lines += "防守留步　[holds]。"
	if(pilot_choices)
		lines += "代打接战　[html_encode(combat_trigger || "未记录")]。"
		var/wait_reason = feedback_watch()?.recovery_reason
		if(wait_reason)
			lines += "代打待命　等待身体恢复（[html_encode(wait_reason)]）。"
		lines += pilot_recap_lines()
	if(length(opponents) > 1)
		var/list/group = group_metrics()
		lines += "多人交战　敌人 [group["敌人总数"]] 名，最多同时看见 [group_peak] 名，多人交战 [round(group["多人交战秒"], 0.01)] 秒，切换主攻 [group_switches] 次。"
		lines += "应对夹击　遭夹击 [group_trapped] 次，脱离 [group_escaped] 次，调整站位 [group_moves] 次，成功防守 [group_defenses] 次，范围战技累计命中 [group_area_hits] 人次。"
	if(dummy_record)
		lines += dummy_record.weapon_recap()
	lines += stationary_recap_lines()
	lines += exchange_recap()
	lines += wear_trial_recap()
	if(species_tactics_enabled())
		lines += species_recap_lines()
	lines += search_recap()
	if(vision_report)
		lines += vision_recap_lines()
	if(can_track_levels())
		lines += level_recap_lines()
	lines += fire_recap_lines()
	if(length(contact_fire_stats))
		lines += "接触火源　[format_recap_counts(contact_fire_stats)]。"
	lines += "地面避险　发现陷阱 [recap_trap_sites] 处，成功绕行 [recap_trap_detours] 次，主动撤离 [recap_trap_exits] 次，通路受阻 [recap_trap_waits] 次。"
	lines += pressure_recap()
	if(length(recap_shin_choices))
		lines += shin_recap_line()
	if(recap_axe_casts)
		lines += axe_recap_line()
	if(length(art_reasons))
		lines += "战技选择　[format_recap_counts(art_reasons)]。"
	if(length(ring_wave_results))
		lines += "巨剑环扫　[format_recap_counts(ring_wave_results)]。"
	lines += armor_zone_recap()
	lines += parry_recap()
	lines += ground_recap()
	lines += weapon_recovery_recap()
	if(recap_baits || recap_baits_protected || ishuman(enemy))
		lines += "遭遇诱招　识破 [recap_baits - recap_baits_taken] 次，中招 [recap_baits_taken] 次，保护期内挡下 [recap_baits_protected] 次。"
	if(ishuman(enemy) || recap_bait_attempts || length(recap_bait_blocks))
		lines += "主动诱招　发动 [recap_bait_attempts] 次，猜中 [recap_bait_successes] 次。预测依据与结果　[format_recap_counts(recap_bait_predictions)]。"
		if(length(recap_bait_blocks))
			lines += "诱招未能发动（同轮同原因只计一次）　[format_recap_counts(recap_bait_blocks)]。"
	if(ishuman(enemy))
		lines += guard_watch_recap()
		lines += guard_break_recap()
		lines += "破盾　被盾牌招架 [recap_shield_parries] 次，主动耗盾 [recap_shield_pressure] 次，确认击坏盾牌 [recap_shields_broken] 面。"
		lines += "破甲　集中破甲 [recap_armor_focus] 次，损耗护甲 [recap_armor_damaged] 次，击坏护甲 [recap_armor_broken] 件，破甲后造成伤害 [recap_after_break_damage] 次。"
		lines += "普攻瞄准：[format_recap_counts(recap_aim)]"
		lines += "普攻实际命中：[format_recap_counts(recap_hits)]"
		lines += "武器战技实际命中：[format_recap_counts(recap_special_hits)]"
	lines += "<b>反击</b>　识别 [recap_counter_windows] 次收招或破绽，出手 [recap_counter_attacked] 次，命中锁定目标 [recap_counter_hits] 次，其中普攻确认造成伤害 [recap_counter_wounded] 次。"
	lines += counter_break_recap()
	lines += "出手时机：[format_recap_counts(recap_counter_methods)]。反击方式：[format_recap_counts(recap_counter_actions)]。"
	lines += "未出手 [recap_counter_windows - recap_counter_attacked] 次，原因包括 [format_recap_counts(recap_counter_misses)]。"
	lines += "佯攻　实际发动 [feints_attempted] 次，制造破绽 [feints_succeeded] 次，其中 [feints_converted] 次有后招命中，破绽期间共命中 [feint_followup_hits] 次。"
	lines += counterplay_summary()
	lines += warning_recap_lines()
	lines += spell_recap_lines()
	lines += ranged_recap_lines()
	if(length(choice_history))
		lines += "<b>最近 [length(choice_history)] 次可核对的出招</b>　同轮评分 / 预计命中用时，佯攻按后招估算"
		for(var/list/row as anything in choice_history)
			lines += "[row["summary"]]　→ [choice_outcome(row, result_names)]"
	return jointext(lines, "<br>")

// 战技共用冷却。同一招的各波沿用同一个实例，直到首次命中或下一次施放。
/datum/z121_ai_fight/proc/begin_offensive_cast(datum/special_intent/special)
	if(player)
		// 原生读条返回时，玩家可能已经换手。仅在确认施放后发布这份快照。
		cast_strike_label = strike_label("战技·[special.name]")
		cast_strike_sequence = null
		cast_secondary_hit = FALSE
	cast_disabled_target = targeting_disabled()
	cast_learning_owner = null
	cast_learning_weapon = null
	cast_learned_move = null
	if(!dummy_level && !cast_disabled_target && can_observe_enemy())
		cast_learning_owner = WEAKREF(learning_for(primary_foe, enemy, turn_ratings()))
		cast_learning_weapon = WEAKREF(fighter.get_active_held_item())
	snapshot_pressure_options()
	cast_context = pursuit_context()
	cast_exchange_id = mutual_exchange() ? retreat_id : null
	if(cast_exchange_id)
		cast_context += rejoined_strikes
	cast_feint_skip = feint_skip_reason(null)
	cast_choice = take_attack_choice(special.type)
	dummy_record?.start_cast(special, cast_choice, get_dist(fighter, enemy), fighter.get_active_held_item())
	begin_stationary_cast()
	cast_species_active = !!construct_policy
	cast_head_hit = FALSE
	cast_head_damage = FALSE
	cast_row = null
	unhit_cast = special
	cast_after_parries = !!frequent_defense_intent("parry")
	if(cast_after_parries)
		cast_context += parry_casts
	if(hobble_confirmed())
		cast_context += hobble_followups
	cast_after_dodges = !!frequent_defense_intent("dodge")
	cast_damage_confirmed = FALSE
	recap_cast_started_at = world.time
	cast_counter_window = pending_counter()
	cast_pending = TRUE

/datum/z121_ai_fight/proc/finish_offensive_cast(datum/special_intent/special, succeeded)
	if(!cast_pending || unhit_cast != special)
		return
	cast_pending = FALSE
	finish_waited_special(special, succeeded)
	dummy_record?.finish_cast(succeeded)
	finish_stationary_cast(succeeded)
	if(succeeded)
		if(cast_strike_label)
			var/datum/z121_fight_watch/watch = feedback_watch()
			var/result = cast_secondary_hit ? "命中其他敌人" : (special.cancelled ? "战技中断" : "已施放·命中未确认")
			cast_strike_sequence = watch?.show_strike(cast_strike_label, result)
		note_actual_commit(recap_cast_started_at)
		resumed_attack(cast_context, recap_cast_started_at)
		mark_spell_resume(cast_context, recap_cast_started_at, cast_counter_window)
		if(dummy_level)
			dummy_level.next_attack_at = recap_cast_started_at + dummy_level.attack_interval
		reset_parry_step()
		note_skill_level(istype(special.iparent, /obj/item) ? special.iparent : null, special)
		if(cast_feint_skip)
			recap_feint_skips[cast_feint_skip]++
		cast_row = log_actual_choice(cast_choice, recap_cast_started_at, "未确认命中锁定目标")
		recap_offensive_casts++
		committed_attack(cast_disabled_target)
		if(cast_disabled_target)
			record_disabled_outcome("cast")
		note_duel_strike(null)
		for(var/datum/z121_intent_recap/entry as anything in cast_context)
			entry.attempts++
		if(cast_after_parries)
			recap_parry_responses["战技·[special.name]"]++
		if(cast_after_dodges)
			recap_dodge_responses["战技·[special.name]"]++
			dodge_casts.attempts++
		if(switched_cast)
			recap_pressure_swaps++
		record_counter_attack(cast_counter_window, "战技")
	else
		cast_learning_owner = null
		cast_species_active = FALSE
		if(cast_counter_window != counter_window)
			finish_counter_recap(cast_counter_window)
		cast_counter_window = null
		unhit_cast = null
	cast_choice = null
	cast_strike_label = null

/datum/z121_ai_fight/proc/record_cast_hit(datum/special_intent/special, zone)
	if(unhit_cast != special)
		return
	// do_after 成功时，首段可能在原生右键返回前就击倒目标并结束会话。
	finish_offensive_cast(special, TRUE)
	var/datum/z121_fight_learning/history = cast_learning_owner?.resolve()
	if(history && history.control == control_revision && history == primary_foe?.learning)
		cast_learned_move = history.note_move(special.type, null, cast_learning_weapon, 0.2)
	confirm_learned_choice(cast_row, "命中")
	if(cast_strike_sequence)
		show_cast_hit(zone)
	if(cast_row)
		cast_row["outcome"] = "命中锁定目标"
	if(dummy_record?.cast_event)
		dummy_record.cast_event["结果"] = "命中锁定目标"
		dummy_record.weapon_stat(dummy_record.cast_event, "战技命中")
		dummy_record.cast_event["首次命中用时秒"] = (world.time - recap_cast_started_at) / (1 SECONDS)
	recap_casts_on_target++
	if(cast_disabled_target)
		record_disabled_outcome("cast_hit")
	stationary_cast_hit()
	if(cast_exchange_id)
		finish_exchange("近身战技", cast_exchange_id)
	note_control_impact(special)
	for(var/datum/z121_intent_recap/entry as anything in cast_context)
		entry.results["hit"]++
	if(cast_after_dodges)
		dodge_casts.results["hit"]++
	reset_shield_progress()
	record_counter_hit(cast_counter_window)
	record_guard_followup(recap_cast_started_at, FALSE)
	cast_counter_window = null
	unhit_cast = null

// 复用实际受伤回执。即使同一战技有多波或多次命中，整次施放只登记一次实伤。
/datum/z121_ai_fight/proc/confirm_dodge_cast_damage(zone)
	if(!unhit_cast && cast_head_hit && !cast_head_damage && check_zone(zone) == BODY_ZONE_HEAD)
		cast_head_damage = TRUE
		recap_head_cast_damage++
		if(cast_row?["head_weak"])
			recap_head_weak.damaging_hits++
	if(cast_damage_confirmed || unhit_cast)
		return
	cast_damage_confirmed = TRUE
	confirm_waited_damage()
	cast_learned_move?.revise(1)
	confirm_learned_choice(cast_row, "确认实伤")
	if(cast_strike_sequence)
		show_cast_hit(zone)
	if(cast_disabled_target)
		primary_foe?.reset_stall()
	if(dummy_record?.cast_event)
		dummy_record.cast_event["确认实伤"] = "是"
		dummy_record.weapon_stat(dummy_record.cast_event, "战技实伤")
		dummy_record.damaging_casts++
	for(var/datum/z121_intent_recap/entry as anything in cast_context)
		entry.damaging_hits++
	if(cast_after_dodges)
		dodge_casts.damaging_hits++

// 在原生战技已经选定受击人和部位时登记。重击的后续段、鞭缠的随机左右脚都按各自结算计数。
/datum/special_intent/proc/z121_record_special_impact(mob/living/victim, zone, damage_flag)
	var/weapon_hit = istype(iparent, /obj/item/rogueweapon)
	if(weapon_hit)
		victim?.z121_combat_ai?.record_incoming_special_hit(src)
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	z121_resolving_wave?.record_area_impact(session, victim)
	if(!session || session.fighter != howner || session.enemy != victim || session.started_special != src)
		return FALSE
	if(z121_resolving_wave && (z121_resolving_wave.cast_at != session.recap_cast_started_at || (session.player && z121_resolving_wave.pilot?.resolve() != session)))
		return FALSE
	if(!weapon_hit)
		// 空手上挑等招式会击退目标，但原生武器伤害入口不会结算部位。
		session.record_cast_hit(src)
		return FALSE
	if(!ishuman(victim))
		// 非人形回到 attacked_by，仍可能因武器威力过低等原因直接返回。
		if(session.own_feint_active())
			session.consuming_feint_special = src
		if(session.unhit_cast == src || session.consuming_feint_special == src)
			RegisterSignal(victim, COMSIG_MOB_APPLY_DAMGE, PROC_REF(z121_confirm_special_damage))
			return TRUE
		return FALSE
	session.record_cast_hit(src, zone)
	session.record_feint_followup(src)
	if(zone)
		var/obj/item/bodypart/part = victim.get_bodypart(zone)
		if(part && session.cast_species_active && !session.cast_head_hit && check_zone(zone) == BODY_ZONE_HEAD)
			session.cast_head_hit = TRUE
			session.recap_head_cast_hits++
			if(session.cast_row?["head_weak"])
				session.recap_head_weak.results["hit"]++
		var/hit_area = part ? parse_zone(zone, part) : "部位未确认"
		session.recap_special_hits["[name]·[hit_area]"]++
		return session.begin_cast_impact(iparent, zone, damage_flag)
	return FALSE

/datum/special_intent/proc/z121_confirm_special_damage(mob/living/victim, damage, damagetype)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	var/obj/item/weapon = iparent
	if(damage > 0 && damagetype == weapon?.damtype && session && session.fighter == howner && session.enemy == victim && session.started_special == src)
		session.record_cast_hit(src)
		session.record_feint_followup(src)
		UnregisterSignal(victim, COMSIG_MOB_APPLY_DAMGE)

// 各具体招式调用同一原生伤害过程；保留其所有参数及返回值，不重写伤害结算。
#define Z121_RECAP_WEAPON_HIT(path) \
path/apply_generic_weapon_damage(mob/living/target, dam, d_type, zone, bclass, no_pen = FALSE, full_pen = FALSE) { \
	var/watching = z121_record_special_impact(target, zone, d_type); \
	var/animal_loss = (watching && isanimal(target)) ? target.getBruteLoss() : null; \
	var/generation = watching ? target.z121_damage_generation : null; \
	. = ..(); \
	if(istype(watching, /datum/z121_ai_fight)) { \
		var/datum/z121_ai_fight/observer = watching; \
		if(!QDELETED(observer)) observer.finish_cast_impact(); \
	} else if(watching) { \
		UnregisterSignal(target, COMSIG_MOB_APPLY_DAMGE); \
		var/datum/z121_ai_fight/session = howner?.z121_combat_ai; \
		if(!isnull(animal_loss) && !QDELETED(target) && session?.started_special == src && session.enemy == target && target.z121_damage_generation == generation + 1 && target.getBruteLoss() > animal_loss) session.confirm_dodge_cast_damage(); \
		if(session?.consuming_feint_special == src) session.consuming_feint_special = null; \
	} \
}

Z121_RECAP_WEAPON_HIT(/datum/special_intent/side_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/shin_swipe)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/piercing_lunge)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/ground_smash)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/flail_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/axe_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/whip_coil)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/greatsword_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/greatflail_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/upper_cut)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/polearm_backstep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_volcano_slam)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_sweep_sword)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_trident)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_dendor_vine_reap)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/graggar_break_the_ranks)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/arcyne_descent)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/quarterstaff_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/drakkyrmaw_bite)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/madman_delusion)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/scythe_cone)
#undef Z121_RECAP_WEAPON_HIT
