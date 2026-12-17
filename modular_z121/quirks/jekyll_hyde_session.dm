#define Z121_HYDE_TURN (6 MINUTES)
#define Z121_HYDE_MIN_TURN (1 MINUTES)
#define Z121_HYDE_OFFER (20 SECONDS)

/mob/living
	var/datum/z121_hyde_session/hyde_session

/datum/mind
	// 只在共生期间登记。大厅玩家同样能成为 mind.current，不能从那里推断共生关系。
	var/tmp/datum/z121_hyde_session/z121_hyde_pair

/mob/living/carbon/human/proc/z121_hyde_available()
	return !QDELETED(src) && !hyde_session && !z121_active_hyde_form && client && stat == CONSCIOUS && !advsetup && !notransform && !z121_hyde_editing() \
		&& !QDELETED(mind) && !mind.z121_hyde_pair && mind.current == src && ckey(mind.key) == ckey && !is_shapeshift_shell() \
		&& !legilimency_session && !mind.legilimency_session && !z121_hyde_conflicting_trauma() && !z121_sling_blocks_ability(src, FALSE)

// Login 会两次同步心智。换的是操作者，原主的心智、诅咒、记忆与职业始终留在身体上。
/mob/living/sync_mind()
	if(hyde_session && mind && mind == hyde_session.soul && mind.current == src && hyde_session.participant(ckey))
		mind.active = TRUE
		return
	return ..()

// 这些离魂操作直接移动 key，归体时也不会检查接管者的心智。
/mob/living/scry_ghost()
	if(hyde_session)
		REMOVE_TRAIT(src, TRAIT_NOSSDINDICATOR, "blackmirror")
		to_chat(src, span_warning("两道意识仍缠在一起。结束共生后才能离体窥视。"))
		return
	return ..()

/mob/living/scry(can_reenter_corpse = TRUE, force_respawn = FALSE, drawskip)
	if(hyde_session)
		to_chat(src, span_warning("结束共生后才能将意识注入夜之眼。"))
		return
	return ..()

// 参考 Bubber 的双重人格互斥检查。直接添加和随机抽取都在创建新席位、招募幽灵前拦截。
/obj/item/organ/brain/can_gain_trauma(datum/brain_trauma/trauma, resilience)
	if(owner?.hyde_session && (ispath(trauma, /datum/brain_trauma/severe/split_personality) || istype(trauma, /datum/brain_trauma/severe/split_personality)))
		return FALSE
	return ..()

// 带有既存脑伤的脑器官移植时直接重放 on_gain，保留脑伤，在它建立席位前结束共生。
/datum/brain_trauma/severe/on_gain()
	if(istype(src, /datum/brain_trauma/severe/split_personality))
		owner?.hyde_session?.finish("移植的脑器官带有双重人格")
	return ..()

/datum/brain_trauma/severe/split_personality/switch_personalities()
	owner?.hyde_session?.finish("双重人格脑伤")
	return ..()

/mob/living/proc/z121_hyde_conflicting_trauma()
	if(!iscarbon(src))
		return FALSE
	var/mob/living/carbon/carbon = src
	return carbon.has_trauma_type(/datum/brain_trauma/severe/split_personality, TRAUMA_RESILIENCE_ABSOLUTE)

/datum/z121_hyde_session
	/// 原身持有怪癖和职业。当前形态持有心智、客户端及操作权限。
	var/mob/living/carbon/human/body
	var/mob/living/host
	var/datum/mind/soul
	var/datum/component/z121_jekyll_hyde/bond
	var/mob/camera/z121_hyde_seat/owner_seat
	var/mob/camera/z121_hyde_seat/guest_seat
	var/datum/z121_hyde_form/form
	var/datum/z121_hyde_appearance/profile
	var/owner_id
	var/guest_id
	var/alias
	var/guest_active = FALSE
	var/moving = FALSE
	var/move_timer
	var/generation = 0
	var/deadline = 0
	var/next_warning = 30 SECONDS
	var/datum/z121_hyde_offer/offer
	var/exchanging
	var/role_snapshot
	var/next_check = 0
	var/end_reason = "共生已解除"
	var/static/list/controls = list(/mob/proc/z121_hyde_handoff, /mob/proc/z121_hyde_communicate, /mob/proc/z121_hyde_status, /mob/proc/z121_hyde_leave)

