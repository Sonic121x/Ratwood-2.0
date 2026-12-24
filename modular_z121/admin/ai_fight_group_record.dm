/datum/z121_fight_foe
	var/joined_at
	var/engaged_at
	var/engaged_time = 0
	var/incoming = 0
	var/behind = FALSE
	var/received = 0
	var/hurt = 0
	var/strikes = 0
	var/hits = 0
	var/damaging = 0
	var/disabled_strikes = 0
	var/disabled_hits = 0
	var/disabled_damaging = 0
	var/replies = 0
	var/switches = 0
	var/awaiting_followup = FALSE
	var/followups = 0
	var/followup_hits = 0
	var/followup_damage = 0
	var/area_hits = 0
	var/special_received = 0
	var/back_hits = 0
	var/defended = 0
	var/last_contact_at
	var/damage_mark
	var/last_cast

/datum/z121_ai_fight
	var/group_peak = 1
	var/group_since
	var/group_elapsed = 0
	var/group_switches = 0
	var/list/group_reasons = list()
	var/group_moves = 0
	var/flanked_now = FALSE
	var/group_trapped = 0
	var/group_escaped = 0
	var/group_defenses = 0
	var/group_area_hits = 0
	var/group_cast_start
	var/group_covered = 0
	var/list/group_cast_victims = list()
	var/list/group_cast_coverage = list()

/datum/z121_ai_fight/proc/foe_label(mob/living/target)
	var/datum/z121_fight_foe/entry = foe_entry(target)
	return entry ? "对手[entry.number]" : "未记录"

/datum/z121_fight_foe/proc/update_contact_time()
	if(seen_now && isnull(engaged_at))
		engaged_at = world.time
	else if(!seen_now && !isnull(engaged_at))
		engaged_time += world.time - engaged_at
		engaged_at = null

/datum/z121_ai_fight/proc/update_group_contact()
	group_visible_count = length(visible_threats)
	group_peak = max(group_peak, group_visible_count)
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		entry.update_contact_time()
	if(group_visible_count > 1 && isnull(group_since))
		group_since = world.time
		dummy_record?.event("多人交战", "同时看到 [group_visible_count] 名对手")
	else if(group_visible_count < 2 && !isnull(group_since))
		group_elapsed += world.time - group_since
		group_since = null
	var/list/current = list()
	group_exposure(fighter.loc, current)
	if(current["flanked"] && !flanked_now)
		flanked_now = TRUE
		group_trapped++
		dummy_record?.event("受到夹击")
	else if(!current["flanked"] && flanked_now)
		flanked_now = FALSE
		if(group_visible_count > 1 && current["count"] < 2)
			group_escaped++
			dummy_record?.event("脱离夹击")

/datum/z121_melee_attempt
	var/after_switch = FALSE

/datum/z121_ai_fight/proc/group_strike(hit, damaged, is_counter, mob/living/victim, datum/z121_melee_attempt/attempt)
	var/datum/z121_fight_foe/entry = foe_entry(victim)
	if(!entry)
		return
	if(attempt?.after_switch)
		if(entry.number == ranged_focus)
			if(!isnull(hit))
				ranged_count("转火后首击")
				if(hit)
					ranged_count("转火后首击命中")
			if(damaged)
				ranged_count("转火后首击实伤")
		if(!isnull(hit))
			entry.followups++
			if(hit)
				entry.followup_hits++
		if(damaged)
			entry.followup_damage++
	if(!isnull(hit))
		entry.strikes++
		if(hit)
			entry.hits++
		if(is_counter)
			entry.replies++
	if(damaged)
		entry.damaging++
	if(attempt?.disabled_target)
		if(!isnull(hit))
			entry.disabled_strikes++
			if(hit)
				entry.disabled_hits++
		if(damaged)
			entry.disabled_damaging++

/datum/z121_ai_fight/proc/group_defended(mob/living/attacker)
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	if(entry)
		entry.defended++
		if(group_visible_count > 1)
			group_defenses++

/datum/z121_ai_fight/proc/group_received(mob/living/attacker, damaged)
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	if(!entry || isnull(entry.last_swing) || (entry.last_swing != world.time && entry.swing_ends < world.time - world.tick_lag))
		return
	if(damaged)
		if(entry.damage_mark == fighter.z121_damage_generation)
			return
		entry.damage_mark = fighter.z121_damage_generation
		entry.hurt++
		if(entry.last_contact_at == world.time)
			return
	entry.last_contact_at = world.time
	entry.received++
	if(entry.behind)
		entry.back_hits++

