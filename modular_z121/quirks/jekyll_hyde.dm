#define TRAIT_Z121_JEKYLL_HYDE "化身博士"

/datum/quirk/z121_jekyll_hyde
	name = TRAIT_Z121_JEKYLL_HYDE
	desc = "我的体内还住着另一个人。每当他的意识苏醒，我的骨骼便开始伸展，镜中浮现出陌生的面容。我仍能看见他所看见的一切，却只能眼睁睁地看着他使用我的身体，做出属于他的选择……"
	custom_text = "使用「唤醒另一个我」邀请或招募幽灵，两人每 6 分钟轮换控制权。副人格可定制外观与嗓音，掌控原身时力量和意志各提高 2 点，智力和感知各降低 2 点。变身期间仍可轮换。身体死亡会解除共生，复活后可再次邀请原搭档。"
	point_cost = 0
	triumph_cost = 0
	added_traits = list(TRAIT_Z121_JEKYLL_HYDE)

/datum/quirk/z121_jekyll_hyde/proc/register_trait()
	GLOB.roguetraits[TRAIT_Z121_JEKYLL_HYDE] = custom_text
	RegisterSignal(SSdcs, COMSIG_ATOM_ADD_TRAIT, PROC_REF(on_trait_added))

/datum/quirk/z121_jekyll_hyde/proc/on_trait_added(datum/source, mob/living/carbon/human/holder, trait)
	SIGNAL_HANDLER
	if(trait == TRAIT_Z121_JEKYLL_HYDE && ishuman(holder) && !istype(holder, /mob/living/carbon/human/dummy))
		holder.AddComponent(/datum/component/z121_jekyll_hyde)

// 创角偏好中的怪癖会复用，征召和共生状态只随当前身体存在。
/datum/component/z121_jekyll_hyde
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/datum/action/z121_awaken_hyde/awaken
	var/recruiting = FALSE
	var/request_id = 0
	var/next_poll = 0
	// 仅在本回合的原身上保留最后一次成功配对，换了心智或账号不能沿用。
	var/datum/weakref/last_soul
	var/last_owner_id
	var/last_guest_id
	var/last_alias
	var/datum/z121_hyde_appearance/last_profile
	var/reinvite_after_death = FALSE

/datum/component/z121_jekyll_hyde/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/z121_jekyll_hyde/RegisterWithParent()
	var/mob/living/carbon/human/body = parent
	awaken = new(src)
	awaken.Grant(body)
	RegisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF), PROC_REF(cancel_request))
	RegisterSignal(body, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(refresh_reinvite))
	RegisterSignal(body, SIGNAL_REMOVETRAIT(TRAIT_Z121_JEKYLL_HYDE), PROC_REF(on_trait_removed))

/datum/component/z121_jekyll_hyde/proc/cancel_request()
	SIGNAL_HANDLER
	request_id++
	recruiting = FALSE
	var/mob/living/carbon/human/body = parent
	if(/mob/living/carbon/human/proc/z121_reinvite_hyde in body.verbs)
		remove_verb(body, /mob/living/carbon/human/proc/z121_reinvite_hyde)
	if(reinvite_after_death)
		STOP_PROCESSING(SSprocessing, src)

/datum/component/z121_jekyll_hyde/proc/on_trait_removed()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/z121_jekyll_hyde/UnregisterFromParent()
	var/mob/living/carbon/human/body = parent
	UnregisterSignal(body, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, SIGNAL_REMOVETRAIT(TRAIT_Z121_JEKYLL_HYDE)))
	UnregisterSignal(body, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO))
	cancel_request()
	reinvite_after_death = FALSE
	if(!QDELETED(awaken))
		qdel(awaken)
	awaken = null
	if(body.hyde_session?.bond == src)
		body.hyde_session.finish("怪癖已移除")
	QDEL_NULL(last_profile)
	last_soul = null

