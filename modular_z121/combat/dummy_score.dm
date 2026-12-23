// 只在开战后记录玩家的真实出手。评分独立于人偶视野，不向 AI 的战斗决策提供信息。
/datum/z121_practice_round/combat_dummy
	var/player_swings = 0
	var/player_hits = 0
	var/player_absorbed = 0
	var/list/misses = list()
	var/list/hit_zones = list()
	var/list/absorbed_zones = list()
	var/list/recent_hits = list()
	var/list/disabled_results = list()
	var/list/disabled_zones = list()
	var/disabled_swings = 0
	var/counter_hits = 0
	var/player_exhaustions = 0
	var/next_exhaustion = 0
	var/list/exhaustion_times = list()
	var/hits_while_exhausted = 0
	var/tired_swings = 0
	var/tired_hits = 0
	var/tired_at_start = FALSE
	var/datum/intent/player_swing
	var/player_damage_generation
	var/player_damage_blocked
	var/player_damage_at
	var/player_damage_zone
	var/player_damage_armed

/datum/z121_practice_round/combat_dummy/proc/watch_player(exhaustion_signal)
	RegisterSignal(target, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK), PROC_REF(player_attack))
	RegisterSignal(target, exhaustion_signal, PROC_REF(player_exhausted))

/datum/z121_practice_round/combat_dummy/proc/player_exhausted(mob/living/source)
	SIGNAL_HANDLER
	if(ending || source != target || !fight)
		return
	// 力竭期间继续扣耐力会推迟回气，不能把同一次力竭重复扣分。
	if(world.time >= next_exhaustion)
		player_exhaustions++
		fight.dummy_record?.event("挑战者力竭")
		if(length(exhaustion_times) < 3)
			exhaustion_times += fight.wave_recap_time(world.time)
	next_exhaustion = source.last_fatigued

/datum/z121_practice_round/combat_dummy/proc/player_attack(mob/living/source, atom/victim, attacker_or_proximity, obj/item/weapon)
	SIGNAL_HANDLER
	if(ending || source != target || victim != pawn || !fight)
		return
	player_swing = null
	var/datum/intent/action = source.used_intent
	// 徒手只计拳击和爪击。抓取、摔跤、推搡及普通互动不进入分母。
	if(!fight.melee_intent(action, weapon) || (weapon ? (attacker_or_proximity != source || action.noaa) : !attacker_or_proximity))
		return
	player_swings++
	player_swing = action
	// 原生 stamina 是已消耗的体力，达到上限的四分之三时显示「疲惫」。
	tired_at_start = source.max_stamina > 0 && source.stamina >= 0.75 * source.max_stamina
	if(tired_at_start)
		tired_swings++
	fight.vision_incoming()

// 仅消费本次已记账的出手。没走到明确判定的挥击不推测为打空、脱距或被打断。
/datum/z121_practice_round/combat_dummy/proc/record_miss(mob/living/attacker, datum/intent/action, kind)
	if(ending || attacker != target || !player_swing || action != player_swing)
		return
	player_swing = null
	misses[kind]++
	var/list/row
	if(kind == "parry" || kind == "dodge")
		row = fight?.dummy_record?.defended(kind == "parry" ? "招架" : "闪避")
	fight?.vision_incoming(kind, row)

