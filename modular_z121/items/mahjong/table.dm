/datum/mj_game
	var/obj/structure/mahjong_table/table
	var/list/seats = list()
	/// 本次发牌后收到过全知手牌的账号，按桌隔离，换角色或重连仍有效。
	var/list/ghost_viewers = list()
	var/stage = "lobby"
	var/mode = "east"
	var/clock_mode = "casual"
	var/base_time = 10 SECONDS
	var/reserve = 30 SECONDS
	var/host_id = 0
	var/dealer = 1
	var/round_wind = 28
	var/kyoku = 1
	var/honba = 0
	var/sticks = 0
	var/active = 1
	var/phase
	var/list/wall = list()
	var/list/dead_wall = list()
	var/list/indicators = list()
	var/kan_count = 0
	var/pending_dora = FALSE
	var/uninterrupted = TRUE
	var/drawn = 0
	var/rinshan = FALSE
	var/last_discard = 0
	var/declaring = 0
	var/list/pending_kan
	var/list/result
	var/next_hand_at = 0
	var/notice = "入座后即可开局，空位会由电脑补齐。"
	var/timer
	var/generation = 0
	var/refresh_at = 0

/datum/mj_game/New(obj/structure/mahjong_table/owner)
	. = ..()
	table = owner
	for(var/i in 1 to 4)
		seats += new /datum/mj_seat(i)

/datum/mj_game/Destroy()
	stop_clock()
	clear_announcements()
	for(var/datum/mj_seat/player as anything in seats)
		unwatch(player)
	QDEL_LIST(seats)
	table = null
	return ..()

/datum/mj_game/proc/has_human()
	for(var/datum/mj_seat/player as anything in seats)
		if(player.status == "human")
			return TRUE
	return FALSE

/datum/mj_game/proc/start_match()
	assign_voices()
	for(var/datum/mj_seat/player as anything in seats)
		if(player.status == "empty")
			player.status = "bot"
	// 本场固定座位 1 为起庄，随机重排后即可用座位编号打破同分。
	shuffle_inplace(seats)
	for(var/i in 1 to 4)
		var/datum/mj_seat/player = seats[i]
		player.id = i
		player.points = 25000
		if(player.status == "bot")
			player.label = "电脑 [i]"
	host_id = 0
	dealer = 1
	round_wind = 28
	kyoku = 1
	honba = 0
	sticks = 0
	deal()

/datum/mj_game/proc/reset_lobby()
	stop_clock()
	clear_announcements()
	ghost_viewers.Cut()
	generation++
	stage = "lobby"
	phase = null
	host_id = 0
	result = null
	pending_kan = null
	next_hand_at = 0
	wall = list()
	dead_wall = list()
	indicators = list()
	drawn = 0
	last_discard = 0
	declaring = 0
	round_wind = 28
	kyoku = 1
	dealer = 1
	active = 1
	honba = 0
	sticks = 0
	notice = "入座后即可开局，空位会由电脑补齐。"
	for(var/i in 1 to 4)
		var/datum/mj_seat/player = seats[i]
		if(player.status == "human")
			player.reset_hand(1, 0)
			var/mob/user = player.body?.resolve()
			player.voice_id = user?.client?.player_details?.mj_voice_id || 0
			player.points = 25000
			if(!host_id)
				host_id = i
		else
			qdel(player)
			seats[i] = new /datum/mj_seat(i)
	if(host_id)
		start_clock()

/datum/mj_game/proc/visible_tiles()
	var/list/visible = indicators.Copy()
	for(var/datum/mj_seat/other as anything in seats)
		for(var/list/entry as anything in other.river)
			// 被吃、碰、杠走的牌已经包含在面子里。
			if(!entry["taken"])
				visible += entry["tile"]
		visible += other.tiles_in_melds()
	return visible

/datum/mj_game/proc/clear_pending()
	generation++
	for(var/datum/mj_seat/player as anything in seats)
		player.clear_request()

/datum/mj_game/proc/interrupt_first_turn()
	uninterrupted = FALSE
	for(var/datum/mj_seat/player as anything in seats)
		player.ippatsu = FALSE
