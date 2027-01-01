/datum/z121_ai_fight
	var/pre_chase_intent
	var/chase_steps = 0
	var/chase_reset_at = 0
	var/chase_departure = FALSE
	var/chase_departure_until = 0
	var/chase_sample_at
	var/chase_sample_revision
	var/chase_skip_logged = FALSE
	var/chase_diagonal_logged = FALSE
	var/list/recap_chase_skips = list()
	var/recap_first_chase = 0
	var/recap_diagonal_chase = 0
	var/intercepted_step_at
	var/charge_stepped = FALSE
	var/contact_steps = 0

// 敌人还在当前射程内，但预计命中时已离开，或双持第二击够不到。只用相邻格找回攻击线；
// 有现成普攻时仅为改善实际距离惩罚挪一步，找不到更好的格子就直接出手。
/datum/z121_ai_fight/proc/try_contact_step(list/attack_aim, distance, reserve)
	var/datum/intent/current = fighter.a_intent
	var/penalty = attack_aim ? attack_position_penalty(current, distance) : 0
	if(attack_aim && !penalty)
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/following = can_follow_footsteps(TRUE) && intercepted_step_at != observed_step_at
	var/closing_pair = !attack_aim && !following
	if(closing_pair)
		// 没有新脚步时只为确实差一格的副手贴近，不因连段即将过期在原地来回换边。
		var/datum/intent/second = planned_paired_intent(weapon, FALSE)
		if(!second || distance != second.reach + 1)
			return FALSE
	if(!chase_available() || fighter.m_intent == MOVE_INTENT_RUN || enemy_hand_may_answer() || !safe_chase_surface(fighter.loc))
		return FALSE
	if(world.time < movement_ready_at())
		if(!attack_aim)
			move_requested = TRUE
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/list/visible = turn_view()
	var/list/impacts = possible_weapon_impacts()
	var/list/ratings = turn_ratings()
	var/list/intents = attack_aim ? list(current) : fighter.possible_a_intents
	var/best_score = 0
	var/turf/best
	var/delay = max(world.tick_lag, 0.1 SECONDS)
	for(var/direction in GLOB.cardinals)
		if(TICK_CHECK)
			break
		var/turf/step = get_step(origin, direction)
		if(!engagement_step(origin, step, target, visible))
			continue
		var/separation = get_dist(step, target)
		if(attack_aim)
			if(attack_position_penalty(current, separation) >= penalty || !counter_lane_clear(step, target, list(current)))
				continue
		else if(separation > distance || (closing_pair && separation == distance))
			continue
		var/risk = step_exposure(origin, step, impacts)
		// 这一步是可选的，不进死角或来不及脱身的范围。
		if(risk >= 12)
			continue
		var/list/options = rank_attack_intents(intents, weapon, separation, FALSE, 0, reserve, FALSE, ratings, start_after = delay, require_contact = TRUE, position = step)
		var/list/choice = pressure_choice(options)
		if(!choice || choice["gap"] || (closing_pair && !choice["paired"]) || (attack_aim && !attack_aim["armor_stops"] && choice["armor_stops"]))
			continue
		var/score = choice["score"] / (1 + risk / 24)
		if(score > best_score)
			best = step
			best_score = score
	if(!best || !move_one(best, purpose = "调整攻击距离"))
		return QDELETED(src)
	if(fighter.loc == best)
		contact_steps++
		if(following)
			intercepted_step_at = observed_step_at
	path = null
	repath_at = 0
	blocked_since = null
	return TRUE

