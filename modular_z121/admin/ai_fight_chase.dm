/datum/z121_ai_fight
	var/pre_chase_intent
	var/chase_direction
	var/chase_steps = 0
	var/next_chase_at = 0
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
		if(!clear_chase_step(origin, step, visible) || telegraph_path_blocked(step, target))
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
	if(!best || !move_one(best))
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
		if(!clear_chase_step(origin, step, visible))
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
	if(!move_one(best))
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
	chase_direction = null
	chase_steps = 0
	next_chase_at = world.time + 1 SECONDS
	if(!QDELETED(fighter) && fighter.m_intent == MOVE_INTENT_RUN && !fighter.get_buckled_animal_mount())
		fighter.toggle_rogmove_intent(previous, TRUE)

/datum/z121_ai_fight/proc/safe_chase_surface(turf/tile)
	if(tile.GetComponent(/datum/component/wet_floor))
		return FALSE
	// 离开深水还要支付游泳耐力；有桥面或能悬浮时照常追步。
	var/turf/open/water/water = tile
	return !istype(water) || !water.swim_skill || water.platform_atom_count || fighter.is_floor_hazard_immune()

/datum/z121_ai_fight/proc/can_follow_footsteps(allow_return = FALSE)
	if(!enemy_has_controls() || (straight_steps < 2 && !(allow_return && return_tile)) || isnull(observed_step_at) || world.time - observed_step_at > max(0.5 SECONDS, observed_step_interval * 1.5))
		return FALSE
	return (observed_step_dir in GLOB.cardinals) && chase_available()

/datum/z121_ai_fight/proc/chase_available()
	if(enemy_attack_pending() || pressed_intent || releasing || evading || warned_turfs[fighter.loc] || world.time < special_recovery_until)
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
	return (tile in visible) && z121_in_view_cone(fighter, tile) && (!fighter.lighting_alpha || get_dist(fighter, tile) <= fighter.see_in_dark || tile.get_lumcount() > 0)

/datum/z121_ai_fight/proc/clear_chase_step(turf/start, turf/destination, list/visible)
	return destination && chase_tile_visible(destination, visible) && safe_footwork_step(start, destination) && !(locate(/mob/living) in destination)

// 在预计出手位置检查实际可用的普攻。不试切姿态，也不预支回气或体质减耗。
/datum/z121_ai_fight/proc/can_afford_chase(turf/landing, turf/target, steps)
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
	if(paired && !counter_lane_clear(landing, target, list(paired)))
		return FALSE
	var/list/modes = normal_attack_modes()
	var/cheapest = INFINITY
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		// 冲刺时尚未确认抵达后的安全窗口，不能靠只在长破绽中才可用的慢招凑足进攻预算。
		if(protected_swing(candidate) || !usable_attack_intent(candidate, weapon, check_cleave = FALSE) || !counter_lane_clear(landing, target, list(candidate)))
			continue
		for(var/mode in modes)
			cheapest = min(cheapest, next_attack_cost(candidate, weapon, mode = mode))
	if(cheapest == INFINITY || !can_spend_stamina(run_cost + cheapest, reserve))
		return FALSE
	var/energy_cost = hot ? ceil((run_cost + cheapest) * 1.5) : run_cost + cheapest
	return HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA) || HAS_TRAIT(fighter, TRAIT_INFINITE_ENERGY) || fighter.energy > energy_cost

// 后撤按脚步方向追，确认收招则可向静止目标推进。不得根据旧脚步追向转弯前的位置。
/datum/z121_ai_fight/proc/short_chase_destination(datum/intent/intent)
	if(!enemy_has_controls() || !chase_available() || enemy_hand_may_answer())
		return
	var/direction
	if(retreating_enemy())
		direction = observed_step_dir
	else if(opening_time_left(FALSE) || pursuit_time_left())
		direction = fighter.dir
	if(!(direction in GLOB.cardinals) || (chase_direction && chase_direction != direction))
		return
	if(HAS_TRAIT(fighter, TRAIT_NORUN) || fighter.legcuffed || !fighter.check_armor_skill() || recovering_stamina || fighter.energy <= 0)
		return
	var/turf/tile = get_turf(fighter)
	var/turf/target = get_turf(enemy)
	var/distance = get_dist(tile, target)
	if(!intent)
		intent = hand_ready() ? fighter.a_intent : spacing_attack_intent(visible_enemy_reach())
	var/desired = intent.effective_range_type == EFF_RANGE_ABOVE ? intent.reach : weapon_spacing(intent)
	if(distance <= desired || !safe_chase_surface(tile))
		return
	var/steps = min(3 - chase_steps, distance - desired)
	var/turf/first_step
	var/list/visible = turn_view()
	while(distance > desired)
		var/turf/next = get_step(tile, direction)
		if(!next || next == target || get_dist(next, target) != distance - 1)
			return
		if(!clear_chase_step(tile, next, visible))
			return
		if(!first_step)
			first_step = next
		tile = next
		distance--
	if(!attack_lane_clear(tile, target, intent) || !can_afford_chase(tile, target, steps))
		return
	if(!prefer_another_approach(first_step, intent))
		return first_step

