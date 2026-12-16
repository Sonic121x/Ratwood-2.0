#define Z121_AUTO_FARTRAVEL_DELAY (30 MINUTES)

/mob/living
	var/tmp/z121_auto_fartravel_timer

// 变形和还原也会移交离线记录。沿用原断线时间，独立于管理员提醒计时。
/mob/living/mark_disconnected(since = world.time)
	. = ..(since)
	z121_cancel_auto_fartravel()
	if(QDELETED(src) || !ckey || QDELETED(mind))
		return
	var/mob/living/carbon/human/body = z121_fartravel_body()
	if(QDELETED(body))
		return
	var/remaining = max(1, last_logout_time + Z121_AUTO_FARTRAVEL_DELAY - world.time)
	z121_auto_fartravel_timer = addtimer(CALLBACK(src, PROC_REF(z121_try_auto_fartravel), last_logout_time, ckey, WEAKREF(mind), WEAKREF(body)), remaining, TIMER_STOPPABLE)

/mob/living/clear_disconnected()
	z121_cancel_auto_fartravel()
	return ..()

/mob/living/proc/z121_cancel_auto_fartravel()
	if(z121_auto_fartravel_timer)
		deltimer(z121_auto_fartravel_timer)
		z121_auto_fartravel_timer = null

// 管理员远行先解除法术变形，再从人形或狼人、荒野形态中取出原身。
/mob/living/proc/z121_fartravel_body()
	var/obj/shapeshift_holder/holder = get_shapeshift_holder()
	// 濒死软泥只能由复活流程安全还原，普通还原会触发原身死亡。
	if(holder && (holder.restoring || holder.shape != src || istype(holder, /obj/shapeshift_holder/ooze_death)))
		return
	var/mob/living/carbon/human/character = holder ? holder.stored : src
	if(!istype(character) || QDELETED(character) || character.stat == DEAD)
		return
	if(character != src && (character.key || character.mind))
		return
	var/mob/living/carbon/human/body = character.get_real_body()
	if(QDELETED(body) || body.stat == DEAD || body.is_shapeshift_shell())
		return
	if(body != character && (body.key || body.mind))
		return
	return body

/mob/living/proc/z121_try_auto_fartravel(since, account, datum/weakref/mind_ref, datum/weakref/body_ref)
	if(QDELETED(src) || !z121_auto_fartravel_timer || last_logout_time != since || ckey != account)
		return
	z121_auto_fartravel_timer = null
	if(world.time - since < Z121_AUTO_FARTRAVEL_DELAY || !is_disconnected_player() || GLOB.directory[account])
		return
	if(QDELETED(mind) || mind != mind_ref.resolve() || mind.current != src)
		return
	var/mob/living/carbon/human/body = z121_fartravel_body()
	if(!body || body != body_ref.resolve())
		return

	// 共生时操作者可能是副人格。双方均离线才可交给现有远行流程归还原主。
	var/datum/z121_hyde_session/pair = hyde_session
	if(pair)
		if(pair.moving || pair.host != src || pair.body != body || !pair.intact())
			return
		var/mob/camera/z121_hyde_seat/seat = pair.waiting()
		if(seat.client || GLOB.directory[seat.ckey])
			return
	else if(mind.z121_hyde_pair || ckey(mind.key) != account)
		return

	// 地图、事件和管理员均可调槽。以到期时实际回收的主职业总槽位为准。
	var/datum/job/role = SSjob.GetJob(mind.assigned_role)
	if(!role || (role.total_positions != 1 && role.total_positions != 2) || role.current_positions <= 0)
		return
	z121_auto_fartravel(src, body, role, world.time - since)

// 远行会删除当前形态和原身，提前保存公告和管理记录所需的文本。
/proc/z121_auto_fartravel(mob/living/player, mob/living/carbon/human/body, datum/job/role, time_away)
	var/role_title = role.get_used_title(body)
	if(role_title == role.title)
		role_title = get_job_title_display(role.title)
	var/public_title = (role.hidden_job || role.obsfuscated_job) ? "" : role_title
	var/announcement = "[html_encode(public_title)][html_encode(body.real_name)]已启程远行。"
	var/account = player.hyde_session ? "[player.hyde_session.owner_id]（共生账号 [player.hyde_session.guest_id]）" : player.ckey
	var/details = "[account] 的角色 [body.real_name]（[role_title]）已连续离线 [DisplayTimeText(time_away, 1, TRUE)]"
	var/occupied = role.current_positions
	var/success = player.admin_fartravel(null)
	if(success)
		if(SSticker.rulermob == body || SSticker.rulermob == player)
			SSticker.rulermob = null
		if(SSticker.regentmob == body || SSticker.regentmob == player)
			SSticker.regentmob = null
	var/completed = success && QDELETED(body) && role.current_positions == occupied - 1
	var/report = "[details]，[completed ? "已自动远行并释放职位" : "自动远行未完成，请检查角色及职位名额"]。"
	log_admin(report)
	message_admins(span_adminnotice(html_encode(report)))
	if(completed)
		scom_announce(announcement)

#undef Z121_AUTO_FARTRAVEL_DELAY
