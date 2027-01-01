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
	var/rest_closing_at
	var/rest_chased_since_step = FALSE
	var/rest_paid_parry_at
	var/rest_chase_buffer_at
	var/rest_parry_buffer_at
	var/critical_holding = FALSE
	var/critical_hold_fatigue
	var/last_gain_fatigue
	var/critical_holds = 0
	var/critical_resumes = 0
	var/gain_holds = 0
	// 只在这次突围动作的原生调用中存活。换手重建意图，不能凭同名招式沿用权限。
	var/list/rest_control_plan
	// 一次失败必须依次看到实走、追近和主敌造成的付费防御，按实际方向记录改道。
	var/datum/weakref/rest_retreat_foe
	var/turf/rest_progress_tile
	var/rest_progress_at
	var/rest_progress_direction
	var/rest_progress_chased_at
	var/rest_failed_at
	var/rest_failed_count = 0
	var/rest_failed_directions = 0

/datum/z121_ai_fight/proc/forget_rest_pursuit()
	rest_approach_at = null
	rest_approach_pair_at = null
	rest_last_step_closer = FALSE
	clear_rest_pressure()

// 变更对手、失联或被强制位移后，旧压力不能让下一次退步越过交锋限制。
/datum/z121_ai_fight/proc/clear_rest_pressure()
	clear_rest_retreat_failures()
	rest_closing_at = null
	rest_chased_since_step = FALSE
	rest_paid_parry_at = null
	rest_chase_buffer_at = null
	rest_parry_buffer_at = null

/datum/z121_ai_fight/proc/clear_rest_retreat_failures()
	if(!rest_retreat_foe)
		return
	rest_retreat_foe = null
	rest_progress_tile = null
	rest_progress_at = null
	rest_progress_direction = null
	rest_progress_chased_at = null
	clear_failed_rest_directions()

/datum/z121_ai_fight/proc/clear_failed_rest_directions()
	rest_failed_at = null
	rest_failed_count = 0
	rest_failed_directions = 0

// 只记实际到达的主动退步。斜向只走了半步、闪避、被推走或预选路线都不作证。
/datum/z121_ai_fight/proc/note_rest_retreat_progress(turf/from, turf/landing, turf/target, detour)
	if(!recovering_stamina || !uses_full_rest_tactics() || rest_reply_used || rest_control_used || !has_control() || is_searching() || !can_observe_enemy())
		return
	if(!from || !landing || !target || fighter.loc != landing || enemy.loc != target || from.z != landing.z || get_dist(from, landing) != 1)
		return
	if(get_dist(landing, target) < get_dist(from, target))
		return
	if(!detour && get_dist(landing, target) == get_dist(from, target))
		var/reach = max(1, visible_enemy_reach())
		if(!rest_clearance(landing, reach, rest_longest_intent(reach)))
			return
	if(rest_retreat_foe?.resolve() != enemy || (!isnull(rest_failed_at) && world.time > rest_failed_at + 2 SECONDS))
		clear_rest_retreat_failures()
	rest_retreat_foe = WEAKREF(enemy)
	rest_progress_tile = landing
	rest_progress_at = world.time
	rest_progress_direction = get_dir(from, landing)
	rest_progress_chased_at = null

// 同方向更远的一格在贴身追击下可能同样无效。位掩码区分直退和两侧斜退。
/datum/z121_ai_fight/proc/rest_retreat_failed(turf/origin, turf/step)
	if(!rest_failed_count || !origin || !step || rest_retreat_foe?.resolve() != enemy || isnull(rest_closing_at) || world.time > rest_closing_at + 1 SECONDS || world.time > rest_failed_at + 2 SECONDS)
		return FALSE
	return !!(rest_failed_directions & (1 << get_dir(origin, step)))

/datum/z121_ai_fight/proc/rest_buffer_reason()
	if(!isnull(rest_parry_buffer_at) && world.time <= rest_parry_buffer_at + 2 SECONDS)
		return "连续招架打断回气"
	if(!isnull(rest_chase_buffer_at) && world.time <= rest_chase_buffer_at + 2 SECONDS)
		return "对手持续追近"

// 只由实际付费并推迟了回耐的招架回执调用，不从闪避或对手起手推算。
/datum/z121_ai_fight/proc/note_rest_parry_pressure()
	if(!uses_rest_footwork() || is_searching() || rest_paid_parry_at == world.time)
		return
	if(!isnull(rest_paid_parry_at) && world.time <= rest_paid_parry_at + 4 SECONDS)
		rest_parry_buffer_at = world.time
	rest_paid_parry_at = world.time

