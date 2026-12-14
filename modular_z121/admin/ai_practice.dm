/client/var/datum/z121_practice_panel/z121_practice

/client/proc/z121_ai_practice()
	set name = "AI对练"
	set category = "MOD"
	set desc = "配置或复制人形对手，进行会造成真实伤害的 AI 对练。"
	if(!mob || !check_rights_for(src, R_ADMIN))
		return
	if(QDELETED(z121_practice))
		z121_practice = new(src)
	z121_practice.ui_interact(mob)

/client/Del()
	QDEL_NULL(z121_dummy_settings)
	QDEL_NULL(z121_practice)
	return ..()

/datum/z121_practice_panel
	var/client/admin
	var/datum/z121_practice_config/config
	var/datum/weakref/selected
	var/datum/z121_practice_round/current
	var/list/item_search
	var/notice
	var/list/recap
	var/prompting = FALSE

/datum/z121_practice_panel/New(client/owner)
	..()
	admin = owner
	config = new()
	item_search = z121_admin_item_page("", 0)
	if(z121_practice_target(admin.mob))
		selected = WEAKREF(admin.mob)

/datum/z121_practice_panel/Destroy()
	SStgui.close_uis(src)
	current?.finish("管理员已离线。")
	if(admin?.z121_practice == src)
		admin.z121_practice = null
	QDEL_NULL(config)
	admin = null
	selected = null
	current = null
	return ..()

/datum/z121_practice_panel/proc/allowed(mob/user)
	return !QDELETED(src) && admin && admin.z121_practice == src && user && user == admin.mob && user.client == admin && check_rights_for(admin, R_ADMIN)

/datum/z121_practice_panel/ui_state(mob/user)
	return allowed(user) ? GLOB.always_state : GLOB.never_state

