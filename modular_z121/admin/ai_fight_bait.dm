// 防住来招只能说明对方仍在进攻，不能反推这一击瞄准了哪里。
/datum/z121_shield_hit
	var/defended_before = 0
	var/datum/z121_incoming_round/bind_round
	var/bind_intent_type

/datum/z121_ai_fight
	var/bait_applied_at
	var/recap_baits = 0
	var/recap_baits_taken = 0
	var/recap_baits_protected = 0
	var/list/bait_contacts = list()
	var/bait_round_hit = FALSE
	var/bait_dispatching = FALSE
	var/bait_confirmed = FALSE
	var/bait_reads = 0
	var/bait_evaluated_round
	var/bait_roots = 0
	var/recap_bait_rounds = 0
	var/list/recap_bait_zones = list()
	var/recap_bait_streak = 0
	var/recap_bait_streak_zone
	var/recap_bait_attempts = 0
	var/recap_bait_successes = 0
	var/list/recap_bait_predictions = list()
	var/list/recap_bait_blocks = list()
	var/list/bait_round_blocks = list()
	var/list/bind_contacts = list()
	var/list/bind_hit_zones = list()
	var/bind_window_at
	var/bind_window_zone
	var/bind_window_block
	var/bind_opportunities = 0
	var/bind_patterns = 0
	var/bind_area_patterns = 0
	var/bind_area_predictions = 0
	var/bind_vulnerable_predictions = 0
	var/bind_predictions = 0
	var/bind_predicted_hits = 0
	var/datum/z121_shield_hit/early_bind
	var/early_bind_prepared = FALSE
	var/early_bind_reason
	var/early_bind_predictions = 0
	var/early_bind_hits = 0
	var/list/early_bind_blocks = list()
	var/bind_successes = 0
	var/bind_stamina = 0
	var/rest_bind_predictions = 0
	var/rest_bind_holds = 0
	var/bind_held_at
	var/rest_bind_refunds = 0
	var/rest_bind_restored = 0
	var/refund_reply_until = 0
	var/refund_source
	var/bind_parries = 0
	var/bind_counters = 0
	var/bind_counter_hits = 0
	var/bind_counter_wounds = 0
	var/datum/weakref/bind_root
	var/bind_root_until = 0
	var/list/bind_blocks = list()
	var/list/bind_defense_skips = list()

/datum/z121_ai_fight/proc/bind_metrics()
	return list(
		"可交缠精确命中" = bind_hit_zones.Copy(), "可用机会" = bind_opportunities, "预判" = bind_predictions, "预判成功" = bind_predicted_hits,
		"第三击提前预选" = early_bind_predictions, "提前预选成功" = early_bind_hits, "提前预选放弃原因" = early_bind_blocks.Copy(),
		"有效选区证据" = bind_patterns, "易伤预判" = bind_vulnerable_predictions,
		"大部位证据" = bind_area_patterns, "大部位预判" = bind_area_predictions,
		"自然触发" = bind_successes - bind_predicted_hits, "成功" = bind_successes,
		"实际恢复耐力" = round(bind_stamina, 0.1), "占优期间招架" = bind_parries, "占优期间反击" = bind_counters,
		"低耐力交缠预判" = rest_bind_predictions, "回气守位交缠" = rest_bind_holds, "低耐力交缠回耐" = rest_bind_refunds, "低耐力交缠恢复量" = round(rest_bind_restored, 0.1),
		"回气举架" = rest_guard_attempts, "架反回耐" = rest_guard_refunds, "架反恢复量" = round(rest_guard_restored, 0.1),
		"为回耐准备盾护" = rest_shield_choices, "盾护回耐" = rest_shield_refunds, "盾护恢复量" = round(rest_shield_restored, 0.1),
		"占优反击命中" = bind_counter_hits, "占优反击普攻实伤" = bind_counter_wounds,
		"未准备原因" = bind_blocks.Copy(), "未进入防御原因" = bind_defense_skips.Copy()
	)

