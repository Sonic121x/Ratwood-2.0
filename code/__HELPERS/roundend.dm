#define POPCOUNT_SURVIVORS "survivors"					//Not dead at roundend
#define POPCOUNT_ESCAPEES "escapees"					//Not dead and on centcom/shuttles marked as escaped

/datum/controller/subsystem/ticker/proc/gather_roundend_feedback()
	gather_antag_data()
	var/json_file = file("[GLOB.log_directory]/round_end_data.json")
	var/list/file_data = list("escapees" = list("humans" = list(), "silicons" = list(), "others" = list(), "npcs" = list()), "abandoned" = list("humans" = list(), "silicons" = list(), "others" = list(), "npcs" = list()), "ghosts" = list(), "additional data" = list())
	var/num_survivors = 0
	var/num_escapees = 0
	for(var/mob/m in GLOB.mob_list)
		var/escaped
		var/category
		var/list/mob_data = list()
		if(isnewplayer(m))
			continue
		if(m.mind)
			if(m.stat != DEAD && !isbrain(m) && !iscameramob(m))
				num_survivors++
			mob_data += list("name" = m.name, "ckey" = ckey(m.mind.key))
			if(isobserver(m))
				escaped = "ghosts"
			else if(isliving(m))
				var/mob/living/L = m
				mob_data += list("location" = get_area(L), "health" = L.health)
				if(ishuman(L))
					var/mob/living/carbon/human/H = L
					category = "humans"
					mob_data += list("job" = H.mind.assigned_role, "species" = H.dna.species.name)
			else
				category = "others"
				mob_data += list("typepath" = m.type)
		if(!escaped)
			if((m.onCentCom()))
				escaped = "escapees"
				num_escapees++
			else
				escaped = "abandoned"
		if(!m.mind && (!ishuman(m)))
			var/list/npc_nest = file_data["[escaped]"]["npcs"]
			if(npc_nest.Find(initial(m.name)))
				file_data["[escaped]"]["npcs"]["[initial(m.name)]"] += 1
			else
				file_data["[escaped]"]["npcs"]["[initial(m.name)]"] = 1
		else
			if(isobserver(m))
				var/pos = length(file_data["[escaped]"]) + 1
				file_data["[escaped]"]["[pos]"] = mob_data
			else
				if(!category)
					category = "others"
					mob_data += list("name" = m.name, "typepath" = m.type)
				var/pos = length(file_data["[escaped]"]["[category]"]) + 1
				file_data["[escaped]"]["[category]"]["[pos]"] = mob_data
	WRITE_FILE(json_file, json_encode(file_data))
	SSblackbox.record_feedback("nested tally", "round_end_stats", num_survivors, list("survivors", "total"))
	SSblackbox.record_feedback("nested tally", "round_end_stats", num_escapees, list("escapees", "total"))
	SSblackbox.record_feedback("nested tally", "round_end_stats", GLOB.joined_player_list.len, list("players", "total"))
	SSblackbox.record_feedback("nested tally", "round_end_stats", GLOB.joined_player_list.len - num_survivors, list("players", "dead"))
	. = list()
	.[POPCOUNT_SURVIVORS] = num_survivors
	.[POPCOUNT_ESCAPEES] = num_escapees

/datum/controller/subsystem/ticker/proc/gather_antag_data()
	var/team_gid = 1
	var/list/team_ids = list()

	for(var/datum/antagonist/A in GLOB.antagonists)
		if(!A.owner)
			continue

		var/list/antag_info = list()
		antag_info["key"] = A.owner.key
		antag_info["name"] = A.owner.name
		antag_info["antagonist_type"] = A.type
		antag_info["antagonist_name"] = A.name //For auto and custom roles
		antag_info["objectives"] = list()
		antag_info["team"] = list()
		var/datum/team/T = A.get_team()
		if(T)
			antag_info["team"]["type"] = T.type
			antag_info["team"]["name"] = T.name
			if(!team_ids[T])
				team_ids[T] = team_gid++
			antag_info["team"]["id"] = team_ids[T]

		if(A.objectives.len)
			for(var/datum/objective/O in A.objectives)
				var/result = O.check_completion() ? "SUCCESS" : "FAIL"
				antag_info["objectives"] += list(list("objective_type"=O.type,"text"=O.explanation_text,"result"=result))
		SSblackbox.record_feedback("associative", "antagonists", 1, antag_info)