/datum/z121_practice_panel/ui_status(mob/user, datum/ui_state/state)
	return allowed(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/z121_practice_panel/ui_interact(mob/user, datum/tgui/ui)
	if(!allowed(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AIPractice", "AI对练")
		ui.open()

/datum/z121_practice_panel/ui_static_data(mob/user)
	if(!allowed(user))
		return list()
	var/list/symbols = z121_practice_traits()
	var/list/traits = list()
	for(var/id in symbols)
		traits += list(list("id" = id, "name" = get_rogue_trait_display(id), "symbol" = symbols[id], "desc" = GLOB.html_tags.Replace(GLOB.roguetraits[id] || "", "")))
	var/list/skills = list()
	for(var/path in SSskills.all_skills)
		var/datum/skill/skill = GetSkillRef(path)
		var/datum/skill/category = skill.abstract_type
		skills += list(list("id" = "[path]", "name" = skill.name, "group" = initial(category.name)))
	var/list/stats = list()
	for(var/id in MOBSTATS)
		stats[id] = get_stat_display_name(id)
	return list("statNames" = stats, "skillList" = skills, "traitList" = traits, "speciesList" = z121_practice_species(), "slots" = z121_practice_slots())

/datum/z121_practice_panel/ui_data(mob/user)
	if(!allowed(user))
		return list()
	var/mob/living/carbon/human/target = selected?.resolve()
	return list(
		"target" = z121_practice_target(target) ? z121_practice_label(target) : null,
		"self" = z121_practice_target(user),
		"active" = !!current, "remaining" = current?.countdown,
		"source" = config.copied_from, "species" = config.species_id,
		"stats" = config.stats, "skills" = config.skills, "traits" = config.traits,
		"equipment" = config.equipment, "labels" = config.item_labels(),
		"search" = item_search, "recap" = recap, "notice" = notice)

/proc/z121_practice_candidate(mob/living/carbon/human/body)
	return ishuman(body) && !QDELETED(body) && isturf(body.loc) && !istype(body, /mob/living/carbon/human/dummy) && !istype(body, /mob/living/carbon/human/species/z121_practice)

/proc/z121_practice_target(mob/living/carbon/human/body)
	return z121_practice_candidate(body) && body.stat == CONSCIOUS && z121_practice_participant(body)

/proc/z121_practice_participant(mob/living/carbon/human/body, require_awake = TRUE)
	if(QDELETED(body) || (require_awake && !z121_fight_enemy_awake(body)))
		return FALSE
	return !!body.client || (!body.world_cleanup_had_player && !body.key && !body.mind?.key && !body.lastKnownIP)

/proc/z121_practice_label(mob/living/carbon/human/body)
	return "[body.real_name]（[body.ckey || (body.world_cleanup_had_player ? "已离线" : "NPC")]， [body.x], [body.y], [body.z]）"

/datum/z121_practice_panel/proc/choose_body(mob/user, copying)
	var/list/options = list()
	var/list/counts = list()
	for(var/mob/living/carbon/human/body as anything in GLOB.human_list)
		if(copying ? !z121_practice_candidate(body) : !z121_practice_target(body))
			continue
		var/label = avoid_assoc_duplicate_keys(z121_practice_label(body), counts)
		options[label] = body
	if(!length(options))
		notice = "当前没有可选的人形角色。"
		return
	var/choice = tgui_input_list(user, copying ? "选择复制来源，当前配置将被替换。" : "选择对练 NPC 要挑战的角色。", "AI对练", sortList(options))
	if(!choice || !allowed(user) || current)
		return
	var/mob/living/carbon/human/body = options[choice]
	if(copying ? !z121_practice_candidate(body) : !z121_practice_target(body))
		notice = "该角色已失效，请重新选择。"
		return
	if(!copying)
		selected = WEAKREF(body)
		notice = null
		return
	var/datum/z121_practice_config/copy = new()
	var/error = copy.copy_from(body)
	if(error)
		qdel(copy)
		notice = error
		return
	qdel(config)
	config = copy
	notice = "已复制[body.real_name]的战斗配置，仍可调整。"

/datum/z121_practice_panel/proc/confirm_challenge(mob/user, mob/living/carbon/human/target)
	var/message = "确认挑战[z121_practice_label(target)]？\n\n三秒后开战，可能造成真实伤亡及装备损耗。\n结束时仅回收副本和生成的装备，不会恢复参战角色。"
	return z121_confirm_practice(user, "AI对练", message)

// 两种对练共用 AIPractice 的大号确认框。正文可独立滚动，底部按钮始终可见。
/proc/z121_confirm_practice(mob/user, title, message, accept = "确认挑战")
	if(!user?.client)
		return FALSE
	var/list/buttons = list(accept, "取消")
	if(!user.client.prefs.tgui_pref)
		return tgui_alert(user, message, title, buttons) == accept
	var/datum/tgui_alert/prompt = new(user, message, title, buttons, 0, TRUE, GLOB.tgui_always_state)
	var/datum/tgui/ui = new(user, prompt, "AIPractice", prompt.title)
	ui.close_on_mob_transfer = TRUE
	ui.set_autoupdate(FALSE)
	if(ui.open("无法打开对练确认框，请先关闭其他窗口。"))
		prompt.wait()
	else if(!QDELETED(ui))
		ui.close()
	. = prompt?.choice == accept
	qdel(prompt)

/datum/z121_practice_panel/proc/challenge(mob/user)
	var/mob/living/carbon/human/target = selected?.resolve()
	if(!z121_practice_target(target))
		notice = "请先选择清醒的挑战目标。"
		return
	if(!confirm_challenge(user, target) || !allowed(user) || current)
		return
	if(selected?.resolve() != target || !z121_practice_target(target))
		notice = "目标已离开或失去意识。"
		return
	var/datum/z121_practice_round/duel = new(src, target)
	current = duel
	try
		duel.spawn_opponent(config)
	catch(var/exception/error)
		log_runtime("AI 对练初始化异常：[error]")
		duel.finish("副本初始化失败，请检查种族、特性和装备。")

/datum/z121_practice_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || !ui || ui.user != usr || !allowed(usr))
		return FALSE
	if(action == "stop")
		current?.finish("管理员已停止对练。")
		return TRUE
	if(action == "items")
		if(!istext(params["query"]) || length_char(params["query"]) > 256 || !z121_role_integer(params["page"], 0, 1000))
			return FALSE
		item_search = z121_admin_item_page(params["query"], params["page"])
		return TRUE
	if(prompting || current)
		return FALSE
	var/id = params["id"]
	var/value = params["value"]
	switch(action)
		if("copy", "target", "start")
			prompting = TRUE
			if(action == "start")
				challenge(usr)
			else
				choose_body(usr, action == "copy")
			prompting = FALSE
			return TRUE
		if("self")
			if(!z121_practice_target(usr))
				return FALSE
			selected = WEAKREF(usr)
		if("reset")
			qdel(config)
			config = new()
		if("species")
			if(!istext(id) || !(id in z121_practice_species()))
				return FALSE
			config.species_id = id
		if("stat")
			if(!(id in MOBSTATS) || !z121_role_integer(value, 1, 20))
				return FALSE
			config.stats[id] = value
		if("skill")
			if(!istext(id) || !(text2path(id) in SSskills.all_skills) || !z121_role_integer(value, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY))
				return FALSE
			config.skills["[text2path(id)]"] = value
		if("trait")
			if(!istext(id) || !(id in z121_practice_traits()))
				return FALSE
			config.traits ^= list(id)
		if("equip")
			if(!istext(id) || !(id in z121_practice_slots()))
				return FALSE
			if(isnull(value))
				config.equipment -= id
			else if(istext(value) && (value in z121_admin_item_catalog()))
				config.equipment[id] = value
			else
				return FALSE
		else
			return FALSE
	notice = null
	return TRUE
