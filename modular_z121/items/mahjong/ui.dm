// 覆盖通用幽灵权限，管理员幽灵同样只能旁观。
/obj/structure/mahjong_table/ui_status(mob/user, datum/ui_state/state)
	if(!game?.can_watch(user))
		return UI_CLOSE
	if(isobserver(user))
		return UI_UPDATE
	return user.shared_ui_interaction(src)

/obj/structure/mahjong_table/ui_interact(mob/user, datum/tgui/ui)
	if(!game?.can_watch(user))
		ui?.close()
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MahjongTable", "立直麻将")
		ui.close_on_mob_transfer = TRUE
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/structure/mahjong_table/ui_close(mob/user)
	game?.stop_clip(user)

/obj/structure/mahjong_table/ui_static_data(mob/user)
	var/list/names = list()
	for(var/voice_name in game.voice_catalog)
		names += voice_name
	return list("voices" = names)

/obj/structure/mahjong_table/ui_data(mob/user)
	if(!game?.can_watch(user))
		return list()
	return game.data_for(user)

/obj/structure/mahjong_table/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	if(ui.closing || !ui.initialized || ui.user != user || !game?.at_table(user) || user.shared_ui_interaction(src) != UI_INTERACTIVE || !user.canUseTopic(src))
		return FALSE
	return game.request(user, action, params)

/datum/mj_seat/proc/public_info()
	return list(
		"id" = id, "name" = label, "status" = status, "wind" = wind,
		"voice" = voice_id,
		"points" = points, "count" = hand.len, "riichi" = riichi,
		"river" = river, "melds" = melds,
	)

/datum/mj_game/proc/token_for(datum/mj_seat/player)
	if(!player)
		return "[generation]-0"
	return "[generation]-[player.id]-[player.revision]"

// 预览只随本人本轮的出牌选项发送。立直与普通舍牌共用听牌牌形，分别缓存判役结果。
/datum/mj_game/proc/add_wait_previews(datum/mj_seat/player, list/options, list/waits_by_kind = new/list(34))
	var/list/normal = new/list(34)
	var/list/declared = new/list(34)
	var/list/known
	var/list/context = list("seat" = player.wind, "round" = round_wind, "tsumo" = FALSE, "dora" = list())
	for(var/list/option as anything in options)
		var/declare = option["type"] == "riichi"
		if(!declare && option["type"] != "discard")
			continue
		var/tile = option["tiles"][1]
		var/kind = mj_kind(tile)
		var/list/cache = declare ? declared : normal
		if(isnull(cache[kind]))
			var/list/concealed = player.hand - tile
			if(isnull(waits_by_kind[kind]))
				waits_by_kind[kind] = player.waits_for(concealed)
			var/list/preview = list()
			for(var/wait_kind in waits_by_kind[kind])
				// 拟舍牌从手中移到牌河，可见总数不变。
				if(!known)
					known = mj_counts(player.hand + visible_tiles())
				// 按普通荣和模拟，不受振听或偶发役影响。每种牌的第 4 张一定不是赤五。
				var/no_yaku = !declare && !player.riichi && !mj_score(concealed, player.melds, wait_kind * 4, context)
				preview += list(list("kind" = wait_kind, "remaining" = 4 - known[wait_kind], "no_yaku" = no_yaku))
			cache[kind] = preview
		if(length(cache[kind]))
			option["waits"] = cache[kind]

/datum/mj_game/proc/data_for(mob/user)
	var/ghost = isobserver(user)
	var/return_blocked = !ghost && !!ghost_viewers[user.ckey]
	var/datum/mj_seat/player = (ghost || return_blocked) ? null : seat_for(user)
	var/reclaim = 0
	if(player?.status == "away")
		reclaim = player.id
		player = null
	var/list/public_seats = list()
	for(var/datum/mj_seat/other as anything in seats)
		var/list/seat_info = other.public_info()
		if(ghost && other.hand.len)
			// 暗手只放入此窗口的响应，不写入共享结算、牌河或座位信息。
			seat_info["hand"] = other.hand.Copy()
			seat_info["drawn"] = other.id == active ? drawn : 0
			ghost_viewers[user.ckey] = TRUE
		public_seats += list(seat_info)
	var/seconds = -1
	var/bank = player ? player.bank : 0
	if(player && player.choices.len && base_time)
		var/left = base_time - (world.time - player.asked_at)
		seconds = ROUND_UP(max(0, left) / 10)
		bank = max(0, bank + min(0, left))
	var/list/summary = result?.Copy()
	if(summary)
		summary["countdown"] = ROUND_UP(max(0, next_hand_at - world.time) / 10)
	return list(
		"ghost" = ghost, "returnBlocked" = return_blocked,
		"stage" = stage, "mode" = mode, "clock" = clock_mode,
		"host" = player && player.id == host_id, "me" = player ? player.id : 0, "reclaim" = reclaim,
		"players" = public_seats, "round" = round_wind, "kyoku" = kyoku, "dealer" = dealer, "turn" = active,
		"honba" = honba, "sticks" = sticks, "remaining" = wall.len, "indicators" = indicators,
		"last" = last_discard, "message" = notice, "result" = summary,
		"hand" = player ? player.hand : list(), "drawn" = player && player.id == active ? drawn : 0,
		"options" = player ? player.choices : list(), "token" = token_for(player),
		"seconds" = seconds, "bank" = ROUND_UP(bank / 10),
		"auto_win" = player?.auto_win, "auto_discard" = player?.auto_discard,
		"no_calls" = player?.no_calls, "furiten" = player && player.furiten(),
	)

/datum/mj_game/proc/request(mob/user, action, list/params)
	if(!isliving(user) || ghost_viewers[user.ckey])
		return FALSE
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
	if(stage == "lobby" && (action == "select_voice" || action == "preview_voice"))
		return voice_request(user, player, action, params)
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
