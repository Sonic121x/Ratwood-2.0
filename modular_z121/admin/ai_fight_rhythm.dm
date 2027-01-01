// 节奏只用来预估下一次威胁，不能产生反击窗口或让慢招获得额外的安全时间。
/datum/z121_ai_fight
	var/datum/weakref/rhythm_intent
	var/datum/weakref/rhythm_npc_weapon
	var/rhythm_npc_grip
	var/rhythm_npc_wielded
	var/datum/z121_observed_pair/rhythm_pair
	var/rhythm_type
	var/dual_forecasts = 0
	var/rhythm_last_at
	var/rhythm_interval
	var/rhythm_expected_at
	var/rhythm_step_at
	var/rhythm_steps = 0
	var/rhythm_forecasts = 0
	var/rhythm_matches = 0
	var/rhythm_returns = 0
	var/rhythm_misses = 0
	var/rhythm_wake_at
	var/rhythm_checked_at
	var/rhythm_options = 0
	var/rhythm_double = 0
	var/list/rhythm_declines = list()
	var/rhythm_blocked
	var/rhythm_reply_at
	var/rhythm_reply_until
	var/rhythm_rejoins = 0
	var/rhythm_rejoin_delay = 0
	var/datum/z121_intent_recap/rhythm_replies = new
	var/turf/rhythm_origin
	var/turf/rhythm_landing
	var/turf/rhythm_target
	var/datum/z121_rhythm_route/rhythm_route
	var/datum/status_effect/buff/clash/forecast_guard
	var/guard_read_at
	var/guard_read_reason
	var/guard_reads = 0
	var/list/guard_declines = list()
	var/forecast_attempt_at
	var/forecast_retry_at = 0
	var/forecast_guards = 0
	var/forecast_counters = 0
	var/forecast_breaks = 0
	var/forecast_expired = 0
	var/forecast_errors = 0
	var/followup_wakes = 0
	var/last_incoming_at
	var/last_direct_swing

/datum/z121_ai_fight/proc/rhythm_metrics()
	return list(
		"节奏预测" = rhythm_forecasts, "双持节奏预测" = dual_forecasts, "换手后复核收招" = dual_recoveries, "按时出招" = rhythm_matches,
		"诱步评估" = rhythm_options, "一步诱空" = rhythm_steps - rhythm_double, "两步诱空" = rhythm_double, "放弃原因" = rhythm_declines.Copy(),
		"诱步" = rhythm_steps, "诱步期间确认挥空" = rhythm_misses, "主动回切" = rhythm_returns,
		"挥空后回切" = rhythm_rejoins, "平均回切秒数" = rhythm_rejoins ? round(rhythm_rejoin_delay / rhythm_rejoins / (1 SECONDS), 0.01) : null,
		"诱空后收招期反击" = rhythm_replies.dummy_record_totals(),
		"预判举架" = forecast_guards, "预判架反成功" = forecast_counters,
		"预判被破架或打断" = forecast_breaks, "预判举架自然到期" = forecast_expired, "举架预测失误" = forecast_errors
	)

/datum/z121_ai_fight/proc/forget_rhythm_step()
	if(rhythm_route?.second_pending)
		rhythm_declines["第二步条件改变"]++
	rhythm_origin = null
	rhythm_landing = null
	rhythm_target = null
	rhythm_route = null
	rhythm_wake_at = null

/datum/z121_ai_fight/proc/reset_attack_rhythm()
	forget_rhythm_step()
	rhythm_reply_at = null
	clear_rhythm_prediction()

/datum/z121_ai_fight/proc/clear_rhythm_prediction()
	finish_early_bind("失去连续出手依据")
	rhythm_intent = null
	rhythm_npc_weapon = null
	rhythm_npc_grip = null
	rhythm_npc_wielded = null
	rhythm_pair = null
	rhythm_type = null
	rhythm_last_at = null
	rhythm_interval = null
	rhythm_expected_at = null

