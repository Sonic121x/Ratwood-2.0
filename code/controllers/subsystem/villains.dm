/datum/controller/subsystem/gamemode
	var/list/rolled_villain_events = list()
	var/list/queued_villains = list()
	var/list/latejoin_antags = list()

/datum/controller/subsystem/gamemode/proc/count_queued_villains(job_title)
	. = 0
	for(var/ckey in queued_villains)
		if(queued_villains[ckey] == job_title)
			.++

/datum/controller/subsystem/gamemode/proc/open_villain_signups()
	if(current_storyteller)
		current_storyteller.guarantees_roundstart_roleset = FALSE
		current_storyteller.roundstart_prob = 0
	for(var/datum/round_event_control/event as anything in rolled_villain_events)
		TriggerEvent(event, TRUE)
	rolled_villain_events = list()
	for(var/datum/round_modifier/M in active_modifiers)
		for(var/event_type in M.trigger_events)
			var/datum/round_event_control/event = locate(event_type) in control
			if(event)
				TriggerEvent(event, TRUE)
	for(var/mob/dead/new_player/player as anything in GLOB.new_player_list)
		var/job_title = queued_villains[player.ckey]
		if(!job_title || !player.client || player.spawning)
			continue
		to_chat(player, span_boldwarning("你已被选中，将以[get_job_title_display(job_title)]的身份加入反派阵营！"))
		player.AttemptLateSpawn(job_title)
	queued_villains = list()

/mob/dead/new_player/proc/VillainChoices()
	var/list/dat = list()

	// Greater villains are hidden from players like their round modifiers; queueable (lesser) villains show their slots
	var/is_admin = !!client?.holder
	if(!SSgamemode.modifiers_rolled)
		dat += "请稍候。"
	else
		dat += "<b>倾国之患：</b><br>"
		if(!is_admin)
			dat += "<i>回合开始时，你有机会按反派偏好被选为倾国之患。</i><br>"
		else
			if(!length(SSgamemode.rolled_villain_events) && !length(SSgamemode.latejoin_antags))
				dat += "无。<br>"
			for(var/datum/round_event_control/antagonist/solo/event as anything in SSgamemode.latejoin_antags)
				dat += "<b>[event.get_display_name()]</b>（[SSgamemode.latejoin_antags[event]] 个名额）<br>"
			for(var/datum/round_event_control/antagonist/event in SSgamemode.rolled_villain_events)
				var/slots = 1
				if(istype(event, /datum/round_event_control/antagonist/solo))
					var/datum/round_event_control/antagonist/solo/solo_event = event
					slots = solo_event.get_antag_amount()
				dat += "<b>[event.get_display_name()]</b>（[slots] 个名额）<br>"
			if(length(SSgamemode.rolled_villain_events))
				dat += "<i>回合开始时按反派偏好抽取。（管理员视图，玩家看不到此列表。）</i><br>"

		dat += "<br><b>宵小之辈：</b><br>"
		var/found = FALSE
		for(var/job_title in GLOB.villain_positions)
			var/datum/job/J = SSjob.GetJob(job_title)
			if(!J || !J.total_positions)
				continue
			found = TRUE
			if(SSticker.current_state <= GAME_STATE_PREGAME)
				var/pref_label = "从不"
				var/pref_color = "red"
				var/next_level = 3
				switch(client.prefs.job_preferences[J.title])
					if(JP_HIGH)
						pref_label = "高"
						pref_color = "slateblue"
						next_level = 4
					if(JP_MEDIUM)
						pref_label = "中"
						pref_color = "green"
						next_level = 1
					if(JP_LOW)
						pref_label = "低"
						pref_color = "orange"
						next_level = 2
				dat += "<a href='?src=[REF(J)];explainjob=1'><font>[J.display_title || J.title]</font></a>（[J.total_positions] 个名额） - <a href='byond://?src=[REF(src)];villain_pref=[J.title];level=[next_level]'><font color=[pref_color]>[pref_label]</font></a><br>"
			else
				dat += "<a href='?src=[REF(J)];explainjob=1'><font>[J.display_title || J.title]</font></a><a href='byond://?src=[REF(src)];SelectedJob=[J.title]'>（[J.current_positions]/[J.total_positions]）</a><a href='?src=[REF(J)];jobsubclassinfo=1'><b><font color = '#6b6743'>(!)</font></b></a><br>"

		if(!found)
			dat += "本轮没有反派职位。"

	var/datum/browser/popup = new(src, "villainchoices", "反派", 340, 400)
	popup.add_stylesheet("playeroptions", 'html/browser/playeroptions.css')
	popup.set_content(jointext(dat, ""))
	popup.open(FALSE)

// this menu allows players 2 boost their stats to wretch tier (+12 weight) & choose between DE / Heavy Armor
GLOBAL_LIST_EMPTY(antag_setups)