// 保留同一次左键蓄力，至多跟一个正交格。实际移动会应用招式的 charging_slowdown。
/datum/z121_ai_fight/proc/follow_charged_attack(deadline, correcting = FALSE)
	if(charged_reply?.setup_spent)
		return FALSE
	var/datum/intent/intent = pressed_intent
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!intent || charge_stepped || !is_charging() || intent.movement_interrupt || intent != fighter.used_intent || intent != fighter.a_intent || intent.masteritem != weapon || fighter.atkswinging != LEFT_CLICK)
		return FALSE
	if(weapon?.obj_broken || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!weapon) || fighter.check_arm_grabbed(fighter.active_hand_index) || !hand_ready() || !can_afford_attack())
		return FALSE
	if(!can_walk_for_combat() || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.m_intent == MOVE_INTENT_RUN || fighter.confused || fighter.pulledby || fighter.pulling || fighter.doing || releasing || evading || warned_turfs[fighter.loc] || !isnull(interrupt_swing_at))
		return FALSE
	var/wait_for_move = max(0, movement_ready_at() - world.time)
	if(wait_for_move > SSfastprocess.wait)
		return FALSE
	var/remaining = max(wait_for_move, remaining_press_windup())
	if((deadline && world.time + remaining >= deadline) || (guard_counter_press && (!guard_reply_available() || remaining >= opening_time_left())) || (confirmed_strong_attack && remaining >= strong_reply_window()))
		return FALSE
	var/turf/target = enemy.loc
	var/turf/expected = target
	if(straight_steps >= 2 || alternating_steps)
		expected = forecast_enemy_tile(remaining)
		if(!expected)
			return FALSE
	else if(return_tile)
		var/list/tiles = impact_tiles(remaining)
		if(length(tiles) > 1)
			expected = tiles[2]
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/turf/best
	var/best_score = -INFINITY
	var/list/impacts = possible_weapon_impacts()
	var/list/intents = list(intent)
	var/datum/intent/paired = planned_paired_intent(weapon, FALSE)
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!engagement_step(origin, step, target, visible))
			continue
		if(!counter_lane_clear(step, target, intents) || (expected != target && !counter_lane_clear(step, expected, intents)))
			continue
		if(paired && (!counter_lane_clear(step, target, list(paired)) || (expected != target && !counter_lane_clear(step, expected, list(paired)))))
			continue
		var/risk = step_exposure(origin, step, impacts)
		if(correcting && (risk >= 12 || !step.can_traverse_safely(fighter) || strike_coverage(intent, remaining, position = step) != 1))
			continue
		var/score = -abs(get_dist(step, target) - weapon_spacing(intent)) - risk
		if(score > best_score)
			best_score = score
			best = step
	if(!best)
		return FALSE
	if(wait_for_move)
		move_requested = TRUE
		return TRUE
	charge_stepped = TRUE
	if(!move_one(best, purpose = "蓄力调距"))
		return QDELETED(src)
	if(correcting && fighter.loc == best && !range_penalty(intent, get_dist(fighter, enemy)))
		recap_range_steps++
	if(charged_reply && charged_reply == counter_window && fighter.loc == best)
		charged_reply.setup_spent = TRUE
		charged_reply.method = "补步"
	if(!validate() || react_to_warnings())
		return TRUE
	if(pressed_intent != intent || !is_charging() || fighter.loc != best || fighter.get_active_held_item() != weapon || !fighter.CanReach(enemy, weapon) || get_dist(fighter, enemy) > intent.reach || (deadline && world.time + remaining_press_windup() >= deadline))
		cancel_press()
	else if(hand_ready() && can_afford_attack())
		attack()
	return TRUE

/datum/z121_ai_fight/proc/stop_short_chase()
	if(isnull(pre_chase_intent))
		return
	var/previous = pre_chase_intent
	pre_chase_intent = null
	// 贴身、转向或预警打断短跑时保留余量。未真正跑出下一格，不延长恢复时间。
	if(chase_steps && !chase_reset_at)
		chase_reset_at = world.time + 1 SECONDS
	if(!QDELETED(fighter) && fighter.m_intent == MOVE_INTENT_RUN && !fighter.get_buckled_animal_mount())
		fighter.toggle_rogmove_intent(previous, TRUE)

// 巨石只限制跑步。保留短跑之前的潜行或步行，未在追击的跑步姿态则主动降为步行。
/datum/z121_ai_fight/proc/slow_for_boulder()
	record_chase_skip("巨石改步行")
	return switch_to_walk()

/datum/z121_ai_fight/proc/first_chase_step()
	return chase_departure && !isnull(observed_step_at) && world.time <= chase_departure_until

