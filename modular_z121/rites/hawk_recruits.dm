#define HAWK_RECRUIT_LIMIT 5

/datum/antagonist/hawk/recruit
	name = /datum/outfit/hawk/recruit::name
	kit_type = /datum/outfit/hawk/recruit
	rogue_enabled = TRUE
	var/datum/mind/invited_by

// 心智换身时原生反派流程会先解绑旧身体，再将死亡监听移到新身体。
/datum/antagonist/hawk/recruit/apply_innate_effects(mob/living/mob_override)
	var/mob/living/body = mob_override || owner?.current
	if(isliving(body))
		RegisterSignal(body, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(release_recruit))

/datum/antagonist/hawk/recruit/remove_innate_effects(mob/living/mob_override)
	var/mob/living/body = mob_override || owner?.current
	if(body)
		UnregisterSignal(body, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))

/datum/antagonist/hawk/recruit/proc/release_recruit(mob/living/body)
	SIGNAL_HANDLER
	if(owner?.current == body)
		on_removal()

/datum/hawk_band
	var/list/pending_invitations = list()

/datum/hawk_band/proc/recruit_count()
	var/count = 0
	for(var/datum/mind/member as anything in members)
		if(members[member] == /datum/antagonist/hawk/recruit)
			count++
	return count

/datum/hawk_band/proc/can_recruit(mob/living/carbon/human/captain, mob/living/carbon/human/target)
	if(!active_captain(captain) || captain.stat != CONSCIOUS || z121_sling_blocks_ability(captain, FALSE))
		return FALSE
	if(!z121_role_eligible(target) || target.stat != CONSCIOUS || target == captain || !captain.Adjacent(target))
		return FALSE
	if(target == SSticker.rulermob || target.mind.z121_role_pending || (target.mind in members) || (ROLE_SYNDICATE in target.client.ban_cache))
		return FALSE
	for(var/datum/antagonist/role as anything in target.mind.antag_datums)
		if(!(role.antag_flags & FLAG_FAKE_ANTAG))
			return FALSE
	return recruit_count() < HAWK_RECRUIT_LIMIT

/obj/effect/proc_holder/spell/self/hawk_recruit
	name = "招募鹰之团团员"
	desc = "邀请身旁一名清醒的普通角色加入鹰之团，对方有三十秒答复。同时最多招募五人。"
	overlay_state = "craft_buff"
	antimagic_allowed = TRUE
	is_cdr_exempt = TRUE
	chargedrain = 0
	chargetime = 0
	recharge_time = 10 SECONDS

/obj/effect/proc_holder/spell/self/hawk_recruit/start_recharge()
	. = ..()
	// 招募不是法术，地脉加速也不缩短邀请间隔。
	recharge_time = initial(recharge_time)

/obj/effect/proc_holder/spell/self/hawk_recruit/cast(list/targets, mob/living/carbon/human/user = usr)
	var/datum/hawk_band/band = GLOB.hawk_band
	var/datum/antagonist/hawk/griffith/commander = band?.active_captain(user)
	if(!commander)
		revert_cast(user)
		return FALSE
	var/list/choices = list()
	for(var/mob/living/carbon/human/other in view(1, user))
		if(band.can_recruit(user, other) && !(other.mind in band.pending_invitations))
			choices["[other.real_name]（[length(choices) + 1]）"] = other
	if(!length(choices))
		to_chat(user, span_warning("附近没有可招募的角色，或普通团员名额已满。"))
		revert_cast(user)
		return FALSE
	var/client/inviter = user.client
	var/choice = tgui_input_list(user, "选择要邀请的人。现有普通团员 [band.recruit_count()]/[HAWK_RECRUIT_LIMIT] 人。", name, choices, timeout = 30 SECONDS)
	var/mob/living/carbon/human/target = choices[choice]
	if(QDELETED(src) || QDELETED(commander) || QDELETED(user))
		return FALSE
	if(user.client != inviter || band.active_captain(user) != commander || !band.can_recruit(user, target) || (target.mind in band.pending_invitations))
		revert_cast(user)
		return FALSE
	// 邀请发出后立即开始冷却，答复期间不预占席位。
	INVOKE_ASYNC(band, TYPE_PROC_REF(/datum/hawk_band, invite_recruit), commander, user, target)
	return TRUE

/datum/hawk_band/proc/invite_recruit(datum/antagonist/hawk/griffith/commander, mob/living/carbon/human/captain, mob/living/carbon/human/target)
	var/datum/mind/recipient = target.mind
	var/client/player = target.client
	var/client/inviter = captain.client
	pending_invitations |= recipient
	to_chat(captain, span_notice("你邀请了[target]加入鹰之团。"))
	var/answer = tgui_alert(target, "[captain.real_name] 邀请你加入鹰之团，成为反派并拥立格里菲斯为领主。你将保留原有职业、信仰和装备，获得团员训练。死亡或远行后将失去此身份。", "鹰之团招募", list("接受", "拒绝"), timeout = 30 SECONDS)
	pending_invitations -= recipient
	if(QDELETED(commander) || active_captain(captain) != commander || captain.client != inviter)
		return
	if(answer != "接受" || !player || QDELETED(target) || target.client != player || target.mind != recipient || is_banned_from(player.ckey, ROLE_SYNDICATE))
		to_chat(captain, span_warning("邀请未被接受或已经失效。"))
		return
	// 封禁查询可能让出执行权。确认时再次检查双方、距离和空位，在 on_gain 首行登记成员。
	if(!can_recruit(captain, target) || active_captain(captain) != commander || captain.client != inviter || target.client != player || target.mind != recipient)
		to_chat(captain, span_warning("招募条件已改变或名额已满。"))
		to_chat(target, span_warning("这次鹰之团邀请已失效。"))
		return
	var/datum/antagonist/hawk/recruit/role = new
	role.invited_by = leader
	if(!recipient.add_antag_datum(role))
		to_chat(captain, span_warning("对方无法加入鹰之团。"))
		return
	log_admin("[key_name(captain)] 当面招募了 [key_name(target)] 加入鹰之团。")
	to_chat(captain, span_notice("[target] 已加入鹰之团。普通团员 [recruit_count()]/[HAWK_RECRUIT_LIMIT] 人。"))

#undef HAWK_RECRUIT_LIMIT