/mob/proc/do_game_over()
	if(SSticker.current_state != GAME_STATE_FINISHED)
		return
	status_flags |= GODMODE
	ai_controller?.set_ai_status(AI_STATUS_OFF)
	if(client)
		add_verb(client, /client/proc/lobbyooc)
		add_verb(client, /client/proc/view_stats)
		client.show_game_over()

/mob/living/do_game_over()
	..()
	adjustEarDamage(0, 6000)
	Stun(6000, 1, 1)
	ADD_TRAIT(src, TRAIT_MUTE, TRAIT_GENERIC)
	walk(src, 0) //stops them mid pathing even if they're stunimmune
	if(isanimal(src))
		var/mob/living/simple_animal/S = src
		S.toggle_ai(AI_OFF)
	if(ishostile(src))
		var/mob/living/simple_animal/hostile/H = src
		H.LoseTarget()
	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		H.mode = NPC_AI_OFF

/client/proc/show_game_over()
	var/atom/movable/screen/splash/credits/S = new(src, FALSE)
	S.Fade(FALSE,FALSE)
	RollCredits()

/datum/controller/subsystem/ticker/proc/declare_completion()
	set waitfor = FALSE

	log_game("The round has ended.")
	dump_chronicle_stats() // weekly economy-stats disk dump (data/chronicle_stats/)

	to_chat(world, "<BR><BR><BR><span class='reallybig'>[realm_name]的这段故事就此落幕。</span>")
	get_end_reason()

	var roundend_music = pick('sound/music/roundend.ogg','sound/music/roundend2.ogg','sound/music/roundend3.ogg')
	var/list/key_list = list()
	for(var/client/C in GLOB.clients)
		if(C.mob)
			SSdroning.kill_droning(C)
			if(!C.prefs || !(C.prefs.toggles & SOUND_MUTE_ROUNDEND))
				C.mob.playsound_local(C.mob, roundend_music, 100, FALSE)
		if(isliving(C.mob) && C.ckey)
			key_list += C.ckey
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD)
			if(H.get_triumphs() < 0)
				H.adjust_triumphs(1)
			if(H.unspent_quirk_points > 0)
				to_chat(H, "\n<font color='purple'>你因剩余[H.unspent_quirk_points]点未使用的怪癖点数而获得凯旋点奖赏。</font>")
				H.playsound_local(get_turf(H), 'sound/misc/notice (2).ogg', 100, FALSE, pressure_affected = FALSE)
				H.adjust_triumphs(H.unspent_quirk_points)
				H.unspent_quirk_points = 0
		if(GLOB.round_join_times[H.ckey] && H.job && H.allmig_reward)
			if((GLOB.round_join_times[H.ckey] + 45 MINUTES) < world.time)
				var/datum/job/job = SSjob.GetJob(H.job)
				if(job && job.round_contrib_points)
					to_chat(H, "\n<font color='purple'>获得 <b>[job.round_contrib_points]</b> 点轮次贡献点。感谢游玩！</font>")
					add_roundpoints(job.round_contrib_points, H.ckey)
	add_roundplayed(key_list)
	update_god_rankings()

	for(var/mob/M in GLOB.mob_list)
		M.do_game_over()

	for(var/I in round_end_events)
		var/datum/callback/cb = I
		cb.InvokeAsync()
	LAZYCLEARLIST(round_end_events)

	to_chat(world, "轮次编号：[GLOB.rogue_round_id]")

	sleep(5 SECONDS)

	gamemode_report()

	to_chat(world, personal_objectives_report())

	sleep(10 SECONDS)

	players_report()

	CHECK_TICK

	SSgamemode.store_roundend_data()

	CHECK_TICK

	//These need update to actually reflect the real antagonists
	//Print a list of antagonists to the server log
	var/list/total_antagonists = list()
	//Look into all mobs in world, dead or alive
	for(var/datum/antagonist/A in GLOB.antagonists)
		if(!A.owner)
			continue
		if(!(A.name in total_antagonists))
			total_antagonists[A.name] = list()
		total_antagonists[A.name] += "[key_name(A.owner)]"

	CHECK_TICK

	//Now print them all into the log!
	log_game("Antagonists at round end were...")
	for(var/antag_name in total_antagonists)
		var/list/L = total_antagonists[antag_name]
		log_game("[antag_name]s :[L.Join(", ")].")

	CHECK_TICK
	SSdbcore.SetRoundEnd()
	SSpersistence.CollectData()

	//stop collecting feedback during grifftime
	SSblackbox.Seal()

	world.TgsAnnounceRoundEnd()

	sleep(10 SECONDS)
	SSvote.initiate_vote("Map", "Actors", null, forced = TRUE)
	ready_for_reboot = TRUE
	standard_reboot()