// 与实际步数在同一落地分支结算。转向被原生改为步行、碰撞或被迫停下都不扣跑步格数。
/datum/z121_ai_fight/proc/record_chase_step(turf/origin)
	if(first_chase_step() && !evading && !is_searching() && can_observe_enemy() && get_dist(fighter, enemy) <= get_dist(origin, enemy))
		if(abs(fighter.x - enemy.x) + abs(fighter.y - enemy.y) < abs(origin.x - enemy.x) + abs(origin.y - enemy.y))
			recap_first_chase++
			chase_departure = FALSE
	if(isnull(pre_chase_intent))
		return
	if(fighter.m_intent != MOVE_INTENT_RUN)
		stop_short_chase()
		record_chase_skip("原生移动转为步行")
		return
	chase_reset_at = 0
	if(++chase_steps >= 3)
		stop_short_chase()

/datum/z121_ai_fight/proc/chase_recap_line()
	return "追击　首次拉开后跟进 [recap_first_chase] 次，斜向短跑 [recap_diagonal_chase] 次，实际跑步 [ran_steps] 格。放弃短跑（按机会）　[format_recap_counts(recap_chase_skips)]。"

/datum/z121_ai_fight/proc/safe_chase_surface(turf/tile)
	if(uses_pawn_vision() && tile != fighter.loc && !pawn_floor_seen(tile) && !pawn_memory_edge(fighter.loc, tile))
		return FALSE
	return walk_surface_safe(tile)

// 已经看过的相邻地面仍可能变湿或失去桥面。记忆只许可尝试该步，不能跳过落脚检查。
/datum/z121_ai_fight/proc/walk_surface_safe(turf/tile)
	if(!tile || tile.GetComponent(/datum/component/wet_floor))
		return FALSE
	// 离开深水还要支付游泳耐力；有桥面或能悬浮时照常追步。
	var/turf/open/water/water = tile
	return !istype(water) || !water.swim_skill || water.platform_atom_count || fighter.is_floor_hazard_immune()

// 游泳在离开深水时扣耐力。只读通行条件，不调用会给游泳经验的消耗结算。
/datum/z121_ai_fight/proc/rest_walk_edge(turf/origin, turf/destination)
	if(!destination || !safe_chase_surface(destination))
		return FALSE
	var/turf/open/water/water = origin
	if(istype(water) && water.swim_skill && !water.platform_atom_count && !fighter.is_floor_hazard_immune() && !(fighter.movement_type & FLYING) && !HAS_TRAIT(fighter, TRAIT_ON_BOAT))
		if(!water.swimdir || get_dir(origin, destination) != water.dir)
			return FALSE
	if(destination.x != origin.x && destination.y != origin.y)
		return safe_chase_surface(locate(destination.x, origin.y, origin.z)) && safe_chase_surface(locate(origin.x, destination.y, origin.z))
	return TRUE

/datum/z121_ai_fight/proc/can_follow_footsteps(allow_return = FALSE)
	if(!enemy_has_controls() || (straight_steps < 2 && !(allow_return && return_tile)) || isnull(observed_step_at) || world.time - observed_step_at > max(0.5 SECONDS, observed_step_interval * 1.5))
		return FALSE
	return (observed_step_dir in GLOB.cardinals) && chase_available()

/datum/z121_ai_fight/proc/chase_available(allow_windup = FALSE)
	if((enemy_attack_pending() && !(allow_windup && can_press_windup())) || pressed_intent || releasing || evading || warned_turfs[fighter.loc] || world.time < special_recovery_until)
		return FALSE
	if(!fighter.a_intent || !can_walk_for_combat() || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || fighter.incapacitated() || fighter.restrained() || fighter.confused || fighter.pulledby || fighter.pulling || fighter.doing)
		return FALSE
	return TRUE

// 横移也可能连续同向两步。只有刚观察到的这一步确实拉远了距离，才跳过试探。
/datum/z121_ai_fight/proc/retreating_enemy()
	if(!can_follow_footsteps())
		return FALSE
	var/turf/previous = get_step(enemy, turn(observed_step_dir, 180))
	return previous && get_dist(fighter, previous) < get_dist(fighter, enemy)

/datum/z121_ai_fight/proc/chase_tile_visible(turf/tile, list/visible)
	return (tile in visible) && in_fight_cone(tile) && (!fighter.lighting_alpha || get_dist(fighter, tile) <= fighter.see_in_dark || tile.get_lumcount() > 0)

