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
	var/turf/site = GLOB.hawk_band?.rally
	if(!GLOB.hawk_band)
		site = get_turf(mob)
		if(!hawk_rally_open(site))
			to_chat(src, span_warning("请移至可通行的集结点。"))
			return
		if(tgui_alert(mob, "在[get_building_area_display(site)]（[site.x], [site.y], [site.z]）召集鹰之团？", "集结点", list("召集", "取消")) != "召集")
			return
		if(!check_rights(R_ADMIN) || GLOB.hawk_band || !hawk_rally_open(site) || !SSticker.IsRoundInProgress())
			return
	var/problem = start_hawk_recruitment(site)
	if(problem)
		to_chat(src, span_warning(problem))
	else
		log_admin("[key_name(src)] 在 [AREACOORD(site)] 发起鹰之团征召。")

// 手动召集和原生事件都在开始报名之前占用同一个征召名额。
/proc/start_hawk_recruitment(turf/site)
	if(!SSticker.IsRoundInProgress())
		return "只能在回合进行中召集鹰之团。"
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band)
		if(!hawk_rally_open(site))
			return "鹰之团没有可通行的集结点。"
		band = new
		band.rally = site
		GLOB.hawk_band = band
	if(band.recruiting || band.leader_dead || length(band.filled) >= 5)
		return "鹰之团正在征召，或本局已无可招募的席位。"
	band.recruiting = TRUE
	INVOKE_ASYNC(band, TYPE_PROC_REF(/datum/hawk_band, muster))

/datum/hawk_band/proc/muster()
	if(!leader)
		recruit(list(/datum/antagonist/hawk/griffith))
	if(leader && !leader_dead && SSticker.IsRoundInProgress())
		var/list/open = subtypesof(/datum/antagonist/hawk) - /datum/antagonist/hawk/griffith - filled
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

/proc/hawk_volunteer_available(mob/candidate)
	if(QDELETED(candidate) || !candidate.client || candidate.client.mob != candidate || (candidate.ckey in GLOB.hawk_band?.accounts))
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
	for(var/datum/antagonist/hawk/seat as anything in seats)
		options[initial(seat.name)] = seat
		applicants[seat] = list()
	var/deadline = world.time + 30 SECONDS
	for(var/client/player as anything in GLOB.clients)
		if(hawk_volunteer_available(player.mob))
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
	if(is_banned_from(player.ckey, ROLE_SYNDICATE) || !hawk_volunteer_available(candidate) || candidate.client != player || world.time >= deadline)
		return
	var/choice = tgui_input_list(candidate, "愿意加入鹰之团，拥立格里菲斯吗？请选择想扮演的兵职，关闭可婉拒。", "鹰之团征召", options, timeout = deadline - world.time, strict_modern = TRUE)
	if(!choice || world.time >= deadline || !hawk_volunteer_available(candidate) || candidate.client != player)
		return
	var/list/pool = applicants[options[choice]]
	pool[candidate] = player
	to_chat(candidate, span_notice("你已报名扮演[choice]。"))

/datum/hawk_band/proc/embody(mob/candidate, datum/antagonist/hawk/seat)
	var/captain = seat == /datum/antagonist/hawk/griffith
	if((seat in filled) || (!captain && !leader) || !hawk_volunteer_available(candidate))
		return FALSE
	var/client/player = candidate.client
	if(is_banned_from(player.ckey, ROLE_SYNDICATE) || !hawk_volunteer_available(candidate) || candidate.client != player)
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
		if(!equip_hawk_egg(body))
			qdel(body)
			return FALSE
	else
		player.prefs.copy_to(body, roundstart_checks = FALSE, character_setup = TRUE, keep_name = TRUE)
		body.fully_replace_character_name(null, player.prefs.real_name)
	body.dna.update_dna_identity()
	if(!hawk_volunteer_available(candidate) || candidate.client != player || !SSticker.IsRoundInProgress() || leader_dead || (!captain && !leader) || !hawk_rally_open(site))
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
	var/datum/antagonist/hawk/role = new seat
	role.from_muster = TRUE
	if(!body.mind.add_antag_datum(role) || QDELETED(role))
		body.returntolobby()
		qdel(body)
		return FALSE
	return TRUE

