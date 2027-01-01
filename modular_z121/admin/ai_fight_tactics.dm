/datum/z121_ai_fight
	var/original_zone
	var/original_aimheight
	var/ai_zone
	var/attacker_standing_when_aimed
	var/target_standing_when_aimed
	var/next_special_check = 0
	var/observed_step_at
	var/observed_step_dir
	var/previous_step_dir
	var/observed_step_interval
	var/straight_steps = 0
	var/alternating_steps = FALSE
	var/turf/return_tile
	var/special_recovery_until = 0
	var/recovering_stamina = FALSE
	var/list/recent_attack_intents = list()
	var/datum/special_intent/started_special
	var/datum/status_effect/buff/clash/limbguard/prepared_guard

// 留下四分之一耐力兜底，再按眼前可能用到的防御留出开销。
/datum/z121_ai_fight/proc/defense_reserve(opening)
	var/minimum = fighter.max_stamina * 0.25
	if(is_admin_pilot())
		minimum = max(minimum, min(fighter.max_stamina * 0.5, 2 * recent_defense_cost() + 1))
	var/allowance = BASE_PARRY_STAMINA_DRAIN
	var/datum/intent/incoming = is_searching() ? null : enemy.used_intent
	var/winding_up = incoming && enemy_attack_pending()
	if(opening && fighter.mob_can_parry && !fighter.pulledby && !fighter.pulling && !HAS_TRAIT(fighter, TRAIT_NODEF) && !HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS))
		for(var/obj/item/rogueweapon/shield/shield in fighter.held_items)
			if(!shield.obj_broken && shield.can_parry)
				return minimum
	if(!opening && winding_up && incoming && !incoming.tranged && !incoming.no_attack && get_dist(fighter, enemy) <= incoming.reach + 1)
		if(incoming.masteritem?.wbalance == WBALANCE_HEAVY || incoming.swingdelay >= 0.8 SECONDS || !incoming.parriable_intent)
			allowance += 8 // 原生闪避的基础耗费，实际消耗仍由 do_dodge 结算。
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		allowance = ceil(allowance * 1.5)
	return min(minimum + allowance, fighter.max_stamina * 0.5)

// stamina 记录已经花掉的耐力。不同的停手、复攻阈值防止在储备线上来回切换。
/datum/z121_ai_fight/proc/should_conserve_stamina(reserve)
	var/available = fighter.max_stamina - fighter.stamina
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		available = INFINITY
	if(!dummy_level?.basic)
		var/stop_budget = max(reserve, defense_reserve(0))
		rest_resume_budget = resume_combat_budget(stop_budget)
		var/low = available <= stop_budget + fighter.max_stamina * 0.05 || anticipate_rest(available, stop_budget)
		set_recovery(available < rest_resume_budget && (recovering_stamina || low), reserve)
		return recovering_stamina
	var/resume_margin = reserve <= fighter.max_stamina * 0.25 ? 0.10 : 0.30
	if(available <= reserve + fighter.max_stamina * 0.05)
		set_recovery(TRUE, reserve)
	else if(available >= reserve + fighter.max_stamina * resume_margin)
		set_recovery(FALSE, reserve)
	else
		set_recovery(recovering_stamina, reserve)
	return recovering_stamina

/datum/z121_ai_fight/proc/set_recovery(active, reserve)
	dummy_record?.recovery(reserve, recovering_stamina, active)
	if(active == recovering_stamina)
		return
	recovering_stamina = active
	if(active && prepared_guard)
		review_rest_shield()
	if(!dummy_level?.basic)
		change_rest_phase(active)
	note_recovery_clock()
	if(!active)
		rest_reply_used = FALSE
		critical_rest_used = FALSE
		rest_step_used = FALSE
		rest_retreat_target = null
		if(!ishuman(enemy))
			defensive_cutoff = null
		if(isnull(retreated_at))
			blocked_retreat = FALSE

/datum/z121_ai_fight/proc/can_spend_stamina(cost, reserve)
	return can_afford_cost(cost, reserve, fighter.max_stamina - fighter.stamina)

/datum/z121_ai_fight/proc/estimated_stamina_cost(cost)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return 0
	// 过热时按原生额外耗费向上预留；体质减耗仍由 stamina_add 实际结算。
	return fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX ? ceil(cost * 1.5) : cost

// 预估只替换本次比较的余额，不能改变防守门槛或实际支付入口。
/datum/z121_ai_fight/proc/can_afford_cost(cost, reserve, available)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return TRUE
	if(isnull(available))
		available = fighter.max_stamina - fighter.stamina
	var/remaining = available - estimated_stamina_cost(cost)
	return remaining >= reserve && (remaining > 0 || cost <= 0 || !is_admin_pilot())

/datum/z121_ai_fight/proc/attack_cost(datum/intent/intent, obj/item/weapon, mode)
	return attack_release_cost(intent, weapon, mode) + intent.misscost + intent.chargedrain

/datum/z121_ai_fight/proc/attack_release_cost(datum/intent/intent, obj/item/weapon, mode)
	var/cost = intent.releasedrain
	mode = mode || fighter.rmb_intent?.type
	var/strong = ispath(mode, /datum/rmb_intent/strong)
	var/swift = ispath(mode, /datum/rmb_intent/swift)
	if(!weapon && (strong || swift))
		cost = ceil(cost * 6)
	else if(weapon && (strong || (swift && intent.clickcd > CLICK_CD_INTENTCAP)))
		cost += EXTRA_STAMDRAIN_SWIFSTRONG
	return cost

// 第三击通过原生换手直接跟出另一击；选招时按即将使用的那只手核对双持资格。
/datum/z121_ai_fight/proc/dual_finisher_due(obj/item/weapon, swapping, delay = 0)
	if(dummy_level?.basic)
		return
	if(!HAS_TRAIT(fighter, TRAIT_DUALWIELDER) || fighter.dualwield_processing || fighter.dualwield_attack_count < 2 || world.time + delay >= fighter.dualwield_resets_in)
		return
	var/obj/item/other = swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item()
	if(weapon)
		if(!fighter.can_dualwield(weapon, other) || fighter.check_arm_grabbed(swapping ? fighter.active_hand_index : fighter.get_inactive_hand_index()))
			return
	else if(other)
		return
	return TRUE

/datum/z121_ai_fight/proc/planned_paired_intent(obj/item/weapon, swapping, delay = 0)
	if(!dual_finisher_due(weapon, swapping, delay))
		return
	var/datum/intent/paired = swapping ? fighter.a_intent : fighter.o_intent
	var/list/choices = swapping ? fighter.possible_a_intents : fighter.possible_offhand_intents
	if(!QDELETED(paired) && (paired in choices))
		return paired
	// 装备变更后副手索引可能越界，原生换成主手时会回退到首个意图。
	var/hand = swapping ? fighter.active_hand_index : fighter.get_inactive_hand_index()
	var/index = hand == 1 ? fighter.l_index : fighter.r_index
	if(length(choices) && index)
		return choices[index > length(choices) ? 1 : index]

/datum/z121_ai_fight/proc/next_attack_cost(datum/intent/intent, obj/item/weapon, swapping = FALSE, mode, delay = 0, datum/intent/paired_intent, per_payment = FALSE)
	// 尚未选招的移动预算不能沿用上一击的额外耗耐。按下后必须按实际姿态复核。
	if(!mode && !pressed_intent && (fighter.rmb_intent?.type in fighter.possible_rmb_intents) && (/datum/rmb_intent/feint in fighter.possible_rmb_intents))
		mode = /datum/rmb_intent/feint
	if(!paired_intent)
		paired_intent = planned_paired_intent(weapon, swapping, delay)
		if(!paired_intent && dual_finisher_due(weapon, swapping, delay))
			return INFINITY
	// 原生分别扣除蓄力、释放、失误和双持费用。逐笔取整后的结果只能直接与余额比较。
	if(per_payment)
		var/total = estimated_stamina_cost(intent.chargedrain) + estimated_stamina_cost(attack_release_cost(intent, weapon, mode)) + estimated_stamina_cost(intent.misscost)
		if(paired_intent)
			total += estimated_stamina_cost(3) + estimated_stamina_cost(attack_release_cost(paired_intent, paired_intent.masteritem, mode)) + estimated_stamina_cost(paired_intent.misscost)
		return total
	var/cost = attack_cost(intent, weapon, mode)
	if(paired_intent)
		cost += 3 + attack_cost(paired_intent, paired_intent.masteritem, mode) - paired_intent.chargedrain
	return cost

/datum/z121_ai_fight/proc/attack_windup(datum/intent/intent)
	var/charge = intent.get_chargetime()
	return charge + (charge ? SSfastprocess.wait : 0) + (intent.swingdelay_type ? intent.swingdelay : 0)

/datum/z121_ai_fight/proc/usable_attack_intent(datum/intent/intent, obj/item/weapon, swapping = FALSE, check_cleave = TRUE, mob/living/opponent = enemy)
	if(istype(weapon, /obj/item/rogueweapon/shield) && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	if(!melee_intent(intent, weapon))
		return FALSE
	if(istype(intent, /datum/intent/effect/hobble) && !ishuman(opponent))
		return FALSE
	if(!intent.allow_offhand && ((swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item()) || fighter.get_num_arms(FALSE) < 2))
		return FALSE
	if(check_cleave && intent.cleave && !cleave_safe(intent.cleave, enemy, intent.cleave.get_cleave_turfs(fighter, get_turf(enemy))))
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/can_afford_attack(mode)
	if(rest_control_plan)
		return rest_control_affordable(mode)
	var/datum/intent/intent = fighter.a_intent
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!usable_attack_intent(intent, weapon))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash))
		// 带架势主动砍击会触发 bad_guard，额外损失整条耐力的两成。
		return FALSE
	var/delay = pressed_intent ? remaining_press_windup() : attack_windup(intent)
	var/reserve = defense_reserve(opening_time_left())
	// 蓄力、换手或侧移后，按实际出手时两击各自的横扫范围重新预留。
	var/datum/intent/paired
	if(!duel && !recovering_stamina && length(opponents) >= 3)
		paired = planned_paired_intent(weapon, FALSE, delay)
		reserve += cleave_extra_reserve(intent) + cleave_extra_reserve(paired)
	if(can_spend_stamina(next_attack_cost(intent, weapon, mode = mode, delay = delay, paired_intent = paired), limited_reply_budget(reserve)))
		return TRUE
	// 负担不起一招高消耗攻击不代表必须退出交锋。
	if(dummy_level?.basic)
		set_recovery(TRUE, reserve)
	return FALSE

// 只在原生武器或空手攻击流程开始时计数，反复寻路、预选或取消蓄力不会改变下一招。
/datum/z121_ai_fight/proc/record_attack_intent(mob/living/attacker, atom/victim, secondary_arg, obj/item/weapon)
	SIGNAL_HANDLER
	if(victim != enemy || !begin_attack_outcome(attacker.used_intent, weapon))
		return
	dummy_level?.note_strike(world.time)
	recap_intents[attacker.used_intent.name]++
	if(ishuman(victim))
		recap_aim[parse_zone(attacker.zone_selected)]++
	var/datum/z121_melee_attempt/attempt = new
	attempt.disabled_target = targeting_disabled()
	if(enemy.stat == DEAD)
		attempt.after_death = TRUE
		finisher_event("普通死亡后新增出手")
	else
		committed_attack(attempt.disabled_target)
	attempt.side_hand = fighter.active_hand_index != original_hand
	if(attacker.dualwield_processing && length(recent_attack_intents))
		// 双持追加击沿用首击的窗口，即使首击已被挡下或原窗口在前摇期间结束。
		var/datum/z121_melee_attempt/first = recent_attack_intents[length(recent_attack_intents)]
		recap_paired_attacks++
		attempt.paired_first_hit = first.result == "hit"
		attempt.after_parries = first.after_parries
		attempt.strike_kind = first.follow_kind
		attempt.choice_row = first.choice_row
		attempt.counter_window = first.counter_window
	else if(!attempt.after_death)
		record_defense_response("普攻·[attacker.used_intent.name]（[attacker.rmb_intent?.name || "无姿态"]）")
		attempt.after_parries = !!frequent_defense_intent("parry")
		attempt.strike_kind = planned_strike_kind
		attempt.follow_kind = planned_follow_kind
		attempt.quick_wear = planned_quick_wear
		attempt.swift_gain = planned_swift_gain
		attempt.choice_row = record_pressure_strike(attempt)
		attempt.counter_window = pending_counter()
		record_counter_attack(attempt.counter_window, offhand_reply_active ? "副手" : "主手")
	attempt.intent_type = attacker.used_intent.type
	attempt.mode_type = attacker.rmb_intent?.type
	attempt.aimed_zone = attacker.zone_selected
	attempt.weapon_ref = weapon ? WEAKREF(weapon) : null
	attempt.distance = get_dist(fighter, victim)
	attempt.started_at = world.time
	if(player)
		var/datum/z121_fight_watch/watch = feedback_watch()
		attempt.strike_sequence = watch?.show_strike(strike_label(attacker.used_intent.name, attempt.aimed_zone, attacker.rmb_intent?.name))
	record_intent_attempt(attempt, attacker.used_intent)
	observe_finisher_strike(attempt, attacker.used_intent)
	if(focus_helmet())
		note_helmet_attempt(attempt)
	recent_attack_intents += attempt
	if(length(recent_attack_intents) > 4)
		recent_attack_intents.Cut(1, 2)

// 先锁定最高分的一成以内。仅在主动进攻时用实战闪避反馈破同分，反击仍先比较时机。
/datum/z121_ai_fight/proc/best_attack_plan(list/plans)
	if(!length(plans))
		return
	if(construct_policy == /datum/species/construct/metal)
		plans = filter_head_gambles(plans)
	var/peak = 0
	for(var/list/plan as anything in plans)
		peak = max(peak, plan["score"])
	var/list/best
	var/best_priority
	for(var/list/plan as anything in plans)
		if(plan["score"] <= 0 || plan["score"] < peak * 0.90)
			continue
		var/priority = plan["dodge_priority"] || 0
		if(plan["swift_gain"] && !plan["uncertain"] && !plan["rhythm_risk"])
			priority += 0.5
		if(plan["rhythm_risk"] || plan["armor_stops"] || plan["gap"])
			priority = min(0, priority)
		if((plan["shin_chase"] || plan["axe_pressure"] || plan["break_parry"]) && !plan["rhythm_risk"])
			priority += 0.5
		if((plan["stationary_heavy"] || plan["stationary_bypass"]) && !plan["rhythm_risk"])
			priority += 0.25
		if(best && priority < best_priority)
			continue
		if(best && priority == best_priority)
			var/delay = plan["windup"] + plan["start_delay"]
			var/best_delay = best["windup"] + best["start_delay"]
			if(delay > best_delay)
				continue
			if(delay == best_delay && (plan["cost"] > best["cost"] || (plan["cost"] == best["cost"] && plan["score"] <= best["score"])))
				continue
		best = plan
		best_priority = priority
	return best

