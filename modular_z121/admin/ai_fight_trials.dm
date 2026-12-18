// 新候选只在完整 AI 的普通进攻轮次中标记。反击、佯攻后招和回气仍按原来的即时磨甲规则。
/datum/z121_ai_fight
	var/planned_wear_trial = FALSE
	var/datum/z121_melee_attempt/last_wear_trial
	var/list/recap_wear_trials = list()

// 短蓄力与挥击分别检查。实际松键前仍重查瞄点、射程和安全性，不为试探放宽长前摇。
/datum/z121_ai_fight/proc/short_wear_safe(datum/intent/intent, delay)
	if(delay > 0.8 SECONDS || protected_swing(intent) || intent.get_chargetime() > 0.5 SECONDS)
		return FALSE
	if(delay && (fighter.pulledby || fighter.pulling || enemy_hand_may_answer() || known_enemy_guard() || slow_swing_weight(intent) < 1 || late_guard_weight(intent, delay) < 1))
		return FALSE
	if(strike_coverage(intent, delay, position = fighter.loc) != 1)
		return FALSE
	if(istype(intent, /datum/intent/mace/smash) && fighter.STASTR >= 10 && short_reach_pressure())
		return shield_push_useful(fighter.loc, intent)
	return TRUE

// 猛砸的减速和击退有原生间隔。只根据自己实际命中的记录估计，
// 只有能压住对手、继续接招或需要脱压时才把这份控距价值加给磨甲。
/datum/z121_ai_fight/proc/smash_wear_control(datum/intent/intent)
	if(!istype(intent, /datum/intent/mace/smash) || istype(intent, /datum/intent/mace/smash/shield) || fighter.STASTR < 10)
		return FALSE
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		if(ispath(attempt.intent_type, /datum/intent/mace/smash) && attempt.result == "hit" && world.time < attempt.started_at + 5 SECONDS)
			return FALSE
	return shield_push_useful(fighter.loc, intent)

/datum/z121_melee_attempt
	var/wear_trial = FALSE
	var/wear_damage_type
	var/trial_result_at
	var/trial_worn = FALSE
	var/datum/z121_intent_recap/trial_stats

// 原评分已考虑攻击周期、耐力和实际穿透。只在一成以内破同分，依据多出来的单击收益，
// 不把伤害或多层磨甲重复加到总分里，也不把站桩当作无法招架、闪避的控制窗口。
/datum/z121_ai_fight/proc/prepare_stationary_strikes(list/plans)
	if(!stationary_pressure() || fighter.pulledby || fighter.pulling || enemy_hand_may_answer() || known_enemy_guard())
		return
	var/list/quick
	var/list/heavy = list()
	var/list/safe = list()
	var/distance = get_dist(fighter, enemy)
	var/quiet = stationary_unanswered()
	var/frequent_parry = can_pressure_parry()
	for(var/list/plan as anything in plans)
		if(isnull(plan["contact_power"]) || plan["uncertain"] || plan["gap"] || plan["score"] <= 0 || plan["rhythm_risk"] || plan["weak_point"] || plan["extra_head_option"])
			continue
		var/datum/intent/intent = plan["intent"]
		if(!intent || range_penalty(intent, distance))
			continue
		var/delay = plan["windup"]
		var/strong = ispath(plan["mode"], /datum/rmb_intent/strong)
		if(!delay && !strong && !intent.cleave && (!quick || plan["score"] > quick["score"]))
			quick = plan
		if(!strong && !intent.cleave && !plan["hobble_value"] && !(frequent_parry && !intent.parriable_intent) && delay < 0.5 SECONDS)
			continue
		if(isnull(safe[intent]))
			// 保留慢招保护、失手折价和临时架反记忆。短兵压住长兵时还要检查击退后能否跟上。
			safe[intent] = short_wear_safe(intent, delay)
		if(!safe[intent])
			continue
		heavy += list(plan)
	var/threshold = quiet ? 1 : 1.1
	for(var/list/plan as anything in heavy)
		var/datum/intent/intent = plan["intent"]
		var/through = plan["contact_power"] > quick?["contact_power"] * threshold
		var/wear = plan["armor_stops"] && plan["contact_wear"] > quick?["contact_wear"] * threshold
		if(wear && last_wear_trial?.intent_type == intent.type && last_wear_trial.weapon_ref == WEAKREF(intent.masteritem) && wear_trial_paused())
			continue
		var/control = plan["hobble_value"] > 0 && plan["hobble_chance"] >= 50
		var/bypass = frequent_parry && !intent.parriable_intent && quick?["parry_risk"]
		if(bypass && !plan["windup"] && !intent.cleave && !ispath(plan["mode"], /datum/rmb_intent/strong))
			plan["stationary_bypass"] = TRUE
			continue
		if(through || wear || control || bypass)
			plan["stationary_heavy"] = TRUE

