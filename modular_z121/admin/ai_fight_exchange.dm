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
	var/turf/rest_retreat_target
	var/rest_reply_used = FALSE
	var/rest_reply_active
	var/critical_rest_used = FALSE
	var/list/rest_strike_plan
	var/rest_round_replies = 0
	var/rest_reply_rounds = 0
	var/rest_reply_overruns = 0
	var/frozen_rest_replies = 0
	var/min_rest_reply_margin
	var/datum/z121_intent_recap/critical_rest_replies = new
	var/rest_reply_serial = 0
	var/rest_reply_balance = 0
	var/rest_reply_at
	var/list/rest_reply_reasons = list()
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
	return isnull(retreated_at) && isnull(defensive_cutoff) && !(recovering_stamina && rest_step_used)

/datum/z121_ai_fight/proc/rest_cut_ready()
	return !rest_step_used && isnull(defensive_cutoff)

/datum/z121_ai_fight/proc/switch_to_walk()
	if(!pilot_can_act())
		return FALSE
	stop_short_chase()
	if(QDELETED(src) || QDELETED(fighter))
		return FALSE
	if(fighter.m_intent == MOVE_INTENT_RUN && !fighter.get_buckled_animal_mount())
		fighter.toggle_rogmove_intent(MOVE_INTENT_WALK, TRUE)
	return !QDELETED(src) && !QDELETED(fighter) && fighter.m_intent != MOVE_INTENT_RUN

/datum/z121_ai_fight/proc/recover_in_motion(distance, reserve, threatened)
	cancel_press()
	if(!dummy_level?.basic)
		return manage_rest_exchange(distance, reserve, threatened)
	if(!switch_to_walk() || evading || warned_turfs[fighter.loc] || recovering_from_clash())
		return FALSE
	blocked_since = null
	if(world.time < special_recovery_until || fighter.is_swinging() || fighter.doing || known_enemy_guard())
		if(pending_counter())
			interrupt_counter_setup(known_enemy_guard() ? "对方举架" : "冷却未结束")
		return FALSE
	var/danger = threatened || enemy_hand_may_answer() || enemy_attack_pending()
	var/budget = max(reserve, defense_reserve(0)) + fighter.max_stamina * 0.05
	if(!danger && try_rest_reply(distance, budget))
		return TRUE
	if(!QDELETED(src) && pending_counter())
		if(danger)
			interrupt_counter_setup("来招防守")
		else if(dummy_level && (!dummy_level.attack_ready() || world.time < dummy_level.open_until))
			interrupt_counter_setup("难度间隔")
		else if(!hand_ready())
			interrupt_counter_setup("冷却未结束")
		else
			interrupt_counter_setup(counter_obstacle(opening_time_left(), budget, null, resting = TRUE))
	if(QDELETED(src) || !validate() || evading || warned_turfs[fighter.loc] || !can_walk_for_combat() || fighter.pulledby || fighter.pulling)
		return FALSE
	if(threatened && committed_threat())
		return FALSE
	var/shortfall = !can_spend_stamina(0, defense_reserve(0))
	if(distance == 1 && shortfall && !dummy_level?.beginner && retreat_ready() && !targeting_disabled() && visible_enemy_reach() == 1)
		if(make_space(2) || QDELETED(src))
			return TRUE
	// 未补足防守储备时不主动重新贴近，包含刚脱离攻击线和隔着障碍的相邻格。
	if(shortfall || rest_retreat_target == enemy.loc)
		return FALSE
	if(distance == 1 && !fighter.loc.Adjacent(enemy.loc, enemy, fighter) && !threatened)
		return approach()
	if(distance > 1)
		return try_press_contact(distance)
	return FALSE

/datum/z121_ai_fight/proc/rest_reply_exposed()
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.covers(src, fighter.loc))
				return TRUE
	return FALSE