/datum/z121_ai_fight/proc/bind_recap_lines()
	var/list/lines = list("武器交缠　可用机会 [bind_opportunities] 次，预判 [bind_predictions] 次，预判成功 [bind_predicted_hits] 次，自然触发 [bind_successes - bind_predicted_hits] 次，实际恢复耐力 [round(bind_stamina, 0.1)] 点。占优期间招架 [bind_parries] 次，反击 [bind_counters] 次，命中 [bind_counter_hits] 次，其中普攻实伤 [bind_counter_wounds] 次。")
	if(!dummy_level && recap_bait_rounds)
		lines += "持械来招可交缠精确落点（含护甲吸收）　[format_recap_counts(bind_hit_zones)]。形成有效证据 [bind_patterns] 轮，易伤预判 [bind_vulnerable_predictions] 次。"
	if(early_bind_predictions || length(early_bind_blocks))
		lines += "第三击提前预选 [early_bind_predictions] 次，其中成功 [early_bind_hits] 次。提前预选放弃原因　[format_recap_counts(early_bind_blocks)]。"
	if(bind_area_patterns || bind_area_predictions)
		lines += "无心智对手交缠　大部位重复命中 [bind_area_patterns] 轮，补充预判 [bind_area_predictions] 次。"
	if(rest_bind_predictions || rest_bind_refunds || rest_guard_attempts || rest_guard_refunds || rest_shield_choices || rest_shield_refunds)
		lines += "防守回耐　低耐力交缠预判 [rest_bind_predictions] 次，回耐 [rest_bind_refunds] 次（[round(rest_bind_restored, 0.1)] 点）。回气举架 [rest_guard_attempts] 次，架反回耐 [rest_guard_refunds] 次（[round(rest_guard_restored, 0.1)] 点）。为回耐准备盾护 [rest_shield_choices] 次，全部盾护回耐 [rest_shield_refunds] 次（[round(rest_shield_restored, 0.1)] 点，未扣启动与维持消耗）。"
	if(length(bind_blocks))
		lines += "交缠未准备或失效　[format_recap_counts(bind_blocks)]。"
	if(length(bind_defense_skips))
		lines += "对手持械来招未进入防御　[format_recap_counts(bind_defense_skips)]。"
	return lines

// 只消费本体已结算的耐力变化。回耐本身不证明对手已失去防守能力。
/datum/z121_ai_fight/proc/note_defense_refund(mob/living/attacker, source, restored)
	if(restored <= 0 || dummy_level?.basic || QDELETED(fighter) || fighter.z121_combat_ai != src)
		return
	dummy_record?.event("防守回耐", "[source]恢复 [round(restored, 0.1)] 点，当前可用 [round(fighter.max_stamina - fighter.stamina, 0.1)] 点")
	if(attacker != enemy || is_searching())
		return
	if(recovering_stamina)
		refund_reply_until = world.time + 0.3 SECONDS
		refund_source = source
	schedule_extra_turn(urgent = TRUE)

// 占优持续十秒，对手受到的定身却很短，并且可能抵抗。只沿用亲眼确认的这次定身。
/datum/z121_ai_fight/proc/bind_opening()
	if(world.time >= bind_root_until || is_searching() || (enemy.mobility_flags & MOBILITY_MOVE))
		return FALSE
	var/atom/marker = bind_root?.resolve()
	return marker && marker == pursuit_marker(STATUS_EFFECT_IMMOBILIZED)

/datum/z121_ai_fight/proc/defended_after_contact(datum/z121_shield_hit/hit)
	return !dummy_level?.basic && primary_foe && primary_foe.defended >= hit.defended_before + 2 && !isnull(last_direct_swing) && world.time <= last_direct_swing + 2 SECONDS

// 连续防住来招时两次精确命中可能相隔较久。仅同一对手持续进攻时保留稍早的精确样本。
/datum/z121_ai_fight/proc/contact_still_recent(datum/z121_shield_hit/hit)
	if(world.time <= hit.at + 12 SECONDS)
		return TRUE
	return hit.precise && world.time <= hit.at + 20 SECONDS && defended_after_contact(hit)

// 最近四轮持械命中中，最近两轮相同或同组占到三轮才可信。普通头、胸等只占样本位，
// 不推断精确瞄点。易伤判定只合并头面，腹股沟和腹部必须分开。
/datum/z121_ai_fight/proc/expected_bind_zone(vulnerable, by_area = FALSE)
	var/count = length(bind_contacts)
	if(count < 2)
		return
	// 原生普通交缠仅对没有 mind 的攻击者放宽至相同大部位。系统心智和易伤保持精确规则。
	if(by_area && (vulnerable || !can_profile_npc() || enemy.mind))
		return
	var/datum/source = active_attack_source()
	var/list/counts = list()
	var/last_group
	for(var/i in count to 1 step -1)
		var/datum/z121_shield_hit/sample = bind_contacts[i]
		if(sample.attack_source != source)
			break
		if(!contact_still_recent(sample))
			continue
		var/obj/item/bodypart/part = sample.part_ref?.resolve()
		if(!part || part != fighter.get_bodypart(sample.zone))
			continue
		var/group
		if(by_area)
			// 胸对胸只有 3% 概率。已经观察到的腹部、腹股沟由精确证据单独处理。
			if(sample.zone == BODY_ZONE_CHEST || sample.weapon_ref?.resolve() != enemy.get_active_held_item())
				continue
			group = sample.zone
		else
			if(!sample.precise || !check_bind(check_bind_subzone(sample.landed_zone), sample.landed_zone))
				continue
			group = vulnerable ? check_bait_subzone(sample.landed_zone) : check_bind_subzone(sample.landed_zone)
		if(i == count)
			last_group = group
		// BIND_* 是数字，转为文本键以免当成顺序下标。
		counts["[group]"]++
		if(counts["[group]"] >= 3 || (i == count - 1 && group == last_group))
			if(by_area)
				return sample.zone
			// 普通交缠防守胸部能接腹部和腹股沟，避免为此额外暴露给诱招。
			return !vulnerable && group == BIND_TORSO ? BODY_ZONE_CHEST : sample.landed_zone

