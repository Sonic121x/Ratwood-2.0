/datum/round_event_control/antagonist/hawk_band
	name = "鹰之团"
	typepath = /datum/round_event/antagonist/hawk_band
	weight = 4
	earliest_start = 25 MINUTES
	max_occurrences = 1
	tags = list(TAG_COMBAT, TAG_VILLIAN)

/datum/round_event_control/antagonist/hawk_band/Topic(href, href_list)
	if(!check_rights(R_FUN))
		return
	return ..()

/datum/round_event_control/antagonist/hawk_band/proc/recruitment_blocker()
	if(!SSticker.IsRoundInProgress())
		return "回合尚未进行"
	if(GLOB.hawk_band)
		return "本局已有鹰之团"
	if(SSmigrants.track_forming[MIGRANT_TRACK_EVENT])
		return "另一批事件移民正在集结"
	if(!length(GLOB.jobspawn_overrides["Pilgrim"]))
		return "本地图没有移民集结点"
	for(var/mob/dead/new_player/lobby as anything in GLOB.new_player_list)
		if(hawk_migrant_eligible(lobby.client))
			return null
	return "暂无可征召的大厅玩家"

/datum/round_event_control/antagonist/hawk_band/canSpawnEvent(players_amt, gamemode, fake_check)
	return ..() && !recruitment_blocker() && SSgamemode.can_inject_antags()

/datum/round_event_control/antagonist/hawk_band/return_failure_string(players_amt)
	. = ..()
	var/reason = recruitment_blocker()
	if(reason)
		. = . ? "[.]、[reason]" : reason

// 直接触发和强制排期都可能绕过自然抽选，实际开招时仍校验本局队伍。
/datum/round_event/antagonist/hawk_band/start()
	var/turf/site = GLOB.hawk_band?.rally
	if(!GLOB.hawk_band)
		for(var/obj/effect/landmark/start/arrival in shuffle(GLOB.jobspawn_overrides["Pilgrim"]))
			for(var/turf/tile in SSmigrants.get_safe_turfs_around_location(arrival))
				if(hawk_rally_open(tile))
					site = tile
					break
			if(site)
				break
	var/problem = start_hawk_recruitment(site)
	if(problem)
		message_admins("鹰之团事件未能开启征召。[problem]")
		return
	message_admins("鹰之团已在 [AREACOORD(site)] 开始征召。大厅玩家可通过移民面板报名。")