/datum/component/z121_jekyll_hyde/proc/active_for(mob/living/carbon/human/body)
	return !QDELETED(src) && !QDELETED(body) && parent == body && HAS_TRAIT(body, TRAIT_Z121_JEKYLL_HYDE)

/datum/component/z121_jekyll_hyde/proc/remember_pair(datum/z121_hyde_session/session)
	if(last_guest_id != session.guest_id || last_owner_id != session.owner_id || last_soul?.resolve() != session.soul || !last_profile?.locked)
		QDEL_NULL(last_profile)
		last_profile = new
	session.profile = last_profile
	last_owner_id = session.owner_id
	last_guest_id = session.guest_id
	last_soul = WEAKREF(session.soul)
	last_alias = session.alias
	reinvite_after_death = FALSE
	refresh_reinvite()

/datum/component/z121_jekyll_hyde/proc/note_hyde_death()
	reinvite_after_death = TRUE

/datum/component/z121_jekyll_hyde/proc/previous_owner_present(mob/living/carbon/human/body)
	return last_guest_id && active_for(body) && !body.hyde_session && body.client && body.stat != DEAD \
		&& body.ckey == last_owner_id && !QDELETED(body.mind) && body.mind.current == body && body.mind == last_soul?.resolve()

// revive 信号在判定复活成功之前发出。归体和复活可能按任意顺序发生。
/mob/living/carbon/human/become_alive(new_stat = CONSCIOUS, bypass_foreign_brain_check = FALSE)
	. = ..()
	if(. && stat != DEAD && HAS_TRAIT(src, TRAIT_Z121_JEKYLL_HYDE))
		var/datum/component/z121_jekyll_hyde/bond = GetComponent(/datum/component/z121_jekyll_hyde)
		bond?.refresh_reinvite()

/datum/component/z121_jekyll_hyde/proc/refresh_reinvite(mob/source)
	SIGNAL_HANDLER
	// 外来心智直接占用身体时，旧心智未必收到离开信号。
	if(source && recruiting)
		cancel_request()
	var/mob/living/carbon/human/body = parent
	if(!last_guest_id || QDELETED(body))
		return
	if(!previous_owner_present(body))
		if(/mob/living/carbon/human/proc/z121_reinvite_hyde in body.verbs)
			remove_verb(body, /mob/living/carbon/human/proc/z121_reinvite_hyde)
		return
	if(!(/mob/living/carbon/human/proc/z121_reinvite_hyde in body.verbs))
		add_verb(body, /mob/living/carbon/human/proc/z121_reinvite_hyde)
	if(reinvite_after_death)
		START_PROCESSING(SSprocessing, src)

// 人类清醒时不一定发出状态信号。仅在复活且原主归体后等待清醒及招募冷却。
/datum/component/z121_jekyll_hyde/process()
	var/mob/living/carbon/human/body = parent
	if(!reinvite_after_death || !previous_owner_present(body))
		return PROCESS_KILL
	if(recruiting || world.time < next_poll || !can_recruit(body, body.client, request_id))
		return
	begin_recruitment(body, TRUE, TRUE)
	return PROCESS_KILL

/mob/living/carbon/human/proc/z121_reinvite_hyde()
	set name = "再次唤醒上次搭档"
	set category = "化身博士"
	if(usr != src)
		return
	var/datum/component/z121_jekyll_hyde/bond = GetComponent(/datum/component/z121_jekyll_hyde)
	bond?.begin_recruitment(src, TRUE)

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
	var/datum/component/z121_jekyll_hyde/bond = target
	return !bond.recruiting && !body.hyde_session && bond.active_for(body)

/datum/action/z121_awaken_hyde/Trigger(trigger_flags)
	if(!..())
		return FALSE
	var/mob/living/carbon/human/body = owner
	var/datum/component/z121_jekyll_hyde/bond = target
	return bond.begin_recruitment(body)

