// 一次可见收招或架反只记一次转化。攻击前摇可能跨过窗口结束，实际出手保存当时的窗口。
/datum/z121_counter_window
	var/opened_at
	var/deadline
	var/checked = FALSE
	var/evaluated_at
	var/attacked = FALSE
	var/wounded = FALSE

/datum/z121_ai_fight
	var/datum/z121_counter_window/counter_window
	var/counter_wake_revision = 0
	var/counter_wake_timer
	var/counter_waiting_for_turn = FALSE
	var/last_counter_turn_at
	var/recap_counter_windows = 0
	var/recap_counter_attacked = 0
	var/recap_counter_wounded = 0

/datum/z121_melee_attempt
	var/datum/z121_counter_window/counter_window
	var/applying_damage = FALSE

/datum/z121_ai_fight/proc/close_counter_window()
	// 同拍排队的唤醒以及已到期、正待调度的计时器也必须失效。
	counter_wake_revision++
	counter_waiting_for_turn = FALSE
	if(counter_wake_timer)
		deltimer(counter_wake_timer)
		counter_wake_timer = null
	if(counter_window)
		counter_window.deadline = 0

/datum/z121_ai_fight/proc/record_counter_window()
	if(enemy_opening_until <= world.time)
		return
	// 同拍的双持动作和同一击的多个原生通知，描述的是同一次可利用的空当。
	var/reuse = counter_window && (world.time < counter_window.deadline || counter_window.opened_at == world.time)
	close_counter_window()
	if(!reuse)
		counter_window = new
		counter_window.opened_at = world.time
		recap_counter_windows++
	counter_window.deadline = enemy_opening_until
	if(!counter_window.checked && !counter_window.attacked)
		// 等敌方本次攻击调用栈结算完毕，再读取双方的实际冷却。
		INVOKE_ASYNC(src, PROC_REF(check_counter_wake), counter_wake_revision, TRUE)

/datum/z121_ai_fight/proc/resume_counter_wake()
	if(counter_waiting_for_turn && !QDELETED(src))
		counter_waiting_for_turn = FALSE
		INVOKE_ASYNC(src, PROC_REF(check_counter_wake), counter_wake_revision, TRUE)

/datum/z121_ai_fight/proc/counter_hand_ready_at()
	var/hand = fighter.active_hand_index
	var/ready_at = (hand == 1 ? fighter.next_lmove : fighter.next_rmove)
	if(pressed_intent)
		if(player.charging && player.chargedprog < 100)
			ready_at = max(ready_at, player.charge_start_time + pressed_intent.get_chargetime())
	else
		if(!usable_melee_index(hand))
			ready_at = INFINITY
		var/side_ready_at = (hand == 1 ? fighter.next_rmove : fighter.next_lmove)
		if(ready_at > max(world.time, side_ready_at) && last_offhand_opening != enemy_opening_until)
			// 短副手够不到敌人、不能换手或出手赶不上破绽时，把唤醒留到主手就绪。
			var/opening = opening_time_left()
			if(counter_plan(opening, defense_reserve(opening), swapping = TRUE, other_hand_ready = enemy_hand_may_answer()))
				ready_at = side_ready_at
	// 分手和共享冷却取等号即可，ClickOn 则要求 world.time 严格大于 next_click。
	var/click_at = world.time + FLOOR(fighter.next_click - world.time, world.tick_lag) + world.tick_lag
	return max(ready_at, click_at, fighter.next_move, special_recovery_until)

/datum/z121_ai_fight/proc/check_counter_wake(revision, after_signal = FALSE)
	if(after_signal)
		sleep(0)
	if(QDELETED(src) || revision != counter_wake_revision)
		return
	counter_wake_timer = null
	if(!counter_window || counter_window.checked || counter_window.attacked || world.time >= counter_window.deadline || !validate() || !fighter.cmode || world.time < feint_opening_until || !opening_time_left())
		return
	if(busy)
		counter_waiting_for_turn = TRUE
		return
	var/ready_at = counter_hand_ready_at()
	if(ready_at >= counter_window.deadline)
		return
	if(ready_at > world.time)
		var/delay = CEILING(ready_at - world.time, world.tick_lag)
		if(world.time + delay < counter_window.deadline)
			counter_wake_timer = addtimer(CALLBACK(src, PROC_REF(check_counter_wake), revision), delay, TIMER_STOPPABLE)
		return
	counter_window.checked = TRUE
	if(counter_window.evaluated_at == world.time || evading || moving || react_to_warnings())
		return
	if(QDELETED(src) || revision != counter_wake_revision || busy || !validate() || !fighter.cmode || world.time >= counter_window.deadline)
		return
	busy = TRUE
	last_counter_turn_at = world.time
	// 只提前一次正常决策，原有的避险、持架、取回武器及换盾仍享有相同优先级。
	take_turn()