// 距离在同一个移动回执中按我方同一位置计算。斜向重复信号已由 observe_enemy_step 排除。
/datum/z121_ai_fight/proc/observe_rest_approach(mob/living/source, closer, distance_reduced)
	if(dummy_level?.basic || source != enemy)
		return
	rest_last_retreat = null
	if(rest_retreat_target && rest_retreat_target != source.loc)
		// 横移并未让出新距离。只在同一移动回执中比较双方格距，不用朝向猜测。
		if(uses_rest_footwork() && isturf(source.loc) && rest_retreat_target.z == source.z && get_dist(fighter, rest_retreat_target) == get_dist(fighter, source) && (preserve_last_defense() || awaiting_defense_gain()))
			rest_retreat_target = source.loc
		else
			rest_retreat_target = null
	finish_blocked_wait()
	if(!closer || source.force_moving || source.moving_from_pull || source.pulledby || source.throwing || source.inertia_moving || source.zfalling || source.has_status_effect(/datum/status_effect/ice_slide))
		clear_rest_retreat_failures()
		rest_last_step_closer = FALSE
		// 普通横移中止追击，但不会抹去已经实付的招架。
		rest_closing_at = null
		rest_chased_since_step = FALSE
		rest_chase_buffer_at = null
		return
	// 斜向切入能用于预测出招，但只有实际缩短格距才允许续退。同拍只认一次。
	if(recovering_stamina && distance_reduced && rest_closing_at != world.time && uses_rest_footwork())
		if(rest_failed_count && (isnull(rest_closing_at) || world.time > rest_closing_at + 1 SECONDS))
			clear_failed_rest_directions()
		if(rest_progress_tile)
			if(fighter.loc == rest_progress_tile && world.time <= rest_progress_at + 1 SECONDS && rest_retreat_foe?.resolve() == source)
				rest_progress_chased_at = world.time
			else
				clear_rest_retreat_failures()
		if(!isnull(rest_closing_at) && world.time <= rest_closing_at + 1 SECONDS)
			rest_chase_buffer_at = world.time
		rest_closing_at = world.time
		rest_chased_since_step = TRUE
	if(rest_last_step_closer)
		rest_approach_pair_at = rest_approach_at
	rest_last_step_closer = TRUE
	rest_approach_at = world.time
	rest_pressure_serial++
	rest_approach_serial = rest_pressure_serial

// 招架、徒手招架、闪避均在原生防御调用返回前扣费。满耐力时第一次防御
// 没有打断既有恢复。零耗费、同拍未延后疲劳截止时间的追加击也不计。
/datum/z121_ai_fight/proc/observe_rest_defense(spent_before, fatigue_before, mob/living/attacker)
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
	// 先有一次独立的追近，再认这次实付。连击、旁人出手和原地耗耐不能反复累计。
	if(isnull(rest_progress_chased_at) || attacker != enemy || rest_retreat_foe?.resolve() != attacker || !recovering_stamina || rest_control_used || rest_reply_used)
		return
	if(is_searching() || !can_observe_enemy() || world.time > rest_progress_chased_at + 1 SECONDS)
		clear_rest_retreat_failures()
		return
	if(!isnull(rest_failed_at) && world.time > rest_failed_at + 2 SECONDS)
		clear_failed_rest_directions()
	rest_failed_directions |= 1 << rest_progress_direction
	rest_failed_at = world.time
	rest_failed_count++
	rest_progress_tile = null
	rest_progress_chased_at = null

/datum/z121_ai_fight/proc/rest_chased_recently(after_serial = 0)
	return rest_approach_serial > after_serial && !isnull(rest_approach_at) && world.time <= rest_approach_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_interrupted_recently(after_serial = 0)
	return rest_interruption_serial > after_serial && !isnull(rest_interruption_at) && world.time <= rest_interruption_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_sustained_pursuit()
	return !isnull(rest_approach_pair_at) && world.time <= rest_approach_pair_at + 1 SECONDS

/datum/z121_ai_fight/proc/rest_repeated_interruptions()
	return !isnull(rest_previous_interruption_at) && world.time <= rest_previous_interruption_at + 4 SECONDS