// 换手后只把同一对同型、同握武器的相同招式视为连续出手。不能据此判定副手已收招。
/datum/z121_ai_fight/proc/last_rhythm_intent()
	// 普通 NPC 重新选招时可能重建意图。只匹配目击的同一件武器、握法和招式。
	if(rhythm_npc_weapon)
		var/obj/item/weapon = rhythm_npc_weapon.resolve()
		if(!weapon || !can_profile_npc() || weapon != enemy.get_active_held_item() || !visible_melee_weapon(enemy, weapon) || weapon.obj_broken || weapon.wielded != rhythm_npc_wielded || weapon.current_alt_grip?.type != rhythm_npc_grip)
			return
		for(var/datum/intent/option as anything in enemy.possible_a_intents)
			if(option.type == rhythm_type && melee_intent(option, weapon))
				return option
		return
	if(!rhythm_pair)
		return rhythm_intent?.resolve()
	if(rhythm_pair == observed_pair)
		return observed_hand_intent(enemy.active_hand_index, rhythm_type)

// 只收集实际指向自己的可见出手。双持追加仍参与防御和伤害判定，不单独推进节奏。
/datum/z121_ai_fight/proc/observe_attack_rhythm(atom/victim, datum/intent/intent)
	// 瞬发首击起手时只核对之前的预选，绝不在此根据新来招补选。
	if(early_bind && !enemy.dualwield_twoswing)
		if(victim != fighter || incoming_round_id() != early_bind.bind_round.id + 1 || intent?.type != early_bind.bind_intent_type || intent.masteritem != early_bind.weapon_ref.resolve() || has_swing_delay(intent))
			finish_early_bind("对手换招或目标变化")
		else if(!early_bind_prepared || world.time > bind_window_at)
			finish_early_bind(early_bind_reason || (world.time > bind_window_at ? "预选超时" : "来招早于预选"))
	if(victim == fighter)
		last_direct_swing = world.time
		recap_incoming_swings++
		if(!enemy.dualwield_twoswing)
			bait_round_hit = FALSE
		begin_shield_round()
	if(enemy.dualwield_twoswing || (!isnull(rhythm_last_at) && rhythm_last_at == world.time))
		return
	forget_rhythm_step()
	rhythm_reply_at = null
	var/obj/item/weapon = intent.masteritem
	if(victim != fighter || !ishuman(enemy) || !can_read_melee_cues() || (weapon && (!weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, enemy)))))
		reset_attack_rhythm()
		return
	var/npc_weapon = weapon && !enemy_has_controls()
	var/datum/z121_observed_pair/pair = npc_weapon ? null : observe_weapon_pair()
	if(npc_weapon && (weapon != enemy.get_active_held_item() || !visible_melee_weapon(enemy, weapon)))
		reset_attack_rhythm()
		return
	if(pair && (!pair.same_kind || weapon != enemy.get_active_held_item()))
		reset_attack_rhythm()
		return
	var/elapsed = world.time - rhythm_last_at
	if(pair != rhythm_pair || last_rhythm_intent() != intent || elapsed < 0.3 SECONDS || elapsed > 2.5 SECONDS)
		reset_attack_rhythm()
		rhythm_pair = pair
		rhythm_type = intent.type
		rhythm_intent = WEAKREF(intent)
		if(npc_weapon)
			rhythm_npc_weapon = WEAKREF(weapon)
			rhythm_npc_grip = weapon.current_alt_grip?.type
			rhythm_npc_wielded = weapon.wielded
	else
		var/tolerance = max(2 * world.tick_lag, rhythm_interval * 0.2)
		if(rhythm_expected_at && abs(world.time - rhythm_expected_at) <= tolerance)
			rhythm_matches++
			dummy_record?.event("节奏验证", "按时出招")
		// 连续三个起手留下两个相近的间隔，才预测一次。变速后只保留最新的间隔。
		if(rhythm_interval && abs(elapsed - rhythm_interval) <= tolerance)
			rhythm_interval = round((elapsed + rhythm_interval) / 2, world.tick_lag)
			rhythm_expected_at = world.time + rhythm_interval
			rhythm_forecasts++
			if(pair)
				dual_forecasts++
			dummy_record?.event("节奏预测", "预计 [rhythm_interval / (1 SECONDS)] 秒后出招")
		else
			rhythm_interval = elapsed
			rhythm_expected_at = null
	rhythm_last_at = world.time