// 与原生招架同分时取活动手。小圆盾根据现有主手推算熟练度，不在预测中调用 bucklerskill 修改装备。
/datum/z121_ai_fight/proc/bind_defense_skill()
	var/obj/item/main = fighter.get_active_held_item()
	var/best = -INFINITY
	var/level
	for(var/obj/item/gear in list(main, fighter.get_inactive_held_item()))
		if(!gear.can_parry || gear.obj_broken)
			continue
		var/skill = gear.associated_skill
		if(istype(gear, /obj/item/rogueweapon/shield/buckler))
			skill = main?.can_parry && !istype(main, /obj/item/rogueweapon/shield/buckler) && ispath(main.associated_skill, /datum/skill/combat) ? main.associated_skill : /datum/skill/combat/shields
		var/actual = skill ? fighter.get_skill_level(skill) : 0
		var/score = actual * 20 + gear.wdefense_dynamic * 10
		if(score > best)
			level = actual
			best = score
	return level

// 只给连续两次独立首击的相同精确落点一次试探。间隔来自目击的起手，不修改全局节奏。
/datum/z121_ai_fight/proc/remember_early_bind(datum/z121_shield_hit/hit, datum/z121_shield_hit/latest)
	var/datum/z121_incoming_round/current = primary_foe?.incoming_round
	if(!current?.current_for(src) || current.extra || !current.contact || current.impact != hit.at || rhythm_last_at != hit.at)
		return
	var/datum/intent/seen = current.intent?.resolve()
	if(!seen || has_swing_delay(seen) || seen != last_rhythm_intent() || seen.masteritem != hit.weapon_ref.resolve())
		return
	hit.bind_round = current
	hit.bind_intent_type = seen.type
	var/datum/z121_incoming_round/previous = latest?.bind_round
	if(!previous?.current_for(src) || previous.extra || previous.id + 1 != current.id || !rhythm_interval || rhythm_expected_at || !isnull(bind_window_at))
		return
	if(latest.landed_zone != hit.landed_zone || latest.weapon_ref != hit.weapon_ref || latest.attacker_ref != hit.attacker_ref || latest.part_ref != hit.part_ref || latest.bind_intent_type != seen.type)
		return
	early_bind = hit
	// 只允许预计命中前两刻内首次预选，留一刻宽限接收已预选的回执。
	bind_window_at = hit.at + rhythm_interval + world.tick_lag

// 借用原有到期清理，不占用 bind_window_zone，避免干预撤离、闪避、举架或下一次出手。
/datum/z121_ai_fight/proc/finish_early_bind(reason, success = FALSE, restore_posture = TRUE)
	if(!early_bind)
		return
	var/zone = early_bind.landed_zone
	var/restore = restore_posture && early_bind_prepared && early_bind.bind_round.control_revision == control_revision
	early_bind = null
	early_bind_prepared = FALSE
	early_bind_reason = null
	bind_window_at = null
	if(!success)
		early_bind_blocks[reason]++
		dummy_record?.event("提前预选放弃", "[parse_zone(zone)]，原因是[reason]")
	if(restore && !QDELETED(fighter) && fighter.z121_combat_ai == src && pilot_can_act() && fighter.zone_selected == zone && !attack_unresolved())
		aim_at_zone(BODY_ZONE_CHEST)

/datum/z121_ai_fight/proc/early_bind_obstacle(datum/intent/seen, busy, impact)
	if(has_secondary_threat() || enemy_attack_pending() || known_enemy_guard())
		return "另有威胁或举架"
	if(!enemy.cmode || enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_STAND) || !(enemy.dir & get_dir(enemy, fighter)) || !attack_lane_clear(enemy.loc, fighter.loc, seen, enemy, fighter))
		return "来招方向或距离不符"
	return bind_preparation_block(seen, busy, impact)