// key 变更会调用外部 Login、Logout 及信号。若其中途异常，不能永久跳过 process 的归属检查。
/datum/z121_hyde_session/proc/begin_move()
	suspend_panels()
	moving = TRUE
	move_timer = addtimer(CALLBACK(src, PROC_REF(move_timed_out)), 30 SECONDS, TIMER_STOPPABLE)

/datum/z121_hyde_session/proc/move_timed_out()
	move_timer = null
	if(moving)
		finish("控制权转移超时")

/datum/z121_hyde_session/proc/end_move()
	if(move_timer)
		deltimer(move_timer)
		move_timer = null
	moving = FALSE

/datum/z121_hyde_session/proc/start(mob/living/carbon/human/body, mob/dead/observer/partner, alias, datum/component/z121_jekyll_hyde/bond)
	if(src.body || !bond?.active_for(body) || !body.z121_hyde_available())
		return FALSE
	if(!z121_hyde_ghost_available(partner, partner?.client, body) || !z121_hyde_name_available(alias, body))
		return FALSE
	src.body = body
	host = body
	soul = body.mind
	src.bond = bond
	src.alias = alias
	owner_id = body.ckey
	guest_id = partner.ckey
	begin_move()
	body.hyde_session = src
	soul.z121_hyde_pair = src
	owner_seat = new(body, src)
	guest_seat = new(body, src)
	if(QDELETED(owner_seat) || QDELETED(guest_seat))
		return FALSE
	guest_seat.key = partner.key
	if(!intact() || !body.client || !guest_seat.client)
		return FALSE
	bond.remember_pair(src)
	for(var/mob/position as anything in list(body, owner_seat, guest_seat))
		bind_controls(position)
		RegisterSignal(position, COMSIG_QDELETING, PROC_REF(participant_lost))
	add_verb(guest_seat, /mob/proc/z121_hyde_customize)
	RegisterSignal(body, COMSIG_MOB_DEATH, PROC_REF(on_death))
	RegisterSignal(soul, COMSIG_QDELETING, PROC_REF(participant_lost))
	RegisterSignal(soul, COMSIG_MIND_TRANSFERRED, PROC_REF(mind_moved))
	START_PROCESSING(SSprocessing, src)
	end_move()
	reset_turn()
	announce(span_boldnotice("我与另一个自己共用一具身体。副人格的名字是「[html_encode(alias)]」。主人格先掌控 6 分钟，满 1 分钟可协商交接。"))
	announce(span_notice("在「化身博士」栏点击「心灵交流（人格）」或「查看人格状态」可打开共生面板，私下交谈、申请交接或结束共生。等待时只能通过身体感知外界。"))
	announce(span_notice("副人格掌控原身时，力量和意志各提高 2 点，智力和感知各降低 2 点。变身期间沿用该形态的属性，轮换照常进行。"))
	record("配对成功")
	if(!profile.locked)
		INVOKE_ASYNC(src, PROC_REF(offer_appearance))
	return TRUE

/datum/z121_hyde_session/proc/bind_controls(mob/position)
	add_verb(position, controls)
	RegisterSignal(position, list(COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT), PROC_REF(connection_changed))
	if(isliving(position))
		RegisterSignal(position, COMSIG_MOB_BEFORE_SPELL_CAST, PROC_REF(before_spell))

/datum/z121_hyde_session/proc/unbind_controls(mob/position)
	UnregisterSignal(position, list(COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, COMSIG_MOB_BEFORE_SPELL_CAST))
	remove_verb(position, controls)

/datum/z121_hyde_session/proc/participant(id)
	return id && (id == owner_id || id == guest_id)

