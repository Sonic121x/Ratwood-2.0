// 每条独立证据最多增加 0.35。学习只在多次观察仍能互相印证时影响正常选招。
#define Z121_LEARNING_THRESHOLD 0.4

/datum/z121_ai_fight/proc/adapt_offense(list/current, list/plans, reserve)
	if(!current || current["feint"] || current["try_sidestep"] || current["gap"] || current["control_followup"] || current["utility"] || TICK_CHECK)
		return current
	if(confirmed_parry_break() || enemy_attack_pending() || known_enemy_guard() || !primary_foe?.learning)
		return current
	var/list/history = learned_tendencies()
	if(!history)
		return current
	var/front = ishuman(enemy) && (enemy.mobility_flags & MOBILITY_STAND) && fighter.loc.InCone(enemy, enemy.dir)
	var/parry = front && history["parry"] >= Z121_LEARNING_THRESHOLD
	var/dodge = history["dodge"] >= Z121_LEARNING_THRESHOLD && (enemy.mobility_flags & MOBILITY_MOVE)
	var/fast = history["pace"] >= Z121_LEARNING_THRESHOLD
	var/recent_parry = parry && frequent_defense_intent("parry")
	var/recent_dodge = dodge && frequent_defense_intent("dodge")
	var/list/adjusted
	var/list/rated_current = current
	var/has_feint = FALSE
	for(var/i in 1 to length(plans))
		var/list/plan = plans[i]
		if(plan["feint"])
			has_feint = TRUE
		if(plan["score"] <= 0 || plan["gap"] || plan["utility"] || plan["uncertain"] || plan["rhythm_risk"])
			continue
		var/datum/intent/intent = plan["intent"]
		var/datum/special_intent/art = plan["special"]
		var/weight = 1
		var/reason
		var/guarded = parry && intent?.parriable_intent && !art && !plan["break_parry"]
		// 近期已经按连续被挡或闪避折价时，不重复扣除同一类风险。
		if(guarded && !recent_parry && !plan["parry_risk"])
			weight = 1 - 0.35 * history["parry"]
			reason = "正面多次被招架"
		else if(parry && !recent_parry && (plan["feint"] || (plan["break_parry"] && valuable_art(plan))))
			weight += 0.2 * history["parry"]
			reason = "尝试破防"
		if(dodge && !recent_dodge && intent?.dodgeable_intent && !art)
			var/dodge_weight = 1 - history["dodge"] * (plan["windup"] ? 0.35 : 0.12)
			if(dodge_weight < weight)
				weight = dodge_weight
				reason = "对手常闪避"
		if(fast && plan["windup"] && !plan["feint"] && weight > 1 - 0.25 * history["pace"])
			weight = 1 - 0.25 * history["pace"]
			reason = "对手出招快"
		if(intent || art)
			var/result = art ? learned_effect(art.type, null, plan["weapon"]) : learned_effect(intent.type, plan["mode"], intent.masteritem)
			// 短期已经大幅降权的攻击只用小幅差值区分具体姿态，换到背后后不沿用正面受阻的估值。
			var/repeat_weight = 1 + ((plan["parry_risk"] || recent_parry || recent_dodge) ? 0.1 : 0.38) * result
			if(result <= -Z121_LEARNING_THRESHOLD && repeat_weight < weight && !(intent?.parriable_intent && ishuman(enemy) && !front))
				weight = repeat_weight
				reason = "同招反复受阻"
			else if(result >= Z121_LEARNING_THRESHOLD && weight == 1 && !plan["armor_stops"] && !plan["parry_risk"])
				weight += 0.2 * result
				reason = "同招曾有效"
		if(weight == 1)
			continue
		if(!adjusted)
			adjusted = plans.Copy()
		var/list/rated = plan.Copy()
		rated["score"] *= weight
		rated["adaptation"] = reason
		if(guarded && !plan["parry_risk"])
			rated["parry_risk"] = TRUE
			rated["learned_guard"] = TRUE
		adjusted[i] = rated
		if(current == plan)
			rated_current = rated
	if(!adjusted)
		return current
	// 原先把普通正面进攻判为可靠时可能没比较佯攻。仍须有可兑现的后招。
	if(rated_current["learned_guard"] && !has_feint && fighter.Adjacent(enemy) && (feint_rejection == "优先可靠实伤" || feint_rejection == "优先直接出手"))
		var/list/feint = feint_plan(rated_current, reserve, learned_guard = TRUE)
		if(feint && feint["quick_reply"] && !feint["wear_reply"])
			feint["adaptation"] = "尝试破防"
			adjusted += list(feint)
	var/list/next = choose_safe_attack(adjusted, preview = TRUE)
	if(!next || next["try_sidestep"] || next["gap"] || next["uncertain"] || next["rhythm_risk"])
		return current
	// 同步本拍的备选分数，不改变原来缓存中的候选内容。
	plans.Cut()
	plans += adjusted
	if(next["intent"] == current["intent"] && next["mode"] == current["mode"] && next["special"] == current["special"] && next["paired"] == current["paired"] && next["feint"] == current["feint"] && next["zone"] == current["zone"] && next["target"] == current["target"])
		return next
	// 候选可能来自同拍缓存，不把改招标志留给后续预览和反击。
	next = next.Copy()
	next["learned_reason"] = next["adaptation"] || rated_current["adaptation"] || "比较本场招式效果"
	return next

#undef Z121_LEARNING_THRESHOLD