/proc/equip_hawk_egg(mob/living/carbon/human/body)
	var/obj/item/old_ring = body.wear_ring
	if(old_ring)
		if((old_ring.item_flags & DROPDEL) || !body.temporarilyRemoveItemFromInventory(old_ring))
			return FALSE
	var/datum/hawk_band/band = GLOB.hawk_band
	var/obj/item/clothing/neck/roguetown/behelit/egg = new(body)
	if(band)
		egg.offerings = band.stage
		egg.icon_state = "egg_[band.stage]"
		egg.sites = band.inherited_sites
	if(!body.equip_to_slot_or_del(egg, SLOT_RING, TRUE))
		if(old_ring && !body.equip_to_slot_if_possible(old_ring, SLOT_RING, bypass_equip_delay_self = TRUE))
			body.put_in_hands(old_ring)
		return FALSE
	if(old_ring && !body.put_in_hands(old_ring))
		to_chat(body, span_notice("原本的戒指落在了脚边。"))
	return TRUE

// 自行远行与管理员送离共用此入口，在原有清理之前释放正式团员的席位。
/mob/living/carbon/human/far_travel_cleanup(datum/mind/departing_mind, departing_ckey)
	GLOB.hawk_band?.member_far_traveled(departing_mind, src)
	return ..(departing_mind, departing_ckey)

/datum/hawk_band/proc/member_far_traveled(datum/mind/member, mob/living/carbon/human/departing_body)
	if(!(member in members))
		return
	var/datum/antagonist/hawk/seat = members[member]
	var/mob/living/current = member.current
	if(!current || current.stat == DEAD || (current != departing_body && current.get_real_body() != departing_body))
		return
	member.remove_antag_datum(/datum/antagonist/hawk)
	if(!leader_dead)
		message_admins("鹰之团的[initial(seat.name)]已远行，可使用「召集鹰之团」补招。")

/datum/hawk_band/proc/release_seat(datum/mind/member)
	if(!(member in members))
		return
	if(member == leader)
		UnregisterSignal(leader, COMSIG_MIND_TRANSFERRED)
		if(leader.current)
			release_leader_body(leader.current)
		leader = null
		siege?.interrupt()
		inherited_sites = event_egg?.sites
		QDEL_NULL(event_egg)
	if(member.current && member.current.stat != DEAD)
		filled -= members[member]
	members -= member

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
	increase_votepwr = FALSE
	show_in_roundend = TRUE
	var/datum/outfit/hawk/kit_type
	var/datum/outfit/hawk/kit
	var/from_muster = FALSE
	var/previous_special_role

/datum/antagonist/hawk/griffith
	name = /datum/outfit/hawk/griffith::name
	kit_type = /datum/outfit/hawk/griffith
	rogue_enabled = TRUE
	var/list/offering_bonuses = list()
	var/egg_source

/datum/antagonist/hawk/vanguard
	name = /datum/outfit/hawk/vanguard::name
	kit_type = /datum/outfit/hawk/vanguard
	rogue_enabled = TRUE

/datum/antagonist/hawk/deputy
	name = /datum/outfit/hawk/deputy::name
	kit_type = /datum/outfit/hawk/deputy
	rogue_enabled = TRUE

/datum/antagonist/hawk/scout
	name = /datum/outfit/hawk/scout::name
	kit_type = /datum/outfit/hawk/scout
	rogue_enabled = TRUE

/datum/antagonist/hawk/guard
	name = /datum/outfit/hawk/guard::name
	kit_type = /datum/outfit/hawk/guard
	rogue_enabled = TRUE

/datum/antagonist/hawk/can_be_owned(datum/mind/new_owner)
	var/mob/living/carbon/human/body = new_owner?.current
	if(!kit_type || !SSticker.IsRoundInProgress() || !z121_role_eligible(body) || body.mind != new_owner)
		return FALSE
	if(!..() || new_owner.has_antag_datum(/datum/antagonist/hawk) || body.statindex["hawk_band_[STATKEY_STR]"])
		return FALSE
	var/datum/hawk_band/band = GLOB.hawk_band
	var/captain = istype(src, /datum/antagonist/hawk/griffith)
	if(captain && body == SSticker.rulermob && !band?.awakened)
		return FALSE
	if(!band)
		return captain && hawk_rally_open(get_turf(body))
	if(band.leader_dead || (band.recruiting && !from_muster) || (type in band.filled) || (body.ckey in band.accounts))
		return FALSE
	return captain || !!band.leader