/datum/z121_hyde_session/proc/waiting()
	return guest_active ? owner_seat : guest_seat

/datum/z121_hyde_session/proc/link_intact(returning = FALSE)
	if(QDELETED(src) || QDELETED(body) || body.hyde_session != src || body.stat == DEAD || QDELETED(host) || host.hyde_session != src || (!returning && host.stat == DEAD))
		return FALSE
	if(QDELETED(soul) || soul.z121_hyde_pair != src || host.mind != soul || soul.current != host || ckey(soul.key) != owner_id)
		return FALSE
	if(!bond?.active_for(body) || QDELETED(owner_seat) || QDELETED(guest_seat))
		return FALSE
	if(owner_seat.loc != host || guest_seat.loc != host || body.legilimency_session || host.legilimency_session || soul.legilimency_session)
		return FALSE
	return !body.z121_hyde_conflicting_trauma() && (host == body || !host.z121_hyde_conflicting_trauma())

/datum/z121_hyde_session/proc/intact(returning = FALSE)
	if(!link_intact(returning))
		return FALSE
	if(guest_active)
		return host.ckey == guest_id && owner_seat.ckey == owner_id && !guest_seat.key
	return host.ckey == owner_id && guest_seat.ckey == guest_id && !owner_seat.key

/datum/z121_hyde_session/proc/announce(message)
	to_chat(host, message)
	to_chat(waiting(), message)

/datum/z121_hyde_session/proc/record(reason)
	log_admin("化身博士 [owner_id]（原主）与 [guest_id]（[alias]）：[reason]，原身 [body?.real_name]，当前形态 [host?.name]，操作者 [host?.ckey || "无"]。")

/datum/z121_hyde_session/proc/connection_changed(mob/source)
	SIGNAL_HANDLER
	if(moving || QDELETED(src))
		return
	// Logout 信号早于客户端分离。先废弃弹窗，等 Login/Logout 完成再决定是否接管。
	cancel_reopen(source)
	cancel_prompts()
	deadline = 0
	next_check = 0
	addtimer(CALLBACK(src, PROC_REF(refresh_chat)), 1, TIMER_UNIQUE)
	addtimer(CALLBACK(src, PROC_REF(process)), 1, TIMER_UNIQUE)

/datum/z121_hyde_session/proc/participant_lost(datum/source)
	SIGNAL_HANDLER
	finish("身体、心智或旁观席已变更")

/datum/z121_hyde_session/proc/on_death()
	SIGNAL_HANDLER
	// 死亡也可能恰逢两个账号都在等待席，按实际连接通知副人格。
	var/mob/guest = guest_seat?.ckey == guest_id ? guest_seat : host
	if(guest?.ckey == guest_id)
		to_chat(guest, span_notice("共同的躯体已经失去了生命，我与他的联系也随之断裂。倘若他能够重返人世，或许还会再次唤醒我……"))
	bond?.note_hyde_death()
	finish("身体死亡")

/datum/z121_hyde_session/proc/before_spell(mob/source, datum/action/cooldown/spell/spell)
	SIGNAL_HANDLER
	if(istype(spell, /datum/action/cooldown/spell/conjure_projection))
		to_chat(source, span_warning("结束共生后才能投射灵体。"))
		return SPELL_CANCEL_CAST

/datum/z121_hyde_session/proc/cancel_prompts()
	generation++
	if(exchanging)
		deltimer(exchanging)
		exchanging = null
	cancel_offer()
	cancel_confirmations()
	cancel_appearance()

/datum/z121_hyde_session/proc/reset_turn()
	cancel_prompts()
	next_warning = 30 SECONDS
	var/mob/camera/z121_hyde_seat/seat = waiting()
	deadline = host.client && seat.client ? world.time + Z121_HYDE_TURN : 0
	refresh_chat()
	INVOKE_ASYNC(seat, TYPE_PROC_REF(/mob/camera/z121_hyde_seat, sync_senses))

