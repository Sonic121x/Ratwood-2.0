// 每个观察者独立更新同一危险事件。匿名归档只保留相对位置、时间及确认过的结果。
/datum/z121_ranged_trace
	var/seen
	var/kind
	var/due
	var/position
	var/action
	var/result
	var/hit = FALSE

/datum/z121_spell_sighting
	var/weapon_flight = FALSE
	var/datum/z121_ranged_trace/ranged_trace
	var/datum/weakref/visible_shooter
	var/faced_shooter = FALSE
	var/ranged_kind

/datum/z121_ai_fight
	var/list/ranged_totals = list()
	var/list/ranged_log = list()
	var/ranged_rest_state
	var/ranged_rest_since
	var/ranged_rest_origin
	var/ranged_rest_sample
	var/ranged_rest_exposed = 0
	var/ranged_rest_hidden = 0
	var/ranged_rest_had_cover = FALSE

/datum/z121_ai_fight/proc/ranged_count(label, amount = 1)
	ranged_totals[label] += amount

/datum/z121_ai_fight/proc/ranged_event(label, detail)
	dummy_record?.event("远程·[label]", detail)

/datum/z121_ai_fight/proc/ranged_trace(kind, seen, due, turf/position)
	var/datum/z121_ranged_trace/trace = new
	trace.kind = kind
	trace.seen = seen
	trace.due = due
	if(position && isturf(fighter.loc))
		trace.position = position == fighter.loc ? "自身格" : "相对格 ([position.x - fighter.x],[position.y - fighter.y])"
	if(length(ranged_log) >= 12)
		ranged_log.Cut(1, 2)
	ranged_log += trace
	return trace

/datum/z121_ai_fight/proc/ranged_impact(obj/projectile/bolt, result)
	if(finishing || !bolt)
		return
	var/kind = bolt.z121_ranged_kind()
	if(!kind)
		return
	var/datum/z121_spell_sighting/event = spell_sightings[bolt.z121_flight_wave]
	if(!event && !ranged_volleys?[bolt.z121_volley_id] && (!bolt.alpha || bolt.invisibility > fighter.see_invisible))
		kind = "未辨明来弹"
	var/extra = findtext(result, "附加·") == 1
	var/blocked = result == "盾牌格挡"
	var/datum/z121_ranged_trace/trace = event?.ranged_trace
	if(extra)
		ranged_count("[kind]·[result]")
		ranged_event(kind, result)
		return
	if(!trace)
		trace = ranged_trace(kind, event?.seen_at || world.time, event?.first_impact, fighter.loc)
		if(event)
			event.ranged_trace = trace
	if(!blocked)
		if(trace.hit)
			return
		trace.hit = TRUE
	note_ranged_threat(bolt, kind)
	if(event?.cover_reached || event?.cover_lost)
		ranged_count("抵达掩体后·[result]")
	trace.result = "[trace.result ? "[trace.result]，" : ""][wave_recap_time(world.time)] [result]"
	ranged_count("[kind]·[result]")
	ranged_event(kind, result)

/datum/z121_ai_fight/proc/anchor_contact(datum/z121_fight_wave/wave)
	var/datum/z121_spell_sighting/event = spell_sightings[wave]
	confirmed_spell_contact(wave)
	var/datum/z121_ranged_trace/trace = event?.ranged_trace || ranged_trace("虚空锚", world.time, null, fighter.loc)
	trace.hit = TRUE
	trace.result = "[wave_recap_time(world.time)] 确认受击"
	ranged_count("虚空锚受击")

/datum/z121_ai_fight/proc/ranged_evasion(datum/z121_spell_sighting/event, turf/landing)
	var/datum/z121_ranged_trace/trace = event.ranged_trace
	if(!trace)
		return
	trace.action = event.action
	if(!trace.hit && !event.exited && isnull(event.tiles[landing]) && trace.due > world.time)
		ranged_count(event.ranged_kind == "虚空锚" ? "虚空锚提前离格" : "提前离开轨迹")
	if(!event.moved)
		ranged_count("规避移动·[event.ranged_kind]")

// 仅在本轮回气确实观察到远程来源后计时。刚绕进掩体可保留已确认的安全状态，
// 单纯转身或弹体消失不能据此确认掩体。
/datum/z121_ai_fight/proc/sample_ranged_rest(list/visible)
	if(!length(ranged_memory) && !ranged_rest_state)
		return
	if(!recovering_stamina || !ranged_proactive())
		if(ranged_rest_state)
			finish_ranged_rest(FALSE)
		return
	if(ranged_rest_sample == world.time && ranged_rest_origin == fighter.loc)
		return
	ranged_rest_sample = world.time
	var/list/contacts = ranged_contacts(visible)
	var/state
	if(length(contacts))
		state = ranged_exposure(fighter.loc, contacts, visible) ? "暴露" : "掩体"
	else if(ranged_rest_state == "掩体" && ranged_rest_origin == fighter.loc)
		state = "掩体"
	ranged_rest_origin = fighter.loc
	switch_ranged_rest(state)

/datum/z121_ai_fight/proc/switch_ranged_rest(state)
	if(ranged_rest_state == state)
		return
	if(ranged_rest_state == "暴露")
		ranged_rest_exposed += world.time - ranged_rest_since
	else if(ranged_rest_state == "掩体")
		ranged_rest_hidden += world.time - ranged_rest_since
	ranged_rest_state = state
	ranged_rest_since = world.time
	if(state == "掩体")
		ranged_rest_had_cover = TRUE
		ranged_count("掩体回气")
	if(state)
		ranged_event("回气", state)

/datum/z121_ai_fight/proc/finish_ranged_rest(recovered)
	if(recovered && ranged_rest_had_cover)
		ranged_count("借掩体恢复至八成")
	switch_ranged_rest(null)
	ranged_rest_had_cover = FALSE
	ranged_rest_origin = null
	ranged_rest_sample = null

/datum/z121_ai_fight/proc/ranged_lines()
	var/list/lines = list()
	for(var/datum/z121_ranged_trace/trace as anything in ranged_log)
		var/expected = trace.due > 0 ? "预计 [wave_recap_time(trace.due)]" : "未提前确认"
		lines += "[wave_recap_time(trace.seen)] [trace.kind]　[trace.position] [expected]　[trace.action || "未记录移动"]　[trace.result || "未确认命中"]"
	return lines

/datum/z121_ai_fight/proc/ranged_metrics()
	return list(
		"统计" = ranged_totals.Copy(),
		"回气暴露秒数" = z121_dummy_record_seconds(ranged_rest_exposed, ranged_rest_state == "暴露" ? ranged_rest_since : null),
		"掩体回气秒数" = z121_dummy_record_seconds(ranged_rest_hidden, ranged_rest_state == "掩体" ? ranged_rest_since : null),
		"最近事件" = ranged_lines(),
	)

/datum/z121_ai_fight/proc/ranged_recap_lines()
	if(!length(ranged_totals) && !length(ranged_log))
		return list()
	var/list/metrics = ranged_metrics()
	var/list/lines = list("<b>远程攻防</b>　[format_recap_counts(ranged_totals)]。")
	if(metrics["回气暴露秒数"] || metrics["掩体回气秒数"])
		lines += "远程压力下回气　暴露 [metrics["回气暴露秒数"]] 秒，掩体内 [metrics["掩体回气秒数"]] 秒。"
	if(length(ranged_log))
		lines += "<b>最近 12 次远程危险</b>"
		for(var/line in metrics["最近事件"])
			lines += html_encode(line)
	return lines