/datum/antagonist/hawk/admin_add(datum/mind/new_owner, mob/admin)
	if(!can_be_owned(new_owner))
		to_chat(admin, span_warning("角色或席位已失效。请先指定团长，并在征召结束后选择空席。"))
		return
	var/mob/living/carbon/human/body = new_owner.current
	var/client/player = body.client
	if(is_banned_from(player.ckey, ROLE_SYNDICATE))
		to_chat(admin, span_warning("该玩家受到反派岗位封禁。"))
		return
	if(!player || body.client != player || new_owner.current != body || !check_rights(R_ADMIN))
		return
	if(!can_be_owned(new_owner))
		to_chat(admin, span_warning("角色或席位已变动，请刷新反派面板。"))
		return
	if(istype(src, /datum/antagonist/hawk/griffith))
		var/obj/item/ring = body.wear_ring
		var/ring_locked = ring && ((ring.item_flags & DROPDEL) || !body.canUnEquip(ring) || HAS_TRAIT(ring, TRAIT_NO_SELF_UNEQUIP))
		if(ring_locked || (SLOT_RING in body.dna.species.no_equip))
			to_chat(admin, span_warning("无法佩戴霸王之卵，请先检查角色的戒指槽。"))
			return
	var/datum/antagonist/hawk/granted = new_owner.add_antag_datum(src, admin_panel = TRUE)
	if(QDELETED(granted))
		to_chat(admin, span_warning("鹰之团身份授予失败。"))
		return
	message_admins("[key_name_admin(admin)] 将 [key_name_admin(new_owner)] 指定为鹰之团的[name]。")
	log_admin("[key_name(admin)] 将 [key_name(new_owner)] 指定为鹰之团的[name]。")

/datum/antagonist/hawk/on_gain()
	var/mob/living/carbon/human/body = owner.current
	var/captain = istype(src, /datum/antagonist/hawk/griffith)
	if(captain && !from_muster && !equip_hawk_egg(body))
		on_removal()
		return
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band)
		band = new
		band.rally = get_turf(body)
		GLOB.hawk_band = band
	band.members[owner] = type
	band.filled += type
	band.accounts |= body.ckey
	previous_special_role = owner.special_role
	owner.special_role = "鹰之团"
	objectives += new /datum/objective/hawk_throne
	kit = new kit_type
	if(captain)
		band.leader = owner
		band.event_egg = body.wear_ring
		band.event_egg.band = band
		band.inherited_sites = null
		kit.id = null
		band.RegisterSignal(owner, COMSIG_MIND_TRANSFERRED, TYPE_PROC_REF(/datum/hawk_band, leader_moved))
		band.watch_leader()
		if(!istype(body.patron, /datum/patron/inhumen/zizo))
			kit.previous_patron = body.patron
			body.set_patron(GLOB.patronlist[/datum/patron/inhumen/zizo])
		objectives += new /datum/objective/hawk_awakening
	kit.train_recruit(body)
	if(from_muster)
		body.equipOutfit(kit)
	else
		kit.deliver_to_player(body)
	if(captain)
		for(var/progress in 1 to band.stage)
			band.event_egg.grant_offering_reward(body, progress)
		for(var/datum/mind/member as anything in band.members)
			if(member != owner)
				to_chat(member.current, span_notice("[body.real_name] 已接任鹰之团团长。"))
	else if(band.leader?.current)
		to_chat(body, span_notice("你的团长是[band.leader.current.real_name]。"))
	to_chat(body, span_userdanger("你已加入鹰之团，担任[name]。"))
	owner.announce_objectives()
	log_game("[key_name(body)] 以[name]身份加入鹰之团。")
	return ..()

/datum/antagonist/hawk/on_removal()
	if(owner && (owner in GLOB.hawk_band?.members))
		GLOB.hawk_band.release_seat(owner)
		kit?.withdraw_training()
		if(owner.special_role == "鹰之团")
			owner.special_role = previous_special_role
	return ..()

/datum/antagonist/hawk/griffith/on_removal()
	for(var/datum/weakref/recipient as anything in offering_bonuses)
		var/mob/living/body = recipient.resolve()
		if(!body)
			continue
		for(var/stat in MOBSTATS)
			z121_stat_delta(body, stat, -offering_bonuses[recipient])
		REMOVE_TRAIT(body, TRAIT_BREADY, egg_source)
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
