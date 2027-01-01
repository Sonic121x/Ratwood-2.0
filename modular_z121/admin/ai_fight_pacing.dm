// 战术只看难度与现场机会。安全保护和停手条件由各自的会话处理。
/datum/z121_ai_fight
	var/pace_phase
	var/phase_since
	var/list/phase_durations = list()
	var/list/distance_changes = list()
	var/pace_holds = 0
	var/pace_returns = 0
	var/turf/pace_hold_tile
	var/turf/pace_hold_target
	var/pace_hold_attack
	var/pace_hold_at
	var/pace_control_steps = 0
	var/first_gain_at
	var/last_rest_end
	var/last_rest_spend
	var/datum/status_effect/rest_lock
	var/first_gain_delay = 0
	var/gain_samples = 0
	var/first_exhaustions = 0
	var/repeated_exhaustions = 0
	var/rest_parry_resets = 0
	var/rest_parry_delay = 0
	var/rest_wait_total = 0
	var/rest_resume_budget = 0
	var/rest_completions = 0
	// 与原地还击共用本轮机会。改道、换敌、收回控制权均不能再发一次。
	var/rest_control_used = FALSE
	var/rest_end_delay = 0
	var/resume_delay = 0
	var/datum/z121_intent_recap/resume_attacks = new

/datum/z121_ai_fight/proc/start_pacing()
	phase_since = world.time
	pace_phase = "交锋"

/datum/z121_ai_fight/proc/uses_tempo_style()
	return !dummy_level?.basic

/datum/z121_ai_fight/proc/style_name()
	return dummy_level?.basic ? "基础训练" : "攻防变速"

/datum/z121_ai_fight/proc/set_pace_phase(phase)
	if(phase == pace_phase || dummy_level?.basic || isnull(phase_since))
		return
	phase_durations[pace_phase] += world.time - phase_since
	phase_since = world.time
	pace_phase = phase

/datum/z121_ai_fight/proc/clear_pace_hold()
	pace_hold_tile = null
	pace_hold_target = null
	pace_hold_attack = null
	pace_hold_at = null

/datum/z121_ai_fight/proc/sample_pace_phase()
	if(dummy_level?.basic)
		return
	if(evading || warned_turfs[fighter.loc] || other_trap_on(fighter.loc))
		set_pace_phase("紧急避险")
	else if(recovering_stamina)
		set_pace_phase(is_searching() ? "搜索" : "交锋回气")
	else if(is_searching())
		set_pace_phase("搜索")
	else if(rhythm_origin || forecast_guard)
		set_pace_phase("预判攻防")
	else if(pace_hold_at != world.time)
		set_pace_phase("交锋")

// 同一落点、同一次出手之间的留位只记一次。
/datum/z121_ai_fight/proc/hold_attack_range(distance)
	if(!uses_tempo_style() || distance < 2 || distance > preferred_contact_distance() || enemy_attack_pending())
		return FALSE
	var/datum/intent/intent = spacing_attack_intent(visible_enemy_reach())
	if(!intent || range_penalty(intent, distance) || !attack_lane_clear(fighter.loc, enemy.loc, intent))
		return FALSE
	if(pace_hold_tile != fighter.loc || pace_hold_target != enemy.loc || pace_hold_attack != last_commit_at)
		pace_hold_tile = fighter.loc
		pace_hold_target = enemy.loc
		pace_hold_attack = last_commit_at
		pace_holds++
		dummy_record?.event("保持攻击距离", "当前 [distance] 格仍有攻击线")
	pace_hold_at = world.time
	set_pace_phase("控距")
	return TRUE

// 保留已有的全效攻击距离。双方都能打到时，从一格退到两格本身不能避险。
/datum/z121_ai_fight/proc/tempo_spacing(base)
	if(!uses_tempo_style() || recovering_stamina || is_searching() || !fighter.a_intent || !can_read_melee_cues() || pursuit_time_left() || confirmed_parry_break())
		return base
	var/other = visible_enemy_reach()
	var/datum/intent/option = spacing_attack_intent(other)
	if(!option || option.reach <= base || protected_swing(option) || !usable_attack_intent(option, fighter.get_active_held_item(), check_cleave = FALSE))
		return base
	var/distance = get_dist(fighter, enemy)
	var/desired = min(distance, option.reach)
	if(distance == 1 && other && option.reach > other && retreat_ready() && !can_pressure_parry())
		desired = 2
	if(desired <= base || range_penalty(option, desired) || !can_spend_stamina(next_attack_cost(option, option.masteritem), defense_reserve(0)))
		return base
	if(distance == desired && !attack_lane_clear(fighter.loc, enemy.loc, option))
		return base
	return desired

