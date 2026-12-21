/datum/bg_seat
	var/status = "empty"
	var/account
	var/datum/weakref/body
	var/label = ""
	var/remaining = 0

/datum/bg_seat/proc/clear()
	status = "empty"
	account = null
	body = null
	label = ""
	remaining = 0

/datum/bg_match/proc/human_count()
	var/count = 0
	for(var/datum/bg_seat/player as anything in seats)
		if(player.status == "human")
			count++
	return count

/datum/bg_match/proc/seat_for(mob/user)
	if(!user?.ckey)
		return null
	for(var/datum/bg_seat/player as anything in seats)
		if(player.account == user.ckey && player.body?.resolve() == user)
			return player
	return null

/datum/bg_match/proc/free_seat(mob/user)
	if(stage != "lobby" || !isliving(user) || !user.ckey || (host && mode == "ai"))
		return null
	var/datum/bg_seat/free
	for(var/datum/bg_seat/player as anything in seats)
		if(player.account == user.ckey || player.body?.resolve() == user)
			return null
		if(!free && player.status == "empty")
			free = player
	return free

/datum/bg_match/proc/take_seat(mob/user, returning)
	var/datum/bg_seat/player
	if(returning)
		player = seat_for(user)
		if(player?.status != "away" || stage == "lobby")
			return FALSE
	else
		player = free_seat(user)
		if(!player)
			return FALSE
	player.status = "human"
	player.account = user.ckey
	player.label = user.name
	player.body = WEAKREF(user)
	if(!host)
		host = player
	if(paused)
		paused = FALSE
		turn_start = world.time
	RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(on_lost))
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	changed()
	schedule()
	return TRUE

/datum/bg_match/proc/unwatch(datum/bg_seat/player)
	var/mob/user = player.body?.resolve()
	if(user)
		UnregisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_MOVABLE_MOVED))

/datum/bg_match/proc/leave(datum/bg_seat/player)
	unwatch(player)
	player.status = "away"
	if(!human_count())
		back_to_lobby()
		return
	if(stage == "lobby")
		player.clear()
		if(host == player)
			host = seats[1] == player ? seats[2] : seats[1]
	else if(stage != "end" && away == "pause")
		if(stage == "play")
			if(expired())
				return
			freeze_clock()
		paused = TRUE
	changed()

/datum/bg_match/proc/on_move(mob/user)
	SIGNAL_HANDLER
	if(!table.near_board(user))
		on_lost(user)

/datum/bg_match/proc/on_lost(mob/user)
	SIGNAL_HANDLER
	for(var/datum/bg_seat/player as anything in seats)
		if(player.status == "human" && player.body?.resolve() == user)
			leave(player)
			SStgui.update_uis(table)
			return

/datum/bg_match/proc/check_seats()
	for(var/datum/bg_seat/player as anything in seats)
		if(player.status != "human")
			continue
		var/mob/user = player.body?.resolve()
		if(!table.near_board(user) || user.ckey != player.account || user.shared_ui_interaction(table) != UI_INTERACTIVE)
			leave(player)