/datum/component/z121_jekyll_hyde/proc/begin_recruitment(mob/living/carbon/human/body, reinvite = FALSE, after_revival = FALSE)
	if(recruiting || !can_recruit(body, body.client, request_id) || (reinvite && !previous_owner_present(body)))
		to_chat(body, span_warning("此时还无法唤醒另一个我。"))
		return FALSE
	if(world.time < next_poll)
		to_chat(body, span_warning("还要等 [ceil((next_poll - world.time) / (1 SECONDS))] 秒才能再次发出邀请。"))
		return FALSE
	reinvite_after_death = FALSE
	recruiting = TRUE
	request_id++
	awaken?.build_all_button_icons()
	INVOKE_ASYNC(src, PROC_REF(run_recruitment), body, body.client, request_id, reinvite, after_revival)
	return TRUE

/datum/component/z121_jekyll_hyde/proc/can_recruit(mob/living/carbon/human/body, client/player, id)
	return active_for(body) && id == request_id && player && player.mob == body && body.client == player \
		&& SSticker.IsRoundInProgress() && body.z121_hyde_available()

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
	if(QDELETED(body) || !player.ckey || player.ckey == body.ckey || ghost.mind == body.mind || (player.ckey in GLOB.poll_ignore[POLL_IGNORE_SPLITPERSONALITY]))
		return FALSE
	return !ghost.mind?.current || ghost.mind.current.stat == DEAD

// 与是否正在旁观无关，配对后交接时仍可按同一套账号条件复核。
/proc/z121_hyde_eligible(client/player, mob/living/carbon/human/body, datum/mind/soul = body.mind)
	if(!player?.prefs || !player.ckey || QDELETED(body) || QDELETED(soul) || player.blacklisted() || check_nameban(player.ckey))
		return FALSE
	var/list/roles = list(ROLE_PAI, "Appearance", "Observer")
	var/list/jobs = list()
	for(var/rank in list(body.job, soul.assigned_role, body.advjob))
		if(!rank)
			continue
		var/datum/job/job = istype(rank, /datum/job) ? rank : SSjob.GetJob(rank)
		roles |= (job ? job.title : rank)
		if(job)
			// 子职业可能与其他主职业同名，职业白名单只检查角色实际担任的主职业。
			if((rank == body.job || rank == soul.assigned_role) && !z121_job_whitelist_allows(player.ckey, job.title))
				return FALSE
			jobs |= job
	if(soul.special_role || length(soul.antag_datums))
		if(!age_check(player))
			return FALSE
		roles |= ROLE_SYNDICATE
		if(soul.special_role)
			roles |= soul.special_role
		for(var/datum/antagonist/antag in soul.antag_datums)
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

/datum/component/z121_jekyll_hyde/proc/run_recruitment(mob/living/carbon/human/body, client/host, id, reinvite, after_revival)
	recruit(body, host, id, reinvite, after_revival)
	// 老窗口可能在断线重连或复活后的新邀请期间返回。
	if(QDELETED(src) || id != request_id)
		return
	recruiting = FALSE
	awaken?.build_all_button_icons()

