// 站桩结束与战技结算并不同步。仅本次出手保留观察结果，后续波次沿用同一次施放。
/datum/z121_stationary_cast
	var/turf/origin
	var/moved = FALSE
	var/forced = FALSE
	var/left_warning = FALSE
	var/in_impact = FALSE
	var/still_at_impact = FALSE
	var/interrupted = FALSE
	var/escaped = FALSE
	var/settled = FALSE
	var/hit = FALSE
	var/controlled = FALSE

/datum/z121_melee_attempt
	var/stationary_heavy = FALSE

/datum/z121_ai_fight
	var/planned_stationary_heavy = FALSE
	var/datum/z121_intent_recap/stationary_strikes = new
	var/datum/z121_intent_recap/stationary_heavies = new
	var/datum/z121_intent_recap/stationary_casts = new
	var/datum/z121_intent_recap/stationary_shift_casts = new
	var/datum/z121_stationary_cast/stationary_cast_state
	var/stationary_armor_hits = 0
	var/stationary_options = 0
	var/stationary_option_open = FALSE
	var/list/stationary_declines = list()
	var/list/stationary_option_reasons = list()
	var/stationary_controls = 0
	var/stationary_interrupted = 0
	var/stationary_feints = 0
	var/stationary_openings = 0
	var/stationary_guard_followup = FALSE
	var/stationary_breaks = 0
	var/stationary_break_hits = 0
	var/stationary_break_damage = 0
	var/stationary_moves = 0
	var/stationary_forced_moves = 0
	var/stationary_escapes = 0
	var/stationary_still_hits = 0

/datum/z121_ai_fight/proc/stationary_decision_fields(list/row, duration)
	if(isnull(duration))
		duration = stationary_pressure() ? stationary_duration() : 0
	row["目标站桩"] = duration ? "是" : "否"
	if(duration)
		row["已站桩秒数"] = duration / (1 SECONDS)

/datum/z121_ai_fight/proc/end_stationary_options()
	stationary_option_open = FALSE
	stationary_option_reasons.Cut()

// 同一个可用窗口内反复选招、换姿态或检查落点，都不增加机会或重复登记同一原因。
/datum/z121_ai_fight/proc/note_stationary_option(reason)
	if(stationary_option_open && fighter.has_status_effect(/datum/status_effect/debuff/specialcd))
		end_stationary_options()
	if(reason)
		if(stationary_option_reasons[reason])
			return
		stationary_option_reasons[reason] = TRUE
		stationary_declines[reason]++
	else
		if(stationary_option_open)
			return
		stationary_option_open = TRUE
		stationary_options++
	if(dummy_record)
		stationary_decision_fields(dummy_record.event(reason ? "未用站桩战技" : "站桩战技可用", reason))

// 只给实际出手添加统计组。命中与实伤继续由该击原有的回执确认，双持第二击单独判断。
/datum/z121_ai_fight/proc/record_stationary_strike(datum/z121_melee_attempt/attempt, datum/intent/intent)
	if(!stationary_pressure())
		return
	stationary_strikes.attempts++
	attempt.strike_context += stationary_strikes
	if(attempt.stationary_heavy || intent.get_chargetime() || (has_swing_delay(intent) && intent.swingdelay >= 0.5 SECONDS))
		stationary_heavies.attempts++
		attempt.strike_context += stationary_heavies

/datum/z121_ai_fight/proc/begin_stationary_cast()
	stationary_cast_state = null
	if(dummy_record?.cast_event)
		stationary_decision_fields(dummy_record.cast_event)
	if(!stationary_pressure())
		return
	stationary_cast_state = new
	stationary_cast_state.origin = enemy.loc
	cast_context += stationary_casts
	if(stationary_shift_ready)
		cast_context += stationary_shift_casts
		if(dummy_record?.cast_event)
			dummy_record.cast_event["站桩抢位后施放"] = "是"
	// 反击入口也可能直接命中，没有经过本轮的普通选招。
	note_stationary_option(null)

/datum/z121_ai_fight/proc/finish_stationary_cast(succeeded)
	if(succeeded && pending_art_reason)
		art_reasons[pending_art_reason]++
	pending_art_reason = null
	if(!stationary_cast_state)
		return
	if(!succeeded)
		stationary_cast_state = null
		return
	end_stationary_options()
	// do_after 期间也可能换格。中断仍会进入原生冷却，保留出手和现场记录，不能当作成功脱离。
	if(stationary_cast_state.interrupted)
		stationary_interrupted++
	if(stationary_cast_state.moved)
		stationary_moves++
	if(stationary_cast_state.forced)
		stationary_forced_moves++
	if(stationary_cast_state.escaped)
		stationary_escapes++

/datum/z121_ai_fight/proc/stationary_cast_hit()
	if(!stationary_cast_state)
		return
	stationary_cast_state.hit = TRUE
	if(stationary_cast_state.still_at_impact)
		stationary_still_hits++
		if(dummy_record?.cast_event)
			dummy_record.cast_event["原地承受"] = "是"

