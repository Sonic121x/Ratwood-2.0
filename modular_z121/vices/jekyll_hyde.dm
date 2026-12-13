/proc/register_z121_jekyll_hyde_vice()
	GLOB.character_flaws["化身博士"] = /datum/charflaw/z121_jekyll_hyde

/datum/charflaw/z121_jekyll_hyde
	name = "化身博士"
	desc = "我的体内还住着另一个人。每当他的意识苏醒，我的骨骼便开始伸展，毛发褪去颜色，双眼染上暗红。即使我仍能看见他所看见的一切，却只能眼睁睁地看着他使用我的身体，做出属于他的选择……"
	point_value = 0
	var/datum/weakref/body_ref
	var/datum/action/z121_awaken_hyde/awaken
	var/recruiting = FALSE
	var/request_id = 0
	var/next_poll = 0

// 原菜单从总分扣去最低分（最多 1 点）。化身博士不能让其他恶习免扣这 1 点。
/datum/preferences/get_quirk_points_earned()
	. = ..()
	if(!.)
		return
	var/has_hyde = FALSE
	for(var/i in 1 to VICE_SLOTS)
		var/datum/charflaw/vice = vars["vice[i]"]
		if(istype(vice, /datum/charflaw/z121_jekyll_hyde))
			has_hyde = TRUE
		else if(vice && !vice.point_value && vice.fits_preferences(src))
			return
	if(has_hyde)
		.--

// 旧装备点数按槽位计数，也要排除这一项。
/datum/preferences/get_vice_points()
	. = ..()
	for(var/i in 1 to VICE_SLOTS)
		if(istype(vars["vice[i]"], /datum/charflaw/z121_jekyll_hyde))
			.--

/datum/charflaw/z121_jekyll_hyde/on_mob_creation(mob/user)
	. = ..()
	if(!ishuman(user) || istype(user, /mob/living/carbon/human/dummy) || body_ref)
		return
	body_ref = WEAKREF(user)
	awaken = new(src)
	awaken.Grant(user)
	RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(cancel_request))
	RegisterSignal(user, COMSIG_PARENT_QDELETING, PROC_REF(body_deleted))

/datum/charflaw/z121_jekyll_hyde/proc/cancel_request()
	SIGNAL_HANDLER
	request_id++

/datum/charflaw/z121_jekyll_hyde/proc/body_deleted()
	SIGNAL_HANDLER
	qdel(src)

/datum/charflaw/z121_jekyll_hyde/on_removal(mob/user)
	. = ..()
	if(body_ref?.resolve() == user)
		detach()

/datum/charflaw/z121_jekyll_hyde/Destroy()
	detach()
	return ..()

/datum/charflaw/z121_jekyll_hyde/proc/detach()
	var/mob/living/carbon/human/body = body_ref?.resolve()
	body_ref = null
	request_id++
	QDEL_NULL(awaken)
	if(body)
		UnregisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_PARENT_QDELETING))
		if(body.hyde_session?.vice == src)
			qdel(body.hyde_session)

/datum/action/z121_awaken_hyde
	name = "唤醒另一个我"
	desc = "邀请一名幽灵扮演我的另一个人格，或向幽灵公开招募。配对后每六分钟轮换一次控制权。"
	button_icon = 'modular_z121/icon/custompell.dmi'
	button_icon_state = "spell0"
	check_flags = AB_CHECK_CONSCIOUS
	show_to_observers = FALSE

/datum/action/z121_awaken_hyde/IsAvailable()
	if(!..() || !ishuman(owner) || QDELETED(target))
		return FALSE
	var/mob/living/carbon/human/body = owner
	var/datum/charflaw/z121_jekyll_hyde/vice = target
	return !vice.ephemeral && !vice.recruiting && !body.hyde_session && body.get_flaw(vice.type) == vice

/datum/action/z121_awaken_hyde/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/body = owner
	var/datum/charflaw/z121_jekyll_hyde/vice = target
	if(!vice.can_recruit(body, body.client, vice.request_id))
		to_chat(body, span_warning("此时还无法唤醒另一个我。"))
		return FALSE
	if(world.time < vice.next_poll)
		to_chat(body, span_warning("还要等 [ceil((vice.next_poll - world.time) / (1 SECONDS))] 秒才能再次发出邀请。"))
		return FALSE
	vice.recruiting = TRUE
	build_all_button_icons()
	INVOKE_ASYNC(vice, TYPE_PROC_REF(/datum/charflaw/z121_jekyll_hyde, run_recruitment), body, body.client, vice.request_id)
	return TRUE