// 预选和稳定节奏使用相同的招架姿态。仅在防守资格、冷却和实付预算已通过后调用。
/datum/z121_ai_fight/proc/prepare_bind_parry()
	if(fighter.d_intent == INTENT_PARRY || fighter.has_status_effect(/datum/status_effect/debuff/vulnerable))
		return TRUE
	fighter.def_intent_change(INTENT_PARRY)
	defense = fighter.d_intent
	return defense == INTENT_PARRY

// 仅在常规决策完成后调整空闲选区。冷却等临时限制在窗口内可以重查，已预选则不再抢回选区。
/datum/z121_ai_fight/proc/try_early_bind(busy)
	if(world.time > bind_window_at || incoming_round_id() != early_bind.bind_round.id || early_bind.bind_round.extra || early_bind.attacker_ref.resolve() != enemy || is_searching() || !can_observe_enemy())
		finish_early_bind(early_bind_reason || "窗口过期或目标变化")
		return FALSE
	var/datum/intent/seen = last_rhythm_intent()
	var/obj/item/weapon = early_bind.weapon_ref.resolve()
	if(!seen || seen.type != early_bind.bind_intent_type || seen.masteritem != weapon || !(seen in enemy.possible_a_intents) || !visible_melee_weapon(enemy, weapon) || weapon.obj_broken || weapon != enemy.get_active_held_item() || has_swing_delay(seen))
		finish_early_bind("对手换械或变招")
		return FALSE
	var/impact = bind_window_at - world.tick_lag
	if(impact > world.time + 2 * world.tick_lag)
		return FALSE
	if(!early_bind_prepared && world.time >= impact)
		finish_early_bind(early_bind_reason || "错过提前预选时机")
		return FALSE
	var/obj/item/bodypart/part = early_bind.part_ref.resolve()
	if(!part || part != fighter.get_bodypart(early_bind.zone))
		finish_early_bind("受击部位已失效")
		return FALSE
	var/zone = early_bind.landed_zone
	if(!early_bind_prepared && !early_bind_reason)
		bind_opportunities++
	early_bind_reason = early_bind_obstacle(seen, busy, impact)
	if(!early_bind_reason && !prepare_bind_parry())
		early_bind_reason = "防守受限"
	if(early_bind_prepared)
		if(early_bind_reason || fighter.zone_selected != zone)
			finish_early_bind(early_bind_reason || "选区已改变")
			return FALSE
		return TRUE
	if(early_bind_reason)
		return FALSE
	aim_at_zone(zone)
	if(fighter.zone_selected != zone)
		finish_early_bind("无法切换选区")
		return FALSE
	early_bind_prepared = TRUE
	early_bind_predictions++
	bind_predictions++
	if(fighter.has_status_effect(/datum/status_effect/debuff/vulnerable))
		bind_vulnerable_predictions++
	if((recovering_stamina || fighter.stamina >= fighter.max_stamina * 0.4) && !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		rest_bind_predictions++
	dummy_record?.event("第三击提前预选", "连续两次命中[parse_zone(zone)]，按上次出手间隔预选一次")
	return TRUE

// 同一预测窗口内可以因冷却结束而转为可用，只在收尾时记一个最终原因。
/datum/z121_ai_fight/proc/finish_bind_window(success = FALSE)
	if(early_bind)
		finish_early_bind(early_bind_reason || (world.time > bind_window_at ? "预选超时" : "来招未形成交缠"), success)
		return
	if(bind_window_zone && !QDELETED(src) && !QDELETED(fighter) && fighter.z121_combat_ai == src && pilot_can_act() && fighter.zone_selected == bind_window_zone && !attack_unresolved())
		aim_at_zone(BODY_ZONE_CHEST)
	if(!success && (bind_window_zone || bind_window_block))
		bind_blocks[bind_window_block || "预测失效"]++
	bind_window_at = null
	bind_window_zone = null
	bind_window_block = null

/datum/z121_ai_fight/proc/reset_bind_evidence()
	finish_early_bind("目标或控制权变化")
	finish_bind_window()
	bind_contacts.Cut()
	bind_held_at = null
	refund_reply_until = 0
	bind_root = null
	bind_root_until = 0

/datum/z121_ai_fight/proc/bind_preparation_block(datum/intent/incoming, busy, impact)
	if(busy || is_charging() || offhand_reply_active || bait_dispatching)
		return "攻击占用"
	if(fighter.has_status_effect(/datum/status_effect/debuff/bindcd) || fighter.has_status_effect(/datum/status_effect/buff/weapon_binded))
		return "交缠冷却"
	if(evading || warned_turfs[fighter.loc] || !QDELETED(prepared_guard) || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/debuff/weapon_binded))
		return "防守受限"
	// 易伤时原生 checkdefense 会在普通招架之前单独比较选区。它只看活动手，不能用副手的熟练度。
	if(fighter.has_status_effect(/datum/status_effect/debuff/vulnerable))
		var/obj/item/held = fighter.get_active_held_item()
		if(!fighter.mind || !enemy.mind || !fighter.cmode || fighter.stat || !(fighter.mobility_flags & MOBILITY_MOVE) || (!fighter.mob_can_parry && !fighter.mob_can_dodge) || fighter.channeling_spell?.blocks_defense_while_channeling)
			return "易伤交缠受限"
		if(!istype(held, /obj/item/rogueweapon) || held.obj_broken || !held.associated_skill || fighter.get_skill_level(held.associated_skill) < SKILL_LEVEL_JOURNEYMAN)
			return "易伤时主手不具备交缠资格"
		return
	if(!defense_available())
		return "防守受限"
	// 两刀间隔恰等于招架冷却时，须在冷却末尾就能准备选区；实际结算仍由原生当场复查。
	if(!can_parry_incoming(incoming, max(world.time, impact)))
		return "来招结算时招架仍未就绪或朝向不符"
	var/parry_budget = recent_defense_cost()
	if(is_admin_pilot())
		// 不能以可能交缠成功为由，切回本次来招已付不起的招架。
		parry_budget = max(parry_budget, pilot_defense_cost(incoming, FALSE))
	if(!can_spend_stamina(0, parry_budget + 1) || (fighter.d_intent != INTENT_PARRY && has_secondary_threat()))
		return "保留闪避"
	var/level = bind_defense_skill()
	if(isnull(level))
		return "无可招架装备"
	if(level < SKILL_LEVEL_JOURNEYMAN)
		return "熟练度不足"