/datum/z121_ai_fight/proc/expected_enemy_strike()
	if(world.time >= rhythm_expected_at || !enemy.cmode || enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_STAND))
		return
	var/datum/intent/seen = last_rhythm_intent()
	if(!seen || !(seen in enemy.possible_a_intents) || seen.masteritem != enemy.get_active_held_item() || seen.masteritem?.obj_broken)
		reset_attack_rhythm()
		return
	if(!(enemy.dir & get_dir(enemy, fighter)) || !attack_lane_clear(enemy.loc, fighter.loc, seen, enemy, fighter))
		return
	return seen

// 快攻能在预计来招前落下时，减少把自己锁在长前摇或定身里的机会。预测不排除任何招式。
/datum/z121_ai_fight/proc/weigh_attack_rhythm(list/plans)
	if(!length(plans) || world.time >= rhythm_expected_at || enemy_attack_pending() || world.time < enemy_opening_until)
		return
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen)
		return
	var/impact = rhythm_expected_at - world.time + (seen.swingdelay_type ? seen.swingdelay : 0)
	for(var/list/plan as anything in plans)
		var/datum/special_intent/special = plan["special"]
		var/datum/intent/paired = plan["paired"]
		var/duration = plan["windup"]
		if(paired?.swingdelay_type)
			duration += paired.swingdelay
		if(special)
			duration = max(duration, special.z121_movement_lock(), special.z121_vulnerability())
		if(duration > 0 && duration + world.tick_lag >= impact)
			plan["score"] *= 0.7
			plan["rhythm_risk"] = TRUE

// 只保留已经实际迈步的路线。预计出手、下一步及回切截止分别计时，挥空后可清空节奏而保留回切。
/datum/z121_rhythm_route
	var/turf/via
	var/turf/escape
	var/second_pending = FALSE
	var/heading
	var/datum/weakref/attack
	var/datum/weakref/reply
	var/depart_at
	var/impact_at
	var/return_at
	var/back_by
	var/rejoin_by
	var/score = -INFINITY

// 避让资格只放行当前计划的精确第二段。
/datum/z121_ai_fight/proc/rhythm_second_step(turf/origin, turf/step)
	return rhythm_route?.second_pending && rhythm_landing == origin && rhythm_route.via == origin && rhythm_route.escape == step && rhythm_target == enemy.loc

// 同一预测每拍会因移动冷却、攻击就绪等变化而复核，只保留最后一次放弃原因。
/datum/z121_ai_fight/proc/rhythm_decline(reason)
	if(rhythm_blocked == reason)
		return
	if(rhythm_blocked)
		rhythm_declines[rhythm_blocked]--
		if(!rhythm_declines[rhythm_blocked])
			rhythm_declines -= rhythm_blocked
	rhythm_blocked = reason
	if(reason)
		rhythm_declines[reason]++

