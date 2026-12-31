/datum/mj_game/proc/can_watch(mob/user)
	if(!user?.client || !user.ckey || !table)
		return FALSE
	if(isobserver(user))
		// 占卜、窥视等临时视角也继承 observer，只有真正的幽灵可以查看暗牌。
		if(istype(user, /mob/dead/observer/screye) || istype(user, /mob/dead/observer/rogue/arcaneeye) || istype(user, /mob/dead/observer/eye))
			return FALSE
	else if(!isliving(user) || user.stat == DEAD)
		return FALSE
	var/turf/position = get_turf(user)
	if(!position || position.z != table.z || get_dist(position, table) > CARD_TABLE_LEAVE_RANGE)
		return FALSE
	return table in view(CARD_TABLE_LEAVE_RANGE, user)

/datum/mj_game/proc/at_table(mob/user)
	return isliving(user) && can_watch(user) && !ghost_viewers[user.ckey]

/datum/mj_game/proc/seat_for(mob/user)
	if(!user?.ckey)
		return null
	for(var/datum/mj_seat/player as anything in seats)
		if(player.account == user.ckey && player.body?.resolve() == user)
			return player
	return null

/datum/mj_game/proc/watch(datum/mj_seat/player, mob/user)
	// 托管位回座保留原声。中途接手电脑席时，未选过语音就沿用该席的随机语音。
	if(player.status != "away")
		player.voice_id = user.client.player_details?.mj_voice_id || player.voice_id
	player.status = "human"
	player.account = user.ckey
	player.body = WEAKREF(user)
	player.label = user.name
	player.revision++
	// 接管电脑或托管座位时沿用当前选项和倒计时。
	if(phase == "discard" && player.id == active && player.choices.len)
		add_wait_previews(player, player.choices)
	RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(on_lost))
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	start_clock()

/datum/mj_game/proc/unwatch(datum/mj_seat/player)
	var/mob/user = player.body?.resolve()
	if(user)
		UnregisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_MOVABLE_MOVED))

/datum/mj_game/proc/on_move(mob/user)
	SIGNAL_HANDLER
	if(!at_table(user))
		on_lost(user)

/datum/mj_game/proc/on_lost(mob/user)
	SIGNAL_HANDLER
	for(var/datum/mj_seat/player as anything in seats)
		if(player.status == "human" && player.body?.resolve() == user)
			leave_seat(player)
			SStgui.update_uis(table)
			return

/datum/mj_game/proc/check_seats()
	for(var/datum/mj_seat/player as anything in seats)
		if(player.status != "human")
			continue
		var/mob/user = player.body?.resolve()
		if(!at_table(user) || user.ckey != player.account || user.shared_ui_interaction(table) != UI_INTERACTIVE)
			leave_seat(player)

/datum/mj_game/proc/leave_seat(datum/mj_seat/player)
	if(stage == "lobby")
		stop_clip(player.body?.resolve())
	unwatch(player)
	player.revision++
	player.status = "away"
	if(stage == "lobby")
		var/index = player.id
		seats[index] = new /datum/mj_seat(index)
		qdel(player)
		generation++
		if(index == host_id)
			host_id = 0
			for(var/datum/mj_seat/other as anything in seats)
				if(other.status == "human")
					host_id = other.id
					break
		if(!host_id)
			stop_clock()
			clear_announcements()
		return
	if(!has_human())
		reset_lobby()
		return
	// 保留原角色弱引用和账号，托管位永远不会作为空位提供给他人。
	notice = "[player.label]离席，由电脑暂时代打。"

/datum/mj_game/proc/join(mob/user, index)
	if(!at_table(user))
		return FALSE
	var/datum/mj_seat/target
	if(index)
		if(stage == "lobby" || !isnum(index) || round(index) != index || index < 1 || index > 4)
			return FALSE
		target = seats[index]
		if(target.status == "away")
			if(seat_for(user) != target)
				return FALSE
		else if(target.status != "bot" || stage == "end")
			return FALSE
	else
		if(stage != "lobby")
			return FALSE
		for(var/datum/mj_seat/free as anything in seats)
			if(free.status == "empty")
				target = free
				break
	if(!target)
		return FALSE
	for(var/datum/mj_seat/player as anything in seats)
		if(player != target && (player.account == user.ckey || player.body?.resolve() == user))
			return FALSE
	watch(target, user)
	if(stage == "lobby")
		generation++
		if(!host_id)
			host_id = target.id
	else
		notice = "[target.label]接管了第 [target.id] 席。"
	return TRUE

/datum/mj_game/proc/set_clock(value)
	switch(value)
		if("standard")
			base_time = 5 SECONDS
			reserve = 20 SECONDS
		if("casual")
			base_time = 10 SECONDS
			reserve = 30 SECONDS
		if("slow")
			base_time = 15 SECONDS
			reserve = 60 SECONDS
		if("unlimited")
			base_time = 0
			reserve = 0
		else
			return FALSE
	clock_mode = value
	return TRUE
