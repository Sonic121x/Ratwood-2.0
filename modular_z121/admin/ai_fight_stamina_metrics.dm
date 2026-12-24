// 原生 stamina 是已耗量。按变化之间经过的时间取平均，避免高频交手时的密集采样拉偏结果。
/datum/z121_ai_fight
	var/stamina_sample_at
	var/stamina_available
	var/stamina_percent
	var/stamina_minimum
	var/stamina_percent_minimum
	var/stamina_integral = 0
	var/stamina_percent_integral = 0
	var/stamina_low_time = 0
	var/stamina_natural = 0
	var/stamina_pool
	var/list/stamina_costs = list("普攻" = 0, "战技" = 0, "盾护维持" = 0, "招架" = 0, "闪避" = 0, "短跑" = 0, "破架" = 0, "其他" = 0)

/datum/z121_ai_fight/proc/start_stamina_sample()
	if(!isnull(stamina_sample_at))
		var/elapsed = world.time - stamina_sample_at
		stamina_integral += stamina_available * elapsed
		stamina_percent_integral += stamina_percent * elapsed
		if(stamina_percent < 50)
			stamina_low_time += elapsed
	stamina_sample_at = world.time
	if(!QDELETED(fighter))
		stamina_available = max(0, fighter.max_stamina - fighter.stamina)
		stamina_percent = fighter.max_stamina > 0 ? 100 * stamina_available / fighter.max_stamina : 0
		if(isnull(stamina_minimum) || stamina_available < stamina_minimum)
			stamina_minimum = stamina_available
		if(isnull(stamina_percent_minimum) || stamina_percent < stamina_percent_minimum)
			stamina_percent_minimum = stamina_percent

// 在原生结算入口标记下一笔扣费。消耗只在 stamina_add 回执记一次，且按实际扣除量记账。
/datum/z121_ai_fight/proc/mark_stamina(category)
	. = stamina_pool
	stamina_pool = category

/mob/living/carbon/human/do_unarmed_parry(parrydrain, mob/living/attacker)
	var/datum/z121_ai_fight/observer = z121_combat_ai
	var/balance_before = max_stamina - stamina
	var/fatigue_before = last_fatigued
	var/previous_pool = observer?.mark_stamina("招架")
	. = ..()
	observer?.mark_stamina(previous_pool)
	if(observer && z121_combat_ai == observer)
		// 与持械招架一样只补记实际延后的等待，实付金额由 stamina_add 回执统计。
		observer.paid_parry(balance_before, fatigue_before)
		if(.)
			observer.confirm_incoming_round(attacker, "招架")

/datum/z121_ai_fight/proc/record_stamina_change(previous, added)
	if(QDELETED(fighter))
		return
	start_stamina_sample()
	if(added <= 0)
		return
	var/category = mark_stamina(null)
	var/spent = fighter.stamina - previous
	if(spent <= 0)
		return
	if(special_wait || special_wait_reselect)
		cancel_special_wait("额外耗耐")
	// 只有明确进入对应支付入口才给力竭归因。下面按金额匹配的分类仍只用于消耗汇总。
	. = category
	// 胜利荣光在进入 carbon/stamina_add 之前应用。这里只还原用途，不反推实际支付量。
	if(!category)
		var/factor = fighter.z121_victory_glow_active() ? 0.9 : 1
		// 支付最后一格跑步费用时，原生可能已经因力竭切回步行。
		if(moving && added == 2 * factor && (fighter.m_intent == MOVE_INTENT_RUN || !stamina_available || fighter.energy <= 0))
			category = "短跑"
		else if(prepared_guard && added == 0.2 * factor)
			category = "盾护维持"
		else if(added == fighter.max_stamina * BAD_GUARD_FATIGUE_DRAIN / 100 * factor && fighter.has_status_effect(/datum/status_effect/buff/clash))
			category = "破架"
		else if(pressed_intent && added == pressed_intent.chargedrain * factor)
			category = "普攻"
		else if(fighter.dualwield_processing && !fighter.dualwield_twoswing && added == 3 * factor)
			category = "普攻"
		else if((releasing || fighter.dualwield_processing) && fighter.used_intent)
			// 挥击途中可能另有外部耗耐效果，匹配本次实际意图的松键或失准扣费。
			var/datum/intent/intent = fighter.used_intent
			var/cost = intent.releasedrain
			if(intent.masteritem)
				cost += fighter.get_swifstrong_stam_penalty()
			else if(istype(fighter.rmb_intent, /datum/rmb_intent/strong) || istype(fighter.rmb_intent, /datum/rmb_intent/swift))
				cost = ceil(cost * 6)
			if(added == cost * factor || added == intent.misscost * factor)
				category = "普攻"
	stamina_costs[category || "其他"] += spent

// update_stamina 也会直接清零小于一点的尾数。只在这个入口计自然恢复，排除交缠及状态返还。
/mob/living/carbon/human/update_stamina()
	var/datum/z121_ai_fight/observer = z121_combat_ai
	if(!observer)
		return ..()
	var/previous = stamina
	var/previous_fatigue = last_fatigued
	. = ..()
	if(QDELETED(observer) || observer != z121_combat_ai)
		return
	observer.start_stamina_sample()
	var/restored = min(previous, max_stamina) - stamina
	if(restored > 0)
		observer.stamina_natural += restored
		if(observer.special_wait)
			observer.special_wait_gain(previous_fatigue, restored)
		observer.mark_pilot_fatigue("首次回耐")
		observer.note_protected_gain(previous_fatigue)

/datum/z121_ai_fight/proc/stamina_metrics()
	start_stamina_sample()
	var/elapsed = world.time - recap_clock_start
	var/list/costs = stamina_costs.Copy()
	for(var/category in costs)
		costs[category] = round(costs[category], 0.1)
	return list(
		"最低剩余耐力" = round(stamina_minimum, 0.1), "平均剩余耐力" = round(elapsed ? stamina_integral / elapsed : stamina_available, 0.1),
		"最低剩余（%）" = round(stamina_percent_minimum, 0.1), "平均剩余（%）" = round(elapsed ? stamina_percent_integral / elapsed : stamina_percent, 0.1),
		"低于半耐秒数" = z121_dummy_record_seconds(stamina_low_time), "力竭次数" = first_exhaustions, "重复力竭" = repeated_exhaustions,
		"实际消耗" = costs,
		"实际恢复" = list("自然恢复" = round(stamina_natural, 0.1), "交缠" = round(bind_stamina, 0.1), "架反" = round(rest_guard_restored, 0.1), "盾护" = round(rest_shield_restored, 0.1)),
	)

/datum/z121_ai_fight/proc/stamina_recap_lines(subject = "")
	var/list/stats = stamina_metrics()
	var/list/lines = list("[subject]剩余耐力　最低 [stats["最低剩余耐力"]] 点（[stats["最低剩余（%）"]]%），平均 [stats["平均剩余耐力"]] 点（[stats["平均剩余（%）"]]%），低于一半共 [stats["低于半耐秒数"]] 秒。")
	var/costs = pace_detail_text(stats["实际消耗"])
	if(costs)
		lines += "[subject]耐力消耗（点）　[costs]。"
	var/gains = pace_detail_text(stats["实际恢复"])
	if(gains)
		lines += "[subject]耐力恢复（点）　[gains]。"
	return lines
