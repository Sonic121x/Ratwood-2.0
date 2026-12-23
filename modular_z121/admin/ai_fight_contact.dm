// 接敌时只用可见的近战动作。按住鼠标并不表示已挥击，也不保证有蓄力招式。
/datum/z121_ai_fight
	var/threat_seen = FALSE
	var/ignored_hold = FALSE
	var/under_warning = FALSE
	var/recap_ignored_holds = 0
	var/recap_charge_threats = 0
	var/recap_incoming_swings = 0
	var/recap_warning_entries = 0
	var/entry_enemy_reach
	var/entry_own_reach
	var/outside_since
	var/contact_at
	var/exclusive_at
	var/rejoin_from
	var/turf/contact_enemy_tile
	var/recap_contact_time = 0
	var/recap_exclusive_time = 0
	var/recap_rejoin_time = 0
	var/recap_rejoins = 0
	var/recap_entries = 0
	var/recap_guarded_steps = 0
	var/list/contact_losses = list()
	var/datum/intent/cached_charge
	var/cached_charge_dir
	var/charge_line_clear
	var/cached_contact_distance
	var/datum/intent/contact_intent
	var/datum/weakref/rest_observed_intent
	var/rest_observed_at
	var/rest_in_melee = FALSE
	var/rest_observed_time = 0
	var/rest_exposed_time = 0
	var/rest_followup_entries = 0

// 射程决定能不能打。只有在近身会损失威力或穿甲的武器上，才需要比较不同距离的收益。
/datum/z121_ai_fight/proc/preferred_contact_distance()
	if(pressed_intent)
		return weapon_spacing(pressed_intent)
	if(turn_cache_valid() && !isnull(cached_contact_distance) && contact_intent == fighter.a_intent)
		return cached_contact_distance
	var/best_distance = 1
	var/list/options = fighter.possible_a_intents
	if(enemy.mobility_flags & MOBILITY_STAND)
		for(var/datum/intent/option as anything in options)
			if(option.effective_range > 1 && range_penalty(option, 1) && melee_intent(option, fighter.get_active_held_item()))
				best_distance = best_full_distance(options)
				break
	best_distance = isanimal(enemy) ? animal_spacing(best_distance) : tempo_spacing(best_distance)
	if(turn_cache_valid())
		cached_contact_distance = best_distance
		contact_intent = fighter.a_intent
	return best_distance

/datum/z121_ai_fight/proc/best_full_distance(list/options)
	var/list/values = list()
	var/peak = 0
	var/obj/item/weapon = fighter.get_active_held_item()
	var/list/ratings = turn_ratings()
	for(var/datum/intent/option as anything in options)
		if(!usable_attack_intent(option, weapon) || (dummy_level?.basic && istype(option, /datum/intent/effect)))
			continue
		var/delay = attack_windup(option)
		if(!dummy_level?.basic && protected_swing(option) && !slow_swing_fits(option, delay))
			continue
		var/at = weapon_spacing(option)
		var/recovery = max(0, estimate_attack_clickcd(option.clickcd) - delay)
		var/value = attack_timing_value(strike_power(option), delay, recovery, 0)
		if(!dummy_level?.basic && ishuman(enemy))
			value *= best_aim_weight(option, ratings, option.penfactor, delay, 0, list(), distance = at)
		values["[at]"] = max(values["[at]"], value)
		peak = max(peak, value)
	var/nearest = INFINITY
	for(var/key in values)
		if(values[key] >= 0.9 * peak)
			nearest = min(nearest, text2num(key))
	return peak ? nearest : 1

// 寻路可能让出执行权，提交前再看本次移动会不会重新进入已经挥出的攻击线。
/datum/z121_ai_fight/proc/steps_into_swing(turf/origin, turf/step)
	if(isanimal(enemy) || committed_threat())
		var/datum/intent/incoming = isanimal(enemy) ? primary_foe?.live_swing() : observed_intent?.resolve()
		if(incoming && attack_lane_clear(enemy.loc, step, incoming, enemy, fighter) && !attack_lane_clear(enemy.loc, origin, incoming, enemy, fighter))
			return TRUE
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/entry as anything in visible_threats)
			if(entry != primary_foe && entry.covers(src, step, TRUE) && !entry.covers(src, origin, TRUE))
				return TRUE
	return FALSE