/datum/z121_ai_fight/proc/clear_chase_step(turf/start, turf/destination, list/visible)
	if(!destination)
		return FALSE
	var/by_memory = uses_pawn_vision() && !chase_tile_visible(destination, visible) && pawn_memory_edge(start, destination)
	if((!by_memory && (!chase_tile_visible(destination, visible) || (locate(/mob/living) in destination))) || !safe_footwork_step(start, destination))
		return FALSE
	// 移动中的人只限制眼前这一步。后续步骤到达后再复核，不把临时冲刺线当作永久障碍。
	return start != fighter.loc || !enters_charge_lane(start, destination, visible)

// 共用有方向的短步通行结果。回切试算允许返回现在的站位，实际移动仍经 move_one 复核。
/datum/z121_ai_fight/proc/tactical_step(turf/from, turf/step)
	if(!step || step == enemy.loc || get_dist(from, step) != 1 || from.z != step.z)
		return FALSE
	var/list/edges
	if(turn_cache_valid())
		LAZYINITLIST(step_candidates)
		edges = step_candidates[from]
		if(!edges)
			edges = list()
			step_candidates[from] = edges
		else if(!isnull(edges[step]))
			step_reuses++
			return edges[step]
	step_checks++
	var/reason
	var/seen = chase_tile_visible(step, turn_view())
	if(!seen && !(uses_pawn_vision() ? pawn_memory_edge(from, step) : rest_memory_edge(from, step)))
		reason = "不可见"
	else if(warned_turfs[step] || !safe_footwork_step(from, step))
		reason = "预警或地形"
	else if(enters_charge_lane(from, step))
		reason = "正面冲刺"
	else if(steps_into_swing(from, step) || group_exposure(step) >= 20)
		reason = "挥击或夹击"
	else if(seen)
		for(var/mob/living/occupant in step)
			if(occupant != fighter)
				reason = "位置被占"
				break
	if(reason)
		step_rejections[reason]++
	if(edges)
		edges[step] = !reason
	return !reason

// 仅用于主动接敌、换角等单步预选。紧急撤离、后续路径探索和最终移动各自复查通行。
/datum/z121_ai_fight/proc/engagement_step(turf/origin, turf/step, turf/target, list/visible)
	if(!dummy_level?.basic && turn_cache_valid() && !recovering_stamina && !is_searching())
		return tactical_step(origin, step) && can_open_distance(origin, step) && !telegraph_path_blocked(step, target)
	if(!clear_chase_step(origin, step, visible) || !can_open_distance(origin, step))
		return FALSE
	return !telegraph_path_blocked(step, target) && !steps_into_swing(origin, step) && (!recovering_stamina || rest_walk_edge(origin, step))

/datum/z121_ai_fight/proc/preserve_chase_stamina()
	return saving_stamina() || (!dummy_level?.basic && fighter.stamina > fighter.max_stamina * 0.3 && rest_gain_near())

// 在预计出手位置检查实际可用的普攻。不试切姿态，也不预支回气或体质减耗。
/datum/z121_ai_fight/proc/can_afford_chase(turf/landing, turf/target, steps)
	if(preserve_chase_stamina())
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	if(steps <= 0 || weapon?.obj_broken || !fighter.has_hand_for_held_index(fighter.active_hand_index, !!weapon) || fighter.check_arm_grabbed(fighter.active_hand_index))
		return FALSE
	var/reserve = defense_reserve(0)
	// carbon/Move 每步 stamina_add(2)，同时扣除等量精力。抵达后不能已经进入停手回气区。
	var/run_cost = steps * 2
	var/hot = fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX
	if(!HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) && fighter.max_stamina - fighter.stamina - (hot ? steps * 3 : run_cost) <= reserve + fighter.max_stamina * 0.05)
		return FALSE
	var/datum/intent/paired = planned_paired_intent(weapon, FALSE)
	if(target && paired && !counter_lane_clear(landing, target, list(paired)))
		return FALSE
	var/list/modes = normal_attack_modes()
	var/cheapest = INFINITY
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		// 冲刺时尚未确认抵达后的安全窗口，不能靠只在长破绽中才可用的慢招凑足进攻预算。
		if(protected_swing(candidate) || !usable_attack_intent(candidate, weapon, check_cleave = FALSE) || (target && !counter_lane_clear(landing, target, list(candidate))))
			continue
		for(var/mode in modes)
			cheapest = min(cheapest, next_attack_cost(candidate, weapon, mode = mode))
	if(cheapest == INFINITY || !can_spend_stamina(run_cost + cheapest, reserve))
		return FALSE
	var/energy_cost = hot ? ceil((run_cost + cheapest) * 1.5) : run_cost + cheapest
	return HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_ENERGY) || fighter.energy > energy_cost

