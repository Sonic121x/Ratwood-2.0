#define COMSIG_Z121_SPLASH_WARNING "!z121_splash_warning"

// null 表示非预警；0 表示只影响标记本格。旧陨星只标记中心，但原生冲击半径为三格。
/obj/effect/temp_visual
	var/z121_warning_radius
	var/datum/z121_fight_wave/z121_recap_wave
	/// 绝对命中时间，只由与实际结算共用延迟的预警填写。
	var/z121_impact_at

/obj/effect/temp_visual/telegraph
	z121_warning_radius = 0

// 这些预警的创建者把同一段延迟传给地面标记和实际命中定时器。
/obj/effect/temp_visual/telegraph/wither_line/Initialize(mapload, custom_duration)
	. = ..()
	if(custom_duration > 0)
		z121_impact_at = world.time + custom_duration

/obj/effect/temp_visual/telegraph/thunderstrike/Initialize(mapload, custom_duration)
	. = ..()
	if(custom_duration > 0)
		z121_impact_at = world.time + custom_duration

// 火云符明确传入结算延迟。火幕术和炎坠术不传，不能用默认动画时长推断落火时间。
/obj/effect/temp_visual/telegraph/wall/fire/Initialize(mapload, custom_duration)
	. = ..()
	if(custom_duration > 0)
		z121_impact_at = world.time + custom_duration

/obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst
	z121_warning_radius = null

/obj/effect/temp_visual/grasp_telegraph
	z121_warning_radius = 0

/obj/effect/temp_visual/grasp_telegraph/long
	z121_warning_radius = null

/obj/effect/temp_visual/slick_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/lava_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/marker
	z121_warning_radius = 0

/obj/effect/temp_visual/target
	z121_warning_radius = 3

/obj/effect/temp_visual/target/ComponentInitialize()
	. = ..()
	z121_impact_at = world.time + duration // fall() 在这段时间后结算三格范围伤害。
	SEND_GLOBAL_SIGNAL(COMSIG_Z121_SPLASH_WARNING, src)

/obj/effect/temp_visual/proc/z121_get_warning_radius(mob/living/viewer)
	return z121_warning_radius

// 战技的前摇和命中共用特效类型，有的连图标也相同。只在原生绘制前摇的入口标记来源；
// 多段招式每一波分别进入此处，沿用该波实际生成的地格与持续时间。
/datum/special_intent/_draw(list/turfs, newdelay)
	if(!newdelay)
		z121_recap_waves = alist()
		z121_recap_started_at = world.time
		z121_wave_start = (use_doafter || length(affected_turfs) > 1) ? world.time : null
	var/timed_wave = !use_doafter || is_doing
	// 预计时间只供规划。真正结算前，定时器积压不能使这一波提前放行。
	var/impact_at = timed_wave ? world.time + max(world.tick_lag, CEILING(delay, world.tick_lag)) : null
	var/datum/z121_fight_wave/recap_wave = z121_wave_for_offset(newdelay || 0)
	recap_wave.drawn_at = world.time
	recap_wave.expected_at = impact_at
	var/list/markers = list()
	for(var/turf/tile in turfs)
		var/obj/effect/temp_visual/special_intent/warning = new(tile, delay)
		warning.icon = _icon
		warning.icon_state = pre_icon_state
		warning.z121_special_ref = WEAKREF(src)
		warning.z121_recap_wave = recap_wave
		markers += warning
		// newdelay 是本波绘制前已经等过的时间。画出后 _delay 才启动命中定时器。
		if(timed_wave)
			warning.z121_impact_at = impact_at
	if(howner && length(markers))
		SEND_SIGNAL(howner, COMSIG_Z121_WEAPON_TELEGRAPH, src, markers)
		// 标记初始化时还没有施放者信息。整波写完再通知脚下的会话，命中特效不走这里。
		for(var/turf/tile in turfs)
			SEND_SIGNAL(tile, COMSIG_Z121_WEAPON_TELEGRAPH, src, markers)

/obj/effect/temp_visual/special_intent
	var/datum/weakref/z121_special_ref

/obj/effect/temp_visual/special_intent/z121_get_warning_radius(mob/living/viewer)
	var/datum/special_intent/special = z121_special_ref?.resolve()
	if(!isnull(z121_recap_wave?.settled_at) && world.time > z121_recap_wave.settled_at)
		return null
	if(special && !special.cancelled && !z121_recap_wave?.cancelled && z121_recap_wave?.caster?.resolve() == special.howner && special.howner != viewer && !(special.use_doafter && special.succeeded && length(special.affected_turfs) == 1))
		return 0
	return null

// 陨石与火球在地面标记消失后仍会下落；飞行阶段沿用此次施法的实际溅射范围。
/obj/effect/temp_visual/falling_boulder/ComponentInitialize()
	. = ..()
	z121_impact_at = world.time + duration // Initialize 用 duration 安排 do_impact。
	SEND_GLOBAL_SIGNAL(COMSIG_Z121_SPLASH_WARNING, src)

/obj/effect/temp_visual/falling_boulder/z121_get_warning_radius(mob/living/viewer)
	var/datum/action/cooldown/spell/source_spell = on_impact?.object
	if(!z121_recap_wave && istype(source_spell) && source_spell.owner)
		z121_recap_wave = new(source_spell.name, source_spell.owner, z121_impact_at - duration, 1, z121_impact_at)
	if(istype(source_spell, /datum/action/cooldown/spell/grenzel_meteor))
		var/datum/action/cooldown/spell/grenzel_meteor/meteor = source_spell
		return meteor.blast_radius
	if(istype(source_spell, /datum/action/cooldown/spell/fire_strike))
		var/datum/action/cooldown/spell/fire_strike/fireball = source_spell
		return fireball.blast_radius
	return 1

/obj/effect/temp_visual/falling_boulder/do_impact()
	// 仅在这枚飞石的原生落地回调内监听，避免把同一施法者同时打出的其他攻击算在它头上。
	var/datum/z121_fight_wave/wave = z121_recap_wave
	var/list/watched
	if(wave?.caster)
		for(var/mob/living/carbon/human/body in range(z121_get_warning_radius(null), src))
			if(wave.watch_spell_hit(body))
				LAZYADD(watched, body)
	on_impact?.Invoke()
	for(var/mob/living/carbon/human/body as anything in watched)
		wave.UnregisterSignal(body, COMSIG_ATOM_WAS_ATTACKED)
	if(wave)
		wave.resolved = TRUE
		wave.settled_at = world.time

/datum/z121_ai_fight
	/// 值为该格所有可见预警中最早的命中时刻；-1 表示至少一道预警时间未知。
	var/list/warned_turfs = list()
	/// 各格的瞬时命中时间按升序去重，普通走位仍使用 warned_turfs 避开所有预警。
	var/list/warning_impacts = list()
	var/evading = FALSE
	var/moving = FALSE
	var/evasion_timer
	var/turf/warning_tile
	var/spell_scan_pending = FALSE
	var/last_spell_wake
	var/turf/blocked_warning_tile
	var/blocked_warning_deadline
	var/blocked_warning_exits
	var/next_escape_retry = 0
	var/escape_budget_limited = FALSE

// 普通地面预警只监听脚下这一格。只画中心的陨石另按距离筛选正在代打、对练的会话。
/datum/z121_ai_fight/proc/watch_spell_warnings()
	RegisterSignal(fighter, COMSIG_MOVABLE_MOVED, PROC_REF(update_warning_tile))
	RegisterSignal(SSdcs, COMSIG_Z121_SPLASH_WARNING, PROC_REF(splash_warning_created))
	update_warning_tile(fighter)

