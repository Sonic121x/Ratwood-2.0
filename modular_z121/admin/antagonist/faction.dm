/datum/team/z121_custom
	var/list/templates = list()
	var/list/ritual_goals = list()
	var/list/offered_minds = list()
	var/recruit_limit = 0
	var/recruited = 0
	var/reservations = 0
	var/roundend_announced = FALSE

// 只沿可达模板链建立快照，先登记再继续，允许自引用及循环招募。
/proc/z121_freeze_role_templates(list/root, list/library, list/templates)
	var/key = root["member"]
	while(length(key) && !(key in templates))
		var/list/record = library[key]
		if(!record)
			return "找不到成员模板「[key]」。"
		var/list/config = z121_decode_role_config(record["json"])
		var/problem = z121_role_validate(config)
		if(problem)
			return "成员模板「[key]」：[problem]"
		config = z121_active_role_config(config)
		templates[key] = config
		key = config["member"]
	return null

/datum/objective/z121_faction_rite
	name = "阵营献祭"
	var/rite_name
	var/progress = 0

/datum/objective/z121_faction_rite/proc/refresh()
	completed = progress >= target_amount
	explanation_text = "[rite_name]（[progress]／[target_amount]）"
	team_explanation_text = explanation_text

/datum/team/z121_custom/proc/register_rites(list/rites)
	for(var/list/rite as anything in rites)
		var/key = json_encode(rite)
		if(ritual_goals[key])
			continue
		var/datum/objective/z121_faction_rite/goal = new
		goal.team = src
		goal.rite_name = html_encode(rite["name"])
		goal.target_amount = rite["count"]
		goal.refresh()
		ritual_goals[key] = goal
		objectives += goal
		for(var/datum/mind/member as anything in members)
			var/datum/antagonist/custom/z121_generated/role = member.has_antag_datum(/datum/antagonist/custom/z121_generated)
			if(role?.custom_team == src)
				role.objectives |= goal

// 公屏的 gamemode_report() 忽略返回值，浏览器的 antag_report() 则收集同一个返回值。
/datum/team/z121_custom/roundend_report()
	if(!show_roundend_report || !length(members))
		return
	var/list/report = list()
	for(var/datum/mind/member as anything in members)
		var/datum/antagonist/custom/z121_generated/role = member.has_antag_datum(/datum/antagonist/custom/z121_generated)
		if(!role || !role.show_in_roundend || role.custom_team != src)
			continue
		report += "<b>【[role.name]】</b> [printplayer(member)]"
		var/list/personal = role.objectives - objectives
		if(length(personal))
			report += printobjectives(personal)
	if(!length(report))
		return
	report.Insert(1, span_header("自定义反派阵营 · [name]"))
	if(length(objectives))
		report += span_bold("阵营共同目标")
		var/succeeded = 0
		var/index = 0
		for(var/datum/objective/goal as anything in objectives)
			var/complete = goal.check_completion()
			if(complete)
				succeeded++
			report += "<b>目标 #[++index]</b> [goal.explanation_text]　[complete ? span_greentext("成功") : span_redtext("失败")]"
		report += succeeded == length(objectives) ? span_greentext("阵营目标全部完成。") : span_redtext("阵营目标完成 [succeeded]／[length(objectives)]。")
	var/html = "<div class='panel redborder'>[report.Join("<br>")]</div>"
	if(SSticker.current_state == GAME_STATE_FINISHED && !roundend_announced)
		roundend_announced = TRUE
		to_chat(world, html)
	return html

/datum/antagonist/custom/z121_generated
	show_in_antagpanel = FALSE
	roundend_category = "自定义反派"
	var/list/config
	var/datum/callback/pending_roundend_title
	var/roundend_title
	var/previous_special_role

/datum/antagonist/custom/z121_generated/on_gain()
	// 多重反派身份会另按 roundend_category 列出，分类也须标明实际获得的身份。
	roundend_category = "自定义反派 · [name]"
	pending_roundend_title = CALLBACK(src, PROC_REF(publish_roundend_title))
	SSticker.OnRoundend(pending_roundend_title)
	return ..()

