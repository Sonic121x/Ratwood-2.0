GLOBAL_DATUM_INIT(mahjong_state, /datum/ui_state/mahjong, new)

/datum/ui_state/mahjong/can_use_topic(src_object, mob/user)
	var/obj/structure/mahjong_table/board = src_object
	if(!board?.game?.at_table(user))
		return UI_CLOSE
	return user.shared_ui_interaction(board)

/obj/structure/mahjong_table/ui_state(mob/user)
	return GLOB.mahjong_state

/obj/structure/mahjong_table/ui_interact(mob/user, datum/tgui/ui)
	if(!game.at_table(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MahjongTable", "立直麻将")
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/mahjong_table/ui_data(mob/user)
	if(!game?.at_table(user))
		return list()
	return game.data_for(user)

/obj/structure/mahjong_table/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(!game?.at_table(user) || ui.user != user || !user.canUseTopic(src))
		return FALSE
	return game.request(user, action, params)

/datum/mj_seat/proc/public_info()
	return list(
		"id" = id, "name" = label, "status" = status, "wind" = wind,
		"points" = points, "count" = hand.len, "riichi" = riichi,
		"river" = river, "melds" = melds,
	)

/datum/mj_game/proc/token_for(datum/mj_seat/player)
	if(!player)
		return "[generation]-0"
	return "[generation]-[player.id]-[player.revision]"

/datum/mj_game/proc/data_for(mob/user)
	var/datum/mj_seat/player = seat_for(user)
	var/reclaim = 0
	if(player?.status == "away")
		reclaim = player.id
		player = null
	var/list/public_seats = list()
	for(var/datum/mj_seat/other as anything in seats)
		public_seats += list(other.public_info())
	var/seconds = -1
	var/bank = player ? player.bank : 0
	if(player && player.choices.len && base_time)
		var/left = base_time - (world.time - player.asked_at)
		seconds = ROUND_UP(max(0, left) / 10)
		bank = max(0, bank + min(0, left))
	if(result)
		result["countdown"] = ROUND_UP(max(0, next_hand_at - world.time) / 10)
	// 公共数据不含待选动作、未公开的牌或牌山。旁观者只能在正式入座后取得本家手牌。
	return list(
		"stage" = stage, "mode" = mode, "clock" = clock_mode,
		"host" = player && player.id == host_id, "me" = player ? player.id : 0, "reclaim" = reclaim,
		"players" = public_seats, "round" = round_wind, "kyoku" = kyoku, "dealer" = dealer, "turn" = active,
		"honba" = honba, "sticks" = sticks, "remaining" = wall.len, "indicators" = indicators,
		"last" = last_discard, "message" = notice, "result" = result,
		"hand" = player ? player.hand : list(), "drawn" = player && player.id == active ? drawn : 0,
		"options" = player ? player.choices : list(), "token" = token_for(player),
		"seconds" = seconds, "bank" = ROUND_UP(bank / 10),
		"auto_win" = player?.auto_win, "auto_discard" = player?.auto_discard,
		"no_calls" = player?.no_calls, "furiten" = player && player.furiten(),
	)

/datum/mj_game/proc/request(mob/user, action, list/params)
	var/datum/mj_seat/player = seat_for(user)
	if(player?.status == "away")
		player = null
	if(params["token"] != token_for(player))
		return FALSE
	if(!player)
		if(action == "join" && stage == "lobby")
			return join(user, 0)
		if(action == "take" && stage != "lobby")
			return join(user, params["id"])
		return FALSE
	if(action == "leave")
		leave_seat(player)
		return TRUE
	if(stage == "lobby" && host_id == player.id)
		switch(action)
			if("mode")
				if(params["value"] in list("east", "south"))
					mode = params["value"]
					return TRUE
			if("clock")
				return set_clock(params["value"])
			if("start")
				start_match()
				return TRUE
	if(stage == "end" && action == "lobby")
		reset_lobby()
		return TRUE
	if(stage != "play")
		return FALSE
	if(action == "toggle")
		switch(params["key"])
			if("auto_win")
				player.auto_win = !player.auto_win
			if("auto_discard")
				player.auto_discard = !player.auto_discard
			if("no_calls")
				player.no_calls = !player.no_calls
			else
				return FALSE
		return TRUE
	if(action == "choose")
		var/index = params["index"]
		if(!isnum(index) || index != round(index) || index < 1 || index > player.choices.len)
			return FALSE
		if(timed_out(player))
			return choose(player, fallback(player))
		return choose(player, player.choices[index])
	return FALSE
