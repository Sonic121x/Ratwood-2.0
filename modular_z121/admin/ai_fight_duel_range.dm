// 同射程交锋只记录眼前这次挥击。抢攻是普通出手，不预设能打断来招或赢得反击窗口。
/datum/z121_ai_fight
	var/duel_rushing = FALSE
	var/duel_struck = FALSE
	var/duel_stepped = FALSE
	var/datum/weakref/duel_resolved_swing
	var/duel_miss_at
	var/duel_reply_until = 0
	var/recap_duel_rushes = 0
	var/recap_duel_exits = 0
	var/recap_duel_replies = 0
	var/escape_swings = 0
	var/escape_steps = 0
	var/escape_confirmed = 0
	var/escape_outside = 0
	var/escape_behind_cover = 0
	var/escape_hits = 0
	var/escaped_reach_failed = FALSE
	var/escape_returns = 0
	var/escape_return_duration = 0
	var/escape_return_at
	var/escape_reply_at
	var/datum/z121_intent_recap/escape_replies = new

/datum/z121_ai_fight/proc/range_duel_recap()
	var/average = escape_returns ? "[round(escape_return_duration / escape_returns / (1 SECONDS), 0.01)] 秒" : "无样本"
	return "同射程交锋　抢攻 [recap_duel_rushes] 次，走位避开挥击 [recap_duel_exits] 次，对方挥空后回击 [recap_duel_replies] 次。<br>挥击规避　应对 [escape_swings] 击，撤离 [escape_steps] 步，确认避开 [escape_confirmed] 击（脱距 [escape_outside]，断线 [escape_behind_cover]），撤后仍被命中 [escape_hits] 击。撤后贴近 [escape_returns] 次，平均 [average]。撤后首击[escape_replies.attack_summary()]。"

/datum/z121_ai_fight/proc/escape_exchange_metrics()
	return list(
		"实际撤离步数" = escape_steps, "对应来招" = escape_swings, "确认避开" = escape_confirmed,
		"脱距" = escape_outside, "断线" = escape_behind_cover, "撤后仍被命中" = escape_hits,
		"未确认避开" = escape_swings - escape_confirmed, "撤后贴近" = escape_returns,
		"平均贴近秒数" = escape_returns ? round(escape_return_duration / escape_returns / (1 SECONDS), 0.01) : null,
		"撤后首击" = escape_replies.dummy_record_totals(),
	)

// move_one 只回报真实落点。一次来招可能要走多步，额外的规避步不增加来招数。
/datum/z121_ai_fight/proc/note_strike_escape(turf/origin, turf/destination)
	var/datum/intent/incoming = observed_intent?.resolve()
	if(!incoming || observed_victim?.resolve() != fighter || isnull(observed_swing_at) || !committed_threat() || !can_observe_enemy())
		return
	if(origin != enemy.loc && !attack_lane_clear(enemy.loc, origin, incoming, enemy, fighter))
		return
	if(!duel_stepped)
		duel_stepped = TRUE
		escape_swings++
	dummy_record?.event("挥击撤离", "第 [escape_swings] 击·[incoming.name]，距离 [get_dist(origin, enemy)] → [get_dist(destination, enemy)]")
	escape_steps++

// 结算时才打开续战机会。不读取对方实际冷却，也不把挥空、取消或脱线本身视为破防。
/datum/z121_ai_fight/proc/finish_strike_escape(reason, avoided = FALSE)
	if(!duel_stepped)
		return
	duel_stepped = FALSE
	if(avoided)
		escape_confirmed++
		var/datum/intent/incoming = observed_intent?.resolve()
		if(incoming && get_dist(fighter, enemy) > incoming.reach)
			escape_outside++
			reason = "结算时已脱离射程"
		else
			escape_behind_cover++
			reason = "结算时已切断攻击线"
	else if(reason == "撤步后仍被命中")
		escape_hits++
	dummy_record?.event("撤离结果", "第 [escape_swings] 击·[reason]")
	escape_reply_at = world.time
	if(isnull(escape_return_at) && get_dist(fighter, enemy) > 1)
		escape_return_at = world.time
	var/datum/status_effect/swingdelay/swing = enemy.is_swinging()
	if(istype(swing) && !enemy.swing_state)
		duel_resolved_swing = WEAKREF(swing)
	entry_wait_until = world.time
	guard_until = null
	schedule_extra_turn(urgent = TRUE)

// 连续来招只记一次真实回贴，不能把隔栏相邻、未经确认的失联或移动预选记成接战。
/datum/z121_ai_fight/proc/sample_strike_return(distance)
	if(duel_stepped && (!enemy.is_swinging() || !enemy.swing_state))
		finish_strike_escape("前摇解除，未确认避开")
	if(isnull(escape_return_at) || distance != 1 || !fighter.loc.Adjacent(enemy.loc, enemy, fighter))
		return
	escape_returns++
	escape_return_duration += world.time - escape_return_at
	dummy_record?.event("撤后贴近", "用时 [(world.time - escape_return_at) / (1 SECONDS)] 秒")
	escape_return_at = null

/datum/z121_ai_fight/proc/reset_duel_exchange(next_strike = FALSE)
	if(duel_stepped)
		dummy_record?.event("撤离结果", "第 [escape_swings] 击·未确认结算")
	if(!next_strike)
		reset_angle_plan()
		escape_return_at = null
	escape_reply_at = null
	duel_rushing = FALSE
	duel_struck = FALSE
	duel_stepped = FALSE
	duel_resolved_swing = null
	duel_miss_at = null
	duel_reply_until = 0

