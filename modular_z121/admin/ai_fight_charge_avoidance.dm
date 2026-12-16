// 原生 MobBump 在正向跑步接触时结算。只从连续可见的实际脚步建立短期直线，
// 不使用对方的移动输入、累积助跑格数或下一次移动冷却。
/datum/z121_observed_run
	var/turf/tile
	var/direction
	var/stepped_at
	var/interval
	var/steps = 0
	var/recognized = FALSE
	var/extended = FALSE
	var/guard_tried = FALSE
	var/turf/vacated
	var/obstacle

/datum/z121_ai_fight
	var/list/observed_runs = list()
	var/datum/weakref/run_guard
	var/datum/weakref/guarded_runner
	var/run_threats = 0
	var/run_sides = 0
	var/run_extensions = 0
	var/run_passes = 0
	var/run_guards = 0
	var/run_bumps = 0
	var/list/run_obstacles = list()

/datum/z121_ai_fight/proc/running_on_foot(mob/living/runner)
	return ishuman(runner) && runner.m_intent == MOVE_INTENT_RUN && !runner.stat && (runner.mobility_flags & MOBILITY_STAND) && !runner.buckled && !runner.force_moving && !runner.pulledby && !runner.moving_from_pull && !runner.inertia_moving && !runner.throwing && !runner.zfalling && !runner.has_status_effect(/datum/status_effect/ice_slide)

// 主目标使用已有的移动回执。旁人只在场内视野扫描时取样，不会因跑近就成为攻击目标。
/datum/z121_ai_fight/proc/sample_other_runner(mob/living/source)
	if(!running_on_foot(source))
		return
	var/datum/weakref/key = WEAKREF(source)
	var/datum/z121_observed_run/run = observed_runs[key]
	if(!run || world.time > run.stepped_at + 0.6 SECONDS || run.tile.z != source.z || get_dist(run.tile, source) > 1)
		run = new
		observed_runs[key] = run
		run.tile = source.loc
		run.stepped_at = world.time
	else if(run.tile != source.loc)
		observe_charge_step(source, run.tile, get_dir(run.tile, source))

/datum/z121_ai_fight/proc/observe_charge_step(mob/living/source, turf/previous, direction)
	if(!running_on_foot(source) || !(direction in GLOB.cardinals) || get_dist(fighter, source) > 5)
		if(length(observed_runs))
			observed_runs -= WEAKREF(source)
		return FALSE
	var/datum/weakref/key = WEAKREF(source)
	var/datum/z121_observed_run/run = observed_runs[key]
	if(!run || run.direction != direction || run.tile != previous || world.time > run.stepped_at + 0.6 SECONDS)
		run = new
		run.direction = direction
		observed_runs[key] = run
	else
		run.interval = max(world.tick_lag, world.time - run.stepped_at)
	run.tile = source.loc
	run.stepped_at = world.time
	run.steps++
	var/passed = run.vacated == source.loc && fighter.loc != run.vacated
	if(passed)
		run_passes++
		run.vacated = null
		dummy_record?.event("冲刺越位", "观察到对方跑过原站位")
	// 跑过原位时往往已不再正对我方。仍唤醒一次普通决策，不能把越位当作已确认的破绽。
	return source == enemy && !busy && (passed || (get_dir(source, fighter) == direction && get_dist(source, fighter) <= 4))

// 直线只投影到近期脚步能到达的位置。检查经过的每条边，墙、长凳靠背和人墙都可能挡住冲刺。
/datum/z121_ai_fight/proc/run_reaches(datum/z121_observed_run/run, mob/living/runner, turf/target)
	if(!run?.direction || !target || QDELETED(runner) || target.z != run.tile.z || get_dir(run.tile, target) != run.direction)
		return FALSE
	var/distance = get_dist(run.tile, target)
	if(distance > 4 || runner.loc != run.tile || runner.dir != run.direction || !running_on_foot(runner))
		return FALSE
	if(world.time > run.stepped_at + clamp(2 * run.interval, 0.3 SECONDS, 0.6 SECONDS))
		return FALSE
	var/turf/from = run.tile
	for(var/i in 1 to distance)
		var/turf/next = get_step(from, run.direction)
		if(!next || !from.z121_walk_edge(runner, next, vacating = fighter))
			return FALSE
		from = next
	return from == target

