#define Z121_FEINT_FOLLOWUP_WINDOW (2 SECONDS)

/datum/z121_ai_fight
	var/datum/weakref/own_feint_effect
	var/feint_effect_until
	var/feint_converted = FALSE
	var/feints_converted = 0
	var/feint_followup_hits = 0
	var/feint_replies_sent = 0
	var/feint_reads = 0
	var/feint_read_key
	var/feint_tactic_sequence
	var/datum/special_intent/consuming_feint_special
	var/feint_evaluated_at
	var/feint_rejection
	var/recap_pressure_feints = 0
	var/recap_pressure_openings = 0
	var/datum/weakref/pressure_feint_effect

// 只保留本拍原地选招的判断。补步预览直接调用 feint_followup，不改复盘依据。
/datum/z121_ai_fight/proc/feint_skip_reason(list/selected)
	if(selected?["feint"])
		return
	if(!isnull(feint_evaluated_at) && feint_evaluated_at == world.time)
		return feint_rejection || "其他招式收益更高"
	return feint_blocker() || "优先直接出手"

// 只回看对当前目标的最近四击。不可招架的穿插攻击命中，不能证明下一次刺击也能穿过防守。
/datum/z121_ai_fight/proc/feint_defense_signal()
	if(frequent_defense_intent("parry"))
		return "连续遭招架"
	if(pressure_shield())
		return "盾牌招架"
	if(high_defense_front())
		return "正面高防"
	var/still = stationary_pressure() >= 0.75
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS)
			break
		if(!attempt.parriable_strike)
			continue
		if(attempt.result == "parry")
			return "上次可招架攻击被挡"
		if(attempt.result == "hit")
			if(still && isnull(attempt.damage_confirmed_at))
				return "站桩守甲"
			break

// 选区可穿甲不代表能越过招架。已经有真实破绽、可靠控制或不可招架的快攻时不插入佯攻。
/datum/z121_ai_fight/proc/contest_feint(list/direct, basis)
	var/datum/intent/strike = direct?["intent"]
	if(dummy_level || !strike?.parriable_intent || direct["special"] || direct["control_followup"] || direct["area_value"] || direct["gap"] || direct["step"] || direct["try_sidestep"])
		return FALSE
	if(!ishuman(enemy) || confirmed_parry_break() || !fighter.Adjacent(enemy) || !fighter.loc.InCone(enemy, enemy.dir))
		return FALSE
	return !!(basis || feint_defense_signal())

/datum/z121_ai_fight/proc/feint_plan(list/direct, reserve, learned_guard = FALSE)
	feint_evaluated_at = world.time
	feint_rejection = feint_blocker()
	if(!feint_rejection && action_rejected(fighter.get_active_held_item(), "feint"))
		feint_rejection = "佯攻提交连续失败"
	if(feint_rejection)
		return
	var/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	var/basis = guard ? "主动破架" : feint_defense_signal()
	if(!basis && learned_guard)
		basis = "本场正面多次被招架"
	var/dodge_history = !guard && frequent_defense_intent("dodge")
	var/dodging = dodge_history && expect_dodge(turn_ratings(), get_dist(fighter, enemy), 0)
	if(!basis && !dodging && dodge_history)
		feint_rejection = "对方已无法闪避"
		return
	var/challenge = !guard && basis && contest_feint(direct, basis)
	if(!guard && direct)
		if(!dodging && secure_strike(direct) && !direct["start_delay"] && !direct["windup"] && !direct["step"])
			feint_rejection = "优先可靠实伤"
			return
		if(!basis && !dodging && (visible_shield_zone() || direct["score"] >= direct["base_score"] * 0.65))
			feint_rejection = "优先直接出手"
			return
	var/list/reply = feint_followup(reserve, fighter.loc, !!basis)
	if(!reply)
		feint_rejection = "两秒内无可靠后招"
		return
	note_feint_option()
	// 后招评分已扣除等待时间，不试掷佯攻或读取对手的技能、属性。
	var/weight = (dodging || frequent_defense_intent("parry")) ? 1.5 : (basis ? 1.35 : 0.75)
	var/list/plan = list(
		"feint" = TRUE,
		"feint_basis" = basis || (dodging ? "连续被闪避" : "正面试探"),
		"feint_reply" = reply["special"] ? "战技" : (strike_kind(reply["body_chance"], reply["wear_value"]) || "普攻"),
		"break_parry" = challenge,
		"quick_reply" = reply["feint_quick"],
		"wear_reply" = reply["quick_wear"],
		"score" = reply["score"] * weight,
		"start_delay" = reply["start_delay"],
		"windup" = reply["windup"],
		"cost" = reply["cost"],
		"dodge_priority" = !!dodging,
		"weak_point" = reply["weak_point"],
		"body_chance" = reply["body_chance"],
		"wear_value" = reply["wear_value"],
		"parry_risk" = FALSE,
	)
	if(construct_policy && reply["species_score"])
		var/factor = plan["score"] / reply["species_score"]
		set_species_scores(plan, reply, reply["generic_score"] * factor, reply["generic_peak"] * factor)
	return plan

