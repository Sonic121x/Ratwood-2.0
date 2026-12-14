// 新候选只在完整 AI 的普通进攻轮次中标记。反击、佯攻后招和回气仍按原来的即时磨甲规则。
/datum/z121_ai_fight
	var/planned_wear_trial = FALSE
	var/datum/z121_melee_attempt/last_wear_trial
	var/list/recap_wear_trials = list()

/datum/z121_melee_attempt
	var/wear_trial = FALSE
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
			var/covered = delay <= 0.8 SECONDS && !protected_swing(intent) && slow_swing_weight(intent) >= 1 && late_guard_weight(intent, delay) >= 1 && strike_coverage(intent, delay, position = fighter.loc) == 1
			if(covered && istype(intent, /datum/intent/mace/smash) && fighter.STASTR >= 10 && short_reach_pressure())
				covered = shield_push_useful(fighter.loc, intent)
			safe[intent] = covered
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
	var/obj/item/weapon = fighter.get_active_held_item()
	for(var/list/plan as anything in plans)
		if(plan["gap"] || plan["uncertain"] || plan["score"] <= 0)
			continue
		if(counter_strike_reliable(plan))
			return
		if(!plan["armor_stops"] || plan["control_followup"] || plan["hobble_value"])
			continue
		if(plan["quick_wear"])
			peak = max(peak, plan["score"])
		var/datum/intent/intent = plan["intent"]
		if(!weapon || !intent || intent.masteritem != weapon || plan["first_wear"] <= 0 || plan["paired"] || plan["start_delay"] || plan["rhythm_risk"])
			continue
		// 猛砸的半秒为按键蓄力。仅在站桩评估确认有收益时，允许这种短蓄力和短挥击一起比较。
		var/delay = plan["windup"]
		if(!plan["stationary_heavy"])
			if(isnull(coverage[intent]))
				coverage[intent] = (!delay || (!protected_swing(intent) && !intent.get_chargetime() && late_guard_weight(intent, delay) >= 1)) && strike_coverage(intent, delay, position = fighter.loc) == 1
			if(!coverage[intent])
				continue
		candidates += list(plan)
		peak = max(peak, plan["score"])
	for(var/list/plan as anything in candidates)
		plan["short_wear"] = TRUE
		plan["wear_peak"] = peak

// 不能把另一把武器的失败、或上一次试探之前的招架重复当成换招证据。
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
		if(attempt.intent_type != intent.type || attempt.weapon_ref != weapon)
			continue
		if(attempt.result == "parry")
			parries++
		else if(!isnull(attempt.absorbed_at) && !attempt.damaged_armor)
			ineffective++
		if((i == count - 1 && parries + ineffective == 2) || parries >= 3)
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
	if(!best?["short_wear"] || !repeated_wear_block(best["intent"]))
		return best
	var/list/pressure = list()
	var/list/alternatives = list()
	var/datum/intent/primary = best["intent"]
	for(var/list/plan as anything in plans)
		if(plan["score"] < best["wear_peak"] * 0.9 || plan["rhythm_risk"] || plan["uncertain"])
			continue
		if(plan["feint"] || plan["control_followup"])
			pressure += list(plan)
			continue
		var/datum/intent/alternative = plan["intent"]
		if(plan["short_wear"] && alternative.item_d_type != primary.item_d_type)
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

/datum/z121_ai_fight/proc/record_wear_trial(datum/z121_melee_attempt/attempt, datum/intent/intent)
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
