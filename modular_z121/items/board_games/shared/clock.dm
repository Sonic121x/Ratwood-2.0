/datum/bg_match/proc/set_clock(value)
	switch(value)
		if("none")
			base_time = 0
			increment = 0
		if("blitz")
			base_time = 3 MINUTES
			increment = 2 SECONDS
		if("fast")
			base_time = 5 MINUTES
			increment = 5 SECONDS
		if("standard")
			base_time = 15 MINUTES
			increment = 10 SECONDS
		if("casual")
			base_time = 30 MINUTES
			increment = 15 SECONDS
		else
			return FALSE
	clock_mode = value
	return TRUE

/datum/bg_match/proc/time_left(side)
	var/datum/bg_seat/player = seats[side]
	if(base_time && stage == "play" && !paused && turn == side)
		return max(0, player.remaining - (world.time - turn_start))
	return player.remaining

/datum/bg_match/proc/freeze_clock()
	var/datum/bg_seat/player = seats[turn]
	player.remaining = time_left(turn)
	turn_start = world.time

/datum/bg_match/proc/expired()
	if(!base_time || stage != "play" || paused || time_left(turn) > 0)
		return FALSE
	freeze_clock()
	finish(3 - turn, "[side_name(turn)]超时，[side_name(3 - turn)]获胜。")
	return TRUE

/datum/bg_match/proc/schedule(delay = 4)
	if(!timer && human_count())
		timer = addtimer(CALLBACK(src, PROC_REF(tick)), delay, TIMER_STOPPABLE)

/datum/bg_match/proc/stop_timer()
	if(timer)
		deltimer(timer)
		timer = null

// 所有操作均在服务端检查时限。定时器只负责无人操作时推进局面与刷新棋钟。
/datum/bg_match/proc/tick()
	timer = null
	if(QDELETED(table))
		return
	var/before = generation
	check_seats()
	expired()
	var/delay = 4
	if(stage == "play" && !paused && world.time >= next_ai)
		var/datum/bg_seat/player = seats[turn]
		if(player.status != "human")
			var/list/choice = rules.ai_step(turn)
			if(choice)
				if(!expired() && !make_move(choice[1], choice[2]))
					rules.reset_ai()
					next_ai = world.time + 5
			else
				delay = world.tick_lag
	var/viewers = LAZYLEN(table.open_uis)
	if(before != generation || viewers != last_viewers || (base_time && stage == "play" && !paused && world.time >= refresh_at))
		last_viewers = viewers
		refresh_at = world.time + 1 SECONDS
		SStgui.update_uis(table)
	schedule(delay)
