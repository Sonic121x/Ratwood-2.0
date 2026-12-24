/datum/fillet_seat
	var/mob/living/carbon/human/player
	var/account
	var/wins = 0
	var/score = 0
	var/misses = 0

/datum/fillet_seat/proc/reset_score()
	score = 0
	misses = 0

/datum/fillet_match/proc/host_present()
	var/datum/fillet_seat/host = seats[1]
	return !!host.player

/datum/fillet_match/proc/seat_for(mob/user)
	if(!user?.ckey)
		return 0
	for(var/i in 1 to 2)
		var/datum/fillet_seat/seat = seats[i]
		if(seat.player == user && seat.account == user.ckey)
			return i
	return 0

/datum/fillet_match/proc/can_play(mob/user)
	return ishuman(user) && table.near_table(user) && user.shared_ui_interaction(table) == UI_INTERACTIVE && !!table_arm(user)

/datum/fillet_match/proc/can_join(mob/user)
	if(stage != "lobby" || !can_play(user))
		return FALSE
	for(var/datum/fillet_seat/seat as anything in seats)
		if(seat.player == user || seat.account == user.ckey)
			return FALSE
	var/datum/fillet_seat/guest = seats[2]
	return !host_present() || (!solo && !guest.player)

/datum/fillet_match/proc/join(mob/user)
	if(!can_join(user))
		return FALSE
	var/datum/fillet_seat/seat = seats[host_present() ? 2 : 1]
	seat.player = user
	seat.account = user.ckey
	RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(on_lost))
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	notice = ""
	generation++
	schedule()
	return TRUE

/datum/fillet_match/proc/unseat(datum/fillet_seat/seat)
	if(seat.player)
		UnregisterSignal(seat.player, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_MOVABLE_MOVED))
	seat.account = null
	seat.player = null

/datum/fillet_match/proc/leave(index)
	var/datum/fillet_seat/seat = seats[index]
	var/interrupted = stage == "ready" || stage == "play"
	unseat(seat)
	if(index == 1)
		seats.Swap(1, 2)
	back_to_lobby()
	if(interrupted)
		notice = "有玩家离席或无法继续操作，挑战中止。"
	if(!host_present())
		solo = TRUE
		mode = "keyboard"
		best_of = 3
		stop_timer()

/datum/fillet_match/proc/on_move(mob/user)
	SIGNAL_HANDLER
	if(!table.near_table(user))
		on_lost(user)

/datum/fillet_match/proc/on_lost(mob/user)
	SIGNAL_HANDLER
	for(var/i in 1 to 2)
		var/datum/fillet_seat/seat = seats[i]
		if(seat.player == user)
			leave(i)
			SStgui.update_uis(table)
			return

/datum/fillet_match/proc/check_seats()
	// 先检查客位，避免桌主离席后漏掉换到一号位的玩家。
	for(var/i in 2 to 1 step -1)
		var/datum/fillet_seat/seat = seats[i]
		if(seat.account && (!can_play(seat.player) || seat.account != seat.player.ckey))
			leave(i)