// 招募时已检查资格。身份改变、重连及轮换时重新检查，不能借用另一名玩家的职业权限。
/datum/z121_hyde_session/proc/roles()
	var/list/ranks = list(body.job, body.advjob, soul.assigned_role, soul.special_role)
	for(var/datum/antagonist/role as anything in soul.antag_datums)
		ranks += "[role.type]/[role.job_rank]"
	return ranks.Join("|")

/datum/z121_hyde_session/proc/verify_guest(ticket = null)
	var/client/player = guest_active ? host.client : guest_seat.client
	if(!player)
		return TRUE
	var/revision = generation
	var/snapshot = roles()
	var/allowed = z121_hyde_eligible(player, body, soul)
	if(moving || exchanging != ticket || !intact() || revision != generation || !player || player.ckey != guest_id \
		|| player.mob != (guest_active ? host : guest_seat) || snapshot != roles())
		return FALSE
	if(!allowed)
		finish("副人格不再符合身份要求")
		return FALSE
	role_snapshot = snapshot
	next_check = world.time + 1 MINUTES
	return TRUE

/datum/z121_hyde_session/process()
	if(moving || QDELETED(src))
		return
	if(!intact())
		finish("共生条件已失效")
		return
	if(exchanging)
		return
	if((world.time >= next_check || role_snapshot != roles()) && !verify_guest())
		return
	var/mob/camera/z121_hyde_seat/seat = waiting()
	if(!host.client && seat.client)
		exchange("断线接管")
		return
	// 环境音查询可能等待客户端，不让它拖延轮换或在交接后继续处理旧席位。
	INVOKE_ASYNC(seat, TYPE_PROC_REF(/mob/camera/z121_hyde_seat, sync_senses))
	if(!host.client || !seat.client)
		if(deadline)
			reset_turn()
		return
	if(!deadline)
		reset_turn()
		record("双方重新上线")
		announce(span_notice("我又感觉到了另一个人的存在。当前人格的 6 分钟重新起算。"))
		return
	var/remaining = deadline - world.time
	if(remaining <= 0)
		exchange("限时轮换")
	else if(next_warning && remaining <= next_warning)
		var/seconds = remaining <= 10 SECONDS ? 10 : 30
		next_warning = seconds == 30 ? 10 SECONDS : 0
		to_chat(host, span_warning("[guest_active ? "另一个我正逐渐醒来……" : "我的身体开始不受控制地抽搐……他快醒了。"]（还剩 [seconds] 秒）"))
		to_chat(seat, span_notice("身体正逐渐回应我的意志……还有 [seconds] 秒就轮到我了。"))

/datum/z121_hyde_session/proc/exchange_check_timeout(revision)
	if(QDELETED(src) || !exchanging || revision != generation)
		return
	exchanging = null
	record("交接资格复核超时，保留原操作者")
	refresh_chat()

// 两个账号暂时都在各自席位时才可以写入空身体。key 赋值会同步触发外部登录、登出逻辑。
/datum/z121_hyde_session/proc/parked(mob/living/expected_host, revision)
	return moving && generation == revision && host == expected_host && link_intact() && !host.key && !host.client \
		&& owner_seat.ckey == owner_id && guest_seat.ckey == guest_id

// 接手失败时形态尚未变化，恢复旧 key 即可；双方都已离线也保留原形态与归属。
/datum/z121_hyde_session/proc/restore_driver(mob/living/expected_host, revision, mob/camera/z121_hyde_seat/outgoing)
	if(!parked(expected_host, revision) || outgoing == waiting())
		finish("交接中断，原身体或席位已变更")
		return
	host.key = outgoing.key
	if(QDELETED(src))
		return
	if(host != expected_host || revision != generation || !intact())
		finish("交接中断，恢复控制失败")
		return
	soul.active = TRUE
	next_check = 0
	end_move()
	refresh_body()
	reset_turn()
	record("接手者连接或资格已变更，已恢复原操作者")
	announce(span_notice("交接中断，身体仍由原来的人格掌控。"))