/datum/controller/subsystem/ticker/proc/get_end_reason()
	var/end_reason

	if(!check_for_lord(forced = TRUE))
		end_reason = pick("失去了统治者，他们注定沦为齐佐的奴隶。",
						"失去了统治者，他们注定葬身夜行怪物之口。",
						"失去了统治者，他们注定沦为地狱的祭品。",
						"失去了统治者，他们注定流亡荒野。",
						"失去了统治者，巫妖把他们变成了自己的玩物。",
						"失去了统治者，心怀妒意的对手掌权施暴。",
						"失去了统治者，侏儒们最终用炸药把小镇夷为平地。",
						"失去了统治者，交际花们榨干了小镇，又转往下一座城镇。",
						"失去了统治者，小镇就此荒废。")

	if(vampire_werewolf() == "vampire")
		end_reason = "吸血鬼榨干小镇后，转向了下一个目标。"
	if(vampire_werewolf() == "werewolf")
		end_reason = "狼人结成邪恶的氏族，劫掠[realm_name]直至其末日。"

	if(SSmapping.retainer.head_rebel_decree)
		end_reason = "农民起义军夺取了王座，向新共同体致敬！"


	if(end_reason)
		to_chat(world, span_bigbold("[end_reason]"))
	else
		var/mob/living/ruler = rulermob
		var/good_ending
		if(ruler?.real_name)
			var/ruler_name = ruler.real_name
			var/title = rulertype || "统治者"
			good_ending = pick( \
				"在[title][ruler_name]的统治下，这片领土依然屹立。", \
				"在[title][ruler_name]的守望下，[realm_name]迎来了新的一天。", \
				"蒙[title][ruler_name]恩泽，[realm_name]的百姓又熬过了一周。", \
				"[title][ruler_name]又维系了领地一周的团结。", \
				"[title][ruler_name]的统治依旧稳固，[realm_name]安然无恙。", \
				"纷争不断，艰难重重，[title][ruler_name]仍保住了[realm_name]的统一。")
		else
			// No ruler this round (e.g. nobody joined as Duke)
			good_ending = pick( \
				"没有统治者指引，[realm_name]竟也撑过了这一周。", \
				"王座空悬，[realm_name]的百姓却又熬过了一周。", \
				"王冠无人佩戴，[realm_name]仍迎来了新的一天。", \
				"纵然群龙无首，[realm_name]的百姓依然顽强地团结在一起，又撑过了一周。")
		to_chat(world, span_bigbold("[good_ending]"))

	// Epilogue — additional flavor text set by usurpation rites
	if(roundend_epilogue)
		to_chat(world, "<BR><b><i>[roundend_epilogue]</i></b>")

