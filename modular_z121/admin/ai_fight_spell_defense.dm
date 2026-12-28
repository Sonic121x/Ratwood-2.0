// 区域法术可能直接进入 guard_deflect_spell。普通飞弹收到 BULLET_ACT
// 时可能反而破架，绝不把 parry_buffer 的保护当成主动架反资格。
/datum/z121_ai_fight
	var/datum/status_effect/buff/clash/spell_guard
	var/datum/z121_spell_sighting/guarded_spell
	var/datum/z121_spell_sighting/cover_event
	var/turf/cover_tile
	var/spell_egress_pending = FALSE
	var/spell_resume_at
	var/spell_resume_delay = 0
	var/spell_resume_peak = 0
	var/datum/weakref/deflected_opening
	var/datum/z121_intent_recap/deflect_followups = new
	var/datum/z121_intent_recap/after_spell_dodge = new

/datum/z121_ai_fight/proc/reset_spell_tactics()
	clear_cast_sightings()
	if(spell_guard)
		release_reactive_guard()
	cover_event = null
	cover_tile = null
	spell_egress_pending = FALSE
	spell_resume_at = null
	deflected_opening = null
	if(kick_channel?.staff && !QDELETED(fighter))
		UnregisterSignal(fighter, COMSIG_MOB_KICKED)
	interrupt_attempt = null
	kick_channel = null

