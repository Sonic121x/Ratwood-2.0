/datum/mj_game/proc/offer_discard(list/forbidden = list())
	clear_pending()
	phase = "discard"
	var/datum/mj_seat/player = seats[active]
	var/list/options = list()
	if(drawn)
		draw_options(player, options)
	var/can_declare = drawn && !player.riichi && player.points >= 1000 && wall.len >= 4 && player.closed_hand()
	var/list/checked = list()
	var/list/tenpai = list()
	for(var/tile in player.hand)
		if(player.riichi && tile != drawn)
			continue
		var/kind = mj_kind(tile)
		if(kind in forbidden)
			continue
		options += list(mj_option("discard", list(tile)))
		if(!can_declare)
			continue
		if(!(kind in checked))
			checked += kind
			if(length(player.waits_for(player.hand - tile)))
				tenpai += kind
		if(kind in tenpai)
			options += list(mj_option("riichi", list(tile)))
	player.ask(options)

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
	play_discard_sound()
	last_discard = tile
	drawn = 0
	rinshan = FALSE
	flip_kan_dora()
	notice = declare ? "[player.label]宣告立直！" : "[player.label]打出了一张牌。"
	offer_calls(tile)

/// 只在弃牌落定时选一次声音，刷新、重开窗口和查牌都不会补播。
/datum/mj_game/proc/play_discard_sound()
	var/clack = pick(
		'modular_z121/items/mahjong/sound/discard1.wav',
		'modular_z121/items/mahjong/sound/discard2.wav',
		'modular_z121/items/mahjong/sound/discard3.wav',
	)
	var/list/heard = list()
	for(var/datum/tgui/ui in table.open_uis)
		var/mob/listener = ui.user
		if(ui.closing || !ui.initialized || !listener?.client || (listener.client in heard))
			continue
		if(table.ui_status(listener, ui.state) < UI_UPDATE)
			continue
		heard += listener.client
		listener.playsound_local(null, clack, 46, FALSE, use_reverb = FALSE)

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
