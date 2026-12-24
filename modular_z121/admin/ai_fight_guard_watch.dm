// 只记住亲眼看见的普通举架。护位是另一个状态，只限制原生检查的部位。
/datum/z121_ai_fight
	var/datum/status_effect/buff/clash/watched_guard
	var/guard_seen_at
	var/guard_tail = FALSE
	var/guard_waited = FALSE
	var/guard_held_back = FALSE
	var/guard_recheck_due = FALSE
	var/defensive_parry_until = 0
	var/datum/status_effect/clash_exposure
	var/datum/status_effect/clash_lock
	var/list/guard_gate_items
	var/guard_entry_id = 0
	var/guard_entry_at
	var/guard_entry_revision
	var/guard_entry_distance
	var/datum/intent/guard_entry_intent
	var/guard_learning_mode
	var/obj/item/guard_entry_weapon
	var/list/guard_entry_snapshot
	var/list/clash_history = list()
	var/guards_seen = 0
	var/guard_tails = 0
	var/guard_waits = 0
	var/guard_attacks_skipped = 0
	var/guard_charges_cancelled = 0
	var/guard_replies_cancelled = 0
	var/guard_pairs_blocked = 0
	var/defensive_parries = 0
	var/clashes_seen_before = 0
	var/clashes_seen_late = 0
	var/clashes_unseen = 0
	var/blocked_by_limbguard = 0
	var/guard_preemptions = 0
	var/clash_exposures = 0
	var/clash_recovery_hits = 0
	var/clash_recovery_damage = 0

/datum/z121_ai_fight/proc/forget_enemy_guard()
	if(watched_guard)
		UnregisterSignal(watched_guard, COMSIG_QDELETING)
	watched_guard = null
	guard_seen_at = null
	guard_tail = FALSE
	guard_waited = FALSE
	guard_held_back = FALSE

/datum/z121_ai_fight/proc/reset_guard_contact()
	forget_enemy_guard()
	guard_recheck_due = FALSE
	reset_late_guards()
	clear_guard_entry()
	defensive_parry_until = 0

// 失去敌人视野只清理对方举架的记忆。自身架反惩罚要等原生状态解除，或会话销毁。
/datum/z121_ai_fight/proc/unwatch_clash_recovery()
	if(clash_exposure)
		UnregisterSignal(clash_exposure, COMSIG_QDELETING)
	if(clash_lock)
		UnregisterSignal(clash_lock, COMSIG_QDELETING)
	clash_exposure = null
	clash_lock = null

/datum/z121_ai_fight/proc/enemy_guard_ended(datum/source)
	SIGNAL_HANDLER
	if(source != watched_guard)
		return
	forget_enemy_guard()
	// 原生移除回调可能仍在处理破架、反制和冷却。下一拍重新确认实际状态。
	if(!is_searching() && can_observe_enemy())
		guard_recheck_due = TRUE
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/known_enemy_guard()
	if(!ishuman(enemy) || is_searching())
		return
	var/datum/status_effect/buff/clash/visible = visible_enemy_guard(/datum/status_effect/buff/clash)
	if(visible && !QDELETED(visible))
		if(visible != watched_guard)
			forget_enemy_guard()
			guard_broken_at = null
			watched_guard = visible
			guard_seen_at = world.time
			guards_seen++
			RegisterSignal(visible, COMSIG_QDELETING, PROC_REF(enemy_guard_ended))
		return visible
	// 标记比架势先消失。只确认同一实例还在，不读取剩余时间，也不推断下一次举架。
	if(!QDELETED(watched_guard) && watched_guard.owner == enemy && can_observe_enemy())
		if(!guard_tail)
			guard_tails++
			guard_tail = TRUE
		return watched_guard

/datum/z121_ai_fight/proc/hold_guard_attack()
	if(!guard_held_back)
		guard_held_back = TRUE
		guard_attacks_skipped++

/datum/z121_ai_fight/proc/guard_stops_preparation()
	if(!known_enemy_guard())
		return FALSE
	// ClickOn 已经接手的挥击照常结算，追加击独立走入口信号。
	if(!releasing && !guard_kick)
		if(pending_counter() || charged_reply)
			guard_replies_cancelled++
			close_counter_window("对手举架")
			counter_ready = FALSE
		if(pressed_intent)
			if(pressed_intent.get_chargetime())
				guard_charges_cancelled++
			else
				hold_guard_attack()
			cancel_press()
	return TRUE