// 预估不能产生破绽。真实来招、已确认的反击和低耐力脱困都优先于试探。
/datum/z121_ai_fight/proc/try_tempo_action(datum/z121_exchange_state/state)
	if(!rhythm_origin && (world.time >= rhythm_expected_at || dummy_level?.basic))
		return FALSE
	if(state.disabled || state.pressing || state.threatened || recovering_stamina || has_secondary_threat() || attack_unresolved() || prepared_guard || known_enemy_guard() || confirmed_parry_break() || !chase_available())
		forget_rhythm_step()
		return FALSE
	if(rhythm_origin)
		return finish_rhythm_step(state.reserve)
	// 另一手可能出招时只比较当下即可断线的一步，不等到预测的主手时刻再动。
	if(state.other_hand_ready)
		return try_defensive_step(state, !dummy_level && predict_bind(FALSE, preview = TRUE))
	var/ready_at = max(counter_hand_ready_at(fighter.active_hand_index), dummy_level?.next_attack_at)
	var/datum/z121_counter_window/window = pending_counter()
	if(window && (window.setup_spent || ready_at < window.deadline))
		return FALSE
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen || seen.cleave || retreating_enemy() || fighter.m_intent == MOVE_INTENT_RUN || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	// 最迟出发时刻受两步移动、回切和当前攻击冷却共同限制。提前一段步冷却保护即将需要的步伐。
	var/cadence = max(world.tick_lag, dummy_level?.decision_interval)
	var/stride = max(cadence, evasion_step_interval(fighter.loc, turn(fighter.dir, 180)))
	if(rhythm_expected_at - world.time > stride * 3 + cadence)
		return FALSE
	if(!retreat_ready() || (rhythm_step_at && world.time < rhythm_step_at + 1.5 SECONDS))
		return FALSE
	if(rhythm_checked_at != rhythm_expected_at)
		rhythm_options++
		rhythm_checked_at = rhythm_expected_at
		rhythm_blocked = null
	var/datum/intent/ours = footwork_reply_intent(state.reserve, ready_at - world.time)
	if(!ours)
		rhythm_decline("当前无有效交锋位置")
		return FALSE
	var/datum/z121_rhythm_route/route = rhythm_escape_route(seen, ours, ready_at, cadence)
	if(!route)
		return FALSE
	if(world.time + cadence <= route.depart_at && ready_at > world.time)
		rhythm_decline("出发前局势改变")
		rhythm_wake_at = route.depart_at
		// 还有时间完成一次普通调位则不占用这一拍。下一轮从真实落点重新规划。
		return route.depart_at - world.time <= stride + cadence
	if(world.time < movement_ready_at())
		rhythm_decline("移动冷却")
		move_requested = TRUE
		return FALSE
	rhythm_decline(null)
	rhythm_origin = fighter.loc
	rhythm_target = enemy.loc
	rhythm_route = route
	route.heading = enemy.dir
	route.attack = WEAKREF(seen)
	route.reply = WEAKREF(ours)
	return execute_rhythm_move(route.via || route.escape, FALSE)

// 用已见招式的最短公开收招推算能否赶回。只在一步无法真正脱离时展开第二层。
// 向外、回切各自校验通行方向，不能把单向护栏或不可返回的死角当作退路。
/datum/z121_ai_fight/proc/rhythm_escape_route(datum/intent/seen, datum/intent/ours, ready_at, cadence)
	var/turf/origin = fighter.loc
	var/datum/z121_rhythm_route/route = new
	route.impact_at = rhythm_expected_at + (has_swing_delay(seen) ? seen.swingdelay : 0)
	// 提前利用手部冷却走位时也要把整段回切算在内，不能在就绪后才重新开始计时。
	route.back_by = ready_at + 0.3 SECONDS
	route.return_at = rhythm_expected_at + (rhythm_expected_at + world.tick_lag <= route.back_by ? world.tick_lag : 0)
	route.rejoin_by = min(route.back_by, rhythm_expected_at + shortest_observed_recovery(seen) - attack_windup(ours) - world.tick_lag)
	if(ready_at > route.rejoin_by)
		rhythm_decline("无法及时反击")
		return
	var/list/impacts = possible_weapon_impacts()
	var/list/middles = list()
	var/reason = "没有安全脱离路线"
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!tactical_step(origin, step) || !can_open_distance(origin, step, "节奏诱招") || !reversible_exit(origin, step))
			continue
		if(enemy_lane_to(step))
			if(get_dist(step, enemy) >= get_dist(origin, enemy))
				middles += step
			continue
		if(!score_rhythm_exit(route, ours, null, step, cadence, impacts))
			reason = "撤离或回切来不及"
	if(!route.escape && !saving_stamina())
		for(var/turf/middle as anything in middles)
			if(max(world.time, movement_ready_at()) + max(cadence, evasion_step_interval(origin, get_dir(origin, middle))) >= route.impact_at)
				reason = "第二步来不及"
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/step = get_step(middle, direction)
				if(!step || step == origin || get_dist(step, enemy) < get_dist(middle, enemy))
					continue
				if(!tactical_step(middle, step) || enemy_lane_to(step) || !tactical_step(step, middle))
					continue
				if(!score_rhythm_exit(route, ours, middle, step, cadence, impacts))
					reason = "撤离或回切来不及"
	if(route.escape)
		return route
	rhythm_decline(reason)