/datum/z121_ai_fight/proc/confirm_stationary_control()
	if(dummy_record?.cast_event && !dummy_record.cast_event["确认控制"])
		dummy_record.cast_event["确认控制"] = "是"
		dummy_record.weapon_stat(dummy_record.cast_event, "战技确认控制")
	if(!stationary_cast_state?.hit || stationary_cast_state.controlled)
		return
	stationary_cast_state.controlled = TRUE
	stationary_controls++

/datum/z121_ai_fight/proc/interrupt_stationary_cast(datum/special_intent/special)
	if(!stationary_cast_state || stationary_cast_state.interrupted || stationary_cast_state.settled || special != started_special || special.z121_recap_started_at != recap_cast_started_at)
		return
	stationary_cast_state.interrupted = TRUE
	if(!cast_pending)
		stationary_interrupted++
	if(dummy_record?.cast_event)
		dummy_record.cast_event["战技中断"] = "是"

// 只采样本会话已实际画出、仍未结算的预警。强制换格单列，不能据此认定目标主动躲开。
/datum/z121_ai_fight/proc/record_stationary_motion(forced, turf/origin)
	var/datum/special_intent/special = started_special
	if(!stationary_cast_state || stationary_cast_state.settled || !special || special.cancelled || special.z121_recap_started_at != recap_cast_started_at || origin == enemy.loc)
		return
	var/warned = FALSE
	for(var/offset in special.affected_turfs)
		var/datum/z121_fight_wave/wave = special.z121_recap_waves?[offset]
		if(!wave || isnull(wave.drawn_at) || wave.resolved || wave == special.z121_resolving_wave || wave.pilot?.resolve() != src || wave.pilot_vision_revision != vision_revision)
			continue
		var/list/tiles = special.affected_turfs[offset]
		if(!length(tiles))
			continue
		warned = TRUE
		if(!forced && (origin in tiles))
			stationary_cast_state.left_warning = TRUE
	if(!warned)
		return
	if(forced && !stationary_cast_state.forced)
		stationary_cast_state.forced = TRUE
		if(!cast_pending)
			stationary_forced_moves++
		if(dummy_record?.cast_event)
			dummy_record.cast_event["预警期间强制换格"] = "是"
	if(!forced && !stationary_cast_state.moved)
		stationary_cast_state.moved = TRUE
		if(!cast_pending)
			stationary_moves++
		if(dummy_record?.cast_event)
			dummy_record.cast_event["预警期间主动换格"] = "是"

// 原生命中可先击退再造成伤害。结算前保存目标是否留在原位，结算后只在全套落空时确认脱离。
/datum/z121_ai_fight/proc/observe_stationary_impact(list/tiles)
	if(!stationary_cast_state || !can_observe_enemy() || !(enemy.loc in tiles))
		return
	stationary_cast_state.in_impact = TRUE
	stationary_cast_state.still_at_impact = !stationary_cast_state.moved && !stationary_cast_state.forced && enemy.loc == stationary_cast_state.origin

/datum/z121_ai_fight/proc/finish_stationary_wave(datum/special_intent/special)
	if(!stationary_cast_state || stationary_cast_state.settled)
		return
	for(var/offset in special.affected_turfs)
		if(!length(special.affected_turfs[offset]))
			continue
		var/datum/z121_fight_wave/wave = special.z121_recap_waves[offset]
		if(!wave?.resolved || wave.cancelled || wave.pilot_vision_revision != vision_revision)
			return
	stationary_cast_state.settled = TRUE
	if(stationary_cast_state.interrupted || !stationary_cast_state.left_warning || stationary_cast_state.forced || stationary_cast_state.in_impact || stationary_cast_state.hit || !can_observe_enemy())
		return
	stationary_cast_state.escaped = TRUE
	if(!cast_pending)
		stationary_escapes++
	if(dummy_record?.cast_event)
		dummy_record.cast_event["主动脱离覆盖"] = "是"

/datum/z121_ai_fight/proc/stationary_recap_lines()
	if(!stationary_episodes)
		return list("站桩识别　未观察到持续站桩。")
	return list(
		"站桩识别　[stationary_episodes] 次，累计 [total_stationary_time / (1 SECONDS)] 秒，最长 [longest_stationary_time / (1 SECONDS)] 秒。",
		"站桩压制　普攻[stationary_strikes.attack_summary()]，确认损耗护甲 [stationary_armor_hits] 次。其中重招[stationary_heavies.attack_summary()]。",
		"站桩破防　主动佯攻 [stationary_feints] 次，制造破绽 [stationary_openings] 次。踢击或佯攻破架 [stationary_breaks] 次，后续命中 [stationary_break_hits] 次，实伤 [stationary_break_damage] 次。",
		"站桩战技　可用机会 [stationary_options] 次，实际[stationary_casts.attack_summary()]，其中中断 [stationary_interrupted] 次，确认控制 [stationary_controls] 次。调整站位 [stationary_shift_count] 次，调整后[stationary_shift_casts.attack_summary()]。",
		"战技预警期间（按次施放统计）　主动换格 [stationary_moves] 次，主动脱离覆盖 [stationary_escapes] 次，强制换格 [stationary_forced_moves] 次，原地承受 [stationary_still_hits] 次。",
		"未用站桩战技（同一机会每种原因只计一次）　[format_recap_counts(stationary_declines)]。",
	)
