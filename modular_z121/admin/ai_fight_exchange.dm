// 一次主动拉距从实际落地开始。命中回执可以晚于移动，不能拿上一轮的回执解除下一轮限制。
/datum/z121_melee_attempt
	var/exchange_id

/datum/z121_ai_fight
	var/retreated_at
	var/retreat_id = 0
	var/retreat_own_reach
	var/retreat_enemy_reach
	var/disengaged_at
	var/pursued = FALSE
	var/rejoined = FALSE
	var/blocked_retreat = FALSE
	var/rest_step_used = FALSE
	var/rest_challenged = FALSE
	var/rest_reply_used = FALSE
	var/rest_reply_active = FALSE
	var/cast_exchange_id
	var/recap_caught = 0
	var/recap_engagements = 0
	var/recap_engage_delay = 0
	var/recap_held_ground = 0
	var/recap_retreat_streak = 0
	var/retreat_streak = 0
	var/list/retreat_reasons = list()
	var/list/engagement_results = list()
	var/datum/z121_intent_recap/rejoined_strikes = new
	var/datum/z121_intent_recap/rest_replies = new

// 以双手可用意图的最大触及范围判断武器变化。自动换手、选了短招或进入冷却不刷新退步。
/datum/z121_ai_fight/proc/exchange_reach(check_lane = FALSE)
	var/reach = check_lane ? 0 : 1
	for(var/hand in 1 to 2)
		var/obj/item/item = fighter.get_item_for_held_index(hand)
		var/other = hand != fighter.active_hand_index
		if(other && (!item || (item.item_flags & ABSTRACT)))
			continue
		var/list/intents = other ? fighter.possible_offhand_intents : fighter.possible_a_intents
		for(var/datum/intent/intent as anything in intents)
			if(intent.reach <= reach || !usable_attack_intent(intent, item, other, check_cleave = FALSE))
				continue
			if(!check_lane || attack_lane_clear(fighter.loc, enemy.loc, intent))
				reach = intent.reach
	return reach

/datum/z121_ai_fight/proc/mutual_exchange()
	if(isnull(retreated_at) || is_searching() || !can_observe_enemy())
		return FALSE
	var/distance = get_dist(fighter, enemy)
	if(!distance || distance > min(retreat_own_reach, retreat_enemy_reach))
		return FALSE
	if(distance == 1)
		return fighter.loc.Adjacent(enemy.loc, enemy, fighter) && enemy.loc.Adjacent(fighter.loc, fighter, enemy)
	return read_enemy_reach(require_lane = TRUE) >= distance && exchange_reach(TRUE) >= distance

/datum/z121_ai_fight/proc/clear_retreat(reason)
	if(!isnull(retreated_at) && reason)
		dummy_record?.event("结束拉距", reason)
	retreated_at = null
	disengaged_at = null
	pursued = FALSE
	rejoined = FALSE
	blocked_retreat = FALSE
	retreat_streak = 0

/datum/z121_ai_fight/proc/observe_spacing_step(before, after)
	if(recovering_stamina && !dummy_level && after < before && after <= min(pressure_reach(), max(1, visible_enemy_reach())))
		rest_challenged = TRUE
	if(isnull(retreated_at))
		return
	if(after <= max(retreat_enemy_reach, retreat_own_reach))
		disengaged_at = null
	else if(after > before && isnull(disengaged_at))
		disengaged_at = world.time
	if(after < before && !pursued && mutual_exchange())
		pursued = TRUE
		recap_caught++
		dummy_record?.event("被追上", "对方主动进入交锋距离")
		note_rejoined()

/datum/z121_ai_fight/proc/sample_exchange(distance, their_reach)
	if(isnull(retreated_at))
		return
	if((their_reach && their_reach != retreat_enemy_reach) || exchange_reach() != retreat_own_reach)
		clear_retreat("武器射程改变")
		return
	if(distance <= max(retreat_enemy_reach, retreat_own_reach))
		disengaged_at = null
	else if(!isnull(disengaged_at) && world.time >= disengaged_at + 1 SECONDS)
		clear_retreat("对方主动脱离交锋")
		return
	if(!rejoined && mutual_exchange())
		note_rejoined()

/datum/z121_ai_fight/proc/note_rejoined()
	if(rejoined || isnull(retreated_at))
		return
	rejoined = TRUE
	recap_engagements++
	recap_engage_delay += world.time - retreated_at
	dummy_record?.event("重新接战", "进入双方攻击范围，等待实际交锋")

/datum/z121_ai_fight/proc/finish_exchange(reason, sequence, before_dodge = FALSE)
	if(isnull(retreated_at) || (!isnull(sequence) && sequence != retreat_id) || (!before_dodge && !mutual_exchange()))
		return
	note_rejoined()
	engagement_results[reason]++
	clear_retreat(reason)

/datum/z121_ai_fight/proc/retreat_ready()
	return isnull(retreated_at) && !(recovering_stamina && rest_step_used)