/datum/charflaw/z121_jekyll_hyde/proc/can_recruit(mob/living/carbon/human/body, client/player, id)
	return !QDELETED(src) && !ephemeral && id == request_id && !QDELETED(body) && body_ref?.resolve() == body \
		&& body.get_flaw(type) == src && player && player.mob == body && body.client == player && body.mind?.current == body \
		&& !body.advsetup && body.stat == CONSCIOUS && SSticker.IsRoundInProgress() && body.z121_hyde_available()

// 同一名幽灵可以报名多场公开征召，但不能同时为两场征召取名。
/mob/dead/observer/var/tmp/z121_hyde_naming = FALSE

// 只读本回合的在用姓名。化名不能替代原角色的姓名登记。
/proc/z121_hyde_name_available(alias, mob/living/carbon/human/body)
	if(!length(alias) || cmptext(alias, body.real_name))
		return FALSE
	for(var/chosen in GLOB.chosen_names)
		if(cmptext(alias, chosen))
			return FALSE
	for(var/mob/living/carbon/human/host as anything in GLOB.human_list)
		if(host.hyde_session && cmptext(alias, host.hyde_session.alias))
			return FALSE
	return TRUE

/proc/z121_hyde_ghost_available(mob/dead/observer/ghost, client/player, mob/living/carbon/human/body)
	if(QDELETED(ghost) || !player || player.mob != ghost || ghost.client != player)
		return FALSE
	// 观测法术的眼睛等临时控制对象也继承 observer，仅允许正常离体和开局旁观。
	if(!(ghost.type in list(/mob/dead/observer, /mob/dead/observer/rogue, /mob/dead/observer/rogue/nodraw, /mob/dead/observer/admin)))
		return FALSE
	if(QDELETED(body) || !player.ckey || player.ckey == body.ckey || ghost.mind == body.mind)
		return FALSE
	return !ghost.mind?.current || ghost.mind.current.stat == DEAD

// 与是否正在旁观无关，配对后交接时仍可按同一套账号条件复核。
/proc/z121_hyde_eligible(client/player, mob/living/carbon/human/body)
	if(!player?.prefs || !player.ckey || QDELETED(body) || !body.mind || player.blacklisted() || check_nameban(player.ckey))
		return FALSE
	var/list/roles = list(ROLE_PAI, "Appearance", "Observer")
	var/list/jobs = list()
	for(var/rank in list(body.job, body.mind.assigned_role, body.advjob))
		if(!rank)
			continue
		var/datum/job/job = istype(rank, /datum/job) ? rank : SSjob.GetJob(rank)
		roles |= (job ? job.title : rank)
		if(job)
			jobs |= job
	if(body.mind.special_role || length(body.mind.antag_datums))
		if(!age_check(player))
			return FALSE
		roles |= ROLE_SYNDICATE
		if(body.mind.special_role)
			roles |= body.mind.special_role
		for(var/datum/antagonist/antag in body.mind.antag_datums)
			if(antag.job_rank)
				roles |= antag.job_rank
			if(istype(antag, /datum/antagonist/vampire/lord))
				roles |= ROLE_NBEAST
	if(is_banned_from(player.ckey, roles) || !player)
		return FALSE
	for(var/datum/job/job as anything in jobs)
		if(CONFIG_GET(flag/usewhitelist) && job.whitelist_req && !player.whitelisted())
			return FALSE
		if(!job.player_old_enough(player) || job.required_playtime_remaining(player) || !player || job.plevel_req > player.patreonlevel())
			return FALSE
		#ifdef USES_PQ
		var/quality = get_playerquality(player.ckey)
		if((!isnull(job.min_pq) && quality < job.min_pq) || (!isnull(job.max_pq) && quality > job.max_pq))
			return FALSE
		#endif
	return TRUE

// 普通 tgui_input_text 在使用原生输入框时会忽略超时，征召必须能按时释放双方的占位。
/proc/z121_hyde_input(mob/user, prompt, limit, timeout)
	var/datum/tgui_input_text/dialog = new(user, prompt, "化身博士", null, limit, FALSE, FALSE, timeout, GLOB.tgui_always_state)
	dialog.ui_interact(user)
	dialog.wait()
	if(!QDELETED(dialog))
		. = dialog.entry
		qdel(dialog)

