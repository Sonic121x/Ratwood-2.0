// 本轮按账号记住主动选用的声音。试听、电脑补位和托管都不修改偏好。
/datum/player_details
	var/mj_voice_id = 0
	var/mj_preview_at = 0

/datum/mj_game
	var/list/announcements = list()
	var/announcement_timer
	var/voice_channel

/// 同桌共用一个频道。各客户端独立播放，切换试听会打断本人的上一段长台词。
/datum/mj_game/proc/play_clip(mob/listener, clip)
	if(!voice_channel)
		voice_channel = SSsounds.reserve_sound_channel_for_datum(src)
	listener.playsound_local(null, clip, 48, FALSE, channel = voice_channel, use_reverb = FALSE)

/datum/mj_game/proc/stop_clip(mob/listener)
	if(voice_channel && listener?.client)
		listener.stop_sound_channel(voice_channel)

/datum/mj_game/proc/assign_voices()
	var/list/available = list()
	for(var/i in 1 to voice_catalog.len)
		available += i
	for(var/datum/mj_seat/player as anything in seats)
		if(player.voice_id)
			available -= player.voice_id
	for(var/datum/mj_seat/player as anything in seats)
		if(!player.voice_id)
			player.voice_id = pick_n_take(available)

/datum/mj_game/proc/voice_clips(id)
	if(!isnum(id) || isnan(id) || id < 1 || id > voice_catalog.len || id != round(id))
		return null
	return voice_catalog[voice_catalog[id]]

/datum/mj_game/proc/voice_request(mob/user, datum/mj_seat/player, action, list/params)
	var/id = params["id"]
	var/list/clips = voice_clips(id)
	var/datum/player_details/details = user.client.player_details
	if(!clips || !details || player.status != "human")
		return FALSE
	if(action == "select_voice")
		details.mj_voice_id = id
		player.voice_id = id
		return TRUE
	var/cue = params["call"]
	if(!istext(cue) || !clips[cue] || world.time < details.mj_preview_at)
		return FALSE
	details.mj_preview_at = world.time + 1 SECONDS
	play_clip(user, clips[cue])
	// 试听不改变桌面状态，也不向其他窗口发送刷新。
	return FALSE

/datum/mj_game/proc/announce_voice(datum/mj_seat/player, cue)
	var/list/clips = voice_clips(player.voice_id)
	if(clips && clips[cue])
		announce_clip(clips[cue])

/// 记录发生该事件时已打开的窗口。换人、关窗再开或中途加入都不会收到旧消息。
/datum/mj_game/proc/announce_clip(clip)
	var/list/audience = list()
	for(var/datum/tgui/ui in table.open_uis)
		if(!ui.closing && !ui.opening && ui.initialized && ui.user?.client && table.ui_status(ui.user, ui.state) >= UI_UPDATE)
			audience += WEAKREF(ui)
	if(!audience.len)
		return
	announcements += list(list("clip" = clip, "audience" = audience))
	if(!announcement_timer)
		play_next_clip()

/datum/mj_game/proc/play_next_clip()
	announcement_timer = null
	if(QDELETED(table))
		return
	while(announcements.len)
		var/list/event = announcements[1]
		announcements.Cut(1, 2)
		var/clip = event["clip"]
		var/list/heard = list()
		for(var/datum/weakref/window_ref as anything in event["audience"])
			var/datum/tgui/ui = window_ref.resolve()
			var/mob/listener = ui?.user
			if(!listener?.client || ui.closing || !(ui in table.open_uis) || (listener.client in heard))
				continue
			if(table.ui_status(listener, ui.state) < UI_UPDATE)
				continue
			heard += listener.client
			play_clip(listener, clip)
		if(heard.len)
			// 宣言长短随角色而异。即使队列暂时为空，也给本段留出播放时间。
			var/duration = ROUND_UP(SSsounds.get_sound_length(clip)) || 1 SECONDS
			announcement_timer = addtimer(CALLBACK(src, PROC_REF(play_next_clip)), duration, TIMER_STOPPABLE)
			return

/datum/mj_game/proc/clear_announcements()
	if(announcement_timer)
		deltimer(announcement_timer)
		announcement_timer = null
	announcements.Cut()
	if(voice_channel && !QDELETED(src))
		for(var/datum/tgui/ui in table.open_uis)
			stop_clip(ui.user)
		SSsounds.free_sound_channel(voice_channel)
		voice_channel = null

/// 私人提示不排入公开语音，避免暴露他人是否有鸣牌或和牌机会。
/datum/mj_game/proc/prompt_player(datum/mj_seat/player, clip)
	if(player.status != "human")
		return
	var/mob/user = player.body?.resolve()
	if(!user?.client || user.ckey != player.account || !at_table(user))
		return
	for(var/datum/tgui/ui in table.open_uis)
		if(ui.user == user && !ui.closing && !ui.opening && ui.initialized && user.shared_ui_interaction(table) == UI_INTERACTIVE)
			user.playsound_local(null, clip, 42, FALSE, use_reverb = FALSE)
			return

/datum/mj_game/proc/ask_player(datum/mj_seat/player, list/options)
	player.choices = options
	player.asked_at = world.time
	player.revision++
	player.countdown_played = FALSE
	if(player.status == "human")
		// 同一组选项中可能有多种吃牌组合或多张立直宣言牌，只提示一次。
		for(var/list/option as anything in options)
			if(option["type"] != "discard" && option["type"] != "pass")
				prompt_player(player, 'modular_z121/items/mahjong/sound/effects/mj_btn_appear.ogg')
				break
	check_countdown(player)

/datum/mj_game/proc/check_countdown(datum/mj_seat/player)
	if(!base_time || player.countdown_played)
		return
	var/remaining = player.asked_at + base_time + player.bank - world.time
	if(remaining > 5 SECONDS)
		return
	// 即便此刻关窗或已托管，也不能在重开或接管时补响。
	player.countdown_played = TRUE
	if(remaining > 0)
		prompt_player(player, 'modular_z121/items/mahjong/sound/effects/mj_countdown5.ogg')
