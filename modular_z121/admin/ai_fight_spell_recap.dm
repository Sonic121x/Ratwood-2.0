// 计数按独立波次/弹体归属。走出已见覆盖区不表示这一次攻击没有命中。
/datum/z121_ai_fight
	var/list/spell_log = list()
	var/list/spell_observed = list()
	var/list/spell_endangered = list()
	var/list/spell_moves = list()
	var/list/spell_exits = list()
	var/list/spell_contacts = list()
	var/list/spell_problems = list()
	var/spell_exposure_at
	var/spell_exposure_time = 0
	var/spell_entries = 0
	var/spell_overlaps = 0
	var/spell_blocked_exits = 0
	var/spell_wave_count = 0
	var/spell_early_returns = 0
	var/spell_too_late = 0
	var/list/spell_actions = list()

// 只接收标准法术名、动作与可公开的结果。无伤害回执的选择单独记录。
/datum/z121_ai_fight/proc/spell_event(label, action, detail)
	if(QDELETED(src))
		return
	spell_tally[action]++
	if(length(spell_actions) >= 12)
		spell_actions.Cut(1, 2)
	spell_actions += "[wave_recap_time(world.time)] [label]·[action]　[detail]"
	dummy_record?.event(action, "[label] [detail]")

/datum/z121_ai_fight/proc/log_spell_sighting(datum/z121_spell_sighting/event)
	// 弓弩、枪械和法术共用预警图。保留法术记录原来的口径，普通来弹单列在远程复盘。
	var/datum/z121_fight_wave/spell_flight/flight = event.wave
	if(istype(flight))
		var/obj/projectile/bolt = flight.flight_ref?.resolve()
		event.weapon_flight = istype(bolt, /obj/projectile/bullet) || istype(bolt, /obj/projectile/z121_alpha)
		if(event.weapon_flight)
			return
	spell_observed[event.kind]++
	spell_by_name[event.wave.label]++
	event.last_wave = event.wave.z121_settled_hits
	if(event.kind == "连续" && !length(event.wave.z121_spell_hits))
		spell_wave_count++
	if(length(spell_log) >= 12)
		spell_log.Cut(1, 2)
	spell_log += event

/datum/z121_ai_fight/proc/notice_spell_threat(datum/z121_spell_sighting/event, impact)
	if(!event.was_threat)
		event.was_threat = TRUE
		if(event.weapon_flight)
			ranged_event("轨迹威胁", event.wave.label)
		else
			spell_endangered[event.kind]++
			danger_by_name[event.wave.label]++
			dummy_record?.event("法术威胁", "[event.kind]·[event.wave.label]")
		if(impact >= 0 && impact <= world.time)
			spell_obstacle_for(event, "出现过晚")
	else if(event.kind == "连续" && !event.in_area && event.exited && !event.return_counted)
		spell_early_returns++
		event.return_counted = TRUE
	event.in_area = TRUE
	if(!event.late && impact > 0 && impact <= max(world.time, movement_ready_at()) && !event.field())
		event.late = TRUE
		if(event.kind != "飞行")
			spell_too_late++

/datum/z121_ai_fight/proc/close_spell_exposure()
	if(!isnull(spell_exposure_at))
		spell_exposure_time += world.time - spell_exposure_at
		spell_exposure_at = null

/datum/z121_ai_fight/proc/spell_obstacle_for(datum/z121_spell_sighting/event, reason)
	if(event.difficulties?[reason])
		return
	LAZYSET(event.difficulties, reason, TRUE)
	if(event.weapon_flight)
		ranged_count("规避困难·[reason]")
	else
		spell_problems[reason]++

/datum/z121_ai_fight/proc/spell_obstacle(reason)
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		spell_obstacle_for(event, reason)

/datum/z121_ai_fight/proc/note_blocked_spell_exit()
	var/new_block = FALSE
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		if(!event.blocked_exit)
			event.blocked_exit = TRUE
			if(event.weapon_flight)
				ranged_count("来弹无安全出口")
			else
				new_block = TRUE
	if(new_block)
		spell_blocked_exits++

/datum/z121_ai_fight/proc/spell_escape_moved(list/departures, turf/origin, turf/landing)
	if(!landing || origin == landing || origin.z != landing.z)
		return
	var/left_fields = TRUE
	for(var/datum/z121_spell_sighting/event as anything in departures)
		if(!event.weapon_flight)
			spell_egress_pending = TRUE
			if(!event.moved)
				spell_moves[event.kind]++
		switch(get_dir(origin, landing))
			if(NORTH)
				event.action = "向北撤离"
			if(SOUTH)
				event.action = "向南撤离"
			if(EAST)
				event.action = "向东撤离"
			if(WEST)
				event.action = "向西撤离"
			else
				event.action = "已换格"
		ranged_evasion(event, landing)
		event.moved = TRUE
		if(event.wave.z121_cover_rule == "soul" && !staff_soul_cover(event.z121_flight_from, landing, turn_view(), event.seen_soul_launch))
			continue
		if(event.wave.z121_cover_rule == "freeze" && !time_freeze_cover(event.z121_flight_from, landing, turn_view()))
			continue
		if(!isnull(event.tiles[landing]))
			if(event.field())
				left_fields = FALSE
			continue
		if(!event.exited)
			event.exited = TRUE
			if(!event.weapon_flight && (event.field() || (event.first_impact && world.time < event.first_impact)))
				spell_exits[event.kind]++
	if(left_fields && !spell_fields[landing])
		close_spell_exposure()

