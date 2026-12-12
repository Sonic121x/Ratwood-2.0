#define Z121_FEINT_FOLLOWUP_WINDOW (2 SECONDS)

/datum/z121_ai_fight
	var/pre_feint_rmb
	var/datum/weakref/own_feint_effect
	var/feint_effect_until
	var/feint_converted = FALSE
	var/feints_converted = 0
	var/feint_followup_hits = 0
	var/datum/special_intent/consuming_feint_special

// 这里只比较佯攻成功后能接上的招式，不保留或执行这次预选。实际破绽出现时重新选招。
/datum/z121_ai_fight/proc/feint_plan(list/direct, reserve)
	if(!can_attempt_feint())
		return
	var/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	var/resistance = recent_resistance(fighter.get_active_held_item(), get_dist(fighter, enemy))
	var/shield_parries = pressure_shield()
	var/defended = shield_parries || resistance == "parry" || resistance == "dodge"
	if(!guard && direct)
		// 频繁招架时也比较佯攻，后招仍须能绕开护位。
		if(!defended && (visible_shield_zone() || direct["score"] >= direct["base_score"] * 0.65))
			return
	var/start_after = max(world.tick_lag, CEILING(estimate_action_cooldown(CLICK_CD_FAST), world.tick_lag))
	if(start_after >= Z121_FEINT_FOLLOWUP_WINDOW)
		return
	// 佯攻能打乱普通举架；单独存在的盾牌护位仍会拦截后招。
	var/list/ratings = turn_ratings()
	var/list/options = list()
	for(var/swapping in list(FALSE, TRUE))
		var/list/replies = counter_plans(Z121_FEINT_FOLLOWUP_WINDOW, reserve, swapping, ratings, start_after, feint_setup = TRUE)
		if(length(replies))
			options += replies
	var/hand_ready_at = fighter.active_hand_index == 1 ? fighter.next_lmove : fighter.next_rmove
	var/special_start = max(start_after, CEILING(hand_ready_at - world.time, world.tick_lag))
	if(special_start < Z121_FEINT_FOLLOWUP_WINDOW)
		var/list/specials = weapon_special_plans(reserve, Z121_FEINT_FOLLOWUP_WINDOW, special_start, TRUE)
		if(length(specials))
			options += specials
	var/list/reply = choose_safe_attack(options, preview = TRUE)
	if(reply?["try_sidestep"])
		reply = reply["fallback"]
	// 实际反击窗口也会放弃完全被护甲吸收的后招，不能靠这种预选虚高佯攻收益。
	if(!counter_strike_reliable(reply))
		return
	// 后招评分已扣除等待时间。只根据已观察到的防守调整，不读取对手属性或试掷成功率。
	var/weight = defended ? 1.35 : 0.75
	if(resistance == "parry")
		weight = 1.5
	return list("feint" = TRUE, "score" = reply["score"] * weight, "start_delay" = reply["start_delay"], "windup" = reply["windup"], "cost" = reply["cost"])

/datum/z121_ai_fight/proc/track_feint_opening(datum/status_effect/opened)
	close_counter_window()
	guard_opening_effect = null
	own_feint_effect = WEAKREF(opened)
	feint_effect_until = opened.duration
	feint_converted = FALSE
	consuming_feint_special = null
	feint_opening_until = min(feint_effect_until, world.time + Z121_FEINT_FOLLOWUP_WINDOW)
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

/datum/z121_ai_fight/proc/restore_feint_intent()
	if(pre_feint_rmb && istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		fighter.swap_rmb_intent(pre_feint_rmb)
	pre_feint_rmb = null

// 只辨认可见角色身上仍在显示的原生架势标记；盾牌收拢或举起过程中不能提前得知护位。
/datum/z121_ai_fight/proc/visible_enemy_guard(guard_type)
	var/datum/status_effect/buff/clash/guard = enemy.has_status_effect(guard_type)
	var/atom/marker = guard?.mob_effect
	if(marker?.alpha && marker.invisibility <= fighter.see_invisible && (marker in enemy.vis_contents) && can_observe_enemy())
		return guard

/datum/z121_ai_fight/proc/visible_shield_zone()
	var/datum/status_effect/buff/clash/limbguard/guard = visible_enemy_guard(/datum/status_effect/buff/clash/limbguard)
	return guard?.is_active ? guard.protected_zone : null

/datum/z121_ai_fight/proc/can_attempt_feint()
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || pressed_intent)
		return FALSE
	if(!fighter.Adjacent(enemy) || !fighter.rmb_intent || !(/datum/rmb_intent/feint in fighter.possible_rmb_intents))
		return FALSE
	if(!(fighter.rmb_intent.type in fighter.possible_rmb_intents))
		return FALSE
	if(fighter.doing || releasing || fighter.is_swinging() || enemy.is_swinging() || evading || warned_turfs[fighter.loc])
		return FALSE
	if(world.time < max(fighter.next_move, special_recovery_until) || fighter.next_click >= world.time || HAS_TRAIT(fighter, TRAIT_PACIFISM) || fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	if(enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable) || enemy.has_status_effect(/datum/status_effect/buff/weapon_binded))
		return FALSE
	// 举架时可直接破架；其余时候等对手朝自己举起武器，或在首轮交手后扰乱正面防守。
	if(!visible_enemy_guard(/datum/status_effect/buff/clash))
		var/defending = enemy.cmode || (!enemy_has_controls() && (enemy.mob_can_parry || enemy.mob_can_dodge))
		if(!defending || !(enemy.mobility_flags & MOBILITY_STAND) || enemy.incapacitated() || !(enemy.dir & get_dir(enemy, fighter)))
			return FALSE
		if(!length(recent_attack_intents) && isnull(windup_seen_at))
			return FALSE
	return TRUE

/datum/z121_ai_fight/proc/try_offensive_feint()
	if(!validate() || !can_attempt_feint())
		return FALSE
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		pre_feint_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/feint)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		restore_feint_intent()
		return FALSE
	stop_short_chase()
	var/datum/status_effect/buff/clash/guard = visible_enemy_guard(/datum/status_effect/buff/clash)
	var/skip_reason = hand_ready() ? current_special_skip() : "当前手尚未恢复"
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	restore_feint_intent()
	if(!fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	feints_attempted++
	record_parry_response("佯攻")
	if(skip_reason)
		recap_special_skips[skip_reason]++
	var/datum/status_effect/opened = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	log_actual_choice(take_attack_choice(/datum/rmb_intent/feint), world.time, opened ? "制造破绽" : "未制造破绽")
	if(opened)
		feints_succeeded++
		track_feint_opening(opened)
	if(guard && QDELETED(guard))
		record_guard_break(FALSE, opened)
	validate()
	return TRUE

#undef Z121_FEINT_FOLLOWUP_WINDOW
