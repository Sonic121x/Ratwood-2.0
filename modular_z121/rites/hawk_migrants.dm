// 由反派事件或管理员发起，使用移民面板的事件栏和倒计时，不参与常规抽选和凯旋点购买。
/datum/migrant_wave/hawk
	name = "鹰之团（反派）"
	track = MIGRANT_TRACK_EVENT
	can_roll = FALSE

/datum/migrant_role/hawk
	abstract_type = /datum/migrant_role/hawk
	advjob_examine = FALSE

/datum/migrant_role/hawk/New()
	. = ..()
	greet_text = "拥立格里菲斯为领主。[greet_text] 只抽选你报名的兵职。"

/datum/migrant_role/hawk/griffith
	name = /datum/outfit/hawk/griffith::name
	antag_datum = /datum/antagonist/hawk/griffith
	greet_text = /datum/outfit/hawk/griffith::specialty

/datum/migrant_role/hawk/vanguard
	name = /datum/outfit/hawk/vanguard::name
	antag_datum = /datum/antagonist/hawk/vanguard
	greet_text = /datum/outfit/hawk/vanguard::specialty

/datum/migrant_role/hawk/deputy
	name = /datum/outfit/hawk/deputy::name
	antag_datum = /datum/antagonist/hawk/deputy
	greet_text = /datum/outfit/hawk/deputy::specialty

/datum/migrant_role/hawk/scout
	name = /datum/outfit/hawk/scout::name
	antag_datum = /datum/antagonist/hawk/scout
	greet_text = /datum/outfit/hawk/scout::specialty

/datum/migrant_role/hawk/guard
	name = /datum/outfit/hawk/guard::name
	antag_datum = /datum/antagonist/hawk/guard
	greet_text = /datum/outfit/hawk/guard::specialty

/proc/hawk_migrant_role_for(datum/antagonist/hawk/seat)
	for(var/datum/migrant_role/hawk/role as anything in subtypesof(/datum/migrant_role/hawk))
		if(initial(role.antag_datum) == seat)
			return role

// 面板每两秒刷新，只读取封禁缓存。实际入场由 embody 再检查封禁与玩家身份。
/proc/hawk_migrant_eligible(client/player)
	if(!player?.prefs?.migrant || !hawk_volunteer_available(player.mob))
		return FALSE
	var/rank = /datum/job/roguetown/migrant::title
	return !(ROLE_SYNDICATE in player.ban_cache) && !(rank in player.ban_cache) && z121_job_whitelist_allows(player.ckey, rank)

/datum/hawk_band/proc/begin_migrant_wave()
	if(SSmigrants.track_forming[MIGRANT_TRACK_EVENT])
		return "另一批事件移民正在集结，请等待本批抵达。"
	// 移民子系统复用同一份波次数据，补招只展示本次开放的核心席位。
	var/datum/migrant_wave/hawk/wave = MIGRANT_WAVE(/datum/migrant_wave/hawk)
	wave.required_roles = list()
	wave.optional_roles = list()
	wave.min_optional_fills = leader ? 1 : 0
	for(var/seat in open_seats())
		var/role_type = hawk_migrant_role_for(seat)
		if(!role_type)
			return "鹰之团的兵职缺少对应移民身份。"
		if(seat == /datum/antagonist/hawk/griffith)
			wave.required_roles[role_type] = 1
		else
			wave.optional_roles[role_type] = 1
	if(!wave.get_roles_amount() || (!leader && !length(wave.required_roles)))
		return "鹰之团已无可招募的席位。"
	SSmigrants.begin_forming(MIGRANT_TRACK_EVENT, wave.type)
	var/notice = "<b>鹰之团正在征召反派。</b>你将协助格里菲斯夺取领主之位。仅抽选所选兵职，报名将在 [SSmigrants.wave_wait_time / (1 SECONDS)] 秒后截止。<br><a href='?src=[REF(SSmigrants)];open_panel=1'>打开移民面板，查看兵职并报名。</a>"
	for(var/mob/dead/new_player/lobby as anything in GLOB.new_player_list)
		if(hawk_migrant_eligible(lobby.client))
			to_chat(lobby, span_alertsyndie(notice))