/datum/z121_ai_fight/proc/apply_attack_intent(list/plan)
	if(player && !pilot_can_act())
		return FALSE
	var/index = plan["index"]
	var/datum/intent/selected = plan["intent"]
	if(!index || index > length(fighter.possible_a_intents) || fighter.possible_a_intents[index] != selected || selected.masteritem != fighter.get_active_held_item())
		return FALSE
	if(fighter.a_intent != selected || fighter.used_intent != selected)
		hands_changed = TRUE
		fighter.rog_intent_change(index)
	return fighter.a_intent == selected && fighter.used_intent == selected && apply_paired_intent(plan, selected)

// 只按本场最近四次真实攻击判断对手的防守，不把一次招架加一次闪避算成连续招架。
// 返回最近被该种防守拦下的意图。换手或变距不清除对手的防守倾向。
/datum/z121_ai_fight/proc/frequent_defense_intent(kind)
	var/count = length(recent_attack_intents)
	if(count < 2)
		return
	var/defenses = 0
	var/last_defended
	for(var/i = count, i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS)
			break
		if(attempt.result == kind)
			defenses++
			last_defended = last_defended || attempt.intent_type
			if((i == count - 1 && defenses == 2) || defenses >= 3)
				return last_defended

// 换手会重建意图实例。按武器实例和意图类型回看该招最近两次，另一只手的出招不打断记录。
/datum/z121_ai_fight/proc/failed_dodge_mode(datum/intent/intent)
	if(!intent?.dodgeable_intent || !frequent_defense_intent("dodge"))
		return
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/latest_mode
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS)
			break
		if(attempt.weapon_ref != weapon_ref || attempt.intent_type != intent.type)
			continue
		if(attempt.result != "dodge" || !attempt.mode_type)
			return
		if(latest_mode)
			return latest_mode == attempt.mode_type ? latest_mode : null
		latest_mode = attempt.mode_type

/datum/z121_ai_fight/proc/recent_resistance(obj/item/weapon)
	var/count = length(recent_attack_intents)
	if(count < 2)
		return
	if(frequent_defense_intent("parry"))
		return "parry"
	if(frequent_defense_intent("dodge"))
		return "dodge"
	var/datum/z121_melee_attempt/latest = recent_attack_intents[count]
	var/datum/z121_melee_attempt/prior = recent_attack_intents[count - 1]
	if(world.time >= prior.started_at + 8 SECONDS || latest.weapon_ref != prior.weapon_ref || latest.weapon_ref != (weapon ? WEAKREF(weapon) : null))
		return
	if(latest.result == "range" && prior.result == "range")
		return "range"

// 预估主、副手时共用普攻的精度、距离、耐力和姿态评分，不临时换手或改变瞄准区。
/datum/z121_ai_fight/proc/rank_attack_intents(list/intents, obj/item/weapon, distance, threatened, opening, reserve, other_hand_ready, list/armor_by_type, swapping = FALSE, start_after = 0, require_contact = FALSE, feint_setup = FALSE, turf/position, immediate_only = FALSE)
	var/list/plans = list()
	var/best_gap = INFINITY
	var/list/modes = normal_attack_modes()
	require_contact = require_contact || guard_reply_available() || feint_setup || world.time < feint_opening_until
	// 只共享同拍、原地、立即出手的基础姿态评分。等待、补步、佯攻后招及实际提交各自复核。
	var/reuse = opening && !start_after && !feint_setup && (!position || position == fighter.loc) && turn_cache_valid() && armor_by_type == cached_ratings
	// 只在本手普通进攻中尝试瞬发强力。反击、换手预览和追击不把站桩当作破绽时间。
	if(stationary_active && !dummy_level && weapon && !swapping && !require_contact && !opening && !position && !start_after && !threatened && !other_hand_ready && !pursuit_time_left())
		if(stationary_unanswered() && !fighter.pulledby && !fighter.pulling && fighter.stamina <= fighter.max_stamina * 0.45 && (fighter.rmb_intent?.type in fighter.possible_rmb_intents) && (/datum/rmb_intent/strong in fighter.possible_rmb_intents) && !(/datum/rmb_intent/strong in modes))
			modes[/datum/rmb_intent/strong] = "stationary"
	var/adapt_to = (feint_setup || world.time < feint_opening_until) ? null : recent_resistance(weapon)
	for(var/index in 1 to length(intents))
		var/datum/intent/candidate = intents[index]
		if(!usable_attack_intent(candidate, weapon, swapping, check_cleave = !position))
			continue
		var/gap = max(0, distance - candidate.reach)
		var/slow = protected_swing(candidate)
		// 远处只为追击选距离，不把尚未进入射程的慢招记成一次放弃。
		if(gap && slow)
			continue
		if(!gap && distance && !attack_lane_clear(position || fighter.loc, enemy.loc, candidate))
			if(slow)
				note_slow_skip("攻击线受阻")
				continue
			gap = 1
		if(((opening || position || immediate_only) && gap) || gap > best_gap)
			continue
		var/windup = attack_windup(candidate)
		// 回气、起身自救和打断引导都不等前摇。提前过滤，省去无用的落点、姿态和全身护甲计算。
		if(immediate_only && windup)
			continue
		if(opening && windup >= opening)
			if(slow)
				note_slow_skip("安全时间不足")
			continue
		var/coverage = 1
		// 长挥击在 score_attack_modes 中严格核对全部落点，不能套用快攻试探的折价。
		if(!gap && !slow)
			coverage = strike_coverage(candidate, start_after + windup, feint_setup, position, ignore_penalty = !!range_penalty(candidate, distance))
			if(isnull(coverage))
				// 刚变向时允许快攻试探，不能以不确定的落点预支一次佯攻。
				if(require_contact)
					continue
				coverage = 1 / (1 + start_after + windup)
			if(!coverage)
				continue
		if((position || feint_setup || immediate_only) && coverage < 1)
			continue
		var/uncertain = coverage < 1
		// 摧毁等重蓄力要留出蓄满的一拍。普通收招只提供时间，不保证对方无法移动或招架。
		if(!gap && istype(candidate, /datum/intent/mace/smash/crush) && can_read_melee_cues())
			if(uncertain || threatened || other_hand_ready || max(opening, stable_target_time() - start_after) < windup + world.tick_lag)
				continue
		// 反击补步只解决原格的射程或线路问题。首击能命中时仍需核对追加击。
		// 贴身踢击需要补一步，即使原位已够得着，破架后的长兵后招也要保留。
		if(opening && !feint_setup && position && position != fighter.loc && !watched_guard && attack_lane_clear(fighter.loc, enemy.loc, candidate) && strike_coverage(candidate, start_after + windup, position = fighter.loc) == 1)
			var/datum/intent/second = planned_paired_intent(weapon, swapping, start_after + windup)
			if(!second || pair_fits(candidate, second, swapping, start_after + windup, feint_setup, fighter.loc))
				continue
		var/key = reuse ? "modes_[REF(candidate)]_[opening]_[reserve]_[windup]_[swapping]_[other_hand_ready]" : null
		var/list/choices = key ? armor_by_type[key] : null
		if(isnull(choices))
			choices = score_attack_modes(candidate, distance, windup, opening, reserve, modes, armor_by_type, other_hand_ready, swapping, start_after, feint_setup, position)
			if(key)
				armor_by_type[key] = choices || list()
		else
			mode_reuses++
		if(!length(choices))
			continue
		if(!opening && threatened)
			coverage /= 1 + windup
		if(adapt_to == "range")
			coverage *= (1 + clamp(candidate.reach - distance, 0, 2)) / (1 + windup / CLICK_CD_FAST)
		if(isanimal(enemy))
			var/rating = animal_armor_rating(weapon ? candidate.blade_class : candidate.item_d_type)
			coverage *= attack_feedback_weight(candidate, null, distance, rating)
		var/area_value = 0
		var/group_weight = 1
		var/shove = istype(candidate, /datum/intent/mace/smash) && ward_smash_possible(candidate, position || fighter.loc)
		if(!gap && !duel && opponent_count() > 1)
			if(candidate.cleave && (!position || position == fighter.loc))
				var/list/others = list()
				if(!cleave_safe(candidate.cleave, enemy, candidate.cleave.get_cleave_turfs(fighter, get_turf(enemy)), others))
					continue
				var/other_targets = 0
				for(var/mob/living/other as anything in others)
					if(!spell_direct_protected(other))
						other_targets++
				area_value = 0.45 * min(other_targets, candidate.cleave.max_targets || 3, 3)
			if(windup)
				group_weight = group_risk(start_after + windup)
		for(var/list/base as anything in choices)
			if(!gap && action_rejected(weapon, candidate.type, base["mode"], base["zone"]))
				continue
			if(!dummy_level?.basic && !shove && !area_value && !spell_attack_useful(base))
				continue
			if(istype(candidate, /datum/intent/effect/hobble) && uncertain)
				// 预判无法覆盖折返落点时，不能靠赌减速压过可靠快攻。
				continue
			if(gap < best_gap)
				plans.Cut()
				best_gap = gap
			// 站位折价和落点标志只属于这次比较，不能写回共用候选。
			var/list/choice = key ? base.Copy() : base
			choice["index"] = index
			choice["intent"] = candidate
			choice["gap"] = gap
			choice["uncertain"] = uncertain
			choice["score"] *= coverage * group_weight * (1 + area_value) * spell_contact_weight(choice)
			if(shove)
				choice["ward_push"] = TRUE
			if(area_value)
				choice["area_value"] = area_value
			if(coverage < 1 && choice["dodge_priority"] > 0)
				choice["dodge_priority"] = 0
			plans += list(choice)
	return plans

// 只记实际发动的近四击。遇到同一把武器的新失手、护甲变化或距离变化，旧成绩不再保护该招。
/datum/z121_melee_attempt
	var/intent_type
	var/mode_type
	var/started_at
	var/result
	var/datum/weakref/weapon_ref
	var/aimed_zone
	var/zone
	var/distance
	var/rating
	var/damage_confirmed_at
	var/damage_generation
	var/damage_type
	var/damage_before
	var/armor_key
	var/datum/weakref/part_ref

/datum/z121_ai_fight/proc/attack_feedback_weight(datum/intent/intent, zone, distance, rating)
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/repeats = 0
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(attempt.weapon_ref != weapon_ref || attempt.distance != distance || world.time >= attempt.started_at + 8 SECONDS)
			break
		if(attempt.intent_type != intent.type || attempt.result == "parry" || attempt.result == "dodge")
			continue
		if(!isnull(attempt.damage_confirmed_at) && attempt.zone == zone && attempt.rating == rating)
			// 连续打伤同一处四肢但对手仍然存活时，改比头颈及其他致命弱点。
			// 实伤并非无效命中，没有更好选项时仍允许继续。
			if(!attempt.disabled_target || !targeting_disabled() || check_zone(zone) == BODY_ZONE_HEAD || check_zone(zone) == BODY_ZONE_CHEST)
				return 1.15
			if(++repeats >= 3)
				return 0.5
			continue
		break
	return repeats ? 1.15 : 1

// 只把普通姿态偏离后切入精准算作校准，已是精准的连击不能重复认领同一次偏移。
/datum/z121_ai_fight/proc/missed_aim_zone(datum/intent/intent, distance)
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(world.time >= attempt.started_at + 8 SECONDS)
			break
		if(attempt.result != "hit" || attempt.intent_type != intent.type || attempt.weapon_ref != weapon_ref)
			continue
		if(attempt.distance == distance && attempt.zone && attempt.zone != attempt.aimed_zone && !ispath(attempt.mode_type, /datum/rmb_intent/aimed))
			return attempt.aimed_zone
		break

// 只降低反复偏离后被护甲完全吸收的瞄点收益。两只手的偏移可共同说明小部位难打，
// 但有实伤的那一侧仍能连用。被招架、闪避和脱距均没有产生实际落点。
/datum/z121_ai_fight/proc/absorbed_aim_offsets(datum/intent/intent, list/ratings, distance)
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/list/offsets = list()
	var/hand_offsets = 0
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		if(attempt.result != "hit" || attempt.intent_type != intent.type || attempt.weapon_ref != weapon_ref || attempt.distance != distance || world.time >= attempt.started_at + 8 SECONDS)
			continue
		var/aimed = attempt.aimed_zone
		if(!aimed || !attempt.zone || attempt.rating != ratings[attempt.zone])
			continue
		if(!isnull(attempt.damage_confirmed_at))
			offsets[aimed] = 0
		else if(!isnull(attempt.absorbed_at) && attempt.zone != aimed)
			offsets[aimed]++
			if(aimed == BODY_ZONE_PRECISE_L_HAND || aimed == BODY_ZONE_PRECISE_R_HAND)
				hand_offsets++
	if(hand_offsets >= 2)
		if(offsets[BODY_ZONE_PRECISE_L_HAND])
			offsets[BODY_ZONE_PRECISE_L_HAND] = hand_offsets
		if(offsets[BODY_ZONE_PRECISE_R_HAND])
			offsets[BODY_ZONE_PRECISE_R_HAND] = hand_offsets
	return offsets

// 只校准原计划的突破收益。实际承伤装备仍正常累计进展，不降低命中率或其他落点的耗甲。
/datum/z121_ai_fight/proc/missed_armor_offsets(datum/intent/intent, list/barriers, distance)
	if(length(confirmed_armor_hits) < 2)
		return
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/list/offsets = list()
	for(var/datum/z121_melee_attempt/attempt as anything in confirmed_armor_hits)
		if(!attempt.missed_armor || world.time >= attempt.worn_at + 8 SECONDS || attempt.weapon_ref != weapon_ref || attempt.intent_type != intent.type || attempt.distance != distance)
			continue
		var/obj/item/clothing/layer = attempt.missed_armor.resolve()
		var/list/current = barriers[attempt.aimed_zone]
		if(layer && current?[layer])
			offsets[attempt.aimed_zone]++
	return offsets