// 只展开朝当前目击格前进的正交边，每层至多两条。斜线上的第一步允许格距持平，
// 两轴距离之和仍须严格缩短。至多预看三步，每次只提交首步，下一格按新战况重算。
/datum/z121_ai_fight/proc/plan_chase_route(list/plan, turf/tile, turf/target, datum/intent/intent, desired, list/visible, list/impacts, depth = 0, cost = 0, turf/first)
	if(depth && get_dist(tile, target) <= desired && attack_lane_clear(tile, target, intent))
		if(!can_afford_chase(tile, target, min(depth, 3 - chase_steps)))
			plan["reason"] = "耐力或后招不足"
			return
		if(cost < plan["cost"])
			plan["cost"] = cost
			plan["step"] = first
			var/bearing = get_dir(fighter, tile)
			plan["diagonal"] = ISDIAGONALDIR(bearing)
		return
	// 射手可能在三步之外。仅在目击释放后允许先跑完一段安全的接近路线，
	// 仍为后续攻击留耐，不把本段终点当作已经能够命中的位置。
	if(plan["rush"] && depth == 3 - chase_steps)
		var/gap = get_dist(tile, target)
		var/partial_cost = cost + 40 + gap * 10
		if(gap > desired && gap < get_dist(fighter, target) && partial_cost < plan["cost"] && can_afford_chase(tile, null, depth))
			plan["cost"] = partial_cost
			plan["step"] = first
			plan["diagonal"] = ISDIAGONALDIR(get_dir(fighter, tile))
		return
	if(depth >= 3 || cost >= plan["cost"])
		return
	var/toward = get_dir(tile, target)
	for(var/direction in GLOB.cardinals)
		// 面敌时横移会被原生移动改为步行，不能把这一步当成可连续跑出的路线。
		if(!(direction & toward) || turn_delay(tile, direction))
			continue
		var/turf/step = get_step(tile, direction)
		// 规划时往往还在步行，按即将采用的跑步状态检查休眠藤蔓等机关。
		if(step == target || !clear_chase_step(tile, step, visible) || trap_blocks_step(tile, step, TRUE))
			continue
		if(plan["shooters"] && ranged_exposure(step, plan["shooters"], visible) > plan["exposed"])
			continue
		if(boulder_on_step(tile, step))
			plan["boulder"] = TRUE
			continue
		var/risk = step_exposure(tile, step, impacts)
		if(plan["rush"] && (risk >= 12 || steps_into_swing(tile, step)))
			continue
		if(risk >= 12 && !safe_footwork_step(step, tile))
			continue
		var/step_cost = 8 + risk + evasion_step_interval(tile, direction)
		plan_chase_route(plan, step, target, intent, desired, visible, impacts, depth + 1, cost + step_cost, first || step)

/datum/z121_ai_fight/proc/chase_triggered(distance, datum/z121_ranged_contact/release)
	if(release)
		return TRUE
	if(!enemy_has_controls())
		return FALSE
	return first_chase_step() || retreating_enemy() || opening_time_left(FALSE) || pursuit_time_left() || (short_reach_pressure() && distance <= visible_enemy_reach() + 1)

/datum/z121_ai_fight/proc/record_chase_skip(reason)
	if(reason && !chase_skip_logged)
		chase_skip_logged = TRUE
		recap_chase_skips[reason]++
		dummy_record?.event("放弃短跑", reason)

/datum/z121_ai_fight/proc/decline_chase(reason)
	stop_short_chase()
	record_chase_skip(reason)
	return try_intercept_step()

