// 仅有蓄力而没有实际挥击延迟时，原生不会进入可打断状态。
/datum/z121_ai_fight/proc/interruptible_swing(datum/intent/intent)
	return intent?.swingdelay > 0 && (intent.swingdelay_type == SWINGDELAY_CANCEL || intent.swingdelay_type == SWINGDELAY_CANCELSLOW)

// 蓄力松键前可以跟步和取消。挥击开始后原生会等到结算才重新检查 CanReach。
/datum/z121_ai_fight/proc/has_swing_delay(datum/intent/intent)
	return intent?.swingdelay > 0 && !!intent.swingdelay_type

/datum/z121_ai_fight/proc/protected_swing(datum/intent/intent)
	return has_swing_delay(intent) && (interruptible_swing(intent) || intent.swingdelay >= 0.8 SECONDS)

/datum/z121_melee_attempt
	var/slow_failed_at

/datum/z121_late_guard
	var/datum/weakref/weapon_ref
	var/intent_type
	var/seen_at
	var/pause_until = 0

/datum/z121_ai_fight
	var/list/paused_swings
	var/list/late_guards
	var/recap_late_guard_pauses = 0
	var/recap_swing_pauses = 0
	var/control_seen_at
	var/control_until = 0

// 临时举架与普通招架、挥空分开记录。换手后意图实例会重建，按武器实例和招式类型匹配。
/datum/z121_ai_fight/proc/reset_late_guards()
	late_guards = null

/datum/z121_ai_fight/proc/late_guard_record(intent_type, obj/item/weapon)
	var/datum/weakref/weapon_ref = weapon ? WEAKREF(weapon) : null
	for(var/datum/z121_late_guard/entry as anything in late_guards)
		if(world.time >= entry.seen_at + 8 SECONDS)
			late_guards -= entry
		else if(entry.intent_type == intent_type && entry.weapon_ref == weapon_ref)
			return entry

/datum/z121_ai_fight/proc/note_late_guard(datum/intent/intent, obj/item/weapon)
	if(!has_swing_delay(intent) || (weapon && QDELETED(weapon)))
		return
	var/datum/z121_late_guard/entry = late_guard_record(intent.type, weapon)
	if(!entry)
		entry = new
		entry.weapon_ref = weapon ? WEAKREF(weapon) : null
		entry.intent_type = intent.type
		LAZYADD(late_guards, entry)
	else
		entry.pause_until = world.time + 4 SECONDS
		recap_late_guard_pauses++
	entry.seen_at = world.time

// 真实破绽允许首击重评；追加击不能重复预支首击消耗的破绽。原有落点和反击风险仍要检查。
/datum/z121_ai_fight/proc/late_guard_weight(datum/intent/intent, delay, followup = FALSE)
	if(!length(late_guards) || !has_swing_delay(intent))
		return 1
	var/datum/z121_late_guard/entry = late_guard_record(intent.type, intent.masteritem)
	if(!entry)
		return 1
	if(!followup && observed_opening_covers(0))
		return 1
	var/needed = CEILING(delay, world.tick_lag) + world.tick_lag
	if(stable_target_time() >= needed || (control_until >= world.time + needed && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE)))
		return 1
	return world.time < entry.pause_until ? 0 : 0.45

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
		// 按脱距或打断实际发生的时刻计时，长前摇本身不缩短学习期限。
		if(world.time >= (attempt.slow_failed_at || attempt.started_at) + 8 SECONDS)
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
	if(!has_swing_delay(outcome_intent) || (kind != "disrupted" && kind != "range" && kind != "blocked"))
		return
	attempt.slow_failed_at = world.time
	if(last_swing_failed(attempt.weapon_ref, attempt.intent_type, attempt))
		clear_slow_pause(attempt)
		LAZYADD(paused_swings, attempt)
		recap_swing_pauses++

/datum/z121_ai_fight/proc/slow_swing_weight(datum/intent/intent)
	if(!has_swing_delay(intent))
		return 1
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	return last_swing_failed(weapon_ref, intent.type) ? 0.7 : 1