/datum/charflaw/z121_jekyll_hyde/proc/run_recruitment(mob/living/carbon/human/body, client/host, id)
	recruit(body, host, id)
	recruiting = FALSE
	awaken?.build_all_button_icons()

/datum/charflaw/z121_jekyll_hyde/proc/recruit(mob/living/carbon/human/body, client/host, id)
	if(!can_recruit(body, host, id))
		return
	var/notice = "两人共用一具身体，每 6 分钟轮换。掌控满 1 分钟后可经双方同意提前交接。你们将共享角色记忆，也可能获知秘密阵营及其目标。"
	var/method = tgui_input_list(body, "[notice] 同意后请选择邀请方式。", "唤醒另一个我", list("指定账号", "公开招募", "取消"), timeout = 30 SECONDS, strict_modern = TRUE)
	if(!(method in list("指定账号", "公开招募")) || !can_recruit(body, host, id))
		return
	var/invited_key
	if(method == "指定账号")
		invited_key = ckey(z121_hyde_input(body, "输入对方的 BYOND 账号。对方须在线且已成为幽灵。", 64, 30 SECONDS))
		if(!invited_key || !can_recruit(body, host, id))
			return
	var/list/group = list()
	for(var/mob/dead/observer/ghost in GLOB.player_list)
		var/client/player = ghost.client
		if(invited_key && player?.ckey != invited_key)
			continue
		if(!z121_hyde_ghost_available(ghost, player, body) || ghost.z121_hyde_naming || (player.ckey in GLOB.poll_ignore[POLL_IGNORE_SPLITPERSONALITY]))
			continue
		if(z121_hyde_eligible(player, body) && z121_hyde_ghost_available(ghost, player, body))
			group[ghost] = player
	if(!can_recruit(body, host, id))
		return
	if(!length(group))
		to_chat(body, span_notice("目前没有可以接受邀请的幽灵。我可以稍后再试。"))
		return
	next_poll = world.time + 1 MINUTES
	to_chat(body, span_notice("邀请已发出，等待幽灵回应，30 秒后截止。"))
	var/list/volunteers = pollCandidates("你愿意扮演「化身博士」的另一个人格吗？[notice]", poll_time = 30 SECONDS, ignore_category = POLL_IGNORE_SPLITPERSONALITY, group = group, poll_width = 460, poll_height = 210)
	while(length(volunteers) && can_recruit(body, host, id))
		var/mob/dead/observer/partner = pick_n_take(volunteers)
		var/client/player = group[partner]
		if(!z121_hyde_ghost_available(partner, player, body) || partner.z121_hyde_naming || !z121_hyde_eligible(player, body))
			continue
		if(!can_recruit(body, host, id) || !z121_hyde_ghost_available(partner, player, body) || partner.z121_hyde_naming)
			continue
		partner.z121_hyde_naming = TRUE
		to_chat(body, span_notice("另一个我回应了，正在选择化名。"))
		var/alias = choose_alias(partner, player, body, host, id)
		var/eligible = alias && z121_hyde_ghost_available(partner, player, body) && z121_hyde_eligible(player, body)
		if(!QDELETED(partner))
			partner.z121_hyde_naming = FALSE
		if(!can_recruit(body, host, id))
			return
		if(!eligible || !z121_hyde_ghost_available(partner, player, body))
			continue
		var/datum/z121_hyde_session/session = new
		if(session.start(body, partner, alias, src))
			return
		qdel(session)
		break
	if(can_recruit(body, host, id))
		to_chat(body, span_notice("这次没能唤醒另一个我。我仍能自由行动，稍后可以再试。"))

/datum/charflaw/z121_jekyll_hyde/proc/choose_alias(mob/dead/observer/partner, client/player, mob/living/carbon/human/body, client/host, id)
	var/deadline = world.time + 30 SECONDS
	while(world.time + 1 SECONDS < deadline && can_recruit(body, host, id) && z121_hyde_ghost_available(partner, player, body))
		var/input_name = z121_hyde_input(partner, "为你扮演的副人格取一个化名。关闭窗口将放弃本次配对。", MAX_NAME_LEN, deadline - world.time)
		if(!input_name || world.time >= deadline || !z121_hyde_ghost_available(partner, player, body))
			return
		var/alias = reject_bad_name(input_name)
		if(!alias || alias != trim(input_name))
			to_chat(partner, span_warning(invalid_name_message()))
			continue
		if(!z121_hyde_name_available(alias, body))
			to_chat(partner, span_warning("这个名字已经有人使用了，请换一个化名。"))
			continue
		return alias