/datum/z121_ai_fight/proc/try_rest_bind()
	if(!conserve_by_binding() || !prefer_bind_now())
		return FALSE
	defense_hold_at = world.time
	note_rest_hold("省耐争取交缠")
	defensive_observation("省耐争取交缠")
	return TRUE

// 先提交退步。即使还要走下一格，也能在步间冷却里防住先到的来招。
/datum/z121_ai_fight/proc/try_rest_defense(reserve, blocked)
	var/next_step = melee_step_ready_at()
	if((!blocked && world.time >= next_step) || !ishuman(enemy) || QDELETED(enemy))
		return FALSE
	var/strike_due = committed_threat() || (world.time <= rhythm_expected_at && (blocked || rhythm_expected_at <= next_step))
	var/has_shield = !isnull(shield_round_at) && !shield_round_used && istype(fighter.get_inactive_held_item(), /obj/item/rogueweapon/shield)
	if(!strike_due && !has_shield)
		return FALSE
	if(!has_control() || moving || evading || warned_turfs[fighter.loc] || fighter.doing || prepared_guard || rest_control_plan || attack_unresolved() || has_secondary_threat())
		return FALSE
	if(!can_observe_enemy() || targeting_disabled() || known_enemy_guard() || rest_gain_near() || recovering_from_clash())
		return FALSE
	// 原生举架先于交缠拦截。先比较可用的交缠选区，不从普通胸部命中推断精确选区。
	if(strike_due && (try_rest_bind() || try_forecast_guard(exchange_state, FALSE)))
		return TRUE
	if(!has_shield)
		return FALSE
	var/contact = rest_shield_contact(null, TRUE)
	return contact && (blocked || contact - world.tick_lag <= next_step) && try_offhand_shield(0, reserve, null)

/datum/z121_ai_fight/proc/manage_rest_exchange(distance, reserve, threatened)
	blocked_since = null
	if(QDELETED(src) || evading || warned_turfs[fighter.loc] || attack_unresolved() || fighter.doing || world.time < special_recovery_until)
		return FALSE
	// 有安全退路时先撤。移动冷却或暂时不能行动都不能据此放行还击。
	var/protect_recovery = uses_rest_footwork() && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA)
	var/full_rest = uses_full_rest_tactics()
	var/needs_exit = full_rest || protect_recovery || rest_escape_priority()
	var/revision = vision_revision
	var/handled = needs_exit && rest_route_step(escape_only = TRUE)
	if(QDELETED(src) || QDELETED(fighter) || !recovering_stamina || is_searching() || revision != vision_revision || !pilot_can_act())
		return TRUE
	var/blocked = !handled && rest_escape_check == world.time && !rest_search_incomplete && fighter.loc == rest_escape_from && last_seen_tile == rest_escape_target && !length(rest_escape_path)
	if(protect_recovery && try_rest_defense(reserve, blocked))
		return TRUE
	if(handled || QDELETED(src))
		return TRUE
	var/no_exit = full_rest && blocked && !isnull(rest_no_exit_at) && rest_no_exit_at == world.time
	var/refund = no_exit && rest_refund_opening()
	// 没有完成寻路、正在等移动冷却、已经脱险都不能借用突围机会。
	if(no_exit && !rest_reply_used && !rest_control_used && !threatened && !enemy_attack_pending() && !refund)
		if(try_rest_breakout(distance) || QDELETED(src) || rest_control_used)
			return TRUE
	// 仍在攻击线内、退路尚未查完时也不为争夺增益改变移动目的。
	if((!full_rest || rest_escape_check != world.time) && !threatened && !enemy_attack_pending() && !pending_counter() && try_field_position(distance, TRUE))
		return TRUE
	// 即使自然恢复被冻结，也不能在控制失败后追加攻击或主动贴近。
	var/allow_reply = full_rest ? (no_exit && !rest_reply_used && !rest_control_used && rest_reply_opening()) : !protect_recovery
	if(allow_reply && !threatened && !enemy_attack_pending() && !known_enemy_guard() && !attack_unresolved())
		var/reason = (protect_recovery && !refund) ? "受压破绽快攻" : rest_reply_window(distance)
		if(reason && try_rest_reply(distance, max(reserve, defense_reserve(0)), reason, protect_recovery))
			return TRUE
		if(!QDELETED(src) && !protect_recovery && !needs_exit && wait_for_rest_feint(distance, reserve))
			return TRUE
	if(QDELETED(src))
		return TRUE
	if(!protect_recovery && try_rest_bind())
		return TRUE
	if(pending_counter())
		interrupt_counter_setup("交锋回气")
	return rest_route_step()

