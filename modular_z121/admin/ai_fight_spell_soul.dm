// 只有受术者收到锁定消息。其他人看见同色脚印不据此判断目标。
/obj/effect/spell_rune_under/var/tmp/z121_soul_notice = FALSE
/obj/effect/z121_staff_soul/var/tmp/datum/z121_fight_wave/z121_soul_wave
/datum/z121_ai_fight/var/list/observed_staff_souls
// 只在本轮视野内维护锁定。已被遮挡的光球仍需参与其他威胁的出口复核。
/datum/z121_ai_fight/var/list/visible_spell_locks = list()
/datum/z121_spell_sighting/var/turf/seen_soul_launch
/obj/effect/z121_staff_soul/var/tmp/z121_left_launch = FALSE

/obj/effect/z121_staff_soul/Moved(atom/OldLoc, Dir, Forced = FALSE)
	if(isturf(OldLoc))
		z121_left_launch = TRUE
	return ..()

/datum/z121_ai_fight/proc/self_soul_lock()
	for(var/obj/effect/spell_rune_under/mark in fighter.vis_contents)
		if(!QDELETED(mark) && mark.z121_soul_notice)
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/refresh_soul_watch(list/current)
	for(var/obj/effect/z121_staff_soul/orb as anything in observed_staff_souls)
		if(!current?[orb] && !QDELETED(orb))
			UnregisterSignal(orb, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	observed_staff_souls = current

/datum/z121_ai_fight/proc/soul_changed()
	SIGNAL_HANDLER
	queue_warning_scan()

/datum/z121_ai_fight/proc/observe_staff_souls(list/visible, list/souls, rear_check)
	if(!length(souls) && !length(observed_staff_souls))
		return
	var/list/current = rear_check ? observed_staff_souls : null
	for(var/obj/effect/z121_staff_soul/orb as anything in souls)
		if(!spell_visible(orb, visible) || QDELETED(orb.mark) || !(orb.mark in fighter.vis_contents) || !orb.mark.z121_soul_notice)
			continue
		if(!observed_staff_souls?[orb])
			RegisterSignal(orb, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(soul_changed))
		LAZYSET(current, orb, TRUE)
		if((fighter.status_flags & GODMODE) || HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
			continue
		var/covered = staff_soul_cover(orb.loc, fighter.loc, visible)
		if(covered && !uses_full_rest_tactics())
			continue
		if(!orb.z121_soul_wave)
			orb.z121_soul_wave = new(initial(orb.name), null, world.time)
			orb.z121_soul_wave.z121_guardable = TRUE
			orb.z121_soul_wave.z121_cover_rule = "soul"
			orb.z121_soul_wave.z121_blocked_by_antimagic = TRUE
		// 每次处理推进两格，首波可能下一拍就到。只估计当前可见距离，不读追踪对象或定时器。
		var/time_left = soul_arrival_delay(orb.loc, fighter.loc)
		note_spell_hazard(orb.z121_soul_wave, fighter.loc, world.time + time_left, "飞行")
		var/datum/z121_spell_sighting/event = spell_sightings[orb.z121_soul_wave]
		if(event)
			event.z121_flight_from = orb.loc
			if(uses_full_rest_tactics())
				// 只记本人看到过的发射格，不用飞行中的当前位置替代原点。
				if(!orb.z121_left_launch)
					event.seen_soul_launch = orb.loc
				visible_spell_locks[event] = world.time + time_left
				if(covered)
					event.tiles.Cut()
	refresh_soul_watch(current)

// 原生每次处理推进两格，下一次处理可能就在本拍。不读取光球的内部计时器。
/datum/z121_ai_fight/proc/soul_arrival_delay(turf/from, turf/tile)
	return max(world.tick_lag, FLOOR((get_dist(from, tile) - 1) / 2, 1) * 0.2 SECONDS)

// 索魂每步重新指向受术者。只有可见的空间屏障、奥术牢笼和实际生效的守护能阻断。
/datum/z121_ai_fight/proc/visible_soul_barrier(turf/tile, list/visible)
	for(var/obj/barrier in tile)
		if((istype(barrier, /obj/effect/forcefield/z121_spatial_barrier) || istype(barrier, /obj/structure/forcefield_weak/arcyne_prison)) && spell_visible(barrier, visible))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/staff_soul_cover(turf/from, turf/tile, list/visible, turf/launch)
	if(launch && tile && launch.z == tile.z && get_dist(launch, tile) > 14)
		return TRUE
	if(tile == fighter.loc ? fighter.z121_has_spatial_barrier() : known_star_ward(tile))
		return TRUE
	if(!from || !tile || from.z != tile.z || !spell_tile_visible(from, visible))
		return FALSE
	while(from != tile)
		var/direction = get_dir(from, tile)
		var/turf/next = get_step(from, direction)
		if(!next || !spell_tile_visible(next, visible))
			return FALSE
		if(visible_soul_barrier(next, visible))
			return TRUE
		if(ISDIAGONALDIR(direction) && visible_soul_barrier(locate(from.x, next.y, from.z), visible) && visible_soul_barrier(locate(next.x, from.y, from.z), visible))
			return TRUE
		from = next
	return FALSE

// 单纯横移不能躲掉跟随本人的锁定。重叠的其他预警仍走原有撤离路径。
/datum/z121_ai_fight/proc/only_tracking_spells()
	if(!length(spell_threats) || length(waves_here) || other_unknown_warnings[fighter.loc] || other_trap_on(fighter.loc) || burning_tiles[fighter.loc] || fire_warnings[fighter.loc])
		return FALSE
	var/list/other = warning_impacts[fighter.loc]
	other = other ? other.Copy() : list()
	for(var/datum/z121_spell_sighting/event as anything in spell_threats)
		if(event.wave.z121_cover_rule != "soul" && event.wave.z121_cover_rule != "freeze")
			return FALSE
		other -= event.impact_here
	return !length(other)
