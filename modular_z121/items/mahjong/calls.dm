/// 食替除了同种，也禁止两面顺子刚换下来的另一端。
/proc/mj_forbidden(list/option)
	var/kind = mj_kind(option["called"])
	var/list/forbidden = list(kind)
	if(option["type"] == "chi")
		var/low = mj_kind(option["tiles"][1])
		var/high = mj_kind(option["tiles"][2])
		if(kind < low && kind % 9 != 7)
			forbidden += kind + 3
		if(kind > high && kind % 9 != 3)
			forbidden += kind - 3
	return forbidden

/proc/mj_offer_meld(datum/mj_seat/player, list/options, list/option)
	var/list/forbidden = mj_forbidden(option)
	for(var/tile in player.hand)
		if(!(tile in option["tiles"]) && !(mj_kind(tile) in forbidden))
			options += list(option)
			return

/datum/mj_game/proc/meld_options(datum/mj_seat/player, list/options, tile)
	var/kind = mj_kind(tile)
	for(var/list/tiles as anything in mj_variants(player.hand, kind, 2))
		mj_offer_meld(player, options, mj_option("pon", tiles, tile))
	if(kan_count < 4)
		var/list/matching = player.held_kind(kind)
		if(matching.len == 3)
			options += list(mj_option("kan", matching, tile))
	if(player.id != mj_next(active) || kind > 27)
		return
	var/suit = round((kind - 1) / 9) * 9
	for(var/start in max(suit + 1, kind - 2) to min(kind, suit + 7))
		var/list/kinds = list(start, start + 1, start + 2) - kind
		for(var/list/left as anything in mj_variants(player.hand, kinds[1], 1))
			for(var/list/right as anything in mj_variants(player.hand, kinds[2], 1))
				mj_offer_meld(player, options, mj_option("chi", left + right, tile))

/datum/mj_game/proc/offer_calls(tile, robbing = FALSE)
	clear_pending()
	phase = robbing ? "chankan" : "reaction"
	var/kind = mj_kind(tile)
	var/only_ron = robbing || !wall.len || interruption() == "four_kans"
	for(var/datum/mj_seat/player as anything in seats)
		if(player.id == active)
			continue
		var/list/options = list()
		if(kind in player.waits)
			var/allowed = !robbing || pending_kan["type"] == "kakan" || mj_kokushi(mj_counts(player.hand + tile))
			if(allowed && score_win(player, tile, FALSE, robbing))
				options += list(mj_option("ron", null, tile))
			else if(!robbing)
				// 即使该侧待牌无役，也会造成同巡振听。
				player.missed = TRUE
		if(!only_ron && !player.riichi)
			meld_options(player, options, tile)
		if(options.len)
			options += list(mj_option("pass"))
			ask_player(player, options)
	resolve_calls()

/// 从放铳者的下家起收齐回应，双响/三响与网络到达顺序无关。
/datum/mj_game/proc/resolve_calls()
	var/list/winners = list()
	var/datum/mj_seat/claimant
	var/waiting_meld = FALSE
	for(var/offset in 1 to 3)
		var/datum/mj_seat/player = seats[mj_next(active, offset)]
		if(player.choices.len)
			// 仍有人可以荣和时必须等，不能让先到的回应截掉双响或三响。
			if(player.find_action("ron"))
				return
			waiting_meld = TRUE
			continue
		if(!player.answer)
			continue
		switch(player.answer["type"])
			if("ron")
				winners += player
			if("pon", "kan")
				claimant = player
			if("chi")
				if(!claimant)
					claimant = player
	if(winners.len)
		win_hand(winners, pending_kan ? pending_kan["tiles"][1] : last_discard, FALSE)
		return
	// 同一张弃牌至多有一家能碰或明杠。已经碰杠就不用等只剩吃牌的人。
	if(waiting_meld && (!claimant || claimant.answer["type"] == "chi"))
		return
	if(pending_kan)
		complete_kan()
		return
	accept_riichi()
	var/stop_reason = interruption()
	if(stop_reason == "four_kans" || stop_reason == "four_riichi")
		draw_hand(stop_reason == "four_kans" ? "四杠散了" : "四家立直")
		return
	if(claimant)
		claim_tile(claimant, claimant.answer)
		return
	if(stop_reason == "four_winds")
		draw_hand("四风连打")
	else if(!wall.len)
		draw_hand()
	else
		draw_tile(mj_next(active))

/datum/mj_game/proc/claim_tile(datum/mj_seat/player, list/option)
	var/datum/mj_seat/source = seats[active]
	source.river[source.river.len]["taken"] = TRUE
	var/list/tiles = option["tiles"]
	player.hand -= tiles
	var/list/group = list("type" = option["type"], "tiles" = sortInsert(tiles + last_discard), "from" = active, "called" = last_discard)
	player.melds += list(group)
	announce_voice(player, option["type"])
	active = player.id
	interrupt_first_turn()
	if(option["type"] == "kan")
		kan_count++
		pending_dora = TRUE
		player.remember_waits()
		draw_tile(active, TRUE)
		return
	player.waits = list()
	notice = option["type"] == "chi" ? "[player.label]吃牌，等待出牌。" : "[player.label]碰牌，等待出牌。"
	offer_discard(mj_forbidden(option))

/datum/mj_game/proc/complete_kan()
	var/datum/mj_seat/player = seats[active]
	var/list/tiles = pending_kan["tiles"]
	player.hand -= tiles
	sortInsert(player.hand)
	var/closed = pending_kan["type"] == "ankan"
	if(closed)
		player.melds += list(list("type" = "ankan", "tiles" = tiles, "from" = active, "called" = 0))
	else
		for(var/list/group as anything in player.melds)
			if(group["type"] == "pon" && mj_kind(group["called"]) == mj_kind(tiles[1]))
				group["type"] = "kakan"
				group["tiles"] += tiles
				break
	pending_kan = null
	// 暗杠和加杠须等抢杠判定完成，不能在提交动作时提前播报。
	announce_voice(player, "kan")
	interrupt_first_turn()
	kan_count++
	pending_dora = TRUE
	if(closed)
		flip_kan_dora()
	player.remember_waits()
	draw_tile(active, TRUE)
