// 只记录看见的对手接近动作，以及确实消耗自身耐力、推迟回气的防御。
// 序号独立于时间窗，避免同一次防守反复开启还击窗口。
/datum/z121_ai_fight
	var/defense_paid_at
	var/previous_payment_at
	var/defense_payment
	var/previous_payment
	var/rest_pressure_serial = 0
	var/rest_approach_serial = 0
	var/rest_interruption_serial = 0
	var/rest_approach_at
	var/rest_approach_pair_at
	var/rest_last_step_closer = FALSE
	var/rest_interruption_at
	var/rest_previous_interruption_at

/datum/z121_ai_fight/proc/forget_rest_pursuit()
	rest_approach_at = null
	rest_approach_pair_at = null
	rest_last_step_closer = FALSE

// 距离在同一个移动回执中按我方同一位置计算。斜向重复信号已由 observe_enemy_step 排除。
/datum/z121_ai_fight/proc/observe_rest_approach(mob/living/source, closer)
	if(dummy_level?.basic || source != enemy)
		return
	rest_last_retreat = null
	if(rest_retreat_target != source.loc)
		rest_retreat_target = null
	finish_blocked_wait()
	if(!closer || source.force_moving || source.moving_from_pull || source.pulledby || source.throwing || source.inertia_moving || source.zfalling || source.has_status_effect(/datum/status_effect/ice_slide))
		rest_last_step_closer = FALSE
		return
	if(rest_last_step_closer)
		rest_approach_pair_at = rest_approach_at
	rest_last_step_closer = TRUE
	rest_approach_at = world.time
	rest_pressure_serial++
	rest_approach_serial = rest_pressure_serial

// 招架、徒手招架、闪避均在原生防御调用返回前扣费。满耐力时第一次防御
// 没有打断既有恢复。零耗费、同拍未延后疲劳截止时间的追加击也不计。
/datum/z121_ai_fight/proc/observe_rest_defense(spent_before, fatigue_before)
	if(dummy_level?.basic || QDELETED(fighter) || fighter.stamina <= spent_before)
		return
	previous_payment_at = defense_paid_at
	previous_payment = defense_payment
	defense_payment = fighter.stamina - spent_before
	defense_paid_at = world.time
	if(fighter.last_fatigued <= fatigue_before || (!recovering_stamina && spent_before <= 0))
		return
	rest_previous_interruption_at = rest_interruption_at
	rest_interruption_at = world.time
	rest_pressure_serial++
	rest_interruption_serial = rest_pressure_serial

/datum/z121_ai_fight/proc/rest_chased_recently(after_serial = 0)
	return rest_approach_serial > after_serial && !isnull(rest_approach_at) && world.time <= rest_approach_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_interrupted_recently(after_serial = 0)
	return rest_interruption_serial > after_serial && !isnull(rest_interruption_at) && world.time <= rest_interruption_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_sustained_pursuit()
	return !isnull(rest_approach_pair_at) && world.time <= rest_approach_pair_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_repeated_interruptions()
	return !isnull(rest_previous_interruption_at) && world.time <= rest_previous_interruption_at + 4 SECONDS

// 取最近两次独立防守实付中的较高值。实付已含过热修正，不再乘第二次。
// 没有近期样本时至少按一次基础招架预算。
/datum/z121_ai_fight/proc/recent_defense_cost()
	var/base = BASE_PARRY_STAMINA_DRAIN
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		base = ceil(base * 1.5)
	if(isnull(defense_paid_at) || world.time > defense_paid_at + 4 SECONDS)
		return base
	if(isnull(previous_payment_at) || world.time > previous_payment_at + 4 SECONDS)
		return max(base, defense_payment)
	return max(base, defense_payment, previous_payment)

/datum/z121_ai_fight/proc/saving_stamina()
	if(dummy_level?.basic || HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	var/left = fighter.max_stamina - fighter.stamina
	return recovering_stamina || left < fighter.max_stamina * 0.5 || (left < fighter.max_stamina * 0.7 && left - 2 * recent_defense_cost() <= defense_reserve(0))

// 只短暂推迟重复受阻或会透支下一轮防守的进攻。把截止时间固定在实际支出上，
// 即使自然恢复被冻结，也不会靠反复选中同一招无限延长等待。
/datum/z121_ai_fight/proc/defer_costly_trade(list/plan)
	if(!plan || plan["gap"] || plan["utility"] || plan["step"] || plan["try_sidestep"] || plan["feint"] || plan["control_followup"] || plan["area_value"] || plan["hobble_value"] || plan["wear_trial"])
		return FALSE
	if(!saving_stamina() || rest_reply_opening() || own_feint_active() || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
		return FALSE
	var/blocked = plan["parry_risk"] && frequent_defense_intent("parry")
	var/costly = plan["windup"] && !can_spend_stamina(plan["cost"], defense_reserve(0) + 2 * recent_defense_cost())
	if(!blocked && !costly && !plan["armor_stops"])
		return FALSE
	if(!rest_gain_near() && ((!blocked && !costly) || world.time >= last_commit_at + 2 SECONDS))
		return FALSE
	conserve_action(blocked ? "反复招架" : (costly ? "暂缓高耗慢招" : "暂缓磨甲"))
	defense_hold_at = world.time
	end_ready_opportunity(TRUE)
	return TRUE