/datum/controller/subsystem/ticker/proc/gamemode_report()
	var/list/all_teams = list()
	var/list/all_antagonists = list()

	var/list/header_parts
	if(GLOB.antagonist_teams.len || GLOB.antagonists.len)
		header_parts += "<br>"
		header_parts += "<div style='text-align: center; font-size: 1.2em;'>反派：</div>"
		header_parts += "<hr class='paneldivider'>"
		to_chat(world, header_parts)

	for(var/datum/team/A in GLOB.antagonist_teams)
		if(!A.members)
			continue
		all_teams |= A

	for(var/datum/antagonist/A in GLOB.antagonists)
		if(!A.owner)
			continue
		all_antagonists |= A

	for(var/datum/team/T in all_teams)
		T.roundend_report()
		for(var/datum/antagonist/X in all_antagonists)
			if(X.get_team() == T)
				all_antagonists -= X
		CHECK_TICK

	var/currrent_category
	var/datum/antagonist/previous_category

	sortTim(all_antagonists, GLOBAL_PROC_REF(cmp_antag_roundend))

	for(var/datum/antagonist/A in all_antagonists)
		if(!A.show_in_roundend)
			continue
		if(A.roundend_category != currrent_category)
			if(previous_category)
				previous_category.roundend_report_footer()
			A.roundend_report_header()
			currrent_category = A.roundend_category
			previous_category = A
		A.roundend_report()

		CHECK_TICK

	if(all_antagonists.len)
		var/datum/antagonist/last = all_antagonists[all_antagonists.len]
		if(last.show_in_roundend)
			last.roundend_report_footer()


	return

/datum/controller/subsystem/ticker/proc/standard_reboot()
	if(ready_for_reboot)
		Reboot("Round ended.", "proper completion")
	else
		CRASH("Attempted standard reboot without ticker roundend completion")

//Common part of the report
/datum/controller/subsystem/ticker/proc/build_roundend_report()
	var/list/parts = list()

	CHECK_TICK

	//Antagonists
	parts += antag_report()

	CHECK_TICK

	//Personal objectives
	parts += personal_objectives_report()

	CHECK_TICK
	//Medals
	parts += medal_report()

	listclearnulls(parts)

	return parts.Join()

/datum/controller/subsystem/ticker/proc/survivor_report(client/C, popcount)
	var/list/parts = list()
	var/station_evacuated = round_end

	if(GLOB.round_id)
		var/statspage = CONFIG_GET(string/roundstatsurl)
		var/info = statspage ? "<a href='?action=openLink&link=[url_encode(statspage)][GLOB.round_id]'>[GLOB.round_id]</a>" : GLOB.round_id
		parts += "[FOURSPACES]回合编号：<b>[info]</b>"
	parts += "[FOURSPACES]回合时长：<B>[DisplayTimeText(world.time - SSticker.round_start_time, chinese = TRUE)]</B>"
	var/total_players = GLOB.joined_player_list.len
	if(total_players)
		parts+= "[FOURSPACES]总人数：<B>[total_players]</B>"
		if(station_evacuated)
			parts += "<BR>[FOURSPACES]撤离人数及比例：<B>[popcount[POPCOUNT_ESCAPEES]] ([PERCENT(popcount[POPCOUNT_ESCAPEES]/total_players)]%)</B>"
		parts += "[FOURSPACES]存活人数及比例：<B>[popcount[POPCOUNT_SURVIVORS]] ([PERCENT(popcount[POPCOUNT_SURVIVORS]/total_players)]%)</B>"
		if(SSblackbox.first_death)
			var/list/ded = SSblackbox.first_death
			if(ded.len)
				parts += "[FOURSPACES]首位死者：<b>[ded["name"]]，[ded["role"]]，死于[ded["area"]]。受到的伤害：[ded["damage"]]。[ded["last_words"] ? " 遗言：\"[ded["last_words"]]\"" : ""]</b>"
			//ignore this comment, it fixes the broken sytax parsing caused by the " above
			else
				parts += "[FOURSPACES]<i>本轮无人死亡！</i>"
	return parts.Join("<br>")

/client/proc/roundend_report_file()
	return "data/roundend_reports/[ckey].html"

/datum/controller/subsystem/ticker/proc/show_roundend_report(client/C, previous = FALSE)
	var/datum/browser/roundend_report = new(C, "roundend")
	roundend_report.width = 800
	roundend_report.height = 600
	var/content
	var/filename = C.roundend_report_file()
	if(!previous)
		var/list/report_parts = list(personal_report(C), GLOB.common_report)
		content = report_parts.Join()
		remove_verb(C, /client/proc/show_previous_roundend_report)
		fdel(filename)
		text2file(content, filename)
	else
		content = file2text(filename)
	roundend_report.set_content(content)
	roundend_report.stylesheets = list()
