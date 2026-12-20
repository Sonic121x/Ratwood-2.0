/datum/mj_game/proc/allow_ankan(datum/mj_seat/player, list/tiles)
	if(!player.riichi)
		return TRUE
	if(!(drawn in tiles))
		return FALSE
	var/list/new_waits = player.waits_for(player.hand - tiles, tiles)
	if(new_waits.len != player.waits.len)
		return FALSE
	for(var/kind in player.waits)
		if(!(kind in new_waits))
			return FALSE
	return TRUE

/datum/mj_game/proc/draw_options(datum/mj_seat/player, list/options)
	if((mj_kind(drawn) in player.waits) && score_win(player, drawn, TRUE))
		options += list(mj_option("tsumo"))
	var/list/counts = mj_counts(player.hand)
	if(uninterrupted && !player.river.len)
		var/orphans = 0
		for(var/kind in 1 to 34)
			if(counts[kind] && mj_terminal(kind))
				orphans++
		if(orphans >= 9)
			options += list(mj_option("abort"))
	if(!wall.len || kan_count >= 4)
		return
	for(var/kind in 1 to 34)
		if(counts[kind] == 4)
			var/list/tiles = player.held_kind(kind)
			if(allow_ankan(player, tiles))
				options += list(mj_option("ankan", tiles))
	if(player.riichi)
		return
	for(var/list/group as anything in player.melds)
		if(group["type"] != "pon")
			continue
		var/list/added = player.held_kind(mj_kind(group["called"]))
		if(added.len)
			options += list(mj_option("kakan", added))

/// 立直宣言牌无人荣和才扣点。双立直必须在未发生副露或暗杠的第一巡。
/datum/mj_game/proc/accept_riichi()
	if(!declaring)
		return
	var/datum/mj_seat/player = seats[active]
	player.riichi = declaring
	player.ippatsu = TRUE
	player.points -= 1000
	sticks++
	declaring = 0

/datum/mj_game/proc/interruption()
	var/ready_count = 0
	var/opening_wind = 0
	var/same_wind = uninterrupted
	var/kan_players = 0
	for(var/datum/mj_seat/player as anything in seats)
		if(player.riichi)
			ready_count++
		if(kan_count == 4)
			for(var/list/group as anything in player.melds)
				if(group["type"] in list("kan", "ankan", "kakan"))
					kan_players++
					break
		if(player.river.len != 1)
			same_wind = FALSE
		if(same_wind)
			var/kind = mj_kind(player.river[1]["tile"])
			if(kind < 28 || kind > 31 || (opening_wind && opening_wind != kind))
				same_wind = FALSE
			opening_wind = kind
	if(ready_count == 4)
		return "four_riichi"
	if(kan_players > 1)
		return "four_kans"
	if(same_wind)
		return "four_winds"
	return null