/datum/z121_ai_fight/proc/unwatch_spell_warnings()
	spell_scan_pending = FALSE
	if(fighter)
		UnregisterSignal(fighter, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(SSdcs, COMSIG_Z121_SPLASH_WARNING)
	if(warning_tile)
		UnregisterSignal(warning_tile, list(COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, COMSIG_Z121_WEAPON_TELEGRAPH))
		warning_tile = null
	forget_old_level_warnings()

/datum/z121_ai_fight/proc/forget_old_level_warnings()
	clear_ranged_memory()
	clear_spell_hazards()
	spell_scan_pending = FALSE
	last_spell_wake = null
	for(var/datum/weakref/source_ref as anything in observed_wave_starts)
		var/datum/special_intent/special = source_ref.resolve()
		if(special)
			UnregisterSignal(special, COMSIG_Z121_WEAPON_TELEGRAPH)
	observed_wave_starts = null
	if(qingyun_pierce_mark && qingyun_pierce_mark.z != fighter?.z)
		qingyun_pierce_mark = null
		qingyun_recap_wave = null
	if(evasion_timer)
		deltimer(evasion_timer)
		evasion_timer = null
	under_warning = FALSE
	blocked_warning_tile = null
	warned_turfs.Cut()
	warning_impacts.Cut()
	waves_here.Cut()

/datum/z121_ai_fight/proc/update_warning_tile(mob/living/source, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(warning_tile == source.loc)
		return
	rest_rear_failure = null
	if(recovering_stamina && !dummy_level?.basic)
		close_rest_observation()
		// 断线后仅在原落点等待。新断线在实际落地后登记，位移不返还额度。
		rest_retreat_target = null
		if(!moving || forced)
			reset_rest_route()
	if(length(weapon_losses) && !moving && isturf(old_loc) && isturf(source.loc) && (forced || source.force_moving || source.moving_from_pull || (source.throwing && source.throwing.get_thrower() != source)))
		interrupt_pickup_routes("外力移位")
	if(warning_tile)
		UnregisterSignal(warning_tile, list(COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, COMSIG_Z121_WEAPON_TELEGRAPH))
	warning_tile = isturf(source.loc) ? source.loc : null
	if(warning_tile)
		RegisterSignal(warning_tile, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, PROC_REF(ground_warning_created))
		RegisterSignal(warning_tile, COMSIG_Z121_WEAPON_TELEGRAPH, PROC_REF(ground_weapon_warning))
		// 外力移位后统一复查脚下与周围藤蔓，不能依赖新效果的初始化信号。
		if((!moving && !evading && !isnull(last_seen_at)) || current_fire_episode || (locate(/obj/effect/curtain_fire) in warning_tile) || (locate(/obj/effect/hotspot) in warning_tile))
			queue_warning_scan()
		else
			for(var/obj/machinery/light/rogue/source_fire in warning_tile)
				if(z121_trap_candidate(source_fire))
					queue_warning_scan()
					break
	if(!moving && !evading && source == fighter && !isnull(last_seen_at))
		INVOKE_ASYNC(src, PROC_REF(observe_displacement))

/datum/z121_ai_fight/proc/ground_weapon_warning(turf/source, datum/special_intent/special, list/markers)
	SIGNAL_HANDLER
	if(source == fighter?.loc && special.howner != fighter && special.howner != enemy)
		INVOKE_ASYNC(src, PROC_REF(react_to_enemy_telegraph), special, markers)

/datum/z121_ai_fight/proc/ground_warning_created(turf/source, atom/effect)
	SIGNAL_HANDLER
	if(spell_scan_pending || source != fighter?.loc)
		return
	if(istype(effect, /obj/effect/z121_void_anchor) || (isobj(effect) && z121_trap_candidate(effect)))
		queue_warning_scan()
		return
	if(!istype(effect, /obj/effect/moonlight_wave_segment) && !istype(effect, /obj/effect/curtain_fire) && !istype(effect, /obj/effect/hotspot) && !istype(effect, /obj/effect/temp_visual/frozen_mist_tile) && !istype(effect, /obj/effect/z121_lich_warning))
		var/obj/effect/temp_visual/marker = effect
		if(!istype(marker) || isnull(marker.z121_warning_radius) || marker.z121_warning_radius != 0)
			return
	queue_warning_scan()

/datum/z121_ai_fight/proc/queue_warning_scan()
	if(spell_scan_pending || QDELETED(src))
		return
	spell_scan_pending = TRUE
	INVOKE_ASYNC(src, PROC_REF(check_spell_wake))

/datum/z121_ai_fight/proc/splash_warning_created(datum/source, obj/effect/temp_visual/marker)
	SIGNAL_HANDLER
	// 旧陨星最大三格。飞石此时尚未绑定落地回调，等初始化完成再由可见标记读取真实半径。
	if(spell_scan_pending || !warning_tile || marker.z != warning_tile.z || get_dist(marker, warning_tile) > 3)
		return
	queue_warning_scan()

/datum/z121_ai_fight/proc/check_spell_wake()
	// 连射、弹射和大范围法印可能在同一拍分批发信号。每拍最多额外唤醒一次。
	sleep(last_spell_wake == world.time ? world.tick_lag : 0)
	if(QDELETED(src) || !spell_scan_pending)
		return
	spell_scan_pending = FALSE
	last_spell_wake = world.time
	react_to_enemy_telegraph()

/datum/z121_ai_fight/proc/enemy_telegraphed(mob/living/source, datum/special_intent/special, list/markers)
	SIGNAL_HANDLER
	if(source == enemy)
		INVOKE_ASYNC(src, PROC_REF(react_to_enemy_telegraph), special, markers)

/datum/z121_ai_fight/proc/react_to_enemy_telegraph(datum/special_intent/special, list/markers)
	if(!session_valid(evacuating = TRUE) || !fighter.cmode)
		return
	// 原生横移会先转身，等 move_one 完成后再检查最终视锥。
	if(!moving)
		observe_displacement()
	if(!QDELETED(src))
		react_to_warnings(special, markers)

/datum/z121_ai_fight/proc/schedule_evasion_step(recheck_at)
	recheck_at = max(recheck_at, movement_ready_at())
	if(recheck_at <= world.time)
		return
	var/delay = CEILING(recheck_at - world.time, world.tick_lag)
	if(evasion_timer)
		if(timeleft(evasion_timer) <= delay)
			return
		deltimer(evasion_timer)
	evasion_timer = addtimer(CALLBACK(src, PROC_REF(recheck_evasion)), delay, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/recheck_evasion()
	evasion_timer = null
	react_to_enemy_telegraph()

/datum/z121_ai_fight/proc/react_to_warnings(datum/special_intent/special, list/markers)
	if(!pilot_can_act())
		return FALSE
	var/resuming = under_warning
	refresh_warnings(special, markers)
	return respond_to_warnings(resuming)

// 回看可能在背后目击来弹。沿用这一拍已见的轨迹，不能先在正面重扫并丢掉它。
/datum/z121_ai_fight/proc/respond_to_warnings(resuming)
	if(!under_warning && warned_turfs[fighter.loc])
		recap_warning_entries++
		bench_warning_reported = FALSE
		dummy_record?.event("身处范围预警")
	under_warning = !!warned_turfs[fighter.loc]
	if(!warned_turfs[fighter.loc])
		blocked_since = null
		if(evasion_timer)
			deltimer(evasion_timer)
			evasion_timer = null
		if(!is_searching())
			check_short_chase()
			if(resuming && !QDELETED(src) && !busy && !moving && !evading)
				schedule_extra_turn(urgent = TRUE)
		// 常规轮次、反击唤醒和副手蓄力循环都经过此处，陷阱不会走下方的强制中断流程。
		return prioritize_trap_exit()
	// 危险解除前由撤离计时器负责移动，不让上一轮的追击唤醒或寻路超时抢先执行。
	if(field_goal)
		forget_field_options("预警打断")
	if(length(rest_escape_path))
		reset_rest_escape("预警打断")
	cancel_extra_turn()
	clear_turn_cache()
	reset_angle_plan()
	forget_rhythm_step()
	pending_move_at = null
	move_requested = FALSE
	interrupt_counter_setup("预警打断")
	if(level_route && !level_route.committed)
		level_recap_pause(level_route, burning_tiles[fighter.loc] ? "火焰" : "预警")
	if(level_in_flight && !level_in_flight.committed)
		level_in_flight.interrupted = "预警打断"
	stop_short_chase()
	path = null
	if(current_fire_episode && (other_unknown_warnings[fighter.loc] || warning_impacts[fighter.loc] || fire_warnings[fighter.loc]))
		recap_fire_difficulty("重叠预警")
	if(releasing)
		swing_interrupted = TRUE
		fighter.swing_state = FALSE
	if(started_special?.howner == fighter && started_special.is_doing)
		started_special.cancelled = TRUE
	cancel_press()
	if(!evading)
		if(moving || (world.time < movement_ready_at() && !isliving(fighter.pulledby)))
			blocked_since = null
			recap_evasion_step("等待移动冷却")
			recap_fire_difficulty("移动冷却")
			if(length(spell_threats) && warned_turfs[fighter.loc] > 0 && movement_ready_at() >= warned_turfs[fighter.loc])
				if(!try_spell_guard())
					ground_defense()
					face_ranged_threat()
			schedule_evasion_step(world.time + world.tick_lag)
		else if(retry_escape_later())
			schedule_evasion_step(next_escape_retry)
		else
			evading = TRUE
			INVOKE_ASYNC(src, PROC_REF(evade_warning), fighter.loc, control_revision)
	return TRUE

/datum/z121_ai_fight/proc/refresh_warnings(datum/special_intent/new_special, list/markers, observe_only = FALSE, rear_check = FALSE)
	// 同一拍的额外观察只补充危险，身后突然出现威胁时仍须避开刚看清的正面落点。
	if(!rear_check)
		warned_turfs.Cut()
		warning_impacts.Cut()
		fire_warnings.Cut()
		other_unknown_warnings.Cut()
		waves_here.Cut()
	var/pawn_vision = uses_pawn_vision()
	var/blind = is_blind(fighter)
	// 保留墙体及视锥遮挡；上层预警在黑暗地板上也能看见，普通特效仍按地板光照过滤。
	var/list/visible = blind ? null : dview(combat_view(), get_turf(fighter), fighter.see_invisible)
	begin_spell_scan(visible, rear_check)
	if(blind)
		forget_field_options()
		clear_spell_projectiles()
		clear_spell_zones()
		clear_spell_artifacts()
		clear_cast_sightings()
		if(pawn_vision)
			recall_pawn_markers()
		finish_spell_scan()
		mark_ground_fire()
		if(pawn_vision)
			prune_pawn_ground()
		return
	if(pawn_vision)
		remember_pawn_ground(visible)
	// 刚生成的标记有时尚不在视野对象列表中。只补入可见地格上的本次标记，统一经过下方的视锥、亮度等检查。
	for(var/obj/effect/temp_visual/special_intent/marker as anything in markers)
		if(!QDELETED(marker) && (marker.loc in visible) && (!pawn_vision || in_fight_cone(marker)) && marker.z121_special_ref?.resolve() == new_special)
			visible |= marker
	// 整个视野只遍历一次。各组判定仍使用原视野核对地格及障碍，空组也要清理旧记录和信号。
	var/list/flames
	var/list/traps = list()
	var/list/zones
	var/list/projectiles
	var/list/artifacts
	var/list/beams
	var/list/warnings
	var/list/star_fields
	var/list/inks
	var/list/souls
	for(var/obj/hazard in visible)
		if(!isturf(hazard.loc) || QDELETED(hazard))
			continue
		if(pawn_vision && !pawn_cone_contains(hazard))
			continue
		if(istype(hazard, /obj/projectile))
			LAZYADD(projectiles, hazard)
			continue
		if(!dummy_level && (istype(hazard, /obj/structure/chrono_mine) || istype(hazard, /obj/effect/time_field) || istype(hazard, /obj/effect/time_fx)))
			LAZYADD(zones, hazard)
			continue
		if(istype(hazard, /obj/item))
			var/obj/item/possible_arrow = hazard
			if(possible_arrow.throwing?.z121_volley_wave)
				LAZYADD(artifacts, hazard)
		if(hazard.alpha && (istype(hazard, /obj/item/natural/rock) || z121_trap_candidate(hazard)))
			traps[hazard.loc] = TRUE
		if(!istype(hazard, /obj/effect))
			continue
		if(istype(hazard, /obj/effect/temp_visual/z121_star_field))
			LAZYADD(star_fields, hazard)
		else if(istype(hazard, /obj/effect/ink_trail))
			LAZYADD(inks, hazard)
		else if(istype(hazard, /obj/effect/z121_staff_soul))
			LAZYADD(souls, hazard)
		else if(istype(hazard, /obj/effect/timestop_field) || istype(hazard, /obj/effect/z121_flying_weapon) || istype(hazard, /obj/effect/z121_arrow_image) || istype(hazard, /obj/effect/z121_void_anchor))
			LAZYADD(artifacts, hazard)
		else if(istype(hazard, /obj/effect/temp_visual))
			LAZYADD(warnings, hazard)
			// 雾格也是临时特效，中心不可见时仍可独立识别。
			if(istype(hazard, /obj/effect/temp_visual/frozen_mist_tile))
				LAZYADD(zones, hazard)
		else if(istype(hazard, /obj/effect/curtain_fire) || istype(hazard, /obj/effect/hotspot))
			LAZYADD(flames, hazard)
		else if(istype(hazard, /obj/effect/moonlight_wave_segment))
			LAZYADD(beams, hazard)
		else if(istype(hazard, /obj/effect/frozen_mist) || istype(hazard, /obj/effect/blade_dance_zone) || istype(hazard, /obj/effect/z121_lich_warning))
			LAZYADD(zones, hazard)
	observe_ground_fire(visible, flames)
	observe_ground_traps(visible, traps)
	observe_spell_fields(visible, star_fields, inks, rear_check)
	observe_holy_flames(visible, rear_check)
	observe_spell_zones(visible, zones)
	observe_spell_artifacts(visible, artifacts)
	observe_spell_casters(visible, rear_check)
	observe_spell_effects(visible, rear_check)
	observe_staff_souls(visible, souls, rear_check)
	observe_spell_projectiles(visible, projectiles)
	if(!rear_check)
		sample_ranged_rest(visible)
	// 月光洪流会在同一格连续造成伤害，光束消失前不能把它当作撤离或绕身的落点。
	for(var/obj/effect/moonlight_wave_segment/beam as anything in beams)
		if(beam.creator_ref?.resolve() != fighter && spell_visible(beam, visible) && !(fighter.status_flags & GODMODE) && !HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
			note_spell_hazard(beam.z121_recap_wave, beam.loc, -1, "持续")
			see_recap_wave(beam.z121_recap_wave, null, beam.loc == fighter.loc)
	for(var/obj/effect/temp_visual/warning as anything in warnings)
		if(QDELETED(warning) || !isturf(warning.loc))
			continue
		// 旧代打先取半径。副本只在确认落点可见后才解读标记的施法凭据。
		var/radius
		if(!pawn_vision)
			radius = warning.z121_get_warning_radius(fighter)
			if(isnull(radius))
				continue
		if(warning.invisibility > fighter.see_invisible || !in_fight_cone(warning))
			continue
		var/turf/center = warning.loc
		if(!warning.alpha)
			var/obj/effect/temp_visual/telegraph/fading = warning
			if(!istype(fading) || !initial(fading.alpha))
				continue
			// 动能爆发自行播放淡入动画，未使用通用预警的 fade_in 开关。
			if(!fading.fade_in && !istype(fading, /obj/effect/temp_visual/telegraph/kinesis))
				continue
		if(warning.plane != ABOVE_LIGHTING_PLANE && fighter.lighting_alpha && get_dist(fighter, center) > fighter.see_in_dark && center.get_lumcount() <= 0)
			continue
		if(pawn_vision)
			radius = warning.z121_get_warning_radius(fighter)
			if(isnull(radius))
				continue
		if(!is_searching() && new_special && istype(warning, /obj/effect/temp_visual/special_intent))
			var/obj/effect/temp_visual/special_intent/mark = warning
			if(mark.z121_special_ref?.resolve() == new_special && mark.z121_recap_wave == new_special.z121_recap_waves?[0])
				observe_special_start(new_special, mark.z121_recap_wave)
				new_special = null
		// 保留已见波次原有的结算唤醒，但副本不展开 affected_turfs 中尚未绘制的格子。
		observe_sweep_warning(warning)
		// 超过预定时刻仍能看到前摇时，结算定时器可能滞后，等标记消失再穿越。
		var/deadline = warning.z121_impact_at
		var/kind = warning.z121_spell_kind
		if(!kind && istype(warning, /obj/effect/temp_visual/falling_boulder) && warning.z121_recap_wave)
			kind = "延迟"
		if(kind && warning.z121_recap_wave)
			if(istype(warning, /obj/effect/temp_visual/falling_boulder) && !(warning.z121_recap_wave.z121_blocked_by_antimagic && HAS_TRAIT(fighter, TRAIT_ANTIMAGIC)))
				see_recap_wave(warning.z121_recap_wave, deadline, get_dist(center, fighter) <= radius)
			if(radius)
				for(var/turf/tile in RANGE_TURFS(radius, center))
					note_spell_hazard(warning.z121_recap_wave, tile, deadline, kind, center)
			else
				note_spell_hazard(warning.z121_recap_wave, center, deadline, kind)
			continue
		if(isnull(deadline) || deadline < world.time)
			deadline = -1
		var/at_fighter = get_dist(center, fighter) <= radius
		if(!warning.z121_recap_wave && at_fighter)
			// 可见的匿名法术标记只记本体所在范围。没有施法者凭据时不能归到锁定敌人。
			warning.z121_recap_wave = new("地面预警（来源未确认）", null, world.time)
		if(warning.z121_recap_wave && (warning.z121_recap_wave.caster || at_fighter))
			see_recap_wave(warning.z121_recap_wave, deadline, at_fighter)
		// ultio 子类是独立瞬爆，不是可用于紧急撤离的待燃地格。
		var/fire_marker = warning.type == /obj/effect/temp_visual/telegraph/wall/fire && isnull(warning.z121_impact_at)
		if(pawn_vision)
			remember_pawn_marker(warning, center, radius, deadline, fire_marker, warning.plane == ABOVE_LIGHTING_PLANE)
		if(radius)
			for(var/turf/tile in RANGE_TURFS(radius, center))
				record_warning(tile, deadline, fire_marker)
		else
			record_warning(center, deadline, fire_marker)
	if(!pawn_vision)
		mark_remaining_sweep()
	if(qingyun_pierce_mark && (!pawn_vision || can_observe_enemy()))
		record_warning(qingyun_pierce_mark, -1)
		see_recap_wave(qingyun_recap_wave, null, qingyun_pierce_mark == fighter.loc)
		if(pawn_vision && qingyun_recap_wave)
			remember_pawn_marker(qingyun_recap_wave, qingyun_pierce_mark, 0, qingyun_recap_wave.cast_at + 1 SECONDS, pierce = TRUE)
	if(pawn_vision)
		recall_pawn_markers(visible)
	finish_spell_scan()
	mark_ground_fire()
	if(pawn_vision)
		prune_pawn_ground()
	if(!observe_only && !is_searching())
		try_observed_special_reply()

/datum/z121_ai_fight/proc/record_warning(turf/tile, deadline, fire_marker = FALSE)
	var/first_hit = warned_turfs[tile]
	warned_turfs[tile] = isnull(first_hit) ? deadline : min(first_hit, deadline)
	if(deadline < 0)
		if(fire_marker)
			fire_warnings[tile] = TRUE
		else
			other_unknown_warnings[tile] = TRUE
		return
	var/list/hits = warning_impacts[tile]
	if(!hits)
		warning_impacts[tile] = list(deadline)
		return
	for(var/i in 1 to length(hits))
		if(hits[i] == deadline)
			return
		if(hits[i] > deadline)
			hits.Insert(i, deadline)
			return
	hits += deadline

// 穿越预警要按波次计时，已发现的陷阱即使在紧急撤离时也不能主动踏入。
/turf/proc/z121_fight_path_step(mob/living/carbon/human/mover, turf/destination, id, crossing_warning = FALSE, allow_fire = FALSE, diagonal_part = FALSE, plan_door = FALSE)
	var/datum/z121_ai_fight/session = mover?.z121_combat_ai
	if(!session || !destination || destination.z != z || get_dist(src, destination) != 1 || session.stasis_tiles[destination] || (!crossing_warning && session.warned_turfs[destination]))
		return FALSE
	// 即使在按波次穿越预警，实火也只允许从相邻的实火格进入。
	if(session.burning_tiles[destination] && (!allow_fire || !session.burning_tiles[src]))
		return FALSE
	if(session.known_trap_on(destination) || session.step_recently_stopped(src, destination))
		return FALSE
	if(session.uses_pawn_vision())
		if(src != mover.loc && !session.pawn_floor_seen(src))
			return FALSE
		if(!session.pawn_floor_seen(destination))
			return !diagonal_part && session.pawn_memory_edge(src, destination)
	// 混乱只会在客户端提交整步时偏转一次。首步选路也要排除偏转后会踩中陷阱的方向。
	if(!diagonal_part && src == mover.loc && session.player && mover.confused && session.confused_trap_risk(src, destination))
		return FALSE
	if(destination.z121_automatic_transfer())
		return FALSE
	// 离开同一格会通知上面所有楼梯。普通步和斜移的两个子步都不能意外触发换层。
	for(var/obj/structure/stairs/stairs in src)
		if(stairs.get_target_loc(get_dir(src, destination)))
			return FALSE
	if(destination.x != x && destination.y != y)
		// 原生斜移可能只迈出一个正交子步，因此两侧的预警和陷阱也要检查。
		var/turf/horizontal = locate(destination.x, y, z)
		var/turf/vertical = locate(x, destination.y, z)
		if(!z121_fight_path_step(mover, horizontal, id, diagonal_part = TRUE) || !z121_fight_path_step(mover, vertical, id, diagonal_part = TRUE))
			return FALSE
		return horizontal.z121_fight_path_step(mover, destination, id, crossing_warning) && vertical.z121_fight_path_step(mover, destination, id, crossing_warning)
	return z121_walk_edge(mover, destination, id, plan_door ? session.walkable_door(destination) : null)

/datum/z121_ai_fight/proc/evade_warning(turf/origin, revision)
	if(!session_valid(evacuating = TRUE) || !fighter.cmode || control_revision != revision || fighter.loc != origin)
		evading = FALSE
		return
	world.PushUsr(fighter, CALLBACK(src, PROC_REF(step_out_of_warning), origin, revision))
	if(QDELETED(src))
		return
	evading = FALSE
	if(revision != control_revision || !has_control(FALSE) || !pilot_can_act())
		return
	if(warned_turfs[fighter.loc])
		// 穿越下一波范围后按实际移动冷却继续撤离；受阻时也要复查临时挡路的角色。
		var/ready_at = movement_ready_at()
		var/recheck_at = world.time < ready_at ? ready_at : world.time + 0.1 SECONDS
		schedule_evasion_step(retry_escape_later() ? next_escape_retry : recheck_at)
		return
	blocked_since = null
	if(!is_searching() && !try_observed_special_reply())
		request_counter_turn()
	if(!busy && !QDELETED(src))
		schedule_extra_turn()

/datum/z121_ai_fight/proc/step_out_of_warning(turf/origin, revision)
	if(control_revision != revision || fighter.loc != origin || !warned_turfs[origin])
		return
	escape_budget_limited = FALSE
	if(warned_turfs[origin] > 0 && warned_turfs[origin] <= world.time && try_spell_guard())
		return
	if(!bench_warning_reported)
		var/blocked = visible_bench_exits(origin)
		if(blocked)
			bench_warning_reported = TRUE
			recap_bench_exits++
			dummy_record?.event("长凳限制撤离", "[blocked] 个方向受阻")
			recap_evasion_step("长凳挡住 [blocked] 个方向")
	var/turf/step
	var/mob/living/puller = fighter.pulledby
	if(isliving(puller) && puller != fighter)
		spell_obstacle("抓握")
		recap_evasion_step("正被抓住")
		recap_fire_difficulty("抓握")
		// Move 会被 Process_Grab 拦截。只有挣开后确实有退路时才花费防御预留的耐力。
		if(can_walk_for_combat() && can_resist_grab(puller, 0))
			step = escape_step()
			if(!step && !escape_budget_limited)
				recap_fire_difficulty("出口堵塞")
				recap_blocked_exits(origin)
		// 搜索期间即使暂时无路，也可以用防御储备以外的耐力摆脱抓握。
		if((step && step != origin) || (is_searching() && can_resist_grab(puller, defense_reserve(0))))
			recap_fire_action("尝试挣脱")
			resist_combat_grab()
			if(!session_valid(evacuating = TRUE) || fighter.loc != origin || control_revision != revision)
				return
			if(fighter.pulledby)
				step = null
			else
				// 挣脱可能让出执行权。旧预警可能已点燃，也可能有了新的无火出口。
				refresh_warnings()
				if(!warned_turfs[origin])
					return
				step = escape_step()
	else if(can_walk_for_combat() && !fighter.incapacitated(ignore_restraints = TRUE))
		step = escape_step()
		if(!step && !escape_budget_limited)
			var/control = control_revision
			var/looked = look_for_pawn_exit()
			if(QDELETED(src) || control_revision != control || !session_valid(evacuating = TRUE) || !has_control(FALSE) || fighter.loc != origin || !warned_turfs[origin])
				return
			if(looked && !fighter.pulledby && can_walk_for_combat() && !fighter.incapacitated(ignore_restraints = TRUE))
				step = escape_step()
	if(QDELETED(src) || revision != control_revision || !has_control(FALSE) || fighter.loc != origin || !pilot_can_act())
		return
	if(!step && escape_budget_limited)
		// 搜索暂缓时仍可防御。不能据此进入被困反击或延迟复查。
		blocked_since = null
		recap_evasion_step("等待下一拍继续核对出口")
		if(!try_spell_guard())
			ground_defense()
		return
	if(step)
		blade_corner = null
		if(step == origin)
			recap_evasion_step("留在原格等上一波结束")
			// 目前的位置能等到邻格的上一波结束；下一拍重新核对真实预警与冷却。
			blocked_since = null
			schedule_evasion_step(world.time + world.tick_lag)
			return
		if(world.time < movement_ready_at())
			blocked_since = null
			recap_evasion_step("选中 ([step.x],[step.y])，等待移动冷却")
			recap_fire_difficulty("移动冷却")
			return
		var/selected = "选中 ([step.x],[step.y])"
		var/list/departure_waves = waves_here.Copy()
		var/list/departure_spells = length(spell_threats) ? spell_threats.Copy() : null
		var/crossing = burning_tiles[origin] && burning_tiles[step]
		if(fighter.resting)
			recap_fire_action("尝试爬离")
		var/moved = move_one(step, crossing)
		if(QDELETED(src))
			return
		if(moved)
			if(departure_spells && isturf(fighter.loc))
				spell_escape_moved(departure_spells, origin, fighter.loc)
				if(cover_event)
					finish_cover_step(fighter.loc, step)
			recap_evasion_step("[selected]，落在 ([fighter.x],[fighter.y])", departure_waves)
			blocked_since = null
			return
		if(cover_event)
			finish_cover_step(fighter.loc, step)
		var/blocked = "原生移动未生效，原因未确认"
		recap_fire_action("移动未生效")
		spell_obstacle("移动未生效")
		for(var/mob/living/body in step)
			if(sees(body) && !body.CanPass(fighter, origin))
				blocked = "移动未生效，该格有可见角色阻挡"
				break
		recap_evasion_step("[selected]，[blocked]", departure_waves)
	else if(!isliving(puller))
		if(!can_walk_for_combat() || fighter.incapacitated(ignore_restraints = TRUE))
			blocked_since = null
			recap_evasion_step("身体无法移动")
			recap_fire_difficulty("受控")
			spell_obstacle("受控")
			if(!try_spell_guard())
				face_ranged_threat()
			return
		if(only_blade_threat())
			blade_corner = origin
		note_blocked_spell_exit()
		spell_obstacle(warning_exit_mask(origin) ? "没有及时出口" : "地形或角色阻挡")
		recap_fire_difficulty("出口堵塞")
		recap_blocked_exits(origin)
		if(!try_spell_guard())
			ground_defense()
			face_ranged_threat()
	if(QDELETED(src))
		return
	if(fighter.pulledby || world.time < movement_ready_at() || !can_walk_for_combat())
		blocked_since = null
		return
	if(isnull(blocked_since))
		blocked_since = world.time
	else if(world.time >= blocked_since + 3 SECONDS)
		blocked_warning_tile = origin
		blocked_warning_deadline = warned_turfs[origin]
		blocked_warning_exits = warning_exit_mask(origin)
		next_escape_retry = world.time + 1 SECONDS

// 长时间被困时只复查四个相邻出口。能通行、预警覆盖或脚下波次改变时立即重新寻路。
/datum/z121_ai_fight/proc/warning_exit_mask(turf/origin)
	var/mask = 0
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!evasion_passage(origin, step) || !safe_chase_surface(step))
			continue
		mask |= direction
		if(!warned_turfs[step])
			mask |= direction << 4
		else if(warned_turfs[step] > 0)
			mask |= direction << 8
	return mask

/datum/z121_ai_fight/proc/retry_escape_later()
	if(uses_full_rest_tactics() && (escape_budget_limited || length(visible_spell_locks) || length(warning_impacts[fighter.loc])))
		return FALSE
	if(isnull(blocked_since) || world.time < blocked_since + 3 SECONDS || world.time >= next_escape_retry || fighter.loc != blocked_warning_tile || fighter.pulledby)
		return FALSE
	if(warned_turfs[fighter.loc] != blocked_warning_deadline || (blocked_warning_deadline > 0 && blocked_warning_deadline <= next_escape_retry))
		return FALSE
	return warning_exit_mask(blocked_warning_tile) == blocked_warning_exits

// 每次评估都在同一批可走的地格中比较。死角、失去视线的格子只作为后备。
/datum/z121_ai_fight/proc/footwork_score(turf/tile, turf/entered_from, list/enemy_sight, preferred_range, list/visible)
	var/exits = 0
	var/turf/target = enemy_sight ? enemy.loc : null
	// 盲区记忆只许走一步。仍可按原路返回时，不把未知的后续路线误判为死角。
	if(pawn_return_known(entered_from, tile))
		exits = 1
	else
		for(var/direction in GLOB.cardinals)
			var/turf/onward = get_step(tile, direction)
			if(onward && onward != entered_from && onward != target && (!visible || chase_tile_visible(onward, visible)) && tile.z121_fight_path_step(fighter, onward, null))
				exits++
	// 搜索时只看退路和预警，不能借移动评分反推隐藏目标的位置。
	if(!target)
		return (exits ? 64 : 0) + min(exits, 3)
	var/distance = get_dist(tile, target)
	var/in_sight = (tile in enemy_sight) && (!fighter.lighting_alpha || distance <= fighter.see_in_dark || target.get_lumcount() > 0)
	// 先保证仍有下一步，再保留视线；其余条件相同时选能发挥武器距离的落点。
	return (exits ? 64 : 0) + (in_sight ? 32 : 0) - 4 * min(7, abs(distance - preferred_range)) + min(exits, 3)

/datum/z121_ai_fight/proc/weapon_spacing(datum/intent/intent)
	if(!intent)
		intent = fighter.a_intent
	var/reach = max(1, intent?.reach)
	if(intent?.effective_range && range_penalty(intent, 1))
		return clamp(intent.effective_range, 1, reach)
	return 1

// 只估计当前能辨认的武器和握法所容许的最远普攻。两手都计入，不读取对手选中的意图。
/datum/z121_ai_fight/proc/visible_enemy_reach()
	if(!turn_cache_valid())
		return read_enemy_reach()
	if(isnull(cached_reach))
		cached_reach = read_enemy_reach()
	return cached_reach

/datum/z121_ai_fight/proc/read_enemy_reach(require_lane = FALSE)
	if(isanimal(enemy) && can_observe_enemy(turn_cache_valid() ? turn_view() : null))
		var/datum/intent/strike = primary_foe?.swing?.resolve()
		if(require_lane && strike && !attack_lane_clear(enemy.loc, fighter.loc, strike, enemy, fighter))
			return 1
		if(!require_lane && turn_cache_valid())
			cached_reach_intent = strike
		return max(1, strike?.reach)
	if(!ishuman(enemy) || !can_read_melee_cues() || !can_observe_enemy(turn_cache_valid() ? turn_view() : null))
		return 0
	var/mob/living/carbon/human/opponent = enemy
	var/reach = 1
	var/datum/intent/longest
	for(var/hand in 1 to 2)
		var/obj/item/weapon = opponent.get_item_for_held_index(hand)
		if(!weapon)
			continue
		if(!weapon.alpha || weapon.invisibility > fighter.see_invisible)
			return 0
		if(weapon.altgripped && !weapon.can_see_altgrip_name(fighter, opponent))
			return 0
		if(!weapon.force || weapon.obj_broken || (weapon.item_flags & (ABSTRACT|NOBLUDGEON)))
			continue
		var/list/intents = hand == opponent.active_hand_index ? opponent.possible_a_intents : opponent.possible_offhand_intents
		for(var/datum/intent/intent as anything in intents)
			if(!melee_intent(intent, weapon) || (!intent.allow_offhand && (opponent.get_item_for_held_index(3 - hand) || opponent.get_num_arms(FALSE) < 2)))
				continue
			if((intent.reach > reach || (!longest && intent.reach == reach)) && (!require_lane || attack_lane_clear(enemy.loc, fighter.loc, intent, enemy, fighter)))
				reach = intent.reach
				longest = intent
	if(!require_lane && turn_cache_valid())
		cached_reach_intent = longest
	return reach

// 只在本轮实际可见的射程内试算；未识别武器时不能把相邻位置当作安全缺口。
/datum/z121_ai_fight/proc/enemy_lane_to(turf/tile)
	var/reach = visible_enemy_reach()
	if(!reach || !tile || tile == enemy.loc)
		return TRUE
	if(get_dist(enemy, tile) > reach)
		return FALSE
	if(!turn_cache_valid())
		return TRUE
	if(cached_reach_intent)
		return attack_lane_clear(enemy.loc, tile, cached_reach_intent, enemy, fighter)
	return enemy.loc.Adjacent(tile, fighter)

// 刚在近处用过短招时，冷却中的绕步也考虑同一武器仍能负担的长招。真正出手时重新选招。
/datum/z121_ai_fight/proc/spacing_attack_intent(opponent_reach)
	if(!opponent_reach || recovering_stamina || pressed_intent)
		return fighter.a_intent
	if(!turn_cache_valid())
		return select_spacing_intent(opponent_reach)
	if(!spacing_intent || spacing_active != fighter.a_intent || spacing_opponent != opponent_reach || spacing_stamina != fighter.stamina)
		spacing_active = fighter.a_intent
		spacing_opponent = opponent_reach
		spacing_stamina = fighter.stamina
		spacing_intent = select_spacing_intent(opponent_reach)
	return spacing_intent

/datum/z121_ai_fight/proc/select_spacing_intent(opponent_reach)
	var/datum/intent/best = fighter.a_intent
	// 上一击可能是在长破绽里才获准使用的慢招，平时不能按它的射程留距离。
	if(protected_swing(best))
		best = null
	else if(best.reach > opponent_reach && !istype(best.masteritem, /obj/item/rogueweapon/whip))
		return best
	var/obj/item/weapon = fighter.get_active_held_item()
	var/reserve = defense_reserve(opening_time_left())
	for(var/datum/intent/candidate as anything in fighter.possible_a_intents)
		if(protected_swing(candidate) || (best && candidate.reach <= best.reach))
			continue
		var/desired = weapon_spacing(candidate)
		if(range_penalty(candidate, desired) || !usable_attack_intent(candidate, weapon) || !can_spend_stamina(next_attack_cost(candidate, weapon), reserve))
			continue
		best = candidate
	return best || fighter.a_intent

// 接近时看最远射程，诱步和换角则看当前格能兑现的后招。先比前摇，再比覆盖，
// 避免上一击刚用过的长柄突刺令同手可用的短招失去走位机会。
/datum/z121_ai_fight/proc/footwork_reply_intent(reserve, ready_in = 0, offhand = FALSE)
	var/obj/item/weapon = offhand ? fighter.get_inactive_held_item() : fighter.get_active_held_item()
	var/list/intents = offhand ? fighter.possible_offhand_intents : fighter.possible_a_intents
	var/distance = get_dist(fighter, enemy)
	var/datum/intent/best
	var/fastest = INFINITY
	for(var/datum/intent/option as anything in intents)
		if(distance > option.reach || protected_swing(option) || !usable_attack_intent(option, weapon, offhand, FALSE))
			continue
		var/windup = attack_windup(option)
		if((offhand && windup) || (best && (windup > fastest || (windup == fastest && option.reach <= best.reach))))
			continue
		if(!counter_lane_clear(fighter.loc, enemy.loc, list(option)) || !can_spend_stamina(next_attack_cost(option, weapon, offhand, delay = ready_in + windup), reserve))
			continue
		if(offhand)
			return option
		best = option
		fastest = windup
	return best

/datum/z121_ai_fight
	var/entry_wait_until

// 短兵只在长兵外缘等一小段。对方始终不出招时，仍照常寻路贴身。
/datum/z121_ai_fight/proc/try_matchup_step(distance, opening, other_hand_ready, in_reach, attack_ready, threatened)
	var/other_reach = visible_enemy_reach()
	var/datum/intent/available = spacing_attack_intent(other_reach)
	// 接触后对手退一步不能重新获得观察期。只有射程关系变化、脱离交锋或失联才重置。
	if(distance <= 1 || (in_reach && attack_ready) || available.reach >= other_reach)
		return FALSE
	if(distance > other_reach + 1)
		return FALSE
	if(!in_reach && !other_hand_ready && (counter_window?.pursuing || first_chase_step() || retreating_enemy() || can_press_windup()))
		entry_wait_until = world.time
		return FALSE
	if(opening && !other_hand_ready)
		entry_wait_until = world.time
		if(world.time < max(movement_ready_at(), special_recovery_until) || evading || releasing || fighter.doing || fighter.pulledby || fighter.pulling || warned_turfs[fighter.loc])
			return FALSE
		// 只走能保住攻击线的内圈格。若还需走多步或有障碍，交回普通接近寻路。
		var/turf/origin = fighter.loc
		var/turf/target = enemy.loc
		var/turf/best
		var/best_score = -INFINITY
		var/list/sight = dview(combat_view(), target)
		var/list/impacts = possible_weapon_impacts()
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(origin, direction)
			if(!safe_footwork_step(origin, step) || !(step in sight))
				continue
			var/separation = get_dist(step, target)
			if(separation >= distance || range_penalty(fighter.a_intent, separation) || !attack_lane_clear(step, target, fighter.a_intent))
				continue
			var/score = footwork_score(step, origin, sight, 1) - step_exposure(origin, step, impacts)
			if(score > best_score)
				best_score = score
				best = step
		if(best && move_one(best, purpose = "抢占攻击距离"))
			path = null
			repath_at = 0
			blocked_since = null
			return TRUE
		return QDELETED(src)
	if(in_reach || other_hand_ready || threatened || distance <= other_reach)
		return FALSE
	if(isnull(entry_wait_until))
		entry_wait_until = world.time + 0.2 SECONDS
	if(world.time >= entry_wait_until)
		return FALSE
	// 不用一次完整的移动冷却换 0.2 秒观察，否则短兵会在射程边缘多等一步。
	return TRUE

// 只按对手手中武器和当前朝向估算可能的落点。鼠标选点技等真正出现预警后再处理。
/datum/z121_ai_fight/proc/possible_weapon_impacts()
	if(!turn_cache_valid())
		return forecast_weapon_impacts()
	if(!impacts_checked)
		cached_impacts = forecast_weapon_impacts()
		impacts_checked = TRUE
	return cached_impacts

/datum/z121_ai_fight/proc/forecast_weapon_impacts()
	if(!can_observe_enemy(turn_cache_valid() ? turn_view() : null))
		return
	// 玩家已经朝本角色挥出的普通攻击会在前摇结束时再核对触及距离。
	var/datum/intent/swing = observed_intent?.resolve()
	if(swing?.swingdelay && enemy.is_swinging() && observed_victim?.resolve() == fighter)
		var/list/reach_zone = list()
		var/remaining = max(0, observed_swing_at + swing.swingdelay - world.time)
		for(var/turf/tile in RANGE_TURFS(swing.reach, enemy.loc))
			if(!tile.density && tile != enemy.loc && !telegraph_path_blocked(enemy.loc, tile))
				reach_zone[tile] = remaining
		return reach_zone
	var/obj/item/rogueweapon/weapon = enemy.get_active_held_item()
	if(!istype(weapon) || !enemy.cmode || !weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, enemy)))
		return
	var/datum/special_intent/special = weapon.special
	if(!special || special.use_clickloc || (special.requires_wielding && !weapon.wielded))
		return
	// 已观察到的连招按施放时的地格分波处理，不随敌人转身平移或额外假设一次新起手。
	if(!isnull(observed_wave_starts?[WEAKREF(special)]))
		return
	var/list/offsets = special.z121_forecast_offsets(enemy)
	var/turf/center = get_step(enemy, enemy.dir)
	if(!length(offsets) || !center)
		return
	var/facing = special.respect_dir ? enemy.dir : NORTH
	var/start_in = enemy_hand_may_answer() ? 0 : opening_time_left(FALSE)
	var/list/impacts = list()
	for(var/list/offset as anything in offsets)
		var/list/rotated = telegraph_rotate_offset(offset[1], offset[2], facing)
		var/turf/tile = locate(center.x + rotated[1], center.y + rotated[2], center.z)
		if(!tile || tile.density)
			continue
		var/impact = start_in + special.delay + (length(offset) >= 3 ? offset[3] : 0)
		if(isnull(impacts[tile]) || impact < impacts[tile])
			impacts[tile] = impact
	return impacts

// 自主走位不能穿越实际预警。紧急撤离另由 escape_step 按每波真实命中时间判断。
/datum/z121_ai_fight/proc/safe_footwork_step(turf/from, turf/destination, urgent = FALSE)
	if(!destination || warned_turfs[destination] || !evasion_passage(from, destination) || !safe_chase_surface(destination))
		return FALSE
	return urgent || !length(visible_spell_locks) || !leaves_spell_cover(destination, turn_view())

// 假设对手此时起手，最多向外看两步。内圈经外圈撤离时，必须能在外圈命中前再走一步。
/datum/z121_ai_fight/proc/forecast_exit_steps(turf/tile, list/impacts, ready_in)
	var/first_hit = impacts?[tile]
	if(isnull(first_hit))
		return 0
	if(ready_in + world.tick_lag > first_hit)
		return INFINITY
	var/best = INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/exit_tile = get_step(tile, direction)
		if(!safe_footwork_step(tile, exit_tile))
			continue
		var/next_hit = impacts[exit_tile]
		if(isnull(next_hit))
			return 1
		if(best == 2 || next_hit <= first_hit || ready_in + evasion_step_interval(tile, direction) + world.tick_lag > next_hit)
			continue
		for(var/turn_dir in GLOB.cardinals)
			var/turf/beyond = get_step(exit_tile, turn_dir)
			if(beyond && isnull(impacts[beyond]) && safe_footwork_step(exit_tile, beyond))
				best = 2
				break
	return best

/datum/z121_ai_fight/proc/strafe_exposure(turf/tile, list/impacts, ready_in)
	switch(forecast_exit_steps(tile, impacts, ready_in))
		if(0)
			return 0
		if(1)
			return 6
		if(2)
			return 24
	return ready_in + world.tick_lag > impacts[tile] ? 72 : 42

// 使用移动后真正可再起步的时间；没有其它出口的死角仍可作为唯一通路。
/datum/z121_ai_fight/proc/step_exposure(turf/from, turf/destination, list/impacts)
	// 过渡步之后的转身代价取决于来路，不能复用当前格起步的结果。
	if(from != turn_origin || !turn_cache_valid() || !impacts_checked || impacts != cached_impacts)
		return evaluate_step_exposure(from, destination, impacts)
	LAZYINITLIST(step_risks)
	if(isnull(step_risks[destination]))
		step_risks[destination] = evaluate_step_exposure(from, destination, impacts)
	return step_risks[destination]

/datum/z121_ai_fight/proc/evaluate_step_exposure(turf/from, turf/destination, list/impacts)
	var/ready_in = from == destination ? max(0, movement_ready_at() - world.time) : evasion_step_interval(from, get_dir(from, destination))
	var/risk = strafe_exposure(destination, impacts, ready_in)
	risk += group_exposure(destination) + phalanx_front[destination]
	if(pawn_return_known(from, destination))
		return risk
	for(var/direction in GLOB.cardinals)
		var/turf/onward = get_step(destination, direction)
		if(onward != from && safe_footwork_step(destination, onward))
			return risk
	return risk + 12

// 保持能出招的距离，沿敌人两侧移动。若已看见近战起手，允许暂时退出一格。
/datum/z121_ai_fight/proc/strafe_player(preferred_range, threatened, hold_range = FALSE, safer_only = FALSE)
	if(world.time < max(movement_ready_at(), next_footwork, special_recovery_until) || !(fighter.mobility_flags & MOBILITY_MOVE) || fighter.pulledby || fighter.pulling)
		return FALSE
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/bearing = get_dir(target, origin)
	var/other_reach = hold_range ? 0 : visible_enemy_reach()
	var/datum/intent/footwork_intent = spacing_attack_intent(other_reach)
	var/own_reach = footwork_intent.reach
	if(!threatened)
		preferred_range = preferred_contact_distance()
	var/datum/intent/incoming = threatened && !enemy.used_intent?.tranged ? enemy.used_intent : null
	var/incoming_reach = incoming?.reach || 0
	var/list/impacts = possible_weapon_impacts()
	var/in_pattern = !isnull(impacts?[origin])
	var/urgent = threatened && committed_threat()
	var/max_distance = max(preferred_range, own_reach + (incoming_reach || (dummy_level && in_pattern) ? 1 : 0))
	if(!dummy_level && !recovering_stamina && !incoming_reach)
		max_distance = own_reach
	var/list/enemy_sight = dview(combat_view(), target)
	var/distance = get_dist(origin, target)
	// 未发动的战技只影响同圈落点排序。普通冷却期间不能为躲假想范围走回长兵的独占射程。
	var/stay_close = distance == 1 && preferred_range == 1 && !urgent
	if(stay_close)
		max_distance = 1
		preferred_range = 1
	var/matched = other_reach && other_reach == own_reach
	var/current_exposure = step_exposure(origin, origin, impacts)
	// 真实来弹已由上层处理。近战期间只用既往实射调整同等安全落点的排序。
	var/list/shooters = ranged_contacts()
	for(var/mob/living/source as anything in shooters)
		var/datum/z121_ranged_contact/contact = shooters[source]
		if(isnull(contact.last_threat_at))
			shooters -= source
	var/list/shooter_view = length(shooters) ? turn_view() : null
	current_exposure += 10 * ranged_exposure(origin, shooters, shooter_view)
	var/list/expected = (threatened || hold_range || safer_only) ? null : followup_tiles(footwork_intent)
	var/best_score = footwork_score(origin, null, enemy_sight, preferred_range) - current_exposure
	var/current_coverage = covers_followup(origin, expected, footwork_intent)
	if(current_coverage)
		best_score += 14
	if(incoming_reach && distance > incoming_reach)
		best_score += 20
	if(incoming && incoming.effective_range_type == EFF_RANGE_EXACT && incoming.effective_range == distance && (fighter.mobility_flags & MOBILITY_STAND))
		best_score -= 12
	var/turf/best_step
	var/resting = recovering_stamina && !urgent
	var/list/sight = resting ? turn_view() : null
	for(var/direction in shuffle(GLOB.cardinals))
		var/turf/step = get_step(origin, direction)
		var/volley_cover = volley_caster == enemy && volley_source && !(step in enemy_sight)
		if((!(step in enemy_sight) && !volley_cover) || !(resting ? engagement_step(origin, step, target, sight) : (dummy_level?.basic || threatened ? safe_footwork_step(origin, step) : tactical_step(origin, step))))
			continue
		var/separation = get_dist(step, target)
		if(separation > max_distance || (hold_range && separation != distance) || (!volley_cover && !resting && telegraph_path_blocked(step, target)))
			continue
		if(!volley_cover && separation <= own_reach && !attack_lane_clear(step, target, footwork_intent))
			continue
		var/exposure = step_exposure(origin, step, impacts)
		exposure += 10 * ranged_exposure(step, shooters, shooter_view)
		if(safer_only && (exposure >= current_exposure || step == last_footwork_origin))
			continue
		var/coverage = covers_followup(step, expected, footwork_intent)
		if(!volley_cover && !dummy_level?.basic && !threatened && exposure >= current_exposure && abs(separation - preferred_range) >= abs(distance - preferred_range))
			var/new_angle = parry_angle(get_dir(target, step))
			var/flank = new_angle > parry_angle(bearing) && new_angle >= 2 && (world.time >= shift_pause_until || new_angle >= 3)
			if(!flank && (!coverage || current_coverage) && attack_lane_clear(origin, target, footwork_intent))
				continue
		var/score = footwork_score(step, origin, enemy_sight, preferred_range) - exposure
		if(volley_cover && exposure <= current_exposure)
			score += 52
		if(incoming && incoming.effective_range_type == EFF_RANGE_EXACT && incoming.effective_range == separation && (fighter.mobility_flags & MOBILITY_STAND))
			score -= 12
		if(exposure <= current_exposure && coverage)
			score += 14
		if(get_dir(target, step) != bearing)
			score += 8
			if(stay_close && (enemy.dir & bearing) && !(enemy.dir & get_dir(target, step)) && exposure <= current_exposure)
				score += 10
			if(get_dir(target, step) != enemy.dir)
				score += 2
		else if(matched && separation == distance && exposure <= current_exposure)
			// 斜角同一象限内平移也能换线，不能仅凭八方向朝向认定仍在原位。
			score += 4
		if(incoming_reach && separation > incoming_reach)
			score += 20
		// 同距离且没有降低受击风险时，抵消单纯换方向的最高 8 + 2 分。
		if(separation == distance && exposure >= current_exposure && turn_delay(origin, direction))
			score -= 10
		if(step == last_footwork_origin)
			score -= 12
		if(score > best_score)
			if(!urgent && !can_open_distance(origin, step))
				hold_retreat()
				continue
			best_score = score
			best_step = step
	if(safer_only && !best_step)
		return FALSE
	next_footwork = world.time + SSfastprocess.wait
	if(best_step)
		var/purpose = recovering_stamina ? "回气" : (get_dist(best_step, target) == distance ? "侧移" : "射程控制")
		var/moved = move_one(best_step, purpose = purpose, urgent = urgent)
		return moved || QDELETED(src)
	// 选中原地留步时，本拍也不能让通用拉开距离逻辑重新选一个危险落点。
	return in_pattern && (dummy_level || distance <= own_reach || threatened || recovering_stamina)

/datum/z121_ai_fight/proc/spacing_step(limit)
	var/turf/origin = fighter.loc
	var/urgent = committed_threat()
	var/distance = get_dist(origin, enemy)
	var/list/enemy_sight = dview(combat_view(), enemy.loc)
	var/list/impacts = possible_weapon_impacts()
	var/current_exposure = step_exposure(origin, origin, impacts)
	var/best_score = telegraph_path_blocked(origin, enemy.loc) ? -INFINITY : footwork_score(origin, null, enemy_sight, limit) - current_exposure
	var/turf/best_step
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!safe_footwork_step(origin, step) || telegraph_path_blocked(step, enemy.loc))
			continue
		var/separation = get_dist(step, enemy)
		if(separation > limit || separation < distance)
			continue
		var/exposure = step_exposure(origin, step, impacts)
		var/score = footwork_score(step, origin, enemy_sight, limit) - exposure
		if(separation == distance && exposure >= current_exposure && turn_delay(origin, direction))
			score -= 10
		if(score > best_score)
			if(!urgent && !can_open_distance(origin, step))
				hold_retreat()
				continue
			best_score = score
			best_step = step
	return best_step

