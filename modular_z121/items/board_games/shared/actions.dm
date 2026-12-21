/datum/bg_match/proc/valid_point(value)
	return isnum(value) && !isnan(value) && value >= 1 && value <= rules.cells.len && round(value) == value

/datum/bg_match/proc/make_move(origin, target, mob/user)
	if(table.game_kind == "go")
		if(!isnum(origin) || origin != 0 || (!valid_point(target) && !(isnum(target) && target == 0)))
			return FALSE
	else if(!valid_point(origin) || !valid_point(target))
		return FALSE
	var/problem = rules.play(turn, origin, target)
	if(problem)
		if(user)
			to_chat(user, span_warning(problem))
		return FALSE
	freeze_clock()
	var/datum/bg_seat/mover = seats[turn]
	mover.remaining += increment
	history += list(list("n" = history.len + 1, "side" = turn, "text" = rules.notation, "origin" = origin, "target" = target))
	turn = 3 - turn
	if(rules.winner)
		finish(rules.winner, rules.reason)
		return TRUE
	if(rules.scoring)
		stage = "scoring"
		disputed_by = 0
	changed()
	return TRUE

// 找回申请人的上一步。对方已经应手时，连同应手一起撤回。
/datum/bg_match/proc/rewind_count(side)
	if(stage != "play" || paused || !side || !history.len || (mode == "pvp" && human_count() != 2))
		return 0
	if(history[history.len]["side"] == side)
		return 1
	if(history.len >= 2 && history[history.len - 1]["side"] == side)
		return 2
	return 0

/datum/bg_match/proc/rewind(count, mob/user)
	if(!count || count > history.len)
		return FALSE
	// 只退回加时，不返还已花掉的思考时间。先完整校验，再更改历史。
	freeze_clock()
	var/list/charges = list(0, 0)
	for(var/i in 1 to count)
		var/side = history[history.len + 1 - i]["side"]
		charges[side] += increment
		if(base_time && time_left(side) <= charges[side])
			to_chat(user, span_warning("撤销这几步的加时会使棋钟归零，无法悔棋。"))
			clear_offer()
			generation++
			return TRUE
	for(var/i in 1 to count)
		turn = history[history.len]["side"]
		var/datum/bg_seat/player = seats[turn]
		player.remaining -= increment
		rules.undo()
		history.Cut(history.len)
	changed()
	return TRUE

/datum/bg_match/proc/can_draw(side)
	return side && stage == "play" && !paused && table.game_kind == "xiangqi" && mode == "pvp" && human_count() == 2

/datum/bg_match/proc/negotiate(side, action, accept, mob/user)
	if(action == "reply")
		if(!offer || !(accept in list(0, 1)) || (accept && offered_by == side))
			return FALSE
		if(!accept)
			clear_offer()
			generation++
			return TRUE
		if(offer == "draw")
			freeze_clock()
			finish(3, "双方同意和棋。")
			return TRUE
		return rewind(undo_count, user)
	if(offer)
		return FALSE
	if(action == "undo")
		var/count = rewind_count(side)
		if(!count)
			return FALSE
		if(mode == "ai")
			return rewind(count, user)
		undo_count = count
	else if(action != "draw" || !can_draw(side))
		return FALSE
	offer = action
	offered_by = side
	generation++
	return TRUE

/datum/bg_match/proc/score_action(side, action, target, mob/user)
	switch(action)
		if("mark")
			if(!valid_point(target) || !rules.toggle_dead(target))
				return FALSE
			// 若双方对该串死活有争议，由主张这串棋已死的一方先走。
			disputed_by = (target in rules.dead) ? side : 3 - side
			changed()
		if("suggest")
			var/datum/bg_rules/go/go_rules = rules
			go_rules.restore_suggestion()
			disputed_by = 0
			changed()
		if("resume")
			if(disputed_by)
				turn = disputed_by
			rules.resume_play()
			disputed_by = 0
			stage = "play"
			turn_start = world.time
			changed()
		if("confirm")
			if(confirmed[side])
				return FALSE
			var/datum/bg_seat/other = seats[3 - side]
			if(other.status == "away" && (rules.dead.len != rules.suggested.len || length(rules.dead - rules.suggested)))
				to_chat(user, span_warning("托管的电脑只接受原建议。可恢复建议或继续对弈。"))
				return FALSE
			confirmed[side] = TRUE
			if(confirmed[3 - side] || other.status != "human")
				rules.finish_score()
				finish(rules.winner, rules.reason)
		else
			return FALSE
	return TRUE

/datum/bg_match/proc/request(mob/user, action, list/params)
	var/before = generation
	check_seats()
	if(expired() || before != generation)
		return TRUE
	var/datum/bg_seat/player = seat_for(user)
	var/side = player?.status == "human" ? seats.Find(player) : 0
	if(params["token"] != "[generation]-[side]")
		return FALSE
	if(!side)
		if(action == "join" || action == "return")
			return take_seat(user, action == "return")
		return FALSE
	if(action == "leave")
		leave(player)
		return TRUE
	if(stage == "lobby")
		if(player != host)
			return FALSE
		if(action == "set")
			return configure(params["key"], params["value"])
		if(action == "start")
			return start()
		return FALSE
	if(stage == "end")
		if(action == "lobby")
			back_to_lobby()
			return TRUE
		return FALSE
	if(paused)
		return FALSE
	if(action == "resign")
		freeze_clock()
		finish(3 - side, "[side_name(side)]认输，[side_name(3 - side)]获胜。")
		return TRUE
	if(stage == "scoring")
		return score_action(side, action, params["target"], user)
	if(action == "move" && side == turn)
		return make_move(params["origin"], params["target"], user)
	if(action in list("undo", "draw", "reply"))
		return negotiate(side, action, params["accept"], user)
	return FALSE