// 尚未挥出的瞬发招式只认连续三次可见出手建立的节奏，不把追近当成已经出手。
/datum/z121_ai_fight/proc/pressed_bind_deadline(datum/intent/seen)
	if(!seen || has_swing_delay(seen) || !enemy.cmode || enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_STAND) || !(enemy.dir & get_dir(enemy, fighter)))
		return
	if(!(seen in enemy.possible_a_intents))
		return
	if(rhythm_expected_at && rhythm_expected_at >= world.time - 0.1 SECONDS)
		return rhythm_expected_at

// 仅用于交缠和可靠退路同时可选的情况。不能回耐或即将自然回耐时优先避击。
/datum/z121_ai_fight/proc/conserve_by_binding()
	return !dummy_level && saving_stamina() && !rest_gain_near() && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA)

// 只在这一记已承诺的挥击或可靠预测的临界拍让出低收益动作，不为接招靠近或延长窗口。
/datum/z121_ai_fight/proc/prefer_bind_now()
	if(dummy_level || length(bind_contacts) < 2 || is_searching() || attack_unresolved() || has_secondary_threat())
		return FALSE
	if(!committed_threat() && (isnull(rhythm_expected_at) || world.time > rhythm_expected_at))
		return FALSE
	var/zone = predict_bind(FALSE)
	if(!zone)
		return FALSE
	if(zone != fighter.zone_selected)
		aim_at_zone(zone)
	if(recovering_stamina && bind_held_at != bind_window_at)
		bind_held_at = bind_window_at
		rest_bind_holds++
	return fighter.zone_selected == zone