/datum/z121_hyde_session/proc/exchange(reason, consent_until = 0)
	if(moving || exchanging || !intact())
		return
	var/mob/living/expected_host = host
	var/mob/camera/z121_hyde_seat/incoming = waiting()
	var/mob/camera/z121_hyde_seat/outgoing = guest_active ? guest_seat : owner_seat
	var/client/candidate = incoming.client
	var/client/driver = host.client
	if(!candidate || (consent_until && !driver))
		return

	// 资格查询可能等待数据库。此时仍允许断线、变身或解除共生，它们会取消本次查询的交接资格。
	var/revision = generation
	var/ticket = addtimer(CALLBACK(src, PROC_REF(exchange_check_timeout), revision), 30 SECONDS, TIMER_STOPPABLE)
	exchanging = ticket
	refresh_chat()
	var/allowed = verify_guest(ticket)
	if(QDELETED(src) || exchanging != ticket || generation != revision)
		return
	deltimer(ticket)
	exchanging = null
	if(!allowed || moving || !intact() || host != expected_host || incoming != waiting() || !candidate || incoming.client != candidate \
		|| candidate.mob != incoming || host.client != driver || (consent_until && (!driver || world.time >= consent_until || z121_sling_blocks_ability(host, FALSE))))
		record("交接取消，资格、操作者或请求有效期已变更")
		if(consent_until && !moving && intact())
			announce(span_notice("交接请求已失效，身体仍由原来的人格掌控。"))
		refresh_chat()
		return

	begin_move()
	cancel_prompts()
	revision = generation
	if(!intact() || host != expected_host || outgoing.client || host.client != driver)
		finish("交接前身体或席位已变更")
		return
	outgoing.key = host.key
	if(QDELETED(src))
		return
	if(!parked(expected_host, revision) || outgoing.client != driver)
		finish("交接中断，身体或原操作者已变更")
		return
	if(!candidate || incoming.client != candidate || candidate.mob != incoming || (!guest_active && role_snapshot != roles()))
		restore_driver(expected_host, revision, outgoing)
		return

	guest_active = !guest_active
	host.key = incoming.key
	if(QDELETED(src))
		return
	if(host != expected_host || generation != revision || !intact() || outgoing.client != driver || (host.client && host.client != candidate))
		finish("交接时身体或操作者已变更")
		return
	if(!candidate || host.client != candidate || candidate.mob != host || (guest_active && role_snapshot != roles()))
		guest_active = !guest_active
		incoming.key = host.key
		if(!QDELETED(src))
			restore_driver(expected_host, revision, outgoing)
		return

	// 确认新操作者已经登录后才结算形态，失败回退不会重复增减属性或播放变身演出。
	if(host == body)
		if(guest_active)
			form = new(body, alias, profile)
		else
			QDEL_NULL(form)
	if(!intact())
		finish("交接后的共生条件已失效")
		return
	soul.active = TRUE
	end_move()
	refresh_body()
	reset_turn()
	record(reason)
	to_chat(host, span_boldnotice("现在由我掌控身体。[deadline ? "本轮最多持续 6 分钟。" : "另一人格离线，计时已暂停。"]"))
	to_chat(outgoing, span_notice("身体已经交给另一个我。我仍能感知周围的一切。"))
	if(!guest_active && !profile.locked)
		to_chat(outgoing, span_notice("我可以在「化身博士」栏中继续「塑造另一个我」。"))

/datum/z121_hyde_session/proc/refresh_body()
	if(host.client)
		var/area/location = get_area(host)
		if(location && host.stat != DEAD)
			INVOKE_ASYNC(location, TYPE_PROC_REF(/area, on_joining_game), host)
	else if(host.stat != DEAD)
		host.mark_disconnected()

/datum/z121_hyde_session/proc/finish(reason)
	if(QDELETED(src))
		return
	end_reason = reason
	qdel(src)

