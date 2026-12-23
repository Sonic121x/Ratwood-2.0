#define Z121_COUNTER_WAIT_LIMIT (0.2 SECONDS)

// 一次可见收招只记一次转化。前摇及多段命中可以跨过窗口结束，出手时保存所属窗口。
/datum/z121_counter_window
	var/opened_at
	var/deadline
	var/is_feint = FALSE
	var/rechecked_swap = FALSE
	var/parry_broken = FALSE
	var/attacked = FALSE
	var/wounded = FALSE
	var/feasible = FALSE
	var/needs_approach = FALSE
	var/wear_step_only = FALSE
	var/pursuing = FALSE
	var/datum/weakref/resolved_swing
	var/method = "立即"
	var/miss_reason = "未找到可靠攻击"
	// 补步和主动等待共用一次机会，不保存选中的招式或攻击目标。
	var/setup_spent = FALSE
	var/wait_until
	var/turf/wait_origin
	var/turf/wait_target
	var/datum/intent/wait_main
	var/datum/intent/wait_side

/datum/z121_ai_fight
	var/datum/z121_counter_window/counter_window
	var/datum/z121_counter_window/charged_reply
	var/offhand_reply_active = FALSE
	var/counter_wake_revision = 0
	var/counter_wake_timer
	var/counter_wake_at
	var/counter_waiting_for_turn = FALSE
	/// 常规轮次、反击和战技结算唤醒共用，同一拍只进入一次战斗决策。
	var/last_combat_turn_at
	var/recap_counter_windows = 0
	var/recap_counter_feasible = 0
	var/recap_counter_chases = 0
	var/recap_counter_attacked = 0
	var/recap_counter_wounded = 0
	var/recap_broken_windows = 0
	var/recap_broken_attacks = 0
	var/recap_broken_hits = 0

/datum/z121_melee_attempt
	var/datum/z121_counter_window/counter_window
	var/applying_damage = FALSE

/datum/z121_ai_fight/proc/counter_break_recap()
	return "反击窗口（按首次观察分类）　确认破防 [recap_broken_windows] 次，出手 [recap_broken_attacks] 次，命中 [recap_broken_hits] 次。普通收招 [recap_counter_windows - recap_broken_windows] 次，出手 [recap_counter_attacked - recap_broken_attacks] 次，命中 [recap_counter_hits - recap_broken_hits] 次。"

// 只把窗口内实际开始的首个动作归为反击，后续命中沿用出手时的凭据。
/datum/z121_ai_fight/proc/pending_counter()
	if(counter_window && !counter_window.attacked && !counter_window.pursuing && world.time < counter_window.deadline && opening_time_left())
		return counter_window

/datum/z121_ai_fight/proc/mark_counter_feasible(datum/z121_counter_window/window)
	if(window && !window.feasible)
		window.feasible = TRUE
		recap_counter_feasible++

// 保留可见收招的截止时间给普通追击。换回普通选招后，原窗口不能再补步、唤醒或认领攻击。
/datum/z121_ai_fight/proc/give_up_counter_for_chase(pressing = FALSE)
	var/datum/z121_counter_window/window = pending_counter()
	if(!window || (!pressing && !window.needs_approach))
		return FALSE
	interrupt_counter_setup()
	window.pursuing = TRUE
	counter_ready = FALSE
	if(window.needs_approach)
		recap_counter_chases++
	return TRUE

/datum/z121_ai_fight/proc/cancel_counter_wake()
	counter_wake_revision++
	counter_waiting_for_turn = FALSE
	if(counter_wake_timer)
		deltimer(counter_wake_timer)
		counter_wake_timer = null
	counter_wake_at = null

/datum/z121_ai_fight/proc/interrupt_counter_setup(reason)
	cancel_counter_wake()
	if(counter_window && !counter_window.attacked && !counter_window.pursuing)
		counter_window.wait_until = null
		if(reason && world.time < counter_window.deadline)
			counter_window.miss_reason = reason

