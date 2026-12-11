GLOBAL_DATUM(hawk_band, /datum/hawk_band)

/datum/hawk_band
	var/turf/rally
	var/datum/mind/leader
	var/leader_dead = FALSE
	var/awakened = FALSE
	var/list/members = list()
	var/list/filled = list()
	var/list/accounts = list()
	var/recruiting = FALSE
	var/stage = 0
	var/obj/item/clothing/neck/roguetown/behelit/event_egg
	var/list/inherited_sites
	var/datum/hawk_siege/siege
	var/datum/stressevent/hawk_omen/omen = new

/client/proc/z121_summon_hawks()
	set category = "MOD"
	set name = "召集鹰之团"
	if(!check_rights(R_ADMIN) || !SSticker.IsRoundInProgress())
		return
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band)
		var/turf/site = get_turf(mob)
		if(!hawk_rally_open(site))
			to_chat(src, span_warning("请移至可通行的集结点。"))
			return
		if(tgui_alert(mob, "在[get_building_area_display(site)]（[site.x], [site.y], [site.z]）召集鹰之团？", "集结点", list("召集", "取消")) != "召集")
			return
		if(!check_rights(R_ADMIN) || GLOB.hawk_band || !hawk_rally_open(site) || !SSticker.IsRoundInProgress())
			return
		band = new
		band.rally = site
		GLOB.hawk_band = band
	if(band.recruiting || band.leader_dead || length(band.filled) >= 5)
		to_chat(src, span_warning("征召正在进行，或本局已无可招募的席位。"))
		return
	band.recruiting = TRUE
	log_admin("[key_name(src)] 在 [AREACOORD(band.rally)] 发起鹰之团征召。")
	INVOKE_ASYNC(band, TYPE_PROC_REF(/datum/hawk_band, muster))

/datum/hawk_band/proc/muster()
	if(!leader)
		recruit(list(/datum/outfit/hawk/griffith))
	if(leader && !leader_dead && SSticker.IsRoundInProgress())
		var/list/open = list(/datum/outfit/hawk/vanguard, /datum/outfit/hawk/deputy, /datum/outfit/hawk/scout, /datum/outfit/hawk/guard) - filled
		if(length(open))
			recruit(open)
	recruiting = FALSE
	if(!length(accounts))
		GLOB.hawk_band = null
		message_admins("无人接任格里菲斯，可重新选择集结点。")
		qdel(src)
	else if(!leader)
		message_admins("格里菲斯席位仍空缺，可在原集结点继续补招。")
	else
		message_admins("鹰之团已到任 [length(filled)]/5 人。")

/proc/hawk_rally_open(turf/tile)
	return isfloorturf(tile) && !tile.is_blocked_turf(exclude_mobs = TRUE)

/datum/hawk_band/proc/available(mob/candidate)
	if(QDELETED(candidate) || !candidate.client || candidate.client.mob != candidate || (candidate.ckey in accounts))
		return FALSE
	if(isnewplayer(candidate))
		var/mob/dead/new_player/lobby = candidate
		return !lobby.spawning
	if(isobserver(candidate))
		var/mob/dead/observer/ghost = candidate
		return !(ghost.can_reenter_corpse && ghost.mind?.current && ghost.mind.current.stat != DEAD)
	return istype(candidate, /mob/living/carbon/spirit)

/datum/hawk_band/proc/recruit(list/seats)
	var/list/options = list()
	var/list/applicants = list()
	for(var/datum/outfit/hawk/seat as anything in seats)
		options[initial(seat.name)] = seat
		applicants[seat] = list()
	var/deadline = world.time + 30 SECONDS
	for(var/client/player as anything in GLOB.clients)
		if(available(player.mob))
			INVOKE_ASYNC(src, PROC_REF(invite), player, player.mob, options, applicants, deadline)
	sleep(30 SECONDS)
	for(var/seat in seats)
		var/list/pool = applicants[seat]
		while(length(pool) && !leader_dead && SSticker.IsRoundInProgress())
			var/mob/chosen = pick(pool)
			var/client/volunteer = pool[chosen]
			pool -= chosen
			if(volunteer && chosen?.client == volunteer && embody(chosen, seat))
				break