/datum/z121_hyde_session/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	end_move()
	moving = TRUE
	cancel_prompts()
	close_chat()
	if(soul?.z121_hyde_pair == src)
		soul.z121_hyde_pair = null
	if(body && body.hyde_session == src)
		record("结束共生（[end_reason]）")
		for(var/mob/position as anything in list(host, owner_seat, guest_seat))
			if(!position)
				continue
			unbind_controls(position)
			UnregisterSignal(position, list(COMSIG_QDELETING, COMSIG_MOB_DEATH))
			if(participant(position.ckey) && !(end_reason == "身体死亡" && position.ckey == guest_id))
				to_chat(position, span_notice("另一道意识正在远去。共生已结束。"))
		if(guest_seat)
			remove_verb(guest_seat, /mob/proc/z121_hyde_customize)
		if(soul)
			UnregisterSignal(soul, list(COMSIG_QDELETING, COMSIG_MIND_TRANSFERRED))
		if(form)
			form.silent = TRUE
		QDEL_NULL(form)
		// 狼人和荒野形态可能先让原身死亡，再将心智带回。此时客户端仍应先归还给当前形态。
		var/mob/living/controlled = host
		if(shift_source && soul?.current == shift_source)
			controlled = shift_source
		if(!controlled || controlled.hyde_session != src || controlled.mind != soul || soul?.current != controlled)
			controlled = null
		// 变身中断时心智可能已到新形态，操作者却仍在旧形态。只释放本次转移留下的连接。
		var/mob/living/guest_host = controlled
		if(host?.hyde_session == src && !host.mind && host.ckey == guest_id)
			guest_host = host
		if(shift_source?.hyde_session == src && !shift_source.mind && shift_source.ckey == guest_id)
			guest_host = shift_source
		// 副人格必须从无心智的旁观席返回幽灵，不能借原主的尸体复活。
		if(guest_host?.ckey == guest_id && guest_seat && !guest_seat.key && !guest_seat.client)
			if(QDELETED(guest_seat))
				var/mob/dead/observer/rogue/nodraw/guest_ghost = new(guest_seat)
				guest_ghost.can_reenter_corpse = FALSE
				guest_ghost.key = guest_host.key
			else
				guest_seat.key = guest_host.key
		if(guest_seat?.ckey == guest_id)
			guest_seat.ghostize(FALSE)
		// 外部离体可能已经生成了持有共享心智引用的幽灵，只取消副人格的归体资格。
		var/client/guest = GLOB.directory[guest_id]
		if(isobserver(guest?.mob))
			var/mob/dead/observer/observer = guest.mob
			if(observer.mind == soul)
				observer.can_reenter_corpse = FALSE
				observer.mind = null
		// 副人格离体也会触发登录信号，归还身体前再次核对心智和占用者。
		if(owner_seat?.ckey == owner_id && !QDELETED(controlled) && !controlled.key && !controlled.client && controlled.hyde_session == src \
			&& !QDELETED(soul) && controlled.mind == soul && soul.current == controlled && ckey(soul.key) == owner_id)
			controlled.key = owner_seat.key
			if(!QDELETED(soul) && !QDELETED(controlled) && controlled.mind == soul && soul.current == controlled && controlled.ckey == owner_id)
				soul.active = TRUE
				if(controlled == host)
					refresh_body()
		else if(owner_seat?.ckey == owner_id)
			var/mob/dead/observer/original = owner_seat.ghostize(FALSE)
			if(original && !QDELETED(soul) && ckey(soul.key) == owner_id && !soul.current?.key)
				original.mind = soul
		for(var/mob/living/shape in (previous_hosts | list(body, host, shift_source)))
			UnregisterSignal(shape, list(COMSIG_QDELETING, COMSIG_MOB_DEATH))
			if(shape.hyde_session == src)
				shape.hyde_session = null
		if(!QDELETED(body) && !QDELETED(bond))
			bond.awaken?.build_all_button_icons()
			bond.refresh_reinvite()
	// 可能由席位的 COMSIG_QDELETING 触发，不能递归销毁正在退出的席位。
	if(!QDELETED(owner_seat))
		qdel(owner_seat)
	if(!QDELETED(guest_seat))
		qdel(guest_seat)
	owner_seat = null
	guest_seat = null
	body = null
	host = null
	previous_hosts = null
	shift_source = null
	profile = null
	soul = null
	bond = null
	return ..()

