// 同射程交锋只记录眼前这次挥击。抢攻是普通出手，不预设能打断来招或赢得反击窗口。
/datum/z121_ai_fight
	var/duel_rushing = FALSE
	var/duel_struck = FALSE
	var/duel_stepped = FALSE
	var/datum/weakref/duel_resolved_swing
	var/duel_miss_at
	var/duel_reply_until = 0
	var/duel_retreat_until = 0
	var/recap_duel_rushes = 0
	var/recap_duel_exits = 0
	var/recap_duel_replies = 0

/datum/z121_ai_fight/proc/range_duel_recap()
	return "同射程交锋　抢攻 [recap_duel_rushes] 次，走位避开挥击 [recap_duel_exits] 次，对方挥空后回击 [recap_duel_replies] 次。"

/datum/z121_ai_fight/proc/reset_duel_exchange()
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
/datum/z121_ai_fight/proc/note_duel_miss(datum/intent/intent)
	if(!intent || observed_victim?.resolve() != fighter || observed_intent?.resolve() != intent || !can_observe_enemy() || !equal_combat_reach())
		return
	if(duel_stepped && fighter.loc != enemy.loc && !attack_lane_clear(enemy.loc, fighter.loc, intent, enemy, fighter))
		recap_duel_exits++
	duel_stepped = FALSE
	var/datum/status_effect/swingdelay/swing = enemy.is_swinging()
	if(istype(swing) && !enemy.swing_state)
		duel_resolved_swing = WEAKREF(swing)
	// 没有剩余收招时间时只唤醒普通决策。额外的半秒仅供复盘归因。
	duel_miss_at = world.time
	duel_reply_until = max(enemy_opening_until, world.time + 0.5 SECONDS)
	if(!dummy_level?.basic && !pending_counter())
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/note_duel_strike(datum/z121_melee_attempt/attempt)
	if(attempt && fighter.dualwield_processing)
		return
	if(duel_rushing && !duel_struck)
		duel_struck = TRUE
		recap_duel_rushes++
		return
	var/started_at = attempt ? attempt.started_at : recap_cast_started_at
	if(!isnull(duel_miss_at) && started_at >= duel_miss_at && started_at < duel_reply_until)
		recap_duel_replies++
		duel_miss_at = null

// 只为可立刻结算的快招抢先手。除了原生移动冷却，给出手及撤步各留一拍。
// 第一步就得能退出攻击线，同时核对对手的可见脚步，不能依赖对手在挥击期间站着不动。
/datum/z121_ai_fight/proc/try_duel_rush(datum/intent/incoming, turf/exit_tile, deadline, reserve)
	if(dummy_level || duel_struck || duel_stepped || pressed_intent || recovering_stamina || !hand_ready() || fighter.pulling || fighter.m_intent == MOVE_INTENT_RUN)
		return FALSE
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
	var/list/quick = list()
	for(var/list/choice as anything in counter_plans(deadline - world.time, reserve, require_contact = TRUE, position = fighter.loc))
		var/datum/intent/second = choice["paired"]
		if(choice["start_delay"] || choice["windup"] || (second && attack_windup(second)) || choice["uncertain"])
			continue
		if(counter_strike_reliable(choice) || choice["quick_wear"])
			quick += list(choice)
	var/list/plan = remember_attack_choice(pressure_choice(quick), quick)
	if(!plan || !apply_attack_intent(plan))
		return FALSE
	if(!validate() || evading || warned_turfs[fighter.loc] || !enemy.swing_state || observed_intent?.resolve() != incoming || !fighter.CanReach(enemy, fighter.get_active_held_item()) || !can_afford_attack(plan["mode"]))
		return FALSE
	duel_rushing = TRUE
	attack(plan["zone"], plan["mode"], plan["strong_reply"], plan)
	duel_rushing = FALSE
	return TRUE
