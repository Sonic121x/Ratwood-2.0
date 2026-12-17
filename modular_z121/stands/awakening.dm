/mob/living/carbon/human/var/z121_stand_poll_pending = FALSE

/client/proc/z121_awaken_stand()
	set name = "替身觉醒"
	set category = "MOD"
	set desc = "为一名玩家觉醒替身，并征召幽灵扮演。"

	if(!check_rights(R_ADMIN))
		return
	var/list/players = list()
	for(var/mob/living/carbon/human/player in GLOB.player_list)
		if(player.client && player.stat != DEAD && !player.z121_stand && !player.z121_stand_poll_pending)
			players["[player.real_name]（[player.ckey]）"] = player
	if(!length(players))
		to_chat(src, span_warning("当前没有可以觉醒替身的在线角色。"))
		return
	var/selection = input(src, "选择要觉醒替身的玩家。", "替身觉醒") as null|anything in sortList(players)
	if(!selection)
		return
	var/mob/living/carbon/human/host = players[selection]
	if(QDELETED(host) || !host.client || selection != "[host.real_name]（[host.ckey]）")
		to_chat(src, span_warning("所选玩家的角色已改变，请重新选择。"))
		return
	var/client/host_player = host.client

	var/static/list/stand_types = list(/mob/living/simple_animal/z121_stand/the_world)
	var/list/options = list("随机觉醒替身")
	for(var/mob/living/simple_animal/z121_stand/stand_type as anything in stand_types)
		options[initial(stand_type.name)] = stand_type
	var/choice = input(src, "选择 [host.real_name] 要觉醒的替身。", "替身觉醒") as null|anything in options
	if(!choice || !check_rights_for(src, R_ADMIN))
		return
	if(QDELETED(host) || host.client != host_player || host.stat == DEAD || host.z121_stand || host.z121_stand_poll_pending)
		to_chat(src, span_warning("该角色已离开、死亡、拥有替身或正在征召。"))
		return
	var/selected_type = choice == "随机觉醒替身" ? pick(stand_types) : options[choice]
	z121_recruit_stand(src, host, host_player, selected_type)

// 征召独立于发起者的连接，管理员离线后仍会释放本体的占位。
/proc/z121_recruit_stand(client/administrator, mob/living/carbon/human/host, client/host_player, mob/living/simple_animal/z121_stand/stand_type)
	host.z121_stand_poll_pending = TRUE
	var/stand_name = initial(stand_type.name)
	to_chat(administrator, span_notice("正在为 [host.real_name] 征召替身「[stand_name]」，报名将在30秒后截止。"))
	var/list/volunteers = pollGhostCandidates("你愿意成为 [html_encode(host.real_name)] 的替身「[stand_name]」吗？", poll_time = 30 SECONDS)
	if(!QDELETED(host))
		host.z121_stand_poll_pending = FALSE
	if(!check_rights_for(administrator, R_ADMIN))
		return
	if(QDELETED(host) || !host_player || host.client != host_player || host.stat == DEAD || host.z121_stand)
		to_chat(administrator, span_warning("征召已取消，本体已失去觉醒资格。"))
		return
	var/list/eligible = list()
	for(var/mob/volunteer as anything in volunteers)
		if(QDELETED(volunteer) || volunteer.client?.mob != volunteer)
			continue
		if(isnewplayer(volunteer))
			var/mob/dead/new_player/lobby_candidate = volunteer
			if(lobby_candidate.spawning)
				continue
		eligible += volunteer
	if(!length(eligible))
		to_chat(administrator, span_warning("没有可接任的志愿者，本次觉醒已取消。"))
		return

	var/mob/chosen = pick(eligible)
	var/client/stand_player = chosen.client
	var/mob/living/simple_animal/z121_stand/stand = new stand_type(host)
	if(!stand.bind_to_host(host))
		qdel(stand)
		to_chat(administrator, span_warning("替身未能与本体建立联系。"))
		return
	if(isnewplayer(chosen))
		var/mob/dead/new_player/lobby_player = chosen
		lobby_player.close_spawn_windows()
	stand.key = chosen.key
	if(!stand_player || stand.client != stand_player)
		qdel(stand)
		to_chat(administrator, span_warning("志愿者已离开，本次觉醒已取消。"))
		return
	if(istype(chosen, /mob/living/carbon/spirit) && !chosen.key)
		qdel(chosen)
	to_chat(host, span_boldnotice("你的替身「[stand_name]」觉醒了！点击技能栏的「显现／回归替身」即可召出或收回替身。你们可以通过「心灵交流」联系彼此。"))
	to_chat(stand, span_boldnotice("你成为了 [html_encode(host.real_name)] 的替身「[stand_name]」。你现在位于本体内，点击技能栏的「显现／回归替身」即可显现，也可以通过「心灵交流」联系本体。"))
	log_admin("[key_name(administrator)] 为 [key_name(host)] 觉醒了替身「[stand_name]」，由 [key_name(stand)] 扮演。")
	message_admins(span_adminnotice("[key_name_admin(administrator)] 为 [key_name_admin(host)] 觉醒了替身「[stand_name]」，由 [key_name_admin(stand)] 扮演。"))

/mob/proc/z121_stand_chat_partner()
	var/mob/living/carbon/human/host
	var/mob/living/simple_animal/z121_stand/stand
	if(ishuman(src))
		host = src
		stand = host.z121_stand
	else if(istype(src, /mob/living/simple_animal/z121_stand))
		stand = src
		host = stand.stand_host
	if(QDELETED(stand) || QDELETED(host) || host.stat == DEAD || host.z121_stand != stand || stand.stand_host != host)
		return null
	return src == host ? stand : host

/mob/proc/z121_stand_communicate()
	set name = "心灵交流"
	set category = "替身"
	set desc = "仅向与你相连的本体或替身传递心声。"

	if(usr != src || !client || z121_sling_blocks_ability(src))
		return
	var/client/sender = client
	var/mob/partner = z121_stand_chat_partner()
	var/client/recipient = partner?.client
	if(!recipient)
		to_chat(src, span_warning("对方当前无法接收你的心声。"))
		return
	var/message = stripped_input(src, "将什么传达给 [partner.name]？", "心灵交流")
	if(!message || !sender || client != sender || z121_sling_blocks_ability(src))
		return
	if(!recipient || QDELETED(partner) || partner.client != recipient || z121_stand_chat_partner() != partner)
		to_chat(src, span_warning("联系已中断，这段心声未能传达。"))
		return
	var/mob/living/speaker = src
	if(!speaker.can_speak_basic(message))
		return
	var/voice = span_notice("<b>【心灵交流】[html_encode(name)]</b>：[message]")
	to_chat(src, voice)
	to_chat(partner, voice)
	log_directed_talk(src, partner, message, LOG_SAY, "心灵交流")