/datum/controller/subsystem/migrants/can_be_role(client/player, role_type)
	if(!ispath(role_type, /datum/migrant_role/hawk))
		return ..()
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band?.recruiting || band.leader_dead || !SSticker.IsRoundInProgress() || !hawk_migrant_eligible(player))
		return FALSE
	var/datum/migrant_wave/hawk/wave = MIGRANT_WAVE(/datum/migrant_wave/hawk)
	if(!wave.required_roles[role_type] && !wave.optional_roles[role_type])
		return FALSE
	var/datum/migrant_role/hawk/role = MIGRANT_ROLE(role_type)
	return !(role.antag_datum in band.filled) && ..()

/datum/migrant_pref/queue_for(wave_type, role_type)
	if(wave_type == /datum/migrant_wave/hawk)
		// 移民结算会先关闭对应轨道再复查 can_be_role，只有新报名需要检查轨道和期限。
		if(SSmigrants.track_forming[MIGRANT_TRACK_EVENT] != wave_type || world.time >= SSmigrants.track_arrival[MIGRANT_TRACK_EVENT])
			to_chat(prefs.parent, span_warning("本次鹰之团征召已经截止。"))
			return
		if(!ispath(role_type, /datum/migrant_role/hawk) || !SSmigrants.can_be_role(prefs.parent, role_type))
			to_chat(prefs.parent, span_warning("该兵职已停止征召，或你不符合鹰之团的报名条件。"))
			return
	else if(ispath(role_type, /datum/migrant_role/hawk))
		return
	return ..()

// 原生移民会调剂其他志愿来填补必需角色。鹰之团按兵职抽签，绝不把其他人改派为格里菲斯。
/datum/hawk_band/proc/arrive_migrants(datum/migrant_wave/hawk/wave)
	var/list/applicants = shuffle(SSmigrants.get_wave_candidates(wave.type))
	var/arrived = 0
	// get_all_role_types 先列必需角色，团长未到任时不生成随行者。
	for(var/role_type in wave.get_all_role_types())
		if(leader_dead || !SSticker.IsRoundInProgress() || (!leader && !wave.required_roles[role_type]))
			break
		var/datum/migrant_role/hawk/role = MIGRANT_ROLE(role_type)
		for(var/client/player as anything in applicants)
			if(!hawk_migrant_eligible(player))
				continue
			var/datum/migrant_pref/pref = player.prefs.migrant
			if(pref.queued_wave != wave.type || pref.queued_role != role_type)
				continue
			if(embody(player.mob, role.antag_datum))
				arrived++
				break
	return arrived

/datum/controller/subsystem/migrants/try_spawn_wave(datum/migrant_wave/wave, forced = FALSE)
	if(!istype(wave, /datum/migrant_wave/hawk))
		return ..()
	var/datum/hawk_band/band = GLOB.hawk_band
	if(!band?.recruiting)
		return FALSE
	var/arrived = band.arrive_migrants(wave)
	if(arrived)
		spawned_waves[wave.type] = (spawned_waves[wave.type] || 0) + 1
		message_admins("移民：鹰之团已在 [ADMIN_VERBOSEJMP(band.rally)] 迎来 [arrived] 人。")
	// 成功入场者已由 embody 清队。断线时偏好仍驻留，必须同时清掉离线报名，避免阻止重连者迟入。
	for(var/account in GLOB.preferences_datums)
		var/datum/preferences/preferences = GLOB.preferences_datums[account]
		var/datum/migrant_pref/pref = preferences?.migrant
		if(pref?.queued_wave != wave.type)
			continue
		pref.clear_queue(silent = TRUE)
		if(isnewplayer(preferences.parent?.mob))
			to_chat(preferences.parent, span_warning(arrived ? "未抽中本次鹰之团兵职，你已退出队列。" : "鹰之团本次未能集结，你已退出队列。"))
	band.finish_muster()
	return arrived > 0
