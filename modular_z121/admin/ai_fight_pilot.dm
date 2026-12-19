// 只有由管理员本人交出操作的身体可以查阅当前纯 NPC 的战斗状态。
// 敌人名单、可见性及主动攻击权限仍由原会话管理。
/datum/z121_ai_fight
	var/profile_in_use = FALSE
	var/profile_turn_allowed
	var/profile_strike_reason
	var/list/pilot_choices
	var/pilot_critical_hits = 0
	var/pilot_high_risk = FALSE
	var/pilot_risks = 0
	var/pilot_risk_balance
	var/list/pilot_exhaustions
	var/list/pilot_fatigue

/datum/z121_ai_fight/proc/is_admin_pilot()
	return player && !duel && !npc_pilot && player.z121_fight == src && player.mob == fighter && fighter?.client == player

/mob/living/proc/z121_has_player_history()
	if(world_cleanup_had_player || client || key || mind?.key || lastKnownIP)
		return TRUE
	var/mob/living/carbon/body = src
	return istype(body) && body.last_mind?.key

/mob/living/proc/z121_independent_opponent()
	if(z121_has_player_history() || rts_order || rts_strikes_in_progress || control_object || remote_control)
		return FALSE
	for(var/mob/living/rider in buckled_mobs)
		if(rider.client)
			return FALSE
	return TRUE

// 系统创建的 mind 不等同于玩家接管。变形外壳还要核对内层的原身体。
/datum/z121_ai_fight/proc/profile_eligible(live = FALSE, visible = FALSE)
	if(!is_admin_pilot() || changing_focus || is_searching() || !pilot_can_act() || QDELETED(enemy) || !primary_foe || primary_foe.retired)
		return FALSE
	if(primary_foe.body?.resolve() != enemy || !player.z121_fight_watch?.has_enemy(enemy))
		return FALSE
	if(!visible && !can_observe_enemy(!live && turn_cache_valid() ? turn_view() : null))
		return FALSE
	return pilot_opponent_uncontrolled()

/datum/z121_ai_fight/proc/pilot_opponent_uncontrolled()
	if(QDELETED(enemy) || !enemy.z121_independent_opponent())
		return FALSE
	var/mob/living/original = enemy.get_real_body()
	return !original || original == enemy || (!QDELETED(original) && original.z121_independent_opponent())

/datum/z121_ai_fight/proc/can_profile_npc()
	if(!player || duel || npc_pilot)
		return FALSE
	var/cached = turn_cache_valid()
	if(cached && !isnull(profile_turn_allowed))
		// 乘骑或变形内层身体变更未必会向外层发登录信号。
		if(profile_turn_allowed && (!in_fight_cone(enemy) || !pilot_opponent_uncontrolled()))
			profile_control_changed(enemy)
			return FALSE
		return profile_turn_allowed
	var/allowed = profile_eligible()
	if(cached)
		profile_turn_allowed = allowed
	if(allowed)
		profile_in_use = TRUE
	return allowed

// 只用于可观察的近战能力，不把 NPC 视为按住了玩家的攻击按键。
/datum/z121_ai_fight/proc/can_read_melee_cues()
	return enemy_has_controls() || (ishuman(enemy) && can_profile_npc())

/datum/z121_ai_fight/proc/clear_pilot_focus()
	if(!player)
		return
	profile_in_use = FALSE
	profile_strike_reason = null
	clear_turn_cache()
	reset_rest_escape()

/datum/z121_ai_fight/proc/profile_control_changed(mob/living/source)
	SIGNAL_HANDLER
	if(source != enemy || !profile_in_use || finishing)
		return
	// 使正在让出执行权的选招、补步和换装协程失效。已提交的挥击继续原生结算。
	clear_pilot_focus()
	control_revision++
	cancel_weapon_switch()
	interrupt_counter_setup("目标控制权变化")
	reset_bind_evidence()
	reset_attack_rhythm()
	if(pressed_intent && !releasing)
		cancel_press(restore_posture = FALSE)

/datum/z121_ai_fight/proc/profile_still_allowed(visible = FALSE)
	if(!profile_in_use || profile_eligible(live = TRUE, visible = visible))
		return TRUE
	profile_control_changed(enemy)
	return FALSE