// 玩家即使刚刚停步，也可能在挥击落下前走开。沿用战技的可见出口搜索，
// 只有所有能抵达的格子都能以完整威力命中且不误伤时，才允许在没有定身时挥出慢招。
/datum/z121_ai_fight/proc/swing_covers_exits(datum/intent/intent, turf/origin, needed)
	var/interval = SSfastprocess.wait
	if(!isnull(observed_step_at) && observed_step_interval && world.time - observed_step_at <= max(0.5 SECONDS, observed_step_interval * 1.5))
		interval = min(0.5 SECONDS, observed_step_interval)
	var/steps = 1 + FLOOR(needed / max(interval, world.tick_lag), 1)
	var/list/visible = turn_view()
	var/list/covered = list()
	var/list/intents = list(intent)
	for(var/turf/tile in RANGE_TURFS(intent.reach, origin))
		if(!chase_tile_visible(tile, visible) || tile.density)
			continue
		if((tile == fighter.loc && tile == origin && !intent.cleave) || counter_lane_clear(origin, tile, intents))
			covered += tile
	return exits_within_wave(enemy.loc, steps, covered)

// delay 从当前拍算到本击命中，已包括等手、补步、蓄力及前摇。双持第二击还包括首击耗时。
// 不使用选招调用方的假设窗口。抢断、被抓时传入的时限并不能阻止对方还击。
/datum/z121_ai_fight/proc/slow_swing_fits(datum/intent/intent, delay, feint_setup = FALSE, turf/position, followup = FALSE)
	// 基础两档不会等对手被控制或预判临时架反，实际出手仍复核攻击线、耐力及误伤。
	if(dummy_level?.basic || !has_swing_delay(intent))
		return TRUE
	if(!late_guard_weight(intent, delay, followup))
		note_slow_skip("临时架反暂停")
		return FALSE
	var/protected = protected_swing(intent)
	if(!protected && !length(paused_swings))
		return TRUE
	var/needed = CEILING(delay, world.tick_lag) + world.tick_lag
	var/stable_for = stable_target_time()
	var/observed_at = stable_target_since
	// 缠足能定住落点，但敌人依旧可以还击。分别计算不能走动和不能还手的时长。
	var/safe_for = stable_from_skill ? 0 : stable_for
	if(control_until > world.time && !(enemy.mobility_flags & (MOBILITY_MOVE | MOBILITY_USE)) && enemy.incapacitated(ignore_restraints = TRUE))
		safe_for = max(safe_for, control_until - world.time)
		if(control_until - world.time > stable_for)
			stable_for = control_until - world.time
			observed_at = control_seen_at
	for(var/datum/z121_melee_attempt/prior as anything in paused_swings)
		if(world.time >= prior.slow_failed_at + 4 SECONDS || prior.intent_type != intent.type || prior.weapon_ref != (intent.masteritem ? WEAKREF(intent.masteritem) : null))
			continue
		// 只有失败之后新确认的稳定控制才能提前解除暂停。
		if(isnull(observed_at) || observed_at <= prior.slow_failed_at || stable_for < needed + 0.2 SECONDS)
			note_slow_skip("连续失败暂停")
			return FALSE
	if(!protected)
		return TRUE
	var/turf/origin = position || fighter.loc
	if(evading || warned_turfs[fighter.loc] || warned_turfs[origin] || fighter.pulledby || enemy_attack_pending() || enemy_hand_may_answer())
		note_slow_skip("反击或预警风险")
		return FALSE
	if(stable_for > 0 && stable_for < needed)
		note_slow_skip("控制剩余时间不足")
		return FALSE
	if(interruptible_swing(intent) || intent.swingdelay_type == SWINGDELAY_PENALTY)
		// 已确认的收招最多保证不受反击，不能当作禁止对方移动。
		if(!feint_setup && counter_window && world.time < counter_window.deadline)
			if(counter_window.is_feint)
				safe_for = max(safe_for, min(opening_time_left(FALSE), max(0, counter_window.opened_at + 0.5 SECONDS - world.time)))
			else if(guard_reply_available() || (special_reply_wave && !pending_special_until) || recovery_intent?.resolve())
				safe_for = max(safe_for, opening_time_left(FALSE))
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
	if(stable_for < needed && enemy_has_controls() && !swing_covers_exits(intent, origin, needed))
		note_slow_skip("对手有时间脱离射程")
		return FALSE
	return TRUE