/datum/hawk_band/proc/invite(client/player, mob/candidate, list/options, list/applicants, deadline)
	if(is_banned_from(player.ckey, ROLE_SYNDICATE) || !available(candidate) || candidate.client != player || world.time >= deadline)
		return
	var/choice = tgui_input_list(candidate, "愿意加入鹰之团，拥立格里菲斯吗？请选择想扮演的兵职，关闭可婉拒。", "鹰之团征召", options, timeout = deadline - world.time, strict_modern = TRUE)
	if(!choice || world.time >= deadline || !available(candidate) || candidate.client != player)
		return
	var/list/pool = applicants[options[choice]]
	pool[candidate] = player
	to_chat(candidate, span_notice("你已报名扮演[choice]。"))

/datum/hawk_band/proc/embody(mob/candidate, datum/outfit/hawk/seat)
	var/captain = seat == /datum/outfit/hawk/griffith
	if((seat in filled) || (!captain && !leader) || !available(candidate))
		return FALSE
	var/client/player = candidate.client
	if(is_banned_from(player.ckey, ROLE_SYNDICATE) || !available(candidate) || candidate.client != player)
		return FALSE
	var/turf/site = rally
	if(!hawk_rally_open(site))
		for(var/turf/tile in orange(1, rally))
			if(hawk_rally_open(tile))
				site = tile
				break
	if(!hawk_rally_open(site))
		return FALSE
	var/mob/living/carbon/human/body = new()
	var/datum/outfit/hawk/kit = new seat
	var/obj/item/clothing/neck/roguetown/behelit/egg
	if(captain)
		body.gender = MALE
		body.pronouns = HE_HIM
		body.set_species(/datum/species/human/northern)
		if(!body.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR))
			body.add_bodypart_feature(new /datum/bodypart_feature/hair/head())
		body.set_hair_style(/datum/sprite_accessory/hair/head/long)
		body.set_facial_hair_style(/datum/sprite_accessory/hair/facial/shaved)
		body.set_hair_color("#E4E4F0")
		body.fully_replace_character_name(null, "格里菲斯")
		// 先保证事件卵已戴好，再接管志愿者。其余配装在角色属性初始化后发放。
		egg = new kit.id(body)
		egg.offerings = stage
		egg.icon_state = "egg_[stage]"
		egg.sites = inherited_sites
		if(!body.equip_to_slot_or_del(egg, SLOT_RING, TRUE))
			qdel(body)
			return FALSE
		egg.band = src
		kit.id = null
	else
		player.prefs.copy_to(body, roundstart_checks = FALSE, character_setup = TRUE, keep_name = TRUE)
		body.fully_replace_character_name(null, player.prefs.real_name)
	body.dna.update_dna_identity()
	if(!available(candidate) || candidate.client != player || !SSticker.IsRoundInProgress() || leader_dead || (!captain && !leader) || !hawk_rally_open(site))
		qdel(body)
		return FALSE
	body.forceMove(site)
	var/mob/dead/new_player/lobby = isnewplayer(candidate) ? candidate : null
	if(lobby)
		lobby.spawning = TRUE
		lobby.close_spawn_windows()
	body.key = candidate.key
	if(body.client != player || !body.mind)
		if(lobby)
			lobby.spawning = FALSE
		qdel(body)
		return FALSE
	if(!QDELETED(candidate) && !candidate.key)
		qdel(candidate)
	body.stop_sound_channel(CHANNEL_LOBBYMUSIC)
	var/area/arrival = get_area(body)
	arrival?.on_joining_game(body)
	body.update_fov_angles()
	body.after_creation()
	body.job = initial(seat.name)
	body.mind.assigned_role = body.job
	body.mind.special_role = "鹰之团"
	members[body.mind] = seat
	filled += seat
	accounts |= body.ckey
	if(captain)
		leader = body.mind
		event_egg = egg
		inherited_sites = null
		// 齐佐只作为团长的初始信仰，之后的改宗沿用正常规则。
		body.set_patron(GLOB.patronlist[/datum/patron/inhumen/zizo])
		RegisterSignal(leader, COMSIG_MIND_TRANSFERRED, PROC_REF(leader_moved))
		watch_leader()
	// 只有正式到任才发放兵职能力，换装、预览和重连均不经过这里。
	kit.train_recruit(body)
	body.equipOutfit(kit)
	if(captain)
		for(var/progress in 1 to stage)
			egg.grant_offering_reward(body, progress)
		body.mind.add_antag_datum(/datum/antagonist/hawk/griffith)
	else
		body.mind.add_antag_datum(/datum/antagonist/hawk)
	body.mind.announce_objectives()
	log_game("[key_name(body)] 以[body.job]身份加入鹰之团。")
	return TRUE