/datum/antagonist/custom/z121_generated/proc/publish_roundend_title()
	// 编年史只读取 special_role。到回合结束才填显示用称号，避免预设名称触发游戏内的身份判断。
	pending_roundend_title = null
	if(QDELETED(src) || !owner || !show_in_roundend || !custom_team?.show_roundend_report || owner.special_role || !(src in owner.antag_datums))
		return
	previous_special_role = owner.special_role
	roundend_title = roundend_category
	owner.special_role = roundend_title

/datum/antagonist/custom/z121_generated/Destroy()
	if(pending_roundend_title && SSticker)
		LAZYREMOVE(SSticker.round_end_events, pending_roundend_title)
		pending_roundend_title = null
	if(roundend_title && owner && owner.special_role == roundend_title)
		owner.special_role = previous_special_role
	return ..()

/datum/antagonist/custom/z121_generated/can_be_owned(datum/mind/new_owner)
	return islist(config) && ..()

/datum/antagonist/custom/z121_generated/apply_innate_effects(mob/living/mob_override)
	var/mob/living/body = mob_override || owner?.current
	if(!ishuman(body) || !config)
		return
	if(length(config["commands"]))
		add_verb(body, /mob/living/carbon/human/proc/z121_role_orders)
	if(length(config["member"]))
		add_verb(body, /mob/living/carbon/human/proc/z121_role_invite)
	if(length(config["rites"]))
		add_verb(body, /mob/living/carbon/human/proc/z121_role_draw)

/datum/antagonist/custom/z121_generated/remove_innate_effects(mob/living/mob_override)
	var/mob/living/body = mob_override || owner?.current
	if(body)
		remove_verb(body, list(/mob/living/carbon/human/proc/z121_role_orders, /mob/living/carbon/human/proc/z121_role_invite, /mob/living/carbon/human/proc/z121_role_draw))

/mob/living/carbon/human/proc/z121_current_role()
	if(mind?.current == src)
		return mind.has_antag_datum(/datum/antagonist/custom/z121_generated)

/proc/z121_role_eligible(mob/living/carbon/human/body)
	return ishuman(body) && !QDELETED(body) && body.client && body.stat != DEAD && body.mind && body.mind.current == body && get_turf(body)

/datum/mind/var/z121_role_pending = FALSE

/datum/team/z121_custom/proc/grant_role(mob/living/carbon/human/body, list/config, list/receipt)
	if(!z121_role_eligible(body) || body.z121_current_role() || body.mind.z121_role_pending)
		return "目标已经失效、已有通用反派身份或正在接受发放。"
	var/datum/mind/recipient = body.mind
	var/list/notes = list()
	var/problem = z121_role_powers(body, config, notes)
	if(problem)
		return problem
	var/datum/antagonist/custom/z121_generated/role = new
	role.name = html_encode(config["name"])
	role.config = config
	recipient.z121_role_pending = TRUE
	try
		if(!recipient.add_antag_datum(role, src, TRUE))
			recipient.z121_role_pending = FALSE
			return "现有身份与此反派身份不兼容。"
		for(var/goal_text in config["goals"])
			role.objectives += new /datum/objective/custom(html_encode(goal_text), recipient)
		register_rites(config["rites"])
		role.objectives |= objectives
		for(var/list/row as anything in config["stats"])
			z121_stat_delta(body, row["id"], row["n"])
		for(var/id in config["add"])
			ADD_TRAIT(body, id, "z121_antagonist_grant")
		for(var/id in config["remove"])
			var/list/sources = body.status_traits?[id]
			if(length(sources))
				REMOVE_TRAIT(body, id, sources.Copy())
		problem = z121_role_powers(body, config, list(), TRUE)
		body.update_stamina()
		body.updatehealth()
		to_chat(body, span_userdanger("你的反派身份是「[role.name]」。"))
		recipient.announce_objectives()
		var/list/items = z121_role_deliver(body, config["items"])
		if(islist(receipt))
			receipt += items
		if(length(items))
			to_chat(body, span_notice(items.Join("；")))
		if(problem)
			to_chat(body, span_warning(html_encode(problem)))
			log_admin("通用反派：[key_name(recipient)] 发放能力时出现异常：[problem]")
		log_admin("通用反派：[key_name(recipient)] 加入阵营 [name] ([REF(src)])。配置 [json_encode(config)]。交付 [items.Join("；")]。")
	catch(var/exception/error)
		recipient.z121_role_pending = FALSE
		log_admin("通用反派：为 [key_name(recipient)] 发放时出现异常：[error]。")
		return "发放过程出现异常，请检查管理员日志和目标当前状态。"
	recipient.z121_role_pending = FALSE
	return problem

