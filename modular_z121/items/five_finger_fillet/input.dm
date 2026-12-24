/datum/fillet_match/proc/request(mob/user, action, list/params)
	var/before = generation
	check_seats()
	if(before != generation)
		return TRUE
	var/side = seat_for(user)
	if(params["token"] != "[generation]-[side]")
		return FALSE
	if(!side)
		return action == "join" && join(user)
	if(action == "leave")
		leave(side)
		return TRUE
	switch(stage)
		if("lobby")
			if(side != 1)
				return FALSE
			if(action == "set")
				return configure(params["key"], params["value"])
			if(action == "start" && can_start())
				notice = ""
				new_round()
				return TRUE
		if("ready")
			if(side == active && action == "ready")
				start_turn()
				return TRUE
		if("play")
			if(side == active && action == "input" && params["mode"] == mode)
				return submit(user, params)
		if("end")
			if(action == "lobby")
				back_to_lobby()
				return TRUE
	return FALSE

/datum/fillet_match/proc/submit(mob/living/carbon/human/user, list/params)
	var/arrival = elapsed_ms()
	if(arrival < 0 || arrival > FILLET_TURN_MS + FILLET_GRACE_MS)
		return FALSE
	var/offset = params["offset"]
	var/list/events = params["events"]
	if(!isnum(offset) || isnan(offset) || offset < 0 || offset > received || round(offset) != offset)
		return FALSE
	if(!islist(events) || events.len > 48 || offset + events.len > FILLET_MAX_INPUTS || offset + events.len < received)
		return FALSE
	var/final_batch = params["final"]
	if(!(final_batch in list(0, 1)))
		return FALSE

	// offset 是本批之前的操作总数。允许重传未确认的前缀，不越过序号缺口。
	var/datum/fillet_seat/seat = seats[active]
	var/before = received
	for(var/i in (received - offset + 1) to events.len)
		var/list/event = events[i]
		if(!islist(event) || event.len != 2)
			break
		var/ms = event[1]
		var/target = event[2]
		if(!isnum(ms) || isnan(ms) || ms < 0 || ms >= FILLET_TURN_MS || ms != round(ms))
			break
		if(!(target in list(1, 2, 3, 4)))
			break
		// 只给服务器时钟的取整留一帧误差。传输宽限不延长可操作时间。
		if(ms > arrival + world.tick_lag * 100)
			break
		received++
		if(ms < locked_until || ms < last_ms + FILLET_MIN_GAP_MS)
			continue
		last_ms = ms
		last_target = target
		last_miss = copytext(sequence, seat.score + 1, seat.score + 2) != "[target]"
		if(!last_miss)
			seat.score++
			continue
		// 先确认序号并上锁。伤害可能同步引发离席或死亡，不能再处理旧回合。
		locked_until = ms + FILLET_LOCK_MS
		seat.misses++
		miss(user)
		check_seats()
		if(stage != "play")
			return TRUE
	if(final_batch && arrival >= FILLET_TURN_MS && received == offset + events.len)
		finish_turn()
		return TRUE
	return before != received