// 同一轮的原地选招、反击及换角预览只登记一次具备后招的机会。
/datum/z121_ai_fight/proc/note_feint_option()
	var/key = "[vision_revision]/[last_commit_at]/[incoming_round_id()]/[feints_attempted]"
	if(key != feint_read_key)
		feint_read_key = key
		feint_reads++

// 只替换可能继续被挡的正面普攻。佯攻仍须通过冷却、后招、耐力和误伤检查。
/datum/z121_ai_fight/proc/prefer_defense_feint(list/direct, list/feint)
	if(!direct || !feint?["break_parry"])
		return FALSE
	if(feint["quick_reply"] && ((direct["parry_risk"] && !feint["wear_reply"] && !feint["weak_point"]) || direct["armor_stops"]))
		return TRUE
	if(feint["quick_reply"] && !secure_strike(direct) && frequent_defense_intent("parry") && !feint["wear_reply"] && feint["score"] > 0)
		return TRUE
	return feint["score"] >= direct["score"] * 0.75

// 弱点命中率不足一半仍可能有实伤。纯磨甲则必须是能实际损耗装备的即时攻击。
/datum/z121_ai_fight/proc/feint_reply_fits(list/reply, allow_pressure)
	if(counter_strike_reliable(reply) || (construct_policy == /datum/species/construct/metal && reply["head_weak"] && !reply["uncertain"] && !reply["gap"] && reply["score"] > 0))
		return TRUE
	if(!allow_pressure || reply["gap"] || reply["uncertain"] || reply["utility"] || reply["score"] <= 0)
		return FALSE
	return (reply["weak_point"] && reply["body_chance"] > 0) || (reply["quick_wear"] && reply["wear_value"] > 0)

// 从实际位置或安全补步后的落点检查后招。补步占用一拍，佯攻成功才开始计两秒。
/datum/z121_ai_fight/proc/feint_followup(reserve, turf/position, allow_pressure, ready_after = 0)
	var/step_delay = ready_after + (position == fighter.loc ? 0 : world.tick_lag)
	var/horizon = step_delay + Z121_FEINT_FOLLOWUP_WINDOW
	var/start_after = step_delay + max(world.tick_lag, CEILING(estimate_action_cooldown(CLICK_CD_FAST), world.tick_lag))
	if(start_after >= horizon)
		return
	var/list/ratings = turn_ratings()
	var/list/options = list()
	var/list/quick = list()
	for(var/swapping in list(FALSE, TRUE))
		var/list/replies = counter_plans(horizon, reserve, swapping, ratings, start_after, feint_setup = TRUE, position = position, allow_shield_strike = TRUE)
		for(var/list/reply as anything in replies)
			if(!feint_reply_fits(reply, allow_pressure))
				continue
			// 佯攻的共享冷却通常比半秒定身长。仅预演在首个合法时刻仍覆盖预计落点的整组快攻。
			var/datum/intent/second = reply["paired"]
			if(reply["start_delay"] <= start_after && !reply["windup"] && !reply["strong_reply"] && (!second || !attack_windup(second)))
				reply["feint_quick"] = TRUE
				if(counter_strike_reliable(reply))
					quick += list(reply)
			else if(reply["quick_wear"])
				// 纯磨甲不会在实际反击中为未冷却的手额外等待。
				continue
			options += list(reply)
	if(length(quick))
		return pressure_choice(quick)
	var/hand_ready_at = fighter.active_hand_index == 1 ? fighter.next_lmove : fighter.next_rmove
	var/special_start = max(start_after, CEILING(hand_ready_at - world.time, world.tick_lag))
	if(special_start < horizon)
		for(var/list/special as anything in weapon_special_plans(reserve, horizon, special_start, TRUE, position))
			if(feint_reply_fits(special, allow_pressure))
				options += list(special)
	var/list/chosen = choose_safe_attack(options, preview = TRUE, position = position)
	return chosen?["try_sidestep"] ? chosen["fallback"] : chosen