//	roundend_report.add_stylesheet("roundend", 'html/browser/roundend.css')
//	roundend_report.add_stylesheet("font-awesome", 'html/font-awesome/css/all.min.css')
	roundend_report.open(FALSE)

/datum/controller/subsystem/ticker/proc/personal_report(client/C, popcount)
	var/list/parts = list()
	var/mob/M = C.mob
	if(M.mind && !isnewplayer(M))
		if(M.stat != DEAD && !isbrain(M))
			if(round_end)
				parts += "<div class='panel greenborder'>"
				parts += "<span class='greentext'>我以[M.real_name]的身份，在[station_name()]的变故中幸存。</span>"
			else
				parts += "<div class='panel greenborder'>"
				parts += "<span class='greentext'>我以[M.real_name]的身份，在[station_name()]的变故中幸存。</span>"

		else
			parts += "<div class='panel redborder'>"
			parts += "<span class='redtext'>我没能在[station_name()]的变故中幸存……</span>"
	else
		parts += "<div class='panel stationborder'>"
	parts += "<br>"
	parts += GLOB.survivor_report
	parts += "</div>"

	return parts.Join()

/datum/controller/subsystem/ticker/proc/players_report()
	for(var/client/C in GLOB.clients)
		give_show_playerlist_button(C)

/datum/controller/subsystem/ticker/proc/display_report(popcount)
	GLOB.common_report = build_roundend_report()
	GLOB.survivor_report = survivor_report(popcount)
	for(var/client/C in GLOB.clients)
		show_roundend_report(C, FALSE)
		give_show_report_button(C)
		CHECK_TICK

/datum/controller/subsystem/ticker/proc/medal_report()
	if(GLOB.commendations.len)
		var/list/parts = list()
		parts += span_header("勋章表彰：")
		for (var/com in GLOB.commendations)
			parts += com
		return "<div class='panel stationborder'>[parts.Join("<br>")]</div>"
	return ""

/datum/controller/subsystem/ticker/proc/personal_objectives_report()
	var/list/parts = list()
	var/failed_chosen = 0
	var/has_any_objectives = FALSE

	// Header
	parts += "<div class='panel stationborder'>"
	if(GLOB.personal_objective_minds.len)
		parts += "<div style='text-align: center; font-size: 1.2em;'>诸神的勇士：</div>"
		parts += "<hr class='paneldivider'>"

	// Process all minds with personal objectives
	var/last_index = length(GLOB.personal_objective_minds)
	var/current_index = 0
	for(var/datum/mind/mind as anything in GLOB.personal_objective_minds)
		current_index++
		if(!mind.personal_objectives || !mind.personal_objectives.len)
			continue

		has_any_objectives = TRUE
		var/any_success = FALSE
		for(var/datum/objective/objective as anything in mind.personal_objectives)
			if(objective.check_completion())
				any_success = TRUE
				break

		if(!any_success)
			failed_chosen++
			continue

		var/name_with_title
		if(mind.current)
			name_with_title = printplayer(mind)
		else
			name_with_title = "<b>无名勇士</b>"

		parts += "[name_with_title]"

		var/obj_count = 1
		for(var/datum/objective/objective as anything in mind.personal_objectives)
			var/result = objective.check_completion() ? span_greentext("凯旋！") : span_redtext("失败")
			parts += "<B>目标 #[obj_count]</B>: [objective.explanation_text] - [result]"
			obj_count++

		if(current_index < last_index)
			parts += "<br>"
		CHECK_TICK

	if(!has_any_objectives)
		parts += "<div style='text-align: center;'>本回合未分配个人目标。</div>"
	else if(failed_chosen > 0)
		if(failed_chosen == 1)
			parts += "<div style='text-align: center;'>1 位神选者未能成为勇士。</div>"
		else
			parts += "<div style='text-align: center;'>[failed_chosen] 位神选者未能成为勇士。</div>"

	parts += "</div>"

	return parts.Join("<br>")