/mob/living/carbon/human/species/z121_practice/combat_dummy/attempt_parry(datum/intent/intenty, mob/living/attacker)
	if(training?.allow_reply(attacker))
		return FALSE
	// 原生判定会立即写入招架冷却，必须在调用前记录资格，不能用失败后的时间反推。
	var/datum/z121_ai_fight/session = training?.fight
	var/tracking = session?.dummy_record && training.target == attacker && training.player_swing == intenty
	var/eligible = tracking && !pulling && !pulledby && !HAS_TRAIT(src, TRAIT_NODEF) && !has_status_effect(/datum/status_effect/debuff/exposed) && !has_status_effect(/datum/status_effect/debuff/vulnerable) && !has_status_effect(/datum/status_effect/debuff/riposted) && session.can_parry_incoming(intenty)
	var/had_bind = has_status_effect(/datum/status_effect/buff/weapon_binded)
	. = ..()
	if(.)
		// 交缠在外层 checkdefense 统一结算，不能消耗两次同一挥击的记录。
		if(had_bind || !has_status_effect(/datum/status_effect/buff/weapon_binded))
			training?.record_miss(attacker, intenty, "parry")
	else if(tracking && session?.dummy_record)
		if(eligible)
			session.dummy_record.failed_defense(TRUE)
		else
			session.dummy_record.parry_ineligible++
			session.dummy_record.event("防守资格不足", "招架")

/mob/living/carbon/human/species/z121_practice/combat_dummy/attempt_dodge(datum/intent/intenty, mob/living/attacker)
	if(training?.allow_reply(attacker))
		return FALSE
	. = ..()
	if(.)
		training?.record_miss(attacker, intenty, "dodge")
	else if(training?.target == attacker && training?.player_swing == intenty)
		training?.fight?.dummy_record?.failed_defense(FALSE)

/mob/living/carbon/human/species/z121_practice/combat_dummy/checkmiss(mob/living/user)
	. = ..()
	if(.)
		training?.record_miss(user, user.used_intent, "miss")

/mob/living/carbon/human/species/z121_practice/combat_dummy/lying_attack_check(mob/living/attacker, obj/item/weapon)
	. = ..()
	if(!. && attacker.used_intent?.masteritem == weapon)
		training?.record_miss(attacker, attacker.used_intent, "unreachable")

// 以人偶实际出手时的状态分组，造成昏迷的那一击仍参与正常交锋评分。
/datum/z121_practice_round/combat_dummy/proc/record_disabled_strike(kind)
	disabled_results[kind]++
	if(kind != "cast" && kind != "cast_hit")
		disabled_swings++

/datum/z121_practice_round/combat_dummy/proc/defense_zones()
	var/list/zones = fight.recap_hits.Copy()
	for(var/zone in disabled_zones)
		zones[zone] -= disabled_zones[zone]
		if(zones[zone] <= 0)
			zones -= zone
	return zones

// 只记录已确认的普攻落点。同一击可能既是反击又落在力竭期间。
/datum/z121_practice_round/combat_dummy/proc/record_incoming_hit(zone, datum/z121_melee_attempt/attempt)
	if(attempt.disabled_target)
		if(zone)
			disabled_zones[parse_zone(zone)]++
		return
	var/context = ""
	if(attempt.counter_window?.attacked)
		counter_hits++
		context += "·反击"
	if(world.time < next_exhaustion)
		hits_while_exhausted++
		context += "·力竭后"
	recent_hits += "[fight.wave_recap_time(world.time)] [zone ? parse_zone(zone) : "受击"][context]"
	if(length(recent_hits) > 3)
		recent_hits.Cut(1, 2)