// 侧移后不立即截回同一条冲刺线；原本就在冲刺线内时仍可沿通道向远处脱困。
/datum/z121_ai_fight/proc/enters_charge_lane(turf/origin, turf/destination, list/visible)
	if(!length(observed_runs))
		return FALSE
	for(var/datum/weakref/key as anything in observed_runs)
		var/datum/z121_observed_run/run = observed_runs[key]
		if(!run.direction || get_dir(run.tile, destination) != run.direction)
			continue
		var/mob/living/runner = key.resolve()
		if(!visible)
			visible = turn_view()
		if(!runner || !group_can_see(runner, visible) || !run_reaches(run, runner, destination))
			continue
		if(get_dir(run.tile, origin) != run.direction || get_dist(run.tile, destination) <= get_dist(run.tile, origin))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/run_exit(turf/origin, direction)
	var/searching = is_searching()
	var/list/impacts = searching ? null : possible_weapon_impacts()
	var/datum/intent/ours = fighter.a_intent
	var/turf/best
	var/best_score = -INFINITY
	for(var/angle in list(90, -90))
		var/turf/step = get_step(origin, turn(direction, angle))
		if(searching)
			// 失联时只评估眼前的通路，不借用主目标的当前坐标、意图或攻击线。
			if(!clear_chase_step(origin, step, turn_view()))
				continue
		else if(!tactical_step(origin, step))
			continue
		if(recovering_stamina && !rest_walk_edge(origin, step))
			continue
		var/score = arena_step_bias(origin, step) - (searching ? 0 : step_exposure(origin, step, impacts))
		if(!searching && !recovering_stamina && ours && attack_lane_clear(step, enemy.loc, ours))
			score += 6
		if(score > best_score)
			best = step
			best_score = score
	return best

