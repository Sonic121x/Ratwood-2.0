/obj/structure/board_game_table/proc/near_board(mob/user)
	if(!user?.client || !user.ckey || (!isobserver(user) && (!isliving(user) || user.stat == DEAD)))
		return FALSE
	var/turf/spot = get_turf(user)
	return spot && spot.z == z && get_dist(spot, src) <= CARD_TABLE_LEAVE_RANGE && (src in view(CARD_TABLE_LEAVE_RANGE, user))

// 通用界面会给部分幽灵更高权限。棋局一律只允许幽灵旁观。
/obj/structure/board_game_table/ui_status(mob/user, datum/ui_state/state)
	if(!game || !near_board(user))
		return UI_CLOSE
	if(isobserver(user))
		return UI_UPDATE
	return user.shared_ui_interaction(src)

/obj/structure/board_game_table/ui_interact(mob/user, datum/tgui/ui)
	if(!game || !near_board(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BoardGameTable", name)
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/board_game_table/ui_data(mob/user)
	if(!game || !near_board(user))
		return list()
	return game.data_for(user)

/obj/structure/board_game_table/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(!game || !isliving(user) || user != ui.user || ui_status(user, state) != UI_INTERACTIVE || !user.canUseTopic(src))
		return FALSE
	return game.request(user, action, params)

/datum/bg_match/proc/observer_count()
	var/count = 0
	for(var/datum/tgui/ui in table.open_uis)
		var/datum/bg_seat/player = seat_for(ui.user)
		if(!ui.closing && ui.user && player?.status != "human")
			count++
	return count

/datum/bg_match/proc/status_message()
	if(paused)
		return "一方离席，棋局已暂停。等待原棋手返回。"
	if(stage == "end" || !rules)
		return ""
	return rules.notice

/datum/bg_match/proc/data_for(mob/user)
	var/datum/bg_seat/player = seat_for(user)
	var/side = player?.status == "human" ? seats.Find(player) : 0
	var/list/public_seats = list()
	for(var/i in 1 to 2)
		var/datum/bg_seat/chair = seats[i]
		public_seats += list(list(
			"name" = chair.label,
			"status" = chair.status,
			"seconds" = ROUND_UP(time_left(i) / 10),
			"host" = chair == host,
		))
	var/list/last = history.len ? history[history.len] : null
	var/list/targets = list()
	if(stage == "play" && !paused && side == turn && table.game_kind == "xiangqi")
		targets = rules.legal(side)
	return list(
		"game" = table.game_kind, "stage" = stage, "paused" = paused,
		"token" = "[generation]-[side]", "self" = side,
		"host" = !!side && player == host, "canJoin" = !!free_seat(user),
		"canReturn" = player?.status == "away" && isliving(user),
		"mode" = mode, "clock" = clock_mode, "away" = away, "first" = first,
		"size" = size, "komi" = komi, "seats" = public_seats, "turn" = turn,
		"observers" = observer_count(), "winner" = rules ? rules.winner : 0,
		"reason" = rules ? rules.reason : "", "notice" = status_message(),
		"history" = history.Copy(max(1, history.len - 49)),
		"origin" = last ? last["origin"] : 0, "target" = last ? last["target"] : 0,
		"cells" = rules ? rules.cells : list(), "legal" = targets,
		"dead" = rules ? rules.dead : list(), "suggested" = rules ? rules.suggested : list(),
		"score" = rules?.score, "confirmed" = confirmed,
		"offer" = offer, "offeredBy" = offered_by, "undoCount" = undo_count,
		"canUndo" = !offer && !!rewind_count(side), "canDraw" = !offer && can_draw(side),
	)