// 佯攻成功会占用公共冷却。只为仍能原地兑现的快攻等一次，不能把等待延长到下一轮。
/datum/z121_ai_fight/proc/wait_for_rest_feint(distance, reserve)
	if(dummy_level || distance != 1 || !counter_window?.is_feint || feint_converted || world.time >= feint_opening_until || hand_ready() || !own_feint_active())
		return FALSE
	var/datum/z121_counter_window/window = pending_counter()
	if(!window || fighter.pulledby || fighter.restrained() || recovering_from_clash() || !usable_melee_index(fighter.active_hand_index))
		return FALSE
	var/ready = counter_hand_ready_at(fighter.active_hand_index)
	var/delay = ready - world.time
	if(delay <= 0 || ready >= min(window.deadline, feint_opening_until) || group_risk(delay) < 1)
		return FALSE
	if(window.setup_spent && (!counter_setup_valid() || window.wait_until != ready))
		return FALSE
	var/budget = max(reserve, defense_reserve(0), fighter.max_stamina - fighter.stamina - 2 * BASE_PARRY_STAMINA_DRAIN)
	var/datum/intent/intent = footwork_reply_intent(budget, delay)
	if(!intent || attack_windup(intent) || strike_coverage(intent, delay, TRUE, fighter.loc) != 1)
		return FALSE
	if(window.setup_spent)
		schedule_counter_wake(ready)
	else
		prepare_counter_turn("等待", ready)
	return TRUE

// 招架拖延的自然恢复时间单列。防守预算由 observe_rest_defense 统一采样。
/datum/z121_ai_fight/proc/paid_parry(balance_before, previous_fatigue)
	if(dummy_level?.basic || QDELETED(fighter))
		return
	var/balance = fighter.max_stamina - fighter.stamina
	if(balance_before <= balance)
		return
	if(recovering_stamina && fighter.last_fatigued > previous_fatigue)
		rest_parry_resets++
		note_rest_parry_pressure()
		// 只计被打断的实际等待，不把整段未回气时间推定为招架造成。
		rest_parry_delay += max(0, world.time - max(rest_started_at, previous_fatigue))

/datum/z121_ai_fight/proc/anticipate_rest(balance, reserve)
	// 遭追击或已经看见起手时，提前预留一次防守，不必先被打到才开始拉距。
	if(uses_full_rest_tactics() && balance <= reserve + recent_defense_cost() && (rest_chased_recently() || (!is_searching() && enemy_attack_pending())))
		return TRUE
	if(balance >= fighter.max_stamina * 0.5 || isnull(defense_paid_at) || world.time > defense_paid_at + 4 SECONDS)
		return FALSE
	return balance - 2 * recent_defense_cost() <= reserve

// 恢复到能正常支付下一轮攻防即可。可靠的低耗还击在这之前仍可单独兑现。
/datum/z121_ai_fight/proc/resume_combat_budget(reserve)
	var/exchange = max(2 * BASE_PARRY_STAMINA_DRAIN, fighter.max_stamina * 0.12)
	if(rest_repeated_interruptions() || rest_sustained_pursuit())
		exchange = max(exchange, min(fighter.max_stamina * 0.2, 2 * recent_defense_cost()))
	return min(fighter.max_stamina, reserve + exchange)

