// 旁观席只承接玩家的连接。心智、技能、身份和物品始终留在同一具身体上。
/mob/camera/z121_hyde_seat
	name = "沉睡的人格"
	real_name = "沉睡的人格"
	anchored = TRUE
	notransform = TRUE
	sight = BLIND
	see_in_dark = 0
	see_invisible = 0
	var/datum/z121_hyde_session/session
	var/mob/living/body
	var/datum/group_mindlink_view/z121_hyde_audio/audio_feed
	var/list/borrowed_masks
	var/list/blocked_actions = list()
	var/senses_revision = 0

/mob/camera/z121_hyde_seat/Initialize(mapload, datum/z121_hyde_session/owner_session)
	. = ..()
	if(!ishuman(loc) || QDELETED(owner_session))
		return INITIALIZE_HINT_QDEL
	body = loc
	session = owner_session
	// 不作为独立听者加入附近对话，避免从身体听不到的位置再接收一遍。
	lose_hearing_sensitivity()
	verbs -= list(/mob/camera/verb/ghost, /mob/verb/returntolobby)

/mob/camera/z121_hyde_seat/sync_mind()
	return

/mob/camera/z121_hyde_seat/mind_initialize()
	return

/mob/camera/z121_hyde_seat/Login()
	. = ..()
	// 解除共生时副人格只借道此席位离体，不能启动新的视听链接。
	if(!client || QDELETED(body) || QDELETED(session))
		return
	remove_verb(client, GLOB.ghost_verbs)
	// 切换 key 不会自动停止旧区域底噪。后续只从身体获准收听的通道取声。
	SSambience.remove_ambience_client(client)
	SSdroning.kill_loop(client)
	SSdroning.kill_rain(client)
	stop_sound_channel(CHANNEL_WEATHER)
	if(length(body.group_mindlink_scene_channels))
		INVOKE_ASYNC(src, PROC_REF(stop_prior_sounds), client, body, senses_revision)
	INVOKE_ASYNC(src, PROC_REF(start_senses))

/mob/camera/z121_hyde_seat/proc/stop_prior_sounds(client/listener, mob/living/source, revision)
	// 等待客户端回复期间可能发生交接、变身、掉线甚至销毁席位。
	var/list/sounds = listener.SoundQuery()
	if(QDELETED(src) || QDELETED(session) || QDELETED(source) || source != body || !listener || client != listener || senses_revision != revision)
		return
	for(var/sound/playing in sounds)
		if(body.group_mindlink_scene_channels?["[playing.channel]"] == playing.file)
			stop_sound_channel(playing.channel)

/mob/camera/z121_hyde_seat/proc/start_senses()
	if(!client || QDELETED(body) || QDELETED(session))
		return
	RegisterSignal(body, list(COMSIG_MOB_UPDATE_SIGHT, COMSIG_MOB_STATCHANGE), PROC_REF(sync_vision), override = TRUE)
	sync_senses()

// 只接受共生管理器已核准的形态。先释放旧视角与音效，再绑定新形态。
/mob/camera/z121_hyde_seat/proc/follow_host()
	stop_senses()
	body = session.host
	forceMove(body)

/mob/camera/z121_hyde_seat/Logout()
	stop_senses()
	return ..()

/mob/camera/z121_hyde_seat/Destroy()
	stop_senses()
	session = null
	body = null
	return ..()

/mob/camera/z121_hyde_seat/proc/linked()
	return client && !QDELETED(session) && !session.moving && !QDELETED(body) && session.host == body && loc == body && body.hyde_session == session && body.client && body.stat == CONSCIOUS && !body.IsUnconscious()

// 只有 /client 的 LOOC 和范围细语在此查询听者。角色对白仍走全局查询，旁观席不恢复独立听觉。
/client/proc/get_hearers_in_view(view_radius, atom/source, contents_type = RECURSIVE_CONTENTS_HEARING_SENSITIVE)
	. = global.get_hearers_in_view(view_radius, source, contents_type)
	if(source == mob && contents_type == RECURSIVE_CONTENTS_HEARING_SENSITIVE)
		z121_add_hyde_looc_seats(.)