/datum/z121_ai_fight/proc/equal_combat_reach()
	var/opposing = visible_enemy_reach()
	if(!opposing)
		return FALSE
	var/datum/intent/ours = spacing_attack_intent(opposing)
	return ours && ours.reach == opposing

// 只在双方都能目击的实际脱距或断线时记避开。出手后被对方跟上不算成功。
/datum/z121_ai_fight/proc/note_duel_miss(datum/intent/intent, out_of_reach = FALSE)
	if(!intent || observed_victim?.resolve() != fighter || observed_intent?.resolve() != intent || !can_observe_enemy())
		return
	var/matched = equal_combat_reach()
	var/with_escape = duel_stepped
	if(matched && with_escape && out_of_reach)
		recap_duel_exits++
	finish_strike_escape(out_of_reach ? "结算时脱距或断线" : "挥空，未确认因走位避开", out_of_reach)
	if(!matched)
		return
	var/datum/status_effect/swingdelay/swing = enemy.is_swinging()
	if(istype(swing) && !enemy.swing_state)
		duel_resolved_swing = WEAKREF(swing)
	// 没有剩余收招时间时只唤醒普通决策。额外的半秒仅供复盘归因。
	duel_miss_at = world.time
	duel_reply_until = max(enemy_opening_until, world.time + 0.5 SECONDS)
	if(!with_escape && !dummy_level?.basic && !pending_counter())
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/note_duel_strike(datum/z121_melee_attempt/attempt, list/stats)
	if(attempt && fighter.dualwield_processing)
		return
	var/started_at = attempt ? attempt.started_at : recap_cast_started_at
	note_rhythm_strike(attempt, stats)
	note_defensive_reply(attempt, stats)
	if(!isnull(escape_reply_at) && started_at >= escape_reply_at)
		if(attempt)
			stats += escape_replies
		else
			cast_context += escape_replies
		escape_reply_at = null
	if((duel_rushing || !isnull(interrupt_swing_at)) && !duel_struck)
		duel_struck = TRUE
		if(duel_rushing)
			recap_duel_rushes++
		return
	if(!isnull(duel_miss_at) && started_at >= duel_miss_at && started_at < duel_reply_until)
		recap_duel_replies++
		duel_miss_at = null

// 除了原生移动冷却，给出手及撤步各留一拍。第一步必须能退出攻击线。
/datum/z121_ai_fight/proc/rush_exit_clear(datum/intent/incoming, turf/exit_tile, deadline)
	var/leave_at = max(world.time + world.tick_lag, movement_ready_at())
	if(leave_at + world.tick_lag > deadline || !clear_chase_step(fighter.loc, exit_tile, turn_view()) || step_exposure(fighter.loc, exit_tile, possible_weapon_impacts()) >= 12)
		return FALSE
	if(attack_lane_clear(enemy.loc, exit_tile, incoming, enemy, fighter))
		return FALSE
	var/list/expected = impact_tiles(deadline + world.tick_lag - world.time)
	if(!length(expected))
		return FALSE
	for(var/turf/tile as anything in expected)
		if(tile == exit_tile || attack_lane_clear(tile, exit_tile, incoming, enemy, fighter))
			return FALSE
	return TRUE

// 打断也要预留失败时的退路。没有可用的撤步，只允许保留当前招架能力的即时打断。
/datum/z121_ai_fight/proc/try_duel_rush(datum/intent/incoming, turf/exit_tile, deadline, reserve, matched)
	if(dummy_level || duel_struck || duel_stepped || pressed_intent || recovering_stamina || !hand_ready() || fighter.pulling || fighter.pulledby || fighter.m_intent == MOVE_INTENT_RUN)
		return FALSE
	if(world.time + world.tick_lag > deadline || has_secondary_threat() || known_enemy_guard() || !defense_available())
		return FALSE
	if(exit_tile)
		if(!rush_exit_clear(incoming, exit_tile, deadline))
			return FALSE
	else if(!interruptible_swing(incoming) || defense != INTENT_PARRY || !can_parry_incoming(incoming))
		return FALSE
	var/list/quick = list()
	for(var/list/choice as anything in counter_plans(deadline - world.time, reserve, require_contact = TRUE, position = fighter.loc))
		var/datum/intent/second = choice["paired"]
		if(choice["start_delay"] || choice["windup"] || (second && attack_windup(second)) || choice["uncertain"])
			continue
		if(!exit_tile && choice["mode"] != fighter.rmb_intent?.type)
			continue
		if(secure_strike(choice) || (!exit_tile && choice["quick_wear"] && !predict_bind(FALSE, preview = TRUE)))
			quick += list(choice)
	var/list/plan = remember_attack_choice(pressure_choice(quick), quick)
	if(!plan || !apply_attack_intent(plan))
		return FALSE
	if(!validate() || evading || warned_turfs[fighter.loc] || !committed_threat() || observed_intent?.resolve() != incoming || !fighter.CanReach(enemy, fighter.get_active_held_item()) || !can_afford_attack(plan["mode"]))
		return FALSE
	if(attack_windup(fighter.a_intent) || world.time + world.tick_lag > deadline)
		return FALSE
	if(interruptible_swing(incoming))
		interrupt_swing_at = observed_swing_at
		if(!interrupt_swing_active())
			interrupt_swing_at = null
			return FALSE
	duel_rushing = matched
	attack(plan["zone"], plan["mode"], plan["strong_reply"], plan)
	if(QDELETED(src))
		return TRUE
	duel_rushing = FALSE
	interrupt_swing_at = null
	if(pressed_intent)
		cancel_press()
	return TRUE