// 自行远行与管理员送离共用此入口，在原有清理之前释放正式团员的席位。
/mob/living/carbon/human/far_travel_cleanup(datum/mind/departing_mind, departing_ckey)
	GLOB.hawk_band?.member_far_traveled(departing_mind, src)
	return ..(departing_mind, departing_ckey)

/datum/hawk_band/proc/member_far_traveled(datum/mind/member, mob/living/carbon/human/departing_body)
	if(!(member in members))
		return
	var/datum/outfit/hawk/seat = members[member]
	var/mob/living/current = member.current
	if(!current || current.stat == DEAD || (current != departing_body && current.get_real_body() != departing_body))
		return
	if(member == leader)
		if(leader_dead)
			return
		UnregisterSignal(leader, COMSIG_MIND_TRANSFERRED)
		release_leader_body(current)
		leader = null
		siege?.interrupt()
		inherited_sites = event_egg?.sites
		QDEL_NULL(event_egg)
	filled -= seat
	members -= member
	member.remove_antag_datum(/datum/antagonist/hawk)
	if(!leader_dead)
		message_admins("鹰之团的[initial(seat.name)]已远行，可使用「召集鹰之团」补招。")

/datum/hawk_band/proc/watch_leader()
	if(isliving(leader.current) && leader.current.mind == leader)
		RegisterSignal(leader.current, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(leader_fell))
		RegisterSignal(leader.current, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO), PROC_REF(check_leader_body))

/datum/hawk_band/proc/check_leader_body(mob/living/body)
	SIGNAL_HANDLER
	if(body.mind != leader || leader.current != body)
		// 其他心智直接接管了旧身体时，团长的心智不会收到转出信号。
		release_leader_body(body)

/datum/hawk_band/proc/release_leader_body(mob/living/body)
	UnregisterSignal(body, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO))

/datum/hawk_band/proc/leader_moved(datum/mind/source, mob/living/old_body)
	SIGNAL_HANDLER
	if(isliving(old_body))
		release_leader_body(old_body)
	watch_leader()
	if(!leader.current || leader.current.stat == DEAD)
		leader_fell()

/datum/hawk_band/proc/leader_fell()
	SIGNAL_HANDLER
	leader_dead = TRUE
	omen.stressadd = 0
	siege?.interrupt()

/datum/antagonist/hawk
	name = "鹰之团随从"
	roundend_category = "鹰之团"
	antagpanel_category = "鹰之团"
	rogue_enabled = TRUE
	increase_votepwr = FALSE
	show_in_roundend = TRUE
	var/needs_awakening = FALSE

/datum/antagonist/hawk/griffith
	name = "鹰之团团长"
	needs_awakening = TRUE

/datum/antagonist/hawk/on_gain()
	objectives += new /datum/objective/hawk_throne
	if(needs_awakening)
		objectives += new /datum/objective/hawk_awakening
	return ..()

/datum/objective/hawk_throne
	name = "白鹰加冕"
	explanation_text = "拥立格里菲斯，确保回合结束时他仍是正式的在位统治者。"

/datum/objective/hawk_throne/check_completion()
	var/mob/living/ruler = SSticker.rulermob
	return ruler && ruler.stat != DEAD && ruler.mind && ruler.mind == GLOB.hawk_band?.leader

/datum/objective/hawk_awakening
	name = "霸王之卵"
	explanation_text = "秘密完成三次贵族献祭，再到城堡献祭在位领主，觉醒指间的霸王之卵。"

/datum/objective/hawk_awakening/check_completion()
	return GLOB.hawk_band?.awakened