// 能承受一次普通招架失败的消耗才为回耐改变防守选择。仍由原生招架判定能否交缠。
/datum/z121_ai_fight/proc/predict_bind(busy, preview = FALSE)
	if(dummy_level || length(bind_contacts) < 2 || !ishuman(enemy) || is_searching())
		return
	var/datum/intent/incoming
	var/impact
	var/grace = 0
	if(!isnull(observed_swing_at) && committed_threat())
		incoming = observed_intent?.resolve()
		if(incoming)
			impact = observed_swing_at + incoming.swingdelay
	else
		incoming = last_rhythm_intent()
		impact = pressed_bind_deadline(incoming)
		// 瞬发出手可能稍晚于预测，保留一轮反应时间。不会为了交缠延迟攻击或撤离。
		grace = 0.1 SECONDS
	var/zone
	var/by_area = FALSE
	var/vulnerable = !!fighter.has_status_effect(/datum/status_effect/debuff/vulnerable)
	if(incoming && (incoming.parriable_intent || vulnerable) && !isnull(impact) && world.time <= impact + grace && impact <= world.time + 0.3 SECONDS && can_observe_enemy())
		var/obj/item/weapon = incoming.masteritem
		if(weapon && !weapon.obj_broken && weapon == enemy.get_active_held_item() && weapon.alpha && weapon.invisibility <= fighter.see_invisible)
			if((!grace || (!enemy_attack_pending() && !known_enemy_guard())) && attack_lane_clear(enemy.loc, fighter.loc, incoming, enemy, fighter))
				zone = expected_bind_zone(vulnerable)
				if(!zone && visible_melee_weapon(enemy, weapon))
					zone = expected_bind_zone(vulnerable, by_area = TRUE)
					by_area = !!zone
	// 举架前只比较可用性，不改选区，也不把尚未执行的预判计入复盘。
	if(preview)
		return zone && !bind_preparation_block(incoming, busy, impact)
	if(!zone)
		if(!early_bind)
			finish_bind_window()
		return
	if(early_bind)
		finish_early_bind("改用已确认的来招或稳定节奏")
	if(bind_window_at != impact + grace || (bind_window_zone && bind_window_zone != zone))
		finish_bind_window()
		bind_window_at = impact + grace
		bind_opportunities++
	var/seek_refund = (recovering_stamina || fighter.stamina >= fighter.max_stamina * 0.4) && !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) && !has_secondary_threat()
	if(!seek_refund && !vulnerable && zone != BODY_ZONE_CHEST && !fighter.has_status_effect(/datum/status_effect/debuff/baited) && impact - world.time > max(world.tick_lag, 0.2 SECONDS))
		bind_window_block = "缩短诱招风险窗口"
		return
	bind_window_block = bind_preparation_block(incoming, busy, impact)
	if(bind_window_block)
		return
	if(!prepare_bind_parry())
		bind_window_block = "防守受限"
		return
	if(!bind_window_zone)
		bind_predictions++
		if(by_area)
			bind_area_predictions++
		if(vulnerable)
			bind_vulnerable_predictions++
		if(seek_refund)
			rest_bind_predictions++
		bind_window_zone = zone
		dummy_record?.event(seek_refund ? "回耐交缠预判" : "交缠预判", parse_zone(zone))
	return bind_window_zone

/datum/z121_ai_fight/proc/attack_unresolved()
	// 原生结算后 swingdelay 还会保留两拍，单凭该状态不能认定仍在挥击。
	if(pressed_intent || releasing || guard_kick || fighter.z121_attack_held() || fighter.dualwield_processing || (fighter.swing_state && fighter.is_swinging()) || cast_pending)
		return TRUE
	// 部分战技在 apply_hit 才读取选区。即使预计时间已到，也要等原生结算。
	if(started_special?.howner == fighter && !started_special.cancelled)
		for(var/offset in started_special.z121_recap_waves)
			var/datum/z121_fight_wave/wave = started_special.z121_recap_waves[offset]
			if(!wave.resolved && !wave.cancelled)
				return TRUE
	return FALSE

// 诱招在对手右键的瞬间读取双方选区。只在自己的空档收回瞄点，不响应对方的输入。
/datum/z121_ai_fight/proc/settle_combat_posture(end_of_turn = FALSE)
	if(QDELETED(fighter) || fighter.z121_combat_ai != src || QDELETED(enemy) || !pilot_can_act())
		return
	var/busy = attack_unresolved()
	if(!busy && pre_attack_mode == /datum/rmb_intent/riposte)
		restore_attack_mode()
	var/forecast = predict_bind(busy)
	// 收回蓄力也会整理姿态。只在本拍移动和进攻都已决策后，才能首次提前预选。
	if(early_bind && !forecast && (end_of_turn || early_bind_prepared) && try_early_bind(busy))
		return
	if(busy)
		return
	// 易伤时只使用有效预测。无证据时回到普通防守选区，避免长时间暴露精确瞄点。
	var/zone = forecast || BODY_ZONE_CHEST
	if(dummy_level && fighter.has_status_effect(/datum/status_effect/debuff/vulnerable) && fighter.has_status_effect(/datum/status_effect/debuff/baited) && istype(fighter.get_active_held_item(), /obj/item/rogueweapon))
		zone = preferred_shield_zone(TRUE) || zone
	if(zone != fighter.zone_selected)
		aim_at_zone(zone)