/datum/z121_ai_fight/proc/group_wave_coverage(datum/z121_fight_wave/wave)
	if(group_cast_start != wave.cast_at)
		group_cast_start = wave.cast_at
		group_cast_coverage.Cut()
		group_cast_victims.Cut()
	for(var/datum/weakref/ref as anything in wave.area_victims)
		if(!(ref in group_cast_coverage))
			group_cast_coverage += ref
			group_covered++
	if(dummy_record?.cast_event)
		dummy_record.cast_event["实际覆盖人数"] = length(group_cast_coverage)

/datum/z121_ai_fight/proc/group_area_hit(mob/living/victim, datum/z121_fight_wave/wave)
	var/datum/z121_fight_foe/entry = foe_entry(victim)
	if(!entry)
		return
	// 实际命中建立交战资格，单纯出现在范围预览中不能成为失能后的追击依据。
	if(npc_pilot && !entry.retired)
		entry.engaged = TRUE
	if(wave)
		if(entry.last_cast == wave.cast_at)
			return
		entry.last_cast = wave.cast_at
		// 主目标由 record_cast_hit 和实伤回执结算。其他受击者只确认接触，不能推断穿甲。
		var/datum/z121_fight_learning/owner = cast_learning_owner?.resolve()
		if(victim != enemy && owner && owner == primary_foe?.learning && owner.control == control_revision && wave.cast_at == recap_cast_started_at && started_special && group_can_see(victim))
			var/datum/z121_fight_learning/history = learning_for(entry, victim, list())
			history?.note_move(started_special.type, null, cast_learning_weapon, 0.2)
		group_cast_victims |= entry.number
		if(dummy_record?.cast_event)
			dummy_record.cast_event["命中人数"] = length(group_cast_victims)
		group_area_hits++
	entry.area_hits++

/datum/z121_ai_fight/proc/group_metrics()
	var/list/rows = list()
	var/foes = 0
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		if(!duel || entry == primary_foe)
			foes++
		var/seen = entry.engaged_time + (isnull(entry.engaged_at) ? 0 : world.time - entry.engaged_at)
		rows["对手[entry.number]"] = list(
			"参战时间秒" = (entry.joined_at - recap_clock_start) / (1 SECONDS),
			"可见交战秒" = seen / (1 SECONDS), "身份" = duel && entry != primary_foe ? "仅防守" : (entry.selected ? "初始目标" : "交战中加入"),
			"来招" = entry.incoming, "击中AI" = entry.received, "对AI确认实伤" = entry.hurt, "背面命中" = entry.back_hits,
			"AI防守成功" = entry.defended, "切换为主攻" = entry.switches, "AI普攻" = entry.strikes, "AI命中" = entry.hits,
			"切换后首次普攻" = entry.followups, "切换后首击命中" = entry.followup_hits, "切换后首击实伤" = entry.followup_damage,
			"AI普攻实伤" = entry.damaging, "AI普攻反击" = entry.replies, "AI战技命中及顺势劈额外命中" = entry.area_hits,
			"预警命中AI波次" = entry.special_received,
		)
		// 当前对手还没有写回切换记忆。其余对手只读上次接触时已确认的内容。
		var/known = entry == primary_foe ? recognized_species_name : entry.identified
		var/evidence = entry == primary_foe ? species_evidence : entry.species_evidence
		if(known || evidence)
			var/list/contact = rows["对手[entry.number]"]
			contact["最近辨认"] = known ? get_species_display_name(known) : "未知"
			contact["针对依据"] = evidence || "通用策略"
		if(sustained_combat() && (!duel || entry == primary_foe))
			var/list/row = rows["对手[entry.number]"]
			row["可见失能秒"] = z121_dummy_record_seconds(entry.disabled_elapsed, entry.disabled_since)
			row["确认死亡"] = entry.death_recorded ? "是" : "否"
			row["其中失能后普攻"] = entry.disabled_strikes
			row["其中失能后命中"] = entry.disabled_hits
			row["其中失能后实伤"] = entry.disabled_damaging
	return list(
		"敌人总数" = foes, "同时可见峰值" = group_peak, "多人交战秒" = (group_elapsed + (isnull(group_since) ? 0 : world.time - group_since)) / (1 SECONDS),
		"切换目标" = group_switches, "切换原因" = group_reasons, "被夹击" = group_trapped, "脱离夹击" = group_escaped, "调整站位" = group_moves, "多人防守成功" = group_defenses,
		"战技累计覆盖人次" = group_covered, "战技累计命中人次" = group_area_hits, "因误伤风险改用其他招式" = recap_special_skips["范围内有旁人"] || 0,
		"因误伤风险中止" = recap_casts_stopped,
		"开始原因" = combat_trigger,
		"失联搜索秒" = (recap_lost_time + (is_searching() ? world.time - lost_at : 0)) / (1 SECONDS), "各对手战果" = rows,
	)