// 只认能验证的状态。单纯收招、停止战斗模式或站着不动不算破绽。
/datum/z121_ai_fight/proc/rest_reply_opening()
	return observed_opening_covers(0) || stable_target_time() || bind_opening() || guard_reply_available()

// 回耐与破绽要来自同一种防守。交缠或架反成功时可能没有普通招架的扣费记录。
/datum/z121_ai_fight/proc/rest_refund_opening()
	if(world.time >= refund_reply_until)
		return FALSE
	switch(refund_source)
		if("交缠")
			return bind_opening()
		if("架反")
			return guard_reply_available()
		if("盾护")
			return (counter_window?.shield_reply && guard_reply_available()) || (shield_root && shield_root == stable_marker && stable_target_time())
	return FALSE

// 同一次逼近只还击一轮。持续招架会反复刷新回气等待，不能把净回耐当作唯一解锁条件。
/datum/z121_ai_fight/proc/rest_reply_window(distance)
	if(targeting_disabled() || recovering_from_clash() || (!hand_ready() && (dummy_level || !pressure_hand_ready())))
		return
	if(rest_reply_exposed())
		return
	if(rest_refund_opening())
		return "[refund_source]回耐反击"
	if(rest_reply_opening())
		return "确认破绽"
	var/after = rest_reply_used ? rest_reply_serial : 0
	var/interrupted = rest_interrupted_recently(after)
	var/opening = opening_time_left()
	var/answered = opening && !isnull(last_direct_swing) && last_direct_swing >= rest_started_at && (!rest_reply_used || last_direct_swing > rest_reply_at)
	var/pressed = interrupted || answered || rest_chased_recently(after)
	if(rest_reply_used)
		if(!pressed || world.time < rest_reply_at + 1 SECONDS)
			return
		if(fighter.max_stamina - fighter.stamina < rest_reply_balance && (!opening || (!interrupted && !answered) || world.time < rest_reply_at + 2 SECONDS))
			return
	if(distance > 1 && (!pressed || distance > visible_enemy_reach()))
		return
	if(opening)
		return interrupted ? "防守后还击" : "近身收招"
	if(pressed)
		return "近身受压"
	if(!rest_reply_used && distance == 1)
		return "近身快攻"

// 原有应急还击的借支限制。完整 AI 还要经过两次防守余量检查。
/datum/z121_ai_fight/proc/critical_reply_budget()
	if(critical_rest_used || !recovering_stamina || dummy_level?.basic || rest_gain_near() || !rest_reply_opening())
		return INFINITY
	if(evading || unsafe_for_reply() || enemy_attack_pending() || known_enemy_guard() || rest_reply_exposed())
		return INFINITY
	// 原生扣到恰好零也会力竭。一次防守后仍须有余额。
	return max(last_defense_budget() + 1, fighter.max_stamina - fighter.stamina - BASE_PARRY_STAMINA_DRAIN)