// 只在被追上后还击一次。完整防御预算与余量不因正处于反击窗口而打折。
/datum/z121_ai_fight/proc/try_rest_reply(distance, reserve)
	if(dummy_level || rest_reply_used || !(rest_challenged || pursued) || !recovering_stamina || !hand_ready())
		return FALSE
	if(fighter.doing || fighter.pulledby || fighter.restrained() || evading || warned_turfs[fighter.loc] || !usable_melee_index(fighter.active_hand_index))
		return FALSE
	var/budget = max(reserve, defense_reserve(0)) + fighter.max_stamina * 0.05
	if(!can_spend_stamina(0, budget) || distance > pressure_reach() || enemy_attack_pending() || known_enemy_guard() || recovering_from_clash())
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/list/options = list()
	for(var/list/plan as anything in rank_attack_intents(fighter.possible_a_intents, weapon, distance, FALSE, 0, budget, FALSE, turn_ratings(), require_contact = TRUE))
		var/datum/intent/paired = plan["paired"]
		if(plan["windup"] || (paired && attack_windup(paired)) || ispath(plan["mode"], /datum/rmb_intent/strong))
			continue
		if(!plan["gap"] && !plan["uncertain"] && plan["score"] > 0 && (!plan["armor_stops"] || plan["quick_wear"]))
			options += list(plan)
	var/list/reply = ranked_reaction_choice(options)
	if(!reply || !apply_attack_intent(reply) || !validate() || evading || warned_turfs[fighter.loc])
		return FALSE
	if(!hand_ready() || enemy_attack_pending() || enemy_hand_may_answer() || !fighter.CanReach(enemy, weapon) || !can_spend_stamina(next_attack_cost(fighter.a_intent, weapon, mode = reply["mode"]), budget))
		return FALSE
	rest_reply_active = TRUE
	attack(reply["zone"], reply["mode"], FALSE, reply)
	rest_reply_active = FALSE
	return TRUE

/datum/z121_ai_fight/proc/can_open_distance(turf/origin, turf/step)
	return dummy_level || retreat_ready() || get_dist(step, enemy) <= get_dist(origin, enemy)

// 同一次拉距后，即使连续多拍都能选到退路，也只记一次被拦下的退步。
/datum/z121_ai_fight/proc/hold_retreat()
	if(blocked_retreat)
		return
	blocked_retreat = TRUE
	recap_held_ground++
	dummy_record?.event("保持距离", recovering_stamina ? "回气中不连续后退" : "等待双方实际交锋")

/datum/z121_ai_fight/proc/committed_threat()
	return enemy.swing_state && observed_victim?.resolve() == fighter && enemy.is_swinging()

// 只给已通过通行和避险检查的普通落点排序，场地边界仍由训练场判定。
/datum/z121_ai_fight/proc/arena_step_bias(turf/origin, turf/step)
	var/datum/z121_practice_round/combat_dummy/arena = duel
	if(dummy_level || !istype(arena) || QDELETED(arena.station))
		return 0
	// 越接近最外圈，向外再走一步的代价越高。最后一步的代价略高于取得射程优势的奖励。
	var/from_edge = max(0, get_dist(origin, arena.station) - 7)
	var/to_edge = max(0, get_dist(step, arena.station) - 7)
	return (from_edge * from_edge - to_edge * to_edge) * 5

/datum/z121_ai_fight/proc/note_spacing_move(turf/origin, turf/step, turf/contact, purpose, urgent, own, other)
	var/ready_before = retreat_ready()
	if(!dummy_level && purpose && get_dist(step, contact) > get_dist(origin, contact))
		retreat_reasons[purpose]++
		if(!urgent)
			retreated_at = world.time
			retreat_id++
			retreat_streak++
			recap_retreat_streak = max(recap_retreat_streak, retreat_streak)
			retreat_own_reach = own
			retreat_enemy_reach = other
			if(recovering_stamina)
				rest_step_used = TRUE
	dummy_record?.step_taken(origin, step, contact, fighter.m_intent == MOVE_INTENT_RUN, evading, purpose || "接近寻路", ready_before, retreat_ready())

/datum/z121_ai_fight/proc/exchange_metrics()
	return list(
		"主动后退" = retreat_id, "被追上" = recap_caught, "重新接战" = recap_engagements,
		"平均接战秒数" = recap_engagements ? round(recap_engage_delay / recap_engagements / (1 SECONDS), 0.01) : null,
		"拉开原因" = retreat_reasons.Copy(), "阻止连续后退" = recap_held_ground, "最长连续主动后退" = recap_retreat_streak,
		"实际交锋" = engagement_results.Copy(), "重新接战后" = rejoined_strikes.dummy_record_totals(), "接战后被招架" = rejoined_strikes.results["parry"] || 0,
		"回气还击" = rest_replies.dummy_record_totals(),
	)

/datum/z121_ai_fight/proc/exchange_recap()
	var/delay = recap_engagements ? "[round(recap_engage_delay / recap_engagements / (1 SECONDS), 0.01)] 秒" : "无样本"
	return list(
		"交战距离　主动后退 [retreat_id] 次，被追上 [recap_caught] 次，重新接战 [recap_engagements] 次，平均耗时 [delay]。阻止连续后退 [recap_held_ground] 次，最长连续主动后退 [recap_retreat_streak] 步。",
		"拉开原因（含紧急避险）　[format_recap_counts(retreat_reasons)]。实际交锋　[format_recap_counts(engagement_results)]。",
		"重新接战后　[rejoined_strikes.attack_summary()]，被招架 [rejoined_strikes.results["parry"] || 0]。回气还击　[rest_replies.attack_summary()]。",
	)
