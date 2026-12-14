// 本场高频招架与选区反馈。统计只从原生出手、部位和伤害回执更新。
/datum/z121_ai_fight
	var/datum/z121_intent_recap/parry_strikes = new
	var/datum/z121_intent_recap/parry_casts = new
	var/datum/z121_intent_recap/parry_shift_strikes = new
	var/datum/z121_intent_recap/parry_hold_strikes = new
	var/datum/z121_intent_recap/contact_shift_strikes = new
	var/datum/z121_intent_recap/pressure_feint_strikes = new
	var/planned_parry_shift = FALSE
	var/planned_parry_hold = FALSE
	var/planned_contact_shift = FALSE
	var/datum/z121_intent_recap/hobble_followups = new
	var/datum/weakref/confirmed_hobble
	var/hobble_pending = FALSE
	var/recap_hobbles = 0
	var/recap_leg_hits = 0
	var/recap_slowed = 0
	var/list/recap_feint_skips = list()
	var/list/recap_skill_levels = list()
	var/list/recap_zone_results = list()
	var/list/recap_damage_plans = list()
	var/planned_feint_skip
	var/cast_feint_skip
	var/planned_strike_kind
	var/planned_follow_kind

/datum/z121_melee_attempt
	var/after_parries = FALSE
	var/strike_kind
	var/follow_kind
	var/datum/z121_intent_recap/zone_stats

/datum/z121_ai_fight/proc/can_pressure_parry()
	return frequent_defense_intent("parry") && !confirmed_parry_break()

/datum/z121_ai_fight/proc/secure_strike(list/plan)
	return counter_strike_reliable(plan) && !plan["parry_risk"]

// 出手后原生信号会重置换角标记。这里保存选择时的状态，取消蓄力或施放失败不计入复盘。
/datum/z121_ai_fight/proc/snapshot_pressure_options()
	planned_parry_shift = parry_shift && fighter.loc == parry_step_tile
	planned_parry_hold = parry_hold_tile && fighter.loc == parry_hold_tile
	planned_contact_shift = planned_parry_shift && contact_shift && get_dist(fighter, enemy) == 1
	planned_shield_skip = skipped_shield_strike()

/datum/z121_ai_fight/proc/add_parry_followup_stats(list/stats)
	if(fighter.dualwield_processing)
		return
	if(planned_parry_shift)
		stats += parry_shift_strikes
	else if(planned_parry_hold)
		stats += parry_hold_strikes
	if(planned_contact_shift)
		stats += contact_shift_strikes
	if(pressure_feint_effect && pressure_feint_effect == own_feint_effect && own_feint_active())
		stats += pressure_feint_strikes
	if(planned_shield_skip)
		if(!recap_shield_skips[planned_shield_skip])
			recap_shield_skips[planned_shield_skip] = new /datum/z121_intent_recap
		stats += recap_shield_skips[planned_shield_skip]

// 普通收招也可主动破防。后招所需的共享冷却属于佯攻之后，不能在佯攻之前主动等待。
/datum/z121_ai_fight/proc/try_counter_feint(list/direct, reserve, datum/z121_counter_window/window)
	if(dummy_level || window != counter_window || window.wait_until || direct?["try_sidestep"] || direct?["stationary_special"] || !fighter.Adjacent(enemy))
		return FALSE
	var/list/feint = feint_plan(direct, reserve)
	if(!feint || (direct && !direct["preparing"] && best_attack_plan(list(direct, feint)) != feint))
		return FALSE
	window.miss_reason = "改用佯攻"
	remember_attack_choice(feint, direct && !direct["preparing"] ? list(direct, feint) : list(feint))
	if(try_offensive_feint())
		if(!QDELETED(src) && window == counter_window)
			give_up_counter_for_chase(TRUE)
		return TRUE
	return QDELETED(src) || !validate() || evading || warned_turfs[fighter.loc]

/datum/z121_ai_fight/proc/hobble_confirmed()
	var/datum/status_effect/effect = confirmed_hobble?.resolve()
	return effect && effect.owner == enemy && enemy.has_status_effect(/datum/status_effect/debuff/hobbled) == effect

/datum/z121_ai_fight/proc/record_aim_hit(datum/z121_melee_attempt/attempt, zone)
	if(attempt.species_active && check_zone(zone) == BODY_ZONE_HEAD)
		attempt.species_head_hit = TRUE
		recap_head_hits++
		if(attempt.species_weak)
			recap_head_weak.results["hit"]++
	if(attempt.zone_stats && zone != attempt.aimed_zone)
		attempt.zone_stats.results["offset"]++
	var/datum/intent/effect/hobble/hit = outcome_intent
	if(!istype(hit) || !(zone in hit.target_parts))
		return
	recap_leg_hits++
	if(!hobble_pending)
		return
	var/datum/status_effect/effect = enemy.has_status_effect(/datum/status_effect/debuff/hobbled)
	if(effect && effect.owner == enemy)
		confirmed_hobble = WEAKREF(effect)
		recap_slowed++

/datum/z121_ai_fight/proc/record_aim_absorbed(datum/z121_melee_attempt/attempt)
	if(attempt.zone_stats)
		attempt.zone_stats.results["absorbed"]++

