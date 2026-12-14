// 历史只保存自己已观察到的入口信息和实际通行结果，不保留通道或目标的引用。
/datum/z121_level_event
	var/selected_at
	var/source_kind
	var/ladder
	var/going_up
	var/list/pauses = list()
	var/return_blocked = FALSE
	var/attempts = 0
	var/attempting = FALSE
	var/result
	var/completed_at
	var/arrival_z
	var/reacquired_after

/datum/z121_level_route
	var/datum/z121_level_event/recap_event

/datum/z121_ai_fight
	var/list/level_history = list()
	var/datum/z121_level_event/level_last_arrival
	var/list/level_pause_reasons = list()
	var/list/level_ladder_interruptions = list()
	var/recap_level_seen = 0
	var/recap_level_inferred = 0
	var/recap_level_stairs_up = 0
	var/recap_level_stairs_down = 0
	var/recap_level_stairs_completed = 0
	var/recap_level_ladder_attempts = 0
	var/recap_level_ladder_completed = 0
	var/recap_level_reacquired = 0
	var/recap_level_reacquire_time = 0
	var/recap_level_reversals = 0
	var/recap_level_watches = 0
	var/recap_level_lost = 0
	var/recap_level_returns = 0
	var/recap_level_blocked_returns = 0

/datum/z121_ai_fight/proc/level_recap_selected(datum/z121_level_route/route)
	var/datum/z121_level_event/record = new
	route.recap_event = record
	record.selected_at = world.time
	record.source_kind = route.source_kind
	record.ladder = istype(route.entrance?.resolve(), /obj/structure/ladder)
	record.going_up = route.going_up
	if(record.source_kind == "目击")
		recap_level_seen++
	else if(record.source_kind == "推断")
		recap_level_inferred++
	level_history += record
	if(length(level_history) > 5)
		level_history.Cut(1, 2)

/datum/z121_ai_fight/proc/level_recap_pause(datum/z121_level_route/route, reason)
	var/datum/z121_level_event/record = route?.recap_event
	if(!record || !reason || (reason in record.pauses))
		return
	record.pauses += reason
	level_pause_reasons[reason]++
	if(record.source_kind == "返回" && !record.return_blocked)
		record.return_blocked = TRUE
		recap_level_blocked_returns++

// 同一条线索可以重试。通行次数以实际尝试为准，重试不会重复统计线索或暂缓。
/datum/z121_ai_fight/proc/level_recap_attempt(datum/z121_level_route/route)
	var/datum/z121_level_event/record = route?.recap_event
	if(!record || record.attempting || !isnull(record.completed_at))
		return
	record.attempts++
	record.attempting = TRUE
	record.result = null
	if(record.ladder)
		recap_level_ladder_attempts++
	else if(record.going_up)
		recap_level_stairs_up++
	else
		recap_level_stairs_down++

/datum/z121_ai_fight/proc/level_recap_finish(datum/z121_level_route/route, reason)
	var/datum/z121_level_event/record = route?.recap_event
	if(!record || !isnull(record.completed_at))
		return
	if(reason)
		if(record.attempting)
			if(record.ladder)
				level_ladder_interruptions[reason]++
			if(record.source_kind == "返回" && !record.return_blocked)
				record.return_blocked = TRUE
				recap_level_blocked_returns++
		record.attempting = FALSE
		record.result = reason
		return
	if(!record.attempting)
		return
	record.attempting = FALSE
	record.completed_at = world.time
	record.arrival_z = fighter.z
	if(record.ladder)
		recap_level_ladder_completed++
	else
		recap_level_stairs_completed++
	if(record.source_kind == "返回")
		recap_level_returns++
		record.result = "成功返回"
		level_last_arrival = null
	else
		record.result = "通行成功"
		level_last_arrival = record

// 连续过层只从最后一次抵达起算，意外换层或成功原路返回均结束该段计时。
/datum/z121_ai_fight/proc/level_recap_interrupt()
	level_last_arrival = null

/datum/z121_ai_fight/proc/level_recap_reacquired()
	var/datum/z121_level_event/record = level_last_arrival
	level_last_arrival = null
	if(!record || fighter?.z != record.arrival_z)
		return
	record.reacquired_after = world.time - record.completed_at
	recap_level_reacquired++
	recap_level_reacquire_time += record.reacquired_after

/datum/z121_ai_fight/proc/level_recap_lost_trail()
	recap_level_lost++
	if(level_last_arrival?.source_kind == "推断")
		level_last_arrival.result = "通行成功，推断失败"

/datum/z121_ai_fight/proc/level_recap_reversal()
	recap_level_reversals++

/datum/z121_ai_fight/proc/level_recap_watch()
	recap_level_watches++

/datum/z121_ai_fight/proc/level_recap_lines()
	var/average = recap_level_reacquired ? "[round(recap_level_reacquire_time / recap_level_reacquired / (1 SECONDS), 0.01)] 秒" : "无"
	var/stairs_failed = recap_level_stairs_up + recap_level_stairs_down - recap_level_stairs_completed
	var/ladder_failed = recap_level_ladder_attempts - recap_level_ladder_completed
	var/list/interruptions = level_ladder_interruptions.Copy()
	var/list/details = list()
	for(var/datum/z121_level_event/record as anything in level_history)
		if(record.attempting && record.ladder)
			interruptions["会话结束"]++
		var/route_info = "[record.ladder ? "梯子" : "楼梯"]·[html_encode(record.source_kind)]·[record.going_up ? "上行" : "下行"]"
		var/result = html_encode(record.result || "会话结束")
		if(record.attempts > 1)
			result += "（尝试 [record.attempts] 次）"
		if(length(record.pauses))
			result += "，曾因[html_encode(jointext(record.pauses, "、"))]暂缓"
		if(!isnull(record.completed_at) && record.source_kind != "返回")
			result += isnull(record.reacquired_after) ? "，本层未重见" : "，抵达后 [round(record.reacquired_after / (1 SECONDS), 0.01)] 秒重见"
		details += "[wave_recap_time(record.selected_at)]　[route_info]　[result]"
	var/list/lines = list(
		"跨层追踪　目击换层 [recap_level_seen] 次，推断通道 [recap_level_inferred] 次，跨层后重见 [recap_level_reacquired] 次，平均耗时 [average]。",
		"楼梯　上楼 [recap_level_stairs_up] 次，下楼 [recap_level_stairs_down] 次，成功 [recap_level_stairs_completed] 次，失败 [stairs_failed] 次。",
		"梯子　尝试 [recap_level_ladder_attempts] 次，完成 [recap_level_ladder_completed] 次，中断 [ladder_failed] 次。中断原因　[format_recap_counts(interruptions)]",
		"识别反复折返 [recap_level_reversals] 次，入口观察 [recap_level_watches] 次。推断失败 [recap_level_lost] 次，成功返回 [recap_level_returns] 次，返回受阻 [recap_level_blocked_returns] 次。",
		"跨层暂缓（每条线索同一原因只计一次）　[format_recap_counts(level_pause_reasons)]"
	)
	if(length(details))
		lines += "<b>最近 [length(details)] 次跨层追踪</b>"
		lines += details
	return lines
