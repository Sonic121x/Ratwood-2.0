/client/var/z121_last_fight_recap

/client/proc/z121_ai_fight_recap()
	set name = "AI代打复盘"
	set category = "MOD"
	set desc = "查看本次连接最近一场结束的代打。"
	if(check_rights_for(src, R_ADMIN))
		to_chat(src, z121_last_fight_recap || span_notice("还没有已结束的代打记录。"))

/datum/z121_ai_fight
	var/recap_target
	var/list/recap_intents = list()
	var/list/recap_attack_modes = list()
	var/list/recap_aim = list()
	var/list/recap_hits = list()
	var/list/recap_special_hits = list()
	var/list/recap_results = list()
	var/recap_damaging_attacks = 0
	var/recap_main_damage = 0
	var/recap_side_damage = 0
	var/recap_pressure_swaps = 0
	var/recap_paired_attacks = 0
	var/recap_double_hits = 0
	var/recap_shield_pressure = 0
	var/recap_armor_focus = 0
	var/switched_cast = FALSE
	var/switched_strike = FALSE
	var/datum/weakref/planned_pressure_gear
	var/recap_offensive_casts = 0
	var/recap_casts_on_target = 0
	var/list/recap_parry_responses = list()
	var/list/recap_special_skips = list()
	var/list/special_evaluation
	var/planned_special_skip
	var/cast_after_parries = FALSE
	var/recap_unsafe_attacks = 0
	var/recap_intercepts = 0
	var/recap_wave_turns = 0
	var/list/recap_counter_methods = list("立即" = 0, "补步" = 0, "等待" = 0)
	var/list/recap_counter_actions = list("主手" = 0, "副手" = 0, "战技" = 0)
	var/list/recap_counter_misses = list()
	var/recap_counter_hits = 0
	var/datum/special_intent/unhit_cast
	var/datum/z121_counter_window/cast_counter_window
	var/recap_cast_started_at
	var/cast_pending = FALSE
	var/feints_attempted = 0
	var/feints_succeeded = 0

/datum/z121_melee_attempt
	var/side_hand = FALSE
	var/paired_first_hit = FALSE

// 换手后按接管时的左右手归类，原生第三击不会把两次伤害都记给主手。
/datum/z121_ai_fight/proc/record_pressure_damage(datum/z121_melee_attempt/attempt)
	if(attempt.side_hand)
		recap_side_damage++
	else
		recap_main_damage++
	record_guard_followup(attempt.started_at)

/datum/z121_ai_fight/proc/clear_pressure_plan()
	switched_strike = FALSE
	planned_pressure_gear = null
	planned_special_skip = null

// 只读取同一拍、同一件武器的即时评估。候选地格、佯攻后招、蓄力取消均不累计。
/datum/z121_ai_fight/proc/current_special_skip()
	if(!special_evaluation || special_evaluation["at"] != world.time || special_evaluation["weapon"] != REF(fighter.get_active_held_item()))
		return
	if(recap_unsafe_attacks > special_evaluation["unsafe"])
		return "收招风险高"
	return special_evaluation["reason"]

/datum/z121_ai_fight/proc/record_parry_response(action)
	if(frequent_parry_intent())
		recap_parry_responses[action]++

/datum/z121_ai_fight/proc/track_pressure_plan(list/plan)
	clear_pressure_plan()
	planned_special_skip = current_special_skip()
	switched_strike = plan?["switch_hand"]
	var/obj/item/gear
	if(plan?["shield_pressure"])
		gear = pressure_shield()
	else if(plan?["focus"])
		gear = focus_armor()
	if(gear)
		planned_pressure_gear = WEAKREF(gear)

// 只在真实出手信号里登记，取消蓄力、选招或主动换手失败都不算一次攻击。
/datum/z121_ai_fight/proc/record_pressure_strike()
	if(planned_special_skip)
		recap_special_skips[planned_special_skip]++
	if(switched_strike)
		recap_pressure_swaps++
	var/obj/item/gear = planned_pressure_gear?.resolve()
	if(gear && gear.loc == enemy && !gear.obj_broken && world.time < pressure_until && gear == resisting_gear?.resolve())
		if(istype(gear, /obj/item/rogueweapon/shield))
			recap_shield_pressure++
		else
			recap_armor_focus++
	clear_pressure_plan()

/datum/z121_counter_window
	var/hit = FALSE
	var/missed = FALSE

/datum/z121_ai_fight/proc/record_counter_attack(datum/z121_counter_window/window, action)
	if(!window || window.attacked || window.missed)
		return
	window.attacked = TRUE
	mark_counter_feasible(window)
	recap_counter_attacked++
	recap_counter_methods[window.method]++
	recap_counter_actions[action]++
	if(window == counter_window)
		cancel_counter_wake()

/datum/z121_ai_fight/proc/record_counter_hit(datum/z121_counter_window/window)
	if(window?.attacked && !window.hit)
		window.hit = TRUE
		recap_counter_hits++

