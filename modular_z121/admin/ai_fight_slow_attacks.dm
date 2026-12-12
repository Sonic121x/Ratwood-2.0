// 仅有蓄力而没有实际挥击延迟时，原生不会进入可打断状态。
/datum/z121_ai_fight/proc/interruptible_swing(datum/intent/intent)
	return intent?.swingdelay > 0 && (intent.swingdelay_type == SWINGDELAY_CANCEL || intent.swingdelay_type == SWINGDELAY_CANCELSLOW)

/datum/z121_melee_attempt
	var/slow_failed_at

/datum/z121_ai_fight
	var/list/paused_swings
	var/control_seen_at
	var/control_until = 0

// 只追踪亲手造成且亲眼见到起始的硬控制。原生信号早于免疫判定，选招时仍须确认
// 对手确实已无法走动和使用物品。延长、缩短已有控制都不据此重置安全时间。
/datum/z121_ai_fight/proc/observe_hard_control(mob/living/source, amount)
	SIGNAL_HANDLER
	control_until = 0
	if(source != enemy || usr != fighter || !releasing || amount <= 0 || !can_observe_enemy())
		return
	if(enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_USE))
		return
	control_seen_at = world.time
	control_until = world.time + min(amount, 2 SECONDS)

// 只认同一装备、同一招式最近八秒内的实际尝试。失准、主动取消及未知结果不参与推断。
/datum/z121_ai_fight/proc/last_swing_failed(datum/weakref/weapon_ref, intent_type, datum/z121_melee_attempt/current)
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS)
			break
		if(attempt == current || attempt.weapon_ref != weapon_ref || attempt.intent_type != intent_type)
			continue
		if(!isnull(attempt.slow_failed_at))
			return TRUE
		if(attempt.result == "hit" || attempt.result == "parry" || attempt.result == "dodge")
			break
	return FALSE

// 暂停期不随四击记录滚出而提前结束。装备只留弱引用，同一招式实伤后立即清除。
/datum/z121_ai_fight/proc/clear_slow_pause(datum/z121_melee_attempt/current)
	for(var/datum/z121_melee_attempt/prior as anything in paused_swings)
		if(world.time >= prior.slow_failed_at + 4 SECONDS || (prior.weapon_ref == current.weapon_ref && prior.intent_type == current.intent_type))
			paused_swings -= prior

/datum/z121_ai_fight/proc/learn_swing_result(datum/z121_melee_attempt/attempt, kind)
	if(!interruptible_swing(outcome_intent) || (kind != "disrupted" && kind != "range" && kind != "blocked"))
		return
	attempt.slow_failed_at = world.time
	if(last_swing_failed(attempt.weapon_ref, attempt.intent_type, attempt))
		clear_slow_pause(attempt)
		LAZYADD(paused_swings, attempt)

/datum/z121_ai_fight/proc/slow_swing_weight(datum/intent/intent)
	if(!interruptible_swing(intent))
		return 1
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	return last_swing_failed(weapon_ref, intent.type) ? 0.7 : 1

// delay 从当前拍算到本击命中，已包括等手、补步、蓄力及前摇。双持第二击还包括首击耗时。
// 不使用选招调用方的假设窗口。抢断、被抓时传入的时限并不能阻止对方还击。
/datum/z121_ai_fight/proc/slow_swing_fits(datum/intent/intent, delay, feint_setup = FALSE, turf/position)
	if(!interruptible_swing(intent))
		return TRUE
	var/turf/origin = position || fighter.loc
	if(evading || warned_turfs[fighter.loc] || warned_turfs[origin] || fighter.pulledby || enemy_attack_pending() || enemy_hand_may_answer())
		note_slow_skip("反击或预警风险")
		return FALSE
	var/needed = CEILING(delay, world.tick_lag) + world.tick_lag
	var/safe_for = 0
	var/observed_at
	if(!feint_setup && counter_window && world.time < counter_window.deadline)
		// 架反和亲眼确认的战技带有原生点击锁定。普通易伤、倒地或仅仅静止均不能提供这个窗口。
		observed_at = counter_window.opened_at
		// 佯攻的两秒追击期间只能依赖最初半秒的原生定身。
		if(counter_window.is_feint)
			safe_for = min(opening_time_left(FALSE), max(0, counter_window.opened_at + 0.5 SECONDS - world.time))
		else if(guard_reply_available() || (special_reply_wave && !pending_special_until) || recovery_intent?.resolve())
			safe_for = opening_time_left(FALSE)
	if(control_until > world.time + safe_for && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE))
		safe_for = control_until - world.time
		observed_at = control_seen_at
	for(var/datum/z121_melee_attempt/prior as anything in paused_swings)
		if(world.time >= prior.slow_failed_at + 4 SECONDS || prior.intent_type != intent.type || prior.weapon_ref?.resolve() != intent.masteritem)
			continue
		// 失败后新观察到的长破绽可以提前重评，旧窗口和勉强赶上的出手不能解除暂停。
		if(isnull(observed_at) || observed_at <= prior.slow_failed_at || safe_for < needed + 0.2 SECONDS)
			note_slow_skip("连续失败暂停")
			return FALSE
	if(safe_for < needed)
		note_slow_skip("安全时间不足")
		return FALSE
	var/list/tiles = impact_tiles(delay, feint_setup = feint_setup)
	if(!length(tiles))
		note_slow_skip("落点不可靠")
		return FALSE
	for(var/turf/tile as anything in tiles)
		var/distance = get_dist(origin, tile)
		if(tile.z != origin.z || distance > intent.reach || range_penalty(intent, distance))
			note_slow_skip("落点不可靠")
			return FALSE
		if(tile == fighter.loc && tile == origin && !intent.cleave)
			continue
		if(!counter_lane_clear(origin, tile, list(intent)))
			note_slow_skip("攻击线受阻")
			return FALSE
	return TRUE