/datum/PathNode/z121_evasion
	var/turf/first_step
	var/safe_until = INFINITY
	var/time_to_spare = INFINITY
	var/route_exposure = 0
	var/missed_locks = 0
	var/list/early_soul_hits

// 人形原生 Move 收到斜向输入时可能只移到其中一个正交格。分别规划两个子步，
// 每拍执行选定的一个方向，下一步从实际落点重新检查墙、角色和每一波预警。
/datum/z121_ai_fight/proc/evasion_passage(turf/from, turf/destination, allow_fire = FALSE, check_enemy = TRUE)
	return destination && (!check_enemy || is_searching() || destination != enemy.loc) && from.z121_fight_path_step(fighter, destination, null, TRUE, allow_fire)

/datum/z121_ai_fight/proc/evasion_step_interval(turf/from, direction)
	var/delay = fighter.cached_multiplicative_slowdown + turn_delay(from, direction)
	if(ISDIAGONALDIR(direction))
		delay *= 2
	return max(world.tick_lag, CEILING(delay, world.tick_lag))

// 从第一步的落点看能否再横切一格。两条合法路线分别比较，不跨墙角，
// 也不把第二步冷却结束前会被扫到的地格误作后续出口。
/datum/z121_ai_fight/proc/has_evasion_turn(turf/middle, entry_dir, ready_at)
	for(var/turn_angle in list(-90, 90))
		var/second_dir = turn(entry_dir, turn_angle)
		var/turf/landing = get_step(middle, second_dir)
		if(!evasion_passage(middle, landing) || !safe_chase_surface(landing) || warned_turfs[landing] < 0)
			continue
		var/leave_at = ready_at + evasion_step_interval(middle, second_dir)
		var/safe = TRUE
		for(var/impact in warning_impacts[landing])
			if(impact > ready_at - world.tick_lag && impact < leave_at + world.tick_lag)
				safe = FALSE
				break
		if(safe)
			return TRUE
	return FALSE

