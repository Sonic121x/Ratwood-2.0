// 归档只读结算完毕的计数。含有角色名、武器自定义名或地图坐标的复盘文字不能进入匿名报告。
/datum/z121_intent_recap/proc/dummy_record_totals()
	return list("出手" = attempts, "命中" = results["hit"] || 0, "确认实伤" = damaging_hits)

// 只复制招式、姿态和选区的汇总，不能将以类型路径为键的原表或其中的 datum 留在记录里。
/proc/z121_dummy_record_breakdown(list/groups, zones = FALSE)
	var/list/summary = list()
	var/static/list/outcomes = list(
		"worn" = "确认磨甲", "broken" = "击坏护甲件数",
		"parry" = "被招架", "clash" = "被架反", "limbguard" = "被盾护", "dodge" = "被闪避",
		"range" = "脱距", "blocked" = "攻击线受阻", "miss" = "落空", "disrupted" = "受击打断",
		"interrupted" = "主动取消", "unknown" = "未确认", "offset" = "落点偏移", "absorbed" = "护甲全吸收",
	)
	for(var/key in groups)
		var/datum/z121_intent_recap/entry = groups[key]
		var/label = zones ? parse_zone(key) : (entry.label || (istext(key) ? key : "未知招式"))
		var/list/row = entry.dummy_record_totals()
		for(var/result in entry.results)
			if(outcomes[result])
				row[outcomes[result]] = entry.results[result]
		// 同名的不同招式按显示名合并，避免覆盖先前的统计。
		var/list/previous = summary[label]
		if(previous)
			for(var/field in row)
				previous[field] += row[field]
		else
			summary[label] = row
	return summary

/proc/z121_dummy_record_seconds(duration, active_since)
	return round((duration + (isnull(active_since) ? 0 : world.time - active_since)) / (1 SECONDS), 0.01)

// 分阶段计数随原始出手回执累积，即使时间线已截断仍可核对。多波战技按施放计。
/datum/z121_dummy_record/proc/empty_phase()
	return list(
		"普攻" = 0, "普攻命中" = 0, "普攻实伤" = 0, "普攻确认磨甲" = 0,
		"进攻战技" = 0, "战技命中" = 0, "战技实伤" = 0, "战技确认磨甲" = 0, "击坏护甲件数" = 0,
	)

/datum/z121_dummy_record/proc/phase_summary()
	for(var/phase in phase_totals)
		var/list/totals = phase_totals[phase]
		totals["普攻命中率（%）"] = totals["普攻"] ? round(totals["普攻命中"] * 100 / totals["普攻"], 0.1) : "无样本"
		totals["战技命中率（%）"] = totals["进攻战技"] ? round(totals["战技命中"] * 100 / totals["进攻战技"], 0.1) : "无样本"
	return phase_totals

