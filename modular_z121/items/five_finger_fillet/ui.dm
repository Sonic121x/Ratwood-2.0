/obj/structure/five_finger_fillet_table/proc/near_table(mob/user)
	if(!user?.client || !user.ckey || (!isobserver(user) && (!isliving(user) || user.stat == DEAD)))
		return FALSE
	var/turf/spot = get_turf(user)
	return spot && spot.z == z && get_dist(spot, src) <= CARD_TABLE_LEAVE_RANGE && (src in view(CARD_TABLE_LEAVE_RANGE, user))

/obj/structure/five_finger_fillet_table/ui_status(mob/user, datum/ui_state/state)
	if(!game || !near_table(user))
		return UI_CLOSE
	if(isobserver(user))
		return UI_UPDATE
	return user.shared_ui_interaction(src)

/obj/structure/five_finger_fillet_table/ui_interact(mob/user, datum/tgui/ui)
	if(!game || !near_table(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "FiveFingerFillet", name)
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/five_finger_fillet_table/ui_data(mob/user)
	if(!game || !near_table(user))
		return list()
	return game.data_for(user)

/obj/structure/five_finger_fillet_table/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(!game || !ishuman(user) || user != ui.user || ui_status(user, state) != UI_INTERACTIVE || !user.canUseTopic(src))
		return FALSE
	return game.request(user, action, params)

/datum/fillet_match/proc/data_for(mob/user)
	var/side = seat_for(user)
	var/playing = stage == "play" && side == active && can_play(user)
	var/list/public_seats = list()
	for(var/datum/fillet_seat/seat as anything in seats)
		public_seats += list(list(
			"name" = seat.player ? seat.player.name : "", "wins" = seat.wins,
			"score" = seat.score, "misses" = seat.misses,
		))
	return list(
		"stage" = stage, "token" = "[generation]-[side]", "self" = side, "host" = side == 1,
		"canJoin" = can_join(user), "canStart" = side == 1 && can_start(),
		"solo" = solo, "mode" = mode, "bestOf" = best_of, "round" = round_number,
		"active" = active, "first" = first, "winner" = winner, "notice" = notice,
		"seats" = public_seats, "best" = solo ? best_for(user) : 0,
		"elapsed" = stage == "play" ? elapsed_ms() : 0, "lockedUntil" = locked_until,
		"sequence" = playing ? sequence : "", "ack" = playing ? received : 0,
		"lastMs" = playing ? last_ms : -FILLET_MIN_GAP_MS,
		"last" = last_target, "lastMiss" = last_miss,
	)