/datum/z121_ai_fight/proc/close_counter_window(reason)
	interrupt_counter_setup(reason)
	if(!counter_window)
		return
	if(counter_window.is_feint)
		var/datum/status_effect/effect = own_feint_effect?.resolve()
		if(effect)
			UnregisterSignal(effect, COMSIG_QDELETING)
	finish_counter_recap(counter_window)
	counter_window = null

/datum/z121_ai_fight/proc/cancel_feint_wake()
	SIGNAL_HANDLER
	if(counter_window?.is_feint)
		close_counter_window("破绽消失")

/datum/z121_ai_fight/proc/record_counter_window(is_feint = FALSE, melee_resolved = FALSE)
	if(!pilot_can_act() || dummy_level?.basic || enemy_opening_until <= world.time)
		return
	// 同一击的多个原生通知和同拍双持动作只刷新截止时间，不重置准备次数。
	var/reuse = counter_window && !is_feint && !counter_window.is_feint && (world.time < counter_window.deadline || counter_window.opened_at == world.time)
	if(!reuse)
		close_counter_window()
		counter_window = new
		counter_window.is_feint = is_feint
		counter_window.opened_at = world.time
		// 后续同拍通知和追加击复用这次分类。真正选招时仍按当前防守状态重估。
		counter_window.parry_broken = confirmed_parry_break()
		if(counter_window.parry_broken)
			recap_broken_windows++
		if(releasing && fighter.swing_state && fighter.is_swinging())
			counter_window.miss_reason = "已有挥击未结算"
		recap_counter_windows++
	counter_window.deadline = enemy_opening_until
	if(melee_resolved || guard_reply_available())
		var/datum/status_effect/swingdelay/swing = enemy.is_swinging()
		if(istype(swing) && !enemy.swing_state)
			counter_window.resolved_swing = WEAKREF(swing)
	request_counter_turn()

// 先等当前攻击调用栈结算。若移动可先于攻击就绪，允许在冷却期间利用这次决策补步。
/datum/z121_ai_fight/proc/request_counter_turn()
	if(!pilot_can_act() || !counter_window || counter_window.attacked || counter_window.pursuing || world.time >= counter_window.deadline)
		return
	cancel_counter_wake()
	INVOKE_ASYNC(src, PROC_REF(check_counter_wake), counter_wake_revision, TRUE)

/datum/z121_ai_fight/proc/resume_counter_wake()
	if(counter_waiting_for_turn && !QDELETED(src))
		counter_waiting_for_turn = FALSE
		request_counter_turn()