// 选招、实际手位复核及松键共用同一条底线。正常回气只允许原地低耗单击。
/datum/z121_ai_fight/proc/rest_strike_budget(budget, pressured, critical, list/confirm)
	if(pressured)
		if(!can_answer_rest_pressure())
			return INFINITY
		budget = fighter.max_stamina - fighter.stamina - BASE_PARRY_STAMINA_DRAIN
	else if(critical)
		budget = critical_reply_budget()
	if(dummy_level)
		return budget
	if(!pressured && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		return INFINITY
	// 预判只用于估算防守开销和避开迫近来招，不能代替可见破绽。
	var/datum/intent/seen = expected_enemy_strike()
	if(pressured && seen && rhythm_expected_at + (seen.swingdelay_type ? seen.swingdelay : 0) <= world.time + world.tick_lag)
		return INFINITY
	var/two_defenses = 2 * last_defense_budget(seen)
	if(is_admin_pilot())
		if(length(rest_escape_path))
			return INFINITY
		budget = max(budget, defense_reserve(0) + 1, 2 * recent_defense_cost() + 1)
	budget = max(budget, two_defenses + 1)
	if(confirm)
		// 先按最终姿态和落空费用估算，只有实际提交的攻击才会写入统计。
		var/cost = next_attack_cost(pressed_intent, fighter.get_active_held_item(), per_payment = TRUE)
		var/remaining = fighter.max_stamina - fighter.stamina - cost
		if(remaining < budget)
			return INFINITY
		confirm["margin"] = remaining - two_defenses
	return budget

// 只在这次原地快攻按下到松开的同步调用内生效。换手、换区或原生连击条件改变时不沿用旧预算。
/datum/z121_ai_fight/proc/limited_reply_budget(default_reserve)
	var/list/plan = rest_strike_plan
	if(!plan)
		return default_reserve
	if(!rest_reply_active || !pressed_intent || pressed_intent != plan["intent"] || fighter.a_intent != pressed_intent || fighter.used_intent != pressed_intent)
		return INFINITY
	if(QDELETED(enemy) || enemy != plan["opponent"] || fighter.loc != plan["origin"] || enemy.loc != plan["target_tile"] || vision_revision != plan["revision"])
		return INFINITY
	if(fighter.zone_selected != (plan["zone"] || BODY_ZONE_CHEST) || (plan["mode"] && fighter.rmb_intent?.type != plan["mode"]))
		return INFINITY
	if(attack_windup(pressed_intent) || !attack_lane_clear(fighter.loc, enemy.loc, pressed_intent))
		return INFINITY
	if((plan["critical"] || plan["pressured"] || uses_full_rest_tactics()) && dual_finisher_due(fighter.get_active_held_item(), FALSE))
		return INFINITY
	return rest_strike_budget(max(default_reserve, plan["rest_budget"]), plan["pressured"], plan["critical"], plan)

// 入门和普通仍每轮最多一次。进阶以上优先选择能立即造成实伤且招架风险低的后招。
/datum/z121_ai_fight/proc/try_rest_reply(distance, budget, reason, pressured = FALSE)
	if(!recovering_stamina || (dummy_level && !dummy_level.attack_ready()))
		return FALSE
	if(fighter.doing || fighter.pulledby || fighter.restrained() || evading || warned_turfs[fighter.loc])
		return FALSE
	if(distance > 1 && distance > (dummy_level?.basic ? pressure_reach() : exchange_reach()))
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	if(fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	if(dummy_level?.basic)
		if(rest_reply_used || !hand_ready() || !usable_melee_index(fighter.active_hand_index))
			return FALSE
		var/datum/intent/basic_hit = dummy_basic_intent(distance, TRUE)
		var/mode = (/datum/rmb_intent/feint in fighter.possible_rmb_intents) ? /datum/rmb_intent/feint : null
		if(!basic_hit || !attack_lane_clear(fighter.loc, enemy.loc, basic_hit) || !can_spend_stamina(next_attack_cost(basic_hit, weapon, mode = mode), budget))
			return FALSE
		if(!apply_attack_intent(list("intent" = basic_hit, "index" = fighter.possible_a_intents.Find(basic_hit))) || !validate() || evading || unsafe_for_reply() || enemy_attack_pending() || !hand_ready() || !fighter.CanReach(enemy, weapon))
			return FALSE
		rest_reply_active = "基础还击"
		attack(mode = mode)
		rest_reply_active = null
		return TRUE
	// 仅保留可兑现的佯攻后招，临近自然回耐不因一般收招或试探重置恢复计时。
	if(rest_gain_near() && !(counter_window?.is_feint && !feint_converted && world.time < feint_opening_until && own_feint_active()))
		conserve_action("临近自然回耐，暂缓回气还击")
		return FALSE
	var/balance = fighter.max_stamina - fighter.stamina
	var/critical = balance < defense_reserve(0)
	var/tight = rest_reply_used && balance < rest_reply_balance && !confirmed_parry_break() && world.time >= refund_reply_until
	budget = rest_strike_budget(max(budget, balance - (tight ? 1 : 2) * BASE_PARRY_STAMINA_DRAIN), pressured, critical)
	if(balance < budget)
		return FALSE
	var/full_rest = uses_full_rest_tactics()
	var/list/reply = immediate_reply(distance, budget, resting = TRUE, single_strike = critical || pressured || full_rest)
	if(!reply)
		return FALSE
	if(!secure_strike(reply) && conserve_by_binding() && prefer_bind_now())
		defense_hold_at = world.time
		return TRUE
	if(full_rest && !secure_strike(reply))
		return FALSE
	if(!switch_to_walk())
		return FALSE
	if(critical)
		reason = "低于储备·破绽快攻"
	else if(reply["parry_risk"])
		// 仅在原地确有快攻可接时尝试破防。下一拍按真实破绽重选，不预支佯攻成功。
		if(!dummy_level && !tight && distance == 1 && high_defense_front() && can_attempt_feint() && !action_rejected(weapon, "feint"))
			var/delay = max(world.tick_lag, CEILING(estimate_action_cooldown(CLICK_CD_FAST), world.tick_lag))
			if(delay < 2 SECONDS && strike_coverage(reply["intent"], delay, TRUE, fighter.loc) == 1)
				remember_attack_choice(list("feint" = TRUE, "score" = reply["score"], "cost" = reply["cost"], "start_delay" = delay), list(reply))
				if(try_offensive_feint())
					if(!QDELETED(src))
						dummy_record?.event("回气破防", "被追近时主动佯攻")
					return TRUE
				return FALSE
		// 不为追兵反复刷新回气等待。只准一次有实伤机会的低耗试探。
		if(rest_reply_used || distance != 1 || frequent_defense_intent("parry") || !can_spend_stamina(reply["cost"], balance - BASE_PARRY_STAMINA_DRAIN))
			return FALSE
		reason = "贴身低耗试探"
	else if(reply["weak_point"])
		if(rest_reply_used)
			return FALSE
		reason = "收招打弱点"
	else if(enemy_hand_may_answer())
		reason = "双持收招快攻"
	var/before = rest_replies.attempts
	rest_reply_active = reply["offhand"] ? "副手·[reason]" : reason
	// 换手会重建意图，只传递本轮约束，不改动候选缓存。
	reply = reply.Copy()
	reply["critical"] = critical
	reply["pressured"] = pressured
	reply["rest_budget"] = budget
	reply["opponent"] = enemy
	reply["origin"] = fighter.loc
	reply["target_tile"] = enemy.loc
	reply["revision"] = vision_revision
	var/acted
	if(reply["offhand"])
		acted = use_offhand_counter(reply["index"], fallback_plan = reply)
	else
		acted = submit_rest_strike(reply)
	rest_reply_active = null
	// 松键前还需复核剩余次数。提交后即使原生动作被中断，本轮也不再尝试控制或还击。
	if(full_rest && !QDELETED(src) && recovering_stamina)
		rest_reply_used = TRUE
	if(!QDELETED(src) && rest_replies.attempts > before)
		rest_reply_serial = rest_pressure_serial
		rest_reply_balance = balance
		rest_reply_at = world.time
	return acted

// 原生换手会重建意图。以实际手位再评分，不能沿用已删除的意图或换成高耗动作。
/datum/z121_ai_fight/proc/submit_rest_strike(list/reply, datum/intent/swapped)
	if(!recovering_stamina || !validate() || evading || unsafe_for_reply() || known_enemy_guard() || enemy_attack_pending() || !hand_ready() || rest_reply_exposed())
		return FALSE
	if(reply["opponent"] != enemy || reply["origin"] != fighter.loc || reply["target_tile"] != enemy.loc || reply["revision"] != vision_revision)
		return FALSE
	var/list/selection = reply
	var/obj/item/weapon = fighter.get_active_held_item()
	var/critical = reply["critical"]
	var/pressured = reply["pressured"]
	var/budget = max(reply["rest_budget"], rest_strike_budget(defense_reserve(0), pressured, critical))
	if(budget == INFINITY)
		return FALSE
	if(swapped)
		var/list/fresh = immediate_reply(get_dist(fighter, enemy), budget, resting = TRUE, single_strike = critical || pressured || uses_full_rest_tactics())
		if(!fresh || fresh["intent"] != swapped || fresh["mode"] != reply["mode"] || fresh["parry_risk"])
			return FALSE
		reply = fresh.Copy()
		reply["offhand"] = TRUE
		remember_attack_choice(reply, list(reply))
	if(!apply_attack_intent(reply) || !validate() || evading || unsafe_for_reply() || !hand_ready())
		return FALSE
	var/datum/intent/intent = fighter.a_intent
	var/datum/intent/paired = planned_paired_intent(weapon, FALSE)
	if(attack_windup(intent) || (paired && attack_windup(paired)) || enemy_attack_pending() || known_enemy_guard() || !usable_attack_intent(intent, weapon) || !fighter.CanReach(enemy, weapon))
		return FALSE
	if(enemy_hand_may_answer() && (!secure_strike(reply) || !quick_reply_fits(intent, reply["mode"], 0, opening_time_left(), paired = paired)))
		return FALSE
	var/payment = next_attack_cost(intent, weapon, mode = reply["mode"], paired_intent = paired, per_payment = !dummy_level)
	if(dummy_level ? !can_spend_stamina(payment, budget) : fighter.max_stamina - fighter.stamina - payment < budget)
		return FALSE
	if((critical || pressured || uses_full_rest_tactics()) && (paired || !secure_strike(reply)))
		return FALSE
	if(critical || !dummy_level)
		selection["intent"] = intent
		selection["zone"] = reply["zone"]
		rest_strike_plan = selection
	attack(reply["zone"], reply["mode"], FALSE, reply)
	rest_strike_plan = null
	return TRUE

/datum/z121_ai_fight/proc/can_open_distance(turf/origin, turf/step, purpose)
	var/before = get_dist(origin, enemy)
	var/after = get_dist(step, enemy)
	if(after <= before)
		return TRUE
	if(recovering_stamina && !dummy_level?.basic)
		if(purpose == "回气绕行")
			return rest_detour_matches(origin, step, last_seen_tile)
		if(purpose == "回气加退")
			return rest_buffer_matches(origin, step, last_seen_tile)
		if(purpose == "连续断线")
			return rest_escape_matches(origin, step, last_seen_tile)
		return purpose == "一步断线" && rest_exit_ready()
	if(purpose == "预判避击过渡" || purpose == "远程掩体")
		return !recovering_stamina && uses_full_rest_tactics() && after == before + 1
	if(purpose == "节奏诱招" && rhythm_second_step(origin, step))
		return !saving_stamina()
	if(!retreat_ready())
		return FALSE
	if(purpose == "节奏诱招" || purpose == "掩体换角" || purpose == "冷却脱距" || purpose == "预防下一击")
		return after == before + 1
	if(recovering_stamina)
		return before == 1 && !can_spend_stamina(0, defense_reserve(0))
	return after <= preferred_contact_distance()

// 同一次拉距后，即使连续多拍都能选到退路，也只记一次被拦下的退步。
/datum/z121_ai_fight/proc/hold_retreat()
	if(blocked_retreat)
		return
	blocked_retreat = TRUE
	recap_held_ground++
	dummy_record?.event("保持距离", recovering_stamina ? "回气中不连续后退" : "等待双方实际交锋")

/datum/z121_ai_fight/proc/committed_threat()
	return enemy.swing_state && observed_victim?.resolve() == fighter && enemy.is_swinging()

/datum/z121_ai_fight/proc/note_spacing_move(turf/origin, turf/step, turf/contact, purpose, urgent, own, other, ran, ready_before)
	if(isnull(ready_before))
		ready_before = retreat_ready()
	var/from_range = get_dist(origin, contact)
	var/to_range = get_dist(step, contact)
	distance_changes["[from_range]→[to_range]"]++
	var/rest_cut = purpose == "一步断线" || purpose == "连续断线"
	var/transition = purpose == "预判避击过渡" || purpose == "远程掩体"
	var/ordinary_retreat = !urgent && purpose && !transition && !rest_cut && purpose != "回气加退" && purpose != "回气绕行" && purpose != "拾回武器" && purpose != "争夺增益" && !is_searching() && to_range > from_range
	// 落地时一次性记账。普通断线包含绕障后格距不变的情形。回气断线即使走到掩体后
	// 刚好失去视野也保留编号，下一轮真实交锋才会重新放行。
	if(!dummy_level?.basic && !urgent && (ishuman(enemy) || (rest_cut && uses_rest_footwork())) && (ordinary_retreat || rest_cut || (purpose == "预防下一击" && !is_searching())))
		defensive_cutoff = incoming_sequence
	if(dummy_level?.basic && recovering_stamina && !urgent && to_range > from_range && purpose && purpose != "拾回武器")
		rest_step_used = TRUE
		rest_retreat_target = contact
	if(!dummy_level?.basic && purpose && to_range > from_range)
		retreat_reasons[purpose]++
		if(ordinary_retreat)
			pace_control_steps++
			if(isnull(retreated_at))
				retreated_at = world.time
				retreat_id++
			retreat_streak++
			recap_retreat_streak = max(recap_retreat_streak, retreat_streak)
			retreat_own_reach = own
			retreat_enemy_reach = other
	if(!urgent && to_range < from_range && (purpose == "节奏回切" || (!isnull(retreated_at) && !rejoined && to_range <= min(retreat_own_reach, retreat_enemy_reach))))
		pace_returns++
	dummy_record?.step_taken(origin, step, contact, ran, evading, purpose || "接近寻路", ready_before, retreat_ready())

/datum/z121_ai_fight/proc/exchange_metrics()
	return list(
		"主动后退" = retreat_id, "被追上" = recap_caught, "重新接战" = recap_engagements,
		"平均接战秒数" = recap_engagements ? round(recap_engage_delay / recap_engagements / (1 SECONDS), 0.01) : null,
		"拉开原因" = retreat_reasons.Copy(), "阻止连续后退" = recap_held_ground, "最长连续主动后退" = recap_retreat_streak,
		"实际交锋" = engagement_results.Copy(), "重新接战后" = rejoined_strikes.dummy_record_totals(), "接战后被招架" = rejoined_strikes.results["parry"] || 0,
		"回气还击" = rest_replies.dummy_record_totals(),
		"回气还击时机" = rest_reply_reasons.Copy(),
	)

/datum/z121_ai_fight/proc/exchange_recap()
	var/delay = recap_engagements ? "[round(recap_engage_delay / recap_engagements / (1 SECONDS), 0.01)] 秒" : "无样本"
	return list(
		"贴身占比 [contact_ratio()]%，回气 [z121_dummy_record_seconds(rest_duration, rest_started_at)] 秒，步行跟进 [rest_walks] 格。可靠攻击机会 [eligible_opportunities] 次。",
		"交战距离　主动后退 [retreat_id] 次，被追上 [recap_caught] 次，重新接战 [recap_engagements] 次，平均耗时 [delay]。阻止连续后退 [recap_held_ground] 次，最长连续主动后退 [recap_retreat_streak] 步。",
		"拉开原因（含紧急避险）　[format_recap_counts(retreat_reasons)]。实际交锋　[format_recap_counts(engagement_results)]。",
		"重新接战后　[rejoined_strikes.attack_summary()]，被招架 [rejoined_strikes.results["parry"] || 0]。回气还击　[rest_replies.attack_summary()]。时机　[format_recap_counts(rest_reply_reasons)]。",
		"低于防御储备的破绽快攻　[critical_rest_replies.attack_summary()]。",
	)