// 这些招式对人形按格结算，直接调用 apply_generic_weapon_damage，不经过普通举架接收信号。
/datum/z121_ai_fight/proc/guard_safe_special(datum/special_intent/special)
	var/static/list/area_strikes = list(
		/datum/special_intent/side_sweep,
		/datum/special_intent/shin_swipe,
		/datum/special_intent/piercing_lunge,
		/datum/special_intent/ground_smash,
		/datum/special_intent/flail_sweep,
		/datum/special_intent/axe_swing,
		/datum/special_intent/whip_coil,
		/datum/special_intent/greatsword_swing,
		/datum/special_intent/greatflail_swing,
	)
	return special && (special.type in area_strikes)

/datum/z121_ai_fight/proc/play_against_guard(datum/status_effect/buff/clash/guard, distance, reserve)
	stop_short_chase()
	if(QDELETED(src) || !validate() || guard != watched_guard || evading || warned_turfs[fighter.loc])
		return
	blocked_since = null
	if(!guard_tail && !enemy_attack_pending() && handle_enemy_guard(guard, distance, reserve))
		return
	if(QDELETED(src) || guard != watched_guard || !validate() || evading || warned_turfs[fighter.loc])
		return
	if(hand_ready() && world.time >= special_recovery_until && distance <= fighter.a_intent?.reach && fighter.CanReach(enemy, fighter.get_active_held_item()))
		hold_guard_attack()
	if(!guard_waited)
		guard_waited = TRUE
		guard_waits++
	if(!guard_tail && !enemy_attack_pending())
		strafe_player(distance, FALSE, TRUE)

// 仅在本会话 ClickOn 调用期间监听两手，原生第三击会自行换手并再次走攻击入口。
/datum/z121_ai_fight/proc/watch_attack_entry()
	strike_control_revision = control_revision
	guard_gate_items = fighter.held_items.Copy()
	for(var/obj/item/weapon in guard_gate_items)
		RegisterSignal(weapon, COMSIG_ITEM_ATTACK, PROC_REF(check_guard_item))
	RegisterSignal(fighter, COMSIG_HUMAN_EARLY_UNARMED_ATTACK, PROC_REF(check_guard_hand))

/datum/z121_ai_fight/proc/unwatch_attack_entry()
	if(guard_gate_items)
		for(var/obj/item/weapon in guard_gate_items)
			UnregisterSignal(weapon, COMSIG_ITEM_ATTACK)
		if(fighter)
			UnregisterSignal(fighter, COMSIG_HUMAN_EARLY_UNARMED_ATTACK)
		guard_gate_items = null
	clear_guard_entry()

/datum/z121_ai_fight/proc/clear_guard_entry()
	guard_entry_at = null
	guard_entry_intent = null
	guard_learning_mode = null
	guard_entry_weapon = null
	guard_entry_snapshot = null
	guard_strike_label = null

