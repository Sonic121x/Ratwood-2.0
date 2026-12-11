/datum/z121_ai_fight
	var/pre_feint_rmb

/datum/z121_ai_fight/proc/restore_feint_intent()
	if(pre_feint_rmb && istype(fighter.rmb_intent, /datum/rmb_intent/feint))
		fighter.swap_rmb_intent(pre_feint_rmb)
	pre_feint_rmb = null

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
	if(!enemy.has_status_effect(/datum/status_effect/buff/clash))
		var/defending = enemy.cmode || (!enemy.client && (enemy.mob_can_parry || enemy.mob_can_dodge))
		if(!defending || !(enemy.mobility_flags & MOBILITY_STAND) || enemy.incapacitated() || !(enemy.dir & get_dir(enemy, fighter)))
			return FALSE
		if(!length(recent_attack_intents) && isnull(windup_seen_at))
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
	var/opened = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	if(opened)
		feints_succeeded++
	if(!validate())
		return TRUE
	// 原生佯攻成功会亮出破绽并施加点击冷却。只在看见结果后才留出追击机会。
	if(opened)
		record_feint_opening()
		return TRUE
	return TRUE