/datum/z121_ai_fight/proc/schedule_counter_wake(ready_at)
	if(!counter_window || counter_window.attacked || counter_window.pursuing)
		return
	var/delay = max(world.tick_lag, CEILING(ready_at - world.time, world.tick_lag))
	var/next_at = world.time + delay
	if(next_at >= counter_window.deadline || (counter_wake_timer && counter_wake_at <= next_at))
		return
	cancel_counter_wake()
	counter_wake_at = next_at
	counter_wake_timer = addtimer(CALLBACK(src, PROC_REF(check_counter_wake), counter_wake_revision), delay, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/check_counter_wake(revision, after_signal = FALSE)
	if(after_signal)
		sleep(0)
	if(QDELETED(src) || revision != counter_wake_revision)
		return
	counter_wake_timer = null
	counter_wake_at = null
	if(!counter_window || counter_window.attacked || counter_window.pursuing || !validate() || !fighter.cmode)
		return
	if(world.time >= counter_window.deadline || !opening_time_left())
		close_counter_window()
		return
	if(busy || moving || evading)
		counter_waiting_for_turn = TRUE
		return
	if(last_combat_turn_at == world.time || (counter_window.is_feint && counter_window.opened_at == world.time))
		// 常规轮次若已处理同一计时器则不用再唤醒。新信号仍可在下一拍抢到机会。
		if(after_signal)
			schedule_counter_wake(world.time + world.tick_lag)
		return
	if(react_to_warnings())
		return
	if(QDELETED(src) || revision != counter_wake_revision || busy || moving || evading || last_combat_turn_at == world.time || !validate() || !fighter.cmode)
		return
	turn_control_revision = control_revision
	busy = TRUE
	take_turn("counter")

// 移动冷却限制下一步，不阻止已经能打到的手。原生 ClickOn 要求严格晚于 next_click。
/datum/z121_ai_fight/proc/counter_hand_ready_at(hand)
	var/hand_at = hand == 1 ? fighter.next_lmove : fighter.next_rmove
	var/click_at = world.time + FLOOR(fighter.next_click - world.time, world.tick_lag) + world.tick_lag
	var/ready_at = max(world.time, hand_at, fighter.next_move, click_at, special_recovery_until)
	return world.time + CEILING(ready_at - world.time, world.tick_lag)

/datum/z121_ai_fight/proc/counter_strike_reliable(list/plan)
	return plan && !plan["gap"] && !plan["utility"] && !plan["uncertain"] && !plan["armor_stops"] && !plan["weak_point"] && plan["score"] > 0

// 线路、时限、耐力和误伤要求不变。弱点实伤概率不足一半或仅有控制收益时作为备选。
/datum/z121_ai_fight/proc/counter_backup(list/plan)
	return plan && !plan["gap"] && !plan["utility"] && !plan["uncertain"] && plan["score"] > 0 && (plan["weak_point"] || plan["hobble_value"] > 0 || plan["control_followup"])

// 先比较稳定直伤。若唯一可穿透的战技收招过于危险，再从同一落点重选备选攻击。
/datum/z121_ai_fight/proc/counter_choice(list/options, preview = FALSE, turf/position)
	var/list/direct = list()
	var/list/backup = list()
	for(var/list/option as anything in options)
		// 门槛同普通进攻。高频招架下，可被挡的直伤仍应与可靠控场及弱点攻击比较。
		if(secure_strike(option) || ((option["stationary_special"] || option["control_followup"]) && valuable_art(option)))
			direct += list(option)
		else if(counter_strike_reliable(option) || counter_backup(option) || option["stationary_special"])
			backup += list(option)
	// 把头部备选加入同一次安全复核，危险战技折价后仍有原地快攻可选。
	if(construct_policy == /datum/species/construct/metal && length(direct))
		for(var/list/option as anything in backup)
			if(option["head_weak"] && !option["parry_risk"])
				direct += list(option)
	var/list/choice = choose_safe_attack(direct, preview = preview, position = position)
	if(!length(backup) || (choice && (!choice["try_sidestep"] || choice["fallback"])))
		return choice
	return choose_safe_attack(backup, preview = preview, position = position) || choice

/datum/z121_ai_fight/proc/counter_setup_valid()
	var/datum/z121_counter_window/window = counter_window
	return window && window.wait_origin == fighter.loc && window.wait_target == enemy.loc && window.wait_main == fighter.a_intent && window.wait_side == fighter.o_intent

/datum/z121_ai_fight/proc/prepare_counter_turn(method, ready_at)
	var/datum/z121_counter_window/window = counter_window
	window.setup_spent = TRUE
	window.method = method
	window.wait_origin = fighter.loc
	window.wait_target = enemy.loc
	window.wait_main = fighter.a_intent
	window.wait_side = fighter.o_intent
	window.wait_until = ready_at
	schedule_counter_wake(ready_at)

// 只检查最终差一步的候选。目标的预测落点、顺势劈、双持第二击均从这一格重新计算。
/datum/z121_ai_fight/proc/counter_step_plan(opening, reserve, special_delay)
	if(opening <= world.tick_lag || !can_walk_for_combat() || moving || evading || fighter.pulling || fighter.pulledby || fighter.confused || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND))
		return
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/distance = get_dist(origin, target)
	if(distance <= 1 && origin.Adjacent(target, enemy, fighter) && isnull(observed_step_at))
		return
	var/list/impacts = possible_weapon_impacts()
	var/list/visible = turn_view()
	var/list/options = list()
	var/list/backups = list()
	var/list/ratings = turn_ratings()
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!step || get_dist(step, target) > distance || !engagement_step(origin, step, target, visible))
			continue
		var/ready_in = evasion_step_interval(origin, direction)
		if(forecast_exit_steps(step, impacts, ready_in) == INFINITY)
			continue
		var/has_exit = FALSE
		for(var/exit_dir in GLOB.cardinals)
			var/turf/exit_tile = get_step(step, exit_dir)
			if(safe_footwork_step(step, exit_tile))
				has_exit = TRUE
				break
		if(!has_exit)
			continue
		var/risk = step_exposure(origin, step, impacts)
		var/list/step_options = list()
		for(var/swapping in list(FALSE, TRUE))
			if(swapping && last_offhand_opening == counter_window)
				continue
			var/list/choices = counter_plans(opening, reserve, swapping, ratings, world.tick_lag, require_contact = TRUE, position = step, allow_shield_strike = TRUE)
			for(var/list/plan as anything in choices)
				if(counter_strike_reliable(plan) || counter_backup(plan))
					step_options += list(plan)
				else if(plan["quick_wear"] && !plan["uncertain"])
					counter_window.wear_step_only = TRUE
		if(special_delay < opening)
			for(var/list/plan as anything in weapon_special_plans(reserve, opening, max(world.tick_lag, special_delay), counter_position = step))
				if(counter_strike_reliable(plan) || counter_backup(plan))
					step_options += list(plan)
		var/list/choice = counter_choice(step_options, preview = TRUE, position = step)
		if(choice?["try_sidestep"])
			choice = choice["fallback"]
		if(choice)
			choice["step"] = step
			choice["score"] *= 1 / (1 + risk / 24)
			if(counter_strike_reliable(choice))
				options += list(choice)
			else
				backups += list(choice)
	var/list/plans = length(options) ? compare_head_options(backups, options) : backups
	return istype(fighter.get_inactive_held_item(), /obj/item/rogueweapon/shield) ? pressure_choice(plans) : best_attack_plan(plans)