/datum/z121_ai_fight/proc/check_short_chase()
	if(!isnull(pre_chase_intent) && (fighter.m_intent != MOVE_INTENT_RUN || !short_chase_destination()))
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
	var/keep_advantage = has_reach_advantage(distance, other_reach, intent)
	if(!return_tile)
		var/dx = abs(target.x - origin.x)
		var/dy = abs(target.y - origin.y)
		var/along_axis = (observed_step_dir & (EAST|WEST)) ? dx > dy : dy > dx
		// 长兵面对主动贴近的短兵也能提前横切。沿直线后撤的目标交给追击。
		if(along_axis && !(keep_advantage && predicted_range < distance))
			return FALSE
	var/list/visible = turn_view()
	if(!chase_tile_visible(predicted, visible) || warned_turfs[predicted] || !safe_chase_surface(predicted) || (locate(/mob/living) in predicted) || !target.Adjacent(predicted, null, enemy) || !target.z121_walk_edge(enemy, predicted))
		return FALSE
	var/obj/structure/stairs/stairs = locate() in target
	if(stairs && stairs.get_transit_destination(get_dir(target, predicted)) != predicted)
		return FALSE
	var/list/intents = list(intent)
	var/covered = counter_lane_clear(origin, target, intents) && counter_lane_clear(origin, predicted, intents) && (!keep_advantage || has_reach_advantage(predicted_range, other_reach, intent))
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
	var/preferred_range = weapon_spacing(intent)
	// 当前格顾不到两格时，允许承担少量潜在风险抢位；明确的预警仍由通行检查拦截。
	var/best_score = footwork_score(origin, null, enemy_sight, preferred_range) - origin_exposure - (covered ? 0 : 24)
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(step == predicted || !clear_chase_step(origin, step, visible))
			continue
		if(!counter_lane_clear(step, target, intents) || !counter_lane_clear(step, predicted, intents))
			continue
		if(keep_advantage && (!has_reach_advantage(get_dist(step, target), other_reach, intent) || !has_reach_advantage(get_dist(step, predicted), other_reach, intent)))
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
	if(!move_one(best))
		return QDELETED(src)
	if(fighter.loc == best)
		recap_intercepts++
		resume_approach()
	path = null
	repath_at = 0
	blocked_since = null
	return TRUE

/datum/z121_ai_fight/proc/try_chase_step(datum/intent/intent)
	if(world.time < movement_ready_at())
		return FALSE
	if(world.time < next_chase_at)
		return try_intercept_step()
	var/turf/step = short_chase_destination(intent)
	if(!step)
		stop_short_chase()
		return try_intercept_step()
	if(isnull(pre_chase_intent))
		if(fighter.m_intent == MOVE_INTENT_RUN)
			return FALSE
		var/previous = fighter.m_intent
		fighter.toggle_rogmove_intent(MOVE_INTENT_RUN, TRUE)
		if(QDELETED(src) || fighter.m_intent != MOVE_INTENT_RUN)
			return FALSE
		pre_chase_intent = previous
		chase_direction = get_dir(fighter, step)
		if(!validate())
			stop_short_chase()
			return TRUE
	if(fighter.m_intent != MOVE_INTENT_RUN || !move_one(step))
		stop_short_chase()
		return is_searching()
	path = null
	repath_at = 0
	blocked_since = null
	if(fighter.loc == step)
		resume_approach()
	if(is_searching())
		return TRUE
	if(++chase_steps >= 3 || fighter.loc != step)
		stop_short_chase()
	else
		check_short_chase()
	return TRUE
