/datum/z121_ai_fight
	var/bait_applied_at
	var/recap_baits = 0
	var/recap_baits_taken = 0
	var/recap_baits_protected = 0
	var/list/bait_contacts = list()
	var/bait_round_hit = FALSE
	var/bait_dispatching = FALSE
	var/bait_confirmed = FALSE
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
	var/bind_window_at
	var/bind_window_zone
	var/bind_window_block
	var/bind_opportunities = 0
	var/bind_predictions = 0
	var/bind_predicted_hits = 0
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
		"可用机会" = bind_opportunities, "预判" = bind_predictions, "预判成功" = bind_predicted_hits,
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
	if(rest_bind_predictions || rest_bind_refunds || rest_guard_attempts || rest_shield_choices || rest_shield_refunds)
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
	forecast_parry_drain = 0
	last_parry_paid_at = null
	dummy_record?.event("防守回耐", "[source]恢复 [round(restored, 0.1)] 点，当前可用 [round(fighter.max_stamina - fighter.stamina, 0.1)] 点")
	if(!recovering_stamina || attacker != enemy || is_searching())
		return
	refund_reply_until = world.time + 0.3 SECONDS
	refund_source = source
	schedule_extra_turn(urgent = TRUE)

// 占优持续十秒，对手受到的定身却很短，并且可能抵抗。只沿用亲眼确认的这次定身。
/datum/z121_ai_fight/proc/bind_opening()
	if(world.time >= bind_root_until || is_searching() || (enemy.mobility_flags & MOBILITY_MOVE))
		return FALSE
	var/atom/marker = bind_root?.resolve()
	return marker && marker == pursuit_marker(STATUS_EFFECT_IMMOBILIZED)

// 只从已确认的持械落点学习。普通头、胸以及偏到大部位的来招只占一轮样本，
// 不推测玩家原本瞄准了面部、咽喉还是躯干缝隙。
/datum/z121_ai_fight/proc/expected_bind_zone()
	var/count = length(bind_contacts)
	if(count < 2)
		return
	var/datum/source = active_attack_source()
	var/datum/z121_shield_hit/previous = bind_contacts[count - 1]
	// 四中三时至少有一轮位于最后两击之内。
	for(var/i in count to count - 1 step -1)
		var/datum/z121_shield_hit/sample = bind_contacts[i]
		if(world.time > sample.at + 12 SECONDS)
			break
		var/group = check_bind_subzone(sample.landed_zone)
		var/obj/item/bodypart/part = sample.part_ref?.resolve()
		if(sample.attack_source != source || !check_bind(group, sample.landed_zone) || !part || part != fighter.get_bodypart(sample.zone))
			continue
		if(i == count && previous.attack_source == source && world.time <= previous.at + 12 SECONDS && check_bind(group, previous.landed_zone))
			return sample.landed_zone
		if(count < 4)
			continue
		var/matches = 0
		for(var/datum/z121_shield_hit/contact as anything in bind_contacts)
			if(contact.attack_source == source && world.time <= contact.at + 12 SECONDS && check_bind(group, contact.landed_zone))
				matches++
		if(matches >= 3)
			return sample.landed_zone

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

// 同一预测窗口内可以因冷却结束而转为可用，只在收尾时记一个最终原因。
/datum/z121_ai_fight/proc/finish_bind_window(success = FALSE)
	if(bind_window_zone && !QDELETED(src) && !QDELETED(fighter) && fighter.z121_combat_ai == src && fighter.zone_selected == bind_window_zone && !attack_unresolved())
		aim_at_zone(BODY_ZONE_CHEST)
	if(!success && (bind_window_zone || bind_window_block))
		bind_blocks[bind_window_block || "预测失效"]++
	bind_window_at = null
	bind_window_zone = null
	bind_window_block = null

/datum/z121_ai_fight/proc/reset_bind_evidence()
	finish_bind_window()
	bind_contacts.Cut()
	bind_held_at = null
	refund_reply_until = 0
	bind_root = null
	bind_root_until = 0

