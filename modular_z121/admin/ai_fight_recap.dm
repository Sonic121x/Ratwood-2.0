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
	var/feints_attempted = 0
	var/feints_succeeded = 0
	var/last_result
	var/result_streak = 0
	var/last_result_at

/datum/z121_ai_fight/proc/note_attack_result(kind, zone)
	if(kind == last_result && world.time < last_result_at + 8 SECONDS)
		result_streak++
	else
		result_streak = 1
	last_result = kind
	last_result_at = world.time
	recap_results[kind]++
	if(kind == "hit")
		record_feint_followup()
		if(zone && ishuman(enemy))
			recap_hits[parse_zone(zone)]++

/datum/z121_ai_fight/proc/repeated_result(kind)
	return last_result == kind && result_streak >= 2 && world.time < last_result_at + 8 SECONDS

/datum/z121_ai_fight/proc/attack_position_penalty(datum/intent/intent, distance)
	var/penalty = 2 * range_penalty(intent, distance)
	if(distance > 1 && distance == intent.reach && repeated_result("range"))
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
	var/static/list/result_names = list("hit" = "命中", "parry" = "被招架", "dodge" = "被闪避", "range" = "目标脱离射程", "miss" = "落空", "interrupted" = "挥击中断", "unknown" = "结果未确认")
	var/list/results = list()
	for(var/kind in recap_results)
		results[result_names[kind]] = recap_results[kind]
	var/list/lines = list(
		"<b>[duel ? "AI对练复盘" : "AI代打复盘"] · [html_encode(recap_target)]</b>　[html_encode(reason)]",
		"普攻意图：[format_recap_counts(recap_intents)]",
		"普攻右键意图：[format_recap_counts(recap_attack_modes)]",
		"普攻结果：[format_recap_counts(results)]",
		"护甲完全吸收（已计入命中）：[format_recap_counts(recap_armor_blocks)]",
	)
	if(ishuman(enemy))
		lines += "普攻瞄准：[format_recap_counts(recap_aim)]"
		lines += "普攻实际命中：[format_recap_counts(recap_hits)]"
		lines += "武器战技实际命中：[format_recap_counts(recap_special_hits)]"
	lines += "收招与破架：识别 [recap_counter_windows] 次机会，其中 [recap_counter_attacked] 次发起普攻反击，[recap_counter_wounded] 次确认造成伤害。"
	lines += "佯攻：发动 [feints_attempted] 次，制造破绽 [feints_succeeded] 次，其中 [feints_converted] 次接上攻击，破绽期间共命中 [feint_followup_hits] 次。"
	lines += warning_recap_lines()
	return jointext(lines, "<br>")

// 在原生战技已经选定受击人和部位时登记。重击的后续段、鞭缠的随机左右脚都按各自结算计数。
/datum/special_intent/proc/z121_record_special_impact(mob/living/victim, zone)
	if(!istype(iparent, /obj/item/rogueweapon))
		return FALSE
	victim?.z121_combat_ai?.record_incoming_special_hit(src)
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	if(!session || session.fighter != howner || session.enemy != victim || session.started_special != src)
		return FALSE
	if(!ishuman(victim))
		// 非人形回到 attacked_by，仍可能因武器威力过低等原因直接返回。
		if(session.own_feint_active() || session.consuming_feint_special == src)
			session.consuming_feint_special = src
			RegisterSignal(victim, COMSIG_MOB_APPLY_DAMGE, PROC_REF(z121_confirm_special_damage))
			return TRUE
		return FALSE
	session.record_feint_followup(src)
	if(zone)
		var/obj/item/bodypart/part = victim.get_bodypart(zone)
		var/hit_area = part ? parse_zone(zone, part) : "部位未确认"
		session.recap_special_hits["[name]·[hit_area]"]++
	return FALSE

/datum/special_intent/proc/z121_confirm_special_damage(mob/living/victim, damage, damagetype)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	var/obj/item/weapon = iparent
	if(damage > 0 && damagetype == weapon?.damtype && session && session.fighter == howner && session.enemy == victim && session.started_special == src)
		session.record_feint_followup(src)
		UnregisterSignal(victim, COMSIG_MOB_APPLY_DAMGE)

// 各具体招式调用同一原生伤害过程；保留其所有参数及返回值，不重写伤害结算。
#define Z121_RECAP_WEAPON_HIT(path) \
path/apply_generic_weapon_damage(mob/living/target, dam, d_type, zone, bclass, no_pen = FALSE, full_pen = FALSE) { \
	var/watching = z121_record_special_impact(target, zone); \
	. = ..(); \
	if(watching) { \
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