/datum/z121_ai_fight/proc/prepare_wear_options(list/plans)
	if(!length(plans) || !ishuman(enemy) || enemy_attack_pending() || evading || warned_turfs[fighter.loc])
		return
	prepare_stationary_strikes(plans)
	var/peak = 0
	var/list/candidates = list()
	var/list/coverage = list()
	var/list/push = list()
	var/obj/item/weapon = fighter.get_active_held_item()
	for(var/list/plan as anything in plans)
		if(plan["gap"] || plan["uncertain"] || plan["score"] <= 0)
			continue
		if(secure_strike(plan))
			return
	// 所有可靠直伤都比较完再调整磨甲，避免低序号意图在中途返回前单独获益。
	for(var/list/plan as anything in plans)
		if(plan["gap"] || plan["uncertain"] || plan["score"] <= 0)
			continue
		if(!plan["armor_stops"] || plan["control_followup"] || plan["hobble_value"])
			continue
		if(plan["quick_wear"])
			peak = max(peak, plan["score"])
		var/datum/intent/intent = plan["intent"]
		if(!weapon || !intent || intent.masteritem != weapon || plan["first_wear"] <= 0 || plan["paired"] || plan["start_delay"] || plan["rhythm_risk"])
			continue
		if(!plan["stationary_heavy"])
			if(isnull(coverage[intent]))
				coverage[intent] = short_wear_safe(intent, plan["windup"])
			if(!coverage[intent])
				continue
		if(isnull(push[intent]))
			push[intent] = smash_wear_control(intent)
		if(push[intent])
			// 与已有受压时的猛砸估值取高，不重复计算两次击退。
			plan["score"] *= 1.3 / smash_spacing_weight(get_dist(fighter, enemy))
		candidates += list(plan)
		peak = max(peak, plan["score"])
	for(var/list/plan as anything in candidates)
		plan["short_wear"] = TRUE
		plan["wear_peak"] = peak

// 同一武器的磨甲计划可以换意图。换武器、实际穿透或完成试探后重新取样。
/datum/z121_ai_fight/proc/repeated_wear_block(datum/intent/intent)
	var/count = length(recent_attack_intents)
	if(count < 2)
		return FALSE
	var/parries = 0
	var/ineffective = 0
	var/datum/weakref/weapon = WEAKREF(intent.masteritem)
	for(var/i = count, i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS || attempt.wear_trial || !isnull(attempt.damage_confirmed_at))
			break
		if(attempt.weapon_ref != weapon || attempt.strike_kind != "纯磨甲")
			continue
		if(attempt.result == "parry")
			parries++
		else if(!isnull(attempt.absorbed_at) && !attempt.damaged_armor)
			ineffective++
		if((i == count - 1 && parries + ineffective == 2) || parries + ineffective >= 3)
			return TRUE
	return FALSE

// 原生回执可能迟于出手。尚未确认磨甲或实伤时，四秒内不追加试探优先权。
/datum/z121_ai_fight/proc/wear_trial_paused()
	if(!last_wear_trial || last_wear_trial.trial_worn || !isnull(last_wear_trial.damage_confirmed_at))
		return FALSE
	var/since = last_wear_trial.trial_result_at || last_wear_trial.started_at
	return world.time < since + 4 SECONDS

// 先走原来的选手、弱点和快攻比较。只在原本仍会重复同一磨甲招式时才允许一次近分试探。
/datum/z121_ai_fight/proc/best_pressure_plan(list/plans)
	var/list/best = best_attack_plan(plans)
	// 只在还要重复被挡的普攻时放宽破招架战技的近分门槛。实伤、佯攻和明确破绽不让位。
	if(best?["parry_risk"] && !best["special"] && !best["feint"] && !best["gap"] && !dummy_level?.basic && !pursuit_time_left() && !confirmed_parry_break())
		var/list/cast
		for(var/list/option as anything in plans)
			if(!option["special"] || !option["break_parry"] || option["uncertain"] || option["rhythm_risk"] || option["gap"] || option["start_delay"])
				continue
			// 只有能接实伤、直伤或确实覆盖多名敌人时才额外放宽；纯耗甲沿用九成门槛。
			var/minimum = valuable_art(option) ? 0.8 : 0.9
			if(option["score"] >= best["score"] * minimum && (!cast || cast["score"] < option["score"]))
				cast = option
		if(cast)
			return cast
	if(!best?["short_wear"] || !repeated_wear_block(best["intent"]))
		return best
	var/list/pressure = list()
	var/list/alternatives = list()
	var/datum/intent/primary = best["intent"]
	var/blocked_type = last_blocked_damage_type(primary)
	for(var/list/plan as anything in plans)
		if(plan["score"] < best["wear_peak"] * 0.9 || plan["rhythm_risk"] || plan["uncertain"])
			continue
		if(plan["feint"] || (plan["control_followup"] && (!plan["follow_wear_only"] || plan["follow_focus"])) || plan["pressure_wear"])
			pressure += list(plan)
			continue
		var/datum/intent/alternative = plan["intent"]
		if(plan["short_wear"] && alternative.item_d_type != primary.item_d_type && alternative.item_d_type != blocked_type)
			alternatives += list(plan)
	if(length(pressure))
		return best_attack_plan(pressure)
	if(!length(alternatives) || wear_trial_paused())
		return best
	var/list/trial = best_attack_plan(alternatives)
	if(!trial)
		return best
	// 同一轮还会为佯攻及战技安全性重新选招，不能污染原候选表。
	trial = trial.Copy()
	trial["wear_trial"] = TRUE
	return trial