// 动作属于席位，弹窗属于特定连接。轮换、掉线或重新配对后，旧回应不能再影响当前操作者。
/mob/proc/z121_current_hyde()
	RETURN_TYPE(/datum/z121_hyde_session)
	var/datum/z121_hyde_session/session
	if(isliving(src))
		var/mob/living/host = src
		session = host.hyde_session
	else if(istype(src, /mob/camera/z121_hyde_seat))
		var/mob/camera/z121_hyde_seat/seat = src
		session = seat.session
	if(client?.mob == src && !QDELETED(session) && !session.moving && session.intact() && (src == session.host || src == session.waiting()))
		return session

/datum/z121_hyde_session/proc/partner(mob/user)
	RETURN_TYPE(/mob)
	return user == host ? waiting() : host

/mob/proc/z121_hyde_status()
	set name = "查看人格状态"
	set category = "化身博士"
	if(usr == src)
		z121_current_hyde()?.open_panel(src)

/mob/proc/z121_hyde_handoff()
	set name = "人格交接"
	set category = "化身博士"
	if(usr == src)
		z121_current_hyde()?.request_handoff(src)

/mob/proc/z121_hyde_leave()
	set name = "结束共生"
	set category = "化身博士"
	if(usr == src)
		z121_current_hyde()?.confirm_leave(src)

/datum/z121_hyde_session
	var/offer_sequence = 0
	var/list/confirmations = list()

/datum/z121_hyde_session/proc/turn_seconds()
	return Z121_HYDE_TURN / (1 SECONDS)

/datum/z121_hyde_session/proc/wait_seconds()
	return max(0, ceil((deadline - world.time - Z121_HYDE_TURN + Z121_HYDE_MIN_TURN) / (1 SECONDS)))

// 弹窗和面板只能答复同一份请求。持有实际连接，掉线重登的同名账号不能续答。
/datum/z121_hyde_offer
	var/id
	var/revision
	var/client/sender
	var/client/recipient
	var/expires
	var/timer
	var/in_panel
	var/datum/tgui_list_input/dialog

/datum/z121_hyde_offer/Destroy()
	if(timer)
		deltimer(timer)
	QDEL_NULL(dialog)
	sender = null
	recipient = null
	return ..()

/datum/z121_hyde_session/proc/cancel_offer()
	QDEL_NULL(offer)

/datum/z121_hyde_session/proc/expire_offer(id)
	if(QDELETED(src) || !offer || offer.id != id)
		return
	offer.timer = null
	cancel_offer()
	announce(span_notice("交接请求已超时。"))
	refresh_chat()

