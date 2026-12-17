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
	if(band.recruiting || !length(band.open_seats()))
		return "鹰之团正在征召，或本局已无可招募的席位。"
	band.recruiting = TRUE
	var/problem = band.begin_migrant_wave()
	if(problem)
		band.recruiting = FALSE
		if(!length(band.accounts))
			GLOB.hawk_band = null
			qdel(band)
	return problem

/datum/hawk_band/proc/open_seats()
	if(leader_dead)
		return list()
	return list(/datum/antagonist/hawk/griffith, /datum/antagonist/hawk/vanguard, /datum/antagonist/hawk/deputy, /datum/antagonist/hawk/scout, /datum/antagonist/hawk/guard) - filled

/datum/hawk_band/proc/finish_muster()
	recruiting = FALSE
	if(!length(accounts))
		GLOB.hawk_band = null
		message_admins("无人接任格里菲斯，可重新选择集结点。")
		qdel(src)
	else if(leader_dead)
		message_admins("格里菲斯已经战死，鹰之团停止征召。")
	else if(!leader)
		message_admins("格里菲斯席位仍空缺，可在原集结点继续补招。")
	else
		message_admins("鹰之团已有 [length(filled)]/5 个核心席位获分配。")

/proc/hawk_rally_open(turf/tile)
	return isfloorturf(tile) && !islava(tile) && !tile.is_blocked_turf(exclude_mobs = TRUE)

/proc/hawk_volunteer_available(mob/dead/new_player/candidate)
	return isnewplayer(candidate) && !QDELETED(candidate) && !candidate.spawning && candidate.mind && candidate.client?.mob == candidate && !(candidate.ckey in GLOB.hawk_band?.accounts)

// 团长固定外貌，不能用大厅所选种族的偏好覆盖。心智和客户端仍走大厅的晚加入流程。
/mob/dead/new_player/proc/create_hawk_leader(turf/site)
	var/mob/living/carbon/human/body = new(site)
	body.gender = MALE
	body.pronouns = HE_HIM
	body.set_species(/datum/species/human/northern)
	if(!body.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR))
		body.add_bodypart_feature(new /datum/bodypart_feature/hair/head())
	body.set_hair_style(/datum/sprite_accessory/hair/head/long)
	body.set_facial_hair_style(/datum/sprite_accessory/hair/facial/shaved)
	body.set_hair_color("#E4E4F0")
	body.fully_replace_character_name(null, "格里菲斯")
	body.dna.update_dna_identity()
	if(!equip_hawk_egg(body))
		qdel(body)
		return
	spawning = TRUE
	close_spawn_windows()
	mind.late_joiner = TRUE
	mind.active = FALSE
	mind.transfer_to(body)
	body.mind.name = body.real_name
	new_character = body
	body.after_creation()
	transfer_character()
	GLOB.chosen_names |= body.real_name
	return body

/datum/hawk_band/proc/embody(mob/dead/new_player/candidate, datum/antagonist/hawk/seat)
	if(!hawk_volunteer_available(candidate))
		return FALSE
	var/client/player = candidate.client
	var/rank = /datum/job/roguetown/migrant::title
	var/role_type = hawk_migrant_role_for(seat)
	var/captain = seat == /datum/antagonist/hawk/griffith
	if(!role_type || is_banned_from(player.ckey, list(ROLE_SYNDICATE, rank)))
		return FALSE
	if(!hawk_volunteer_available(candidate) || candidate.client != player || !SSmigrants.can_be_role(player, role_type))
		return FALSE
	var/datum/migrant_pref/queue = player.prefs.migrant
	if(queue.queued_wave != /datum/migrant_wave/hawk || queue.queued_role != role_type)
		return FALSE
	if(!recruiting || !SSticker.IsRoundInProgress() || !(seat in open_seats()) || (!captain && !leader))
		return FALSE
	var/turf/site = rally
	if(!hawk_rally_open(site) || (locate(/mob/living) in site))
		var/list/nearby = SSmigrants.get_safe_turfs_around_location(rally)
		if(length(nearby))
			site = pick(nearby)
	if(!hawk_rally_open(site) || !SSjob.AssignRole(candidate, rank, TRUE))
		return FALSE
	queue.post_spawn()
	var/mob/living/carbon/human/body = captain ? candidate.create_hawk_leader(site) : candidate.create_character(TRUE)
	if(!QDELETED(body) && player && body.client == player && body.mind)
		body.islatejoin = TRUE
		body.forceMove(site)
		SSjob.EquipRank(body, rank, TRUE)
		body.migrant_type = role_type
		var/datum/antagonist/hawk/role = new seat
		role.from_muster = TRUE
		if(body.mind.add_antag_datum(role) && !QDELETED(role))
			SSmigrants.record_migrant_arrival(body, rank)
			body.remember_teleport_stone_spawn()
			return TRUE
	var/datum/job/job = SSjob.GetJob(rank)
	job.current_positions = max(0, job.current_positions - 1)
	if(!QDELETED(candidate))
		if(candidate.mind)
			candidate.mind.assigned_role = null
		candidate.spawning = FALSE
	if(!QDELETED(body))
		if(body.client)
			body.returntolobby()
		qdel(body)
	return FALSE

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
	if(!leader_dead && seat != /datum/antagonist/hawk/recruit)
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
	if(leader_dead)
		return
	leader_dead = TRUE
	var/datum/antagonist/hawk/griffith/captain = leader?.has_antag_datum(/datum/antagonist/hawk/griffith)
	captain?.revoke_legacy()
	leader?.RemoveSpell(/obj/effect/proc_holder/spell/self/hawk_recruit)
	omen.stressadd = 0
	siege?.interrupt()