// 从候选格面向敌人，按顺势劈的原生偏移和旋转检查旁人。实际出手仍由原生攻击流程结算。
/datum/z121_ai_fight/proc/counter_lane_clear(turf/position, turf/target, list/intents)
	var/distance = get_dist(position, target)
	for(var/datum/intent/intent as anything in intents)
		if(range_penalty(intent, distance) || !attack_lane_clear(position, target, intent))
			continue
		var/datum/cleave_pattern/pattern = intent.cleave
		if(!pattern)
			return TRUE
		var/direction = get_dir(position, target)
		var/list/offsets = pattern.tile_offsets
		if(ISDIAGONALDIR(direction) && pattern.diagonal_offsets)
			offsets = pattern.diagonal_offsets
			direction = turn(direction, 45) // 斜向图形以东北为原点，只需正交旋转。
		var/turf/base = pattern.user_relative ? position : target
		var/list/tiles = list()
		for(var/list/offset as anything in offsets)
			var/list/delta = pattern.respect_dir ? pattern.rotate_offset(offset[1], offset[2], direction) : offset
			var/turf/tile = locate(base.x + delta[1], base.y + delta[2], base.z)
			if(tile && !tile.density)
				tiles += tile
		if(cleave_safe(pattern, enemy, tiles))
			return TRUE
	return FALSE