/datum/z121_ai_fight/proc/try_spell_guard()
	if(!length(spell_threats) || dummy_level?.basic || spell_guard || reactive_guard_ref?.resolve() || burning_tiles[fighter.loc] || stasis_tiles[fighter.loc])
		return FALSE
	if(dummy_level && (world.time < dummy_level.next_decision_at || world.time < dummy_level.open_until))
		return FALSE
	if(!defense_available() || fighter.doing || fighter.resting || fighter.is_swinging() || fighter.has_status_effect(/datum/status_effect/buff/parry_buffer) || fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	var/datum/z121_spell_sighting/first
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		// 群星坍缩逐个调用 guard_deflect_spell，施法者本人也在命中名单中。
		if(event.field() || !event.wave.z121_guardable || (event.wave.z121_cover_rule != "collapse" && event.wave.caster?.resolve() == fighter))
			if(event.kind == "飞行")
				return FALSE
			continue
		if(!first || event.impact_here < first.impact_here)
			first = event
	if(!first || first.attempted_guard || first.impact_here < world.time || first.impact_here > world.time + max(0.3 SECONDS, dummy_level?.decision_interval || 0))
		return FALSE
	// 高危来招仍要通过 try_raise_guard 的失败成本及完整防御储备检查。
	if(recovering_stamina && first.wave.z121_cover_rule != "soul" && first.wave.z121_cover_rule != "collapse")
		return FALSE
	if(first.wave.z121_cover_rule == "soul" && (!self_soul_lock() || staff_soul_cover(first.z121_flight_from, fighter.loc, turn_view())))
		return FALSE
	if(!try_raise_guard(defense_reserve(0), spell = first))
		if(first.attempted_guard)
			first.defense_result = "原生举架未成立"
			spell_tally["举架未成立"]++
		return FALSE
	spell_guard = reactive_guard_ref?.resolve()
	if(!spell_guard)
		return FALSE
	if(dummy_level)
		dummy_level.next_decision_at = world.time + dummy_level.decision_interval
	guarded_spell = first
	RegisterSignal(spell_guard, COMSIG_QDELETING, PROC_REF(spell_guard_ended))
	spell_tally["主动举架"]++
	first.action = "无及时退路，举架"
	dummy_record?.event("法术举架", first.wave.label)
	return TRUE

/datum/z121_ai_fight/proc/forget_spell_guard()
	if(spell_guard)
		if(!guarded_spell.defense_result)
			guarded_spell.defense_result = "撤架，偏转未确认"
			spell_tally["偏转未确认"]++
		UnregisterSignal(spell_guard, COMSIG_QDELETING)
		spell_guard = null
		guarded_spell = null

/datum/z121_ai_fight/proc/spell_guard_ended(datum/status_effect/buff/clash/guard)
	SIGNAL_HANDLER
	if(guard != spell_guard)
		return
	if(guard.deflected_spell)
		spell_tally["主动偏转"]++
		// 同拍可能有别的法术先命中。原生只回报架势成功，不提供波次实例。
		guarded_spell.defense_result = "举架期间确有偏转，具体波次未确认"
	else if(!guarded_spell.defense_result)
		spell_tally["偏转未确认"]++
		guarded_spell.defense_result = "偏转未确认"
	dummy_record?.event("法术防守结果", guarded_spell.defense_result)
	forget_spell_guard()
	reactive_guard_ref = null
	reactive_guard_swing_at = null

/datum/status_effect/buff/clash/guard_disrupted()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(session?.melee_guard == src)
		session.melee_guard_broken = TRUE
	if(session?.spell_guard == src && !session.guarded_spell.defense_result)
		session.guarded_spell.defense_result = "举架被打断"
		session.spell_tally["被破架"]++
	return ..()

/mob/living/carbon/human/guard_deflect_spell(spell_name = "法术", no_message = FALSE, mob/living/attacker, punish_caster = TRUE)
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(!session)
		return ..()
	var/datum/status_effect/buff/clash/active = has_status_effect(/datum/status_effect/buff/clash)
	var/counter = active && punish_caster && ishuman(attacker) && attacker == session.enemy && session.can_observe_enemy()
	var/datum/status_effect/before = counter ? attacker.has_status_effect(/datum/status_effect/debuff/exposed) : null
	. = ..()
	if(!. || QDELETED(session) || z121_combat_ai != session)
		return
	if(!punish_caster && spell_name == "索魂魔咒")
		session.spell_event(spell_name, "确认偏转索魂", active ? "举架" : "偏转保护")
	else if(!punish_caster && spell_name == "群星坍缩")
		session.spell_event(spell_name, "确认偏转坍缩", active ? "举架" : "偏转保护")
	if(!active)
		session.spell_tally["偏转保护生效"]++
	else
		session.dummy_record?.event("法术偏转", "原生举架成功")
	if(counter && !QDELETED(attacker) && attacker == session.enemy && session.can_observe_enemy() && session.pursuit_marker(/datum/status_effect/debuff/exposed) && attacker.has_status_effect(/datum/status_effect/debuff/exposed) != before)
		session.spell_tally["偏转后确认破绽"]++
		session.record_guard_opening(attacker)
		session.deflected_opening = session.guard_opening_effect
		session.request_counter_turn()

// 预警扫描只把可见的覆盖写入事件。选路时沿用同一批视野，不向未见的施法者查询位置。
/datum/z121_ai_fight/proc/cover_stops_spell(datum/z121_spell_sighting/event, turf/tile, list/visible)
	var/datum/z121_fight_wave/wave = event.wave
	if(!tile || !isnull(event.tiles[tile]) || !spell_tile_visible(tile, visible))
		return FALSE
	if(uses_pawn_vision() && !event.pawn_observed)
		return FALSE
	if(wave.z121_cover_rule == "soul")
		return staff_soul_cover(event.z121_flight_from, tile, visible, event.seen_soul_launch)
	if(wave.z121_cover_rule == "freeze")
		return time_freeze_cover(event.z121_flight_from, tile, visible)
	if(istype(wave, /datum/z121_fight_wave/spell_flight))
		return spell_flight_cover(wave, tile, visible)
	var/turf/from = wave.z121_origin
	if(!from || !spell_tile_visible(from, visible) || from.z != tile.z)
		return FALSE
	if(wave.z121_cover_rule == "beam")
		// 原生光束只遇实体地格停止。架子和门不会替角色吸收这道光束。
		var/mob/living/caster = wave.caster?.resolve()
		if(!group_can_see(caster, visible))
			return FALSE
		from = caster.loc
		var/dx = tile.x - from.x
		var/dy = tile.y - from.y
		var/direction = abs(dx) >= abs(dy) ? (dx > 0 ? EAST : WEST) : (dy > 0 ? NORTH : SOUTH)
		for(var/index in 1 to get_dist(from, tile))
			from = get_step(from, direction)
			if(!from || !spell_tile_visible(from, visible))
				return FALSE
			if(from.density)
				return TRUE
	else if(wave.z121_cover_rule == "volley" || wave.z121_cover_rule == "orbit")
		for(var/turf/part in get_line(from, tile))
			if(!spell_tile_visible(part, visible))
				return FALSE
			if(part.density)
				return TRUE
	return FALSE

// 已经挡住的锁定不会出现在脚下预警中。普通走位也要避免在结算前自己离开掩体。
// 真正身处预警时由 timed_escape_step 比较全部锁定和途中的实火，不用这一条硬拦截。
/datum/z121_ai_fight/proc/leaves_spell_cover(turf/tile, list/visible)
	if(!length(visible_spell_locks) || !uses_full_rest_tactics() || fighter.loc != last_spell_scan_tile || last_spell_scan_at != world.time)
		return FALSE
	for(var/datum/z121_spell_sighting/event as anything in visible_spell_locks)
		if(visible_spell_locks[event] < world.time || (event in spell_threats))
			continue
		if(!cover_stops_spell(event, tile, visible))
			return TRUE
	return FALSE

// 完整决策将掩体、火焰和所有分波预警放进同一次搜索；限制档仍按原有层数找掩体。
/datum/z121_ai_fight/proc/spell_cover_step()
	if(uses_full_rest_tactics())
		return timed_escape_step(TRUE)
	if(!length(spell_threats) || fighter.pulledby || fighter.confused || other_trap_on(fighter.loc))
		return
	var/datum/z121_spell_sighting/urgent
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		if(!event.wave.z121_cover_rule && !istype(event.wave, /datum/z121_fight_wave/spell_flight))
			continue
		if(!urgent || event.impact_here < urgent.impact_here)
			urgent = event
	var/start = max(world.time, movement_ready_at())
	var/turf/origin = fighter.loc
	if(!urgent || warned_turfs[origin] <= start || !isnull(fire_warnings[origin]))
		return
	var/deadline = min(warned_turfs[origin], urgent.impact_here)
	var/list/visible = turn_view()
	var/list/first_step = list()
	var/list/ready = list()
	var/list/layer = list(origin)
	ready[origin] = start
	for(var/depth in 1 to 3)
		var/list/following = list()
		var/best_score = -INFINITY
		var/turf/best
		for(var/turf/from as anything in layer)
			var/arrival = ready[from]
			if(arrival >= deadline)
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/next = get_step(from, direction)
				if(!next || next == origin || !spell_tile_visible(next, visible) || !evasion_passage(from, next) || !safe_chase_surface(next) || group_exposure(next) >= 45)
					continue
				var/next_ready = arrival + evasion_step_interval(from, direction)
				if(!isnull(ready[next]) && ready[next] <= next_ready)
					continue
				if(warned_turfs[next] && warned_turfs[next] <= next_ready + world.tick_lag)
					continue
				ready[next] = next_ready
				first_step[next] = first_step[from] || next
				if(next_ready < deadline)
					following |= next
				if(warned_turfs[next] || !cover_stops_spell(urgent, next, visible))
					continue
				var/score = spell_exit_bonus(first_step[next]) - group_exposure(next) - phalanx_front[next]
				if(!is_searching() && last_seen_tile)
					score -= abs(get_dist(next, last_seen_tile) - weapon_spacing())
				if(score > best_score)
					best_score = score
					best = next
		if(best)
			select_spell_cover(urgent, best, depth)
			return first_step[best]
		layer = following
		if(!length(layer))
			break

/datum/z121_ai_fight/proc/select_spell_cover(datum/z121_spell_sighting/event, turf/tile, depth)
	if(!event.cover_found)
		event.cover_found = TRUE
		if(event.ranged_kind)
			ranged_count("来弹找到掩体")
		if(!event.weapon_flight)
			spell_tally["找到掩体"]++
		dummy_record?.event(event.weapon_flight ? "远程掩体" : "法术掩体", "[event.wave.label]·预计 [depth] 步")
	cover_event = event
	cover_tile = tile

/datum/z121_ai_fight/proc/finish_cover_step(turf/landing, turf/planned)
	if(cover_event && !cover_event.cover_reached && planned == cover_tile)
		// 掩体可能正好遮断视野。只确认到达本步刚查验过的位置，不再查询墙后弹体。
		if(landing == cover_tile && !warned_turfs[landing])
			cover_event.cover_reached = TRUE
			if(!cover_event.weapon_flight)
				spell_tally["抵达掩体"]++
			cover_event.action = "抵达预计掩体"
			if(cover_event.ranged_trace)
				ranged_count("来弹抵达掩体")
				cover_event.ranged_trace.action = cover_event.action
		else
			if(!cover_event.weapon_flight)
				spell_tally["掩体失效"]++
			if(cover_event.ranged_kind)
				ranged_count("来弹掩体失效")
	cover_event = null
	cover_tile = null

/datum/z121_ai_fight/proc/mark_spell_resume(list/stats, at, datum/z121_counter_window/reply)
	// 战技可能在结算时才计数，延迟从实际起手算，不能把施放用时算进恢复。
	if(!isnull(spell_resume_at) && at >= spell_resume_at)
		var/delay = at - spell_resume_at
		spell_resume_delay += delay
		spell_resume_peak = max(spell_resume_peak, delay)
		stats += after_spell_dodge
		spell_tally["规避后再出手"]++
		if(reply)
			spell_tally["规避后反击"]++
		spell_resume_at = null
