/datum/fillet_match
	var/obj/structure/five_finger_fillet_table/table
	var/list/seats
	var/stage = "lobby"
	var/solo = TRUE
	var/mode = "keyboard"
	var/best_of = 3
	var/generation = 1
	var/round_number = 1
	var/first = 1
	var/active = 0
	var/winner = 0
	var/notice = ""
	var/sequence = ""
	var/turn_start = 0
	var/received = 0
	var/last_ms = -FILLET_MIN_GAP_MS
	var/locked_until = 0
	var/last_target = 0
	var/last_miss = FALSE
	var/timer

/datum/fillet_match/New(obj/structure/five_finger_fillet_table/board)
	. = ..()
	table = board
	seats = list(new /datum/fillet_seat, new /datum/fillet_seat)

/datum/fillet_match/Destroy()
	stop_timer()
	for(var/datum/fillet_seat/seat as anything in seats)
		unseat(seat)
	QDEL_LIST(seats)
	table = null
	return ..()

/datum/fillet_match/proc/reset_turn()
	turn_start = 0
	received = 0
	last_ms = -FILLET_MIN_GAP_MS
	locked_until = 0
	last_target = 0
	last_miss = FALSE
	generation++

/datum/fillet_match/proc/back_to_lobby()
	stage = "lobby"
	notice = ""
	sequence = ""
	round_number = 1
	first = 1
	active = 0
	winner = 0
	for(var/datum/fillet_seat/seat as anything in seats)
		seat.wins = 0
		seat.reset_score()
	reset_turn()

/datum/fillet_match/proc/configure(key, value)
	switch(key)
		if("solo")
			var/datum/fillet_seat/guest = seats[2]
			if(!(value in list(0, 1)) || (value && guest.player))
				return FALSE
			solo = value
		if("bestOf")
			if(!(value in list(1, 3, 5)))
				return FALSE
			best_of = value
		if("mode")
			if(!(value in list("keyboard", "mouse")))
				return FALSE
			mode = value
		else
			return FALSE
	generation++
	return TRUE

/datum/fillet_match/proc/can_start()
	var/datum/fillet_seat/guest = seats[2]
	return stage == "lobby" && host_present() && (solo || !!guest.player)

/datum/fillet_match/proc/new_round()
	// 双方从同一串的开头开始。每次命中才推进，失误后仍需完成原来的提示。
	var/list/targets = list()
	var/previous = 0
	for(var/i in 1 to FILLET_MAX_INPUTS)
		var/target = rand(1, previous ? 3 : 4)
		if(previous && target >= previous)
			target++
		targets += "[target]"
		previous = target
	sequence = jointext(targets, "")
	for(var/datum/fillet_seat/seat as anything in seats)
		seat.reset_score()
	stage = "ready"
	active = first
	reset_turn()

/datum/fillet_match/proc/start_turn()
	stage = "play"
	notice = ""
	turn_start = world.time + 2 SECONDS
	generation++

/datum/fillet_match/proc/elapsed_ms()
	return round((world.time - turn_start) * 100)

/datum/fillet_match/proc/finish_turn()
	if(stage != "play")
		return
	var/datum/fillet_seat/current = seats[active]
	if(solo)
		save_best(current)
		winner = active
		notice = "挑战结束，命中 [current.score] 次，失误 [current.misses] 次。"
	else if(active == first)
		notice = "[current.player.name] 命中 [current.score] 次，轮到另一位玩家了。"
		stage = "ready"
		active = 3 - first
		reset_turn()
		return
	else
		var/datum/fillet_seat/other = seats[first]
		if(current.score == other.score)
			notice = "双方各命中 [current.score] 次，本局平手，交换先手重赛。"
		else
			var/side = current.score > other.score ? active : first
			var/datum/fillet_seat/victor = seats[side]
			victor.wins++
			notice = "[victor.player.name] 以 [victor.score] 比 [min(current.score, other.score)] 赢下第 [round_number] 局。"
			if(victor.wins * 2 > best_of)
				winner = side
			else
				round_number++
		if(!winner)
			first = 3 - first
			new_round()
			return
	stage = "end"
	active = 0
	sequence = ""
	locked_until = 0
	generation++

/datum/fillet_match/proc/schedule()
	if(!timer && host_present())
		timer = addtimer(CALLBACK(src, PROC_REF(tick)), 4, TIMER_STOPPABLE)

/datum/fillet_match/proc/stop_timer()
	if(timer)
		deltimer(timer)
		timer = null

/datum/fillet_match/proc/tick()
	timer = null
	if(QDELETED(table))
		return
	var/before = generation
	check_seats()
	if(stage == "play" && elapsed_ms() > FILLET_TURN_MS + FILLET_GRACE_MS)
		finish_turn()
	if(before != generation || stage == "play")
		SStgui.update_uis(table)
	schedule()