/datum/component/z121_jekyll_hyde/proc/recruit(mob/living/carbon/human/body, client/host, id, reinvite, after_revival)
	if(!can_recruit(body, host, id) || (reinvite && !previous_owner_present(body)))
		return
	var/notice = "两人共用一具身体，每 6 分钟轮换，满 1 分钟可协商交接。你们将共享角色记忆，也可能获知秘密阵营及其目标。身体死亡会解除共生，复活后可重新邀请。"
	var/invited_key
	var/question = "你愿意扮演「化身博士」的另一个人格吗？可自行定制外观与嗓音。"
	if(reinvite)
		if(after_revival)
			var/answer = tgui_input_list(body, "我重返了人世。要再次唤醒「[last_alias]」吗？只会邀请上次的搭档。[notice]", "化身博士", list("邀请上次搭档", "暂不邀请"), timeout = 30 SECONDS, strict_modern = TRUE)
			if(answer != "邀请上次搭档" || !can_recruit(body, host, id) || !previous_owner_present(body))
				return
		invited_key = last_guest_id
		question = "上次的搭档邀请你再次扮演「[html_encode(last_alias)]」，愿意恢复共生吗？将沿用可用的化名和已确认的外观。"
	else
		var/method = tgui_input_list(body, "[notice] 同意后请选择邀请方式。", "唤醒另一个我", list("指定账号", "公开招募", "取消"), timeout = 30 SECONDS, strict_modern = TRUE)
		if(!(method in list("指定账号", "公开招募")) || !can_recruit(body, host, id))
			return
		if(method == "指定账号")
			invited_key = ckey(z121_hyde_input(body, "输入对方的 BYOND 账号。对方须在线且已成为幽灵。", 64, 30 SECONDS))
			if(!invited_key || !can_recruit(body, host, id))
				return
	var/list/group = list()
	for(var/mob/dead/observer/ghost in GLOB.player_list)
		var/client/player = ghost.client
		if(invited_key && player?.ckey != invited_key)
			continue
		if(!z121_hyde_ghost_available(ghost, player, body) || ghost.z121_hyde_naming)
			continue
		if(z121_hyde_eligible(player, body) && z121_hyde_ghost_available(ghost, player, body))
			group[ghost] = player
	if(!can_recruit(body, host, id))
		return
	if(!length(group))
		to_chat(body, reinvite ? span_notice("上次的搭档目前无法回应。我可以稍后再次邀请。") : span_notice("目前没有可以接受邀请的幽灵。我可以稍后再试。"))
		return
	next_poll = world.time + 1 MINUTES
	to_chat(body, reinvite ? span_notice("已单独邀请上次的搭档，等待对方回应，30 秒后截止。") : span_notice("邀请已发出，等待幽灵回应，30 秒后截止。"))
	var/list/volunteers = pollCandidates("[question][notice]", poll_time = 30 SECONDS, ignore_category = POLL_IGNORE_SPLITPERSONALITY, group = group, poll_width = 460, poll_height = 240)
	while(length(volunteers) && can_recruit(body, host, id))
		var/mob/dead/observer/partner = pick_n_take(volunteers)
		var/client/player = group[partner]
		if(!z121_hyde_ghost_available(partner, player, body) || partner.z121_hyde_naming || !z121_hyde_eligible(player, body))
			continue
		if(!can_recruit(body, host, id) || !z121_hyde_ghost_available(partner, player, body) || partner.z121_hyde_naming)
			continue
		partner.z121_hyde_naming = TRUE
		var/alias
		if(reinvite && last_alias && reject_bad_name(last_alias) == last_alias && z121_hyde_name_available(last_alias, body))
			alias = last_alias
		else
			if(reinvite)
				to_chat(partner, span_notice("原来的化名已不可用，请重新取名。"))
			to_chat(body, span_notice("另一个我回应了，正在选择化名。"))
			alias = choose_alias(partner, player, body, host, id)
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

/datum/component/z121_jekyll_hyde/proc/choose_alias(mob/dead/observer/partner, client/player, mob/living/carbon/human/body, client/host, id)
	var/deadline = world.time + 30 SECONDS
	while(world.time + 1 SECONDS < deadline && can_recruit(body, host, id) && z121_hyde_ghost_available(partner, player, body))
		var/input_name = z121_hyde_input(partner, "为你扮演的副人格取一个化名。关闭窗口将放弃本次配对。", MAX_NAME_LEN, deadline - world.time)
		if(!input_name || world.time >= deadline || !can_recruit(body, host, id) || !z121_hyde_ghost_available(partner, player, body))
			return
		var/alias = reject_bad_name(input_name)
		if(!alias || alias != trim(input_name))
			to_chat(partner, span_warning(invalid_name_message()))
			continue
		if(!z121_hyde_name_available(alias, body))
			to_chat(partner, span_warning("这个名字已经有人使用了，请换一个化名。"))
			continue
		return alias

#undef TRAIT_Z121_JEKYLL_HYDE
