// 分开记录原生实际命中、实伤与选区偏好。复盘只读取本会话已经辨认的信息。
/datum/z121_ai_fight
	var/recap_species_changes = 0
	var/list/recap_head_fallbacks = list()
	var/recap_head_aims = 0
	var/recap_head_hits = 0
	var/recap_head_damage = 0
	var/recap_head_cast_aims = 0
	var/recap_head_cast_hits = 0
	var/recap_head_cast_damage = 0
	var/datum/z121_intent_recap/recap_head_weak = new
	var/planned_head_weak
	var/planned_follow_head_weak
	var/cast_species_active = FALSE
	var/cast_head_hit = FALSE
	var/cast_head_damage = FALSE

/datum/z121_melee_attempt
	var/species_active = FALSE
	var/species_weak = FALSE
	var/follow_species_weak = FALSE
	var/species_head_hit = FALSE

// 只在选定方案和松键复核时保存数字、部位和原因，候选本身可能引用装备和地格。
/datum/z121_ai_fight/proc/species_snapshot(list/plan)
	return list(
		"revision" = construct_revision,
		"assessment" = species_evidence,
		"zone" = plan["zone"],
		"changed" = plan["species_changed"],
		"move_changed" = plan["species_move_changed"],
		"head_weak" = plan["head_weak"],
		"fallback" = plan["head_fallback"],
		"generic" = plan["generic_score"],
		"adjusted" = plan["species_score"],
	)

/datum/z121_ai_fight/proc/review_species_aim(list/aim)
	if(!pressed_choice)
		return
	var/list/previous = pressed_choice["species"]
	pressed_choice["species"] = null
	if(!construct_policy || !aim["zone"])
		return
	var/list/review = species_snapshot(aim)
	review["reviewed"] = TRUE
	// 复核只有选区收益，不能替换按下时已包含前摇、收招和消耗的整招评分。
	if(previous && previous["revision"] == construct_revision)
		review["move_changed"] = previous["move_changed"]
		review["original"] = previous["reviewed"] ? previous["original"] : previous
	pressed_choice["species"] = review

/datum/z121_ai_fight/proc/species_score_detail(list/entry, label)
	var/base = entry["generic"]
	var/adjusted = entry["adjusted"]
	if(!isnum(base) || !isnum(adjusted))
		return ""
	var/factor = base > 0 ? " ×[round(adjusted / base, 0.01)]" : ""
	return "　[label][factor]（[round(base, 0.01)] → [round(adjusted, 0.01)]）"

// 只在实际发动时调用，一次双持连段或多波战技只算一次策略调整。
/datum/z121_ai_fight/proc/log_species_choice(list/choice, list/row)
	var/list/entry = choice["species"]
	var/list/original = entry["original"]
	if(entry["assessment"])
		row["summary"] += "　[html_encode(entry["assessment"])]"
	if(entry["reviewed"])
		if(original)
			row["summary"] += species_score_detail(original, "种族评分")
		row["summary"] += species_score_detail(entry, "松键选区")
	else
		row["summary"] += species_score_detail(entry, "种族评分")
	if(entry["changed"] || entry["move_changed"])
		recap_species_changes++
		row["summary"] += "　种族调整"
	if(choice["ability"] == /datum/rmb_intent/feint)
		return
	var/head = check_zone(entry["zone"]) == BODY_ZONE_HEAD
	var/reason = entry["fallback"]
	if(reason && !head)
		recap_head_fallbacks[reason]++
		row["summary"] += "　改选其他部位（[html_encode(reason)]）"
	if(head && ispath(choice["ability"], /datum/special_intent))
		// 固定部位战技只记实际落点，不把技能的固定结算当作自主瞄准。
		recap_head_cast_aims++
		if(entry["head_weak"])
			row["head_weak"] = TRUE
			recap_head_weak.attempts++

// 追加击使用自己的穿透机会。只有首击真正带出了后手，才会收到第二次出手信号。
/datum/z121_ai_fight/proc/record_species_strike(datum/z121_melee_attempt/attempt)
	if(fighter.dualwield_processing && length(recent_attack_intents))
		var/datum/z121_melee_attempt/first = recent_attack_intents[length(recent_attack_intents)]
		attempt.species_active = first.species_active
		attempt.species_weak = first.follow_species_weak
	else
		attempt.species_active = !!construct_policy
	if(!attempt.species_active || check_zone(attempt.aimed_zone) != BODY_ZONE_HEAD)
		attempt.species_weak = FALSE
		return
	recap_head_aims++
	if(attempt.species_weak)
		recap_head_weak.attempts++

/datum/z121_ai_fight/proc/species_recap_lines()
	var/list/lines = list()
	if(recognized_species_name)
		var/species_label = html_encode(get_species_display_name(recognized_species_name))
		lines += "种族识别　[wave_recap_time(species_seen_at)] 首次辨认，最近确认为[species_label]。[construct_policy ? "采用针对性评分。" : "该种族沿用通用策略。"]"
	else if(species_evidence)
		lines += "种族未辨认　[html_encode(species_evidence)]。"
	else
		lines += "种族识别　[html_encode(species_unknown_reason)]，沿用通用策略。"
	if(length(observed_species_tactics))
		lines += "可见依据及应对　[html_encode(observed_species_tactics.Join("、"))]。"
	if(length(observed_species_tactics) || recap_species_changes)
		lines += "种族调整　改变瞄点或招式 [recap_species_changes] 次。改选其他部位　[format_recap_counts(recap_head_fallbacks)]。"
		lines += "种族策略生效期间的头部选区（含面部与咽喉）　普攻瞄准 [recap_head_aims] 击，命中 [recap_head_hits] 击，实伤 [recap_head_damage] 击。战技自主瞄准 [recap_head_cast_aims] 次，含固定部位共命中 [recap_head_cast_hits] 次，实伤 [recap_head_cast_damage] 次。"
		lines += "头部弱点（选区穿透机会低于 50%）　尝试 [recap_head_weak.attempts] 次，命中头部 [recap_head_weak.results["hit"] || 0] 次，头部实伤 [recap_head_weak.damaging_hits] 次。"
		if(recap_helmet_attempts || recap_helmet_worn || recap_helmet_pauses)
			lines += helmet_recap_line()
	return lines