// 每个节点是在某格两次命中之间停留的机会。较早就绪的路线可以安全等到该窗口内任意时刻。
/datum/z121_ai_fight/proc/escape_step()
	var/turf/origin = get_turf(fighter)
	escape_budget_limited = FALSE
	cover_event = null
	cover_tile = null
	if(uses_full_rest_tactics())
		return spell_cover_step()
	if(burning_tiles[origin] || fire_warnings[origin] || spell_fields[origin])
		var/turf/exit_step = timed_escape_step()
		if(exit_step)
			return exit_step
	else if(length(spell_threats))
		var/turf/covered_step = spell_cover_step()
		if(covered_step)
			return covered_step
		if(only_tracking_spells())
			return null
	var/const/search_radius = 8
	var/start_at = max(world.time, movement_ready_at())
	var/margin = world.tick_lag
	var/datum/path_minheap/frontier = new
	// g 是到达后最早能继续起步的绝对时间；首步可在当前移动冷却结束时直接执行。
	var/datum/PathNode/z121_evasion/start = new(origin, null, start_at, 0, 0)
	start.safe_until = max(start_at, warned_turfs[origin] - margin)
	frontier.Insert(start)
	var/list/reached = list()
	// 预警撤离仍以最早安全到达为先。多条路径共用同一首步时只复核一次冲刺线。
	var/list/charge_risk = length(observed_runs) ? list() : null
	var/turf/target = is_searching() ? null : get_turf(enemy)
	var/list/enemy_sight = target ? dview(combat_view(), target) : null
	var/preferred_range = target ? weapon_spacing() : 0
	var/target_lit = target && (!fighter.lighting_alpha || target.get_lumcount() > 0)
	var/list/counter_intents = list()
	var/obj/item/weapon = fighter.get_active_held_item()
	if(target && fighter.a_intent && !weapon?.obj_broken && !recovering_stamina && fighter.has_hand_for_held_index(fighter.active_hand_index, !!weapon) && !fighter.check_arm_grabbed(fighter.active_hand_index))
		var/reserve = defense_reserve(opening_time_left())
		for(var/datum/intent/intent as anything in fighter.possible_a_intents)
			if(usable_attack_intent(intent, weapon, check_cleave = FALSE) && can_spend_stamina(next_attack_cost(intent, weapon), reserve))
				counter_intents += intent
	var/best_arrival = INFINITY
	var/best_spare = -INFINITY
	var/best_score = -INFINITY
	var/turf/best_step
	var/turf/counter_step
	var/counter_spare = -INFINITY
	var/counter_score = -INFINITY
	var/best_fallback_margin = margin
	var/turf/later_step
	while(length(frontier.L))
		var/datum/PathNode/z121_evasion/current = frontier.Pop()
		if(current.g > best_arrival)
			break
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current.source, direction)
			if(!next || get_dist(origin, next) > search_radius || warned_turfs[next] < 0 || !evasion_passage(current.source, next) || !safe_chase_surface(next))
				continue
			var/step_interval = evasion_step_interval(current.source, direction)
			var/list/hits = warning_impacts[next]
			if(current == start && length(hits) && hits[1] > warned_turfs[origin])
				var/fallback_margin = hits[1] - (start_at + step_interval)
				if(fallback_margin > best_fallback_margin)
					best_fallback_margin = fallback_margin
					later_step = next
			var/arrive_at = current.g
			for(var/window in 1 to (length(hits) + 1))
				if(arrive_at > current.safe_until || arrive_at > best_arrival)
					break
				var/turf/first = current.first_step || (arrive_at > start_at ? origin : next)
				var/spare = min(current.time_to_spare, current.safe_until - arrive_at)
				if(window > length(hits))
					// 最后一波已结束；不必穿到整套范围以外才能安全落脚。
					var/score = footwork_score(next, current.source, enemy_sight, preferred_range) + spell_exit_bonus(first)
					if(charge_risk && first != origin)
						if(isnull(charge_risk[first]))
							charge_risk[first] = enters_charge_lane(origin, first)
						if(charge_risk[first])
							score -= 128
					if(has_evasion_turn(next, direction, arrive_at + step_interval))
						score += 8
					if(arrive_at < best_arrival)
						best_arrival = arrive_at
						best_spare = -INFINITY
						counter_step = null
						counter_spare = -INFINITY
					if(spare > best_spare || (spare == best_spare && score > best_score))
						best_spare = spare
						best_score = score
						best_step = first
					// 只在同样早的安全终点中记录可反击的一侧。使用实际攻击线，石柱、窗或中间的角色均能挡住长兵。
					if(length(counter_intents) && spare >= 2 * margin && (spare > counter_spare || (spare == counter_spare && score > counter_score)))
						var/separation = get_dist(next, target)
						if((next in enemy_sight) && (target_lit || separation <= fighter.see_in_dark) && counter_lane_clear(next, target, counter_intents))
							counter_step = first
							counter_spare = spare
							counter_score = score
					break
				var/ready_at = arrive_at + step_interval
				var/safe_until = hits[window] - margin
				if(ready_at <= safe_until)
					var/list/visited_windows = reached[next]
					if(!visited_windows)
						visited_windows = new /list(length(hits))
						reached[next] = visited_windows
					var/datum/PathNode/z121_evasion/known = visited_windows[window]
					if(!known || ready_at < known.g || (ready_at == known.g && spare > known.time_to_spare))
						if(!known)
							known = new(next, null, ready_at, 0, 0)
							visited_windows[window] = known
							frontier.Insert(known)
						else
							known.setp(null, ready_at, 0, 0)
							frontier.ReSort(known)
						known.safe_until = safe_until
						known.first_step = first
						known.time_to_spare = spare
				// 下一可进入时刻在本波结算之后，预留一个 tick 避开与命中同拍。
				arrive_at = max(arrive_at, hits[window] + margin)
	// 用本轮真正的最大余量作基准，避免逐格比较时累计牺牲时间。紧急撤离及无完整退路时照常处理。
	if(counter_step && counter_spare + margin >= best_spare && !charge_risk?[counter_step])
		return counter_step
	// 没有完整路线时，仍可先迈向确实有足够余量、能多争取时间的相邻格。
	if(best_step || later_step)
		return best_step || later_step
	if(length(spell_threats) && !burning_tiles[origin])
		var/turf/outward = escape_collapse(origin)
		if(outward)
			return outward
	// 没有完整退路时，已在火中仍可先离开实火。绝不为这种临时落点穿火。
	if(burning_tiles[origin])
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(origin, direction)
			if(!next || !fire_warnings[next] || other_unknown_warnings[next] || warning_impacts[next])
				continue
			if(evasion_passage(origin, next) && safe_chase_surface(next))
				recap_fire_difficulty("重叠预警")
				return next