// 仅在期望收益相同时比较。四击内优先有实伤的瞄点，再看精确命中，最后比较使用次数。
// 招架和闪避不参与命中判定。落在上级部位仍可贡献实际伤害，不算精确命中。
/datum/z121_ai_fight/proc/aim_tiebreakers(datum/intent/intent, list/ratings)
	var/list/priorities = list()
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/distance = get_dist(fighter, enemy)
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		if(attempt.result != "hit" || !attempt.aimed_zone || world.time >= attempt.started_at + 8 SECONDS || attempt.weapon_ref != weapon_ref || attempt.distance != distance)
			continue
		var/aimed = attempt.aimed_zone
		priorities[aimed]--
		if(attempt.intent_type != intent.type || !attempt.zone || attempt.rating != ratings[attempt.zone])
			continue
		if(aimed == attempt.zone)
			priorities[aimed] += 5
		if(!isnull(attempt.damage_confirmed_at) && check_zone(aimed) == check_zone(attempt.zone))
			priorities[aimed] += 25
	return priorities

/datum/z121_ai_fight/proc/animal_armor_rating(damage_type)
	var/mob/living/simple_animal/opponent = enemy
	if(opponent.bbarding && !opponent.bbarding.obj_broken)
		return opponent.bbarding.armor.getRating(damage_type)
	return 0

// 与原生护甲结算取同一套覆盖层。只读取防护等级，避免试算时损耗护甲或消耗破绽。
/datum/z121_ai_fight/proc/armor_rating(mob/living/carbon/human/opponent, zone, damage_type, list/coverage)
	if(!(damage_type in ARMOR_DR_TYPES))
		var/obj/item/clothing/armor = opponent.get_best_worn_armor(zone, damage_type)
		if(armor && coverage)
			coverage += armor
		return armor ? armor.armor.getRating(damage_type) : 0
	var/list/layers = (damage_type in ARMOR_DR_ABSORB_TYPES) ? opponent.get_ordered_coverage_layers(zone, damage_type) : opponent.get_best_worn_armor_layered(zone, damage_type)
	var/rating = 0
	var/single_layer = (damage_type in ARMOR_DR_SINGLE_LAYER_TYPES)
	for(var/obj/item/clothing/layer as anything in layers)
		if(coverage)
			if(single_layer && (!length(coverage) || layers[layer] > rating))
				coverage.Cut()
			if(!single_layer || !length(coverage))
				coverage += layer
		rating = max(rating, layers[layer])
	if(length(layers) && (damage_type in ARMOR_DR_RESIST_TYPES))
		rating = max(1, rating)
	return rating

// 估计 resolve_aimed_zone 的命中机会。选点时不调用原生掷骰，避免提前产生随机结果或提示。
/datum/z121_ai_fight/proc/aim_accuracy_bonus(skill_level, obj/item/weapon, datum/intent/intent, exposed, mode)
	var/perception = fighter.STAPER - 10
	var/bonus = skill_level * ACC_SKILL_BONUS_PER_LEVEL
	bonus += perception > 0 ? min(perception * ACC_PER_BONUS_PER_POINT, ACC_PER_BONUS_CAP) : perception * ACC_PER_PENALTY_PER_POINT
	if(HAS_TRAIT(fighter, TRAIT_CURSE_RAVOX))
		bonus -= 40
	var/datum/status_effect/debuff/magical_blindness/blindness = fighter.has_status_effect(/datum/status_effect/debuff/magical_blindness)
	if(blindness)
		bonus -= blindness.effect_strength * 5
	if(enemy.pulledby || enemy.pulling)
		bonus += enemy.pulledby?.grab_state > GRAB_PASSIVE ? ACC_AGGRESSIVE_GRAB_BONUS : ACC_GRABBED_BONUS
	if(!(enemy.mobility_flags & MOBILITY_STAND))
		bonus += ACC_PRONE_TARGET_BONUS
	if(exposed)
		bonus += ACC_OPENED_TARGET_BONUS
	if(!intent)
		return bonus
	bonus += intent.accuracy_modifier
	switch(intent.blade_class)
		if(BCLASS_STAB)
			bonus += ACC_STAB_BONUS
		if(BCLASS_PICK)
			bonus += ACC_PICK_BONUS
		if(BCLASS_CUT)
			bonus += ACC_CUT_BONUS
	if(weapon ? weapon.wlength == WLENGTH_SHORT : intent.unarmed)
		bonus += ACC_SHORT_WEAPON_BONUS
	mode = mode || fighter.rmb_intent?.type
	if(ispath(mode, /datum/rmb_intent/aimed))
		bonus += ACC_AIMED_BONUS
	else if(ispath(mode, /datum/rmb_intent/swift))
		bonus -= ACC_SWIFT_PENALTY
	return bonus