/datum/z121_ai_fight/proc/avoid_running_charge(reserve)
	if(!length(observed_runs) || evading || moving || releasing || fighter.doing || fighter.pulledby || fighter.pulling || fighter.is_swinging() || world.time < max(special_recovery_until, dummy_level?.open_until))
		return FALSE
	var/turf/origin = fighter.loc
	if(!is_searching() && committed_threat())
		var/datum/intent/incoming = observed_intent?.resolve()
		if(!incoming || attack_lane_clear(enemy.loc, origin, incoming, enemy, fighter))
			return FALSE
	var/datum/z121_observed_run/first
	var/mob/living/runner
	var/arrival = INFINITY
	var/list/visible = turn_view()
	for(var/datum/weakref/key as anything in observed_runs)
		var/datum/z121_observed_run/run = observed_runs[key]
		var/mob/living/other = key.resolve()
		if(!other || world.time > run.stepped_at + 0.6 SECONDS || !group_can_see(other, visible) || !running_on_foot(other) || other.loc != run.tile)
			observed_runs -= key
			continue
		if(!run_reaches(run, other, origin))
			continue
		var/distance = get_dist(origin, other)
		var/eta = run.stepped_at + distance * (run.interval || 0.15 SECONDS)
		// 不能让普通直退或追击占掉最后一次能侧移的机会。
		if(!run.extended && distance > 2 && eta > world.time + max(0.4 SECONDS, dummy_level?.decision_interval, evasion_step_interval(origin, run.direction)) + world.tick_lag)
			continue
		if(!run.recognized)
			run.recognized = TRUE
			run_threats++
			dummy_record?.event("冲刺逼近", "可见直线 [run.steps] 步，距 [distance] 格")
		if(eta < arrival)
			arrival = eta
			first = run
			runner = other
	if(!first)
		return FALSE
	var/can_walk = can_walk_for_combat() && !fighter.confused && (fighter.mobility_flags & MOBILITY_STAND)
	var/turf/escape = can_walk ? run_exit(origin, first.direction) : null
	var/ready = movement_ready_at()
	// 狭道只借一步到有侧出口的格子。按新碰撞点核对时间，下一拍仍需看到对方继续直冲。
	var/extend = FALSE
	if(can_walk && !escape && !first.extended && first.interval && get_dist(origin, runner) <= 3 && !dummy_level?.basic && !is_searching() && fighter.m_intent != MOVE_INTENT_RUN && !has_secondary_threat())
		var/turf/rear = get_step(origin, first.direction)
		var/delay = max(dummy_level?.decision_interval, evasion_step_interval(origin, first.direction))
		if(max(world.time, ready) + delay + world.tick_lag <= arrival + first.interval && tactical_step(origin, rear) && (!recovering_stamina || rest_walk_edge(origin, rear)) && run_exit(rear, first.direction))
			escape = rear
			extend = TRUE
	if(escape && ready <= world.time)
		cancel_press()
		if(QDELETED(src) || !switch_to_walk() || fighter.loc != origin || !(is_searching() ? session_valid() : validate()))
			return TRUE
		if(!group_can_see(runner, turn_view()) || !run_reaches(first, runner, origin) || enters_charge_lane(origin, escape))
			return TRUE
		if(move_one(escape, purpose = extend ? "冲刺让路" : "避让冲刺", urgent = TRUE) || QDELETED(src))
			if(!QDELETED(src) && fighter.loc == escape)
				if(extend)
					first.extended = TRUE
					run_extensions++
					move_requested = TRUE
				else
					first.vacated = origin
					run_sides++
				forget_rhythm_step()
				reset_angle_plan()
				path = null
				search_path = null
				repath_at = 0
				schedule_extra_turn(urgent = TRUE)
			return TRUE
		if(step_consumed_turn(origin))
			return TRUE
	else if(escape)
		move_requested = TRUE
		if(max(ready, dummy_level?.next_decision_at) + world.tick_lag <= arrival)
			return TRUE
	if(!first.obstacle)
		first.obstacle = !can_walk ? "移动受限" : (escape ? "移动冷却" : "无安全侧路")
		run_obstacles[first.obstacle]++
		dummy_record?.event("冲刺避让受阻", first.obstacle)
	// 举架拦截仅针对已有助跑证据的正面冲撞。未形成真实碰撞时不推定对方倒地或露出破绽。
	var/imminent = get_dist(origin, runner) == 1 || arrival <= max(world.time + world.tick_lag, dummy_level?.next_decision_at)
	if(imminent && !is_searching() && !dummy_level?.basic && !recovering_stamina && first.steps >= 3 && !first.guard_tried && defense_available())
		first.guard_tried = TRUE
		fighter.face_atom(runner)
		if(try_raise_guard(max(reserve, defense_reserve(0)), running_charge = TRUE))
			run_guard = reactive_guard_ref
			guarded_runner = WEAKREF(runner)
			run_guards++
			dummy_record?.event("应对冲刺", "无及时侧路，原生举架")
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/holds_charge_guard(datum/status_effect/buff/clash/guard)
	if(guard != run_guard?.resolve())
		return FALSE
	var/mob/living/runner = guarded_runner?.resolve()
	return runner && group_can_see(runner, turn_view()) && run_reaches(observed_runs[guarded_runner], runner, fighter.loc)

// Bumped 在 MobBump 对抗和伤害结算之前，记录真实接触，不把接触当作受伤或击倒。
/datum/z121_ai_fight/proc/record_running_bump(mob/living/victim, atom/movable/source)
	SIGNAL_HANDLER
	if(!ishuman(source))
		return
	var/mob/living/runner = source
	if(victim == fighter && running_on_foot(runner) && !runner.moving_diagonally && runner.dir == get_dir(runner, fighter))
		run_bumps++
		dummy_record?.event("跑步碰撞", "正面接触，结算结果另计")

/datum/z121_ai_fight/proc/charge_avoidance_metrics()
	return list("冲刺威胁" = run_threats, "侧路补步" = run_extensions, "实际侧移" = run_sides, "对方跑过原位" = run_passes, "无路举架" = run_guards, "跑步接触" = run_bumps, "避让受阻" = run_obstacles.Copy())

/datum/z121_ai_fight/proc/charge_avoidance_recap()
	if(run_threats || run_bumps)
		return "冲刺规避　识别 [run_threats] 次，侧路补步 [run_extensions] 次，侧移 [run_sides] 次，确认对方跑过原位 [run_passes] 次，举架 [run_guards] 次，跑步接触 [run_bumps] 次。受阻　[format_recap_counts(run_obstacles)]。"
