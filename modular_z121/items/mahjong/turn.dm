/datum/mj_game/proc/offer_discard(list/forbidden = list())
	clear_pending()
	phase = "discard"
	var/datum/mj_seat/player = seats[active]
	var/list/options = list()
	if(drawn)
		draw_options(player, options)
	var/can_declare = drawn && !player.riichi && player.points >= 1000 && wall.len >= 4 && player.closed_hand()
	var/list/waits_by_kind = new/list(34)
	for(var/tile in player.hand)
		if(player.riichi && tile != drawn)
			continue
		var/kind = mj_kind(tile)
		if(kind in forbidden)
			continue
		options += list(mj_option("discard", list(tile)))
		if(!can_declare)
			continue
		if(isnull(waits_by_kind[kind]))
			waits_by_kind[kind] = player.waits_for(player.hand - tile)
		if(length(waits_by_kind[kind]))
			options += list(mj_option("riichi", list(tile)))
	if(player.status == "human")
		add_wait_previews(player, options, waits_by_kind)
	ask_player(player, options)

/datum/mj_game/proc/discard_tile(datum/mj_seat/player, tile, declare)
	if(declare)
		declaring = uninterrupted && !player.river.len ? 2 : 1
	player.hand -= tile
	sortInsert(player.hand)
	player.remember_waits()
	player.ippatsu = FALSE
	// 立直牌被鸣走时，下一张弃牌仍须横置。
	var/side = declare
	if(player.riichi && player.river.len)
		var/list/previous = player.river[player.river.len]
		side = previous["side"] && previous["taken"]
	player.river += list(list("tile" = tile, "side" = side, "taken" = FALSE))
	if(declare)
		announce_voice(player, "riichi")
	last_discard = tile
	drawn = 0
	rinshan = FALSE
	flip_kan_dora()
	notice = declare ? "[player.label]宣告立直！" : "[player.label]打出了一张牌。"
	offer_calls(tile)

/datum/mj_game/proc/choose(datum/mj_seat/player, list/option)
	if(stage != "play" || !option || !(option in player.choices))
		return FALSE
	if(player.status == "human" && base_time)
		player.bank = max(0, player.bank - max(0, world.time - player.asked_at - base_time))
	if(phase != "discard" && option["type"] != "ron" && player.find_action("ron"))
		player.missed = TRUE
	player.choices = list()
	player.revision++
	if(phase != "discard")
		player.answer = option
		resolve_calls()
		return TRUE
	switch(option["type"])
		if("discard", "riichi")
			discard_tile(player, option["tiles"][1], option["type"] == "riichi")
		if("ankan", "kakan")
			flip_kan_dora()
			pending_kan = option
			offer_calls(option["tiles"][1], TRUE)
		if("tsumo")
			win_hand(list(player), drawn, TRUE)
		if("abort")
			draw_hand("九种九牌")
	return TRUE