/datum/z121_ai_fight/proc/confirmed_spell_contact(datum/z121_fight_wave/wave)
	var/datum/z121_spell_sighting/event = spell_sightings[wave]
	if(!event || (event.hit_count && event.contact_wave == wave.z121_settled_hits))
		return
	event.contact_wave = wave.z121_settled_hits
	event.hit_count++
	if(isnull(event.hit_at))
		event.hit_at = world.time
	spell_contacts[event.kind]++
	if(istype(wave, /datum/z121_fight_wave/spell_flight))
		var/datum/z121_fight_wave/spell_flight/flight = wave
		var/obj/projectile/bolt = flight.flight_ref?.resolve()
		if(bolt)
			ranged_impact(bolt, "确认受击")
	dummy_record?.event("确认法术命中", wave.label)

/datum/z121_ai_fight/proc/spell_event_lines()
	var/list/lines = list()
	for(var/datum/z121_spell_sighting/event as anything in spell_log)
		var/datum/z121_fight_wave/wave = event.wave
		var/due = event.field() ? "持续" : (isnull(event.first_impact) ? "时刻未知" : "预计 [wave_recap_time(event.first_impact)]")
		var/result = "未确认命中"
		if(!isnull(event.hit_at))
			result = "[wave_recap_time(event.hit_at)] 确认命中[event.hit_count > 1 ? "，共 [event.hit_count] 击" : ""]"
		else if(wave.cancelled)
			result = "已中断"
		else if(!event.was_threat)
			result = "未覆盖自身"
		else if(event.exited)
			result = "[event.kind == "飞行" ? "已离开预计轨迹" : "已离开覆盖区"]，命中未确认"
		var/issue = length(event.difficulties) ? "（[jointext(event.difficulties, "、")]）" : ""
		if(event.splash_threat)
			issue += "（溅射）"
		if(event.pierce_threat)
			issue += "（贯穿）"
		if(event.defense_result)
			issue += "（[event.defense_result]）"
		lines += "[wave_recap_time(event.seen_at)] [wave.label]·[event.kind]　[due]　[event.action || "未移动"][issue]　[result]"
	return lines

/datum/z121_ai_fight/proc/spell_metrics()
	return list(
		"最近应对" = spell_actions.Copy(),
		"施法提示" = seen_cast_names.Copy(), "法术名称" = spell_by_name.Copy(), "实际威胁法术" = danger_by_name.Copy(),
		"主动应对" = spell_tally.Copy(), "打断未确认原因" = interrupt_problems.Copy(),
		"偏转后追击" = deflect_followups.dummy_record_totals(), "规避后首次进攻" = after_spell_dodge.dummy_record_totals(),
		"规避后平均复攻秒数" = spell_resume_mean(), "规避后最长复攻秒数" = spell_resume_peak / (1 SECONDS),
		"识别" = spell_observed.Copy(), "威胁" = spell_endangered.Copy(), "规避移动" = spell_moves.Copy(),
		"离开预测轨迹或覆盖区" = spell_exits.Copy(), "确认受击" = spell_contacts.Copy(),
		"进入持续危险区" = spell_entries, "持续区秒数" = z121_dummy_record_seconds(spell_exposure_time, spell_exposure_at),
		"连续波次" = spell_wave_count, "提前返回" = spell_early_returns, "预计赶不上结算" = spell_too_late,
		"重叠危险" = spell_overlaps, "无安全出口" = spell_blocked_exits, "困难" = spell_problems.Copy(), "最近事件" = spell_event_lines(),
	)

/datum/z121_ai_fight/proc/spell_recap_lines()
	if(!length(spell_log) && !length(seen_cast_names) && !length(spell_tally))
		return list()
	var/list/lines = list(
		"<b>施法观察</b>　[format_recap_counts(seen_cast_names)]。实际威胁 [format_recap_counts(danger_by_name)]。",
		"法术应对　[format_recap_counts(spell_tally)]。打断未确认 [format_recap_counts(interrupt_problems)]。",
		"<b>法术规避</b>　识别 [format_recap_counts(spell_observed)]，覆盖自身 [format_recap_counts(spell_endangered)]。",
		"规避移动 [format_recap_counts(spell_moves)]，离开预计轨迹或覆盖区 [format_recap_counts(spell_exits)]，确认受击 [format_recap_counts(spell_contacts)]。",
		"进入持续区 [spell_entries] 次，累计 [z121_dummy_record_seconds(spell_exposure_time, spell_exposure_at)] 秒。连续波次 [spell_wave_count]，提前返回 [spell_early_returns] 次，预计赶不上结算 [spell_too_late] 次。",
		"重叠威胁 [spell_overlaps] 次，无安全出口 [spell_blocked_exits] 次，规避困难 [format_recap_counts(spell_problems)]。",
	)
	if(spell_tally["规避后再出手"])
		lines += "规避后首次进攻　[after_spell_dodge.attack_summary()]。平均 [spell_resume_mean()] 秒，最长 [spell_resume_peak / (1 SECONDS)] 秒。"
	if(deflect_followups.attempts)
		lines += "偏转后追击　[deflect_followups.attack_summary()]。"
	if(length(spell_log))
		lines += "<b>最近 12 次法术危险</b>"
	for(var/line in spell_event_lines())
		lines += html_encode(line)
	if(length(spell_actions))
		lines += "<b>最近 12 次法术应对</b>"
		for(var/line in spell_actions)
			lines += html_encode(line)
	return lines

/datum/z121_ai_fight
	var/list/spell_by_name = list()
	var/list/danger_by_name = list()

/datum/z121_ai_fight/proc/spell_resume_mean()
	if(spell_tally["规避后再出手"])
		return round(spell_resume_delay / spell_tally["规避后再出手"] / (1 SECONDS), 0.01)