// 原地已有攻击线时只走安全的接近步。对角线可先缩短正交路程，不能绕回上一格。
/datum/z121_ai_fight/proc/try_press_contact(distance)
	if(pressed_intent || releasing || fighter.is_swinging() || !fighter.a_intent || known_enemy_guard())
		return FALSE
	// 一格内的换角也用同一处留位检查。已获得反击窗口时仍允许按计划准备后招。
	if(parry_step_tile && (!hand_ready() || (dummy_level && !dummy_level.attack_ready())) && (distance > 1 || !pending_counter()) && keep_shift_position())
		return TRUE
	if(distance <= 1 || distance <= preferred_contact_distance() || !chase_available(TRUE) || special_pending())
		return FALSE
	move_requested = TRUE
	if(world.time < movement_ready_at())
		return TRUE
	var/datum/intent/intent = dummy_level?.basic ? fighter.a_intent : spacing_attack_intent(visible_enemy_reach())
	if(distance > intent.reach || !attack_lane_clear(fighter.loc, enemy.loc, intent))
		approach(intent)
		return TRUE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/list/expected = return_tile ? list(return_tile) : null
	var/group_risk_here = group_exposure(origin)
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		if(!(direction & get_dir(origin, target)))
			continue
		var/turf/step = get_step(origin, direction)
		if(!engagement_step(origin, step, target, visible) || !attack_lane_clear(step, target, intent) || group_exposure(step) > group_risk_here)
			continue
		var/score = (distance - get_dist(step, target)) * 16 - step_exposure(origin, step, impacts)
		if(expected && covers_followup(step, expected, intent))
			score += 8
		if(score > best_score)
			best_score = score
			best = step
	if(!best)
		return FALSE
	stop_short_chase()
	path = null
	return move_one(best, purpose = recovering_stamina ? "回气跟进" : "冷却贴近") || step_consumed_turn(origin)

// 选中落点不代表已经移动。原生确实尝试、触发碰撞或上下文变更时才停止本轮。
/datum/z121_ai_fight/proc/step_consumed_turn(turf/origin)
	return QDELETED(src) || QDELETED(fighter) || fighter.loc != origin || last_stop_at == world.time || world.time < movement_ready_at() || evading || moving || is_searching() || opening_door

/datum/z121_ai_fight/proc/observed_charge_threat()
	if(isnull(windup_seen_at) || is_searching() || !enemy.atkswinging || enemy.atkswinging != windup_button || enemy.is_swinging())
		return
	var/datum/intent/intent = windup_intent?.resolve()
	if(!intent || intent != enemy.used_intent || !(enemy.dir & get_dir(enemy, fighter)))
		return
	if(!isturf(enemy.loc) || !isturf(fighter.loc))
		return
	// 选招、佯攻与耐力预算会多次询问同一条攻击线，只在本拍双方未换格时复用。
	if(!turn_cache_valid())
		return attack_lane_clear(enemy.loc, fighter.loc, intent, enemy, fighter) ? intent : null
	if(cached_charge != intent || cached_charge_dir != enemy.dir)
		cached_charge = intent
		cached_charge_dir = enemy.dir
		charge_line_clear = attack_lane_clear(enemy.loc, fighter.loc, intent, enemy, fighter)
	if(charge_line_clear)
		return intent

// 以本手正常能用的最远近战意图判断射程，避免上次选了柄击就误判长短兵。
/datum/z121_ai_fight/proc/pressure_reach()
	var/obj/item/weapon = fighter.get_active_held_item()
	var/reach = 1
	for(var/datum/intent/intent as anything in fighter.possible_a_intents)
		if(intent.reach > reach && !protected_swing(intent) && usable_attack_intent(intent, weapon, check_cleave = FALSE))
			reach = intent.reach
	return reach

/datum/z121_ai_fight/proc/short_reach_pressure()
	return !is_searching() && visible_enemy_reach() > pressure_reach()