// 无合法选项时按能观察到的阻碍记录原因。真正就绪前允许再唤醒，不预支任何一次出手。
/datum/z121_ai_fight/proc/counter_obstacle(opening, reserve, datum/z121_counter_window/window, resting = FALSE)
	var/in_range = FALSE
	var/clear = FALSE
	var/affordable = FALSE
	var/reserved = FALSE
	var/poor_range = FALSE
	var/short_control = FALSE
	var/has_immediate = FALSE
	var/stable = stable_target_time()
	var/distance = get_dist(fighter, enemy)
	var/max_reach = 0
	for(var/swapping in list(FALSE, TRUE))
		if(resting && swapping)
			break
		var/obj/item/weapon = swapping ? fighter.get_inactive_held_item() : fighter.get_active_held_item()
		if(swapping && (!weapon || weapon.wielded || (istype(weapon, /obj/item/rogueweapon/shield) && !shield_strike_ready())))
			continue
		var/list/intents = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
		for(var/datum/intent/intent as anything in intents)
			if(!usable_attack_intent(intent, weapon, swapping, FALSE))
				continue
			max_reach = max(max_reach, intent.reach)
			if(distance > intent.reach)
				continue
			in_range = TRUE
			if(distance && !attack_lane_clear(fighter.loc, enemy.loc, intent))
				continue
			clear = TRUE
			if(range_penalty(intent, distance))
				poor_range = TRUE
				continue
			if(resting)
				var/datum/intent/paired = planned_paired_intent(weapon, swapping)
				if(attack_windup(intent) || (paired && attack_windup(paired)))
					continue
				has_immediate = TRUE
			var/cost = next_attack_cost(intent, weapon, swapping)
			if(can_spend_stamina(cost, reserve))
				affordable = TRUE
				if(resting)
					return "主动回气"
				if(stable && protected_swing(intent) && attack_windup(intent) + world.tick_lag > stable)
					short_control = TRUE
					continue
				if(attack_windup(intent) < opening)
					return protected_swing(intent) ? "无法确认挥击落点" : "无法可靠命中"
			else if(can_spend_stamina(cost, 0))
				reserved = TRUE
	if(!clear)
		if(window)
			window.needs_approach = TRUE
			if(window.wear_step_only)
				return "补步后仅可磨甲"
		if(max_reach && distance > max_reach + 1)
			return "距离不足（超过一步）"
		return in_range ? "攻击线受阻" : "距离不足"
	if(short_control)
		return "控制剩余时间不足"
	if(poor_range && !affordable && !has_immediate)
		return "不在有效距离"
	if(resting && !has_immediate)
		return "回气时无即时攻击"
	if(!affordable && reserved)
		return "保留防御耐力"
	return affordable ? "破绽时间不足" : "耐力不足"

