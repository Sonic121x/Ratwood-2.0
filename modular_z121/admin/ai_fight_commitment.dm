// 交战资格与战术独立。安全对练在失能时停手，其余只对已确认的敌人持续交战。
/datum/z121_fight_foe
	var/observed_state
	var/disabled_since
	var/disabled_elapsed = 0
	var/death_recorded = FALSE
	var/stalled_hits = 0
	var/last_stalled_zone
	var/last_stalled_intent
	var/next_followup_at = 0
	var/avoid_contested_until = 0
	var/route_retry_at = 0

/datum/z121_fight_foe/proc/disabled(mob/living/other)
	// 清醒倒地、击倒、精疲力竭和暂时无法移动均沿用正常交锋逻辑。
	return !QDELETED(other) && !other.looks_dead() && !HAS_TRAIT(other, TRAIT_DEATHCOMA) && (!z121_fight_enemy_awake(other) || z121_fight_wound_paralysis(other))

/datum/z121_fight_foe/proc/reset_stall()
	stalled_hits = 0
	last_stalled_zone = null
	last_stalled_intent = null
	next_followup_at = 0
	avoid_contested_until = 0
	route_retry_at = 0

/datum/z121_fight_foe/proc/stop_disabled_clock()
	if(!isnull(disabled_since))
		disabled_elapsed += world.time - disabled_since
		disabled_since = null

/datum/z121_melee_attempt
	var/disabled_target = FALSE
	var/followup_checked = FALSE

/datum/z121_ai_fight
	var/continue_combat = FALSE
	var/cast_disabled_target = FALSE
	var/list/pursuit_metrics
	var/datum/z121_fight_foe/ready_opportunity

/datum/z121_ai_fight/proc/initialize_commitment()
	var/datum/z121_practice_round/combat_dummy/practice = duel
	continue_combat = !!npc_pilot || !!player?.z121_fight_watch || (istype(practice) && practice.lethal && !practice.countdown)
	pursuit_metrics = list("战斗策略" = style_name(), "失能后续战" = continue_combat)
	if(!continue_combat)
		return
	primary_foe.engaged = TRUE
	for(var/label in list("失能次数", "昏迷", "睡眠", "濒死", "重创失能", "恢复清醒", "确认死亡", "确认由AI击杀", "假死停手", "无进展命中", "连续无进展峰值", "重选招式", "降低频率", "转向清醒威胁", "重新处理失能目标", "有效进攻机会", "机会中实际出手", "因防守放弃"))
		pursuit_metrics[label] = 0

/datum/z121_ai_fight/proc/sustained_combat()
	return continue_combat

/datum/z121_ai_fight/proc/apparent_death(mob/living/other)
	return other.looks_dead() || HAS_TRAIT(other, TRAIT_DEATHCOMA)

// 搜索只检查会话。真正出手还要在 validate() 复核可见性和原生敌对关系。
/datum/z121_ai_fight/proc/can_engage_enemy()
	if(!continue_combat)
		return z121_fight_enemy_awake(enemy)
	if(QDELETED(enemy) || !primary_foe || primary_foe.retired || enemy.stat == DEAD || (player && !player.z121_fight_watch?.has_enemy(enemy)))
		return FALSE
	if(!own_condition && !player)
		return !apparent_death(enemy) && z121_fight_enemy_awake(enemy)
	// 正常交锋和搜索不重复扫描视野。仅当表象会导致停手时，才需确认是否确实看见。
	if(apparent_death(enemy))
		return !can_observe_enemy()
	return primary_foe.engaged || (z121_fight_enemy_awake(enemy) && !primary_foe.disabled(enemy))

// 只在已完成视野复核的交战决策或出手回执中调用。
/datum/z121_ai_fight/proc/targeting_disabled()
	return continue_combat && !is_searching() && primary_foe?.engaged && primary_foe.disabled(enemy)

/datum/z121_ai_fight/proc/followup_delayed()
	return targeting_disabled() && world.time < primary_foe.next_followup_at