// 只放宽走位限制。对手挥出、范围攻击、另一手待发和无法正常招架时不作冒进判断。
/datum/z121_ai_fight/proc/can_press_windup()
	var/datum/intent/incoming = observed_charge_threat()
	if(!incoming || incoming.cleave || !incoming.parriable_intent || evading || warned_turfs[fighter.loc] || recovering_stamina || enemy_hand_may_answer())
		return FALSE
	if(!short_reach_pressure() || !defense_available() || !can_parry_incoming(incoming) || !can_spend_stamina(0, defense_reserve(0)))
		return FALSE
	for(var/obj/item/weapon in fighter.held_items)
		if(weapon.can_parry && !weapon.obj_broken && !fighter.check_arm_grabbed(fighter.get_held_index_of_item(weapon)))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/reset_contact_pressure()
	close_rest_observation()
	rest_observed_intent = null
	clear_ranged_approach()
	forget_rest_pursuit()
	reset_rest_route()
	clear_pace_hold()
	close_tempo_sample()
	tempo_ready_at = null
	held_opportunity = FALSE
	cached_contact_distance = null
	contact_intent = null
	reset_stationary_target()
	clear_retreat("接触中断")
	rest_retreat_target = null
	if(!isnull(contact_at))
		recap_contact_time += world.time - contact_at
	if(!isnull(exclusive_at))
		recap_exclusive_time += world.time - exclusive_at
	contact_at = null
	exclusive_at = null
	rejoin_from = null
	contact_enemy_tile = null
	outside_since = null
	entry_wait_until = null
	entry_enemy_reach = null
	entry_own_reach = null
	ignored_hold = FALSE
	threat_seen = FALSE

// 仅在最后一段接近中计时。这里的单方射程表示装备覆盖，未假定对方已准备好出手。
/datum/z121_ai_fight/proc/sample_contact(turf/own_step_from)
	var/other = visible_enemy_reach()
	var/own = pressure_reach()
	var/distance = get_dist(fighter, enemy)
	if(entry_enemy_reach != other || entry_own_reach != own)
		var/range_expanded = entry_enemy_reach && distance > entry_enemy_reach && distance <= other
		entry_enemy_reach = other
		entry_own_reach = own
		entry_wait_until = null
		outside_since = null
		// 对手在原地换成长兵也能重新覆盖安全格。只在确实跨过旧射程且有攻击线时重找出口。
		if(range_expanded && recovering_stamina && rest_step_used && !length(rest_escape_path) && uses_rest_footwork() && !HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA))
			if(!targeting_disabled() && read_enemy_reach(require_lane = TRUE) >= distance)
				rest_step_used = FALSE
				rest_last_retreat = null
				note_rest_decision("复核退路", "对手射程增加")
	if(dummy_record?.track_rest_footwork)
		// 只在已确认可辨认武器的接敌采样中取最远招式。移动信号不重新查看对手双手。
		var/datum/intent/longest = rest_longest_intent(other)
		rest_observed_intent = longest ? WEAKREF(longest) : null
	if(recovering_stamina)
		sample_rest_observation()
	sample_strike_return(distance)
	sample_exchange(distance, other)
	if(!dummy_level)
		sample_stationary_target(distance, own, other)
	if(distance > other + 1)
		if(isnull(outside_since))
			outside_since = world.time
		else if(world.time >= outside_since + 1 SECONDS)
			entry_wait_until = null
	else
		outside_since = null
		if(distance <= other && own < other)
			entry_wait_until = world.time
	var/adjacent = distance == 1 && fighter.loc.Adjacent(enemy.loc, enemy, fighter)
	if(adjacent)
		if(isnull(contact_at))
			ranged_contact_reached()
			contact_at = world.time
			recap_entries++
			if(!isnull(rejoin_from))
				recap_rejoins++
				recap_rejoin_time += world.time - rejoin_from
				rejoin_from = null
		contact_enemy_tile = enemy.loc
	else if(!isnull(contact_at))
		recap_contact_time += world.time - contact_at
		contact_at = null
		rejoin_from = world.time
		var/reason = "位移或阻隔"
		if(enemy.loc != contact_enemy_tile)
			reason = "对手拉开"
		else if(own_step_from)
			if(evading || warned_turfs[own_step_from])
				reason = "避开预警"
			else if(recovering_stamina)
				reason = "回气"
			else if(enemy_attack_pending() || enemy_hand_may_answer())
				reason = "应对来招"
			else
				reason = "主动走位"
		contact_losses[reason]++
	if(distance > own && distance <= other && read_enemy_reach(require_lane = TRUE) >= distance)
		if(isnull(exclusive_at))
			exclusive_at = world.time
	else if(!isnull(exclusive_at))
		recap_exclusive_time += world.time - exclusive_at
		exclusive_at = null