/datum/z121_ai_fight/proc/score_rhythm_exit(datum/z121_rhythm_route/route, datum/intent/ours, turf/middle, turf/step, cadence, list/impacts)
	var/turf/home = fighter.loc
	var/turf/from = middle || home
	var/first_delay = middle ? max(cadence, evasion_step_interval(home, get_dir(home, middle))) : 0
	var/last_delay = max(cadence, evasion_step_interval(from, get_dir(from, step)))
	var/keeps_reach = counter_lane_clear(step, enemy.loc, list(ours))
	var/depart = min(rhythm_expected_at, route.impact_at - first_delay) - world.tick_lag
	if(keeps_reach)
		depart = min(depart, route.rejoin_by - first_delay - cadence)
	if(!keeps_reach)
		var/back_delay = (middle && !counter_lane_clear(middle, enemy.loc, list(ours))) ? max(cadence, evasion_step_interval(step, get_dir(step, middle))) : 0
		var/latest_return = route.rejoin_by - back_delay - cadence
		if(route.return_at > latest_return)
			return FALSE
		depart = min(depart, latest_return - first_delay - last_delay)
	if(max(world.time, movement_ready_at()) > depart)
		return FALSE
	var/risk = step_exposure(from, step, impacts)
	if(risk >= 12 && risk != 24)
		return FALSE
	var/score = (keeps_reach ? 16 : 0) - risk - abs(weapon_spacing(ours) - get_dist(step, enemy))
	if(score > route.score)
		route.score = score
		route.depart_at = depart
		route.via = middle
		route.escape = step
	return TRUE

// 每拍最多走一步，实际落地后再推进路线。途中发生碰撞、推移或丢失视野就把行动权交回正常决策。
/datum/z121_ai_fight/proc/execute_rhythm_move(turf/step, returning)
	var/turf/from = fighter.loc
	var/datum/z121_rhythm_route/route = rhythm_route
	if(!move_one(step, purpose = returning ? "节奏回切" : "节奏诱招"))
		if(QDELETED(src))
			return TRUE
		if(!returning && !route.second_pending)
			rhythm_decline("移动未完成")
		forget_rhythm_step()
		return step_consumed_turn(from)
	if(!rhythm_origin || rhythm_route != route || QDELETED(src) || fighter.loc != step || is_searching() || enemy?.loc != rhythm_target)
		forget_rhythm_step()
		return TRUE
	rhythm_landing = step
	path = null
	repath_at = 0
	blocked_since = null
	set_pace_phase("预判攻防")
	var/datum/intent/ours = route.reply.resolve()
	var/can_answer = ours && counter_lane_clear(step, rhythm_target, list(ours))
	if(returning)
		if(can_answer || step == rhythm_origin)
			if(can_answer)
				rhythm_returns++
				if(!isnull(rhythm_reply_at))
					rhythm_rejoins++
					rhythm_rejoin_delay += world.time - rhythm_reply_at
					dummy_record?.event("诱空回切", "恢复攻击线，用时 [(world.time - rhythm_reply_at) / (1 SECONDS)] 秒")
			forget_rhythm_step()
			schedule_extra_turn(urgent = TRUE)
		else
			move_requested = TRUE
		return TRUE
	rhythm_step_at = world.time
	route.second_pending = step != route.escape
	if(route.second_pending)
		move_requested = TRUE
		return TRUE
	rhythm_steps++
	if(route.via)
		rhythm_double++
	dummy_record?.event("节奏诱步", "[route.via ? "两步" : "一步"]，[get_dist(fighter, enemy)] 格，等待真实挥击")
	if(!can_answer)
		rhythm_wake_at = max(route.return_at, movement_ready_at())
	return TRUE

