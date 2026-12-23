// 原生界面只呈现当前选择。上一击留在管理员自己的代打栏，不依赖防守时的选区。
/datum/z121_fight_watch
	var/last_strike
	var/last_result
	var/strike_sequence = 0

/datum/z121_fight_watch/proc/sync_combat_hud()
	if(!fighter?.hud_used || player?.mob != fighter || fighter.client != player)
		return
	fighter.hud_used.action_intent?.switch_intent(fighter.r_index, fighter.l_index, fighter.oactive)
	fighter.hud_used.rmb_intent?.update_icon()
	fighter.update_zone_selector_hud()

// 每次真实出手占一个序号。双持追加与首击可以同拍，战技的伤害还可能晚于下一击。
/datum/z121_fight_watch/proc/show_strike(label, result = "待结算")
	strike_sequence++
	last_strike = html_encode(label)
	last_result = html_encode(result)
	refresh_toolbar()
	return strike_sequence

/datum/z121_fight_watch/proc/show_strike_result(sequence, result)
	if(sequence && strike_sequence == sequence && !QDELETED(src))
		last_result = html_encode(result)
		refresh_toolbar()

/datum/z121_ai_fight
	var/strike_control_revision
	var/guard_strike_label
	var/cast_strike_label
	var/cast_strike_sequence
	var/cast_secondary_hit = FALSE

/datum/z121_melee_attempt
	var/strike_sequence

// 暂停期间仍接收已提交攻击的回执。离开本场或换身后，旧回执不能写进新一场。
/datum/z121_ai_fight/proc/feedback_watch() as /datum/z121_fight_watch
	if(!player || player.z121_fight != src || player.mob != fighter || fighter?.z121_combat_ai != src)
		return
	var/datum/z121_fight_watch/watch = player.z121_fight_watch
	if(!QDELETED(watch) && watch.fighter == fighter)
		return watch

/datum/z121_ai_fight/proc/counterplay_metrics()
	return list(
		"诱招机会" = bait_reads, "诱招发动" = recap_bait_attempts, "诱招猜中" = recap_bait_successes, "诱招控制" = bait_roots, "诱招放弃" = recap_bait_blocks.Copy(),
		"佯攻机会" = feint_reads, "佯攻发动" = feints_attempted, "制造破绽" = feints_succeeded, "佯攻后招出手" = feint_replies_sent, "破绽内命中" = feint_followup_hits,
		"预判举架机会" = guard_reads, "举架放弃" = guard_declines.Copy(), "近战举架" = melee_guard_raises, "架反成功" = melee_guard_results["架反成功"] || 0,
		"自然到期" = melee_guard_results["自然到期"] || 0, "被破架" = melee_guard_results["被破架"] || 0, "举架未确认" = (melee_guard_results["未确认"] || 0) + !!melee_guard)

/datum/z121_ai_fight/proc/counterplay_summary()
	return "战术选择　诱招证据满足 [bait_reads] 轮，确认新定身 [bait_roots] 次。佯攻有后招 [feint_reads] 轮，破绽窗口内出手 [feint_replies_sent] 次。预判举架机会 [guard_reads] 次，放弃原因 [format_recap_counts(guard_declines)]。近战举架 [melee_guard_raises] 次，结算 [format_recap_counts(melee_guard_results)][melee_guard ? "，待结算 1 次" : ""]。"

/datum/z121_ai_fight/proc/strike_label(action, zone = null, stance = null)
	var/hand = fighter.active_hand_index == 1 ? "左手" : "右手"
	var/details = ""
	if(zone && ishuman(enemy))
		details += "·[parse_zone(zone)]"
	if(stance)
		details += "·[stance]"
	// 预留手位、选区和姿态，仅截短招式名。
	var/limit = max(2, 11 - length_char(details))
	if(length_char(action) > limit)
		action = "[copytext_char(action, 1, limit)]…"
	return "[hand]·[action][details]"

/datum/z121_ai_fight/proc/show_melee_result(datum/z121_melee_attempt/attempt, zone, detail)
	if(!attempt.strike_sequence)
		return
	var/list/names = z121_fight_result_names()
	var/result = names[attempt.result] || "结果未确认"
	if(attempt.result == "hit")
		if(zone && ishuman(enemy))
			result += parse_zone(zone)
		if(detail)
			result += "·[detail]"
	var/datum/z121_fight_watch/watch = feedback_watch()
	watch?.show_strike_result(attempt.strike_sequence, result)

/datum/z121_ai_fight/proc/show_cast_hit(zone)
	if(!cast_strike_sequence)
		return
	var/result = zone && ishuman(enemy) ? "命中[parse_zone(zone)]" : "命中目标"
	if(cast_damage_confirmed)
		result += "·造成伤害"
	var/datum/z121_fight_watch/watch = feedback_watch()
	watch?.show_strike_result(cast_strike_sequence, result)