/datum/antag_setup
	var/mob/living/carbon/human/user
	var/list/stats = list()
	var/list/defaults = list()
	var/chosen_trait
	var/budget = 20
	var/guide_link
	var/list/chosen_skills = list()
	var/static/list/stat_keys = list(STATKEY_STR, STATKEY_PER, STATKEY_INT, STATKEY_CON, STATKEY_WIL, STATKEY_SPD)
	var/static/list/skill_options = list(
		"Knives" = /datum/skill/combat/knives,
		"Swords" = /datum/skill/combat/swords,
		"Polearms" = /datum/skill/combat/polearms,
		"Maces" = /datum/skill/combat/maces,
		"Axes" = /datum/skill/combat/axes,
		"Whips & Flails" = /datum/skill/combat/whipsflails,
		"Bows" = /datum/skill/combat/bows,
		"Crossbows" = /datum/skill/combat/crossbows,
		"Slings" = /datum/skill/combat/slings,
		"Staves" = /datum/skill/combat/staves,
		"Shields" = /datum/skill/combat/shields,
		"Unarmed" = /datum/skill/combat/unarmed,
		"Wrestling" = /datum/skill/combat/wrestling,
		"Arcane" = /datum/skill/magic/arcane,
		"Miracles" = /datum/skill/magic/holy,
		"Lockpicking" = /datum/skill/misc/lockpicking,
		"Sneaking" = /datum/skill/misc/sneaking,
		"Climbing" = /datum/skill/misc/climbing,
	)

/datum/antag_setup/New(mob/living/carbon/human/H, points = 20, link)
	user = H
	budget = points
	guide_link = link
	var/waited = 0
	while(!H.advjob)
		sleep(1 SECONDS)
		waited += 1 SECONDS
		if(QDELETED(H) || waited > 120 SECONDS)
			qdel(src)
			return
	for(var/key in stat_keys)
		stats[key] = H.get_stat_level(key)
		for(var/datum/status_effect/S in H.status_effects)
			stats[key] -= S.effectedstats[key]
		defaults[key] = stats[key]
	GLOB.antag_setups += src
	open_menu()

/datum/antag_setup/proc/statweight(key)
	if(key == STATKEY_STR || key == STATKEY_SPD)
		return 2
	return 1

/datum/antag_setup/proc/statspent()
	. = 0
	for(var/key in stat_keys)
		. += (stats[key] - 10) * statweight(key)

/datum/antag_setup/proc/open_menu()
	var/contents = "剩余点数：[budget - statspent()]<BR>"
	contents += "--------------<BR>"
	for(var/key in stat_keys)
		contents += "<b>[get_stat_display_name(key)]</b>（[statweight(key)]x）：[stats[key]] "
		contents += "<a href='?src=[REF(src)];raise=[key]'>\[+\]</a> "
		contents += "<a href='?src=[REF(src)];lower=[key]'>\[-\]</a><BR>"
	contents += "--------------<BR>"
	contents += "<b>选择一项特质：</b><BR>"
	contents += "<a href='?src=[REF(src)];trait=dodge'>闪避专家</a><BR>"
	contents += "<a href='?src=[REF(src)];trait=blood'>血稠（减少流血）</a><BR>"
	contents += "已选：[chosen_trait || "无"]<BR>"
	contents += "--------------<BR>"
	contents += "<a href='?src=[REF(src)];skills=1'><b>选择两项技能提升至专家：</b></a><BR>"
	contents += "已选：[length(chosen_skills) ? jointext(skill_labels(chosen_skills), "、") : "无"]<BR>"
	contents += "--------------<BR>"
	if(guide_link)
		contents += "<center><a href='?src=[REF(src)];guide=1'>打开指南</a></center><BR>"
	contents += "<center><a href='?src=[REF(src)];confirm=1'>\[确认\]</a></center>"
	var/datum/browser/popup = new(user, "antagsetup", "披甲执兵", 340, 460)
	popup.set_content(contents)
	popup.open(FALSE)

/datum/antag_setup/Topic(href, href_list)
	if(usr != user)
		return
	if(href_list["raise"])
		var/key = href_list["raise"]
		if(stats[key] < 20 && (budget - statspent()) >= statweight(key))
			stats[key] += 1
		open_menu()
	if(href_list["lower"])
		var/key = href_list["lower"]
		if(stats[key] > defaults[key])
			stats[key] -= 1
		open_menu()
	if(href_list["trait"])
		if(href_list["trait"] == "dodge")
			chosen_trait = TRAIT_DODGEEXPERT
		if(href_list["trait"] == "blood")
			chosen_trait = TRAIT_BLOOD_RESISTANCE
		open_menu()
	if(href_list["skills"])
		var/list/options = skill_labels(skill_options), list/names = list()
		for(var/label in options)
			names += label
		var/list/picked = pick_skills(options, names)
		if(length(picked) == 2)
			chosen_skills = picked
		open_menu()
	if(href_list["guide"])
		user << link(guide_link)
	if(href_list["confirm"])
		if(!chosen_trait)
			to_chat(user, span_warning("请选择一项特质。"))
			return
		if(length(chosen_skills) < 2)
			to_chat(user, span_warning("请选择两项技能。"))
			return
		var/list/applied = list()
		for(var/key in stat_keys)
			var/diff = stats[key] - defaults[key]
			if(diff)
				user.change_stat(key, diff)
				applied[key] = diff
		ADD_TRAIT(user, chosen_trait, TRAIT_GENERIC)
		var/list/skills_applied = list()
		for(var/name in chosen_skills)
			var/skill = skill_options[name]
			var/before = user.get_skill_level(skill)
			user.adjust_skillrank_up_to(skill, SKILL_LEVEL_EXPERT)
			skills_applied[skill] = user.get_skill_level(skill) - before
		user.mind?.antag_setup_skills = skills_applied
		user.mind?.antag_setup_stats = applied
		user.mind?.antag_setup_trait = chosen_trait
		GLOB.antag_setups -= src
		user << browse(null, "window=antagsetup")
		qdel(src)