// 回气期间只累计有把握判断攻击线的区间。相同时间的多次移动只改变下一段的状态。
/datum/z121_ai_fight/proc/close_rest_observation()
	if(isnull(rest_observed_at))
		return
	var/elapsed = world.time - rest_observed_at
	rest_observed_time += elapsed
	if(rest_in_melee)
		rest_exposed_time += elapsed
	rest_observed_at = null

// 由接敌采样、可见脚步和回气开始通知。沿用已观察到的射程，不为复盘单独获取敌人资料。
/datum/z121_ai_fight/proc/sample_rest_observation()
	if(!dummy_record?.track_rest_footwork || !recovering_stamina)
		return
	close_rest_observation()
	if(!entry_enemy_reach || is_searching() || !pilot_can_act() || !isturf(fighter?.loc) || !last_seen_tile || last_seen_tile != enemy?.loc || last_seen_tile.z != fighter.z)
		return
	var/datum/intent/longest = rest_observed_intent?.resolve()
	if(entry_enemy_reach > 1 && longest?.reach != entry_enemy_reach)
		return
	// rest_clearance 同时检查可见的其他威胁，多个敌人覆盖一格仍只计一次。
	rest_in_melee = !rest_clearance(fighter.loc, entry_enemy_reach, longest)
	rest_observed_at = world.time

// 仅在普通追击实际落地后，用同一敌人位置重算移动前后的攻击线。对手追近和非主动位移不属于跟进。
/datum/z121_ai_fight/proc/note_rest_followup(urgent, purpose, turf/origin, turf/landing, turf/contact)
	if(!dummy_record?.track_rest_footwork || urgent || (purpose && purpose != "回气跟进" && purpose != "冷却贴近" && purpose != "节奏回切"))
		return
	if(!contact || contact != last_seen_tile || contact != enemy?.loc || !entry_enemy_reach || is_searching() || !pilot_can_act() || !can_observe_enemy())
		return
	if(origin.z != contact.z || landing.z != contact.z || fighter.pulledby || fighter.moving_from_pull || fighter.force_moving || fighter.throwing)
		return
	var/datum/intent/longest = rest_observed_intent?.resolve()
	if(entry_enemy_reach > 1 && longest?.reach != entry_enemy_reach)
		return
	if(rest_clearance(origin, entry_enemy_reach, longest) && !rest_clearance(landing, entry_enemy_reach, longest))
		rest_followup_entries++
		note_rest_decision("主动重返射程", purpose || "接近寻路")

/datum/z121_ai_fight/proc/rest_exposure_metrics()
	var/ongoing = isnull(rest_observed_at) ? 0 : world.time - rest_observed_at
	var/observed = rest_observed_time + ongoing
	var/exposed = rest_exposed_time + (rest_in_melee ? ongoing : 0)
	return list(
		"可判定秒数" = z121_dummy_record_seconds(observed),
		"近战暴露秒数" = z121_dummy_record_seconds(exposed),
		"近战暴露率（%）" = observed ? round(100 * exposed / observed, 0.1) : "无法判断",
		"主动重返射程" = rest_followup_entries,
	)

/datum/z121_ai_fight/proc/contact_recap_lines()
	var/adjacent = recap_contact_time + (isnull(contact_at) ? 0 : world.time - contact_at)
	var/exclusive = recap_exclusive_time + (isnull(exclusive_at) ? 0 : world.time - exclusive_at)
	var/rejoin = recap_rejoins ? "[round(recap_rejoin_time / recap_rejoins / (1 SECONDS), 0.01)] 秒" : "无样本"
	return list(
		"来招　忽略非蓄力按住 [recap_ignored_holds] 次，有效蓄力 [recap_charge_threats] 次，朝自身挥击 [recap_incoming_swings] 次，身处预警 [recap_warning_entries] 轮。",
		"贴身　进入一格 [recap_entries] 次，共 [round(adjacent / (1 SECONDS), 0.01)] 秒，仅对方射程覆盖 [round(exclusive / (1 SECONDS), 0.01)] 秒，迎蓄力切入 [recap_guarded_steps] 格。重新贴近 [recap_rejoins] 次，平均 [rejoin]。脱离原因　[format_recap_counts(contact_losses)]",
	)