// 只读取防御条件。调用 attempt_parry 或 attempt_dodge 试判会先扣除冷却。
/datum/z121_ai_fight/proc/defense_available()
	if(!fighter.cmode || fighter.stat || !(fighter.mobility_flags & MOBILITY_MOVE) || fighter.pulledby || fighter.pulling || HAS_TRAIT(fighter, TRAIT_NODEF))
		return FALSE
	if(fighter.channeling_spell?.blocks_defense_while_channeling || (is_charging() && fighter.used_intent?.tranged && !fighter.used_intent.tshield))
		return FALSE
	var/datum/status_effect/swingdelay/disrupt/rigid = fighter.has_status_effect(/datum/status_effect/swingdelay/disrupt)
	if(rigid && !rigid.is_disrupted())
		return FALSE
	return !fighter.has_status_effect(/datum/status_effect/debuff/exposed) && !fighter.has_status_effect(/datum/status_effect/debuff/vulnerable) && !fighter.has_status_effect(/datum/status_effect/debuff/riposted)

/datum/z121_ai_fight/proc/can_parry_incoming(datum/intent/incoming, check_at = world.time, mob/living/attacker = enemy)
	if(!fighter.mob_can_parry || (incoming && !incoming.parriable_intent) || HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || !fighter.can_see_cone(attacker))
		return FALSE
	if(!length(fighter.held_items))
		return FALSE
	if(istype(fighter.rmb_intent, /datum/rmb_intent/riposte))
		return TRUE
	return fighter.dualwield_twoswing || check_at >= fighter.last_parry + fighter.parrydelay

