/datum/mj_game
	var/same_dealer = FALSE
	var/next_honba = 0

/// 同分按起庄顺序，故仅在严格高分时插队。
/datum/mj_game/proc/standings()
	var/list/order = list()
	for(var/datum/mj_seat/player as anything in seats)
		var/position = 1
		for(var/index in order)
			var/datum/mj_seat/other = seats[index]
			if(player.points > other.points)
				break
			position++
		order.Insert(position, player.id)
	return order

/datum/mj_game/proc/should_end(list/order, interrupted, double_ron)
	var/datum/mj_seat/last_player = seats[order[4]]
	if(last_player.points < 0)
		result["lines"] += "有玩家点数为负，本场结束。"
		return TRUE
	if(interrupted)
		return FALSE
	var/final_round = mode == "east" ? 28 : 29
	var/datum/mj_seat/leader = seats[order[1]]
	var/reached = leader.points >= 30000
	if(round_wind == final_round && kyoku == 4)
		if(reached && (!same_dealer || leader.id == dealer))
			return TRUE
	if(round_wind > final_round)
		// 延长场达到目标即结束，双响时庄家的连庄优先。
		if(reached && !(same_dealer && double_ron))
			return TRUE
		if(kyoku == 4 && !same_dealer)
			return TRUE
	return FALSE

/datum/mj_game/proc/finish_hand(renchan, is_draw, interrupted = FALSE, double_ron = FALSE)
	clear_pending()
	phase = null
	pending_kan = null
	declaring = 0
	same_dealer = renchan
	next_honba = (is_draw || same_dealer) ? honba + 1 : 0
	var/list/order = standings()
	if(should_end(order, interrupted, double_ron))
		stage = "end"
		result["ranking"] = order
		if(sticks)
			var/datum/mj_seat/first = seats[order[1]]
			first.points += sticks * 1000
			result["lines"] += "终局供托归首位[first.label]。"
			sticks = 0
		notice = "本场结束。"
	else
		stage = "result"
		next_hand_at = world.time + 12 SECONDS
		notice = same_dealer ? "庄家连庄。" : "庄家轮换。"
		result["lines"] += notice
	var/list/delta = result["delta"]
	var/has_transfer = FALSE
	for(var/datum/mj_seat/player as anything in seats)
		delta[player.id] = player.points - delta[player.id]
		if(delta[player.id])
			has_transfer = TRUE
	if(!is_draw || has_transfer || stage == "end")
		announce_clip('modular_z121/items/mahjong/sound/effects/mj_winlose.ogg')

/datum/mj_game/proc/next_hand()
	honba = next_honba
	if(!same_dealer)
		dealer = mj_next(dealer)
		kyoku++
		if(kyoku > 4)
			kyoku = 1
			round_wind++
	deal()