// 优先用实付样本估计下一次防守。过热和减耗只作用于新估价，不能再次乘到实付上。
/datum/z121_ai_fight/proc/pilot_payment(cost)
	if(cost <= 0 || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return 0
	if(fighter.z121_victory_glow_active())
		cost *= 0.9
	if(HAS_TRAIT(fighter, TRAIT_FORTITUDE))
		cost *= 0.7
	if(cost >= 1 && fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		cost = round(cost * 1.5, 1)
	return cost

// 比较下一次可用的原生防守，不预支交缠、激涌等尚未发生的返还。
/datum/z121_ai_fight/proc/pilot_defense_cost(datum/intent/incoming, dodge)
	var/obj/item/weapon = incoming?.masteritem
	var/pure = (!weapon || weapon.loc == enemy) && can_profile_npc()
	if(dodge)
		// 只有真正无心智的攻击者适用这一分支。系统 mind 的 NPC 仍按正常消耗估算。
		if(pure && !enemy.mind)
			return pilot_payment(5)
		var/drain = HAS_TRAIT(fighter, TRAIT_GUIDANCE) ? 3 : 8
		var/obj/item/held = fighter.get_active_held_item()
		if(pure && weapon && held)
			drain += 2 * (enemy.get_skill_level(weapon.associated_skill) - fighter.get_skill_level(held.associated_skill))
			if(istype(enemy.rmb_intent, /datum/rmb_intent/swift) && weapon.wbalance != WBALANCE_HEAVY && fighter.dodgetime <= CLICK_CD_FAST)
				drain += abs(round((CLICK_CD_HEAVY - fighter.dodgetime) / 2))
			return pilot_payment(max(5, drain))
		return max(recent_defense_cost(), pilot_payment(max(5, drain)))
	var/cost = BASE_PARRY_STAMINA_DRAIN
	if(!fighter.check_armor_skill())
		cost += 5
	if(pure && incoming?.masteritem?.wbalance == WBALANCE_HEAVY && !fighter.has_status_effect(/datum/status_effect/buff/weapon_binded))
		cost += WBALANCE_HEAVY * max(0, enemy.STASTR - fighter.STASTR) * STAM_DRAIN_PER_STR_DIFF_HEAVY_BAL
	return pilot_payment(max(5, cost))

/datum/z121_ai_fight/proc/pilot_avoid_depletion()
	if(!is_admin_pilot() || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	return fighter.max_stamina - fighter.stamina <= max(defense_reserve(0), 2 * recent_defense_cost()) || length(rest_escape_path)

/datum/z121_ai_fight/proc/pilot_defense_choice(datum/intent/incoming, desired, can_parry)
	var/balance = fighter.max_stamina - fighter.stamina
	var/parry_cost = pilot_defense_cost(incoming, FALSE)
	var/dodge_cost = pilot_defense_cost(incoming, TRUE)
	// 原生只有两种防守姿态。都付不起时先抢步行出口，不能通过撤掉战斗模式免除支付。
	if(can_parry && balance > parry_cost && (balance <= dodge_cost || (desired == INTENT_DODGE && parry_cost < dodge_cost)))
		return INTENT_PARRY
	if(balance > dodge_cost && (balance <= parry_cost || !can_parry || (dodge_cost < parry_cost && !bind_window_zone)) && can_dodge_incoming(incoming))
		return INTENT_DODGE
	return desired

// 专用评分只活在当前回合。报告只保留决策依据，不导出目标状态或控制历史。
/datum/z121_ai_fight/proc/pilot_choice_reason(list/plan)
	if(!plan || !can_profile_npc())
		return "常规判断"
	return "纯NPC·[npc_plan_reason(plan) || "其他可行攻击"]"

/datum/z121_ai_fight/proc/record_pilot_choice(reason)
	pilot_choices[reason]++

// bodypart_attacked_by 的动态伤口是普通伤势，抵抗重创返回 TRUE。只接收该次命中新增的重创伤口。
/datum/z121_melee_attempt
	var/pilot_critical = FALSE

/datum/z121_ai_fight/proc/confirm_pilot_critical(mob/living/victim, obj/item/weapon, zone)
	if(!pilot_choices || !releasing || swing_interrupted || victim != enemy || usr != fighter || !length(recent_attack_intents))
		return
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	if(attempt.pilot_critical || attempt.result != "hit" || attempt.recorded_enemy?.resolve() != victim || attempt.weapon_ref?.resolve() != weapon || attempt.zone != zone || attempt.intent_type != fighter.used_intent?.type)
		return
	attempt.pilot_critical = TRUE
	pilot_critical_hits++
	if(attempt.dummy_strike)
		attempt.dummy_strike["确认重创伤口"] = "是"

/datum/z121_ai_fight/proc/start_pilot_fatigue(previous, payment)
	LAZYINITLIST(pilot_exhaustions)
	pilot_fatigue = list("耗尽" = z121_dummy_record_seconds(world.time - recap_clock_start), "支付前余额" = round(fighter.max_stamina - previous, 0.1), "最后扣费" = payment || "来源未确认")
	pilot_exhaustions += list(pilot_fatigue)
	if(length(pilot_exhaustions) > 5)
		pilot_exhaustions.Cut(1, 2)
	dummy_record?.event("代打力竭", "[pilot_fatigue["最后扣费"]]，支付前剩余 [pilot_fatigue["支付前余额"]] 点")

// 时间均相对于本场开战。定身可能延后出现，不把空耐后的第一步误报为定身解除。
/datum/z121_ai_fight/proc/mark_pilot_fatigue(stage)
	if(pilot_fatigue && isnull(pilot_fatigue[stage]))
		pilot_fatigue[stage] = z121_dummy_record_seconds(world.time - recap_clock_start)

/datum/z121_ai_fight/proc/pilot_fatigue_step()
	if(isnull(pilot_fatigue["观察到定身"]))
		mark_pilot_fatigue("未见定身时移动")
		return
	mark_pilot_fatigue("恢复移动资格")
	mark_pilot_fatigue("首次可走")
	mark_pilot_fatigue("实际移动")

/datum/z121_ai_fight/proc/sample_pilot_risk()
	var/balance = max(0, fighter.max_stamina - fighter.stamina)
	var/risk = !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && balance <= 2 * recent_defense_cost()
	if(risk && !pilot_high_risk)
		pilot_risks++
		pilot_risk_balance = round(balance, 0.1)
		dummy_record?.event("防守余量告急", "剩余 [pilot_risk_balance] 点")
	pilot_high_risk = risk
	if(!pilot_fatigue)
		return
	if(!isnull(pilot_fatigue["首次回耐"]) && (!isnull(pilot_fatigue["实际移动"]) || (!recovering_stamina && balance > fighter.max_stamina * 0.5)))
		pilot_fatigue = null
		return
	if(!(fighter.mobility_flags & MOBILITY_MOVE))
		if(fighter.has_status_effect(STATUS_EFFECT_IMMOBILIZED))
			mark_pilot_fatigue("观察到定身")
		return
	if(!isnull(pilot_fatigue["观察到定身"]))
		mark_pilot_fatigue("恢复移动资格")
		if(world.time >= movement_ready_at() && !moving && !fighter.doing && !fighter.pulledby && can_walk_for_combat())
			mark_pilot_fatigue("首次可走")

/datum/z121_ai_fight/proc/pilot_metrics()
	return list(
		"战术依据" = pilot_choices.Copy(), "连续避击" = rest_escape_metrics(),
		"普攻确认重创伤口" = pilot_critical_hits,
		"余量告急" = pilot_risks, "最近告急时余额" = isnull(pilot_risk_balance) ? "无" : pilot_risk_balance,
		"最近力竭（开战后秒数）" = pilot_exhaustions || list(),
	)

/datum/z121_ai_fight/proc/pilot_recap_lines()
	var/list/incoming = incoming_round_metrics()
	var/list/lines = list(
		"代打选招　[pace_detail_text(pilot_choices) || "无"]。普攻确认重创伤口 [pilot_critical_hits] 次。",
		"来招　进入防御 [incoming["进入防御"]]，定身未判定 [incoming["定身未判定"]]，防御受限 [incoming["防御受限"]]，护甲吸收 [incoming["护甲吸收"]]，确认实伤 [incoming["确认实伤"]]，结果未知 [incoming["结果未知"]] 轮。",
		"防守余量告急 [pilot_risks] 次。连续避击　[pace_detail_text(rest_escape_totals) || "无"]。"
	)
	for(var/list/entry as anything in pilot_exhaustions)
		var/list/stages = list()
		for(var/key in entry)
			stages += "[key] [entry[key]]"
		lines += "力竭（开战后秒数）　[jointext(stages, "，")]。"
	return lines