// 若最佳选择已经切换伤害类型，不因试探而反选刚被挡下的攻击。
/datum/z121_ai_fight/proc/last_blocked_damage_type(datum/intent/primary)
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(attempt.weapon_ref != WEAKREF(primary.masteritem) || attempt.strike_kind != "纯磨甲")
			continue
		if(attempt.result == "parry" || (!isnull(attempt.absorbed_at) && !attempt.damaged_armor))
			return attempt.wear_damage_type
		break

// 只为一秒内即将恢复、当前已经付得起且确有后招的破防留耐。没有条件时继续攻击，
// 不为远期冷却或未知走位等待，也不改变回气还击和反击的储备。
/datum/z121_ai_fight/proc/pressure_reserve(list/choice, reserve)
	var/datum/intent/intent = choice?["intent"]
	if(!intent?.masteritem || !choice["short_wear"] || choice["wear_trial"] || !can_pressure_parry() || !repeated_wear_block(intent))
		return 0
	var/datum/status_effect/feint = fighter.has_status_effect(/datum/status_effect/debuff/feintcd)
	var/datum/status_effect/skill = fighter.has_status_effect(/datum/status_effect/debuff/specialcd)
	var/hold = 0
	var/delay = feint ? CEILING(feint.duration - world.time, world.tick_lag) : 0
	if(delay > 0 && delay <= 1 SECONDS && !feint_blocker(ready_after = delay))
		var/list/reply = feint_followup(reserve, fighter.loc, TRUE, delay)
		if(reply)
			hold = reply["cost"]
			if(reply["special"])
				hold += fighter.max_stamina * 0.15
	delay = skill ? CEILING(skill.duration - world.time, world.tick_lag) : 0
	if(delay > 0 && delay <= 1 SECONDS)
		var/list/possible = weapon_special_plans(reserve, 0, delay)
		var/list/cast = choose_safe_attack(possible, preview = TRUE)
		if(cast?["control_followup"] && !cast["try_sidestep"] && (valuable_art(cast) || cast["follow_focus"]))
			hold = max(hold, cast["cost"] + fighter.max_stamina * 0.15)
	return hold

/datum/z121_ai_fight/proc/record_wear_trial(datum/z121_melee_attempt/attempt, datum/intent/intent)
	attempt.wear_damage_type = intent?.item_d_type
	if(!attempt.wear_trial)
		return
	last_wear_trial = attempt
	var/datum/z121_intent_recap/stats = recap_wear_trials[intent.name]
	if(!stats)
		stats = new
		stats.label = intent.name
		recap_wear_trials[intent.name] = stats
	stats.attempts++
	attempt.trial_stats = stats
	attempt.strike_context += stats
	if(attempt.choice_row)
		attempt.choice_row["summary"] += "　更换伤害类型试探"
	if(attempt.dummy_strike)
		attempt.dummy_strike["替代试探"] = "是"

/datum/z121_ai_fight/proc/confirm_trial_wear(datum/z121_melee_attempt/attempt)
	if(!attempt.trial_stats || attempt.trial_worn)
		return
	attempt.trial_worn = TRUE
	attempt.trial_stats.results["wear"]++
	if(attempt.dummy_strike)
		attempt.dummy_strike["试探确认磨甲"] = "是"

/datum/z121_ai_fight/proc/wear_trial_recap()
	if(!length(recap_wear_trials))
		return list("连续受阻后换伤害类型试探 0 次。")
	var/list/lines = list()
	for(var/label in recap_wear_trials)
		var/datum/z121_intent_recap/stats = recap_wear_trials[label]
		lines += "受阻后试探·[label]　[stats.attack_summary()]，确认磨甲 [stats.results["wear"] || 0] 次，脱距 [stats.results["range"] || 0] 次。"
	return lines

/datum/z121_ai_fight/proc/wear_trial_metrics()
	var/list/metrics = list()
	for(var/label in recap_wear_trials)
		var/datum/z121_intent_recap/stats = recap_wear_trials[label]
		metrics[label] = list("出手" = stats.attempts, "命中" = stats.results["hit"] || 0, "实伤" = stats.damaging_hits, "磨甲" = stats.results["wear"] || 0, "脱距" = stats.results["range"] || 0)
	return metrics