/client/proc/get_hearers_in_range(range, atom/source, contents_type = RECURSIVE_CONTENTS_HEARING_SENSITIVE)
	. = global.get_hearers_in_range(range, source, contents_type)
	if(source == mob && contents_type == RECURSIVE_CONTENTS_HEARING_SENSITIVE)
		z121_add_hyde_looc_seats(.)

// 只补入已在范围内的身体对应的沉睡人格。由频道按各自的 OOC 开关和管理员权限投递。
/proc/z121_add_hyde_looc_seats(list/listeners)
	for(var/mob/living/host in listeners)
		if(!host.hyde_session)
			continue
		var/datum/z121_hyde_session/session = host.z121_current_hyde()
		var/mob/camera/z121_hyde_seat/seat = session?.waiting()
		if(seat?.client)
			listeners |= seat

/mob/camera/z121_hyde_seat/proc/sync_senses()
	if(!client)
		return
	// 客户端登录时可能自带行动。按钮能绕过地图点击入口，需单独拦截。
	for(var/datum/action/action as anything in actions)
		if(!(action in blocked_actions))
			blocked_actions += action
			RegisterSignal(action, COMSIG_ACTION_TRIGGER, PROC_REF(block_action))
	sync_vision()
	if(!linked() || body.group_mindlink_view || !body.can_hear())
		QDEL_NULL(audio_feed)
		return
	if(QDELETED(audio_feed))
		audio_feed = new(src)
	audio_feed.process_senses()

/mob/camera/z121_hyde_seat/proc/block_action(datum/action/action)
	SIGNAL_HANDLER
	if(action.owner == src)
		return COMPONENT_ACTION_BLOCK_TRIGGER

/mob/camera/z121_hyde_seat/proc/sync_vision()
	SIGNAL_HANDLER
	if(!client)
		return
	if(borrowed_masks)
		client.screen -= borrowed_masks
		borrowed_masks = null
	// 不转播借眼、占据或其他远端视角，身体失去感知时也不保留相机的默认夜视。
	if(!linked() || body.client.eye != body || is_blind(body))
		sight = BLIND
		see_in_dark = 0
		see_invisible = 0
		overlay_fullscreen("hyde_blind", /atom/movable/screen/fullscreen/blackimageoverlay)
		return
	if(client.eye != body)
		reset_perspective(body)
	if(client.view != body.client.view)
		client.change_view(body.client.view)
	clear_fullscreen("hyde_blind", FALSE)
	sight = body.sight
	see_in_dark = body.see_in_dark
	see_invisible = body.see_invisible
	lighting_alpha = body.lighting_alpha
	sync_lighting_plane_alpha()
	client.color = body.client.color
	if(eye_blurry != body.eye_blurry)
		set_blurriness(body.eye_blurry)
	// 仅借用不可点击的遮罩，转身和眼伤对视角的影响会随本体的 HUD 即时更新。
	if(body.hud_used?.fov && body.hud_used.fov_blocker)
		borrowed_masks = list(body.hud_used.fov, body.hud_used.fov_blocker)
		for(var/category in list("blind", "tint", "nearsighted", "dust", "inqvision"))
			var/atom/movable/screen/fullscreen/mask = body.screens[category]
			if(mask && !mask.mouse_opacity)
				borrowed_masks |= mask
		client.screen |= borrowed_masks

/mob/camera/z121_hyde_seat/proc/stop_senses()
	senses_revision++
	if(body)
		UnregisterSignal(body, list(COMSIG_MOB_UPDATE_SIGHT, COMSIG_MOB_STATCHANGE))
	for(var/datum/action/action as anything in blocked_actions)
		if(!QDELETED(action))
			UnregisterSignal(action, COMSIG_ACTION_TRIGGER)
	blocked_actions.Cut()
	QDEL_NULL(audio_feed)
	if(client)
		if(borrowed_masks)
			client.screen -= borrowed_masks
		client.color = ""
		reset_perspective(src)
	borrowed_masks = null
	clear_fullscreen("hyde_blind", FALSE)
	sight = BLIND
	see_in_dark = 0
	see_invisible = 0