/datum/controller/subsystem/ticker/proc/antag_report()
	var/list/result = list()
	var/list/all_teams = list()
	var/list/all_antagonists = list()

	for(var/datum/team/A in GLOB.antagonist_teams)
		if(!A.members)
			continue
		all_teams |= A

	for(var/datum/antagonist/A in GLOB.antagonists)
		if(!A.owner)
			continue
		all_antagonists |= A

	for(var/datum/team/T in all_teams)
		result += T.roundend_report()
		for(var/datum/antagonist/X in all_antagonists)
			if(X.get_team() == T)
				all_antagonists -= X
		result += " "//newline between teams
		CHECK_TICK

	var/currrent_category
	var/datum/antagonist/previous_category

	sortTim(all_antagonists, GLOBAL_PROC_REF(cmp_antag_roundend))

	for(var/datum/antagonist/A in all_antagonists)
		if(!A.show_in_roundend)
			continue
		if(A.roundend_category != currrent_category)
			if(previous_category)
				result += previous_category.roundend_report_footer()
				result += "</div>"
			result += "<div class='panel redborder'>"
			result += A.roundend_report_header()
			currrent_category = A.roundend_category
			previous_category = A
		result += A.roundend_report()
		result += "<br>"
		CHECK_TICK

	if(all_antagonists.len)
		var/datum/antagonist/last = all_antagonists[all_antagonists.len]
		result += last.roundend_report_footer()
		result += "</div>"

	return result.Join()

/proc/cmp_antag_category(datum/antagonist/A,datum/antagonist/B)
	return sorttext(B.roundend_category,A.roundend_category)

/// Round-end order: by category, then each antag's roundend_sort_order() within it
/proc/cmp_antag_roundend(datum/antagonist/A,datum/antagonist/B)
	. = cmp_antag_category(A, B)
	if(!.)
		. = A.roundend_sort_order() - B.roundend_sort_order()

/datum/controller/subsystem/ticker/proc/give_show_report_button(client/C)
	var/datum/action/report/R = new
	C.player_details.player_actions += R
	R.Grant(C.mob)
	to_chat(C,"<a href='?src=[REF(R)];report=1'>再次查看回合结算报告</a>")

/datum/controller/subsystem/ticker/proc/give_show_playerlist_button(client/C)
	set waitfor = 0
	to_chat(C,"<a href='?src=[C];playerlistrogue=1'>* 查看玩家列表 *</a>")
	to_chat(C,"<a href='byond://?src=[C];viewstats=1'>* 查看统计数据 *</a>")
	C.show_round_stats(pick_assoc(GLOB.featured_stats))
	C.commendsomeone(forced = TRUE)

/datum/action/report
	name = "查看回合结算报告"
	button_icon_state = "round_end"

/datum/action/report/Trigger()
	if(owner && GLOB.common_report && SSticker.current_state == GAME_STATE_FINISHED)
		SSticker.show_roundend_report(owner.client, FALSE)

/datum/action/report/IsAvailable()
	return 1

/datum/action/report/Topic(href,href_list)
	if(usr != owner)
		return
	if(href_list["report"])
		Trigger()
		return

/proc/printplayer(datum/mind/ply, fleecheck)
	var/jobtext = ""
	if(ply.assigned_role)
		jobtext = "（<b>[SSjob.GetJob(ply.assigned_role)?.display_title || ply.assigned_role]</b>）"
	var/usede = ply.key
	if(ply.key)
		usede = ckey(ply.key)
		if(ckey(ply.key) in GLOB.anonymize)
			usede = get_fake_key(ckey(ply.key))
	var/text = "<b>[usede]</b> 扮演了 <b>[ply.name]</b>[jobtext]，并"
	if(ply.current)
		if(ply.current.stat == DEAD)
			text += span_redtext("已死亡。")
		else
			text += span_greentext("存活了下来。")
	else
		text += span_redtext("已死亡。")
	return text

/proc/printplayerlist(list/players,fleecheck)
	var/list/parts = list()

	parts += "<ul class='playerlist'>"
	for(var/datum/mind/M in players)
		parts += "<li>[printplayer(M,fleecheck)]</li>"
	parts += "</ul>"
	return parts.Join()