// 无出口只认本拍真正检查过的落点。连续追近或实付招架只是压力，另须目击仍有效的破绽。
/datum/z121_ai_fight/proc/can_answer_rest_pressure()
	if(dummy_level || !recovering_stamina || rest_reply_used || rest_control_used || isnull(rest_no_exit_at) || rest_no_exit_at != world.time || length(rest_escape_path))
		return FALSE
	if((!rest_buffer_reason() && !rest_refund_opening()) || rest_gain_near() || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || is_searching() || targeting_disabled() || recovering_from_clash())
		return FALSE
	if(moving || world.time < movement_ready_at() || !can_walk_for_combat() || !defense_available() || fighter.doing || fighter.restrained() || evading || unsafe_for_reply() || other_trap_on(fighter.loc))
		return FALSE
	if(fighter.loc != rest_escape_from || enemy.loc != rest_escape_target || !can_observe_enemy() || !rest_reply_opening())
		return FALSE
	return !enemy_attack_pending() && !enemy_hand_may_answer() && !known_enemy_guard() && !rest_reply_exposed() && !recent_ranged_pressure()

// 没有新追近时证据自然失效。单纯冻结、推算来招或两次扣费都不能代替被追上两轮。
/datum/z121_ai_fight/proc/ineffective_rest_pressure()
	if(rest_failed_count < 2 || isnull(rest_closing_at) || rest_retreat_foe?.resolve() != enemy)
		return FALSE
	if(world.time > rest_closing_at + 1 SECONDS || world.time > rest_failed_at + 1 SECONDS)
		return FALSE
	return !rest_gain_near() && !committed_threat() && !enemy_attack_pending()

// 只从本拍的正常退步入口调用。多步断线路线先走，不能被提前控制抢走。
/datum/z121_ai_fight/proc/try_ineffective_rest_control(turf/origin, turf/target, turf/step, list/route)
	if(!uses_full_rest_tactics() || rest_control_used || rest_reply_used || rest_control_plan || rest_escape_check != world.time || TICK_CHECK)
		return FALSE
	if(!step || (length(route) && (length(route) > 1 || rest_escape_length > 1 || route[1] != step)) || origin != fighter.loc || target != last_seen_tile || get_dist(origin, target) != 1)
		return FALSE
	if(!rest_retreat_failed(origin, step) || !ineffective_rest_pressure() || rest_escape_deadline() != INFINITY)
		return FALSE
	return try_rest_breakout(1, step, !length(route))

