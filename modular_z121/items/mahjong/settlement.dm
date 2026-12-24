/datum/mj_game/proc/start_result(title)
	var/list/before = list()
	for(var/datum/mj_seat/player as anything in seats)
		// 以本局发牌时的点数为基准，计入本局已交到桌面的立直棒。
		before += player.points + (player.riichi ? 1000 : 0)
	result = list("title" = title, "lines" = list(), "delta" = before, "hands" = list(), "ura" = list(), "ranking" = list(), "countdown" = 0)

/datum/mj_game/proc/show_hand(datum/mj_seat/player, tile = 0, list/score)
	var/list/tiles = player.hand.Copy()
	if(tile)
		tiles -= tile
	result["hands"] += list(list(
		"id" = player.id,
		"tiles" = tiles,
		"win" = tile,
		"yaku" = score ? score["yaku"] : list(),
		"han" = score ? score["han"] : 0,
		"fu" = score ? score["fu"] : 0,
		"limit" = score ? score["limit"] : "",
	))

/// 大三元或大四喜的最后一组明刻由谁提供。加杠沿用原碰牌的来源。
/datum/mj_seat/proc/responsible(winds)
	var/required = winds ? 4 : 3
	for(var/list/group as anything in melds)
		if(group["type"] == "chi" || group["type"] == "ankan")
			continue
		var/kind = mj_kind(group["called"])
		if(winds ? (kind >= 28 && kind <= 31) : kind >= 32)
			required--
			if(!required)
				return group["from"]
	return 0

/datum/mj_game/proc/pay(index, datum/mj_seat/winner, amount)
	var/datum/mj_seat/payer = seats[index]
	payer.points -= amount
	winner.points += amount

/// 责任支付只覆盖对应的役满部分和本场加点，剩余部分照常计算。
/datum/mj_game/proc/settle_score(datum/mj_seat/winner, list/score, tsumo, bonus)
	var/base = score["base"]
	var/multiplier = winner.id == dealer ? 6 : 4
	var/liability = 0
	var/liable_id = 0
	if(score["dragons"])
		liable_id = winner.responsible(FALSE)
		liability = score["dragons"] * 8000
	else if(score["winds"])
		liable_id = winner.responsible(TRUE)
		liability = score["winds"] * 8000
	if(liable_id)
		base -= liability
		var/share = liability * multiplier
		if(!tsumo)
			share /= 2
			pay(active, winner, share)
		pay(liable_id, winner, share + bonus * 300)
		bonus = 0
		var/datum/mj_seat/liable = seats[liable_id]
		result["lines"] += "[liable.label]承担包牌责任。"
	if(!tsumo)
		pay(active, winner, CEILING(base * multiplier, 100) + bonus * 300)
		return
	for(var/datum/mj_seat/payer as anything in seats)
		if(payer == winner)
			continue
		var/rate = (winner.id == dealer || payer.id == dealer) ? 2 : 1
		pay(payer.id, winner, CEILING(base * rate, 100) + bonus * 100)

/datum/mj_game/proc/win_hand(list/winners, tile, tsumo)
	var/datum/mj_seat/source = seats[active]
	var/title = tsumo ? "自摸" : "荣和"
	if(winners.len > 1)
		title = winners.len == 2 ? "一炮双响" : "一炮三响"
	start_result(title)
	if(!tsumo)
		result["lines"] += "[source.label]放铳。"
	var/renchan = FALSE
	var/first_winner = TRUE
	var/has_yakuman = FALSE
	for(var/datum/mj_seat/winner as anything in winners)
		var/list/score = score_win(winner, tile, tsumo, phase == "chankan")
		if(score["base"] >= 8000)
			has_yakuman = TRUE
		var/before = winner.points
		if(winner.riichi)
			result["ura"] = hidden_indicators()
		if(winner.id == dealer)
			renchan = TRUE
		show_hand(winner, tile, score)
		settle_score(winner, score, tsumo, first_winner ? honba : 0)
		if(first_winner && sticks)
			winner.points += sticks * 1000
			result["lines"] += "[winner.label]获得 [sticks] 根立直棒。"
			sticks = 0
		first_winner = FALSE
		result["lines"] += "[winner.label]和牌，获得 [winner.points - before] 点。"
	// 双响和三响按放铳者下家起的顺序选第一位赢家播报，结算效果全桌只播一轮。
	announce_voice(winners[1], tsumo ? "tsumo" : "ron")
	announce_clip('modular_z121/items/mahjong/sound/effects/mj_hule_fan_out.ogg')
	if(has_yakuman)
		announce_clip('modular_z121/items/mahjong/sound/effects/mj_yakuman.ogg')
	finish_hand(renchan, FALSE, FALSE, winners.len == 2)

/datum/mj_seat/proc/nagashi()
	if(!river.len)
		return FALSE
	for(var/list/entry as anything in river)
		if(entry["taken"] || !mj_terminal(mj_kind(entry["tile"])))
			return FALSE
	return TRUE

/datum/mj_game/proc/draw_hand(reason)
	if(reason)
		start_result(reason)
		result["lines"] += "途中流局，庄家连庄。"
		finish_hand(TRUE, TRUE, TRUE)
		return
	start_result("荒牌流局")
	var/list/ready = list()
	var/list/nagashi_winners = list()
	for(var/datum/mj_seat/player as anything in seats)
		if(player.waits.len)
			ready += player
			show_hand(player)
			result["lines"] += "[player.label]听牌。"
		if(player.nagashi())
			nagashi_winners += player
	if(nagashi_winners.len)
		result["title"] = "流局满贯"
		for(var/datum/mj_seat/winner as anything in nagashi_winners)
			result["lines"] += "[winner.label]达成流局满贯。"
			settle_score(winner, list("base" = 2000), TRUE, 0)
	else if(ready.len && ready.len < 4)
		for(var/datum/mj_seat/player as anything in seats)
			player.points += (player in ready) ? (3000 / ready.len) : (-3000 / (4 - ready.len))
	else if(!ready.len)
		result["lines"] += "四家均未听牌。"
	finish_hand((seats[dealer] in ready), TRUE)