/datum/z121_ai_fight/proc/strike_kind(chance, wear)
	if(isnull(chance))
		return
	if(chance >= 50)
		return "稳定实伤"
	if(chance > 0)
		return "弱点攻击"
	if(wear > 0)
		return "纯磨甲"

// 双持各用本击的落区概率，后手不因首击刚遭招架就被追记为调整后的出手。
/datum/z121_ai_fight/proc/add_strike_stats(list/stats, datum/z121_melee_attempt/attempt, datum/intent/intent)
	if(attempt.after_parries)
		stats += parry_strikes
	if(istype(intent, /datum/intent/effect/hobble))
		recap_hobbles++
	else if(hobble_confirmed())
		stats += hobble_followups
	if(attempt.strike_kind)
		if(!recap_damage_plans[attempt.strike_kind])
			recap_damage_plans[attempt.strike_kind] = new /datum/z121_intent_recap
		stats += recap_damage_plans[attempt.strike_kind]
	if(ishuman(enemy) && attempt.aimed_zone)
		if(!recap_zone_results[attempt.aimed_zone])
			recap_zone_results[attempt.aimed_zone] = new /datum/z121_intent_recap
		attempt.zone_stats = recap_zone_results[attempt.aimed_zone]
		stats += attempt.zone_stats

/datum/z121_ai_fight/proc/special_skill_label(datum/special_intent/special, obj/item/weapon)
	var/path = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(!path)
		return
	var/datum/skill/skill = GetSkillRef(path)
	var/level = fighter.get_skill_level(path)
	var/label = "[special.name]·[skill.name] [level]/[SKILL_LEVEL_JOURNEYMAN] 级"
	if(skill.abstract_type == /datum/skill/combat && fighter.has_status_effect(/datum/status_effect/rust))
		label += "（锈蚀减益，基础 [z121_role_skill_base(fighter, path)] 级）"
	return label

/datum/z121_ai_fight/proc/note_skill_level(obj/item/weapon, datum/special_intent/special)
	if(!special)
		special = held_special(weapon)
	if(special)
		var/label = special_skill_label(special, weapon)
		if(label)
			recap_skill_levels |= html_encode(label)

/datum/z121_ai_fight/proc/pressure_details(list/plan)
	var/detail = ""
	if(!isnull(plan["body_chance"]))
		detail += "　选区穿透机会 [round(plan["body_chance"], 0.1)]%"
	if(!isnull(plan["wear_value"]))
		detail += "　耗甲系数 [round(plan["wear_value"], 0.01)]"
	if(plan["hobble_value"])
		detail += "　命中腿部 [round(plan["hobble_chance"], 0.1)]%"
	var/datum/intent/intent = plan["intent"]
	if(plan["feint"])
		detail += "　按佯攻成功估算"
	else if(intent)
		if(plan["parry_risk"])
			detail += "　频繁被招架"
		else if(confirmed_parry_break(plan["windup"] + plan["start_delay"]))
			detail += "　已确认破防"
		else
			detail += intent.parriable_intent ? "　可被招架" : "　不可招架"
	var/reason = feint_skip_reason(plan)
	if(reason)
		detail += "　未用佯攻（[html_encode(reason)]）"
	return detail

/datum/z121_ai_fight/proc/parry_recap()
	var/list/lines = list(
		"反招架　普攻[parry_strikes.attack_summary()]，战技[parry_casts.attack_summary()]。",
		parry_adjustment_recap(),
		"贴身反招架　侧移 [recap_contact_shifts] 次，原落点接招[contact_shift_strikes.attack_summary()]。频繁被招架后佯攻 [recap_pressure_feints] 次，制造破绽 [recap_pressure_openings] 次，破绽中[pressure_feint_strikes.attack_summary()]。",
		"主动破防　补近 [recap_feint_steps] 次，补近后发动佯攻 [recap_step_feints] 次。实际出招时未用佯攻　[format_recap_counts(recap_feint_skips)]",
	)
	if(length(recap_skill_levels))
		lines += "自身战技熟练度（出手时有效等级/要求等级）　[jointext(recap_skill_levels, "、")]"
	if(recap_hobbles)
		lines += "绊足打击　出手 [recap_hobbles] 次，命中腿部 [recap_leg_hits] 次，确认减速 [recap_slowed] 次，减速期间追击[hobble_followups.attack_summary()]。"
	for(var/kind in recap_damage_plans)
		var/datum/z121_intent_recap/entry = recap_damage_plans[kind]
		lines += "预期·[kind]　[entry.attack_summary()]。"
	for(var/zone in recap_zone_results)
		var/datum/z121_intent_recap/entry = recap_zone_results[zone]
		var/offsets = entry.results["offset"] || 0
		lines += "瞄准[html_encode(parse_zone(zone))]　出手 [entry.attempts]，命中原部位 [(entry.results["hit"] || 0) - offsets]，偏移 [offsets]，实伤 [entry.damaging_hits]，护甲完全吸收 [entry.results["absorbed"] || 0]。"
	return lines