// 两种防御都可用时才比较自身装备。原生轻装检查含身甲、衬衣和裤子，预估不提前掷防御骰。
/datum/z121_ai_fight/proc/prefer_light_dodge(reserve)
	if(bind_window_zone && !bind_window_block && world.time <= bind_window_at)
		return FALSE
	if(!(fighter.mobility_flags & MOBILITY_STAND) || fighter.STASPD < 10 || !fighter.check_dodge_skill(check_trait = FALSE))
		return FALSE
	if(recovering_stamina || !can_spend_stamina(8, reserve) || istype(fighter.rmb_intent, /datum/rmb_intent/riposte))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
	// 已经取得交缠占优时优先用原生招架加成。无法招架的来招仍走独立闪避判断。
	if(!dummy_level && fighter.has_status_effect(/datum/status_effect/buff/weapon_binded) && bind_defense_skill() >= SKILL_LEVEL_JOURNEYMAN)
		return FALSE
	var/strong_parry = HAS_TRAIT(fighter, TRAIT_CIVILIZEDBARBARIAN) && fighter.get_skill_level(/datum/skill/combat/unarmed) >= SKILL_LEVEL_JOURNEYMAN
	for(var/obj/item/weapon in fighter.held_items)
		if(weapon.obj_broken || !weapon.can_parry)
			continue
		if(istype(weapon, /obj/item/rogueweapon/shield))
			return FALSE
		if(weapon.wdefense_dynamic >= 4 && weapon.associated_skill && fighter.get_skill_level(weapon.associated_skill) >= SKILL_LEVEL_JOURNEYMAN)
			strong_parry = TRUE
	return fighter.check_dodge_skill() || (fighter.max_dodge >= MAX_DODGE_START && (!strong_parry || fighter.STASPD >= 13))