/datum/z121_ai_fight/proc/finish_counter_recap(datum/z121_counter_window/window)
	if(!window || window.attacked || window.missed)
		return
	// 原生 do_after 返回前窗口可能已关闭。等到确定施放成败后再统计，避免同一机会既出手又错失。
	if(cast_pending && cast_counter_window == window)
		return
	window.missed = TRUE
	recap_counter_misses[window.miss_reason]++

/datum/z121_ai_fight/proc/note_attack_result(kind, zone)
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	attempt.result = kind
	recap_results[kind]++
	if(kind == "hit")
		if(attempt.paired_first_hit)
			recap_double_hits++
		record_counter_hit(attempt.counter_window)
		record_feint_followup()
		if(zone && ishuman(enemy))
			recap_hits[parse_zone(zone)]++

/datum/z121_ai_fight/proc/attack_position_penalty(datum/intent/intent, distance)
	var/penalty = 2 * range_penalty(intent, distance)
	if(distance > 1 && distance == intent.reach && recent_resistance(intent.masteritem, distance) == "range")
		penalty += 2
	return penalty

/datum/z121_ai_fight/proc/format_recap_counts(list/counts)
	if(!length(counts))
		return "无"
	var/list/entries = list()
	for(var/label in counts)
		entries += "[html_encode(label)] × [counts[label]]"
	return jointext(entries, "、")

/datum/z121_ai_fight/proc/build_recap(reason)
	// 会话在持续施放中结束时，没有原生成功回执或命中的动作仍是未出手。
	if(cast_pending)
		finish_offensive_cast(unhit_cast, FALSE)
	finish_counter_recap(counter_window)
	var/static/list/result_names = list("hit" = "命中", "parry" = "被招架", "dodge" = "被闪避", "range" = "目标脱离射程", "miss" = "落空", "interrupted" = "挥击中断", "unknown" = "结果未确认")
	var/list/results = list()
	for(var/kind in recap_results)
		results[result_names[kind]] = recap_results[kind]
	var/list/lines = list(
		"<b>[duel ? "AI对练复盘" : "AI代打复盘"] · [html_encode(recap_target)]</b>　[html_encode(reason)]",
		"普攻意图：[format_recap_counts(recap_intents)]",
		"普攻时的右键姿态（仅记录所选姿态）　[format_recap_counts(recap_attack_modes)]",
		"普攻结果：[format_recap_counts(results)]",
		"普攻确认造成伤害 [recap_damaging_attacks] 次，按开战时的手位统计，主手 [recap_main_damage] 次，副手 [recap_side_damage] 次。",
		"双持　主动换手出招 [recap_pressure_swaps] 次，双重打击 [recap_paired_attacks] 次，两击均命中 [recap_double_hits] 次。",
		"护甲完全吸收（已计入命中）：[format_recap_counts(recap_armor_blocks)]",
		"进攻战技施放 [recap_offensive_casts] 次，其中 [recap_casts_on_target] 次命中锁定目标。",
		"普攻或佯攻出手时放弃当前手战技的原因　[format_recap_counts(recap_special_skips)]",
		"频繁被招架后的实际出招　[format_recap_counts(recap_parry_responses)]",
		"走位与反制：放弃高风险战技 [recap_unsafe_attacks] 次，成功截步 [recap_intercepts] 次，多段战技结算后额外决策 [recap_wave_turns] 次。",
	)
	lines += timing_recap_lines()
	if(ishuman(enemy))
		lines += "破架　踢击破架 [recap_guard_kicks] 次，佯攻破架 [recap_guard_feints] 次，破架后有效追击 [recap_guard_followups] 次。"
		lines += "破盾　被盾牌招架 [recap_shield_parries] 次，主动耗盾 [recap_shield_pressure] 次，确认击坏盾牌 [recap_shields_broken] 面。"
		lines += "破甲　集中破甲 [recap_armor_focus] 次，损耗护甲 [recap_armor_damaged] 次，击坏护甲 [recap_armor_broken] 件，破甲后造成伤害 [recap_after_break_damage] 次。"
		lines += "普攻瞄准：[format_recap_counts(recap_aim)]"
		lines += "普攻实际命中：[format_recap_counts(recap_hits)]"
		lines += "武器战技实际命中：[format_recap_counts(recap_special_hits)]"
	lines += "<b>反击</b>　识别 [recap_counter_windows] 次收招或破绽，出手 [recap_counter_attacked] 次，命中锁定目标 [recap_counter_hits] 次，其中普攻确认造成伤害 [recap_counter_wounded] 次。"
	lines += "出手时机：[format_recap_counts(recap_counter_methods)]。反击方式：[format_recap_counts(recap_counter_actions)]。"
	lines += "未出手 [recap_counter_windows - recap_counter_attacked] 次，原因包括 [format_recap_counts(recap_counter_misses)]。"
	lines += "佯攻　实际发动 [feints_attempted] 次，制造破绽 [feints_succeeded] 次，其中 [feints_converted] 次接上攻击，破绽期间共命中 [feint_followup_hits] 次。"
	lines += warning_recap_lines()
	return jointext(lines, "<br>")