/mob/living/carbon/human/proc/z121_role_orders()
	set name = "反派指令"
	set category = "反派"
	var/datum/antagonist/custom/z121_generated/role = z121_current_role()
	if(!role)
		return
	var/list/choices = list()
	for(var/list/command as anything in role.config["commands"])
		choices[command["name"]] = command["text"]
	var/key = tgui_input_list(src, "选择要阅读的指令。", "反派指令", choices)
	if(key && z121_current_role() == role && (key in choices))
		to_chat(src, span_notice("[html_encode(key)]：[html_encode(choices[key])]"))

/datum/antagonist/custom/z121_generated/proc/can_invite(mob/living/carbon/human/recruiter, mob/living/carbon/human/target)
	var/datum/team/z121_custom/team = custom_team
	return !QDELETED(src) && istype(team) && z121_role_eligible(recruiter) && recruiter.z121_current_role() == src && recruiter.stat == CONSCIOUS && length(config["member"]) && z121_role_eligible(target) && target != recruiter && target.stat == CONSCIOUS && recruiter.Adjacent(target) && !target.z121_current_role() && !target.mind.z121_role_pending && !team.pending_sacrifice(target.mind) && team.recruited + team.reservations < team.recruit_limit

/mob/living/carbon/human/proc/z121_role_invite()
	set name = "招募成员"
	set category = "反派"
	var/datum/antagonist/custom/z121_generated/role = z121_current_role()
	if(!role)
		return
	var/list/choices = list()
	for(var/mob/living/carbon/human/other in view(1, src))
		if(role.can_invite(src, other))
			choices["[other.real_name]（[length(choices) + 1]）"] = other
	if(!length(choices))
		to_chat(src, span_warning("附近没有可邀请的成员，或阵营招募名额已满。"))
		return
	var/key = tgui_input_list(src, "选择相邻的成员。", "招募成员", choices)
	var/mob/living/carbon/human/target = choices[key]
	if(!target || QDELETED(role) || !role.can_invite(src, target))
		return
	var/datum/team/z121_custom/team = role.custom_team
	var/list/template = team.templates[role.config["member"]]
	var/datum/mind/original = target.mind
	var/client/player = target.client
	var/client/inviter = client
	var/list/template_goals = template["goals"]
	var/list/goals = template_goals.Copy()
	for(var/datum/objective/goal as anything in team.objectives)
		goals += html_decode(goal.explanation_text)
	for(var/list/rite as anything in template["rites"])
		goals |= "[rite["name"]]（目标 [rite["count"]] 次）"
	var/answer = tgui_alert(target, "[real_name] 邀请你加入「[html_decode(team.name)]」，成为「[template["name"]]」。\n目标：[goals.Join("；")]", "反派招募", list("接受", "拒绝"), timeout = 30 SECONDS)
	if(answer == "接受" && is_banned_from(player?.ckey, ROLE_SYNDICATE))
		to_chat(src, span_warning("该玩家无法接受反派身份。"))
		return
	if(answer != "接受" || QDELETED(role) || QDELETED(target) || client != inviter || target.client != player || target.mind != original || !role.can_invite(src, target))
		to_chat(src, span_warning("邀请未被接受或已失效。"))
		return
	team.reservations++
	var/problem = team.grant_role(target, template)
	team.reservations--
	if(original in team.members)
		team.recruited++
		log_admin("[key_name(src)] 招募了 [key_name(original)]，阵营 [team.name] ([REF(team)])。")
	if(problem)
		to_chat(src, span_warning(html_encode(problem)))
		return
	to_chat(src, span_notice("[target] 加入了阵营。已用名额 [team.recruited]／[team.recruit_limit]。"))
