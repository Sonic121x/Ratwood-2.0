// 每次施法的凭据由可见标记传递。固定预警可以记住，移动区域与飞弹每次重画。
/obj/effect/temp_visual
	var/z121_spell_kind

/datum/z121_fight_wave
	var/z121_hold_until
	var/list/z121_spell_hits
	var/z121_settled_hits = 0
	var/z121_blocked_by_antimagic = FALSE
	/// 仅在原生结算实际调用 spell_guard_check 的阶段允许主动举架。
	var/z121_guardable = FALSE
	var/z121_redraw = 0
	var/z121_cover_rule
	var/turf/z121_origin

/datum/z121_spell_sighting
	var/datum/z121_fight_wave/wave
	/// 来弹位置属于本观察者，其他会话重新绘制同一波不能改变这里的来向。
	var/turf/z121_flight_from
	var/kind
	var/seen_at
	var/last_seen
	var/first_impact
	var/list/tiles = list()
	var/was_threat
	var/in_area = FALSE
	var/return_counted = FALSE
	var/moved = FALSE
	var/exited = FALSE
	var/hit_at
	var/hit_count = 0
	var/contact_wave
	var/late = FALSE
	var/overlap = FALSE
	var/blocked_exit = FALSE
	var/list/difficulties
	var/action
	var/last_wave = 0
	var/redraw_seen = 0
	var/splash_threat = FALSE
	var/pierce_threat = FALSE
	var/counted_splash = FALSE
	var/counted_pierce = FALSE
	var/attempted_guard = FALSE
	var/defense_result
	var/impact_here
	var/cover_found = FALSE
	var/cover_reached = FALSE
	var/cover_lost = FALSE

/datum/z121_spell_sighting/proc/field()
	return kind == "持续" || kind == "剑舞"

/datum/z121_ai_fight
	/// 一次扫描内所有非火持续伤害区，只有完整撤离路线能把它们当过渡格。
	var/list/spell_fields = list()
	var/list/spell_sightings = list()
	var/list/spell_threats = list()
	var/last_spell_scan_at
	var/turf/last_spell_scan_tile
	var/spell_rear_at
	var/list/stasis_tiles = list()
	var/turf/blade_corner

/datum/z121_ai_fight/proc/spell_visible(atom/effect, list/visible)
	if(QDELETED(effect) || !isturf(effect.loc) || effect.z != fighter.z || !effect.alpha || effect.invisibility > fighter.see_invisible)
		return FALSE
	if(!(effect in visible) || !in_fight_cone(effect))
		return FALSE
	var/turf/tile = effect.loc
	return effect.plane == ABOVE_LIGHTING_PLANE || !fighter.lighting_alpha || get_dist(fighter, tile) <= fighter.see_in_dark || tile.get_lumcount() > 0

/datum/z121_ai_fight/proc/clear_spell_hazards()
	visible_spell_locks.Cut()
	last_spell_scan_tile = null
	spell_rear_at = null
	pawn_markers = null
	clear_spell_fields()
	clear_spell_effects()
	clear_spell_projectiles()
	clear_spell_zones()
	clear_spell_artifacts()
	reset_spell_tactics()
	stasis_tiles.Cut()
	spell_sightings.Cut()
	spell_threats.Cut()
	spell_fields.Cut()
	blade_corner = null
	close_spell_exposure()