// 即将执行的第二步必须仍能断线，并能沿当前合法路径回切。对手追上或武器变化时不再后退。
/datum/z121_ai_fight/proc/finish_rhythm_step(reserve)
	var/datum/z121_rhythm_route/route = rhythm_route
	var/datum/intent/ours = route.reply.resolve()
	var/datum/intent/seen = route.attack.resolve()
	if(!ours || !seen || !(ours in fighter.possible_a_intents) || !(seen in enemy.possible_a_intents) || seen.masteritem != enemy.get_active_held_item() || seen.masteritem?.obj_broken || fighter.loc != rhythm_landing || enemy.loc != rhythm_target || world.time > route.rejoin_by || fighter.m_intent == MOVE_INTENT_RUN)
		forget_rhythm_step()
		return FALSE
	if(route.second_pending)
		var/cadence = max(world.tick_lag, dummy_level?.decision_interval)
		var/turf/step = route.escape
		var/leave = max(world.time, movement_ready_at())
		var/back = leave
		if(!counter_lane_clear(step, rhythm_target, list(ours)))
			back = max(route.return_at, leave + max(cadence, evasion_step_interval(rhythm_landing, get_dir(rhythm_landing, step))))
			if(!counter_lane_clear(rhythm_landing, rhythm_target, list(ours)))
				back += max(cadence, evasion_step_interval(step, get_dir(step, rhythm_landing)))
		var/changed = enemy.dir != route.heading || rhythm_expected_at != rhythm_checked_at || leave >= route.impact_at || back + cadence > route.rejoin_by
		if(changed || enemy_lane_to(step) || !tactical_step(rhythm_landing, step) || !tactical_step(step, rhythm_landing) || !tactical_step(rhythm_landing, rhythm_origin) || !counter_lane_clear(rhythm_origin, rhythm_target, list(ours)) || !can_spend_stamina(next_attack_cost(ours, ours.masteritem), defense_reserve(0)))
			forget_rhythm_step()
			return FALSE
		if(leave > world.time)
			move_requested = TRUE
			return TRUE
		return execute_rhythm_move(step, FALSE)
	if(counter_lane_clear(rhythm_landing, rhythm_target, list(ours)) || (world.time >= route.return_at && immediate_offhand_reply(reserve)))
		// 已经可以回击时不占用本拍。远打近仍保留到预计出手的观察期，供 aftermiss 核对。
		if(world.time >= route.return_at || !isnull(rhythm_reply_at))
			forget_rhythm_step()
		return FALSE
	if(world.time < route.return_at && enemy.dir == route.heading)
		rhythm_wake_at = max(route.return_at, movement_ready_at())
		return TRUE
	if(world.time < movement_ready_at())
		if(rhythm_landing == route.escape && movement_ready_at() > route.back_by)
			forget_rhythm_step()
			return FALSE
		move_requested = TRUE
		return TRUE
	var/turf/home = (route.via && rhythm_landing == route.escape) ? route.via : rhythm_origin
	if(!tactical_step(rhythm_landing, home) || (home == rhythm_origin && !counter_lane_clear(home, rhythm_target, list(ours))))
		forget_rhythm_step()
		return FALSE
	return execute_rhythm_move(home, TRUE)