// 预选只保存本轮可用的方案。主动等待最多 0.2 秒，期间的高频决策不会重置额度。
/datum/z121_ai_fight/proc/choose_counter_reply(opening, reserve, other_hand_ready, pressing = FALSE)
	var/datum/z121_counter_window/window = counter_window
	window.needs_approach = FALSE
	window.wear_step_only = FALSE
	if(pressing && window.wait_until)
		interrupt_counter_setup()
	if(window.wait_until)
		if(!counter_setup_valid())
			interrupt_counter_setup("位置或装备变化")
		else if(world.time < window.wait_until)
			schedule_counter_wake(window.wait_until)
			return list("preparing" = TRUE)
		window.wait_until = null
	cancel_counter_wake()
	var/list/now = list()
	var/list/later = list()
	var/list/wear = list()
	var/list/ratings = turn_ratings()
	var/next_ready = INFINITY
	var/step_special_delay = INFINITY
	var/blocked_by_armor = FALSE
	var/wear_cooling = FALSE
	var/can_prepare = !pressing && !window.setup_spent && !other_hand_ready && !fighter.doing && !fighter.pulledby && !fighter.is_swinging()
	for(var/swapping in list(FALSE, TRUE))
		if(swapping && last_offhand_opening == counter_window)
			continue
		var/list/options = counter_plans(opening, reserve, swapping, ratings, other_hand_ready = other_hand_ready, require_contact = TRUE, position = fighter.loc, allow_shield_strike = TRUE)
		for(var/list/option as anything in options)
			if(!counter_strike_reliable(option) && !counter_backup(option))
				if(option["armor_stops"])
					blocked_by_armor = TRUE
					if(!dummy_level && option["quick_wear"] && option["start_delay"] && !option["uncertain"])
						wear_cooling = TRUE
						// 佯攻占用了公共冷却。已确认破绽时保留原地快攻唤醒，不为普通收招等待磨甲。
						if(window.is_feint && !window.setup_spent && own_feint_active() && option["start_delay"] < opening)
							next_ready = min(next_ready, world.time + option["start_delay"])
					if(option["quick_wear"] && !option["start_delay"] && !option["uncertain"] && !enemy_attack_pending())
						if(!window.setup_spent || (window.is_feint && window.method == "等待" && own_feint_active()))
							wear += list(option)
						else if(window.method == "补步")
							window.wear_step_only = TRUE
				continue
			var/delay = option["start_delay"]
			if(!delay)
				now += list(option)
			else
				next_ready = min(next_ready, world.time + delay)
				if(can_prepare && delay <= Z121_COUNTER_WAIT_LIMIT)
					later += list(option)
	if(!other_hand_ready && !fighter.doing && !fighter.is_swinging())
		var/datum/status_effect/cooldown = fighter.has_status_effect(/datum/status_effect/debuff/specialcd)
		var/ready_at = max(counter_hand_ready_at(fighter.active_hand_index), next_special_check, cooldown?.duration)
		var/delay = CEILING(ready_at - world.time, world.tick_lag)
		if(cooldown && delay <= 0)
			delay = world.tick_lag
		if(delay < opening)
			step_special_delay = delay
			// 只为当场能施放的战技比较站桩收益。等待和补步仍严格按原反击窗口预演。
			var/turf/cast_position = (!delay && stationary_attack_window()) ? null : fighter.loc
			for(var/list/option as anything in weapon_special_plans(reserve, opening, delay, counter_position = cast_position))
				if((!option["stationary_special"] && !counter_strike_reliable(option) && !counter_backup(option)) || delay + option["windup"] >= opening)
					continue
				if(counter_strike_reliable(option))
					step_special_delay = INFINITY
				if(!delay)
					now += list(option)
				else
					next_ready = min(next_ready, world.time + delay)
					if(can_prepare && delay <= Z121_COUNTER_WAIT_LIMIT)
						later += list(option)
	var/list/direct = counter_choice(now)
	if(stationary_active && hand_ready() && !other_hand_ready)
		note_stationary_decision(direct, now)
	var/list/immediate = direct?["try_sidestep"] ? direct["fallback"] : direct
	if(!dummy_level && !direct?["try_sidestep"] && secure_strike(immediate))
		mark_counter_feasible(window)
		return remember_attack_choice(immediate, now)
	// 盾牌重招即便有控制价值，也要和能当场磨甲的主手或普通盾击比较。
	// 站桩战技若只能磨甲，仍须胜过现成的快攻。等待或补步不为磨甲放宽。
	if(length(wear) && immediate?["armor_stops"] && ((immediate["shield_strike"] && (dummy_level || !counter_backup(immediate))) || (immediate["special"] && !valuable_art(immediate))))
		immediate = pressure_choice(wear + list(immediate))
		now += wear
	var/list/deferred = counter_choice(later, preview = TRUE)
	if(deferred?["try_sidestep"])
		deferred = deferred["fallback"]
	// 已有当拍出手时，等待方案必须在扣除时间代价后仍明显胜出。
	if(deferred && immediate && immediate["score"] < deferred["score"] * 0.9 && !(deferred["shield_strike"] && !immediate["shield_strike"] && counter_strike_reliable(immediate)))
		if(counter_strike_reliable(deferred) || !counter_strike_reliable(immediate) || stronger_head_choice(deferred, immediate))
			immediate = deferred
	if(can_prepare && world.time >= movement_ready_at() && !enemy_attack_pending())
		var/list/step_plan = counter_step_plan(opening, reserve, step_special_delay)
		if(step_plan)
			// 两个位置都能出手时，不为低概率弱点放弃原地即将就绪的稳定直伤。
			var/list/here = immediate || deferred
			var/step_direct = counter_strike_reliable(step_plan)
			var/here_direct = counter_strike_reliable(here)
			var/prefer_step = !here
			if(here && step_plan["start_delay"] <= Z121_COUNTER_WAIT_LIMIT)
				if(step_direct != here_direct)
					prefer_step = step_direct
					if(construct_policy == /datum/species/construct/metal)
						prefer_step = step_direct ? !stronger_head_choice(here, step_plan) : stronger_head_choice(step_plan, here)
				else if(here["shield_strike"] || step_plan["shield_strike"])
					prefer_step = pressure_choice(list(here, step_plan)) == step_plan
				else
					prefer_step = best_attack_plan(list(here, step_plan)) == step_plan
			if(prefer_step)
				mark_counter_feasible(window)
				return step_plan
	// 仅比较收益时才解包备用招式。原地方案未被补步或短等替代时，仍须先尝试避开预警。
	if(direct?["try_sidestep"] && immediate == direct["fallback"])
		return direct
	if(immediate)
		mark_counter_feasible(window)
		return remember_attack_choice(immediate, immediate == deferred ? later : now)
	// 确认没有当前、短等或补步直伤时才磨甲，不为磨甲单独等手或追步。
	if(length(wear) && !dummy_level && deferred)
		// 眼前只有磨甲，短等能打弱点或施加控制。沿用同一窗口的一次准备额度。
		mark_counter_feasible(window)
		return remember_attack_choice(deferred, later)
	if(length(wear) && (!deferred || !counter_strike_reliable(deferred)))
		var/list/quick = pressure_choice(wear)
		if(quick)
			mark_counter_feasible(window)
			return remember_attack_choice(quick, wear)
	if(next_ready < INFINITY)
		window.miss_reason = "冷却未结束"
		schedule_counter_wake(next_ready)
	else if(wear_cooling && !window.wear_step_only)
		// 选区确有损耗，当前手却尚未恢复。不为纯磨甲预约一次反击。
		window.miss_reason = "磨甲快攻尚在冷却"
	else if(blocked_by_armor)
		window.miss_reason = window.wear_step_only ? "补步后仅可磨甲" : "预计护甲吸收"
	else
		window.miss_reason = counter_obstacle(opening, reserve, window)
		if(!window.needs_approach && counter_hand_ready_at(fighter.active_hand_index) >= world.time + opening)
			window.miss_reason = "冷却未结束"
	if(can_prepare && window.needs_approach && movement_ready_at() > world.time && movement_ready_at() + world.tick_lag < world.time + opening)
		schedule_counter_wake(movement_ready_at())
	// 双手都在冷却时没有放弃任何出手机会，不消耗本窗口主动等待或补步的额度。
	if((next_ready < INFINITY || window.needs_approach) && counter_wake_timer)
		return list("preparing" = TRUE)
	return null