/datum/z121_ai_fight/proc/check_short_chase()
	if(isnull(pre_chase_intent))
		return
	if(fighter.m_intent != MOVE_INTENT_RUN || !chase_available(TRUE) || enemy_hand_may_answer() || preserve_chase_stamina())
		stop_short_chase()
		return
	var/datum/intent/intent = hand_ready() ? fighter.a_intent : spacing_attack_intent(visible_enemy_reach())
	var/distance = get_dist(fighter, enemy)
	if(!intent || recovering_stamina || distance <= preferred_contact_distance() || !chase_triggered(distance, ranged_rush_window(ranged_contacts())))
		stop_short_chase()

// 直走只截下一格，连续往返时则守住刚离开的格子。两个位置都要保留攻击线。
/datum/z121_ai_fight/proc/try_intercept_step()
	if(world.time < max(movement_ready_at(), next_footwork) || fighter.m_intent == MOVE_INTENT_RUN || recovering_stamina || !can_follow_footsteps(TRUE))
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/turf/predicted = return_tile || get_step(target, observed_step_dir)
	if(!predicted || !(enemy.mobility_flags & MOBILITY_MOVE) || !safe_chase_surface(origin))
		return FALSE
	var/other_reach = visible_enemy_reach()
	var/datum/intent/intent = spacing_attack_intent(other_reach)
	var/distance = get_dist(origin, target)
	var/predicted_range = get_dist(origin, predicted)
	if(max(distance, predicted_range) > intent.reach + 1)
		return FALSE
	var/preferred_range = preferred_contact_distance()
	if(!return_tile)
		var/dx = abs(target.x - origin.x)
		var/dy = abs(target.y - origin.y)
		var/along_axis = (observed_step_dir & (EAST|WEST)) ? dx > dy : dy > dx
		// 沿直线后撤的目标交给追击。
		if(along_axis && predicted_range >= distance)
			return FALSE
	var/list/visible = turn_view()
	if(!chase_tile_visible(predicted, visible) || warned_turfs[predicted] || !safe_chase_surface(predicted) || (locate(/mob/living) in predicted) || !target.z121_walk_edge(enemy, predicted))
		return FALSE
	var/obj/structure/stairs/stairs = locate() in target
	if(stairs && stairs.get_transit_destination(get_dir(target, predicted)) != predicted)
		return FALSE
	var/list/intents = list(intent)
	var/covered = counter_lane_clear(origin, target, intents) && counter_lane_clear(origin, predicted, intents) && predicted_range <= preferred_range
	if(!return_tile && covered)
		return FALSE
	var/turf/best
	var/list/impacts = possible_weapon_impacts()
	var/origin_exposure = step_exposure(origin, origin, impacts)
	var/hold_position = covered && !origin_exposure && !hand_ready()
	// 一次实际观察最多触发一次截步。若当前位置已能兼顾折返两格，冷却中也不再追着换边。
	if(intercepted_step_at == observed_step_at)
		return hold_position
	var/list/enemy_sight = dview(combat_view(), target)
	// 当前格顾不到两格时，允许承担少量潜在风险抢位；明确的预警仍由通行检查拦截。
	var/best_score = footwork_score(origin, null, enemy_sight, preferred_range) - origin_exposure - (covered ? 0 : 24)
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(step == predicted || !engagement_step(origin, step, target, visible))
			continue
		if(!counter_lane_clear(step, target, intents) || !counter_lane_clear(step, predicted, intents))
			continue
		if(distance <= preferred_range && get_dist(step, predicted) > preferred_range)
			continue
		// 只剩原路可退的凹角不适合截步，身后原路可能被对手或旁人封住。
		var/has_exit = FALSE
		for(var/exit_direction in GLOB.cardinals)
			var/turf/onward = get_step(step, exit_direction)
			if(onward != origin && onward != predicted && clear_chase_step(step, onward, visible))
				has_exit = TRUE
				break
		if(!has_exit)
			continue
		var/score = footwork_score(step, origin, enemy_sight, preferred_range) - step_exposure(origin, step, impacts)
		if(step == last_footwork_origin)
			score -= 12
		if(score > best_score)
			best_score = score
			best = step
	if(!best)
		return hold_position
	intercepted_step_at = observed_step_at
	if(!move_one(best, purpose = "折返截步"))
		return QDELETED(src)
	if(fighter.loc == best)
		recap_intercepts++
		resume_approach()
	path = null
	repath_at = 0
	blocked_since = null
	return TRUE