/datum/z121_ai_fight/proc/bind_preparation_block(datum/intent/incoming, busy, seek_refund)
	if(busy || is_charging() || offhand_reply_active || bait_dispatching)
		return "攻击占用"
	if(fighter.has_status_effect(/datum/status_effect/debuff/bindcd) || fighter.has_status_effect(/datum/status_effect/buff/weapon_binded))
		return "交缠冷却"
	if(evading || warned_turfs[fighter.loc] || !defense_available() || (!seek_refund && fighter.d_intent != INTENT_PARRY) || !can_parry_incoming(incoming) || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/debuff/weapon_binded))
		return "防守受限"
	var/level = bind_defense_skill()
	if(isnull(level))
		return "无可招架装备"
	if(level < SKILL_LEVEL_JOURNEYMAN)
		return "熟练度不足"

// 追兵刚追进射程，或只看到一个完整攻击间隔时，允许短暂准备交缠。
// 这条弱预测不用于举架和诱步，也不要求为了回耐主动接近或站在原地。
/datum/z121_ai_fight/proc/pressed_bind_deadline(datum/intent/seen)
	if(!seen || has_swing_delay(seen) || !enemy.cmode || enemy.incapacitated() || !(enemy.mobility_flags & MOBILITY_STAND) || !(enemy.dir & get_dir(enemy, fighter)))
		return
	var/datum/z121_shield_hit/latest = bind_contacts[length(bind_contacts)]
	if(world.time > latest.at + 6 SECONDS || latest.attack_source != active_attack_source() || !(seen in enemy.possible_a_intents))
		return
	if(rest_last_step_closer && rest_approach_at > last_direct_swing && world.time <= rest_approach_at + 0.3 SECONDS)
		return rest_approach_at + 0.3 SECONDS
	if(!rhythm_expected_at && rhythm_interval)
		return rhythm_last_at + rhythm_interval

// 回气时能断线就继续走。已被追平、下一步也躲不开，才为同一次可靠的瞬发节奏守一拍。
/datum/z121_ai_fight/proc/brace_for_bind()
	if(dummy_level || bind_held_at == rhythm_expected_at || world.time >= rhythm_expected_at || rhythm_expected_at > world.time + 0.15 SECONDS)
		return FALSE
	if(rest_stalled_steps < 2 || has_secondary_threat() || known_enemy_guard() || enemy_attack_pending() || attack_unresolved() || !can_spend_stamina(BASE_PARRY_STAMINA_DRAIN, defense_reserve(0)))
		return FALSE
	if(!predict_bind(FALSE) || bind_window_at != rhythm_expected_at)
		return FALSE
	bind_held_at = rhythm_expected_at
	rest_bind_holds++
	rest_hold_position("追击未甩开，面向来招准备交缠")
	return TRUE

// 能承受一次普通招架失败的消耗才为回耐改变防守选择。仍由原生招架判定能否交缠。
/datum/z121_ai_fight/proc/predict_bind(busy)
	if(dummy_level || length(bind_contacts) < 2 || !ishuman(enemy))
		return
	var/seek_refund = (recovering_stamina || fighter.stamina >= fighter.max_stamina * 0.4) && !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) && can_spend_stamina(BASE_PARRY_STAMINA_DRAIN, 1) && !has_secondary_threat()
	var/datum/intent/incoming
	var/deadline
	if(!isnull(observed_swing_at) && committed_threat())
		incoming = observed_intent?.resolve()
		if(incoming)
			deadline = observed_swing_at + incoming.swingdelay
	else if(rhythm_expected_at && world.time <= rhythm_expected_at && rhythm_expected_at <= world.time + 0.3 SECONDS)
		// 起手和决策可能落在同一拍。已准备的选区保留到本拍结束，不临时跟读来招选区。
		if(world.time == rhythm_expected_at && bind_window_zone)
			incoming = last_rhythm_intent()
		else
			incoming = expected_enemy_strike()
		if(incoming && !has_swing_delay(incoming))
			deadline = rhythm_expected_at
	if(isnull(deadline) && seek_refund && !busy && !enemy_attack_pending() && !known_enemy_guard())
		incoming = last_rhythm_intent()
		deadline = pressed_bind_deadline(incoming)
	if(!incoming?.parriable_intent || isnull(deadline) || world.time > deadline || deadline > world.time + 0.3 SECONDS || !can_observe_enemy())
		finish_bind_window()
		return
	var/obj/item/weapon = incoming.masteritem
	if(!weapon || weapon.obj_broken || weapon != enemy.get_active_held_item() || !weapon.alpha || weapon.invisibility > fighter.see_invisible || !attack_lane_clear(enemy.loc, fighter.loc, incoming, enemy, fighter))
		finish_bind_window()
		return
	var/zone = expected_bind_zone()
	if(!zone)
		finish_bind_window()
		return
	if(bind_window_at != deadline)
		finish_bind_window()
		bind_window_at = deadline
		bind_opportunities++
	if(!seek_refund && !fighter.has_status_effect(/datum/status_effect/debuff/baited) && deadline - world.time > max(world.tick_lag, 0.15 SECONDS))
		bind_window_block = "缩短诱招风险窗口"
		return
	bind_window_block = bind_preparation_block(incoming, busy, seek_refund)
	if(bind_window_block)
		return
	if(seek_refund && fighter.d_intent != INTENT_PARRY)
		fighter.def_intent_change(INTENT_PARRY)
		defense = fighter.d_intent
		if(defense != INTENT_PARRY)
			bind_window_block = "防守受限"
			return
	if(!bind_window_zone)
		bind_predictions++
		if(seek_refund)
			rest_bind_predictions++
		bind_window_zone = zone
		dummy_record?.event(seek_refund ? "回耐交缠预判" : "交缠预判", parse_zone(zone))
	return bind_window_zone