/datum/z121_ai_fight/proc/dummy_record_metrics(datum/z121_practice_round/combat_dummy/practice)
	// 架反与盾护可能在原生出手信号前拦截。分母仅补这些前置拦截，双持追加仍按实际两击计。
	var/swings = guard_preemptions
	for(var/intent in recap_intents)
		swings += recap_intents[intent]
	var/hits = recap_results["hit"] || 0
	var/absorbed = 0
	for(var/area_label in recap_armor_blocks)
		absorbed += recap_armor_blocks[area_label]
	var/list/strikes = list(
		"出手" = swings, "命中" = hits,
		"确认实伤" = recap_damaging_attacks, "开场主手实伤" = recap_main_damage, "开场副手实伤" = recap_side_damage,
		"护甲完全吸收（已计入命中）" = absorbed, "全吸收分布" = recap_armor_blocks.Copy(),
		"被招架" = recap_results["parry"] || 0, "被闪避" = recap_results["dodge"] || 0,
		"被架反" = clashes_seen_before + clashes_seen_late + clashes_unseen, "被盾护" = blocked_by_limbguard,
		"其中出手信号前拦截" = guard_preemptions, "脱距" = recap_results["range"] || 0,
		"攻击线受阻" = recap_results["blocked"] || 0, "落空" = recap_results["miss"] || 0,
		"受击打断" = recap_results["disrupted"] || 0, "主动取消" = recap_results["interrupted"] || 0,
		"结果未确认" = recap_results["unknown"] || 0,
		"双持追加" = recap_paired_attacks, "双击均命中" = recap_double_hits, "姿态切换" = recap_mode_changes,
		"切换瞄准部位" = dummy_record.aim_changes,
		"招式" = z121_dummy_record_breakdown(recap_by_intent), "姿态" = z121_dummy_record_breakdown(recap_attack_modes),
		"瞄准" = z121_dummy_record_breakdown(recap_zone_results, TRUE), "实际命中部位" = recap_hits.Copy(),
		"预期收益" = z121_dummy_record_breakdown(recap_damage_plans), "放弃慢招原因" = recap_slow_skips.Copy(),
	)
	strikes[dummy_record.sustained ? "全场命中率（%）" : "命中率（%）"] = swings ? round(hits * 100 / swings, 0.1) : "无样本"
	var/list/defense_counts = list(
		"提前准备防御姿态" = recap_early_guards, "准备后招架成功" = recap_early_parries, "准备后招架未成功" = recap_early_failures,
		"切入防御姿态" = recap_parry_switches,
		"主动架反接住来招" = dummy_record.clashes,
		"盾牌招架" = recap_shield_parried, "主武器招架" = recap_weapon_parried,
		"盾护发动" = recap_shield_started, "盾护生效" = recap_shield_active, "盾护拦截" = recap_shield_blocks,
		"盾护反制" = recap_shield_reprisals, "盾护秒数" = z121_dummy_record_seconds(recap_shield_time, shield_activated_at),
		"护位" = recap_shield_zones.Copy(), "举盾依据" = recap_shield_choices.Copy(), "未举盾原因" = recap_shield_declines.Copy(),
	)
	// 玩家评分专有回执只在建筑场次存在。其他来源不把缺失的数据写成零次。
	if(practice)
		var/list/received = list()
		for(var/zone in practice.hit_zones)
			received[parse_zone(zone)] += practice.hit_zones[zone]
		defense_counts["挑战者普攻出手"] = practice.player_swings
		defense_counts["被命中"] = practice.player_hits
		defense_counts["受击部位"] = received
		defense_counts["自身护甲全吸收"] = practice.player_absorbed
		defense_counts["招架成功"] = practice.misses["parry"] || 0
		defense_counts["闪避成功"] = practice.misses["dodge"] || 0
		defense_counts["招架判定未通过"] = dummy_record.parry_failures
		defense_counts["招架资格不足"] = dummy_record.parry_ineligible
		defense_counts["闪避判定未通过"] = dummy_record.dodge_failures
	// 战技按施放计命中，另列多段回执中的实际落点，不能用落点总数计算命中率。
	var/list/specials = list(
		"进攻施放" = recap_offensive_casts, "命中目标" = recap_casts_on_target, "各段命中部位" = recap_special_hits.Copy(),
		"未成功发动" = dummy_record.failed_casts, "确认实伤" = dummy_record.damaging_casts,
		"旁人进入范围中止后续结算" = recap_casts_stopped, "放弃高风险战技" = recap_unsafe_attacks,
		"未选用原因" = recap_special_skips.Copy(), "确认控制" = recap_skill_controls, "控制后追击" = control_attacks.dummy_record_totals(),
	)
	if(length(recap_shin_choices))
		specials["胫部突刺"] = list("依据" = recap_shin_choices.Copy(), "命中" = recap_shin_hits, "减速" = recap_shin_slows, "易伤" = recap_shin_controls)
	if(recap_axe_casts)
		specials["沉重横扫"] = list("发动" = recap_axe_casts, "中断" = recap_axe_interrupts, "命中" = recap_axe_hits, "定身" = recap_axe_roots, "暴露" = recap_axe_exposures)
	var/list/tactics = list(
		"换手进攻" = recap_pressure_swaps,
		"主动诱招" = recap_bait_attempts, "猜中" = recap_bait_successes, "预测依据和结果" = recap_bait_predictions.Copy(),
		"未诱招原因" = recap_bait_blocks.Copy(), "遭遇诱招" = recap_baits, "中招" = recap_baits_taken, "保护期拦下" = recap_baits_protected,
		"佯攻发动" = feints_attempted, "制造破绽" = feints_succeeded, "接上攻击" = feints_converted,
		"破绽中命中" = feint_followup_hits, "未佯攻原因" = recap_feint_skips.Copy(),
		"看到举架" = guards_seen, "等对方收架" = guard_waits, "踢击破架" = recap_guard_kicks, "佯攻破架" = recap_guard_feints,
		"被盾牌招架" = recap_shield_parries, "主动耗盾" = recap_shield_pressure, "击坏盾牌" = recap_shields_broken,
		"集中破甲" = recap_armor_focus, "损耗护甲" = recap_armor_damaged, "击坏护甲" = recap_armor_broken, "破甲后实伤" = recap_after_break_damage,
		"频繁被招架后的选择" = recap_parry_responses.Copy(), "频繁被闪避后的选择" = recap_dodge_responses.Copy(),
		"精准校准" = refocused_attacks.dummy_record_totals(), "反招架侧移" = recap_parry_steps, "贴身侧移" = recap_contact_shifts,
		"反招架选位" = parry_step_metrics(), "替代招式" = wear_trial_metrics(), "磨甲反馈" = armor_focus_metrics(),
		"观察到对方力竭" = recap_fatigue_seen, "力竭追击" = fatigue_attacks.dummy_record_totals(),
		"同射程抢攻" = recap_duel_rushes, "走位避开来招" = recap_duel_exits, "对方挥空后回击" = recap_duel_replies,
	)
	var/list/counters = list(
		"识别机会" = recap_counter_windows, "可行" = recap_counter_feasible, "转追击" = recap_counter_chases,
		"出手" = recap_counter_attacked, "命中" = recap_counter_hits, "普攻确认实伤" = recap_counter_wounded,
		"出手时机" = recap_counter_methods.Copy(), "出手方式" = recap_counter_actions.Copy(), "错失原因" = recap_counter_misses.Copy(),
	)
	var/list/movement = list(
		"交战节奏" = tempo_metrics(), "撤离续战" = escape_exchange_metrics(),
		"正常交锋" = angle_metrics(), "分阶段移动格数" = movement_phases.Copy(),
		"冲刺避让" = charge_avoidance_metrics(),
		"战斗策略" = pace_metrics(),
		"步行格数" = walked_steps, "跑步格数" = ran_steps, "调整攻击距离" = contact_steps, "寻路失败" = failed_routes,
		"建筑避障" = obstacle_metrics(),
		"长凳避障" = list(
			"发现阻挡" = recap_bench_blocks, "改走其他方向" = recap_bench_avoids, "绕行进入射程" = recap_bench_detours,
			"无路等待" = recap_bench_waits, "放弃翻栏" = recap_bench_vaults_skipped, "实际碰撞" = recap_bench_bumps, "撤离受限轮数" = recap_bench_exits,
		),
		"面敌移动步数" = dummy_record.steps,
		"交锋距离" = exchange_metrics(),
		"首次拉开后跟进" = recap_first_chase, "斜向短跑" = recap_diagonal_chase, "截步" = recap_intercepts, "放弃短跑原因" = recap_chase_skips.Copy(),
		"贴身次数" = recap_entries, "贴身秒数" = z121_dummy_record_seconds(recap_contact_time, contact_at),
		"仅在对方射程内秒数" = z121_dummy_record_seconds(recap_exclusive_time, exclusive_at), "脱离原因" = contact_losses.Copy(),
		"失去视野" = recap_lost_count, "丢失目标秒数" = z121_dummy_record_seconds(recap_lost_time, lost_at),
		"主动搜索" = recap_searches, "重新发现" = recap_reacquired, "丢失目标取消攻击" = recap_lost_attacks,
	)
	var/list/hazards = list(
		"法术规避" = spell_metrics(),
		"远程攻防" = ranged_metrics(),
		"接触火源" = contact_fire_stats.Copy(),
		"陷阱位置数" = recap_trap_sites, "绕过陷阱" = recap_trap_detours, "主动撤离陷阱" = recap_trap_exits, "陷阱阻路" = recap_trap_waits,
		"巨石改步行" = recap_chase_skips["巨石改步行"] || 0, "身处范围预警轮数" = recap_warning_entries,
		"被预警波次命中" = dummy_record.wave_hits,
		"避开火焰" = recap_fire_avoids, "绕过火焰" = recap_fire_detours, "火场受阻" = recap_fire_waits,
		"进入火场" = recap_fire_entries, "主动脱离火场" = recap_fire_escapes, "火场秒数" = z121_dummy_record_seconds(recap_fire_time, current_fire_episode?.entered_at),
		"火场脱困困难" = fire_difficulties.Copy(),
	)
	var/side = 3 - original_hand
	var/list/recovery = list(
		"武器找回" = pickup_metrics(),
		"穿戴装备脱落" = dummy_record.armor_drops,
		"倒地" = recap_falls, "倒地秒数" = z121_dummy_record_seconds(recap_ground_time, grounded_at),
		"尝试起身" = recap_rise_attempts, "成功起身" = recap_stood, "起身中断原因" = recap_rise_interruptions.Copy(),
		"倒地挣脱尝试" = recap_ground_resists, "成功挣脱" = recap_ground_escapes,
		"主手武器掉落" = recap_weapon_drops[original_hand], "主手拾回" = recap_weapon_pickups[original_hand], "主手放弃拾取" = recap_weapon_skips[original_hand],
		"副手武器掉落" = recap_weapon_drops[side], "副手拾回" = recap_weapon_pickups[side], "副手放弃拾取" = recap_weapon_skips[side],
	)
	recovery[practice ? "人偶晕厥" : "AI晕厥"] = dummy_record.knockouts
	recovery[practice ? "挑战者晕厥" : "目标晕厥"] = sustained_combat() ? pursuit_metrics["昏迷"] : dummy_record.challenger_knockouts
	if(practice)
		recovery["挑战者力竭"] = practice.player_exhaustions
	var/turns = regular_turns + extra_turns + reaction_turns
	var/list/timing = list(
		"决策次数" = turns, "常规" = regular_turns, "补充" = extra_turns, "反击或波次唤醒" = reaction_turns,
		"平均决策间隔（秒）" = turns > 1 ? round((last_combat_turn_at - first_turn_at) / (turns - 1) / (1 SECONDS), 0.001) : "样本不足",
		"负载降频" = load_skips, "移动就绪唤醒" = move_wakes, "移动就绪后累计等待（秒）" = z121_dummy_record_seconds(move_wait),
		"走位候选检查" = step_checks, "同轮走位复用" = step_reuses, "候选排除原因" = step_rejections.Copy(),
		"接敌寻路" = path_searches, "连续同起终点寻路" = repeated_searches, "复用受阻结论" = blocked_search_skips,
		"连攻就绪唤醒" = followup_wakes, "多段战技额外决策" = recap_wave_turns,
	)
	var/list/metrics = list(
		"普攻" = strikes, "防守" = defense_counts, "战技" = specials, "战术" = tactics, "反击" = counters,
		"行动停顿" = stall_metrics(), "移动资格" = mobility_metrics(), "武器交缠" = bind_metrics(),
		"耐力管理" = stamina_metrics(), "防守留步" = critical_hold_metrics(), "主动反制" = counterplay_metrics(),
		"站桩压制" = list(
			"站桩次数" = stationary_episodes, "累计秒数" = z121_dummy_record_seconds(total_stationary_time),
			"最长连续秒数" = z121_dummy_record_seconds(longest_stationary_time),
			"普攻" = stationary_strikes.dummy_record_totals(), "确认损耗护甲" = stationary_armor_hits,
			"其中重招" = stationary_heavies.dummy_record_totals(), "主动佯攻" = stationary_feints,
			"佯攻制造破绽" = stationary_openings, "破架" = stationary_breaks,
			"破架后命中" = stationary_break_hits, "破架后实伤" = stationary_break_damage,
			"战技可用机会" = stationary_options, "战技" = stationary_casts.dummy_record_totals(),
			"控制生效" = stationary_controls, "中断" = stationary_interrupted, "未用战技原因" = stationary_declines.Copy(),
			"战技抢位" = stationary_shift_count, "抢位后战技" = stationary_shift_casts.dummy_record_totals(),
			"预警中主动换格" = stationary_moves, "预警中强制换格" = stationary_forced_moves,
			"主动脱离覆盖" = stationary_escapes, "原地承受战技" = stationary_still_hits,
		),
		"走位" = movement, "避险" = hazards, "异常与恢复" = recovery, "决策性能" = timing,
	)
	if(!dummy_level)
		tactics["对手学习"] = learning_metrics()
		tactics["战技留耐"] = special_wait_metrics()
		movement["回气还击预算"] = rest_reply_metrics()
	if(dummy_record.track_rest_footwork)
		movement["连续避击"] = rest_escape_metrics()
		var/list/rest = rest_exposure_metrics()
		rest["决策原因"] = dummy_record.rest_decisions.Copy()
		movement["回气决策"] = rest
	if(pilot_choices)
		var/list/pilot = pilot_metrics(movement["连续避击"])
		var/wait_reason = feedback_watch()?.recovery_reason
		if(wait_reason)
			pilot["等待身体恢复"] = wait_reason
		metrics["代打决策"] = pilot
	if(vision_report)
		metrics["视野与感知"] = vision_metrics()
	if(length(observed_species_tactics))
		metrics["种族适配"] = list(
			"公开线索" = observed_species_tactics.Copy(), "改变瞄点或招式" = recap_species_changes,
			"头颈普攻瞄准" = recap_head_aims, "实际命中头颈" = recap_head_hits, "头颈实伤" = recap_head_damage,
			"战技命中头颈" = recap_head_cast_hits, "战技头颈实伤" = recap_head_cast_damage,
		)
	return metrics