// 手部尚在冷却不代表脚步也在冷却。真实破绽、能兑现的反击和已经选定的补步不让位。
/datum/z121_ai_fight/proc/counter_can_yield_step(list/plan)
	if(!counter_window || counter_window.is_feint || counter_window.parry_broken || guard_reply_available() || bind_opening())
		return FALSE
	if(!plan || plan["preparing"])
		return TRUE
	return !plan["step"] && !plan["control_followup"] && plan["armor_stops"] && !counter_backup(plan)

// 先执行一次准备动作。移动可能触发预警、强制位移或结束会话，不能带着原方案继续出手。
/datum/z121_ai_fight/proc/prepare_counter_reply(list/plan)
	if(plan["preparing"])
		return TRUE
	var/datum/z121_counter_window/window = counter_window
	var/turf/step = plan["step"]
	if(step)
		stop_short_chase()
		if(!validate() || counter_window != window || evading || react_to_warnings() || world.time >= window.deadline || world.time < movement_ready_at())
			return TRUE
		window.setup_spent = TRUE
		window.miss_reason = "反击补步受阻"
		if(!can_step(step) || !safe_footwork_step(fighter.loc, step) || !move_one(step, purpose = "反击补步"))
			return TRUE
		path = null
		repath_at = 0
		blocked_since = null
		if(validate() && counter_window == window && fighter.loc == step && !react_to_warnings() && !evading)
			window.miss_reason = "补步后窗口已过"
			prepare_counter_turn("补步", world.time + world.tick_lag)
		return TRUE
	if(plan["start_delay"])
		window.miss_reason = "冷却未结束"
		prepare_counter_turn("等待", world.time + plan["start_delay"])
		return TRUE
	return FALSE

#undef Z121_COUNTER_WAIT_LIMIT