// aftermiss 同样会由闪避、失准触发。须确认还在本次诱步落点且同一招式已脱距或断线。
/datum/z121_ai_fight/proc/observe_rhythm_miss(datum/intent/actual)
	finish_early_bind("来招挥空")
	var/datum/z121_rhythm_route/route = rhythm_route
	if(!route || route.second_pending || !actual || actual != route.attack.resolve() || fighter.loc != route.escape || enemy.loc != rhythm_target || observed_intent || !isnull(rhythm_reply_at) || world.time > route.return_at + 0.3 SECONDS)
		return
	if(attack_lane_clear(enemy.loc, fighter.loc, actual, enemy, fighter))
		return
	rhythm_misses++
	if(abs(world.time - rhythm_expected_at) <= max(2 * world.tick_lag, rhythm_interval * 0.2))
		rhythm_matches++
	dummy_record?.event("节奏诱步", get_dist(fighter, enemy) > actual.reach ? "确认脱距挥空" : "确认断线挥空")
	clear_rhythm_prediction()
	rhythm_reply_at = world.time
	rhythm_reply_until = enemy_opening_until
	route.return_at = world.time
	route.rejoin_by = min(route.rejoin_by, rhythm_reply_until)
	entry_wait_until = world.time
	guard_until = null
	schedule_extra_turn(urgent = TRUE)

// 只归属确认挥空后、真实收招期内提交的首次攻击，命中和实伤由各自的结算回执写入。
/datum/z121_ai_fight/proc/note_rhythm_strike(datum/z121_melee_attempt/attempt, list/stats)
	var/started = attempt ? attempt.started_at : recap_cast_started_at
	if(isnull(rhythm_reply_at) || started < rhythm_reply_at || started >= rhythm_reply_until)
		return
	if(attempt)
		stats += rhythm_replies
	else
		cast_context += rhythm_replies
	rhythm_reply_at = null

// 一次预测只记最终取舍。反击窗口、移动冷却和诱步额度不决定能否举架。
/datum/z121_ai_fight/proc/guard_decision(reason)
	if(guard_read_reason == reason)
		return FALSE
	if(guard_read_reason)
		guard_declines[guard_read_reason]--
		if(!guard_declines[guard_read_reason])
			guard_declines -= guard_read_reason
	guard_read_reason = reason
	if(reason)
		guard_declines[reason]++
	return FALSE

/datum/z121_ai_fight/proc/try_forecast_guard(datum/z121_exchange_state/state, bind_window)
	if(dummy_level || state.disabled || state.threatened || state.pressing || rhythm_origin || world.time >= rhythm_expected_at || rhythm_expected_at - world.time > 0.3 SECONDS)
		return FALSE
	var/datum/intent/seen = expected_enemy_strike()
	if(!seen?.masteritem || !visible_melee_weapon(enemy, seen.masteritem) || !seen.parriable_intent || seen.cleave || has_swing_delay(seen) || confirmed_parry_break() || retreating_enemy() || enemy_attack_pending())
		return FALSE
	if(guard_read_at != rhythm_expected_at)
		guard_reads++
		guard_read_at = rhythm_expected_at
		guard_read_reason = null
	if(bind_window || predict_bind(FALSE, preview = TRUE))
		return guard_decision("优先交缠")
	if(prepared_guard || !defense_available() || attack_unresolved() || has_secondary_threat() || fighter.doing || evading || warned_turfs[fighter.loc])
		return guard_decision("防守受限或有其他威胁")
	if(world.time < forecast_retry_at || fighter.has_status_effect(/datum/status_effect/debuff/clashcd))
		return guard_decision("举架冷却或预测失误暂停")
	if(recovering_stamina)
		if(!try_rest_guard(rhythm_expected_at, state.reserve, seen))
			return guard_decision("回气举架条件不足")
	else
		var/budget = max(state.reserve, last_defense_budget(seen) + 1)
		if(saving_stamina() || !can_spend_stamina(fighter.max_stamina * BAD_GUARD_FATIGUE_DRAIN / 100, budget))
			return guard_decision("保留防守耐力")
		if(!try_raise_guard(budget, forecast = TRUE))
			return guard_decision("无法举架")
	forecast_guard = reactive_guard_ref?.resolve()
	if(!forecast_guard)
		return FALSE
	guard_decision(null)
	forecast_guards++
	forecast_shifted = FALSE
	set_pace_phase("预判攻防")
	dummy_record?.event("预判举架", "预计 [(rhythm_expected_at - world.time) / (1 SECONDS)] 秒后出招")
	return TRUE

