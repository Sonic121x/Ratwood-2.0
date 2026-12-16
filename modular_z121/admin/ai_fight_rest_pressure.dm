// 只记录看见的对手接近动作，以及确实消耗自身耐力、推迟回气的防御。
// 序号独立于时间窗，供短跑结束后区分同一次追击和新压力。
/datum/z121_ai_fight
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
	if(dummy_level?.basic || QDELETED(fighter) || fighter.stamina <= spent_before || fighter.last_fatigued <= fatigue_before)
		return
	if(!recovering_stamina && spent_before <= 0)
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

// 受压时在完整防御预算之外多留三步跑动的费用。受困自救已有独立的费用上限。
/datum/z121_ai_fight/proc/rest_escape_budget(reserve)
	if(dummy_level?.basic || rest_reply_active || (!rest_sustained_pursuit() && !rest_repeated_interruptions()))
		return reserve
	var/step_cost = fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX ? 3 : 2
	return max(reserve, defense_reserve(0)) + 3 * step_cost

/datum/z121_ai_fight/proc/rest_pressure_gap()
	var/goal = 3
	if(rest_sustained_pursuit() || rest_repeated_interruptions())
		goal = 5
	else if(rest_chased_recently() || (!isnull(rest_interruption_at) && world.time <= rest_interruption_at + 4 SECONDS))
		goal = 4
	// 第一步按随时可走估计。若敌人能在我方转身和下次移动间连赶数步，保留再走一步的余量。
	if(rest_chased_recently() && observed_step_interval && world.time <= observed_step_at + max(0.5 SECONDS, observed_step_interval * 1.5))
		var/delay = max(world.tick_lag, fighter.cached_multiplicative_slowdown + 0.2 SECONDS)
		goal = max(goal, min(6, 2 + ceil(delay / observed_step_interval)))
	return goal

/datum/z121_ai_fight/proc/rest_pressure_reason()
	if(rest_repeated_interruptions())
		return "四秒内反复防御打断回气"
	if(rest_sustained_pursuit())
		return "一秒内连续追击"
	if(rest_chased_recently())
		return "对手主动接近"
	if(!isnull(rest_interruption_at) && world.time <= rest_interruption_at + 4 SECONDS)
		return "防御打断回气"
	return "常规间距"