/datum/z121_ai_fight/proc/try_chase_step(datum/intent/intent)
	if(dummy_level?.basic || world.time < movement_ready_at())
		return FALSE
	var/distance = get_dist(fighter, enemy)
	var/desired = preferred_contact_distance()
	var/list/shooters = ranged_contacts()
	var/datum/z121_ranged_contact/release = ranged_rush_window(shooters)
	if(distance <= desired || !chase_triggered(distance, release))
		return decline_chase()
	// 同一可见脚步或反击机会内，即使因冷却反复评估也只计一次。
	if(isnull(chase_sample_at) || chase_sample_revision != vision_revision || max(observed_step_at, counter_window?.opened_at, stable_target_since, release?.released_at) > chase_sample_at)
		chase_sample_at = world.time
		chase_sample_revision = vision_revision
		chase_skip_logged = FALSE
		chase_diagonal_logged = FALSE
	if(chase_reset_at && world.time >= chase_reset_at)
		chase_steps = 0
		chase_reset_at = 0
	if(chase_steps >= 3)
		return decline_chase("三格已用尽")
	if(!chase_available(TRUE) || enemy_hand_may_answer())
		return decline_chase("来招或行动受限")
	if(HAS_TRAIT(fighter, TRAIT_NORUN) || fighter.legcuffed || fighter.get_buckled_animal_mount() || !fighter.check_armor_skill())
		return decline_chase("装备或移动受限")
	if(preserve_chase_stamina())
		conserve_action("改用步行接近")
		return decline_chase("为交锋保留耐力")
	if(recovering_stamina || fighter.energy <= 0)
		return decline_chase("耐力或后招不足")
	if((!release && distance > desired + 3) || !safe_chase_surface(fighter.loc))
		return decline_chase("无安全短路线")
	var/list/plan = list("cost" = INFINITY, "rush" = !!release)
	var/list/visible = turn_view()
	if(length(shooters))
		plan["shooters"] = shooters
		plan["exposed"] = ranged_exposure(fighter.loc, shooters, visible)
	plan_chase_route(plan, fighter.loc, enemy.loc, intent, desired, visible, possible_weapon_impacts())
	var/turf/step = plan["step"]
	if(plan["boulder"] || (step && boulder_on_step(fighter.loc, step, live = TRUE)))
		// 交回普通接近，允许沿原路穿过巨石，不为保留跑步而横切拦截。
		return !slow_for_boulder()
	if(!step)
		return decline_chase(plan["reason"] || "无安全短路线")
	if(!plan["diagonal"] && prefer_another_approach(step, intent))
		return decline_chase("改走更安全路线")
	if(trap_blocks_step(fighter.loc, step, TRUE, TRUE))
		return decline_chase("地面陷阱")
	if(isnull(pre_chase_intent))
		if(fighter.m_intent == MOVE_INTENT_RUN)
			return FALSE
		var/previous = fighter.m_intent
		fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
		if(QDELETED(src))
			return TRUE
		if(fighter.m_intent != MOVE_INTENT_RUN)
			return decline_chase("无法切换跑步")
		pre_chase_intent = previous
		if(!validate())
			stop_short_chase()
			return TRUE
	var/before_run = ran_steps
	var/mob/living/target = enemy
	var/released = release?.released_at
	if(fighter.m_intent != MOVE_INTENT_RUN || !move_one(step, purpose = release ? "远程出手后突进" : "短跑追击"))
		if(QDELETED(src))
			return TRUE
		record_chase_skip("移动未完成")
		stop_short_chase()
		return is_searching()
	if(QDELETED(src))
		return TRUE
	path = null
	repath_at = 0
	blocked_since = null
	if(fighter.loc == step)
		resume_approach()
		if(ran_steps > before_run && !isnull(released))
			note_ranged_rush(target, released)
		if(ran_steps > before_run && plan["diagonal"] && !chase_diagonal_logged)
			chase_diagonal_logged = TRUE
			recap_diagonal_chase++
	if(is_searching())
		return TRUE
	if(fighter.loc != step)
		stop_short_chase()
	else
		check_short_chase()
	return TRUE
