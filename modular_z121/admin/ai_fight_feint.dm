#define Z121_FEINT_FOLLOWUP_WINDOW (2 SECONDS)

/datum/z121_ai_fight
	var/datum/weakref/own_feint_effect
	var/feint_effect_until
	var/feint_converted = FALSE
	var/feints_converted = 0
	var/feint_followup_hits = 0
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

/datum/z121_ai_fight/proc/feint_plan(list/direct, reserve)
	feint_evaluated_at = world.time
	feint_rejection = feint_blocker()
	if(!feint_rejection && action_rejected(fighter.get_active_held_item(), "feint"))
		feint_rejection = "佯攻提交连续失败"
	if(feint_rejection)
		return
	var/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	var/resistance = recent_resistance(fighter.get_active_held_item())
	if(!guard && resistance == "dodge" && !expect_dodge(turn_ratings(), get_dist(fighter, enemy), 0))
		feint_rejection = "对方已无法闪避"
		return
	var/shield_parries = pressure_shield()
	var/high_front = !guard && high_defense_front()
	var/defended = high_front || shield_parries || resistance == "parry" || resistance == "dodge"
	// 首轮已有确切交锋、对方仍站在正面防守时即可比较。不会为此预支一次招架或破防。
	var/held_front = !guard && !defended && stationary_pressure() >= 0.75 && (recap_results["hit"] || recap_results["parry"] || recap_results["dodge"] || recap_casts_on_target)
	if(!guard && direct)
		if((high_front || resistance == "parry" || held_front) && secure_strike(direct) && !direct["start_delay"] && !direct["step"])
			feint_rejection = "优先可靠实伤"
			return
		// 频繁招架时也比较佯攻，后招仍须能绕开护位。
		if(!defended && (visible_shield_zone() || (!held_front && direct["score"] >= direct["base_score"] * 0.65)))
			feint_rejection = "优先直接出手"
			return
	var/list/reply = feint_followup(reserve, fighter.loc, guard || high_front || shield_parries || resistance == "parry" || held_front)
	if(!reply)
		feint_rejection = "两秒内无可靠后招"
		return
	// 后招评分已扣除等待时间，不试掷佯攻或读取对手的技能、属性。
	var/weight = defended ? 1.35 : (held_front ? 1 : 0.75)
	if(resistance == "parry" || resistance == "dodge")
		weight = 1.5
	var/list/plan = list(
		"feint" = TRUE,
		"break_parry" = high_front || resistance == "parry",
		"score" = reply["score"] * weight,
		"start_delay" = reply["start_delay"],
		"windup" = reply["windup"],
		"cost" = reply["cost"],
		"dodge_priority" = resistance == "dodge" && !guard,
		"weak_point" = reply["weak_point"],
		"body_chance" = reply["body_chance"],
		"wear_value" = reply["wear_value"],
		"parry_risk" = FALSE,
	)
	if(construct_policy && reply["species_score"])
		var/factor = plan["score"] / reply["species_score"]
		set_species_scores(plan, reply, reply["generic_score"] * factor, reply["generic_peak"] * factor)
	return plan

// 只替换可能继续被挡的正面普攻。佯攻仍须通过冷却、后招、耐力和误伤检查。
/datum/z121_ai_fight/proc/prefer_defense_feint(list/direct, list/feint)
	if(!direct?["parry_risk"] || direct["special"] || direct["control_followup"] || direct["area_value"] || !feint?["break_parry"])
		return FALSE
	return high_defense_front() && (frequent_defense_intent("parry") || feint["score"] >= direct["score"] * 0.75)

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
	for(var/swapping in list(FALSE, TRUE))
		var/list/replies = counter_plans(horizon, reserve, swapping, ratings, start_after, feint_setup = TRUE, position = position, allow_shield_strike = TRUE)
		for(var/list/reply as anything in replies)
			if(feint_reply_fits(reply, allow_pressure))
				options += list(reply)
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
	if(!validate() || revision != vision_revision || !can_attempt_feint())
		return FALSE
	var/datum/status_effect/buff/clash/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	if(expected_guard && guard != expected_guard)
		return FALSE
	var/after_parries = !!frequent_defense_intent("parry")
	var/high_front = high_defense_front()
	var/skip_reason = hand_ready() ? current_special_skip() : "当前手尚未恢复"
	var/still_duration = stationary_pressure() ? stationary_duration() : 0
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	if(!fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	note_skill_level(fighter.get_active_held_item())
	feints_attempted++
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
	if(!validate())
		return TRUE
	var/datum/status_effect/opened = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	var/list/feint_choice = log_actual_choice(take_attack_choice(/datum/rmb_intent/feint), world.time, opened ? "制造破绽" : "未制造破绽")
	if(dummy_record)
		var/list/row = dummy_record.event("佯攻", opened ? "制造破绽" : "未制造破绽")
		stationary_decision_fields(row, still_duration)
		dummy_record.choice(row, feint_choice)
	if(opened)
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