// 只消费盾护已核实的近战落点。实伤与护甲吸收均算一次，同拍追加击不叠加证据。
/datum/z121_ai_fight/proc/remember_bait_contact(datum/z121_shield_hit/hit)
	var/datum/z121_shield_hit/latest = length(bait_contacts) ? bait_contacts[length(bait_contacts)] : null
	if((enemy.dualwield_twoswing && bait_round_hit) || (latest && latest.at == hit.at))
		return
	bait_round_hit = TRUE
	hit.defended_before = primary_foe?.defended || 0
	if(!dummy_level && hit.weapon_ref)
		if(hit.precise && check_bind(check_bind_subzone(hit.landed_zone), hit.landed_zone))
			bind_hit_zones[parse_zone(hit.landed_zone)]++
			remember_early_bind(hit, latest)
		bind_contacts += hit
		if(length(bind_contacts) > 4)
			bind_contacts.Cut(1, 2)
		var/vulnerable = !!fighter.has_status_effect(/datum/status_effect/debuff/vulnerable)
		if(expected_bind_zone(vulnerable))
			bind_patterns++
		else if(expected_bind_zone(vulnerable, by_area = TRUE))
			bind_area_patterns++
	bait_round_blocks.Cut()
	recap_bait_rounds++
	recap_bait_zones[hit.zone]++
	bait_contacts += hit
	if(length(bait_contacts) > 4)
		bait_contacts.Cut(1, 2)
	if(hit.zone == BODY_ZONE_CHEST)
		return
	// 复盘保留整场最明显的一次规律。实战决策始终按当时的视野和时间窗重新判断。
	var/streak = recent_bait_streak(hit.zone)
	if(streak > recap_bait_streak)
		recap_bait_streak = streak
		recap_bait_streak_zone = hit.zone

/datum/z121_ai_fight/proc/recent_bait_streak(zone)
	var/streak = 0
	for(var/i in length(bait_contacts) to 1 step -1)
		var/datum/z121_shield_hit/contact = bait_contacts[i]
		if(contact.zone != zone || world.time > contact.at + 12 SECONDS)
			break
		streak++
	return streak

/datum/z121_ai_fight/proc/bait_zone_label(zone)
	switch(zone)
		if(BODY_ZONE_L_LEG)
			return "左侧腿脚"
		if(BODY_ZONE_R_LEG)
			return "右侧腿脚"
		if(BODY_ZONE_L_ARM)
			return "左臂和左手"
		if(BODY_ZONE_R_ARM)
			return "右臂和右手"
		if(BODY_ZONE_HEAD)
			return "头部"
	return "躯干"

// 每组新证据对同一原因只计一次，避免把每次 AI 唤醒都算成一次错失。
/datum/z121_ai_fight/proc/bait_declined(reason)
	if(!(reason in bait_round_blocks))
		bait_round_blocks += reason
		recap_bait_blocks[reason]++
	return FALSE