/proc/printobjectives(list/objectives)
	if(!objectives || !objectives.len)
		return
	var/list/objective_parts = list()
	var/count = 1
	for(var/datum/objective/objective in objectives)
		if(objective.check_completion())
			objective_parts += "<b>目标 #[count]</b>: [objective.explanation_text] <span class='greentext'>成功！</span>"
		else
			objective_parts += "<b>目标 #[count]</b>: [objective.explanation_text] <span class='redtext'>失败。</span>"
		count++
	return objective_parts.Join("<br>")

/datum/controller/subsystem/ticker/proc/save_admin_data()
	if(IsAdminAdvancedProcCall())
		to_chat(usr, span_adminprefix("检测到高级过程调用，已阻止将管理员权限组同步到数据库。"))
		return
	if(CONFIG_GET(flag/admin_legacy_system)) //we're already using legacy system so there's nothing to save
		return
	else if(load_admins(TRUE)) //returns true if there was a database failure and the backup was loaded from
		return
	sync_ranks_with_db()
	var/list/sql_admins = list()
	for(var/i in GLOB.protected_admins)
		var/datum/admins/A = GLOB.protected_admins[i]
		sql_admins += list(list("ckey" = A.target, "rank" = A.rank.name))
	SSdbcore.MassInsert(format_table_name("admin"), sql_admins, duplicate_key = TRUE)
	var/datum/db_query/query_admin_rank_update = SSdbcore.NewQuery("UPDATE [format_table_name("player")] p INNER JOIN [format_table_name("admin")] a ON p.ckey = a.ckey SET p.lastadminrank = a.rank")
	query_admin_rank_update.Execute()
	qdel(query_admin_rank_update)

	//json format backup file generation stored per server
	var/json_file = file("data/admins_backup.json")
	var/list/file_data = list("ranks" = list(), "admins" = list())
	for(var/datum/admin_rank/R in GLOB.admin_ranks)
		file_data["ranks"]["[R.name]"] = list()
		file_data["ranks"]["[R.name]"]["include rights"] = R.include_rights
		file_data["ranks"]["[R.name]"]["exclude rights"] = R.exclude_rights
		file_data["ranks"]["[R.name]"]["can edit rights"] = R.can_edit_rights
	for(var/i in GLOB.admin_datums+GLOB.deadmins)
		var/datum/admins/A = GLOB.admin_datums[i]
		if(!A)
			A = GLOB.deadmins[i]
			if (!A)
				continue
		file_data["admins"]["[i]"] = A.rank.name
	fdel(json_file)
	WRITE_FILE(json_file, json_encode(file_data))

/datum/controller/subsystem/ticker/proc/update_everything_flag_in_db()
	for(var/datum/admin_rank/R in GLOB.admin_ranks)
		var/list/ss_flags = list()
		if(R.include_rights == R_EVERYTHING)
			ss_flags += "flags" // 自定义修改：管理员职级表的权限列仍名为 flags
		if(R.exclude_rights == R_EVERYTHING)
			ss_flags += "exclude_flags"
		if(R.can_edit_rights == R_EVERYTHING)
			ss_flags += "can_edit_flags"
		if(!ss_flags.len)
			continue
		var/flags_to_check = ss_flags.Join(" != [R_EVERYTHING] AND ") + " != [R_EVERYTHING]"
		var/datum/db_query/query_check_everything_ranks = SSdbcore.NewQuery(
			"SELECT flags, exclude_flags, can_edit_flags FROM [format_table_name("admin_ranks")] WHERE rank = :rank AND ([flags_to_check])", // 自定义修改：按实际数据库列名读取权限
			list("rank" = R.name)
		)
		if(!query_check_everything_ranks.Execute())
			qdel(query_check_everything_ranks)
			return
		if(query_check_everything_ranks.NextRow()) //no row is returned if the rank already has the correct flag value
			var/flags_to_update = ss_flags.Join(" = [R_EVERYTHING], ") + " = [R_EVERYTHING]"
			var/datum/db_query/query_update_everything_ranks = SSdbcore.NewQuery(
				"UPDATE [format_table_name("admin_ranks")] SET [flags_to_update] WHERE rank = :rank",
				list("rank" = R.name)
			)
			if(!query_update_everything_ranks.Execute())
				qdel(query_update_everything_ranks)
				return
			qdel(query_update_everything_ranks)
		qdel(query_check_everything_ranks)