/datum/z121_ai_fight/proc/track_feint_opening(datum/status_effect/opened)
	close_counter_window()
	guard_opening_effect = null
	own_feint_effect = WEAKREF(opened)
	// 用原生佯攻的公开上限估算，提前解除由实际破绽的删除信号确认。
	feint_effect_until = world.time + 7 SECONDS
	feint_converted = FALSE
	consuming_feint_special = null
	feint_opening_until = world.time + Z121_FEINT_FOLLOWUP_WINDOW
	enemy_opening_until = feint_opening_until
	record_counter_window(TRUE)
	RegisterSignal(opened, COMSIG_QDELETING, PROC_REF(cancel_feint_wake))

/datum/z121_ai_fight/proc/own_feint_active()
	var/datum/status_effect/effect = own_feint_effect?.resolve()
	return effect && effect.owner == enemy && world.time < feint_effect_until

// 一个破绽只计一次转化；期间由本体对锁定目标确认的每次命中另外累加。
/datum/z121_ai_fight/proc/record_feint_followup(datum/special_intent/special)
	var/consumed_by_hit = special && special == consuming_feint_special
	consuming_feint_special = null
	if(!own_feint_active() && !consumed_by_hit)
		return
	feint_followup_hits++
	if(!feint_converted)
		feint_converted = TRUE
		feints_converted++
		if(feint_tactic_sequence)
			var/datum/z121_fight_watch/watch = feedback_watch()
			watch?.show_tactic("佯攻·破绽中命中", feint_tactic_sequence)

// 奥术坠击在转入伤害入口前消费破绽。在这次命中选区时保留归属，由原生伤害入口计数。
/datum/special_intent/arcyne_descent/get_aimed_zone(mob/living/target)
	. = ..()
	var/datum/z121_ai_fight/session = howner?.z121_combat_ai
	if(session && session.started_special == src && session.fighter == howner && session.enemy == target && istype(iparent, /obj/item/rogueweapon))
		session.consuming_feint_special = session.own_feint_active() ? src : null

// 只辨认可见角色身上仍在显示的原生架势标记；盾牌收拢或举起过程中不能提前得知护位。
/datum/z121_ai_fight/proc/visible_enemy_guard(guard_type)
	// 基础两档不预判举架和盾护。攻击仍经原生入口，玩家成功拦截时照常登记回执。
	if(dummy_level?.basic)
		return
	var/datum/status_effect/buff/clash/guard = enemy.has_status_effect(guard_type)
	var/atom/marker = guard?.mob_effect
	if(marker?.alpha && marker.invisibility <= fighter.see_invisible && (marker in enemy.vis_contents) && can_observe_enemy())
		return guard

/datum/z121_ai_fight/proc/visible_shield_zone()
	var/datum/status_effect/buff/clash/limbguard/guard = visible_enemy_guard(/datum/status_effect/buff/clash/limbguard)
	return guard?.is_active ? guard.protected_zone : null

/datum/z121_ai_fight/proc/can_attempt_feint()
	return !feint_blocker()

/datum/z121_ai_fight/proc/feint_blocker(turf/position, ready_after = 0)
	// 选招、补步预览和真正按下右键前均从此处复核。
	if(dummy_level)
		return "当前人偶难度不使用佯攻"
	if(targeting_disabled())
		return "对方已失能"
	var/datum/status_effect/cooldown = fighter.has_status_effect(/datum/status_effect/debuff/feintcd)
	if(cooldown && (!ready_after || cooldown.duration < 0 || cooldown.duration > world.time + ready_after))
		return "佯攻冷却"
	if(!fighter.rmb_intent || !(/datum/rmb_intent/feint in fighter.possible_rmb_intents) || !(fighter.rmb_intent.type in fighter.possible_rmb_intents) || HAS_TRAIT(fighter, TRAIT_PACIFISM))
		return "无法使用佯攻"
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || pressed_intent || fighter.doing || releasing || fighter.is_swinging() || fighter.incapacitated())
		return "自身动作受限"
	if(evading || warned_turfs[fighter.loc] || (position && warned_turfs[position]))
		return "范围预警或撤离中"
	if(enemy_attack_pending())
		return observed_charge_threat() ? "对方正在蓄力" : "对方已挥击"
	if(world.time < max(fighter.next_move, special_recovery_until) || fighter.next_click >= world.time)
		return "共享冷却"
	if(enemy.has_status_effect(/datum/status_effect/debuff/exposed))
		return "对方已暴露"
	if(enemy.has_status_effect(/datum/status_effect/debuff/vulnerable))
		return "对方已易伤"
	if(position ? !position.Adjacent(enemy.loc, enemy, fighter) : !fighter.Adjacent(enemy))
		return "未能贴身"
	// 举架时可直接破架；其余时候等对手朝自己举起武器，或在首轮交手后扰乱正面防守。
	if(!visible_enemy_guard(/datum/status_effect/buff/clash))
		if(known_enemy_guard())
			return "举架标记消失，等待架势解除"
		if(confirmed_parry_break())
			return "当前已有破绽"
		if(enemy.has_status_effect(/datum/status_effect/buff/weapon_binded))
			return "对方缠械占优"
		var/defending = enemy.cmode || (!enemy_has_controls() && (enemy.mob_can_parry || enemy.mob_can_dodge))
		if(!defending || !(enemy.mobility_flags & MOBILITY_STAND) || enemy.incapacitated() || !(enemy.dir & get_dir(enemy, position || fighter)))
			return "对方未正面防守"
		if(!length(recent_attack_intents) && isnull(windup_seen_at) && !high_defense_front(position))
			return "尚未交手"