// 蓄力和踢击结算时重查现场，不能跨过换敌、接管或本人移位。
/datum/z121_ai_fight/proc/rest_control_ready(list/plan, verify_route = FALSE)
	if(!uses_full_rest_tactics() || !recovering_stamina || rest_reply_used || !has_control() || is_searching() || !ishuman(enemy) || !can_observe_enemy())
		return FALSE
	if(plan && (!rest_control_used || plan["control"] != control_revision || plan["vision"] != vision_revision || plan["opponent"] != enemy || plan["target"] != enemy.loc || plan["origin"] != fighter.loc))
		return FALSE
	if(moving || evading || !can_walk_for_combat() || fighter.doing || fighter.restrained() || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || !defense_available())
		return FALSE
	if(targeting_disabled() || enemy.buckled || enemy.anchored || enemy.throwing || !(enemy.mobility_flags & MOBILITY_STAND) || !fighter.Adjacent(enemy) || get_dist(fighter, enemy) != 1)
		return FALSE
	if(HAS_TRAIT(fighter, TRAIT_PACIFISM) || recovering_from_clash() || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	if(pawn_ground_danger(fighter.loc) || other_trap_on(fighter.loc) || enemy_attack_pending() || enemy_hand_may_answer() || rest_reply_exposed() || recent_ranged_pressure())
		return FALSE
	if(!plan)
		return TRUE
	if(plan["failed_step"] && !ineffective_rest_pressure())
		return FALSE
	return !rest_control_exit_open(plan["failed_step"], plan["detour"], verify_route && world.time != plan["started"])

// 追兵已反复抹掉的一格不等于新出口。绕墙断线、减少暴露或尚未失败的可用方向仍优先。
/datum/z121_ai_fight/proc/rest_control_exit_open(turf/failed_step, detour = FALSE, verify_route = FALSE)
	var/turf/origin = fighter.loc
	var/reach = max(1, visible_enemy_reach())
	var/datum/intent/longest = rest_longest_intent(reach)
	if(rest_clearance(origin, reach, longest) || (failed_step && !rest_retreat_failed(origin, failed_step)))
		return TRUE
	var/list/visible = turn_view()
	var/list/shooters = ranged_contacts(visible)
	var/shots = ranged_exposure(origin, shooters, visible)
	var/risk = group_exposure(origin)
	for(var/direction in GLOB.alldirs)
		var/turf/tile = get_step(origin, direction)
		if(!tile || pawn_ground_danger(tile) || !rest_escape_edge(origin, tile, shooters, visible, shots, risk))
			continue
		var/clear = rest_clearance(tile, reach, longest)
		var/farther = get_dist(tile, enemy) > get_dist(origin, enemy)
		if(!failed_step)
			if(clear || farther)
				return TRUE
			continue
		if(group_exposure(tile) < risk || ranged_exposure(tile, shooters, visible) < shots)
			return TRUE
		if(clear && (detour || get_dist(tile, enemy) <= reach))
			return TRUE
		if((clear || farther) && !rest_retreat_failed(origin, tile))
			return TRUE
	// 起手已完整寻路。跨拍结算前再查一次新开的多步出口，预算不足也撤销，不改写退路。
	if(verify_route && (!failed_step || detour))
		return plan_rest_escape(origin, last_seen_tile, reach, longest, shooters, visible, shots, risk, FALSE, 0, INFINITY, probe_only = TRUE)
	return FALSE

// 不把旁人当成撞墙机会。只有踢击能借可见实墙击倒，推搡和猛砸至少要能让出一格。
/datum/z121_ai_fight/proc/rest_push_landing(steps, kick = FALSE)
	var/turf/landing = enemy.loc
	var/direction = get_dir(fighter, enemy)
	for(var/i in 1 to steps)
		var/turf/tile = get_step(landing, direction)
		if(!tile || !sees(tile) || (locate(/mob/living) in tile) || pawn_ground_danger(tile) || tile.z121_automatic_transfer())
			return
		if(!landing.z121_walk_edge(enemy, tile))
			if(!tile.density)
				return
			if(landing == enemy.loc)
				return kick ? landing : null
			break
		landing = tile
	// 拒绝把长兵对手送回其射程内。强力踢击可额外击倒，蛇尾按实际推距判断。
	var/reach = visible_enemy_reach()
	if((reach && get_dist(fighter, landing) > reach) || (kick && HAS_TRAIT(fighter, TRAIT_STRONGKICK) && !HAS_TRAIT(fighter, TRAIT_LAMIAN_TAIL)))
		return landing

// 控制可以动用部分储备，但按最坏失手开销逐笔预留，支付下一次防守后也不能力竭。
/datum/z121_ai_fight/proc/rest_control_budget(delay = 0)
	var/datum/intent/incoming = expected_enemy_strike()
	if(incoming && rhythm_expected_at + (incoming.swingdelay_type ? incoming.swingdelay : 0) <= world.time + delay + world.tick_lag)
		return INFINITY
	return max(last_defense_budget(incoming), recent_defense_cost()) + 1

/datum/z121_ai_fight/proc/try_rest_breakout(distance, turf/failed_step, detour = FALSE)
	if(distance != 1 || rest_control_plan || rest_control_used || rest_reply_used)
		return FALSE
	if(!failed_step && (isnull(rest_no_exit_at) || rest_no_exit_at != world.time || length(rest_escape_path)))
		return FALSE
	if(fighter.loc != rest_escape_from || enemy.loc != rest_escape_target || world.time < max(movement_ready_at(), special_recovery_until) || attack_unresolved() || fighter.is_swinging() || !rest_control_ready())
		return FALSE
	if(failed_step && (!ineffective_rest_pressure() || rest_control_exit_open(failed_step, detour)))
		return FALSE
	if(!validate() || react_to_warnings())
		return TRUE
	var/list/plan = rest_hand_control(TRUE)
	if(!plan && hand_ready() && (INTENT_KICK in fighter.possible_mmb_intents) && !enemy.pulling)
		var/datum/intent/kick/kick_type = INTENT_KICK
		var/turf/landing = guard_kick_landing(fighter.loc)
		if(landing && landing == rest_push_landing(HAS_TRAIT(fighter, TRAIT_LAMIAN_TAIL) ? 2 : 1, TRUE) && can_spend_stamina(max(15, initial(kick_type.misscost)), rest_control_budget(initial(kick_type.swingdelay))))
			plan = list("kick" = TRUE, "landing" = landing, "reason" = "踢击突围")
	if(!plan)
		plan = rest_hand_control(FALSE)
	if(!plan)
		return FALSE
	plan["opponent"] = enemy
	plan["started"] = world.time
	plan["failed_step"] = failed_step
	plan["detour"] = detour
	plan["origin"] = fighter.loc
	plan["target"] = enemy.loc
	plan["vision"] = vision_revision
	plan["control"] = control_revision
	rest_control_plan = plan
	// 先扣机会再交给原生输入。被挡、挥空、中途撤销和换手失败都不能追加第二击。
	rest_control_used = TRUE
	if(failed_step)
		reset_rest_escape("尝试控制追兵")
	note_rest_decision("尝试控制", failed_step ? "连续退步仍被追上，[plan["reason"]]" : plan["reason"])
	if(plan["kick"])
		try_guard_kick(visible_enemy_guard(/datum/status_effect/buff/clash), plan["landing"], breakout = TRUE)
	else if(plan["offhand"])
		use_offhand_counter(plan["index"], fallback_plan = plan)
	else
		var/datum/intent/previous = fighter.a_intent
		if(apply_attack_intent(plan))
			perform_rest_control(plan, plan["intent"])
			// 未接管、未换装时才收回临时推搡或猛砸，不让下一次普通攻击沿用它。
			if(!QDELETED(src) && !QDELETED(previous) && has_control() && plan["control"] == control_revision && !fighter.atkswinging && fighter.a_intent == plan["intent"] && previous != fighter.a_intent)
				var/index = fighter.possible_a_intents.Find(previous)
				if(index)
					fighter.rog_intent_change(index)
	if(!QDELETED(src))
		rest_control_plan = null
		if(pilot_can_act() && !is_searching())
			schedule_extra_turn(urgent = TRUE)
	return TRUE

// 取最近两次独立防守实付中的较高值。实付已含过热修正，不再乘第二次。
// 没有近期样本时至少按一次基础招架预算。
/datum/z121_ai_fight/proc/recent_defense_cost(base)
	if(isnull(base))
		base = BASE_PARRY_STAMINA_DRAIN
		if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
			base = ceil(base * 1.5)
	if(isnull(defense_paid_at) || world.time > defense_paid_at + 4 SECONDS)
		return base
	if(isnull(previous_payment_at) || world.time > previous_payment_at + 4 SECONDS)
		return max(base, defense_payment)
	return max(base, defense_payment, previous_payment)

// 一次防守必须付完仍有余额。实付样本不再叠加温度或特质修正。
/datum/z121_ai_fight/proc/last_defense_budget(datum/intent/incoming)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return 0
	var/dodge = !fighter.mob_can_parry || HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || (incoming && !incoming.parriable_intent) || (fighter.d_intent == INTENT_DODGE && fighter.mob_can_dodge && (!incoming || incoming.dodgeable_intent))
	return recent_defense_cost(pilot_defense_cost(incoming, dodge, allow_profile = !!incoming))

/datum/z121_ai_fight/proc/preserve_last_defense(datum/intent/incoming)
	return uses_rest_footwork() && !HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && fighter.max_stamina - fighter.stamina <= last_defense_budget(incoming)

/datum/z121_ai_fight/proc/critical_hold_metrics()
	return list("不足一次防守留步" = critical_holds, "临近回耐留步" = gain_holds, "守位后恢复防守" = critical_resumes)

// 等待本次疲劳后的首笔实际恢复。恢复已开始时，不因生命处理的容差期多等两秒。
/datum/z121_ai_fight/proc/awaiting_defense_gain()
	return recovering_stamina && last_gain_fatigue != fighter.last_fatigued && rest_gain_near()

// 同一次疲劳截止时间只记一次。等待是主动决策，不计为接近失败或卡住。
/datum/z121_ai_fight/proc/hold_defense_line(critical)
	var/reason = critical ? "不足一次防守，保留距离" : "临近回耐，暂缓进入攻击线"
	defense_hold_at = world.time
	note_rest_hold(reason)
	finish_blocked_wait()
	if(isnull(critical_hold_fatigue) || critical_hold_fatigue != fighter.last_fatigued)
		critical_hold_fatigue = fighter.last_fatigued
		if(critical)
			critical_holds++
		else
			gain_holds++
		conserve_action(reason)
	critical_holding = critical
	if(rest_gain_near())
		protected_fatigue = fighter.last_fatigued
	return TRUE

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