// 空耐力时原生闪避在支付前就会失败，招架则可能再走一次力竭分支。
// 只切换自己的原生防御选择；不能取消已发生的伤害、冷却、定身和疲劳。
/datum/z121_ai_fight/proc/empty_stamina_defense()
	if(!pilot_can_act() || dummy_level?.basic || fighter.stamina < fighter.max_stamina || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	if(defense != INTENT_DODGE || fighter.d_intent != INTENT_DODGE)
		defense = INTENT_DODGE
		fighter.def_intent_change(defense)
		dummy_record?.event("力竭防守", "停止无法支付的招架")
	return TRUE

/datum/z121_ai_fight/proc/observe_own_stamina(previous, exhausted, payment)
	if(dummy_level?.basic || QDELETED(src) || QDELETED(fighter) || fighter.z121_combat_ai != src)
		return
	if(exhausted)
		if(previous >= fighter.max_stamina)
			repeated_exhaustions++
		else
			first_exhaustions++
			if(pilot_choices)
				start_pilot_fatigue(previous, payment)
		empty_stamina_defense()
	if(fighter.stamina < previous)
		last_gain_fatigue = fighter.last_fatigued
		clear_rest_retreat_failures()
		if(pilot_choices)
			mark_pilot_fatigue("首次回耐")
	var/defense_restored = critical_holding && fighter.stamina < previous && !preserve_last_defense()
	if(defense_restored)
		critical_holding = FALSE
		critical_resumes++
		rest_retreat_target = null
		schedule_extra_turn(urgent = TRUE)
	if(fighter.stamina > previous || exhausted)
		last_rest_spend = world.time
		if(pilot_choices && !pilot_high_risk && fighter.max_stamina - fighter.stamina <= 2 * recent_defense_cost())
			schedule_extra_turn(urgent = TRUE)
	if(!recovering_stamina || fighter.stamina >= previous)
		return
	if(!defense_restored && fighter.max_stamina - fighter.stamina >= rest_resume_budget && fighter.max_stamina - previous < rest_resume_budget)
		schedule_extra_turn(urgent = TRUE)
	if(isnull(first_gain_at))
		first_gain_at = world.time
		gain_samples++
		first_gain_delay += world.time - rest_started_at
		rest_wait_total += world.time - max(rest_started_at, last_rest_spend)
		dummy_record?.event("首次回气", "回气开始后 [z121_dummy_record_seconds(world.time - rest_started_at)] 秒")

// 只监听自己的实际定身实例。原生解除并刷新移动能力后，下一拍再核对退路。
/datum/z121_ai_fight/proc/watch_rest_lock()
	rest_obstacle("受控或行动受限")
	if(rest_lock)
		return
	var/datum/status_effect/lock = fighter.has_status_effect(STATUS_EFFECT_IMMOBILIZED)
	if(!QDELETED(lock))
		rest_lock = lock
		mark_pilot_fatigue("观察到定身")
		RegisterSignal(lock, COMSIG_QDELETING, PROC_REF(rest_lock_ended))

/datum/z121_ai_fight/proc/unwatch_rest_lock()
	if(rest_lock)
		UnregisterSignal(rest_lock, COMSIG_QDELETING)
		rest_lock = null

/datum/z121_ai_fight/proc/rest_lock_ended(datum/status_effect/lock)
	SIGNAL_HANDLER
	if(rest_lock != lock)
		return
	unwatch_rest_lock()
	if(recovering_stamina)
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/change_rest_phase(active)
	finish_ranged_rest(!active)
	rest_control_used = FALSE
	if(active)
		rest_round_replies = 0
		clear_pace_hold()
		forget_rhythm_step()
		reset_angle_plan()
		last_rest_end = null
		first_gain_at = null
		set_pace_phase("交锋回气")
		path = null
		repath_at = 0
		blocked_since = null
		begin_rest_route()
		if(!(fighter.mobility_flags & MOBILITY_MOVE))
			watch_rest_lock()
	else
		unwatch_rest_lock()
		rest_completions++
		rest_end_delay += world.time - rest_started_at
		last_rest_end = world.time
		reset_rest_route()
		set_pace_phase("交锋")
		entry_wait_until = world.time
		// 回气可能横移到了墙角的另一边。保留追踪线索，但不从新位置套用旧搜索首步。
		if(is_searching())
			search_path = null
			search_retry_at = 0
		dummy_record?.event("恢复进攻", "可用耐力 [round(fighter.max_stamina - fighter.stamina, 0.1)]，本轮复攻预算 [round(rest_resume_budget, 0.1)]")

/datum/z121_ai_fight/proc/resumed_attack(list/stats, at)
	if(isnull(last_rest_end) || at < last_rest_end)
		return
	resume_delay += at - last_rest_end
	stats += resume_attacks
	dummy_record?.event("回气后首次进攻", "恢复后 [z121_dummy_record_seconds(at - last_rest_end)] 秒")
	last_rest_end = null

/datum/z121_ai_fight/proc/pace_metrics()
	var/list/durations = phase_durations.Copy()
	if(!isnull(phase_since))
		durations[pace_phase] += world.time - phase_since
	return list(
		"作战风格" = style_name(), "阶段秒数" = tempo_seconds(durations),
		"实际格距变化" = distance_changes.Copy(), "保持攻击距离" = pace_holds, "主动控距" = pace_control_steps, "回切" = pace_returns,
		"交锋回气" = rest_route_metrics(), "回气后恢复作战" = rest_completions,
		"首次恢复样本" = gain_samples, "平均首次恢复秒数" = gain_samples ? z121_dummy_record_seconds(first_gain_delay / gain_samples) : null,
		"末次消耗至首次恢复平均等待秒数" = gain_samples ? z121_dummy_record_seconds(rest_wait_total / gain_samples) : null,
		"平均恢复作战秒数" = rest_completions ? z121_dummy_record_seconds(rest_end_delay / rest_completions) : null,
		"首次力竭" = first_exhaustions, "零耐力重复力竭" = repeated_exhaustions,
		"回气中招架刷新等待" = rest_parry_resets, "招架打断等待秒数" = z121_dummy_record_seconds(rest_parry_delay),
		"恢复后首击平均等待秒数" = resume_attacks.attempts ? z121_dummy_record_seconds(resume_delay / resume_attacks.attempts) : null,
		"恢复后首击" = resume_attacks.dummy_record_totals(),
		"预判攻防" = rhythm_metrics(), "战技取舍" = art_choice_metrics(),
		"近战避击" = defensive_step_metrics(),
		"高防应对" = defense_pressure_metrics(), "侧后切入" = flank_metrics(), "简单生物" = animal_metrics(),
	)

// 与匿名记录共用同一组计数。省去没有发生的细项，不把嵌套列表作为字符串交给浏览器。
/datum/z121_ai_fight/proc/pace_detail_text(list/stats)
	var/list/items = list()
	for(var/key in stats)
		var/value = stats[key]
		if(islist(value))
			value = pace_detail_text(value)
		if(value)
			items += "[html_encode(key)] [value]"
	return jointext(items, "、")

/datum/z121_ai_fight/proc/pacing_recap_lines()
	var/list/stats = pace_metrics()
	var/list/lines = list(
		"作战风格　[style_name()]。各阶段用时（秒）　[pace_detail_text(stats["阶段秒数"])]。",
		"距离控制　主动控距 [pace_control_steps] 次，保持攻击距离 [pace_holds] 次，回切 [pace_returns] 次。格距变化　[format_recap_counts(distance_changes)]",
	)
	for(var/category in list("预判攻防", "近战避击", "战技取舍", "交锋回气", "高防应对", "简单生物"))
		var/detail = pace_detail_text(stats[category])
		if(detail)
			lines += "[category]　[detail]。"
	if(gain_samples || rest_completions || first_exhaustions || repeated_exhaustions || rest_parry_resets)
		lines += "回气　首次力竭 [first_exhaustions] 次，零耐力重复力竭 [repeated_exhaustions] 次。招架刷新回气等待 [rest_parry_resets] 次，打断等待共 [stats["招架打断等待秒数"]] 秒。"
	if(gain_samples)
		lines += "首次恢复　[gain_samples] 次，回气阶段开始后平均 [stats["平均首次恢复秒数"]] 秒开始恢复，距末次消耗平均 [stats["末次消耗至首次恢复平均等待秒数"]] 秒。"
	if(rest_completions)
		lines += "回气后恢复作战　[rest_completions] 次，平均 [stats["平均恢复作战秒数"]] 秒。"
	if(resume_attacks.attempts)
		lines += "恢复后首击　平均等待 [stats["恢复后首击平均等待秒数"]] 秒，[resume_attacks.attack_summary()]。"
	return lines