/datum/z121_ai_fight/proc/can_dodge_incoming(datum/intent/incoming, require_open_space = FALSE)
	if(!fighter.mob_can_dodge || (incoming && !incoming.dodgeable_intent) || fighter.loc == enemy.loc || fighter.legcuffed || !fighter.check_armor_skill())
		return FALSE
	if(fighter.dodge_sanity || fighter.stamina >= fighter.max_stamina)
		return FALSE
	if(!enemy.dualwield_twoswing && world.time < fighter.last_dodge + fighter.dodgetime)
		return FALSE
	return !isnull(dodge_step(require_open_space = require_open_space))

// 不可架的可见起手允许提早走出武器距离。长柄武器内圈先向外挪一格。
/datum/z121_ai_fight/proc/step_before_unparriable(datum/intent/incoming)
	var/urgent = committed_threat()
	var/turf/origin = fighter.loc
	var/turf/target = enemy.loc
	var/distance = get_dist(origin, target)
	if(distance > incoming.reach || world.time < max(movement_ready_at(), special_recovery_until) || !can_walk_for_combat() || fighter.pulledby || moving || evading)
		return FALSE
	var/list/enemy_sight = dview(combat_view(), target)
	var/turf/best
	var/best_score = -INFINITY
	for(var/direction in GLOB.cardinals)
		var/turf/step = get_step(origin, direction)
		if(!step || !(step in enemy_sight) || !can_step(step))
			continue
		var/separation = get_dist(step, target)
		if(separation < distance || step == target || (!urgent && !can_open_distance(origin, step)))
			continue
		// 窄门可以先侧挪再出攻击范围，但不能为了侧挪停在另一个同样堵死的位置。
		if(separation == distance)
			var/exit_found = FALSE
			for(var/exit_dir in GLOB.cardinals)
				var/turf/onward = get_step(step, exit_dir)
				if(onward && get_dist(onward, target) > incoming.reach && (onward in enemy_sight) && step.z121_fight_path_step(fighter, onward, null))
					exit_found = TRUE
					break
			if(!exit_found)
				continue
		var/score = footwork_score(step, origin, enemy_sight, incoming.reach + 1)
		if(enters_charge_lane(origin, step))
			if(!urgent)
				continue
			score -= 30
		if(separation > incoming.reach)
			score += 100
		if(score > best_score)
			best = step
			best_score = score
	if(!best)
		return FALSE
	cancel_press()
	return move_one(best, purpose = "避开蓄力", urgent = urgent)

// 主动选闪要求侧后方均安全；只能闪避时一个安全出口就够。实际结算仍保留原生合法方向。
/datum/z121_ai_fight/proc/dodge_step(turf/native_step, require_open_space = FALSE)
	if(!pilot_can_act() || is_searching() || (native_step && !can_observe_enemy()))
		return native_step
	var/turf/origin = fighter.loc
	var/toward = get_dir(origin, enemy)
	toward &= (abs(origin.x - enemy.x) < abs(origin.y - enemy.y)) ? (NORTH|SOUTH) : (EAST|WEST)
	var/list/enemy_sight
	var/preferred_range
	var/turf/best = native_step
	var/best_score
	var/best_in_lane = FALSE
	if(native_step)
		var/native_dir = get_dir(origin, native_step)
		if(native_dir == toward || !(native_dir in GLOB.cardinals))
			return native_step
		enemy_sight = dview(combat_view(), enemy.loc)
		preferred_range = weapon_spacing()
		best_score = footwork_score(best, origin, enemy_sight, preferred_range)
		best_in_lane = enters_charge_lane(origin, best)
	else if(fighter.fixedeye && !require_open_space)
		var/turf/behind = get_step(origin, turn(fighter.dir, 180))
		if(fighter.check_dodge_turf(behind))
			return behind
	for(var/direction in GLOB.cardinals)
		if(direction == toward)
			continue
		var/turf/candidate = get_step(origin, direction)
		// 原生闪避仍逐格复核。预选防御时未知退路既不算空地，也不否决已确认的侧路。
		if(require_open_space && candidate && uses_pawn_vision() && !pawn_floor_seen(candidate) && !pawn_memory_edge(origin, candidate))
			if(known_trap_on(candidate) || warned_turfs[candidate] || burning_tiles[candidate] || stasis_tiles[candidate])
				return null
			continue
		if(!fighter.check_dodge_turf(candidate))
			if(require_open_space)
				return null
			continue
		if(candidate == best)
			continue
		if(!native_step)
			if(!require_open_space)
				return candidate
			best = candidate
			continue
		var/score = footwork_score(candidate, origin, enemy_sight, preferred_range)
		// 仍按原生可闪方向选格。所有出口都在冲刺线上时，保留其中最好的一个。
		var/in_lane = enters_charge_lane(origin, candidate)
		if(in_lane != best_in_lane ? !in_lane : score > best_score)
			best_score = score
			best_in_lane = in_lane
			best = candidate
	return best

/mob/living/carbon/human/check_dodge_turf(turf/destination)
	if(!..())
		return FALSE
	var/datum/z121_ai_fight/session = z121_combat_ai
	// 暂停和手动接管仍保留本场会话，但原生被动闪避不受代打路径缓存约束。
	if(!session || (session.player && !session.pilot_can_act()))
		return TRUE
	return !session.trap_blocks_step(loc, destination, live = TRUE) && session.can_step(destination) && session.safe_chase_surface(destination) && !session.blocking_fire(loc, destination)