/datum/z121_ai_fight/proc/try_offensive_feint(datum/status_effect/buff/clash/expected_guard)
	if(!validate() || !can_attempt_feint())
		return FALSE
	if(!apply_attack_mode(/datum/rmb_intent/feint))
		return FALSE
	var/revision = vision_revision
	stop_short_chase()
	if(!validate() || revision != vision_revision || !can_attempt_feint() || preserve_last_defense() || attack_unresolved())
		return FALSE
	var/datum/status_effect/buff/clash/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	if(expected_guard && guard != expected_guard)
		return FALSE
	var/after_parries = !!frequent_defense_intent("parry")
	var/high_front = high_defense_front()
	var/basis = guard ? "主动破架" : (recovering_stamina ? "回气破防" : feint_defense_signal())
	if(!basis)
		basis = frequent_defense_intent("dodge") ? "连续被闪避" : "正面试探"
	var/skip_reason = hand_ready() ? current_special_skip() : "当前手尚未恢复"
	var/still_duration = stationary_pressure() ? stationary_duration() : 0
	note_feint_option()
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	if(!fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	var/datum/z121_fight_watch/watch = feedback_watch()
	var/sequence = watch?.show_strike(strike_label("主动佯攻"), "结果未确认")
	feint_tactic_sequence = watch?.show_tactic("佯攻·结果未确认")
	note_skill_level(fighter.get_active_held_item())
	feints_attempted++
	feint_decisions[basis]++
	if(high_front)
		defense_feints++
	attack_progress()
	if(still_duration)
		stationary_feints++
	if(after_parries)
		recap_pressure_feints++
	if(!isnull(feint_step_until) && parry_step_tile == fighter.loc && world.time <= feint_step_until)
		recap_step_feints++
	reset_parry_step()
	record_defense_response("主动佯攻")
	if(skip_reason)
		recap_special_skips[skip_reason]++
	// 佯攻已经发出，但失去目击后不能再根据目标状态创建新的反击唤醒。
	if(!validate() || revision != vision_revision)
		return TRUE
	var/datum/status_effect/opened = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	watch?.show_strike_result(sequence, opened ? "制造破绽" : "未制造破绽")
	watch?.show_tactic(opened ? "佯攻·制造破绽" : "佯攻·未制造破绽", feint_tactic_sequence)
	var/list/feint_choice = log_actual_choice(take_attack_choice(/datum/rmb_intent/feint), world.time, opened ? "制造破绽" : "未制造破绽")
	if(dummy_record)
		var/list/row = dummy_record.event("佯攻", opened ? "制造破绽" : "未制造破绽")
		if(row)
			row["佯攻依据"] = basis
		stationary_decision_fields(row, still_duration)
		dummy_record.choice(row, feint_choice)
	if(opened)
		confirm_learned_choice(feint_choice, "制造破绽")
		feints_succeeded++
		if(high_front)
			defense_openings++
		if(still_duration)
			stationary_openings++
		track_feint_opening(opened)
		if(after_parries)
			recap_pressure_openings++
			pressure_feint_effect = own_feint_effect
	if(guard && QDELETED(guard))
		record_guard_break(FALSE, opened, !!still_duration)
	return TRUE

#undef Z121_FEINT_FOLLOWUP_WINDOW

#include "ai_fight_parry_steps.dm"