/datum/z121_ai_fight/proc/observe_foe_state(datum/z121_fight_foe/entry, mob/living/other)
	if(!continue_combat || !entry.engaged || QDELETED(other))
		return
	if(other.stat == DEAD)
		foe_died(entry)
		return
	var/state
	if(apparent_death(other))
		state = "假死停手"
	else if(entry.disabled(other))
		if(other.InFullCritical())
			state = "濒死"
		else if(other.IsSleeping())
			state = "睡眠"
		else
			state = z121_fight_enemy_awake(other) ? "重创失能" : "昏迷"
	if(state && state != "假死停手")
		if(isnull(entry.disabled_since))
			entry.disabled_since = world.time
			if(!entry.observed_state)
				pursuit_metrics["失能次数"]++
	else
		entry.stop_disabled_clock()
	if(state == entry.observed_state)
		return
	var/changed_phase = !!entry.observed_state != !!state
	entry.observed_state = state
	if(!state || state == "假死停手")
		entry.reset_stall()
	if(entry == primary_foe)
		ready_opportunity = null
		if(changed_phase && pressed_intent && !releasing)
			cancel_press()
	var/event_name = state || "恢复清醒"
	pursuit_metrics[event_name]++
	dummy_record?.event("对手状态", "对手[entry.number] [event_name]")

/datum/z121_ai_fight/proc/foe_died(datum/z121_fight_foe/entry)
	if(!continue_combat || !entry?.engaged || entry.death_recorded)
		return
	entry.death_recorded = TRUE
	entry.stop_disabled_clock()
	pursuit_metrics["确认死亡"]++
	// 仅接受这次原生施伤调用栈中的实际伤害变化。最后攻击者、同拍死亡均不足以证明归属。
	var/credited = FALSE
	if(entry == primary_foe && !QDELETED(enemy) && enemy.stat == DEAD)
		var/datum/z121_melee_attempt/strike = length(recent_attack_intents) ? recent_attack_intents[length(recent_attack_intents)] : null
		if(strike?.applying_damage && strike.recorded_enemy?.resolve() == enemy && strike.damage_generation == enemy.z121_damage_generation)
			credited = strike.damage_amount(enemy) > strike.damage_before
		if(cast_impact && cast_impact.damage_generation + 1 == enemy.z121_damage_generation && started_special?.howner == fighter)
			credited = credited || cast_impact.damage_amount(enemy) > cast_impact.damage_before
	if(credited)
		pursuit_metrics["确认由AI击杀"]++
	dummy_record?.event("确认死亡", "对手[entry.number] [credited ? "本次攻击确认" : "归属未确认"]")

/datum/z121_ai_fight/proc/followup_switch(datum/z121_fight_foe/previous, datum/z121_fight_foe/current)
	if(!continue_combat)
		return
	ready_opportunity = null
	if(previous.observed_state && !previous.retired && !current.observed_state)
		pursuit_metrics["转向清醒威胁"]++
	if(current.observed_state && current.seen_now)
		pursuit_metrics["重新处理失能目标"]++

/datum/z121_ai_fight/proc/finish_pursuit_metrics(reason)
	if(!continue_combat || !pursuit_metrics || pursuit_metrics["结束分类"])
		return
	if(enemy?.stat == DEAD)
		foe_died(primary_foe)
	var/time_disabled = 0
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		entry.stop_disabled_clock()
		time_disabled += entry.disabled_elapsed
	pursuit_metrics["可见失能交战人秒"] = time_disabled / (1 SECONDS)
	var/result = "异常中止或离场"
	if(findtext(reason, "失去全部敌人视野"))
		result = "失联"
	else if(own_condition && !QDELETED(fighter) && own_condition.defeat_reason(fighter))
		result = "自身失能或死亡"
	else if(primary_foe?.observed_state == "假死停手" || findtext(reason, "死亡表象"))
		result = "假死结束"
	else if(primary_foe?.death_recorded && (!npc_pilot || reason == "已交战的敌人均已死亡。"))
		result = "确认死亡"
	pursuit_metrics["结束分类"] = result

// 预选不消耗机会。已选出、随时可提交的一组招式记一次，等待、重算和双持追加不重复记。
/datum/z121_ai_fight/proc/mark_ready_opportunity(list/plan)
	if(plan?["step"] || plan?["start_delay"] || plan?["feint"] || !secure_strike(plan))
		return
	if(!held_opportunity)
		eligible_opportunities++
		held_opportunity = TRUE
	if(!continue_combat || ready_opportunity)
		return
	ready_opportunity = primary_foe
	pursuit_metrics["有效进攻机会"]++

/datum/z121_ai_fight/proc/end_ready_opportunity(defended = FALSE)
	if(!ready_opportunity)
		return
	if(ready_opportunity == primary_foe)
		var/label = defended ? "因防守放弃" : "机会中实际出手"
		pursuit_metrics[label]++
	ready_opportunity = null

/datum/z121_ai_fight/proc/committed_attack(disabled_at_start)
	if(!continue_combat)
		return
	primary_foe.engaged = TRUE
	end_ready_opportunity()
	if(disabled_at_start && primary_foe.stalled_hits >= 6)
		primary_foe.next_followup_at = world.time + 2 SECONDS