/datum/z121_ai_fight/proc/try_predictive_bait(reserve)
	var/required = dummy_level?.basic ? 3 : 2
	var/count = length(bait_contacts)
	if(count < required || dummy_level?.beginner || !ishuman(enemy) || attack_unresolved() || is_charging() || offhand_reply_active || is_searching())
		return FALSE
	var/datum/z121_shield_hit/latest = bait_contacts[count]
	// 原生比较 check_zone()，但任一方选普通胸部都必败。腹部和腹股沟只认真实精确落点。
	var/torso = latest.zone == BODY_ZONE_CHEST
	if(torso && (!latest.precise || dummy_level?.basic))
		return FALSE
	if(world.time > latest.at + 12 SECONDS || latest.attack_source != active_attack_source())
		return FALSE
	var/defended = defended_after_contact(latest)
	if(!defended && world.time > latest.at + 6 SECONDS)
		return FALSE
	var/matches = 0
	var/absorbed = 0
	var/precise = 0
	var/other = 0
	var/consecutive = 0
	for(var/i in count to 1 step -1)
		var/datum/z121_shield_hit/hit = bait_contacts[i]
		if(hit.attack_source != latest.attack_source)
			break
		if(!contact_still_recent(hit))
			break
		if(hit.zone != latest.zone || (torso && !hit.precise))
			other++
			continue
		matches++
		if(!other)
			consecutive++
		absorbed += hit.absorbed
		precise += hit.precise
	// 原生比较大区。三次同侧肢体或头部即可，不把普通胸部当作精确躯干证据。
	if(consecutive < required && (dummy_level?.basic || matches < 3))
		return FALSE
	if(!can_observe_enemy() || enemy.incapacitated() || committed_threat() || confirmed_parry_break() || known_enemy_guard())
		return FALSE
	if(!fighter.Adjacent(enemy))
		return bait_declined("距离过远")
	if(bait_evaluated_round != recap_bait_rounds)
		bait_evaluated_round = recap_bait_rounds
		bait_reads++
	if(fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return bait_declined("诱招冷却")
	if(enemy.has_status_effect(/datum/status_effect/debuff/baited))
		return bait_declined("目标处于诱招保护期")
	if(!dummy_level?.basic)
		reserve = max(reserve, last_defense_budget() + 1)
	if(recovering_stamina || !can_spend_stamina(fighter.max_stamina * 0.2, reserve))
		return bait_declined("耐力不足以承担猜错代价和防御开销")
	if(saving_stamina() && (rest_gain_near() || predict_bind(FALSE, preview = TRUE) || !can_spend_stamina(fighter.max_stamina * 0.2, reserve + recent_defense_cost())))
		return bait_declined("保留自然回气、交缠或下轮防守")
	// 精准右键在原生 ClickOn 中早于左右手普攻冷却判定，仍遵守全局点击、出手与难度间隔。
	if(fighter.next_click >= world.time || world.time < max(fighter.next_move, special_recovery_until) || fighter.is_swinging() || (dummy_level && !dummy_level.attack_ready()))
		return bait_declined("出手冷却")
	if(evading || warned_turfs[fighter.loc] || fighter.doing || fighter.pulledby || fighter.has_status_effect(/datum/status_effect/buff/clash) || HAS_TRAIT(fighter, TRAIT_PACIFISM) || group_risk(0.3 SECONDS) < 1)
		return FALSE
	var/revision = vision_revision
	stop_short_chase()
	if(!validate() || revision != vision_revision || react_to_warnings() || !fighter.Adjacent(enemy) || active_attack_source() != latest.attack_source)
		return TRUE
	var/prior_mode = fighter.rmb_intent?.type
	if(!apply_attack_mode(/datum/rmb_intent/aimed))
		return FALSE
	aim_at_zone(torso ? latest.landed_zone : latest.zone)
	// 只有原生右键判定读取双方当前选区。成功和失败都会赋予施放者冷却，单凭调用返回值不能确认发动。
	var/started_at = world.time
	var/atom/before_root = pursuit_marker(STATUS_EFFECT_IMMOBILIZED)
	bait_confirmed = FALSE
	bait_dispatching = TRUE
	try
		fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	catch(var/exception/error)
		bait_dispatching = FALSE
		throw error
	bait_dispatching = FALSE
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(istype(fighter.rmb_intent, /datum/rmb_intent/aimed) && prior_mode)
		apply_attack_mode(prior_mode)
	if(!fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return FALSE
	if(dummy_level)
		dummy_level.next_attack_at = max(dummy_level.next_attack_at, started_at + dummy_level.attack_interval)
	attack_progress()
	recap_bait_attempts++
	var/result = "未确认猜中"
	if(bait_confirmed)
		recap_bait_successes++
		result = "猜中"
		if(revision == vision_revision && !QDELETED(enemy) && can_observe_enemy())
			var/atom/root = pursuit_marker(STATUS_EFFECT_IMMOBILIZED)
			if(root && root != before_root && !(enemy.mobility_flags & MOBILITY_MOVE))
				bait_roots++
				result = "猜中并定身"
		schedule_extra_turn(urgent = TRUE)
	var/datum/z121_fight_watch/watch = feedback_watch()
	watch?.show_tactic("诱招·[bait_zone_label(latest.zone)]·[result]")
	var/evidence = "近 [matches + other] 轮中 [matches] 轮命中[torso ? "腹部或腹股沟" : bait_zone_label(latest.zone)]（精确 [precise] 轮，护甲吸收 [absorbed] 轮）[defended ? "，近期连续防住来招" : ""]，诱招[result]"
	recap_bait_predictions[evidence]++
	dummy_record?.event("主动诱招", evidence)
	return TRUE

// 原生诱招成功和失败都会新建相同的保护状态，保护期内的重复尝试不产生新状态。
/datum/status_effect/debuff/baited/on_apply()
	. = ..()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(. && session && session.fighter == owner && usr == session.enemy)
		session.recap_baits++
		session.bait_applied_at = world.time

/datum/status_effect/debuff/baited/refresh()
	. = ..()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(session && session.fighter == owner && usr == session.enemy)
		session.recap_baits_protected++

// 成功时先叠层再定身，第二层或决斗戒指可能连续触发两次定身，随后清层。
/datum/z121_ai_fight/proc/observe_bait_result(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!isnull(bait_applied_at) && bait_applied_at == world.time && source.bait_stacks > 0)
		recap_baits_taken++
		bait_applied_at = null