// 通过防御并确认落点才算命中。每个原生出手只消费一次，双持同拍两次出手分别结算。
/mob/living/carbon/human/species/z121_practice/combat_dummy/run_armor_check(def_zone, attack_flag = "blunt", absorb_text, soften_text, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff = FALSE)
	var/datum/z121_practice_round/combat_dummy/practice = z121_combat_ai?.duel
	if(!istype(practice) || practice.ending || practice.target != usr || !istext(def_zone) || !isnum(damage))
		return ..()
	var/datum/intent/action = practice.player_swing
	if(!action || action != practice.target.used_intent || action.masteritem != used_weapon || action.blade_class != blade_dulling)
		return ..()
	if(used_weapon)
		var/datum/z121_shield_hit/contact = z121_combat_ai.pending_shield_hit
		if(!contact || contact.at != world.time || contact.weapon_ref?.resolve() != used_weapon || contact.generation != z121_damage_generation + 1)
			return ..()
	else if(attack_flag != "blunt" || intdamfactor != action.intent_intdamage_factor)
		return ..()
	practice.player_swing = null
	practice.player_hits++
	var/list/row = practice.fight?.dummy_record?.received(def_zone)
	practice.hit_zones[def_zone]++
	if(practice.tired_at_start)
		practice.tired_hits++
	// 即使未目击起手，此处也已核实真实受击。观察异常不能阻断原生查甲和伤害。
	try
		practice.fight?.notice_direction(usr, "受击")
		practice.fight?.vision_incoming("hit", row)
	catch(var/exception/error)
		log_runtime("人偶受击感知失败：[error]")
	. = ..()
	if(QDELETED(practice) || damage <= 0 || . <= 0)
		return
	// 严重缺口的利器对无甲部位也可能被判定为完全挡下，不能把这种情况归因于护甲。
	var/obj/item/weapon = used_weapon
	if(weapon?.sharpness && weapon.max_blade_int && !(attack_flag in ARMOR_DR_TYPES) && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
		return
	practice.player_damage_generation = z121_damage_generation + 1
	practice.player_damage_blocked = .
	practice.player_damage_at = world.time
	practice.player_damage_zone = def_zone
	practice.player_damage_armed = !!used_weapon

// 武器的物种弱点倍率在查甲后才生效，按紧随其后的本体伤害判断是否完全吸收。
/mob/living/carbon/human/species/z121_practice/combat_dummy/z121_begin_strike_damage(damage, damagetype, def_zone, blocked)
	. = ..()
	var/datum/z121_practice_round/combat_dummy/practice = z121_combat_ai?.duel
	if(!istype(practice) || practice.ending || practice.target != usr || practice.player_damage_at != world.time)
		return
	if(practice.player_damage_generation != z121_damage_generation || practice.player_damage_blocked != blocked || damage <= 0 || blocked < damage)
		return
	var/obj/item/bodypart/part = get_bodypart(practice.player_damage_zone)
	if(!part || def_zone != (practice.player_damage_armed ? part.body_zone : part))
		return
	practice.player_absorbed++
	if(practice.fight?.dummy_record?.incoming_event)
		practice.fight.dummy_record.incoming_event["护甲完全吸收"] = "是"
	practice.absorbed_zones[practice.player_damage_zone]++

/datum/z121_practice_round/combat_dummy/proc/player_grade(score)
	if(score >= 90)
		return "登峰造极"
	if(score >= 80)
		return "技艺精湛"
	if(score >= 70)
		return "驾轻就熟"
	if(score >= 60)
		return "初窥门径"
	if(score >= 40)
		return "尚需磨炼"
	return "基础薄弱"

/datum/z121_practice_round/combat_dummy/proc/attack_habits()
	var/list/lines = list()
	var/rounds = fight.recap_bait_rounds
	if(rounds)
		var/zone = most_frequent(fight.recap_bait_zones)
		var/count = fight.recap_bait_zones[zone]
		lines += "你有 [rounds] 轮近战命中，其中 [count] 轮打中[fight.bait_zone_label(zone)]，占 [round(100 * count / rounds, 0.1)]%。护甲完全吸收也计入，双持追加与首击合算一轮。"
	if(fight.recap_bait_attempts || (rounds && !difficulty?.beginner))
		lines += "人偶主动诱招 [fight.recap_bait_attempts] 次，猜中 [fight.recap_bait_successes] 次。"
		for(var/evidence in fight.recap_bait_predictions)
			lines += "[evidence] × [fight.recap_bait_predictions[evidence]]。"
	if(fight.bind_successes || fight.bind_opportunities || (!difficulty && player_swings))
		lines += "人偶武器交缠成功 [fight.bind_successes] 次，实际恢复 [round(fight.bind_stamina, 0.1)] 点耐力。主动预判 [fight.bind_predictions] 次，其中 [fight.bind_predicted_hits] 次成功。"
		if(!fight.bind_successes && !difficulty)
			if(length(fight.bind_blocks))
				lines += "交缠未能兑现　[fight.format_recap_counts(fight.bind_blocks)]。"
			else if(!fight.bind_opportunities)
				lines += "未形成可预判的交缠窗口。人偶根据近期精确命中部位和来招时机准备交缠。"
	if(fight.recap_bait_streak >= 2)
		var/area = fight.bait_zone_label(fight.recap_bait_streak_zone)
		lines += "你曾在 12 秒内连续 [fight.recap_bait_streak] 轮命中[area]。下次命中[area]后，试着转攻其他区域，让对手猜错。同侧的手和手臂算一个区域，脚和腿也一样。"
	if(fight.recap_baits || fight.recap_baits_protected)
		lines += "你向人偶诱招 [fight.recap_baits + fight.recap_baits_protected] 次，猜中 [fight.recap_baits_taken] 次，受保护期阻挡 [fight.recap_baits_protected] 次。"
	lines += fight.stamina_recap_lines("人偶")
	if(!difficulty?.basic || fight.recap_bait_attempts || fight.feints_attempted || fight.melee_guard_raises)
		lines += "人偶[fight.counterplay_summary()]"
		lines += "人偶佯攻 [fight.feints_attempted] 次，制造破绽 [fight.feints_succeeded] 次，破绽期间共命中 [fight.feint_followup_hits] 次。"
		if(length(fight.recap_bait_blocks))
			lines += "人偶未用诱招　[fight.format_recap_counts(fight.recap_bait_blocks)]。"
		if(length(fight.recap_feint_skips))
			lines += "人偶未用佯攻　[fight.format_recap_counts(fight.recap_feint_skips)]。"
	if(!difficulty?.basic)
		var/holds = fight.pace_detail_text(fight.critical_hold_metrics())
		if(holds)
			lines += "人偶防守留步　[holds]。"
		var/list/footwork = fight.defensive_step_metrics()
		for(var/phase in list("正常交锋", "交锋回气"))
			var/list/steps = footwork?[phase]
			if(steps?["实际避击步"])
				lines += "[phase]时，人偶主动避击 [steps["实际避击步"]] 步。确认你挥空 [steps["确认挥空"]] 轮、仍然命中 [steps["移后仍中"]] 轮、人偶移后防住 [steps["移后防住"]] 轮、结果不明 [steps["结果不明"]] 轮。"
		var/rest = fight.pace_detail_text(fight.rest_route_metrics())
		if(rest)
			lines += "人偶交锋回气　[rest]。"
		lines += fight.rest_footwork_recap_lines("人偶")
		if(fight.rest_replies.attempts)
			lines += "人偶回气快攻　[fight.rest_replies.attack_summary()]。"
	return lines

/datum/z121_practice_round/combat_dummy/proc/player_report(outcome)
	var/elapsed = world.time - fight.recap_clock_start
	var/minutes = round(elapsed / (1 MINUTES))
	var/seconds = round((elapsed % (1 MINUTES)) / (1 SECONDS), 0.1)
	var/list/report = list(
		"title" = "战斗人偶 · [opponent_name]　[lethal ? "真实厮杀" : "安全对练"]",
		"outcome" = outcome,
		"duration" = minutes ? "[minutes] 分 [seconds] 秒" : "[seconds] 秒",
		"score" = null, "grade" = "", "sections" = list(), "tips" = list(),
		"habits" = attack_habits(),
	)
	var/list/results = fight.recap_results
	var/parries = (results["parry"] || 0) - disabled_results["parry"]
	var/dodges = (results["dodge"] || 0) - disabled_results["dodge"]
	var/escapes = (results["range"] || 0) - disabled_results["range"]
	// 主动架反和盾护可能抢在普攻信号之前拦截。使用完整计数，不再加上结果表中的同一次拦截。
	var/clashes = fight.clashes_seen_before + fight.clashes_seen_late + fight.clashes_unseen - disabled_results["clash"]
	var/guards = fight.blocked_by_limbguard - disabled_results["limbguard"]
	var/defended = parries + dodges + clashes + guards + escapes
	var/taken = (results["hit"] || 0) - disabled_results["hit"]
	var/incoming = defended + taken
	var/disabled_note = ""
	if(disabled_swings || disabled_results["cast"])
		disabled_note = "你失能时，人偶普攻 [disabled_swings] 次，命中 [disabled_results["hit"] || 0] 次，施放战技 [disabled_results["cast"] || 0] 次，命中 [disabled_results["cast_hit"] || 0] 次。这些出手单列，不计入防守评分。"
	var/casts = fight.recap_offensive_casts - disabled_results["cast"]
	var/cast_hits = fight.recap_casts_on_target - disabled_results["cast_hit"]
	var/cast_note = casts ? "人偶施放了 [casts] 次进攻战技，其中 [cast_hits] 次命中。战技单列，不计入普攻评分。" : ""
	if(wrestling_violation)
		report["note"] = "本场不评分，不计胜负。违规前你普攻 [player_swings] 次，命中 [player_hits] 次。人偶普攻 [incoming] 次，你化解 [defended] 次，被命中 [taken] 次。[disabled_note][cast_note]"
		return report
	if(!player_swings && !incoming)
		report["note"] = "没有可评分的近战交锋，本场不评分。[disabled_note][cast_note]"
		return report

	var/attack = player_swings ? 40 * player_hits / player_swings : 0
	var/defense = incoming ? 40 * defended / incoming : 0
	var/endurance = 20 * max(0, 3 - player_exhaustions) / 3
	var/weight = 20 + (player_swings ? 40 : 0) + (incoming ? 40 : 0)
	var/score = round(100 * (attack + defense + endurance) / weight, 1)
	report["score"] = score
	report["grade"] = player_grade(score)
	var/note = "胜负单列。"
	if(weight < 100)
		note += "[player_swings ? "防守" : "进攻"]缺少样本，按其余两项所得 [round(attack + defense + endurance, 0.1)] / [weight] 折算为百分制。"
	else
		note += "总分按各项原始得分相加后取整。"
	report["note"] = "[note][disabled_note]"

	var/list/sections = report["sections"]
	var/list/attack_lines = list()
	var/attack_summary = "没有对人偶发起近战普攻。"
	if(player_swings)
		attack_summary = "命中 [player_hits] / [player_swings]（[round(100 * player_hits / player_swings, 0.1)]%）"
		attack_lines += "命中率 × 40，未命中 [player_swings - player_hits] 次，扣 [round(40 - attack, 0.1)] 分。"
		if(player_swings > player_hits)
			var/other = player_swings - player_hits
			var/list/causes = list()
			var/static/list/reasons = list("parry" = "被招架", "bind" = "被交缠", "dodge" = "被闪避", "unreachable" = "够不到所选部位", "miss" = "失准")
			for(var/key in reasons)
				if(misses[key])
					causes += "[reasons[key]] [misses[key]] 次"
					other -= misses[key]
			if(other)
				causes += "未确认原因 [other] 次"
			attack_lines += "未命中明细　[jointext(causes, "、")]。"
		if(player_hits)
			var/list/locations = list()
			for(var/zone in hit_zones)
				var/blocked = absorbed_zones[zone]
				locations += "[parse_zone(zone)] [hit_zones[zone]] 次[blocked ? "（全吸收 [blocked] 次）" : ""]"
			attack_lines += "实际命中部位　[jointext(locations, "、")]。"
			attack_lines += "其中 [player_absorbed] 次被护甲完全吸收，仍算命中，不另扣分。"
	if(fight.recap_shield_started)
		attack_lines += "人偶发动盾护 [fight.recap_shield_started] 次，实际拦截 [fight.recap_shield_blocks] 次。"
	sections += list(score_section("进攻", player_swings ? attack : null, 40, attack_summary, attack_lines))

	var/list/defense_lines = list()
	var/defense_summary = "没有可判定的近战来招。"
	if(incoming)
		defense_summary = "化解 [defended] / [incoming]（[round(100 * defended / incoming, 0.1)]%）"
		defense_lines += "化解率 × 40，被命中 [taken] 次，扣 [round(40 - defense, 0.1)] 分。"
		defense_lines += "招架 [parries] 次、闪避 [dodges] 次、架反 [clashes] 次、盾护 [guards] 次、脱离攻击范围 [escapes] 次。"
		if(taken)
			var/absorbed = 0
			for(var/entry in fight.recap_armor_blocks)
				absorbed += fight.recap_armor_blocks[entry]
			var/list/locations = list()
			var/list/zones = defense_zones()
			for(var/zone in zones)
				locations += "[zone] [zones[zone]] 次"
			defense_lines += "受击部位　[length(locations) ? jointext(locations, "、") : "未记录"]。全场普攻确认受伤 [fight.recap_damaging_attacks] 次，护甲完全吸收 [absorbed] 次。护甲吸收仍计为被命中。"
		if(length(recent_hits))
			defense_lines += "最近 [length(recent_hits)] 次受击（从开战算起）　[jointext(recent_hits, "、")]。"
	if(casts)
		defense_lines += cast_note
	if(length(fight.recap_layer_hits))
		var/most_worn = most_frequent(fight.recap_layer_hits)
		defense_lines += "你的[most_worn]承受了 [fight.recap_layer_hits[most_worn]] 次装备损耗。人偶全场击坏护甲 [fight.recap_armor_broken] 件，击破后同部位实伤 [fight.recap_after_break_damage] 次。"
	if(length(fight.ring_wave_results))
		var/list/waves = list()
		for(var/key in fight.ring_wave_results)
			waves += "[key] [fight.ring_wave_results[key]] 次"
		defense_lines += "人偶巨剑环扫　[jointext(waves, "、")]。"
	sections += list(score_section("防守", incoming ? defense : null, 40, defense_summary, defense_lines))

	var/list/stamina_lines = list("每次力竭扣约 6.67 分，三次扣满 20 分。本场扣 [round(20 - endurance, 0.1)] 分。")
	if(player_exhaustions)
		stamina_lines += "力竭时间[player_exhaustions > 3 ? "（仅列前三次）" : ""]　[jointext(exhaustion_times, "、")]。等待体力开始恢复时被普攻命中 [hits_while_exhausted] 次。"
	if(player_swings)
		stamina_lines += "剩余体力不超过 25% 时出手 [tired_swings] 次，命中 [tired_hits] 次。其余 [player_swings - tired_swings] 次出手，命中 [player_hits - tired_hits] 次。"
	sections += list(score_section("体力管理", endurance, 20, "力竭 [player_exhaustions] 次", stamina_lines))
	report["tips"] = training_tips(incoming, defended, attack, defense, endurance, casts, cast_hits)
	return report

/datum/z121_practice_round/combat_dummy/proc/score_section(title, points, max_points, summary, list/details)
	return list("title" = title, "points" = isnull(points) ? null : round(points, 0.1), "maxPoints" = max_points, "summary" = summary, "details" = details)

// 保留失分最多的两项。护甲和战技只用于挑选练习，不改动技术得分。
/datum/z121_practice_round/combat_dummy/proc/training_tips(incoming, defended, attack, defense, endurance, casts, cast_hits)
	var/list/options = list()
	var/missed = player_swings - player_hits
	var/taken = incoming - defended
	if(missed)
		var/title = "先稳住命中率"
		var/evidence = "你的 [player_swings] 次出手有 [missed] 次未命中。"
		var/practice = "先练单次出手。等人偶收招、确认双方距离后再动手，观察这一击的结果再决定是否追击。"
		var/main_reason = most_frequent(misses)
		if(main_reason == "parry")
			title = "错开人偶的招架"
			evidence += "其中 [misses[main_reason]] 次被招架。"
			practice = "被招架后先停一拍，留意人偶的反击。化解反击后再回一招，避免按相同节奏连攻。"
		else if(main_reason == "dodge")
			title = "等人偶闪避后再出手"
			evidence += "其中 [misses[main_reason]] 次被闪避。"
			practice = "先用单次快攻试探。人偶闪避后，重新确认它的位置和攻击距离，再决定是否补第二击。"
		else if(main_reason == "unreachable")
			title = "按站姿调整攻击部位"
			evidence += "其中 [misses[main_reason]] 次够不到所选部位。"
			practice = "双方有人倒地或起身时重新选择部位。看到够不到的提示后，先调整站位再出手。"
		else if(main_reason == "miss")
			title = "失准后先稳住节奏"
			evidence += "其中 [misses[main_reason]] 次触发了随机失准。"
			practice = "遇到失准先看人偶是否反击，等它收招后再试一次，别急着连续补招。"
		options += list(training_tip(40 - attack, title, evidence, practice, "同样出手 [player_swings] 次，若命中 [player_hits + 1] 次，进攻可得 [round(40 * (player_hits + 1) / player_swings, 0.1)] / 40 分。"))

	if(taken)
		var/title = "先化解，再还击"
		var/evidence = "人偶的 [incoming] 次有效来招中有 [taken] 次击中了你。"
		var/practice = "先留出一轮专心防守。看到人偶起手时，试着退出攻击范围，等它收招后再靠近。"
		var/list/zones = defense_zones()
		if(counter_hits)
			title = "出手后防住反击"
			evidence += "其中 [counter_hits] 次来自反击。"
			practice = "每次出手后先暂停追击，观察人偶是否立即还手。先化解来招，再接下一次进攻。"
		else if(length(zones))
			var/zone = most_frequent(zones)
			evidence += "你的[zone]被命中 [zones[zone]] 次。"
			practice = "先练一次只防不攻，留意人偶的起手。试着在来招落下前退开，再看复盘中[zone]的受击次数有无下降。"
		options += list(training_tip(40 - defense, title, evidence, practice, "同样面对 [incoming] 次来招，若化解 [defended + 1] 次，防守可得 [round(40 * (defended + 1) / incoming, 0.1)] / 40 分。"))

	if(player_exhaustions)
		var/evidence = "本场共力竭 [player_exhaustions] 次，首次出现在 [exhaustion_times[1]]。"
		if(hits_while_exhausted)
			evidence += "等待回气时被命中 [hits_while_exhausted] 次。"
		else if(tired_swings)
			evidence += "体力只剩四分之一或更少时仍出手 [tired_swings] 次。"
		var/goal = player_exhaustions == 1 ? "下场保持零力竭，拿满体力管理的 20 分。" : "下一场把力竭次数降到 [min(2, player_exhaustions - 1)] 次以内。"
		options += list(training_tip(20 - endurance, "为防守留出体力", evidence, "剩余体力降到四分之一时先停下连攻，改为步行拉开距离。等体力恢复到一半再接近。", goal))

	if(player_absorbed)
		var/zone = most_frequent(absorbed_zones)
		var/evidence = "[player_hits] 次命中有 [player_absorbed] 次被护甲完全吸收。命中[parse_zone(zone)]的 [hit_zones[zone]] 次里，有 [absorbed_zones[zone]] 次被完全吸收。"
		options += list(training_tip(40 * player_absorbed / player_swings, "换个落点试探护甲", evidence, "在相同距离下，换一个人偶护甲覆盖较少的部位试一击，对照复盘中的命中部位与吸收次数。", "同样命中 [player_hits] 次，完全吸收不超过 [player_absorbed - 1] 次。"))
	if(cast_hits)
		options += list(training_tip(10 * cast_hits / max(1, casts), "看清战技预警", "人偶的 [casts] 次进攻战技有 [cast_hits] 次命中了你。多段战技按一次施放统计。", "看到地面预警就先停下追击，移出标记范围。等最后一段结束后再回到近战距离。", "再遇到 [casts] 次战技时，最多被命中 [cast_hits - 1] 次。"))

	// 样本不足或分项满分时，用本场确实发生的动作安排下一轮练习。
	if(!player_swings)
		options += list(training_tip(0, "补一次还击", "本场你应对了 [incoming] 次来招，没有发起近战普攻。", "下轮先观察人偶收招的时机，再靠近试一次单击。", "完成至少 1 次可计分的近战出手。"))
	if(!incoming)
		options += list(training_tip(0, "留出练习防守的机会", "你出手 [player_swings] 次，还没有可计分的来招。", "下次在第一轮出手后暂停追击，等人偶出招，再尝试招架、闪避或退开。", "成功化解至少 1 次来招。"))
	if(length(options) < 2 && defended && !player_swings)
		options += list(training_tip(0, "练习连续化解", "你化解了全部 [defended] 次来招。", "化解第一击后观察人偶有没有第二次出手，等连招结束再靠近。", "连续化解两次近战来招。"))
	else if(length(options) < 2 && defended)
		options += list(training_tip(0, "练习防守后的衔接", "本场你化解了 [incoming] 次来招中的 [defended] 次。", "把一次化解和一次回击连起来。先观察双方距离，距离合适再还击。", "在一次成功化解后，回击并命中 1 次。"))
	if(length(options) < 2 && player_hits)
		options += list(training_tip(0, "保持出手稳定", "你出手 [player_swings] 次，命中 [player_hits] 次。", "保持当前配置，每次命中后重新拉开距离，再从新位置发起下一次进攻。", "连续两次出手都命中，并且不力竭。"))

	var/list/tips = list()
	while(length(tips) < 2 && length(options))
		var/list/best = options[1]
		for(var/list/option as anything in options)
			if(option["priority"] > best["priority"])
				best = option
		options -= list(best)
		best -= "priority"
		tips += list(best)
	return tips

/datum/z121_practice_round/combat_dummy/proc/training_tip(priority, title, evidence, practice, goal)
	return list("priority" = priority, "title" = title, "evidence" = evidence, "practice" = practice, "goal" = goal)

/datum/z121_practice_round/combat_dummy/proc/most_frequent(list/counts)
	var/best
	for(var/key in counts)
		if(!best || counts[key] > counts[best])
			best = key
	return best

// 聊天与面板共用同一份数据，动态部位名称仅在写入聊天时转义。
/datum/z121_practice_round/combat_dummy/proc/chat_report(list/report)
	var/list/lines = list("<b>[html_encode(report["title"])]</b>　[html_encode(report["outcome"])]　用时 [report["duration"]]")
	var/list/habits = list()
	if(length(report["habits"]))
		habits += "<b>攻击习惯分析</b>"
		for(var/entry in report["habits"])
			habits += html_encode(entry)
	if(isnull(report["score"]))
		lines += report["note"]
		lines += habits
		if(report["recovery"])
			lines += report["recovery"]
		return jointext(lines, "<br>")
	lines += "<b>综合评分 [report["score"]] / 100　[report["grade"]]</b>　[report["note"]]"
	for(var/list/section as anything in report["sections"])
		var/points = isnull(section["points"]) ? "未计分" : "[section["points"]] / [section["maxPoints"]]"
		lines += "[section["title"]] [points]　[section["summary"]]"
		if(length(section["details"]))
			lines += "　[html_encode(jointext(section["details"], "　"))]"
	lines += habits
	var/index = 0
	for(var/list/tip as anything in report["tips"])
		index++
		lines += "<b>建议 [index] · [tip["title"]]</b>　[html_encode(tip["evidence"])]"
		lines += "[html_encode(tip["practice"])]　<b>目标</b>　[html_encode(tip["goal"])]"
	if(report["recovery"])
		lines += report["recovery"]
	lines += "可在战斗人偶的「上场复盘」中再次查看。"
	return jointext(lines, "<br>")