// 直接复用群体心灵链接的声音通道、音量偏好和退场清理。席位没有活体观看者，
// 不启动该法术的施法、行动封锁和视角切换，生命周期由席位统一管理。
/datum/group_mindlink_view/z121_hyde_audio
	var/mob/camera/z121_hyde_seat/seat

/datum/group_mindlink_view/z121_hyde_audio/New(mob/camera/z121_hyde_seat/receiver)
	seat = receiver
	target = seat.body
	view_client = seat.client
	LAZYADD(target.group_mindlink_sense_watchers, src)
	RegisterSignal(target, COMSIG_MOVABLE_HEAR, PROC_REF(hear_target))

/datum/group_mindlink_view/z121_hyde_audio/Destroy()
	seat = null
	return ..()

/datum/group_mindlink_view/z121_hyde_audio/senses_valid()
	return !QDELETED(src) && !QDELETED(seat) && seat.client == view_client && seat.linked() && !target.group_mindlink_view

/datum/group_mindlink_view/z121_hyde_audio/hear_target(datum/source, list/hearing_args)
	if(!senses_valid() || !target.can_hear())
		return
	var/atom/movable/speaker = hearing_args[2]
	var/raw_message = hearing_args[4]
	if(QDELETED(speaker) || !group_mindlink_local_speech(speaker, hearing_args[5], hearing_args[7], hearing_args[3]))
		return
	if(last_heard_at == world.time && last_heard_speaker == REF(speaker) && last_heard_text == raw_message)
		return
	last_heard_at = world.time
	last_heard_speaker = REF(speaker)
	last_heard_text = raw_message
	// 用身体收到的低语片段、身份识别和语言能力生成纯文本，不能带入操作链接。
	var/list/spans = hearing_args[6]
	var/rendered = target.compose_message(speaker, hearing_args[3], raw_message, null, spans?.Copy(), hearing_args[7])
	to_chat(seat, span_notice(html_encode(group_mindlink_plain_text(rendered))))

/mob/camera/z121_hyde_seat/Move(atom/newloc, direct, glide_size_override)
	return FALSE

/mob/camera/z121_hyde_seat/forceMove(atom/destination)
	if(destination == body && !QDELETED(body))
		return ..()
	return FALSE

/mob/camera/z121_hyde_seat/incapacitated(ignore_restraints = FALSE, ignore_grab = TRUE, check_immobilized = FALSE)
	return TRUE

/mob/camera/z121_hyde_seat/can_interact_with(atom/A)
	return FALSE

/mob/camera/z121_hyde_seat/ClickOn(atom/A, params)
	return

/mob/camera/z121_hyde_seat/DblClickOn(atom/A, params)
	return

/mob/camera/z121_hyde_seat/MouseWheelOn(atom/A, delta_x, delta_y, params)
	return

/mob/camera/z121_hyde_seat/run_examinate(atom/A)
	return

/mob/camera/z121_hyde_seat/linepoint(atom/pointed_atom)
	return FALSE

/mob/camera/z121_hyde_seat/can_speak()
	return FALSE

/mob/camera/z121_hyde_seat/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null, message_range = 7, message_mode = null)
	if(!forced && client && z121_current_hyde())
		to_chat(src, span_notice("我还在沉睡，无法开口。使用「化身博士」栏的「心灵交流（人格）」与另一人格交谈。"))
	return FALSE

/mob/camera/z121_hyde_seat/can_hear()
	return FALSE

/mob/camera/z121_hyde_seat/show_message(msg, type, alt_msg, alt_type)
	return