/datum/z121_ai_fight/proc/attack_unresolved()
	// 原生结算后 swingdelay 还会保留两拍，单凭该状态不能认定仍在挥击。
	if(pressed_intent || releasing || guard_kick || fighter.atkswinging || fighter.dualwield_processing || (fighter.swing_state && fighter.is_swinging()) || cast_pending)
		return TRUE
	// 部分战技在 apply_hit 才读取选区。即使预计时间已到，也要等原生结算。
	if(started_special?.howner == fighter && !started_special.cancelled)
		for(var/offset in started_special.z121_recap_waves)
			var/datum/z121_fight_wave/wave = started_special.z121_recap_waves[offset]
			if(!wave.resolved && !wave.cancelled)
				return TRUE
	return FALSE

// 诱招在对手右键的瞬间读取双方选区。只在自己的空档收回瞄点，不响应对方的输入。
/datum/z121_ai_fight/proc/settle_combat_posture()
	if(QDELETED(fighter) || fighter.z121_combat_ai != src || QDELETED(enemy))
		return
	var/busy = attack_unresolved()
	if(!busy && pre_attack_mode == /datum/rmb_intent/riposte)
		restore_attack_mode()
	var/forecast = predict_bind(busy)
	if(busy)
		return
	// 脆弱时原生允许猜中来招部位发动交锋。已有诱招保护时可利用近期实际受击部位。
	var/zone = forecast || BODY_ZONE_CHEST
	if(!forecast && fighter.has_status_effect(/datum/status_effect/debuff/vulnerable) && fighter.has_status_effect(/datum/status_effect/debuff/baited) && istype(fighter.get_active_held_item(), /obj/item/rogueweapon))
		zone = preferred_shield_zone(TRUE) || zone
	if(zone != fighter.zone_selected)
		aim_at_zone(zone)