// 原生护甲和身体损伤先后回执。到下一击或整个 ClickOn 结束才判定，不能把护甲检查本身算作无效命中。
/datum/z121_ai_fight/proc/finish_followup_hit(datum/z121_melee_attempt/attempt, cast = FALSE)
	if(!attempt?.disabled_target || attempt.followup_checked || (!cast && attempt.result != "hit"))
		return
	attempt.followup_checked = TRUE
	if(!primary_foe || primary_foe.retired || (attempt.recorded_enemy && attempt.recorded_enemy != primary_foe.body))
		return
	if(!isnull(attempt.damage_confirmed_at) || attempt.damaged_armor || attempt.broken_coverage)
		primary_foe.reset_stall()
		return
	if(!targeting_disabled() || !can_observe_enemy())
		return
	var/streak = ++primary_foe.stalled_hits
	primary_foe.last_stalled_zone = attempt.aimed_zone || attempt.zone
	primary_foe.last_stalled_intent = attempt.intent_type
	pursuit_metrics["无进展命中"]++
	pursuit_metrics["连续无进展峰值"] = max(pursuit_metrics["连续无进展峰值"], streak)
	if(streak == 3)
		pursuit_metrics["重选招式"]++
		dummy_record?.event("失能追击", "对手[primary_foe.number] 连续三次命中无进展，重选招式与瞄点")
	if(streak >= 6)
		primary_foe.next_followup_at = world.time + 2 SECONDS
		if(streak == 6)
			pursuit_metrics["降低频率"]++
			dummy_record?.event("失能追击", "对手[primary_foe.number] 连续六次命中无进展，延长尝试间隔")

/datum/z121_ai_fight/proc/record_disabled_outcome(kind)
	var/datum/z121_practice_round/combat_dummy/practice = duel
	if(istype(practice))
		practice.record_disabled_strike(kind)

// 失能只说明此刻无法交锋。不虚构剩余控制时间，原有预警、慢招、护位和攻击线检查照常执行。
/datum/z121_ai_fight/proc/followup_options(list/plans, immediate)
	var/list/options = list()
	for(var/list/plan as anything in plans)
		if(plan["gap"] || plan["start_delay"] || plan["uncertain"] || plan["score"] <= 0 || plan["utility"] || plan["feint"])
			continue
		if(immediate)
			var/datum/intent/second = plan["paired"]
			if(!secure_strike(plan) || plan["windup"] || plan["special"] || plan["offhand"] || plan["switch_hand"] || plan["shield_strike"] || (second && attack_windup(second)))
				continue
		var/datum/move = plan["intent"] || plan["special"]
		if(!move || (plan["special"] && (plan["armor_stops"] || istype(move, /datum/special_intent/polearm_backstep))))
			continue
		if(primary_foe.stalled_hits >= 3 && move.type == primary_foe.last_stalled_intent)
			plan["score"] *= plan["zone"] == primary_foe.last_stalled_zone ? 0.25 : 0.75
		options += list(plan)
	return options

/datum/z121_ai_fight/proc/try_contested_followup(distance, reserve, blocked)
	// 粗选只预估触及和护甲。没有合格的即时攻击时，下一拍须允许清醒敌人取代当前目标。
	if(pressed_intent)
		cancel_press()
	if(!blocked && hand_ready() && world.time >= special_recovery_until && !known_enemy_guard() && !fighter.pulledby && !fighter.pulling)
		var/list/plans = rank_attack_intents(fighter.possible_a_intents, fighter.get_active_held_item(), distance, FALSE, 0, reserve, FALSE, turn_ratings(), require_contact = TRUE)
		var/list/now = followup_options(plans, TRUE)
		var/list/plan = best_attack_plan(now)
		if(plan && apply_attack_intent(plan) && validate() && targeting_disabled() && !evading && !warned_turfs[fighter.loc] && hand_ready() && fighter.CanReach(enemy, fighter.get_active_held_item()) && can_afford_attack(plan["mode"]))
			remember_attack_choice(plan, now)
			mark_ready_opportunity(plan)
			attack(plan["zone"], plan["mode"], plan["strong_reply"], plan)
			if(QDELETED(src) || !hand_ready())
				return
	if(!QDELETED(src) && primary_foe)
		// 粗选没发现的护位、误伤或选区偏移会让精算失败。先与清醒者交锋，独处时无需等候。
		primary_foe.avoid_contested_until = world.time + 2 SECONDS
		schedule_extra_turn(urgent = TRUE)