/datum/z121_hyde_session/proc/request_handoff(mob/user)
	if(user?.z121_current_hyde() != src || exchanging)
		return
	if(z121_sling_blocks_ability(host, FALSE))
		to_chat(user, span_warning("身体被束带固定着，无法提前交接。"))
		return
	var/mob/other = partner(user)
	if(!deadline || other?.z121_current_hyde() != src)
		to_chat(user, span_warning("双方在线后才能协商交接。"))
		return
	if(wait_seconds())
		to_chat(user, span_warning("本轮还未满 1 分钟，暂时不能提前交接。"))
		return
	if(offer)
		to_chat(user, span_notice("已有交接请求在等待回应。"))
		return
	var/expires = min(world.time + Z121_HYDE_OFFER, deadline)
	if(world.time + 1 SECONDS >= expires)
		to_chat(user, span_notice("即将自动交接。"))
		return

	offer = new
	offer.id = ++offer_sequence
	offer.revision = generation
	offer.sender = user.client
	offer.recipient = other.client
	offer.expires = expires
	offer.timer = addtimer(CALLBACK(src, PROC_REF(expire_offer), offer.id), expires - world.time, TIMER_STOPPABLE)
	var/datum/z121_hyde_panel/panel = chat_windows[other.ckey]
	var/datum/tgui/ui = SStgui.get_open_ui(other, panel)
	offer.in_panel = !!ui?.initialized && !ui.opening && ui.window?.client == other.client && panel.can_use(other)
	to_chat(user, span_notice("我向另一人格提出了交接请求。"))
	refresh_chat()
	if(offer.in_panel)
		to_chat(other, span_notice("另一人格希望交接身体，请在共生面板中回应。"))
		return
	var/request_id = offer.id
	offer.dialog = new(other, "另一人格希望现在就交换身体的控制权。", "人格交接", list("同意交接", "拒绝"), null, expires - world.time, GLOB.tgui_always_state)
	var/choice = show_confirmation(other, offer.dialog)
	if(!QDELETED(src))
		answer_handoff(other, request_id, choice == "同意交接", FALSE)

/datum/z121_hyde_session/proc/answer_handoff(mob/user, id, accepted, in_panel)
	if(!offer || offer.id != id || offer.in_panel != in_panel || offer.revision != generation || world.time >= offer.expires)
		return
	if(user?.z121_current_hyde() != src || user.client != offer.recipient || !offer.sender || partner(user)?.client != offer.sender || offer.sender.mob?.z121_current_hyde() != src)
		return
	if(!accepted)
		decline_handoff()
		return
	var/expires = offer.expires
	cancel_offer()
	if(z121_sling_blocks_ability(host, FALSE))
		announce(span_notice("身体被束带固定着，无法提前交接。"))
		return
	exchange("协商交接", expires)

// 关闭面板也视为拒绝，此路径不能等待资格查询或转移控制权。
/datum/z121_hyde_session/proc/decline_handoff()
	to_chat(offer.sender, span_notice("另一人格没有同意交接。"))
	cancel_offer()
	refresh_chat()

// 沿用原版选择窗口，显式关闭换角前的窗口，并在请求失效时唤醒等待者。
/datum/z121_hyde_session/proc/show_confirmation(mob/user, datum/tgui_list_input/dialog)
	var/datum/tgui/ui = new(user, dialog, "ListInputModal")
	ui.close_on_mob_transfer = TRUE
	if(!ui.open("无法打开确认窗口，请先关闭其他窗口。"))
		if(!QDELETED(ui))
			ui.close()
		return
	while(!QDELETED(dialog) && !dialog.closed)
		stoplag(1)
	if(!QDELETED(dialog))
		return dialog.choice

/datum/z121_hyde_session/proc/cancel_confirmations()
	for(var/id in confirmations)
		qdel(confirmations[id])
	confirmations.Cut()

/datum/z121_hyde_session/proc/confirm_leave(mob/user)
	if(user?.z121_current_hyde() != src)
		return
	var/client/player = user.client
	var/id = player.ckey
	if(confirmations[id])
		return
	var/revision = generation
	var/expires = world.time + 20 SECONDS
	var/datum/tgui_list_input/dialog = new(user, "身体将归还主人格，副人格将回到幽灵状态。确定要结束共生吗？", "结束共生", list("取消", "结束共生"), null, 20 SECONDS, GLOB.tgui_always_state)
	confirmations[id] = dialog
	var/reply = show_confirmation(user, dialog)
	if(QDELETED(src) || confirmations[id] != dialog)
		return
	confirmations -= id
	if(!QDELETED(dialog))
		qdel(dialog)
	if(reply == "结束共生" && world.time < expires && player && user?.client == player && user.z121_current_hyde() == src && generation == revision)
		finish("[id] 主动解除")

#undef Z121_HYDE_TURN
#undef Z121_HYDE_MIN_TURN
#undef Z121_HYDE_OFFER
