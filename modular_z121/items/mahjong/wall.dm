/datum/mj_game/proc/deal()
	clear_announcements()
	ghost_viewers.Cut()
	stage = "play"
	result = null
	next_hand_at = 0
	kan_count = 0
	uninterrupted = TRUE
	pending_kan = null
	pending_dora = FALSE
	declaring = 0
	last_discard = 0
	wall = list()
	for(var/i in 1 to 136)
		wall += i
	shuffle_inplace(wall)
	dead_wall = wall.Copy(1, 15)
	wall.Cut(1, 15)
	indicators = list(dead_wall[5])
	for(var/datum/mj_seat/player as anything in seats)
		player.reset_hand(dealer, reserve)
		player.hand = wall.Copy(1, 14)
		wall.Cut(1, 14)
		sortInsert(player.hand)
		player.remember_waits()
	draw_tile(dealer)

/datum/mj_game/proc/hidden_indicators()
	var/list/hidden_tiles = list()
	for(var/i in 1 to indicators.len)
		hidden_tiles += dead_wall[4 + i * 2]
	return hidden_tiles

/datum/mj_game/proc/flip_kan_dora()
	if(pending_dora)
		indicators += dead_wall[5 + indicators.len * 2]
		pending_dora = FALSE
		announce_clip('modular_z121/items/mahjong/sound/effects/mj_new_dora.ogg')

/datum/mj_game/proc/draw_tile(index, replacement = FALSE)
	active = index
	var/datum/mj_seat/player = seats[active]
	if(!player.riichi)
		player.missed = FALSE
	rinshan = replacement
	// 岭上牌位于王牌最前四张。开杠时以牌山末张补回，王牌始终十四张。
	if(replacement)
		drawn = dead_wall[kan_count]
		dead_wall[kan_count] = wall[wall.len]
		wall.len--
	else
		drawn = wall[1]
		wall.Cut(1, 2)
	player.hand += drawn
	notice = "轮到[player.label]出牌。"
	offer_discard()

/datum/mj_game/proc/score_win(datum/mj_seat/player, win_tile, tsumo, chankan = FALSE)
	var/list/concealed = player.hand.Copy()
	if(tsumo)
		concealed -= win_tile
	else if(player.furiten())
		return null
	var/list/context = list(
		"seat" = player.wind,
		"round" = round_wind,
		"tsumo" = tsumo,
		"riichi" = player.riichi,
		"ippatsu" = player.ippatsu,
		"rinshan" = tsumo && rinshan,
		"chankan" = chankan,
		"last" = !wall.len && !(tsumo && rinshan),
		"first" = tsumo && uninterrupted && !player.river.len,
		"dora" = indicators,
		"ura" = hidden_indicators(),
	)
	return mj_score(concealed, player.melds, win_tile, context)