/datum/z121_ai_fight/proc/aim_hit_chance(zone, bonus, datum/intent/intent, datum/special_intent/special)
	// resolve_aimed_zone 对昏迷者只复核木栅。被拦截的概率不分摊给头部或胸部。
	if(!special && enemy.stat >= UNCONSCIOUS && targeting_disabled())
		return 100 - enemy.get_palisade_melee_hit_penalty(zone, fighter)
	if(zone == BODY_ZONE_CHEST)
		return 100
	var/major_zone = check_zone(zone) == zone
	if(istype(special, /datum/special_intent/side_sweep))
		return (major_zone && fighter.STAPER >= 11) ? 100 : 33
	if(major_zone)
		bonus += ACC_MAJOR_ZONE_BONUS
	else if(intent && (intent.blade_class == BCLASS_BLUNT || intent.blade_class == BCLASS_SMASH))
		bonus -= ACC_BLUNT_PRECISE_PENALTY
	if(check_face_subzone(zone) && enemy.mind)
		bonus -= ACC_FACE_SUBZONE_PENALTY
	if(HAS_TRAIT(fighter, TRAIT_CIVILIZEDBARBARIAN) && (zone == BODY_ZONE_L_LEG || zone == BODY_ZONE_R_LEG))
		bonus += ACC_PRONE_TARGET_BONUS
	if(!(fighter.mobility_flags & MOBILITY_STAND) && (check_zone(zone) in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
		bonus += ACC_PRONE_ATTACKER_LEG_BONUS
	return clamp(bonus + enemy.get_zone_melee_hit_bonus(zone), ACC_MIN, ACC_MAX)

// 斩刺只对最高防护的一件造成损耗。其他可见防具只用于估计击坏它以后还有多少阻挡。
// 公开装备只用于普通判断与战果记忆。代打对纯 NPC 的额外护层只进入当轮比较。
/datum/z121_ai_fight/proc/visible_armor_items(mob/living/carbon/human/opponent, list/cache)
	if(!isnull(cache["visible_armor"]))
		return cache["visible_armor"]
	var/list/items = opponent.get_equipped_items()
	for(var/slot in opponent.check_obscured_slots())
		items -= opponent.get_item_by_slot(slot)
	var/list/visible = list()
	for(var/obj/item/clothing/armor in items)
		if(!armor.obj_broken && armor.alpha && armor.invisibility <= fighter.see_invisible)
			visible[armor] = TRUE
	cache["visible_armor"] = visible
	return visible

/datum/z121_ai_fight/proc/zone_armor_ratings(damage_type, list/cache, key, full_loss)
	var/mob/living/carbon/human/opponent = enemy
	var/list/ratings = list()
	var/list/loss = list()
	var/list/focus = list()
	var/list/barriers = list()
	cache["loss_[key]"] = loss
	cache["focus_[key]"] = focus
	cache["barriers_[key]"] = barriers
	var/list/visible = visible_armor_items(opponent, cache)
	var/full_armor = can_profile_npc()
	var/protected_body = spell_direct_protected(opponent)
	var/paint_visible = !protected_body && seen_paint_ward && effects_target?.resolve() == opponent
	var/obj/item/clothing/target = focus_armor()
	var/layered = (damage_type in ARMOR_DR_ABSORB_TYPES)
	var/list/coverage = list()
	for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
		var/list/zones = list(part.body_zone) | part.subtargets
		for(var/zone in zones)
			// 兽形下身的左右腿已在 subtargets 中，直接瞄准下身会随机选腿。
			if(zone != BODY_ZONE_TAUR && isnull(ratings[zone]))
				coverage.Cut()
				var/tier = armor_rating(opponent, zone, damage_type, coverage)
				ratings[zone] = tier
				if(tier && (layered || (damage_type in ARMOR_DBLOCK_TYPES)))
					var/list/blockers = layered ? coverage : opponent.get_best_worn_armor_layered(zone, damage_type)
					var/list/known = list()
					for(var/obj/item/clothing/armor as anything in blockers)
						if(protected_body && istype(armor, /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward))
							continue
						if(visible[armor] || full_armor || (paint_visible && istype(armor, /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/bestowed/paint)))
							var/protection = layered ? armor.armor.getRating(damage_type) : blockers[armor]
							if(protection > 0)
								known[armor] = protection
					barriers[zone] = known
				var/total = 0
				var/target_loss = 0
				var/depth = 0
				for(var/obj/item/clothing/layer as anything in coverage)
					depth++
					// 空间护体阻止奥术护盾损耗，普通护甲仍在本体伤害前结算。
					if(protected_body && ((!full_armor && !visible[layer]) || istype(layer, /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward)))
						continue
					if(!layer.max_integrity || (layer.resistance_flags & INDESTRUCTIBLE))
						continue
					var/share = 1
					if(layered)
						share = 1 / (1 + BLUNT_DR_COEFFICIENT * tier)
						if(!full_loss)
							share /= depth
					else if(damage_type in ARMOR_DR_RESIST_TYPES)
						share = 1 / (1 + 0.2 * tier)
					total += share
					if(layer == target)
						target_loss = share
				loss[zone] = total
				focus[zone] = total ? target_loss / total : 0
	return ratings

// 用装备额定的可破坏部分估计相对工作量。穿甲足以越过的下一层不会拖慢同一招。
// 相同损耗下优先集中在较快能打开缺口的部位，避免因一击同时擦伤多层而偏爱厚甲。
/datum/z121_ai_fight/proc/breakthrough_weight(list/barriers, penetration, list/wear_seen, full_armor = FALSE)
	if(!length(barriers))
		return 1
	var/burden = 0
	for(var/obj/item/clothing/layer as anything in barriers)
		if(barriers[layer] <= penetration)
			continue
		if(!layer.max_integrity || (layer.resistance_flags & INDESTRUCTIBLE))
			return 0
		if(full_armor)
			burden += max(0, layer.obj_integrity - layer.max_integrity * layer.integrity_failure)
			continue
		var/nominal = layer.max_integrity * (1 - layer.integrity_failure)
		// 回执早于原生截断，最多折算一半额定突破成本。仅在此层仍可见且挡住本招时生效。
		burden += nominal - min(nominal * 0.5, wear_seen?[layer] || 0)
	return 2 / (1 + burden / ARMOR_INT_CHEST_MEDIUM_STEEL)

// 原生 lying_attack_check 直接读取当前选区，失败时会向玩家发消息。预选按同样规则只读比较。
/datum/z121_ai_fight/proc/posture_allows_zone(zone, obj/item/weapon)
	var/static/list/major_zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	var/static/list/standing_subzones = list(
		BODY_ZONE_PRECISE_GROIN, BODY_ZONE_PRECISE_STOMACH, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND,
		BODY_ZONE_PRECISE_NECK, BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE, BODY_ZONE_PRECISE_EARS,
		BODY_ZONE_PRECISE_SKULL, BODY_ZONE_PRECISE_NOSE, BODY_ZONE_PRECISE_MOUTH,
	)
	var/static/list/prone_short_zones = list(
		BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND,
		BODY_ZONE_PRECISE_GROIN, BODY_ZONE_PRECISE_STOMACH, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG,
		BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT,
	)
	if(!(enemy.mobility_flags & MOBILITY_STAND) || (weapon && weapon.wlength > WLENGTH_NORMAL))
		return check_zone(zone) in major_zones
	if(!(fighter.mobility_flags & MOBILITY_STAND))
		if(weapon)
			return zone in prone_short_zones
		return zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
	if(zone == BODY_ZONE_PRECISE_L_FOOT || zone == BODY_ZONE_PRECISE_R_FOOT)
		return !weapon && HAS_TRAIT(fighter, TRAIT_CIVILIZEDBARBARIAN)
	return (zone in major_zones) || (zone in standing_subzones)

// get_pen_info 会读当前 used_intent。预选可发生在换手前，按候选武器只计算一次与部位无关的修正。
/datum/z121_ai_fight/proc/armor_pen_info_bonus(obj/item/weapon)
	var/bonus = 0
	if(weapon.sharpness && weapon.max_blade_int)
		var/sharpness = weapon.blade_int / weapon.max_blade_int
		if(sharpness <= SHARPNESS_TIER1_FLOOR)
			return 0
		if(sharpness > SHARPNESS_TIER1_THRESHOLD)
			bonus++
	switch(weapon.wbalance)
		if(WBALANCE_HEAVY)
			bonus += fighter.STASTR - 10 + 2
		if(WBALANCE_NORMAL)
			bonus += min(fighter.STASTR - 10, 4)
		if(WBALANCE_SWIFT)
			bonus += min(max(fighter.STASPD, fighter.STASTR) - 10, 4)
	return bonus

// 普攻和追加击共用瞄准部位，分别按各自的伤害类型、精度和攻击距离结算期望。
// 护甲资料只在本轮预选内复用。反馈和损耗都归到实际覆盖装备。
/datum/z121_ai_fight/proc/aim_profile(datum/intent/intent, list/cache, penetration, windup, opening, datum/special_intent/special, mode, feint_setup, followup = FALSE)
	var/obj/item/weapon = intent.masteritem
	var/damage_type = weapon ? intent.item_d_type : "blunt"
	var/blade_class = intent.blade_class
	var/datum/z121_npc_matchup/npc = npc_matchup(cache)
	if(special)
		if(istype(special, /datum/special_intent/side_sweep))
			damage_type = weapon?.d_type || "blunt"
			blade_class = BCLASS_CUT
		else
			damage_type = "blunt"
			blade_class = BCLASS_BLUNT
	// 首击可能消耗破绽，追加击不预支第二份精度或多层护甲损耗加成。
	// 佯攻预估与实际施加使用相同条件，避免把脆弱按破绽大开的钝击耗甲计算。
	var/exposed = !followup && (enemy.has_status_effect(/datum/status_effect/debuff/exposed) || (feint_setup && !enemy.z121_uses_mind_feint()))
	var/opened = !followup && (exposed || feint_setup || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable))
	var/key = exposed && (damage_type in ARMOR_DR_ABSORB_TYPES) ? "[damage_type]_exposed" : damage_type
	var/list/ratings = cache[key]
	if(!ratings)
		ratings = zone_armor_ratings(damage_type, cache, key, exposed)
		cache[key] = ratings
	var/list/loss = cache["loss_[key]"]
	var/list/focus = cache["focus_[key]"]
	var/list/barriers = cache["barriers_[key]"]
	var/list/wear_seen = recent_layer_wear(cache)
	var/list/feedback = special ? null : cache[intent]
	if(!special && length(recent_attack_intents) && !feedback)
		feedback = list()
		var/distance = get_dist(fighter, enemy)
		cache["offsets_[REF(intent)]"] = absorbed_aim_offsets(intent, ratings, distance)
		if(!dummy_level?.basic)
			cache["wear_offsets_[REF(intent)]"] = missed_armor_offsets(intent, barriers, distance)
		for(var/zone in ratings)
			feedback[zone] = attack_feedback_weight(intent, zone, distance, ratings[zone])
		cache[intent] = feedback
		cache["ties_[REF(intent)]"] = aim_tiebreakers(intent, ratings)
	var/skill = special?.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	var/level = skill ? fighter.get_skill_level(skill) : SKILL_LEVEL_NONE
	var/bonus = aim_accuracy_bonus(level, weapon, special ? null : intent, opened, mode)
	var/precision = max(0, level - SKILL_LEVEL_APPRENTICE) * 0.15
	if(opened || opening > max(0.7 SECONDS, windup))
		precision += 0.65
	// 各姿态共用部位和护甲估值，精度和重创收益在各自评分时计算。
	var/can_cut = FALSE
	var/protected_body = spell_direct_protected(enemy)
	var/finisher = !special && targeting_disabled() && !protected_body
	if((construct_policy || finisher) && !special && weapon && (blade_class == BCLASS_CUT || blade_class == BCLASS_CHOP) && !ispath(mode, /datum/rmb_intent/weak))
		can_cut = species_can_cut(weapon, blade_class, strike_power(intent, mode))
	var/profile_key = "[REF(intent)]|[key]|[penetration]|[precision]|[opened]|[exposed]|[special?.type]|[construct_revision]|[can_cut]|[finisher]|[protected_body]"
	if(npc)
		profile_key += "|npc|[mode]"
	var/list/profile = cache[profile_key]
	if(profile)
		if(profile["bonus"] != bonus)
			profile = profile.Copy()
			profile["bonus"] = bonus
		return profile
	var/dull = weapon?.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD && !(damage_type in ARMOR_DR_TYPES)
	var/pen_bonus = weapon && penetration && (damage_type == "slash" || damage_type == "stab") ? armor_pen_info_bonus(weapon) : 0
	var/factor = special ? 1 : intent.intent_intdamage_factor
	if(!special && weapon)
		var/higher = max(weapon.intdamage_factor, factor)
		factor = higher > 1 ? higher : min(weapon.intdamage_factor, factor)
	var/list/body = list()
	var/list/generic_body = construct_policy ? list() : null
	var/list/helmet_bonus = construct_policy ? list() : null
	var/artery_value = species_artery_value()
	var/crit_value = species_crit_value()
	var/weigh_helmet = focus_helmet()
	var/intent_value = construct_policy && !special ? species_intent_factor(intent) : 1
	var/datum/component/silverbless/blessing = (npc ? npc.silver_weak : recognized_silver) && weapon?.is_silver ? weapon.GetComponent(/datum/component/silverbless) : null
	var/blessed = !!blessing?.is_blessed
	var/list/effects = npc ? list() : null
	var/list/ward_values = npc?.ward_remaining ? list() : null
	var/power = npc ? (special ? weapon?.force_dynamic : strike_power(intent, mode)) : 0
	var/channel = special ? BRUTE : (weapon?.damtype || BRUTE)
	var/list/wear = list()
	var/list/progress = list()
	var/list/priority = list()
	profile = list("bonus" = bonus, "body" = body, "wear" = wear, "progress" = progress, "focus" = priority, "offsets" = cache["offsets_[REF(intent)]"])
	profile["fixed_zone"] = finisher && enemy.stat >= UNCONSCIOUS
	for(var/zone in ratings)
		var/rating = ratings[zone]
		var/value = 1
		if(zone == BODY_ZONE_CHEST || zone == BODY_ZONE_HEAD)
			value = 1.15
		else if(zone2covered(zone, FEET))
			value = (enemy.mobility_flags & MOBILITY_STAND) ? 0.65 : 0.45
		var/precise_gain = 0
		var/precision_weight = crit_value
		if(!rating && precision)
			switch(zone)
				if(BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE)
					if(blade_class in GLOB.stab_bclasses)
						precise_gain = precision
				if(BODY_ZONE_PRECISE_NECK)
					if(blade_class in GLOB.artery_bclasses)
						precise_gain = precision
						precision_weight *= artery_value
				if(BODY_ZONE_PRECISE_SKULL)
					if(blade_class in GLOB.fracture_bclasses)
						precise_gain = precision
		var/through = !rating ? 1 : 0
		var/integrity = loss[zone] * factor
		if(rating)
			if(damage_type in ARMOR_DR_PIERCE_TYPES)
				through = 1 / (1 + 0.2 * rating)
				integrity *= 1 - through
			else if((damage_type in ARMOR_DBLOCK_TYPES) && penetration >= rating)
				// checkarmor 先结算装备损耗，随后 run_armor_check 才按刃口状态决定能否造成实伤。
				if(damage_type == "piercing")
					through = penetration == rating ? PEN_PASSTHROUGH_PROJ_EQUAL : PEN_PASSTHROUGH_PROJ_MORE
					integrity *= through
				else
					through = PEN_PASSTHROUGH_MINIMUM + penetration * PEN_PASSTHROUGH_RATIO
					// spec_attacked_by 用精确落点判穿透，用所属大部位防护算 pen_info。
					var/tier_gap = penetration - ratings[check_zone(zone)]
					var/pen_info = clamp((tier_gap ? 2 * tier_gap : 1) + pen_bonus, 1, PEN_PASSTHROUGH_CAP)
					integrity *= max(0.5, 1 - pen_info * PEN_PASSTHROUGH_RATIO)
			else if(opened && !(damage_type in ARMOR_DR_TYPES))
				integrity *= exposed ? EXPOSED_INTEG_MOD : VULN_INTEG_MOD
		if(!special)
			value *= armor_feedback_weight(intent, zone, penetration, rating)
		body[zone] = (protected_body || dull) ? 0 : through * value * (feedback?[zone] || 1)
		if(npc)
			var/impact = special ? check_zone(zone) : zone
			var/passed = (protected_body || dull) ? 0 : through
			body[zone] *= npc.direct_weight(impact, channel, power * passed)
			if(ward_values)
				ward_values[zone] = passed * npc.ward_weight(channel, power * passed)
			if(!special && npc.silver_weak && weapon?.is_silver)
				body[zone] *= 1.25
			if(npc.weak_guard && !windup)
				body[zone] *= 1.08
			effects[zone] = npc.secondary_value(impact, blade_class, power, passed, weapon, mode, !!special, blessed, finisher ? profile : null)
			if(construct_policy)
				generic_body[zone] = body[zone]
		else if(construct_policy)
			generic_body[zone] = body[zone] * (1 + precise_gain)
			if(body[zone])
				// 祝圣替换重创类型。战技直接结算所属大部位，不经过武器斩首流程。
				var/crit_eligible = !rating || blade_class == BCLASS_PICK
				var/impact_zone = special ? check_zone(zone) : zone
				body[zone] *= intent_value * species_attack_factor(weapon, blade_class, impact_zone, crit_eligible, can_cut, !!special, blessed)
				if(!blessed && !special)
					body[zone] *= 1 + precise_gain * precision_weight
		else
			body[zone] *= 1 + precise_gain
		if(finisher && body[zone])
			var/bonus_weight = finisher_body_weight(zone, blade_class, can_cut, !rating || blade_class == BCLASS_PICK)
			body[zone] *= bonus_weight
			if(generic_body)
				generic_body[zone] *= bonus_weight
		// 全吸收只降低本体伤害预期。仍能消耗同件护甲时，连续攻击不会自我降权。
		wear[zone] = integrity
		var/usable_pen = !dull && (damage_type in ARMOR_DBLOCK_TYPES) ? penetration : PEN_NONE
		var/gain = integrity * breakthrough_weight(barriers[zone], usable_pen, wear_seen, !!npc)
		if(finisher && gain && primary_foe.worn_layers)
			// 同一件装备覆盖多个选区。改瞄另一个位置不会消除这件防具的受击记忆。
			for(var/obj/item/clothing/layer as anything in barriers[zone])
				var/hits = layer.weak_reference ? primary_foe.worn_layers[layer.weak_reference] : 0
				if(hits >= 2)
					gain /= min(4, hits)
					break
		if(npc && (!gain || (npc.immune && !protected_body)))
			wear[zone] = 0
			gain = 0
		progress[zone] = gain * (zone2covered(zone, FEET) ? 0.5 : 1)
		priority[zone] = progress[zone] * focus[zone]
		if(weigh_helmet && gain > 0 && check_zone(zone) == BODY_ZONE_HEAD)
			var/weight = helmet_pressure_weight(zone, barriers[zone])
			helmet_bonus[zone] = (weight - 1) * (progress[zone] + 0.25 * priority[zone])
	if(npc)
		profile["effects"] = effects
		if(ward_values)
			profile["ward_values"] = ward_values
	if(!special && !dummy_level?.basic)
		profile["wear_offsets"] = cache["wear_offsets_[REF(intent)]"]
	if(construct_policy)
		profile["generic_body"] = generic_body
		profile["helmet_bonus"] = helmet_bonus
	cache[profile_key] = profile
	return profile

// 失准会落到大部位或胸口。护胸时舍弃落胸收益，并累计两击都避开护位的概率。
/datum/z121_ai_fight/proc/score_aim_zone(list/profile, datum/intent/intent, datum/special_intent/special, zone, parent, avoid_chest, scale, list/result, wound_weight, hobble, generic_weight)
	var/chance = aim_hit_chance(zone, profile["bonus"], special ? null : intent, special)
	var/parent_chance = 0
	if(!profile["fixed_zone"] && !istype(special, /datum/special_intent/side_sweep) && (zone == parent || fighter.STAPER >= 11))
		parent_chance = (100 - chance) * clamp(chance + fighter.STAPER - 10, 0, 100) / 100
	var/chest = (avoid_chest || profile["fixed_zone"]) ? 0 : 100 - chance - parent_chance
	if(avoid_chest)
		result["safe"] *= (chance + parent_chance) / 100
	var/list/body = profile["body"]
	var/list/effects = profile["effects"]
	if(effects)
		result["npc_effect"] += scale * (chance * effects[zone] + parent_chance * effects[parent] + chest * effects[BODY_ZONE_CHEST])
		var/list/wards = profile["ward_values"]
		if(wards)
			result["npc_ward"] += scale * (chance * wards[zone] + parent_chance * wards[parent] + chest * wards[BODY_ZONE_CHEST])
	var/list/wear = profile["wear"]
	var/list/progress = profile["progress"]
	var/list/focus = profile["focus"]
	// 精准已经计入 chance。实战偏移只修正预期收益，不篡改原生选区概率。
	var/list/offsets = profile["offsets"]
	if(!special && !profile["fixed_zone"] && offsets?[zone] >= 2)
		wound_weight *= 0.75
		generic_weight *= 0.75
	var/list/wear_offsets = profile["wear_offsets"]
	var/planned_weight = !profile["fixed_zone"] && wear_offsets?[zone] >= 2 ? chance * 0.75 : chance
	if(construct_policy)
		var/list/raw = profile["generic_body"]
		result["generic_body"] += scale * generic_weight * (chance * raw[zone] + parent_chance * raw[parent] + chest * raw[BODY_ZONE_CHEST])
		if(parent == BODY_ZONE_HEAD)
			var/list/helmet = profile["helmet_bonus"]
			result["helmet_bonus"] += scale * (planned_weight * helmet[zone] + parent_chance * helmet[parent])
			if(scale > 0 && ((chance && body[zone]) || (parent_chance && body[parent])))
				result["head_through"] = TRUE
	result["body"] += scale * wound_weight * (chance * body[zone] + parent_chance * body[parent] + chest * body[BODY_ZONE_CHEST])
	result["strike_wear"] = chance * wear[zone] + parent_chance * wear[parent] + chest * wear[BODY_ZONE_CHEST]
	result["wear"] += scale * result["strike_wear"]
	result["progress"] += scale * (planned_weight * progress[zone] + parent_chance * progress[parent] + chest * progress[BODY_ZONE_CHEST])
	result["focus"] += scale * (planned_weight * focus[zone] + parent_chance * focus[parent] + chest * focus[BODY_ZONE_CHEST])
	// 打中指定腿的两次原生判定均会触发绊足。只计算选区，距离与招架由外层逐手评估。
	if(hobble)
		result["hobble_chance"] = chance + parent_chance
	var/body_chance = (body[zone] ? chance : 0) + (body[parent] ? parent_chance : 0) + (body[BODY_ZONE_CHEST] ? chest : 0)
	if(!special && !intent.dodgeable_intent && body_chance >= 50)
		result["undodgeable_hit"] = TRUE
	return body_chance

// 绊足按命中腿部施加，伤害全被护甲吸收也可能生效。只估值一次可负担的后招，
// 不预支减速期间的额外命中、回气或敌人无法防守。
/datum/z121_ai_fight/proc/hobble_followup_weight(datum/intent/effect/hobble/strike, mode, distance)
	if(hobble_confirmed() || !(enemy.mobility_flags & MOBILITY_STAND) || !strike.masteritem)
		return 0
	var/obj/item/weapon = strike.masteritem
	var/swapping = weapon != fighter.get_active_held_item()
	var/list/options = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/cost = next_attack_cost(strike, weapon, swapping, mode, attack_windup(strike))
	var/reserve = defense_reserve(0)
	var/recovery = max(2, estimate_attack_clickcd(strike.clickcd, mode) - strike.swingdelay)
	var/datum/status_effect/effect = strike.intent_effect
	if(!effect || recovery + world.tick_lag >= initial(effect.duration))
		return 0
	var/best = 0
	for(var/datum/intent/follow as anything in options)
		if(istype(follow, /datum/intent/effect/hobble) || !usable_attack_intent(follow, weapon, swapping) || follow.reach < distance || attack_windup(follow))
			continue
		if(!can_spend_stamina(cost + attack_cost(follow, weapon, /datum/rmb_intent/feint), reserve))
			continue
		var/power = strike_power(follow, /datum/rmb_intent/feint)
		if(range_penalty(follow, distance))
			power *= 0.5
		best = max(best, power)
	if(!best)
		return 0
	var/range_losses = 0
	for(var/datum/z121_melee_attempt/attempt as anything in recent_attack_intents)
		if(attempt.result == "range" && world.time < attempt.started_at + 8 SECONDS)
			range_losses++
	var/pressure = retreating_enemy() || range_losses >= 2
	return min(1.5, best / max(1, strike_power(strike, mode))) * (pressure ? 0.75 : 0.25) / (1 + recovery / CLICK_CD_MELEE)

/datum/z121_ai_fight/proc/best_aim_weight(datum/intent/intent, list/armor_by_type, penetration, windup, opening, list/aim, datum/special_intent/special, mode, datum/intent/paired, feint_setup = FALSE, paired_scale = 1, distance, keep_alternative = FALSE)
	if(special && !istype(special, /datum/special_intent/side_sweep) && !istype(special, /datum/special_intent/quarterstaff_sweep) && !istype(special, /datum/special_intent/arcyne_descent))
		return 1
	var/guarded_zone = special ? FALSE : armor_by_type["visible_shield_zone"]
	if(isnull(guarded_zone))
		guarded_zone = visible_shield_zone() || FALSE
		armor_by_type["visible_shield_zone"] = guarded_zone
	var/list/first = aim_profile(intent, armor_by_type, penetration, windup, opening, special, mode, feint_setup)
	var/profiled = !!first["effects"]
	var/first_weight = (special || profiled) ? 1 : stance_wound_weight(intent, mode)
	var/raw_first_weight = construct_policy && !special ? stance_wound_weight(intent, mode, TRUE) : first_weight
	var/raw_second_weight = construct_policy && paired ? stance_wound_weight(paired, mode, TRUE) : 1
	var/datum/intent/effect/hobble/leg_strike
	var/datum/intent/effect/daze/shield_daze
	if(!special)
		if(istype(intent, /datum/intent/effect/hobble))
			leg_strike = intent
		else if(istype(paired, /datum/intent/effect/hobble))
			leg_strike = paired
		if(istype(intent, /datum/intent/effect/daze) && istype(intent.masteritem, /obj/item/rogueweapon/shield))
			shield_daze = intent
	if(isnull(distance))
		distance = get_dist(fighter, enemy)
	var/control_weight = leg_strike && !targeting_disabled() ? hobble_followup_weight(leg_strike, mode, distance) : 0
	if(leg_strike && leg_strike == paired)
		control_weight *= paired_scale
	var/list/second
	var/second_weight
	if(paired)
		second_weight = profiled ? 1 : stance_wound_weight(paired, mode)
		var/paired_pen = range_penalty(paired, distance) ? PEN_NONE : paired.penfactor
		second = aim_profile(paired, armor_by_type, paired_pen, windup + (paired.swingdelay_type ? paired.swingdelay : 0), opening, null, mode, feint_setup, TRUE)
	var/avoid_chest = guarded_zone == BODY_ZONE_CHEST
	// 长前摇会持续暴露瞄点。贴身且收益接近时收向胸部，已有一层诱招时更谨慎。
	var/bait_risk = 0
	if(!special && windup > 0 && !avoid_chest && !fighter.has_status_effect(/datum/status_effect/debuff/baited) && fighter.Adjacent(enemy) && !enemy.incapacitated())
		bait_risk = fighter.bait_stacks > 0 ? 0.10 : 0.05
	var/best_score = 0
	var/reliable = FALSE
	var/list/weak_head
	var/weak_score = 0
	var/generic_zone
	var/generic_best = 0
	var/head_allowed = FALSE
	var/head_through = FALSE
	var/list/ties = special ? null : armor_by_type["ties_[REF(intent)]"]
	var/list/result = list()
	aim.Cut()
	var/protected_body = spell_direct_protected(enemy)
	var/finisher = !special && targeting_disabled() && !protected_body
	var/shove = protected_body && !special && ward_smash_possible(intent, fighter.loc)
	for(var/zone in first["body"])
		var/parent = check_zone(zone)
		if(!special && world.time < rejection_until && action_rejected(intent.masteritem, intent.type, mode, zone))
			continue
		if(parent == guarded_zone || (leg_strike && !(zone in leg_strike.target_parts)) || (shield_daze && !(zone in shield_daze.target_parts)))
			continue
		if(!special && (!posture_allows_zone(zone, intent.masteritem) || (paired && !posture_allows_zone(zone, paired.masteritem))))
			continue
		var/penalty = finisher ? finisher_penalty(intent.masteritem, intent.type, zone) : 1
		if(!penalty)
			continue
		result["safe"] = 1
		result["body"] = 0
		result["npc_effect"] = 0
		result["npc_ward"] = 0
		result["wear"] = 0
		result["progress"] = 0
		result["focus"] = 0
		result["hobble_chance"] = 0
		result["undodgeable_hit"] = FALSE
		if(construct_policy)
			result["head_through"] = FALSE
			result["helmet_bonus"] = 0
			result["generic_body"] = 0
		var/first_chance = score_aim_zone(first, intent, special, zone, parent, avoid_chest, 1, result, first_weight, leg_strike == intent, raw_first_weight)
		var/first_head = construct_policy && result["head_through"]
		var/first_wear = result["strike_wear"]
		var/second_chance = 0
		if(paired)
			result["head_through"] = FALSE
			second_chance = score_aim_zone(second, paired, null, zone, parent, avoid_chest, paired_scale, result, second_weight, leg_strike == paired, raw_second_weight)
		var/chance = max(first_chance, second_chance)
		if(result["safe"] < 0.75)
			continue
		var/head_weak = FALSE
		if(construct_policy && parent == BODY_ZONE_HEAD)
			head_allowed = TRUE
			if(first_head || result["head_through"])
				head_through = TRUE
				head_weak = chance > 0 && chance < 50
		var/competes = head_weak && construct_policy == /datum/species/construct/metal
		// 满伤头部仍可触发原生断肢。只允许有独立收益的真实机会参与比较，不伪造实伤概率。
		var/terminal = finisher && profiled && zone == BODY_ZONE_PRECISE_NECK && first["neck_cut"] && result["npc_effect"] > 0
		if(reliable && chance < 50 && !competes && !terminal)
			continue
		var/control = result["hobble_chance"] * control_weight
		var/common = control + result["npc_effect"] + result["npc_ward"]
		if(shove)
			common += 50
		if(chance < 50)
			// 集中损耗只在收益相近时鼓励延续，不能让已碰过的胸甲永久获得三倍分。
			common += (result["progress"] + 0.25 * result["focus"]) * 0.15
		var/discount = zone == BODY_ZONE_CHEST ? 1 : 1 - bait_risk
		discount *= penalty
		var/score = (result["body"] + common) * discount
		var/raw_score
		if(construct_policy)
			if(!chance)
				score += result["helmet_bonus"] * 0.15 * discount
			raw_score = (result["generic_body"] + common) * discount
			if((chance >= 50 && !reliable) || ((!reliable || chance >= 50) && (raw_score > generic_best || (raw_score == generic_best && prefer_aim_tie(ties, generic_zone, zone, chance)))))
				generic_best = raw_score
				generic_zone = zone
		var/wins = (chance >= 50 && !reliable && !aim["terminal"]) || ((!reliable || chance >= 50 || terminal) && (score > best_score || (score == best_score && prefer_aim_tie(ties, aim["zone"], zone, chance))))
		var/save_head = competes && (score > weak_score || (score == weak_score && prefer_aim_tie(ties, weak_head?["zone"], zone, chance)))
		if(!wins && !save_head)
			continue
		var/list/pick_aim = wins ? aim : list()
		if(wins)
			reliable = chance >= 50
			best_score = score
		pick_aim["zone"] = zone
		if(finisher)
			pick_aim["terminal"] = terminal
		if(profiled)
			pick_aim["npc_effect"] = result["npc_effect"] > result["body"] * 0.25
			pick_aim["npc_ward"] = !chance && result["npc_ward"] > 0
		pick_aim["first_chance"] = first_chance
		pick_aim["second_chance"] = second_chance
		pick_aim["first_wear"] = first_wear / 100
		pick_aim["second_wear"] = paired ? result["strike_wear"] / 100 : 0
		pick_aim["body_chance"] = chance
		pick_aim["body_value"] = result["body"] / 100
		pick_aim["weak_point"] = chance > 0 && chance < 50
		pick_aim["armor_stops"] = !chance
		pick_aim["hobble_chance"] = result["hobble_chance"]
		pick_aim["hobble_value"] = control / 100
		pick_aim["focus"] = !chance && result["focus"] > 0
		pick_aim["wear"] = result["wear"]
		pick_aim["wear_value"] = result["wear"] / 100
		pick_aim["undodgeable_hit"] = result["undodgeable_hit"]
		if(construct_policy)
			pick_aim["generic_score"] = raw_score / 100
			pick_aim["species_score"] = score / 100
			pick_aim["head_weak"] = head_weak
			pick_aim["first_head_weak"] = first_head && first_chance > 0 && first_chance < 50
			pick_aim["second_head_weak"] = paired && result["head_through"] && second_chance > 0 && second_chance < 50
		if(save_head)
			weak_score = score
			weak_head = wins ? pick_aim.Copy() : pick_aim
	if(construct_policy && aim["zone"])
		aim["species_changed"] = aim["zone"] != generic_zone
		aim["generic_peak"] = generic_best / 100
		if(species_prefers_head() && check_zone(aim["zone"]) != BODY_ZONE_HEAD)
			aim["head_fallback"] = head_skip_reason(guarded_zone, head_allowed, head_through)
		if(reliable && weak_score > best_score * 1.1)
			weak_head["species_changed"] = TRUE
			weak_head["generic_peak"] = generic_best / 100
			if(keep_alternative)
				aim["weak_alternative"] = weak_head
			else
				aim.Cut()
				aim += weak_head
				return weak_score / 100
	return best_score / 100

/datum/z121_ai_fight/proc/prefer_aim_tie(list/ties, current, zone, chance)
	if(!current)
		return FALSE
	var/current_priority = ties?[current] || 0
	var/priority = ties?[zone] || 0
	return priority > current_priority || (chance && priority == current_priority && zone == BODY_ZONE_CHEST)

// 主手、副手都在松键前复查；姿势改变时，即使旧部位还够得着，也重新比较刚刚开放的弱点。
/datum/z121_ai_fight/proc/review_attack_zone(zone, mode)
	var/datum/intent/intent = fighter.a_intent
	var/obj/item/weapon = intent.masteritem
	if(dummy_level?.basic)
		return dummy_aim(weapon)
	var/remaining = pressed_intent ? remaining_press_windup() : attack_windup(intent)
	var/datum/intent/paired = planned_paired_intent(weapon, FALSE, remaining)
	var/uses_hobble = istype(intent, /datum/intent/effect/hobble) || istype(paired, /datum/intent/effect/hobble)
	var/targeted = uses_hobble || (istype(intent, /datum/intent/effect/daze) && istype(weapon, /obj/item/rogueweapon/shield))
	if(targeted && !ishuman(enemy))
		return null
	if(!iscarbon(enemy))
		if(targeting_disabled())
			var/animal_zone = z121_downed_undead(enemy) ? BODY_ZONE_PRECISE_SKULL : BODY_ZONE_CHEST
			return finisher_penalty(weapon, intent.type, animal_zone) ? animal_zone : null
		return BODY_ZONE_CHEST
	var/mob/living/carbon/opponent = enemy
	var/attacker_standing = fighter.mobility_flags & MOBILITY_STAND
	var/target_standing = enemy.mobility_flags & MOBILITY_STAND
	var/changed = pressed_intent && (attacker_standing_when_aimed != attacker_standing || target_standing_when_aimed != target_standing)
	attacker_standing_when_aimed = attacker_standing
	target_standing_when_aimed = target_standing
	var/guarded_zone = visible_shield_zone()
	zone = zone || BODY_ZONE_CHEST
	var/releasing_charge = pressed_intent && (!is_charging() || charge_percent() >= 100)
	if(!targeted && !changed && !releasing_charge && !spell_direct_protected(enemy) && guarded_zone != BODY_ZONE_CHEST && check_zone(zone) != guarded_zone && opponent.get_bodypart(zone) && posture_allows_zone(zone, weapon) && (!paired || posture_allows_zone(zone, paired.masteritem)) && !can_profile_npc() && !targeting_disabled())
		return zone
	if(!ishuman(opponent))
		if(can_profile_npc())
			var/list/part_aim = list()
			npc_carbon_aim(intent, paired, mode || fighter.rmb_intent?.type, part_aim, list())
			if(part_aim["zone"])
				return part_aim["armor_stops"] ? null : part_aim["zone"]
		for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
			for(var/candidate in (list(part.body_zone) | part.subtargets))
				if(posture_allows_zone(candidate, weapon) && (!paired || posture_allows_zone(candidate, paired.masteritem)))
					return candidate
		return null
	var/distance = get_dist(fighter, enemy)
	var/penetration = range_penalty(intent, distance) ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	var/list/ratings = list("visible_shield_zone" = (guarded_zone || FALSE))
	mode = mode || fighter.rmb_intent?.type
	var/paired_scale = 0
	if(paired)
		var/follow = remaining + (paired.swingdelay_type ? paired.swingdelay : 0)
		paired_scale = strike_power(paired, mode) / max(1, strike_power(intent, mode))
		if(paired.get_chargetime())
			paired_scale *= 0.5
		var/last_parried = frequent_defense_intent("parry") || !!pressure_shield()
		paired_scale /= parry_pressure_weight(intent, last_parried, remaining, null, FALSE)
		paired_scale *= parry_pressure_weight(paired, last_parried, follow, null, FALSE, TRUE)
		if(intent.dodgeable_intent && expect_dodge(ratings, distance, remaining))
			paired_scale /= dodge_pressure_weight(intent, mode, remaining, failed_dodge_mode(intent))
		if(paired.dodgeable_intent && expect_dodge(ratings, distance, follow, followup = TRUE))
			paired_scale *= dodge_pressure_weight(paired, mode, follow, failed_dodge_mode(paired))
	best_aim_weight(intent, ratings, penetration, remaining, opening_time_left(), aim, mode = mode, paired = paired, paired_scale = paired_scale, distance = distance)
	if(pressed_intent)
		track_strike_kinds(aim)
		review_species_aim(aim)
		planned_quick_wear = planned_quick_wear && aim["armor_stops"] && aim["wear"] > 0
		if(!aim["focus"] && istype(planned_pressure_gear?.resolve(), /obj/item/clothing))
			planned_pressure_gear = null
	return aim["zone"]

/datum/z121_ai_fight/proc/aim_at_zone(zone)
	if(player && !pilot_can_act())
		return
	// 普通怪物没有可比较的人形部位，回到躯干，不沿用管理员接管前的精确瞄准。
	ai_zone = zone || BODY_ZONE_CHEST
	if(ai_zone != fighter.zone_selected)
		fighter.select_zone(ai_zone)
		fighter.update_zone_selector_hud()

// 只从连续可见、正常走过的格子估计移动节奏。传送、击退、断开视线都会清掉旧方向。
/datum/z121_ai_fight/proc/observe_enemy_step(mob/living/source, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(forced && isturf(old_loc) && can_track_levels())
		level_departure_origin(old_loc)
	if(is_searching())
		// 失联时由常规轮次观察，不用看不见的移动信号推断脚步。
		return
	if(!can_observe_enemy())
		INVOKE_ASYNC(src, PROC_REF(lose_contact))
		return
	// 同一正交子步的外层斜移通知不代表再次移动，不能用它抹掉刚才目击的方向。
	if(uses_pawn_vision() && !forced && direction && ISDIAGONALDIR(direction) && observed_step_at == world.time && last_seen_tile == source.loc && get_dir(old_loc, source) != direction)
		return
	var/normal_pawn_step = uses_pawn_vision() && last_seen_tile == old_loc && !source.throwing && !source.force_moving && !source.moving_from_pull
	pawn_course = null
	remember_contact()
	sample_rest_observation()
	if(!dummy_level && (forced || old_loc != source.loc))
		if(old_loc != source.loc && isturf(old_loc) && sees(old_loc))
			// 原生闪避和长兵后撤步由角色自行抛移，外力击退、拖拽和传送另记。
			var/pushed = source.throwing && source.throwing.get_thrower() != source
			record_stationary_motion(forced || pushed || source.force_moving || source.moving_from_pull || old_loc.z != source.z || get_dist(old_loc, source) != 1, old_loc)
		reset_stationary_target()
	if(forced || !isturf(old_loc) || !isturf(source.loc) || old_loc.z != source.z || get_dist(old_loc, source) != 1 || !sees(old_loc))
		forget_rest_pursuit()
		last_seen_direction = null
		reset_attack_rhythm()
		reset_angle_plan()
		straight_steps = 0
		observed_step_at = null
		return_tile = null
		chase_departure = FALSE
		if(!isnull(pre_chase_intent))
			INVOKE_ASYNC(src, PROC_REF(stop_short_chase))
		return
	var/step_dir = get_dir(old_loc, source)
	// 普通角色的斜向 Move 走一个正交步，外层有时会为同一次内层 step 再发 Moved。
	if(direction && (direction & (direction - 1)) && step_dir != direction)
		return
	var/old_distance = get_dist(fighter, old_loc)
	var/new_distance = get_dist(fighter, source)
	forget_rhythm_step()
	// 脚步中止原地互攻。若下一拍仍互相够得到，这段时间仍计入正常交锋。
	reset_angle_plan(keep_interval = TRUE)
	// 对角追击会交替缩短两个轴，单看格距会把每隔一步当成中止追击。
	var/closing = new_distance < old_distance || (new_distance == old_distance && (step_dir & get_dir(old_loc, fighter)))
	observe_rest_approach(source, closing, new_distance < old_distance)
	observe_spacing_step(old_distance, new_distance)
	chase_departure = old_distance == 1 && new_distance > 1
	// 斜向切入时我方走的轴未必与对手相同，只据实际回头或贴近中止旧追击。
	if(!isnull(pre_chase_intent) && (new_distance < old_distance || (!isnull(observed_step_at) && step_dir == turn(observed_step_dir, 180))))
		INVOKE_ASYNC(src, PROC_REF(stop_short_chase))
	var/interval = world.time - observed_step_at
	return_tile = null
	var/stale = observed_step_interval && interval > max(0.5 SECONDS, observed_step_interval * 1.5)
	if(!isnull(observed_step_at) && interval > 0 && interval <= 2 SECONDS && !stale)
		// 连续三个可见的相邻正交步 A、反向、A，只可能在同两格往返。
		if(step_dir == previous_step_dir && step_dir == turn(observed_step_dir, 180) && (step_dir in GLOB.cardinals))
			return_tile = old_loc
		observed_step_interval = (straight_steps >= 2 || alternating_steps) ? (observed_step_interval + interval) / 2 : interval
		alternating_steps = step_dir == previous_step_dir && (observed_step_dir == turn(step_dir, 90) || observed_step_dir == turn(step_dir, -90))
		previous_step_dir = observed_step_dir
		straight_steps = step_dir == observed_step_dir ? min(straight_steps + 1, 3) : 1
	else
		observed_step_interval = 0
		previous_step_dir = null
		alternating_steps = FALSE
		straight_steps = 1
	observed_step_at = world.time
	observed_step_dir = step_dir
	last_seen_direction = step_dir
	if(normal_pawn_step)
		pawn_course = step_dir
		pawn_course_at = world.time
	var/wake_for_run = observe_charge_step(source, old_loc, step_dir)
	if(chase_departure)
		// 重甲移动尚未恢复时保留这次跟进机会；新的脚步、强制位移或失联仍会立刻覆盖。
		chase_departure_until = max(world.time + max(0.5 SECONDS, observed_step_interval * 1.5), movement_ready_at() + SSfastprocess.wait)
		schedule_extra_turn(urgent = TRUE)
	else if(wake_for_run || (recovering_stamina && !dummy_level?.basic && closing && world.time >= movement_ready_at()))
		schedule_extra_turn(urgent = TRUE)
	else if(!busy && !extra_turn_timer)
		schedule_extra_turn()

// 出招与截步都考虑折返的两个落点。直线冲刺、踢击仍要求唯一可信的预测。
/datum/z121_ai_fight/proc/impact_tiles(delay, list/wave_tiles, feint_setup = FALSE)
	if(feint_setup)
		// 成功佯攻只限制移动半秒。后续的易伤和点击冷却都不能阻止走位。
		delay = max(0, delay - 0.5 SECONDS)
	if(!delay)
		return list(get_turf(enemy))
	// 带有实际波次范围的预判要独立检查出口，不能和普通挥击共享。
	if(wave_tiles || !turn_cache_valid())
		return predict_impact_tiles(delay, wave_tiles)
	var/list/ratings = turn_ratings()
	var/key = "prediction_[delay]"
	if(isnull(ratings[key]))
		ratings[key] = predict_impact_tiles(delay)
	return ratings[key]

/datum/z121_ai_fight/proc/predict_impact_tiles(delay, list/wave_tiles)
	if(return_tile && observed_step_interval && (enemy.mobility_flags & MOBILITY_MOVE))
		var/since_step = world.time - observed_step_at
		if(since_step <= max(0.5 SECONDS, observed_step_interval * 1.5) && since_step + delay >= observed_step_interval && sees(return_tile))
			var/turf/current = get_turf(enemy)
			if(current.z121_walk_edge(enemy, return_tile))
				return list(current, return_tile)
	var/turf/predicted = forecast_enemy_tile(delay, wave_tiles)
	return predicted ? list(predicted) : list()

/datum/z121_ai_fight/proc/strike_coverage(datum/intent/intent, delay, feint_setup = FALSE, turf/position, ignore_penalty = FALSE)
	var/list/tiles = impact_tiles(delay, feint_setup = feint_setup)
	if(!length(tiles))
		return null
	var/coverage = 0
	for(var/turf/tile as anything in tiles)
		if(position)
			// 反击必须兼顾所有可信的折返落点，并按出手位置排除顺势劈误伤。
			if((tile == fighter.loc && tile == position && !intent.cleave) || counter_lane_clear(position, tile, list(intent)))
				coverage++
		else if(tile == fighter.loc || attack_lane_clear(fighter.loc, tile, intent))
			coverage += !ignore_penalty && range_penalty(intent, get_dist(fighter, tile)) ? 0.5 : 1
	return coverage / length(tiles)

/datum/z121_ai_fight/proc/forecast_enemy_tile(time_to_hit, list/wave_tiles)
	var/turf/tile = get_turf(enemy)
	if(!(enemy.mobility_flags & MOBILITY_MOVE) || isnull(observed_step_at))
		return tile
	var/since_step = world.time - observed_step_at
	if(since_step > max(0.5 SECONDS, observed_step_interval * 1.5))
		return tile
	var/steps = FLOOR((since_step + time_to_hit) / (observed_step_interval || SSfastprocess.wait), 1)
	if(!steps)
		return tile
	if(!observed_step_interval || (straight_steps < 2 && !alternating_steps))
		// 刚换向，只有附近可走的格子均在本波范围内才采用慢招。
		return exits_within_wave(tile, steps, wave_tiles) ? tile : null
	for(var/i in 1 to min(3, steps))
		var/direction = alternating_steps && (i % 2) ? previous_step_dir : observed_step_dir
		var/turf/next = get_step(tile, direction)
		if(next && !sees(next))
			return null
		if(!tile.z121_walk_edge(enemy, next))
			return exits_within_wave(tile, steps - i + 1, wave_tiles) ? tile : null
		tile = next
	return steps <= 3 ? tile : null

// 正前方受阻时，玩家仍可转向。按剩余步数检查侧路、回头路和斜向出口。
/datum/z121_ai_fight/proc/exits_within_wave(turf/start, steps, list/wave_tiles)
	if(!wave_tiles || !(start in wave_tiles))
		return FALSE
	var/list/frontier = list(start)
	var/list/visited = list(start)
	for(var/i in 1 to min(3, steps))
		var/list/next_frontier = list()
		for(var/turf/tile as anything in frontier)
			for(var/direction in GLOB.alldirs)
				var/turf/next = get_step(tile, direction)
				if(!next || (next in visited))
					continue
				if(!sees(next))
					return FALSE
				if(!tile.z121_walk_edge(enemy, next))
					continue
				if(!(next in wave_tiles))
					return FALSE
				visited += next
				next_frontier += next
		if(!length(next_frontier))
			return TRUE
		frontier = next_frontier
	return steps <= 3

/datum/z121_ai_fight/proc/fits_special_budget(reserve, cost, preview_balance)
	return can_afford_cost(cost, reserve + fighter.max_stamina * 0.15, preview_balance)

/datum/z121_ai_fight/proc/ready_special_cost(datum/special_intent/special, obj/item/weapon, reserve, start_after = 0)
	var/result = special_cost_or_reason(special, weapon, reserve, start_after)
	return isnum(result) ? result : null

// 可用时返回原生耗费（包括零），否则返回本轮第一个阻塞条件。单独的预选不写入复盘。
/datum/z121_ai_fight/proc/special_cost_or_reason(datum/special_intent/special, obj/item/weapon, reserve, start_after, preview_balance)
	if(!special)
		return "没有战技"
	if(dummy_level?.basic)
		return "当前难度不使用战技"
	if(dummy_level && !istype(special, /datum/special_intent/limbguard) && world.time + start_after < dummy_level.next_attack_at)
		return "等待下一轮进攻"
	if(world.time + start_after < next_special_check)
		return "尚未到重试时间"
	if(HAS_TRAIT(fighter, TRAIT_PACIFISM) || !fighter.rmb_intent || !(fighter.rmb_intent.type in fighter.possible_rmb_intents))
		return "无法发动战技"
	var/datum/status_effect/cooldown = fighter.has_status_effect(/datum/status_effect/debuff/specialcd)
	if(cooldown && (!start_after || cooldown.duration < 0 || cooldown.duration > world.time + start_after))
		return "战技共享冷却"
	if(!(/datum/rmb_intent/strong in fighter.possible_rmb_intents) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return "姿态受限"
	if(special.requires_wielding && !weapon?.wielded)
		return "握法不符"
	var/skill = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(skill && fighter.get_skill_level(skill) < SKILL_LEVEL_JOURNEYMAN)
		return "熟练度不足（[special_skill_label(special, weapon)]）"
	var/cost = special.stamcost < 1 ? special.stamcost * fighter.max_stamina : special.stamcost
	var/shield_guard = istype(special, /datum/special_intent/limbguard) && istype(weapon, /obj/item/rogueweapon/shield)
	if(!(shield_guard && recovering_stamina) && fits_special_budget(reserve, cost, preview_balance))
		return cost
	if(shield_guard)
		// 回气时允许用防御储备启动盾护，落空也须付得起维持费和两次防御。只按当前实有耐力核算。
		var/remaining = max(reserve, defense_reserve(0))
		if(recovering_stamina)
			remaining = max(remaining - cost, rest_shield_reserve())
		var/upkeep = estimated_stamina_cost(BASE_PARRY_STAMINA_DRAIN)
		if(!can_spend_stamina(cost, remaining + upkeep))
			return "耐力储备不足"
		if(fighter.max_stamina / 3 <= estimated_stamina_cost(cost) + upkeep || !rest_shield_contact(null, TRUE))
			return "盾护回气收益不足"
		return cost
	return "耐力储备不足"

/datum/z121_ai_fight/proc/held_special(obj/item/weapon)
	if(istype(weapon, /obj/item/rogueweapon))
		var/obj/item/rogueweapon/melee_weapon = weapon
		return melee_weapon.special
	if(istype(weapon, /obj/item/gun/ballistic/revolver/rune))
		var/obj/item/gun/ballistic/revolver/rune/runelock = weapon
		return runelock.special
	if(!weapon)
		return fighter.unarmed_special

/datum/z121_ai_fight/proc/weapon_special_plans(reserve, opening, start_after = 0, feint_setup = FALSE, turf/counter_position, swapping = FALSE, preview_balance)
	var/hand = swapping ? fighter.get_inactive_hand_index() : fighter.active_hand_index
	var/obj/item/weapon = fighter.get_item_for_held_index(hand)
	var/datum/intent/intent = swapping ? fighter.o_intent : fighter.a_intent
	// 换手只在获选后执行。预选要使用同一只手的武器、熟练度、威力和冷却。
	if(swapping && (!istype(weapon, /obj/item/rogueweapon) || weapon.wielded || !melee_intent(intent, weapon) || counter_hand_ready_at(hand) > world.time + start_after))
		return
	var/datum/special_intent/special = held_special(weapon)
	// 留耐只预估下一笔自然恢复。共享冷却、失败重试和持械条件现在就必须满足。
	var/preview = !isnull(preview_balance)
	var/cost = special_cost_or_reason(special, weapon, reserve, preview ? 0 : start_after, preview_balance)
	var/list/evaluation
	if(!preview && !swapping && !feint_setup && !start_after && (!counter_position || counter_position == fighter.loc))
		evaluation = list("at" = world.time, "weapon" = REF(weapon), "unsafe" = recap_unsafe_attacks, "reason" = isnum(cost) ? "无法安全覆盖目标" : cost)
		special_evaluation = evaluation
	if(!isnum(cost) || weapon?.obj_broken || fighter.check_arm_grabbed(hand))
		return
	if(action_rejected(weapon, special?.type))
		if(evaluation)
			evaluation["reason"] = "战技提交连续失败"
		return
	var/utility = istype(special, /datum/special_intent/limbguard) || istype(special, /datum/special_intent/dagger_dash)
	if(preview && (utility || fits_special_budget(reserve, cost)))
		return
	if(utility)
		if(evaluation)
			evaluation["reason"] = "当前为辅助战技"
		if(!swapping && !feint_setup && fighter.Adjacent(enemy))
			if(istype(special, /datum/special_intent/limbguard) && istype(weapon, /obj/item/rogueweapon/shield))
				var/zone = planned_shield_zone()
				if(!zone)
					return
				return list(list("special" = special, "weapon" = weapon, "target" = enemy, "utility" = TRUE, "zone" = zone))
			return list(list("special" = special, "weapon" = weapon, "target" = enemy, "utility" = TRUE))
		return
	var/list/special_aim = list()
	var/aim_weight = 1
	var/impact = start_after + (special.use_doafter ? special.delay * fighter.do_after_coefficent() : special.delay)
	if(ishuman(enemy) && !(istype(special, /datum/special_intent/arcyne_descent) && (feint_setup || observed_opening_covers(impact))))
		// 对人形的战技直接调用 apply_generic_weapon_damage，不触发普攻的护位拦截。
		aim_weight = best_aim_weight(intent, turn_ratings(), PEN_NONE, special.delay, opening, special_aim, special, feint_setup = feint_setup, keep_alternative = TRUE)
		if(aim_weight <= 0)
			return
	var/armor_stops = spell_direct_protected(enemy) || counter_special_blocked(special, impact, special_aim, weapon, feint_setup)
	var/shin = istype(special, /datum/special_intent/shin_swipe)
	var/axe = istype(special, /datum/special_intent/axe_swing)
	if(axe && !(enemy.mobility_flags & MOBILITY_STAND))
		// 原生横扫仍会施加控制，但只对站立目标结算腿部伤害。
		armor_stops = TRUE
	if(armor_stops && !shin && !axe && evaluation)
		evaluation["reason"] = "预计被护甲吸收"
	var/controls = shin || axe || istype(special, /datum/special_intent/whip_coil) || istype(special, /datum/special_intent/ground_smash)
	if(counter_position && opening && armor_stops && !controls)
		return
	var/list/plans = special_target_plans(special, weapon, opening, cost, reserve, aim_weight, start_after, feint_setup, counter_position, evaluation, armor_stops, special_aim, preview_balance)
	if(!length(plans))
		return
	if(evaluation)
		evaluation["reason"] = armor_stops ? "预计被护甲吸收" : "其他招式更合适"
	var/list/weak = special_aim["weak_alternative"]
	var/list/alternatives
	for(var/list/plan as anything in plans)
		plan["zone"] = special_aim["zone"]
		if(special_aim["npc_effect"])
			plan["npc_effect"] = TRUE
		if(special_aim["npc_ward"])
			plan["npc_ward"] = TRUE
		if(plan["control_followup"] && evaluation)
			evaluation["reason"] = "控制后招收益较低"
		else if(plan["pressure_wear"] && evaluation)
			evaluation["reason"] = "战技耗甲收益较低"
		plan["armor_stops"] = armor_stops || plan["npc_capped"]
		plan["body_chance"] = special_aim["body_chance"]
		plan["weak_point"] = special_aim["weak_point"]
		plan["wear_value"] = special_aim["wear_value"]
		plan["switch_hand"] = swapping
		plan["special"] = special
		plan["weapon"] = weapon
		if(weak)
			// 共用同一施放位置和覆盖预测，保留两种落点供收招风险复核和跨手比较。
			var/list/alternative = plan.Copy()
			alternative["zone"] = weak["zone"]
			alternative["npc_effect"] = weak["npc_effect"]
			alternative["npc_ward"] = weak["npc_ward"]
			alternative["weak_point"] = TRUE
			alternative["body_chance"] = weak["body_chance"]
			alternative["wear_value"] = weak["wear_value"]
			alternative["extra_head_option"] = TRUE
			alternative["score"] *= weak["species_score"] / aim_weight
			set_species_scores(alternative, weak, plan["score"] * weak["generic_score"] / aim_weight, plan["generic_peak"])
			LAZYADD(alternatives, list(alternative))
	if(length(alternatives))
		plans += alternatives
	return plans

// 后撤步会由原生 safe_throw_at 将自己推后一格，绕过普通移动入口。
/datum/z121_ai_fight/proc/backstep_landing_safe(committing = FALSE)
	if(!fighter.Adjacent(enemy))
		return FALSE
	// 与原生 polearm_backstep 取同一个后撤方向，战技出手前再核对落点与斜移的中间格。
	var/turf/forward = get_step(fighter, fighter.dir)
	var/turf/landing = forward ? get_step_away(fighter, forward) : null
	if(!landing || enters_charge_lane(fighter.loc, landing) || (!can_open_distance(fighter.loc, landing) && !committed_threat()))
		return FALSE
	if(committing)
		if(trap_blocks_step(fighter.loc, landing, live = TRUE))
			return FALSE
		var/turf/blocked_fire = blocking_fire(fighter.loc, landing)
		if(blocked_fire)
			note_fire_avoidance(blocked_fire)
			return FALSE
	return can_step(landing) ? landing : null

// 选招只读取装备。确定施放后才调整右键姿态、瞄准、消耗和复盘。
/datum/z121_ai_fight/proc/try_weapon_special(reserve, opening, list/plan)
	if(!plan || !validate() || evading || warned_turfs[fighter.loc])
		return FALSE
	if(!plan["utility"] && !spell_attack_useful(plan))
		return FALSE
	if(targeting_disabled() && (followup_delayed() || plan["utility"] || (!duel && group_visible_count)))
		return FALSE
	if(plan["stationary_special"] && (!stationary_attack_window() || !stationary_target_mobile()))
		return FALSE
	var/datum/special_intent/special = plan["special"]
	var/obj/item/weapon = fighter.get_active_held_item()
	if(weapon != plan["weapon"] || isnull(ready_special_cost(special, weapon, reserve)))
		return FALSE
	var/turf/backstep
	var/turf/before_step
	var/turf/contact
	var/escaping_swing
	if(istype(special, /datum/special_intent/polearm_backstep))
		backstep = backstep_landing_safe(TRUE)
		if(!backstep)
			return FALSE
		before_step = fighter.loc
		contact = last_seen_tile
		escaping_swing = committed_threat()
	var/guarding = istype(special, /datum/special_intent/limbguard)
	var/rest_deadline
	var/selected_zone = plan["zone"]
	if(guarding && istype(weapon, /obj/item/rogueweapon/shield) && !dummy_level?.basic)
		selected_zone = selected_zone || preferred_shield_zone(require_repeat = TRUE)
		rest_deadline = rest_shield_contact(selected_zone, TRUE)
		if(!selected_zone || !rest_deadline)
			return FALSE
	else if(guarding && recovering_stamina)
		return FALSE
	var/atom/click_target = plan["target"]
	if(!pilot_choices)
		next_special_check = world.time + 1 SECONDS
	aim_at_zone(guarding ? (selected_zone || preferred_shield_zone()) : selected_zone)

	if(!apply_attack_mode(/datum/rmb_intent/strong))
		return FALSE
	// 由玩家右键入口支付体力、部署招式并结算冷却。持续动作中仍可手动结束代打。
	stop_short_chase()
	if(QDELETED(src) || !pilot_can_act() || !profile_still_allowed())
		return FALSE
	if(is_admin_pilot() && (fighter.get_active_held_item() != weapon || isnull(ready_special_cost(special, weapon, max(reserve, defense_reserve(opening))))))
		return FALSE
	if(pilot_choices)
		next_special_check = world.time + 1 SECONDS
	var/decision = pilot_choices && !plan["utility"] ? pilot_choice_reason(plan) : null
	started_special = special
	if(!plan["utility"])
		cancel_counter_wake()
		begin_offensive_cast(special)
		if(decision && dummy_record?.cast_event)
			dummy_record.cast_event["战术依据"] = decision
		note_art_choice(special, plan)
	var/previous_pool = mark_stamina("战技")
	fighter.try_special_attack(click_target, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	mark_stamina(previous_pool)
	if(guarding)
		var/datum/status_effect/buff/clash/limbguard/guard = fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard)
		if(guard?.shield_origin == weapon && guard?.owner == fighter)
			prepared_guard = guard
			if(istype(weapon, /obj/item/rogueweapon/shield))
				start_shield_watch(guard)
				if(rest_deadline)
					plan_rest_shield(guard, rest_deadline)
	var/succeeded = !!fighter.has_status_effect(/datum/status_effect/debuff/specialcd)
	// 原生后撤步在施放时推移一格，只有确实到达复核过的落点才消耗本轮退步。
	if(succeeded && backstep && !dummy_level && fighter.loc == backstep && contact && !is_searching())
		note_spacing_move(before_step, backstep, contact, escaping_swing ? "规避挥击" : "战技后撤步", escaping_swing, exchange_reach(), max(1, visible_enemy_reach()))
	if(!plan["utility"])
		finish_offensive_cast(special, succeeded)
		if(succeeded && decision)
			record_pilot_choice(decision)
		if(succeeded && istype(special, /datum/special_intent/shin_swipe))
			record_shin_cast(plan)
	else if(succeeded && !guarding)
		dummy_record?.used_utility(special, weapon)
	if(!prepared_guard && !succeeded)
		started_special = null
		return FALSE
	// 部位防护立即建立，原生自行处理启动和切换计时，无进攻战技的延迟结算。
	if(!guarding)
		special_recovery_until = world.time + special.delay
	counter_ready = FALSE
	return TRUE

// 侧扫和斧扫在原生 process_attack 中按 used_hand 镜像。swap_hand 和右键战技均不改写该值。
/datum/special_intent/proc/z121_forecast_offsets(mob/living/user)
	return tile_coordinates

/datum/special_intent/side_sweep/z121_forecast_offsets(mob/living/user)
	var/side = user.used_hand == 1 ? -1 : 1
	return list(list(0, 0), list(side, 0), list(side, -1))

/datum/special_intent/axe_swing/z121_forecast_offsets(mob/living/user)
	var/side = user.used_hand == 1 ? -1 : 1
	return list(list(-side, 0), list(0, 0, 0.2 SECONDS), list(side, 0, 0.4 SECONDS))

/datum/z121_ai_fight/proc/special_target_plans(datum/special_intent/special, obj/item/weapon, opening, cost, reserve, aim_weight, start_after, feint_setup, turf/counter_position, list/evaluation, armor_stops, list/special_aim, preview_balance)
	var/backstep = istype(special, /datum/special_intent/polearm_backstep)
	if(backstep && counter_position && counter_position != fighter.loc)
		return
	if(backstep && !backstep_landing_safe())
		return
	var/turf/target = get_turf(enemy)
	var/list/offsets = special.z121_forecast_offsets(fighter)
	if(!length(offsets) || (opening && start_after >= opening))
		return

	var/first_delay = special.use_doafter ? special.delay * fighter.do_after_coefficent() : special.delay
	// 每波先整理一次延迟和朝向。试瞄不同地格时沿用同一张图形。
	var/list/wave_offsets = alist()
	var/pattern_radius = 0
	var/turf/caster_tile = counter_position || get_turf(fighter)
	var/facing = fighter.dir
	if(caster_tile != fighter.loc)
		// move_one 落地后用 face_atom 面敌，横纵距离相同时面向东西。
		var/axis = abs(target.x - caster_tile.x) < abs(target.y - caster_tile.y) ? (NORTH|SOUTH) : (EAST|WEST)
		facing = get_dir(caster_tile, target) & axis
	var/list/candidates = special.use_clickloc ? list(target) : list(get_step(caster_tile, facing))
	for(var/list/offset as anything in offsets)
		pattern_radius = max(pattern_radius, abs(offset[1]), abs(offset[2]))
		var/impact = first_delay
		if(length(offset) >= 3 && offset[3])
			// do_after 的首波先阻塞 _manage_grid，随后各波再等待偏移与基础前摇。
			impact += offset[3] + (special.use_doafter ? special.delay : 0)
		if(!wave_offsets[impact])
			wave_offsets[impact] = list()
		var/list/wave = wave_offsets[impact]
		wave += list(telegraph_rotate_offset(offset[1], offset[2], special.respect_dir ? facing : NORTH))
	if(special.use_clickloc)
		// 将各波的图形对准预期落点。可以点在敌人前方，让范围边缘封住其去路。
		for(var/impact in wave_offsets)
			var/list/expected = impact_tiles(start_after + impact, feint_setup = feint_setup)
			if(!length(expected))
				expected += target
			for(var/turf/predicted as anything in expected)
				for(var/list/offset as anything in wave_offsets[impact])
					var/turf/center = locate(predicted.x - offset[1], predicted.y - offset[2], predicted.z)
					if(center)
						candidates |= center
	var/resource_weight = attack_stamina_weight(cost, reserve, preview_balance)
	var/value_multiplier = aim_weight * resource_weight
	var/remaining = max(0, opening - start_after)
	if(start_after && opening)
		value_multiplier *= remaining / opening

	// 原地进攻及普通抢位预览共用站桩证据。进阶也按已观察到的招架比较自身可用战技。
	var/list/pressure
	var/wear_share = 0
	var/against_parry = FALSE
	var/ring = istype(special, /datum/special_intent/greatsword_swing)
	var/shin = istype(special, /datum/special_intent/shin_swipe)
	var/require_followup = armor_stops && (shin || istype(special, /datum/special_intent/axe_swing))
	if((!opening || !counter_position) && !feint_setup && !dummy_level?.basic && !backstep && istype(weapon, /obj/item/rogueweapon))
		against_parry = ishuman(enemy) && !targeting_disabled() && !recovering_stamina && !evading && !warned_turfs[fighter.loc] && !enemy_attack_pending() && !enemy_hand_may_answer() && !pursuit_time_left() && (can_pressure_parry() || (pursuit_marker(/datum/status_effect/buff/weapon_binded) && !confirmed_parry_break()))
		var/stationary = stationary_attack_window()
		if(stationary)
			pressure = list("discount" = stationary_pressure(), "push" = istype(special, /datum/special_intent/greatflail_swing))
		if(armor_stops && ishuman(enemy) && (stationary || against_parry || ring || spell_direct_protected(enemy)))
			wear_share = special_wear_share(special, special_aim, start_after + first_delay)

	var/click_lock = special.z121_click_lock()
	var/commit = click_lock ? max(special.z121_movement_lock(), special.z121_vulnerability(), estimate_action_cooldown(click_lock)) : special.z121_self_commit()
	// 异步战技的前摇与自身冷却重叠，do_after 则要等原生调用返回后才开始冷却。
	var/ready_after = max(commit, special.delay + (special.use_doafter ? first_delay : 0))
	if(!duel && opponent_count() > 1)
		value_multiplier *= group_risk(start_after + ready_after)
	// 扣除无法防守或走位这段时间的反击风险；同一战技只计一次，不能因波次多而重复扣。
	var/ordinary_power = max(1, weapon ? weapon.force_dynamic : fighter.get_punch_dmg())
	var/exposure_cost = ordinary_power * 0.25 * max(0, commit - remaining) / CLICK_CD_MELEE
	if(ring && !remaining)
		// 各波已按整个定身及易伤周期折算为单位时间收益，风险也按同一周期折算。
		exposure_cost *= CLICK_CD_MELEE / max(CLICK_CD_MELEE, ready_after)
	var/list/plans = list()

	var/list/visible = turn_view()
	var/list/escape_exits = list()
	var/list/area_preview = length(candidates) > 1 ? list() : null
	for(var/turf/origin as anything in candidates)
		if(!origin || get_dist(origin, target) > pattern_radius + 3)
			continue
		var/turf/click_tile = special.use_clickloc ? origin : target
		if((special.range && get_dist(caster_tile, click_tile) > special.range) || telegraph_path_blocked(caster_tile, click_tile))
			continue
		if(special.use_clickloc && (click_tile.density || !sees(click_tile)))
			continue
		var/list/choice = list("target" = special.use_clickloc ? origin : enemy, "cost" = cost, "start_delay" = start_after)
		var/waves_value = special_target_value(origin, wave_offsets, special, weapon, remaining, choice, ready_after, escape_exits, visible, feint_setup, counter_position, evaluation, reserve, pressure, area_preview, wear_share, preview_balance)
		if(waves_value <= 0)
			continue
		var/weak_followup = shin && armor_stops && !choice["shin_chase"] && (!choice["control_followup"] || (choice["follow_wear_only"] && !choice["follow_focus"]))
		if(weak_followup)
			if(!start_after && !feint_setup && !choice["area_value"] && (!counter_position || counter_position == fighter.loc) && save_shield_cooldown(weapon, reserve))
				if(evaluation)
					evaluation["reason"] = "后招仅磨甲，保留盾护"
				continue
			// 仍然允许以易伤衔接磨甲，但低价值后招本身没有站桩或破招架优先权。
			waves_value *= 0.55
			if(construct_policy)
				choice["generic_waves"] *= 0.55
		// 反招架不能假设目标站桩。按每波真实落点覆盖率计算，至少抵一击基础威力才为耗甲单独参选。
		if((against_parry || ring) && choice["expected_wear"] >= ordinary_power)
			choice["pressure_wear"] = TRUE
		var/useful_control = choice["control_followup"] && !weak_followup && (!choice["follow_wear_only"] || choice["follow_focus"])
		if(against_parry && (choice["pressure_wear"] || useful_control))
			choice["break_parry"] = TRUE
		if(ring && armor_stops && !choice["pressure_wear"] && !choice["area_value"])
			if(evaluation)
				evaluation["reason"] = "环扫预计耗甲不足一击"
			continue
		if(require_followup && !choice["control_followup"] && !choice["pressure_wear"])
			if(evaluation)
				evaluation["reason"] = "腿甲挡伤且无可靠后招"
			continue
		if(ring && waves_value <= exposure_cost && evaluation)
			evaluation["reason"] = "环扫收益不足以承担定身"
		if(waves_value > exposure_cost)
			choice["score"] = (waves_value - exposure_cost) * value_multiplier
			choice["base_score"] = waves_value * resource_weight
			// 磨甲按覆盖率折算，整次施放至少抵一次普通攻击的基础威力才值得抢先使用。
			if(pressure && choice["stationary_coverage"] && choice["score"] > 0 && (!armor_stops || useful_control || choice["area_value"] || choice["expected_wear"] >= ordinary_power))
				choice["stationary_special"] = TRUE
			if(construct_policy)
				var/unweighted = max(0, choice["generic_waves"] - exposure_cost) * value_multiplier / aim_weight
				var/raw_aim = special_aim["zone"] ? special_aim["generic_score"] : 1
				var/raw_peak = special_aim["zone"] ? special_aim["generic_peak"] : 1
				set_species_scores(choice, special_aim, unweighted * raw_aim, unweighted * raw_peak)
				if(species_prefers_head() && (choice["fixed_non_head"] || choice["fixed_zone"] == BODY_ZONE_CHEST))
					choice["head_fallback"] = "战技固定部位"
			plans += list(choice)
	return plans

/datum/z121_ai_fight/proc/special_target_value(turf/origin, list/wave_offsets, datum/special_intent/special, obj/item/weapon, opening, list/choice, ready_after, list/escape_exits, list/visible, feint_setup, turf/counter_position, list/evaluation, reserve, list/pressure, list/area_preview, wear_share = 0, preview_balance)
	var/value = 0
	var/protected_body = spell_direct_protected(enemy)
	var/wave_number = 0
	var/list/area_weights = !duel && opponent_count() > 1 ? list() : null
	var/turf/projected = pressure ? get_turf(enemy) : null
	var/path_chance = 1
	var/needs_adjacent = initial(special.respect_adjacency)
	var/shin = istype(special, /datum/special_intent/shin_swipe)
	var/axe = istype(special, /datum/special_intent/axe_swing)
	var/ring = istype(special, /datum/special_intent/greatsword_swing)
	// 普通链枷在范围结算时锁定受击者，随后才施加效果。走位预测用前者，反击期限用后者。
	var/effect_delay = istype(special, /datum/special_intent/flail_sweep) ? max(world.tick_lag, CEILING(0.1 SECONDS, world.tick_lag)) : 0
	for(var/impact in wave_offsets)
		wave_number++
		var/list/tiles = list()
		var/list/others = area_weights ? list() : null
		for(var/list/offset as anything in wave_offsets[impact])
			var/turf/tile = locate(origin.x + offset[1], origin.y + offset[2], origin.z)
			if(!tile || tile.density)
				continue
			if(!special_tile_safe(tile, others, area_preview))
				if(evaluation)
					evaluation["reason"] = "范围内有旁人"
				return FALSE
			if(needs_adjacent && (counter_position ? counter_position.Adjacent(tile, null, fighter) : fighter.Adjacent(tile)))
				needs_adjacent = FALSE
			tiles += tile
		// 后续落空的波次仍要检查旁人。已知的反击窗口只给能在窗口内落下的波次计收益。
		var/effect_at = impact + effect_delay
		if(needs_adjacent || (opening && (effect_at > opening || (effect_at == opening && !feint_setup && world.time >= feint_opening_until))))
			continue
		var/time_to_hit = choice["start_delay"] + impact
		if(length(others))
			score_area_wave(area_weights, others, tiles, special, weapon, wave_number, time_to_hit, visible)
		// 横扫会将主目标留在本格，不能再沿原脚步预支余波伤害，但下一波仍可能覆盖其他敌人。
		if((axe && value > 0) || (pressure && !projected))
			continue
		var/list/expected = pressure ? list(projected) : impact_tiles(time_to_hit, tiles, feint_setup)
		// 横扫每波仅一格。不能把分时命中的三个地格当成同时封住两个折返位置。
		if(axe && length(expected) > 1)
			if(evaluation)
				evaluation["reason"] = "横扫无法覆盖折返落点"
			continue
		if((counter_position || feint_setup) && ((opening && effect_at >= opening) || length(expected - tiles)))
			continue
		var/coverage = 0
		for(var/turf/predicted as anything in expected)
			if(predicted in tiles)
				var/discount = pressure && predicted == enemy.loc ? pressure["discount"] : 0
				coverage += wave_coverage(predicted, tiles, time_to_hit, escape_exits, visible, discount, pressure ? counter_position : null) * path_chance / length(expected)
		if(!coverage)
			continue
		var/power = special.z121_wave_power(fighter, enemy, weapon, wave_number, time_to_hit, feint_setup)
		if(power <= 0 && !axe)
			continue
		var/extra = 0
		if(ring && wave_number == 3 && ishuman(enemy))
			var/datum/special_intent/greatsword_swing/swing = special
			extra = swing.z121_extra_power(fighter, enemy)
		if(wear_share > 0)
			var/wear = power * wear_share
			choice["expected_wear"] += wear * coverage
			// 环扫确认被甲挡伤时只看耗甲收益。其他战技保留原有折价估值，二者不叠加。
			power = (ring || protected_body) ? wear * 0.35 : max(power, wear * 0.35)
			if(extra)
				choice["ring_extra_wear"] = extra * wear_share * coverage
				choice["expected_wear"] += choice["ring_extra_wear"]
				extra *= wear_share * 0.35
		power = (protected_body && !wear_share) ? 0 : power + extra
		var/raw_power = power
		if(!protected_body && (construct_policy || can_profile_npc()))
			power *= fixed_species_weight(special, weapon, time_to_hit, feint_setup, choice, power)
		var/can_control = (shin || axe) ? !length(expected - tiles) : (length(expected) == 1 && (istype(special, /datum/special_intent/whip_coil) || istype(special, /datum/special_intent/ground_smash)))
		if(can_control && !choice["control_followup"] && !feint_setup && !targeting_disabled())
			var/bonus = control_followup_value(special, weapon, counter_position || fighter.loc, expected, choice["cost"], reserve, time_to_hit, choice["start_delay"] + ready_after, !!pressure, choice, preview_balance)
			if(bonus > 0)
				power += bonus
				raw_power += bonus
				choice["control_followup"] = TRUE
				if(shin && retreating_enemy())
					choice["shin_chase"] = TRUE
				if(axe && can_pressure_parry())
					choice["axe_pressure"] = TRUE
		if(power <= 0)
			continue
		if(ring)
			// 只有本波覆盖的概率增加才追加减速收益。内圈重复命中不会重复计入完整控制。
			var/improvement = max(0, coverage - choice["ring_coverage"])
			if(improvement && (enemy.mobility_flags & MOBILITY_MOVE) && !targeting_disabled())
				var/slow_value = weapon.force_dynamic * 0.15 * improvement / coverage
				power += slow_value
				raw_power += slow_value
			choice["ring_coverage"] = max(coverage, choice["ring_coverage"])
			choice["ring_wave_[wave_number]"] = coverage
		if(pressure)
			if(projected == enemy.loc && !choice["stationary_coverage"])
				choice["stationary_coverage"] = coverage
				// 单人环扫只有减速价值，不按波数叠加，更不预支多人命中的定身和暴露。
				if(pressure["push"])
					power += weapon.force_dynamic * 0.1
					raw_power += weapon.force_dynamic * 0.1
			if(pressure["push"])
				// 只有前波命中才会推入下一圈，不能把推开后的落点也视为站桩。
				var/turf/landing = predict_flail_landing(counter_position || fighter.loc, projected, visible)
				if(landing != projected)
					path_chance = coverage
					projected = landing
		// 破甲突刺走范围结算。仍按原生前摇估计走位，能覆盖所有预测位置才参与近分优先比较。
		if(!opening && ishuman(enemy) && istype(special, /datum/special_intent/piercing_lunge) && !length(expected - tiles) && expect_dodge(turn_ratings(), get_dist(fighter, enemy), time_to_hit, feint_setup))
			choice["dodge_priority"] = 1
		if(isnull(choice["windup"]) || choice["windup"] > effect_at)
			choice["windup"] = effect_at
		var/recovery = max(SSfastprocess.wait, ready_after - effect_at)
		// 为战技主动停手的时间也占用本轮进攻机会。现有冷却、抢位预演仍沿用原来的评分。
		if(!isnull(preview_balance))
			effect_at += choice["start_delay"]
		value += attack_timing_value(power, effect_at, recovery, opening) * coverage
		if(construct_policy)
			choice["generic_waves"] += attack_timing_value(raw_power, effect_at, recovery, opening) * coverage

	// 必须能打到主目标。次要目标按人取最可信的一波，避免同一个人的多段伤害挤掉单体选项。
	if(value > 0 && length(area_weights))
		var/bonus = 0
		for(var/mob/living/other as anything in area_weights)
			bonus += area_weights[other]
		choice["area_value"] = min(1.35, bonus)
		value *= 1 + choice["area_value"]
		if(construct_policy)
			choice["generic_waves"] *= 1 + choice["area_value"]
	return value

/datum/z121_ai_fight/proc/restore_tactics()
	if(started_special?.howner == fighter)
		started_special.cancelled = TRUE
	started_special = null
	restore_attack_mode()
	if(ai_zone && fighter.zone_selected == ai_zone)
		fighter.select_zone(original_zone)
		fighter.aimheight = original_aimheight
		fighter.update_zone_selector_hud()
	ai_zone = null
	lower_prepared_guard()
