/datum/bg_match
	var/obj/structure/board_game_table/table
	var/datum/bg_rules/rules
	var/list/seats
	var/datum/bg_seat/host
	var/stage = "lobby"
	var/mode = "pvp"
	var/away = "pause"
	var/first = "random"
	var/size = 13
	var/komi = 3.75
	var/turn = 1
	var/generation = 1
	var/paused = FALSE
	var/list/history = list()
	var/offer = ""
	var/offered_by = 0
	var/undo_count = 0
	var/list/confirmed = list(FALSE, FALSE)
	var/disputed_by = 0
	var/clock_mode = "none"
	var/base_time = 0
	var/increment = 0
	var/turn_start = 0
	var/timer
	var/refresh_at = 0
	var/next_ai = 0
	var/last_viewers = 0

/datum/bg_match/New(obj/structure/board_game_table/board)
	. = ..()
	table = board
	seats = list(new /datum/bg_seat, new /datum/bg_seat)
	if(table.game_kind == "xiangqi")
		size = 9

/datum/bg_match/Destroy()
	stop_timer()
	QDEL_NULL(rules)
	for(var/datum/bg_seat/player as anything in seats)
		unwatch(player)
	host = null
	QDEL_LIST(seats)
	table = null
	return ..()

/datum/bg_match/proc/side_name(side)
	if(table.game_kind == "go")
		return side == 1 ? "黑棋" : "白棋"
	return side == 1 ? "红方" : "黑方"

/datum/bg_match/proc/configure(key, value)
	switch(key)
		if("mode")
			if(!(value in list("ai", "pvp")) || (value == "ai" && human_count() > 1))
				return FALSE
			mode = value
		if("away")
			if(!(value in list("bot", "pause")))
				return FALSE
			away = value
		if("first")
			if(!(value in list("random", "first", "second")))
				return FALSE
			first = value
		if("clock")
			if(!set_clock(value))
				return FALSE
		if("size")
			if(table.game_kind != "go" || !(value in list(9, 13, 19)))
				return FALSE
			size = value
		if("komi")
			if(table.game_kind != "go" || !isnum(value) || isnan(value) || value < 0 || value > 10 || round(value * 4) != value * 4)
				return FALSE
			komi = value
		else
			return FALSE
	generation++
	return TRUE

/datum/bg_match/proc/start()
	if(!host || human_count() != (mode == "ai" ? 1 : 2))
		return FALSE
	var/host_side = first == "random" ? rand(1, 2) : (first == "first" ? 1 : 2)
	if(seats[host_side] != host)
		seats.Swap(1, 2)
	for(var/datum/bg_seat/player as anything in seats)
		player.remaining = base_time
		if(player.status == "empty")
			player.status = "bot"
			player.label = "电脑棋手"
	if(table.game_kind == "go")
		rules = new /datum/bg_rules/go(size, komi)
	else
		rules = new /datum/bg_rules/xiangqi
	stage = "play"
	turn = 1
	turn_start = world.time
	changed()
	return TRUE

/datum/bg_match/proc/clear_offer()
	offer = ""
	offered_by = 0
	undo_count = 0

// 同一张桌子的版本跨局递增。关窗重开、秒数刷新都不改变版本。
/datum/bg_match/proc/changed()
	generation++
	clear_offer()
	confirmed = list(FALSE, FALSE)
	rules?.reset_ai()
	next_ai = world.time + 5

/datum/bg_match/proc/finish(result, message)
	// 数子前认输时丢弃尚未达成一致的标记和预估分。
	if(rules.scoring)
		rules.resume_play()
	rules.winner = result
	rules.reason = message
	stage = "end"
	paused = FALSE
	changed()

/datum/bg_match/proc/back_to_lobby()
	QDEL_NULL(rules)
	history = list()
	stage = "lobby"
	paused = FALSE
	turn = 1
	disputed_by = 0
	// 随机先后手会交换座位，返回等候室时仍由原桌主主持。
	if(host?.status != "human")
		host = null
	for(var/datum/bg_seat/player as anything in seats)
		player.remaining = 0
		if(player.status != "human")
			player.clear()
		else if(!host)
			host = player
	if(!host)
		stop_timer()
		mode = "pvp"
		away = "pause"
		first = "random"
		set_clock("none")
		size = table.game_kind == "go" ? 13 : 9
		komi = 3.75
	changed()