/datum/z121_ai_fight/proc/finish_forecast_guard(success, disrupted = FALSE)
	if(!forecast_guard)
		return
	forecast_guard = null
	reactive_guard_ref = null
	reactive_guard_swing_at = null
	if(success)
		forecast_counters++
		dummy_record?.event("预判举架", "实际架反")
	if(!success || enemy.used_intent != last_rhythm_intent() || abs(world.time - rhythm_expected_at) > max(2 * world.tick_lag, rhythm_interval * 0.2))
		forecast_errors++
		if(disrupted)
			forecast_breaks++
		forecast_retry_at = world.time + 8 SECONDS
		dummy_record?.event("预判举架", disrupted ? "提前破架或打断" : "出招预测失误")
	else
		rhythm_matches++
	reset_attack_rhythm()
	schedule_extra_turn(urgent = TRUE)

// 连攻只在确认实伤且对方还未重新起手时提早复查自己的冷却，不保存出招指令。
/datum/z121_ai_fight/proc/followup_ready_at()
	if(!length(recent_attack_intents) || recovering_stamina || pressed_intent || releasing || counter_wake_timer || fighter.pulledby || fighter.doing)
		return
	var/datum/z121_melee_attempt/last = recent_attack_intents[length(recent_attack_intents)]
	if(isnull(last.damage_confirmed_at) || world.time >= last.damage_confirmed_at + 2 SECONDS || (!isnull(last_incoming_at) && last_incoming_at >= last.damage_confirmed_at))
		return
	var/obj/item/main = fighter.get_active_held_item()
	var/obj/item/side = fighter.get_inactive_held_item()
	if(last.weapon_ref)
		var/obj/item/previous = last.weapon_ref.resolve()
		if(!previous || (previous != main && previous != side))
			return
	else if(main || side)
		return
	if(get_dist(fighter, enemy) > max(1, fighter.a_intent?.reach, fighter.o_intent?.reach) + 1 || enemy_attack_pending())
		return
	var/due = counter_hand_ready_at(fighter.active_hand_index)
	if(main && side && !main.wielded && !side.wielded && !istype(side, /obj/item/rogueweapon/shield) && usable_melee_index(fighter.get_inactive_hand_index()))
		due = min(due, counter_hand_ready_at(fighter.get_inactive_hand_index()))
	if(due > world.time)
		return due

// 在普攻冷却将尽时，侧移也要兼顾下一击。一次预测供所有候选格复用，实际就绪时重新选招。
/datum/z121_ai_fight/proc/followup_tiles(datum/intent/intent)
	var/due = followup_ready_at()
	if(!due || due > world.time + 0.5 SECONDS || due < counter_hand_ready_at(fighter.active_hand_index) || protected_swing(intent))
		return
	var/delay = due - world.time + attack_windup(intent)
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!usable_attack_intent(intent, weapon, check_cleave = FALSE) || !can_spend_stamina(next_attack_cost(intent, weapon, delay = delay), defense_reserve(0)))
		return
	return impact_tiles(delay)

/datum/z121_ai_fight/proc/covers_followup(turf/position, list/expected, datum/intent/intent)
	if(!length(expected))
		return FALSE
	for(var/turf/tile as anything in expected)
		if(!counter_lane_clear(position, tile, list(intent)))
			return FALSE
	return TRUE
