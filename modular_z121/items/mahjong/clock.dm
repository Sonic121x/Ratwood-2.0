/// 每桌仅有一个可撤销的心跳。回调只读取当前选项，不保留跨回合的电脑决定。
/datum/mj_game/proc/start_clock()
	if(!timer)
		timer = addtimer(CALLBACK(src, PROC_REF(tick)), 4, TIMER_STOPPABLE)

/datum/mj_game/proc/stop_clock()
	if(timer)
		deltimer(timer)
		timer = null

/datum/mj_game/proc/ai_answer(datum/mj_seat/player)
	var/list/visible = indicators.Copy()
	var/list/threats = list()
	for(var/datum/mj_seat/other as anything in seats)
		var/list/safe = list()
		for(var/list/entry as anything in other.river)
			if(!entry["taken"])
				visible += entry["tile"]
			if(other.riichi)
				safe |= mj_kind(entry["tile"])
		if(other.riichi && other != player)
			threats += list(safe)
		visible += other.tiles_in_melds()
	return mj_ai_choose(player.hand, player.melds, player.choices, visible, threats, player.wind, round_wind, indicators)

/datum/mj_game/proc/timed_out(datum/mj_seat/player)
	return base_time && world.time >= player.asked_at + base_time + player.bank

/datum/mj_game/proc/fallback(datum/mj_seat/player)
	if(phase != "discard")
		return player.find_action("pass")
	for(var/list/option as anything in player.choices)
		if(option["type"] == "discard" && option["tiles"][1] == drawn)
			return option
	return player.find_action("discard")

/datum/mj_game/proc/automatic(datum/mj_seat/player)
	if(world.time < player.asked_at + 5)
		return null
	if(player.status != "human")
		return ai_answer(player) || fallback(player)
	var/list/win = player.find_action(phase == "discard" ? "tsumo" : "ron")
	if(win && player.auto_win)
		return win
	if(timed_out(player))
		return fallback(player)
	if(win)
		return null
	if(phase == "discard")
		if(drawn && (player.auto_discard || (player.riichi && player.choices.len == 1)))
			return fallback(player)
	else if(player.no_calls)
		return player.find_action("pass")
	return null

/datum/mj_game/proc/tick()
	timer = null
	if(QDELETED(table))
		return
	check_seats()
	if(!has_human())
		SStgui.update_uis(table)
		return
	var/changed = FALSE
	if(stage == "result" && world.time >= next_hand_at)
		next_hand()
		changed = TRUE
	else if(stage == "play")
		var/current = generation
		for(var/datum/mj_seat/player as anything in seats)
			if(!player.choices.len)
				continue
			var/list/answer = automatic(player)
			if(answer && choose(player, answer))
				changed = TRUE
			else
				check_countdown(player)
			if(current != generation)
				break
	if(changed || world.time >= refresh_at)
		SStgui.update_uis(table)
		refresh_at = world.time + 8
	start_clock()