// 战技共用冷却。同一招的各波沿用同一个实例，直到首次命中或下一次施放。
/datum/z121_ai_fight/proc/begin_offensive_cast(datum/special_intent/special)
	unhit_cast = special
	cast_after_parries = !!frequent_parry_intent()
	recap_cast_started_at = world.time
	cast_counter_window = pending_counter()
	cast_pending = TRUE

/datum/z121_ai_fight/proc/finish_offensive_cast(datum/special_intent/special, succeeded)
	if(!cast_pending || unhit_cast != special)
		return
	cast_pending = FALSE
	if(succeeded)
		recap_offensive_casts++
		if(cast_after_parries)
			recap_parry_responses["战技·[special.name]"]++
		if(switched_cast)
			recap_pressure_swaps++
		record_counter_attack(cast_counter_window, "战技")
	else
		if(cast_counter_window != counter_window)
			finish_counter_recap(cast_counter_window)
		cast_counter_window = null
		unhit_cast = null

/datum/z121_ai_fight/proc/record_cast_hit(datum/special_intent/special)
	if(unhit_cast != special)
		return
	// do_after 成功时，首段可能在原生右键返回前就击倒目标并结束会话。
	finish_offensive_cast(special, TRUE)
	recap_casts_on_target++
	reset_equipment_streak()
	record_counter_hit(cast_counter_window)
	cast_counter_window = null
	unhit_cast = null

// 在原生战技已经选定受击人和部位时登记。重击的后续段、鞭缠的随机左右脚都按各自结算计数。
/datum/special_intent/proc/z121_record_special_impact(mob/living/victim, zone, damage_flag)
	var/weapon_hit = istype(iparent, /obj/item/rogueweapon)
	if(weapon_hit)
		victim?.z121_combat_ai?.record_incoming_special_hit(src)
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	if(!session || session.fighter != howner || session.enemy != victim || session.started_special != src)
		return FALSE
	if(z121_resolving_wave && z121_resolving_wave.cast_at != session.recap_cast_started_at)
		return FALSE
	if(!weapon_hit)
		// 空手上挑等招式会击退目标，但原生武器伤害入口不会结算部位。
		session.record_cast_hit(src)
		return FALSE
	if(!ishuman(victim))
		// 非人形回到 attacked_by，仍可能因武器威力过低等原因直接返回。
		if(session.own_feint_active())
			session.consuming_feint_special = src
		if(session.unhit_cast == src || session.consuming_feint_special == src)
			RegisterSignal(victim, COMSIG_MOB_APPLY_DAMGE, PROC_REF(z121_confirm_special_damage))
			return TRUE
		return FALSE
	session.record_cast_hit(src)
	session.record_feint_followup(src)
	if(zone)
		var/obj/item/bodypart/part = victim.get_bodypart(zone)
		var/hit_area = part ? parse_zone(zone, part) : "部位未确认"
		session.recap_special_hits["[name]·[hit_area]"]++
		return session.begin_cast_impact(iparent, zone, damage_flag)
	return FALSE

/datum/special_intent/proc/z121_confirm_special_damage(mob/living/victim, damage, damagetype)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	var/obj/item/weapon = iparent
	if(damage > 0 && damagetype == weapon?.damtype && session && session.fighter == howner && session.enemy == victim && session.started_special == src)
		session.record_cast_hit(src)
		session.record_feint_followup(src)
		UnregisterSignal(victim, COMSIG_MOB_APPLY_DAMGE)

// 各具体招式调用同一原生伤害过程；保留其所有参数及返回值，不重写伤害结算。
#define Z121_RECAP_WEAPON_HIT(path) \
path/apply_generic_weapon_damage(mob/living/target, dam, d_type, zone, bclass, no_pen = FALSE, full_pen = FALSE) { \
	var/watching = z121_record_special_impact(target, zone, d_type); \
	. = ..(); \
	if(istype(watching, /datum/z121_ai_fight)) { \
		var/datum/z121_ai_fight/observer = watching; \
		if(!QDELETED(observer)) observer.finish_cast_impact(); \
	} else if(watching) { \
		UnregisterSignal(target, COMSIG_MOB_APPLY_DAMGE); \
		var/datum/z121_ai_fight/session = howner?.z121_combat_ai; \
		if(session?.consuming_feint_special == src) session.consuming_feint_special = null; \
	} \
}

Z121_RECAP_WEAPON_HIT(/datum/special_intent/side_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/shin_swipe)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/piercing_lunge)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/ground_smash)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/flail_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/axe_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/whip_coil)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/greatsword_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/greatflail_swing)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/upper_cut)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/polearm_backstep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_volcano_slam)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_sweep_sword)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_blazing_trident)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/martyr_dendor_vine_reap)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/graggar_break_the_ranks)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/arcyne_descent)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/quarterstaff_sweep)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/drakkyrmaw_bite)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/madman_delusion)
Z121_RECAP_WEAPON_HIT(/datum/special_intent/scythe_cone)
#undef Z121_RECAP_WEAPON_HIT