// 只消费盾护已核实的近战落点。独立按轮学习，不按手或武器分组，也不改变盾护的权重。
/datum/z121_ai_fight/proc/remember_bait_contact(datum/z121_shield_hit/hit)
	if(enemy.dualwield_twoswing && bait_round_hit)
		return
	bait_round_hit = TRUE
	if(!dummy_level && hit.weapon_ref)
		var/datum/z121_shield_hit/latest = length(bind_contacts) ? bind_contacts[length(bind_contacts)] : null
		if(!latest || latest.at != hit.at)
			bind_contacts += hit
			if(length(bind_contacts) > 4)
				bind_contacts.Cut(1, 2)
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
	if(latest.zone == BODY_ZONE_CHEST || world.time > latest.at + 6 SECONDS)
		return FALSE
	var/streak = recent_bait_streak(latest.zone)
	if(streak < required || !can_observe_enemy())
		return FALSE
	if(!fighter.Adjacent(enemy))
		return bait_declined("距离过远")
	if(fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return bait_declined("诱招冷却")
	if(enemy.has_status_effect(/datum/status_effect/debuff/baited))
		return bait_declined("目标处于诱招保护期")
	if(recovering_stamina || !can_spend_stamina(fighter.max_stamina * 0.2, reserve))
		return bait_declined("耐力不足以承担猜错代价和防御开销")
	if(!hand_ready() || world.time < special_recovery_until || (dummy_level && !dummy_level.attack_ready()))
		return bait_declined("出手冷却")
	if(evading || warned_turfs[fighter.loc] || fighter.doing || fighter.pulledby || fighter.has_status_effect(/datum/status_effect/buff/clash) || HAS_TRAIT(fighter, TRAIT_PACIFISM))
		return FALSE
	var/absorbed = 0
	for(var/i in (count - streak + 1) to count)
		var/datum/z121_shield_hit/hit = bait_contacts[i]
		if(hit.absorbed)
			absorbed++
	stop_short_chase()
	if(!validate() || react_to_warnings())
		return TRUE
	var/prior_mode = fighter.rmb_intent?.type
	if(!apply_attack_mode(/datum/rmb_intent/aimed))
		return FALSE
	aim_at_zone(latest.zone)
	// 只有原生右键判定读取双方当前选区。成功和失败都会赋予施放者冷却，单凭调用返回值不能确认发动。
	var/started_at = world.time
	var/datum/z121_dummy_safety/safety = enemy.z121_dummy_safety
	var/list/before = safety?.before_bait(src)
	bait_confirmed = FALSE
	bait_dispatching = TRUE
	try
		fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	catch(var/exception/error)
		bait_dispatching = FALSE
		if(before && !QDELETED(safety))
			safety.after_bait(before)
		throw error
	bait_dispatching = FALSE
	if(before && !QDELETED(safety))
		safety.after_bait(before)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(istype(fighter.rmb_intent, /datum/rmb_intent/aimed) && prior_mode)
		apply_attack_mode(prior_mode)
	if(!fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return FALSE
	if(dummy_level)
		dummy_level.next_attack_at = max(dummy_level.next_attack_at, started_at + dummy_level.attack_interval)
	recap_bait_attempts++
	if(bait_confirmed)
		recap_bait_successes++
	var/evidence = "连续 [streak] 轮命中[bait_zone_label(latest.zone)][absorbed ? "（护甲完全吸收 [absorbed] 轮）" : ""]，诱招[bait_confirmed ? "成功" : "猜错"]"
	recap_bait_predictions[evidence]++
	dummy_record?.event("主动诱招", evidence)
	return TRUE

// 原生诱招成功和失败都会新建相同的保护状态，保护期内的重复尝试不产生新状态。
/datum/status_effect/debuff/baited/on_apply()
	. = ..()
	var/datum/z121_dummy_safety/safety = owner?.z121_dummy_safety
	if(. && safety)
		if(safety.round_owner?.fight?.bait_dispatching)
			safety.track_control(src, 0, duration)
		else
			// 外来诱招拥有自己的层数结算，不能在对练结束时覆盖它。
			safety.training_bait_stacks = null
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(. && session && session.fighter == owner && usr == session.enemy)
		session.recap_baits++
		session.bait_applied_at = world.time

/datum/status_effect/debuff/baited/refresh()
	. = ..()
	// 人偶不会对处于保护期的目标诱招。外部刷新应接管整段保护时间及当前层数。
	var/datum/z121_dummy_safety/safety = owner?.z121_dummy_safety
	if(safety && !safety.round_owner?.fight?.bait_dispatching)
		safety.control_limits -= src
		safety.training_bait_stacks = null
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(session && session.fighter == owner && usr == session.enemy)
		session.recap_baits_protected++

// 成功时先叠层再定身，第二层或决斗戒指可能连续触发两次定身，随后清层。
/datum/z121_ai_fight/proc/observe_bait_result(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!isnull(bait_applied_at) && bait_applied_at == world.time && source.bait_stacks > 0)
		recap_baits_taken++
		bait_applied_at = null