/datum/antagonist/hawk
	name = "鹰之团随从"
	roundend_category = "鹰之团"
	antagpanel_category = "鹰之团"
	show_in_antagpanel = FALSE
	replace_banned = FALSE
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
	if(!band || band.leader_dead || (ROLE_SYNDICATE in body.client.ban_cache))
		return FALSE
	if(istype(src, /datum/antagonist/hawk/recruit))
		var/datum/antagonist/hawk/recruit/volunteer = src
		return volunteer.invited_by == band.leader && band.can_recruit(band.leader?.current, body)
	if(!from_muster || !band.recruiting || !(type in band.open_seats()) || (body.ckey in band.accounts))
		return FALSE
	if(istype(src, /datum/antagonist/hawk/griffith))
		return !band.leader && istype(body.wear_ring, /obj/item/clothing/neck/roguetown/behelit)
	return !!band.leader

/datum/antagonist/hawk/admin_add(datum/mind/new_owner, mob/admin)
	to_chat(admin, span_warning("核心兵职请使用「召集鹰之团」开启大厅移民报名，普通团员由格里菲斯当面招募。"))

/datum/antagonist/hawk/on_gain()
	var/mob/living/carbon/human/body = owner.current
	var/datum/hawk_band/band = GLOB.hawk_band
	band.members[owner] = type
	if(from_muster)
		band.filled |= type
		band.accounts |= body.ckey
	previous_special_role = owner.special_role
	owner.special_role = "鹰之团"
	objectives += new /datum/objective/hawk_throne
	kit = new kit_type
	if(from_muster)
		body.equipOutfit(kit)
		if(!istype(src, /datum/antagonist/hawk/griffith))
			// 先结算移民的美德、特质及种族加成，再按实际属性和技能补足训练。
			try_apply_character_post_equipment(body, body.client)
	kit.train_recruit(body)
	to_chat(body, span_userdanger("你已加入鹰之团，担任[name]。"))
	if(istype(src, /datum/antagonist/hawk/griffith))
		var/datum/antagonist/hawk/griffith/captain = src
		captain.take_command(band, body)
	else
		to_chat(body, span_notice("你的团长是[band.leader?.current?.real_name || "格里菲斯"]。"))
	kit.announce_training(body)
	owner.announce_objectives()
	log_game("[key_name(body)] 以[name]身份加入鹰之团。")
	return ..()

/datum/antagonist/hawk/griffith/proc/take_command(datum/hawk_band/band, mob/living/carbon/human/body)
	band.leader = owner
	band.event_egg = body.wear_ring
	band.event_egg.band = band
	band.inherited_sites = null
	band.RegisterSignal(owner, COMSIG_MIND_TRANSFERRED, TYPE_PROC_REF(/datum/hawk_band, leader_moved))
	band.watch_leader()
	if(!istype(body.patron, /datum/patron/inhumen/zizo))
		kit.previous_patron = body.patron
		body.set_patron(GLOB.patronlist[/datum/patron/inhumen/zizo])
	objectives += new /datum/objective/hawk_awakening
	for(var/progress in 1 to band.stage)
		band.event_egg.grant_offering_reward(body, progress)
	for(var/datum/mind/member as anything in band.members)
		if(member != owner)
			to_chat(member.current, span_notice("[body.real_name] 已接任鹰之团团长。"))
	grant_legacy(body)
	owner.AddSpell(new /obj/effect/proc_holder/spell/self/hawk_recruit)
	var/chest = band.war_chest_taken ? "本局的 2000m 军费已取出。" : "右键雕像、树木或时钟可取出 2000m 军费挎包，全团每局一次。"
	var/pay = band.last_pay_day >= GLOB.dayspassed ? "今日 300m 军饷已领取。" : "空手点击赫尔墨斯可领取今日 300m 军饷。"
	to_chat(body, span_notice("你是鹰之团团长。[chest][pay]军饷在黎明刷新，逾期不补。"))
	if(mount_chooser)
		to_chat(body, span_notice("在户外使用「选择坐骑」召唤并命名坐骑，之后可将它遣走或呼回。"))
	else if(length(mount_commands))
		to_chat(body, span_notice("你接手了团长的坐骑。在户外使用「坐骑：遣走」或「坐骑：呼哨」指挥它。"))
	to_chat(body, span_notice("使用「招募鹰之团团员」邀请身旁的普通角色，最多同时拥有五名普通团员。"))
	to_chat(body, span_notice("查看霸王之卵确认地点，在九格空地绘制法阵，将活祭品置于阵心后点击法阵。献祭进度 [band.stage]/4，完成四次后累计全属性提升 8 点。"))

/datum/antagonist/hawk/on_removal()
	if(owner && (owner in GLOB.hawk_band?.members))
		GLOB.hawk_band.release_seat(owner)
		var/mob/living/carbon/human/body = kit?.trainee?.resolve()
		if(from_muster && body && ispath(body.migrant_type, /datum/migrant_role/hawk))
			body.migrant_type = null
		kit?.withdraw_training()
		if(owner.special_role == "鹰之团")
			owner.special_role = previous_special_role
	return ..()

/datum/antagonist/hawk/griffith/on_removal()
	revoke_legacy()
	owner?.RemoveSpell(/obj/effect/proc_holder/spell/self/hawk_recruit)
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