/datum/z121_ai_fight/proc/check_guard_item(obj/item/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(user == fighter && block_guard_entry(target, source))
		return COMPONENT_ITEM_NO_ATTACK

/datum/z121_ai_fight/proc/check_guard_hand(mob/living/source, atom/target, proximity)
	SIGNAL_HANDLER
	if(source == fighter && proximity && block_guard_entry(target, null))
		return COMPONENT_NO_ATTACK_HAND

/datum/z121_ai_fight/proc/block_guard_entry(atom/target, obj/item/weapon)
	if(!releasing || !fighter || fighter.z121_combat_ai != src || usr != fighter || target != enemy || guard_kick)
		return FALSE
	// 旧 ClickOn 可能还在等前摇，手动接管后的点击不属于这次攻击。
	if(player && strike_control_revision != control_revision)
		return FALSE
	if(fighter.used_intent != pressed_intent && !(fighter.dualwield_processing && fighter.dualwield_twoswing))
		return FALSE
	if(fighter.get_active_held_item() != weapon || !melee_intent(fighter.used_intent, weapon))
		return FALSE
	clear_guard_entry()
	if(swing_interrupted || is_searching() || !can_observe_enemy())
		return TRUE
	if(curtain_strike)
		return !admit_curtain_item(target)
	if(!dummy_level?.basic && spell_direct_protected(enemy))
		if(!spell_attack_useful(press_spell_choice))
			return TRUE
		if(fighter.dualwield_processing && !press_spell_choice?["second_wear"])
			return TRUE
	if(sustained_combat() && (!can_engage_enemy() || (npc_pilot && !npc_can_engage(primary_foe, enemy))))
		return TRUE
	if(fighter.dualwield_processing && !late_guard_weight(fighter.used_intent, fighter.used_intent.swingdelay, TRUE))
		return TRUE
	var/ordinary = known_enemy_guard()
	var/protected_zone = visible_shield_zone()
	if(ordinary || (protected_zone && check_zone(fighter.zone_selected) == protected_zone) || recovering_from_clash())
		if(fighter.dualwield_processing)
			guard_pairs_blocked++
		else if(ordinary)
			hold_guard_attack()
		return TRUE
	guard_entry_id++
	guard_entry_at = world.time
	guard_entry_revision = vision_revision
	guard_entry_distance = get_dist(fighter, enemy)
	guard_entry_intent = fighter.used_intent
	guard_learning_mode = fighter.rmb_intent?.type
	guard_entry_weapon = weapon
	if(player)
		guard_strike_label = strike_label(guard_entry_intent.name, fighter.zone_selected, fighter.rmb_intent?.name)
	if(dummy_record)
		// 盾护可能在回执前先缴械，实际手位和握法只能在这里确定。
		guard_entry_snapshot = list("招式" = initial(guard_entry_intent.name))
		dummy_record.describe_weapon(guard_entry_snapshot, weapon)
	return FALSE

// 原生盾护可能先缴械再返回，期间 used_intent 会被重建。进入回执时匹配人和装备，返回后核对同一击。
/datum/z121_ai_fight/proc/match_guard_entry(mob/defender, obj/item/weapon)
	if(!isnull(guard_entry_at) && releasing && !swing_interrupted && fighter?.z121_combat_ai == src && usr == fighter && defender == enemy && guard_entry_weapon == weapon && guard_entry_intent == fighter.used_intent)
		return guard_entry_id

/datum/z121_ai_fight/proc/guard_entry_active(entry)
	return entry && entry == guard_entry_id && !isnull(guard_entry_at) && guard_entry_revision == vision_revision && fighter?.z121_combat_ai == src && releasing

// 原生接收者可以在普攻记账信号之前消费架势。这种拦截独立记录，不覆盖双持首击的结果。
/datum/z121_ai_fight/proc/finish_guard_entry(kind)
	dummy_level?.note_strike(guard_entry_at)
	if(outcome_intent && outcome_intent == guard_entry_intent && outcome_weapon == guard_entry_weapon)
		finalize_observed_outcome(kind)
	else
		guard_preemptions++
		if(!dummy_level && strike_control_revision == control_revision && can_observe_enemy())
			var/datum/z121_fight_learning/history = learning_for(primary_foe, enemy, turn_ratings())
			history?.note_move(guard_entry_intent?.type, guard_learning_mode, WEAKREF(guard_entry_weapon), -1)
			if(!fighter.dualwield_processing)
				record_learned_choice(pressed_choice)
		if(guard_strike_label)
			var/datum/z121_fight_watch/watch = feedback_watch()
			watch?.show_strike(guard_strike_label, kind == "clash" ? "被主动架反" : "被盾护拦截")
		if(!fighter.dualwield_processing && (!dummy_level || (rest_reply_active && !dummy_level.basic)))
			var/list/confirmed = list()
			note_actual_commit(guard_entry_at)
			// 提前拦截也已实际出手，不能把回气后首击统计留给下一招。
			if(!dummy_level)
				resumed_attack(confirmed, guard_entry_at)
			record_rest_commit(confirmed, guard_entry_intent)
			for(var/datum/z121_intent_recap/stat as anything in confirmed)
				stat.attempts++
				stat.results[kind]++
		end_ready_opportunity()
		group_strike(FALSE, FALSE, !!pending_counter(), enemy)
		if(dummy_record)
			var/list/row = dummy_record.event("普攻被提前拦截", kind == "clash" ? "架反" : "盾护")
			row["距离"] = guard_entry_distance
			dummy_record.record_swing(row, guard_entry_weapon, fighter.dualwield_processing, guard_entry_snapshot)
			dummy_record.weapon_stat(row, kind == "clash" ? "普攻被主动架反" : "普攻被盾护拦截")
			dummy_record.choice(row, pressed_choice)
	clear_guard_entry()

/datum/z121_ai_fight/proc/confirm_enemy_shield(entry)
	if(guard_entry_active(entry))
		blocked_by_limbguard++
		finish_guard_entry("limbguard")

/datum/z121_ai_fight/proc/confirm_enemy_clash(seen_at, datum/status_effect/prior_exposure, datum/status_effect/prior_lock)
	var/delay = has_swing_delay(guard_entry_intent) ? guard_entry_intent.swingdelay : 0
	var/observation
	if(isnull(seen_at))
		observation = "未观察到标记"
		clashes_unseen++
	else if(seen_at > guard_entry_at && delay && outcome_intent == guard_entry_intent)
		observation = "挥击中才看到举架"
		clashes_seen_late++
		note_late_guard(guard_entry_intent, guard_entry_weapon)
	else
		observation = "提交时已见举架"
		clashes_seen_before++
	var/weapon_name = guard_entry_weapon ? guard_entry_weapon.name : "徒手"
	clash_history += "[wave_recap_time(guard_entry_at)] 出手，[wave_recap_time(world.time)] 被架反　[html_encode(weapon_name)]·[html_encode(guard_entry_intent.name)]，起手 [guard_entry_distance] 格，前摇 [delay / (1 SECONDS)] 秒，[observation]"
	if(length(clash_history) > 5)
		clash_history.Cut(1, 2)
	finish_guard_entry("clash")
	var/datum/status_effect/exposure = fighter.has_status_effect(/datum/status_effect/debuff/exposed)
	var/datum/status_effect/locked = fighter.has_status_effect(/datum/status_effect/debuff/clickcd)
	if(exposure && exposure != prior_exposure)
		clash_exposures++
		clash_exposure = exposure
		RegisterSignal(exposure, COMSIG_QDELETING, PROC_REF(clash_penalty_ended))
	if(locked && locked != prior_lock)
		clash_lock = locked
		RegisterSignal(locked, COMSIG_QDELETING, PROC_REF(clash_penalty_ended))
	if(recovering_from_clash())
		close_counter_window("自身遭到架反")
		counter_ready = FALSE
		charged_reply = null
		clear_pursuit()
		// 此时仍在原生攻击栈内，等 ClickOn 返回后由 attack 正常松键。
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/recovering_from_clash()
	return !QDELETED(clash_lock) || !QDELETED(clash_exposure)

/datum/z121_ai_fight/proc/clash_penalty_ended(datum/source)
	SIGNAL_HANDLER
	if(source == clash_lock)
		clash_lock = null
	else if(source == clash_exposure)
		clash_exposure = null
	else
		return
	if(!recovering_from_clash() && !is_searching())
		guard_recheck_due = TRUE
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/guard_watch_recap()
	var/list/lines = list(
		"举架识别　看到 [guards_seen] 次，尾段保护 [guard_tails] 次，主动等待 [guard_waits] 次。",
		"防撞架　放弃普攻 [guard_attacks_skipped] 次，取消蓄力 [guard_charges_cancelled] 次，取消反击 [guard_replies_cancelled] 次，拦截追加击 [guard_pairs_blocked] 次。",
		"对方防御　普通招架 [(recap_results["parry"] || 0) - defensive_parries] 次，防御姿态招架 [defensive_parries] 次，主动架反 [clashes_seen_before + clashes_seen_late + clashes_unseen] 次，盾护拦截 [blocked_by_limbguard] 次。其中 [guard_preemptions] 次在普攻记账前拦截。",
		"实际架反　提交时已见 [clashes_seen_before] 次，挥击中才看见 [clashes_seen_late] 次，未见标记 [clashes_unseen] 次，重复被架反暂停慢招 [recap_late_guard_pauses] 次。",
		"架反后恢复　暴露 [clash_exposures] 次，恢复期间被对方普攻击中 [clash_recovery_hits] 次，实伤 [clash_recovery_damage] 次。"
	)
	if(length(clash_history))
		lines += "<b>最近 [length(clash_history)] 次主动架反</b>"
		lines += clash_history
	return lines