/datum/z121_ai_fight/proc/begin_spell_scan(list/visible, rear_check = FALSE)
	// 原地同拍回看只补充观察。不能因转身清掉正面刚目击的另一道锁定或时间静止区。
	var/same_scan = world.time == last_spell_scan_at && fighter.loc == last_spell_scan_tile
	var/keep_front = same_scan && (rear_check || spell_rear_at == world.time) && uses_full_rest_tactics()
	spell_rear_at = (rear_check || keep_front) ? world.time : null
	last_spell_scan_at = world.time
	last_spell_scan_tile = fighter.loc
	if(!keep_front)
		visible_spell_locks.Cut()
		stasis_tiles.Cut()
		spell_fields.Cut()
	spell_threats.Cut()
	var/pawn_vision = uses_pawn_vision()
	for(var/datum/z121_fight_wave/wave as anything in spell_sightings)
		var/datum/z121_spell_sighting/event = spell_sightings[wave]
		if(keep_front && visible_spell_locks[event] && !wave.cancelled && isnull(wave.settled_at) && !HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
			continue
		if(keep_front)
			visible_spell_locks -= event
		// 时间停滞结算时才重新检查施法距离，原地标和已离开的格子都不能继续封路。
		if(wave.z121_cover_rule == "freeze")
			event.tiles.Cut()
			event.pawn_observed = FALSE
			if(visible && world.time <= wave.expected_at && !wave.cancelled && isnull(wave.settled_at))
				var/mob/living/source = wave.caster?.resolve()
				if(group_can_see(source, visible) && !HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
					event.z121_flight_from = source.loc
					note_spell_hazard(wave, fighter.loc, wave.expected_at, "延迟")
					visible_spell_locks[event] = wave.expected_at
					if(time_freeze_cover(source.loc, fighter.loc, visible))
						event.tiles.Cut()
			continue
		if(pawn_vision)
			prepare_pawn_spell(event, visible)
			continue
		if(wave.z121_redraw || event.kind == "飞行" || event.kind == "剑舞" || (event.kind == "持续" && !wave.z121_hold_until))
			event.tiles.Cut()

/datum/z121_ai_fight/proc/note_spell_hazard(datum/z121_fight_wave/wave, turf/tile, deadline, kind, turf/center)
	if(!wave || !tile || fighter.z != tile.z || wave.cancelled || !isnull(wave.settled_at) || (wave.z121_blocked_by_antimagic && HAS_TRAIT(fighter, TRAIT_ANTIMAGIC)))
		return
	var/datum/z121_spell_sighting/event = spell_sightings[wave]
	if(!event)
		event = new
		event.wave = wave
		event.seen_at = world.time
		event.kind = kind
		spell_sightings[wave] = event
		log_spell_sighting(event)
		event.redraw_seen = wave.z121_redraw
	else if(kind != "飞行" && wave.z121_redraw != event.redraw_seen)
		if(uses_pawn_vision())
			// 只有亲眼看见同一波改画，才废弃先前的图案。
			event.tiles.Cut()
			event.pawn_expiry = null
			event.pawn_centers = null
		event.redraw_seen = wave.z121_redraw
		spell_tally["目击重绘"]++
		if(event.in_area)
			spell_tally["重绘后重判"]++
	event.last_seen = world.time
	if(isnull(deadline))
		deadline = -1
	else if(wave.z121_redraw && deadline >= 0)
		deadline = max(world.time, deadline)
	if(isnull(event.first_impact) && deadline >= 0)
		event.first_impact = deadline
	// 同一弹的直射和撞点溅射可能落在同一格。
	if(kind == "飞行" && !isnull(event.tiles[tile]))
		deadline = min(deadline, event.tiles[tile])
	if(uses_pawn_vision())
		event.remember_pawn_spell(tile, deadline, center)
	event.tiles[tile] = deadline

// 时间来自本次施法的预警参数，伤害动画的显示时长不能替代结算时刻。
/datum/z121_ai_fight/proc/finish_spell_scan()
	var/turf/origin = fighter.loc
	var/in_field = FALSE
	var/threat_count = 0
	var/other_warning = !!warned_turfs[origin]
	var/pawn_vision = uses_pawn_vision()
	for(var/datum/z121_fight_wave/wave as anything in spell_sightings)
		var/datum/z121_spell_sighting/event = spell_sightings[wave]
		var/field = event.field()
		var/ended = !pawn_vision && (wave.cancelled || !isnull(wave.settled_at))
		if(wave.z121_blocked_by_antimagic && HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
			event.tiles.Cut()
		// 连击日程在初次绘制时固定。盲区内不以实际命中、被打断或改画回调更新走位。
		var/completed = 0
		if(!wave.cancelled && length(wave.z121_spell_hits))
			// 原生回执仅供复盘计数。
			spell_wave_count += wave.z121_settled_hits - event.last_wave
			event.last_wave = wave.z121_settled_hits
		if(pawn_vision || istype(wave, /datum/z121_fight_wave/chrono))
			for(var/deadline in wave.z121_spell_hits)
				if(deadline >= world.time)
					break
				completed++
		else
			completed = wave.z121_settled_hits
		if(!ended)
			for(var/turf/tile as anything in event.tiles)
				var/impact = event.tiles[tile]
				var/until = wave.z121_hold_until || impact
				if(!pawn_vision && ((until >= 0 && until < world.time) || (until < 0 && event.last_seen != world.time)))
					event.tiles -= tile
					continue
				if(field)
					if(wave.z121_cover_rule == "stasis")
						stasis_tiles[tile] = TRUE
					// 不把持续区写入 other_unknown_warnings，避免在大片迷雾中找不到第一步。
					spell_fields[tile] = TRUE
					warned_turfs[tile] = -1
				else if(length(wave.z121_spell_hits))
					for(var/index in completed + 1 to length(wave.z121_spell_hits))
						record_warning(tile, max(world.time, wave.z121_spell_hits[index]))
				else
					record_warning(tile, impact)
		if(ended || !length(event.tiles))
			// 已脱离视野的移动法术只留短暂回执凭据，不继续跟踪。
			event.tiles.Cut()
			event.in_area = FALSE
			if(ended || world.time >= event.last_seen + 1 SECONDS)
				spell_sightings -= wave
			continue
		var/here = !isnull(event.tiles[origin]) && (field || !length(wave.z121_spell_hits) || wave.z121_spell_hits[length(wave.z121_spell_hits)] >= world.time)
		if(!here)
			event.in_area = FALSE
			continue
		if(field)
			in_field = TRUE
		var/next_hit = event.tiles[origin]
		if(completed < length(wave.z121_spell_hits))
			next_hit = wave.z121_spell_hits[completed + 1]
		event.impact_here = next_hit
		if(event.cover_reached && !event.in_area)
			event.cover_reached = FALSE
			event.cover_lost = TRUE
			if(event.ranged_kind)
				ranged_count("来弹掩体失效")
			if(!event.weapon_flight)
				spell_tally["掩体失效"]++
		if(event.splash_threat && !event.counted_splash)
			if(event.ranged_kind)
				ranged_count("溅射威胁·[event.ranged_kind]")
			if(!event.weapon_flight)
				spell_tally["溅射威胁"]++
			event.counted_splash = TRUE
		if(event.pierce_threat && !event.counted_pierce)
			if(event.ranged_kind)
				ranged_count("贯穿威胁·[event.ranged_kind]")
			if(!event.weapon_flight)
				spell_tally["贯穿威胁"]++
			event.counted_pierce = TRUE
		notice_spell_threat(event, next_hit)
		spell_threats += event
		threat_count++
	if(in_field && isnull(spell_exposure_at))
		spell_exposure_at = world.time
		spell_entries++
	else if(!in_field)
		close_spell_exposure()
	if(!threat_count && spell_egress_pending)
		spell_egress_pending = FALSE
		spell_resume_at = world.time
	if(threat_count)
		spell_resume_at = null
		if(burning_tiles[origin] || other_warning)
			threat_count++
		if(threat_count > 1)
			var/new_overlap = FALSE
			var/has_weapon = FALSE
			for(var/datum/z121_spell_sighting/event as anything in spell_threats)
				if(event.weapon_flight)
					has_weapon = TRUE
				if(!event.overlap)
					new_overlap = TRUE
				event.overlap = TRUE
			if(new_overlap)
				if(has_weapon)
					ranged_count("来弹威胁重叠")
					ranged_event("威胁重叠", "同时 [threat_count] 项危险")
				else
					spell_overlaps++
					dummy_record?.event("法术威胁重叠")
		if(movement_ready_at() > world.time)
			spell_obstacle("移动冷却")
	if(blade_corner && (blade_corner != origin || !only_blade_threat()))
		blade_corner = null

/datum/z121_ai_fight/proc/only_blade_threat()
	if(length(spell_threats) != 1 || burning_tiles[fighter.loc] || warning_impacts[fighter.loc] || fire_warnings[fighter.loc] || other_unknown_warnings[fighter.loc] || other_trap_on(fighter.loc))
		return FALSE
	var/datum/z121_spell_sighting/event = spell_threats[1]
	return event.kind == "剑舞" || event.wave.z121_cover_rule == "immolation"

// 只有本轮找不到出口的剑舞死角可以原地还击。危险格和撤离计时器保持有效。
/datum/z121_ai_fight/proc/cornered_by_blades()
	return blade_corner && blade_corner == fighter.loc && !is_searching() && !fighter.pulledby && !fighter.resting && !fighter.doing && only_blade_threat()

/datum/z121_ai_fight/proc/unsafe_for_reply(blade_reply)
	return warned_turfs[fighter.loc] && !(blade_reply && cornered_by_blades())

// 飞弹到达前优先横移，纵向移动有可能仍在下一段轨迹上。
/datum/z121_ai_fight/proc/spell_exit_bonus(turf/tile)
	var/score = 0
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		if(event.kind != "飞行")
			continue
		if(!isnull(event.tiles[tile]))
			score -= 24
			continue
		var/direction = get_dir(fighter, tile)
		if(event.z121_flight_from)
			var/approach = get_dir(event.z121_flight_from, fighter)
			if(direction == turn(approach, 90) || direction == turn(approach, -90))
				score += 8
		if(event.tiles[get_step(fighter, turn(direction, 90))] || event.tiles[get_step(fighter, turn(direction, -90))])
			score += 6
	return score
