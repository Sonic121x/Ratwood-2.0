#define Z121_FEINT_FOLLOWUP_WINDOW (2 SECONDS)

/datum/z121_ai_fight
	var/pre_feint_rmb
	var/datum/weakref/own_feint_effect
	var/feint_effect_until
	var/feint_converted = FALSE
	var/feints_converted = 0
	var/feint_followup_hits = 0
	var/datum/special_intent/consuming_feint_special

// 成功佯攻先施加自身共享冷却。至少一手能在窗口内接上攻击并保留防御耐力才出招。
/datum/z121_ai_fight/proc/can_follow_feint()
	if(fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/start_after = max(world.tick_lag, CEILING(estimate_action_cooldown(CLICK_CD_FAST), SSfastprocess.wait))
	if(start_after >= Z121_FEINT_FOLLOWUP_WINDOW)
		return FALSE
	var/reserve = defense_reserve(Z121_FEINT_FOLLOWUP_WINDOW)
	var/list/ratings = list()
	if(counter_plan(Z121_FEINT_FOLLOWUP_WINDOW, reserve, FALSE, ratings, start_after))
		return TRUE
	return !isnull(counter_plan(Z121_FEINT_FOLLOWUP_WINDOW, reserve, TRUE, ratings, start_after))

/datum/z121_ai_fight/proc/track_feint_opening(datum/status_effect/opened)
	close_counter_window()
	guard_opening_effect = null
	own_feint_effect = WEAKREF(opened)
	feint_effect_until = opened.duration
	feint_converted = FALSE
	consuming_feint_special = null
	feint_opening_until = world.time + Z121_FEINT_FOLLOWUP_WINDOW
	enemy_opening_until = max(enemy_opening_until, feint_opening_until)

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

/datum/z121_ai_fight/proc/try_offensive_feint()
	if(!fighter.Adjacent(enemy) || !fighter.rmb_intent || !(/datum/rmb_intent/feint in fighter.possible_rmb_intents))
		return FALSE
	if(fighter.doing || releasing || fighter.is_swinging() || enemy.is_swinging() || evading || warned_turfs[fighter.loc])
		return FALSE
	if(world.time < max(fighter.next_move, special_recovery_until) || fighter.next_click >= world.time || HAS_TRAIT(fighter, TRAIT_PACIFISM) || fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	if(enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable) || enemy.has_status_effect(/datum/status_effect/buff/weapon_binded))
		return FALSE
	// 举架时可直接破架；其余时候等对手朝自己举起武器，或在首轮交手后扰乱正面防守。
	if(!visible_enemy_guard(/datum/status_effect/buff/clash) && !visible_shield_zone())
		var/defending = enemy.cmode || (!enemy_has_controls() && (enemy.mob_can_parry || enemy.mob_can_dodge))
		if(!defending || !(enemy.mobility_flags & MOBILITY_STAND) || enemy.incapacitated() || !(enemy.dir & get_dir(enemy, fighter)))
			return FALSE
		if(!length(recent_attack_intents) && isnull(windup_seen_at))
			return FALSE
	if(!can_follow_feint())
		return FALSE
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		if(!(fighter.rmb_intent.type in fighter.possible_rmb_intents))
			return FALSE
		pre_feint_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/feint)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		restore_feint_intent()
		return FALSE
	stop_short_chase()
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	restore_feint_intent()
	if(!fighter.has_status_effect(/datum/status_effect/debuff/feintcd))
		return FALSE
	feints_attempted++
	var/datum/status_effect/opened = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	if(opened)
		feints_succeeded++
		track_feint_opening(opened)
	validate()
	return TRUE

#undef Z121_FEINT_FOLLOWUP_WINDOW
