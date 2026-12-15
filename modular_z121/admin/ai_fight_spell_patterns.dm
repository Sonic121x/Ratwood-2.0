// 灾变的地面标记只留 8 拍，真正的落地还要经过原生蓄势和 4 拍飞行。
// 只关联这次施法新建的格子，剑刃风暴使用的是同一外观的 fadein 子类。
/datum/action/cooldown/spell/cataclysm/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, area_of_effect, /obj/effect/temp_visual/telegraph/blade_storm)
	. = ..()
	z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, delay + 4, exempts_caster = TRUE, guardable = TRUE))

/datum/action/cooldown/spell/cataclysm/do_hammer_throw(mob/living/carbon/human/user, obj/item/weapon, turf/dest, final_damage, def_zone, empowered)
	if(QDELETED(user) || user.stat == DEAD)
		var/datum/z121_fight_wave/wave = z121_take_impact(dest)
		wave?.z121_cancel_impact()
	return ..()

/datum/action/cooldown/spell/cataclysm/do_hammer_impact(mob/living/carbon/human/user, obj/item/weapon, turf/dest, final_damage, def_zone, empowered, obj/effect/temp_visual/cataclysm_boulder/boulder)
	var/datum/z121_fight_wave/wave = z121_take_impact(dest)
	var/list/watched = wave?.z121_watch_impact(dest, area_of_effect)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/grasp_of_psydon/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, area_of_effect, /obj/effect/temp_visual/grasp_telegraph)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, telegraph_delay, exempts_caster = TRUE, guardable = TRUE))

/obj/effect/temp_visual/grasp_telegraph/z121_get_warning_radius(mob/living/viewer)
	if(viewer && z121_recap_wave?.caster?.resolve() == viewer)
		return null
	return ..()

/datum/action/cooldown/spell/grasp_of_psydon/resolve_grasp(mob/living/carbon/human/H, turf/center, empowered = FALSE)
	var/datum/z121_fight_wave/wave = z121_take_impact(center)
	if(QDELETED(H) || H.stat == DEAD)
		wave?.z121_cancel_impact()
		return ..()
	var/list/watched = wave?.z121_watch_impact(center, area_of_effect)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/thornfall/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 1, /obj/effect/temp_visual/telegraph/thornfall)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, fall_delay, antimagic = FALSE, exempts_caster = TRUE, guardable = TRUE))

/datum/action/cooldown/spell/thornfall/resolve_thornfall(mob/living/carbon/human/H, obj/item/bow, list/affected_turfs, final_damage, def_zone, empowered)
	// 首格不一定是中心。原生拒绝实心中心，故本次格子列表必定包含施放点。
	var/datum/z121_fight_wave/wave
	for(var/datum/z121_fight_wave/pending as anything in z121_pending_impacts)
		if(!(z121_pending_impacts[pending] in affected_turfs))
			continue
		wave = z121_take_impact(z121_pending_impacts[pending], pending)
		break
	if(QDELETED(H) || H.stat == DEAD)
		wave?.z121_cancel_impact()
		return ..()
	var/list/watched
	for(var/turf/tile as anything in affected_turfs)
		for(var/mob/living/carbon/human/body in tile)
			if(wave?.watch_spell_hit(body))
				LAZYADD(watched, body)
	. = ..()
	wave?.z121_finish_impact(watched)

// 隔空击的三种形状共用预警，首格均为起点，均在 2 拍后结算。
/datum/action/cooldown/spell/air_strike/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, 2, /obj/effect/temp_visual/telegraph/air_strike)
	. = ..()
	if(.)
		z121_queue_impact(marks.center, z121_mark_spell_delay(marks.created(), name, owner, 2, antimagic = FALSE, exempts_caster = TRUE, guardable = TRUE))

/datum/action/cooldown/spell/air_strike/proc/z121_air_impact(mob/living/caster, turf/origin)
	var/datum/z121_fight_wave/wave = z121_take_impact(origin)
	if(QDELETED(caster) || caster.stat == DEAD)
		wave?.z121_cancel_impact()
		return
	return wave

/datum/action/cooldown/spell/air_strike/resolve_cut_strike(mob/living/carbon/human/H, obj/item/weapon, empowered, list/affected_turfs, damage, def_zone, facing)
	var/datum/z121_fight_wave/wave = z121_air_impact(H, affected_turfs[1])
	var/list/watched = wave?.z121_watch_impact(affected_turfs[1], 1)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/air_strike/resolve_stab_strike(mob/living/carbon/human/H, obj/item/weapon, empowered, list/affected_turfs, damage, def_zone, facing)
	var/datum/z121_fight_wave/wave = z121_air_impact(H, affected_turfs[1])
	var/list/watched = wave?.z121_watch_impact(affected_turfs[1], 2)
	. = ..()
	wave?.z121_finish_impact(watched)

/datum/action/cooldown/spell/air_strike/resolve_blunt_strike(mob/living/carbon/human/H, obj/item/weapon, empowered, turf/origin, damage, def_zone)
	var/datum/z121_fight_wave/wave = z121_air_impact(H, origin)
	var/list/watched = wave?.z121_watch_impact(origin)
	. = ..()
	wave?.z121_finish_impact(watched)

// 原生普赛顿之拳在 cast 内部直接睡眠。等它同步画完后再取本次新增的标记，
// 保留施放起点，不按同图标的隔空击计时，也不把相邻同时施放的预警重复认领。
/datum/action/cooldown/spell/fist_of_psydon/cast(atom/cast_on)
	var/datum/z121_spell_marks/marks = new(cast_on, area_of_effect, /obj/effect/temp_visual/telegraph/air_strike)
	var/datum/z121_fight_wave/wave = new(name, owner, world.time, null, world.time + telegraph_delay)
	wave.z121_exempts_caster = TRUE
	wave.z121_guardable = TRUE
	z121_queue_impact(marks.center, wave)
	INVOKE_ASYNC(marks, TYPE_PROC_REF(/datum/z121_spell_marks, bind_fist), wave)
	. = ..()
	z121_take_impact(marks.center, wave)
	if(!.)
		wave.z121_cancel_impact()
	wave.z121_end_direct_hits()

/datum/z121_spell_marks/proc/bind_fist(datum/z121_fight_wave/wave)
	sleep(0)
	if(wave.resolved)
		return
	var/list/claimed = list()
	for(var/obj/effect/temp_visual/mark as anything in created())
		if(!mark.z121_recap_wave && !(mark.loc in claimed))
			claimed += mark.loc
			wave.z121_bind_spell_marker(mark)

// 两种没有独立命中回调的法术，只从本轮偏转判定通过到同步攻击结束监听受击。
// 检查通过本身不能证明受击，原生护位仍可能拦下后面的奥术打击。
/datum/z121_fight_wave
	var/list/z121_direct_hits

/datum/z121_fight_wave/proc/z121_watch_direct_hit(mob/living/victim)
	if(!resolved && !(victim in z121_direct_hits) && watch_spell_hit(victim))
		LAZYADD(z121_direct_hits, victim)

/datum/z121_fight_wave/proc/z121_end_direct_hits()
	z121_finish_impact(z121_direct_hits)
	z121_direct_hits = null

/datum/action/cooldown/spell/fist_of_psydon/spell_guard_check(mob/living/target, no_message = FALSE, mob/living/attacker, punish_caster)
	. = ..()
	if(!. && target?.z121_combat_ai)
		for(var/datum/z121_fight_wave/wave as anything in z121_pending_impacts)
			wave.z121_watch_direct_hit(target)
			break

// 原生每次施放都会分配独立的标记列表，随后在同一个列表里增删。
// 按列表实例区分并发施放，绝不按施法者、图标或附近格子猜测归属。
/datum/z121_spell_pattern
	var/list/markers
	var/list/waves = list()
	var/list/bands
	var/turf/last_origin
	var/last_facing
	var/tile_count
	var/next_band = 1
	var/resolving = FALSE

/datum/action/cooldown/spell
	var/list/z121_drawings

/datum/action/cooldown/spell/proc/z121_drawing(list/markers, create = FALSE)
	for(var/datum/z121_spell_pattern/pattern as anything in z121_drawings)
		if(pattern.markers == markers)
			return pattern
	if(!create)
		return
	var/datum/z121_spell_pattern/added = new
	added.markers = markers
	LAZYADD(z121_drawings, added)
	return added

// 虚空光束按 2 拍的原生检查间隔向上取整。施法者转向或移动只换覆盖线，
// 沿用首次绘制的时刻，不查询锁定目标、鼠标位置或未来方向。
/datum/action/cooldown/spell/void_beam
	var/datum/z121_fight_wave/z121_firing_beam

/datum/action/cooldown/spell/void_beam/redraw_warnings(list/turf/line, list/warnings)
	. = ..()
	var/datum/z121_spell_pattern/pattern = z121_drawing(warnings, TRUE)
	var/datum/z121_fight_wave/wave
	if(!length(pattern.waves))
		wave = new(name, owner, world.time, null, world.time + CEILING(beam_delay, 2))
		wave.z121_guardable = TRUE
		wave.z121_blocked_by_antimagic = TRUE
		wave.z121_cover_rule = "beam"
		pattern.waves += wave
	else
		wave = pattern.waves[1]
	wave.z121_origin = length(line) ? line[1] : null
	wave.z121_redraw++
	for(var/obj/effect/temp_visual/mark as anything in warnings)
		wave.z121_bind_spell_marker(mark)

// finish_windup 同时是中断清理入口和同步光束结算前的最后一个入口。
/datum/action/cooldown/spell/void_beam/finish_windup(mob/living/carbon/human/H, list/warnings)
	var/datum/z121_spell_pattern/pattern = z121_drawing(warnings)
	if(pattern)
		LAZYREMOVE(z121_drawings, pattern)
		z121_firing_beam = pattern.waves[1]
		if(QDELETED(H) || (H.stat != CONSCIOUS && world.time < z121_firing_beam.expected_at))
			z121_firing_beam.z121_cancel_impact()
	return ..()

/datum/action/cooldown/spell/void_beam/spell_guard_check(mob/living/target, no_message = FALSE, mob/living/attacker, punish_caster)
	. = ..()
	if(!. && target?.z121_combat_ai)
		z121_firing_beam?.z121_watch_direct_hit(target)

/datum/action/cooldown/spell/void_beam/windup_and_fire(mob/living/carbon/human/H, atom/target)
	. = ..()
	z121_firing_beam?.z121_end_direct_hits()
	z121_firing_beam = null

// 共用图形打击的所有子类。原生 windup_and_strike 使用 round 计蓄势轮数，
// execute_hits 的额外落地延迟则以 redraw_interval 递增到达到阈值为止。
/datum/action/cooldown/spell/telegraphed_strike/proc/z121_start_pattern(datum/z121_spell_pattern/pattern, mob/living/caster, list/offs)
	var/delay = max(1, round(windup_time / redraw_interval)) * redraw_interval + CEILING(impact_delay, redraw_interval)
	pattern.tile_count = length(offs)
	// 同一拍结算的各段只记一次，无须为周身整圈的每格建立事件。
	pattern.bands = sweep_step > 0 ? get_sweep_bands() : list(offs)
	for(var/i in 1 to length(pattern.bands))
		var/deadline = world.time + delay + (i - 1) * sweep_step
		var/datum/z121_fight_wave/wave = new(name, caster, world.time, length(pattern.bands) > 1 ? i : null, deadline)
		wave.z121_exempts_caster = TRUE
		wave.z121_guardable = TRUE
		wave.z121_blocked_by_antimagic = blocked_by_antimagic
		pattern.waves += wave

/datum/action/cooldown/spell/telegraphed_strike/draw_offsets(mob/living/H, facing, list/indicator, list/offs)
	. = ..()
	var/datum/z121_spell_pattern/pattern = z121_drawing(indicator, TRUE)
	if(!length(pattern.waves))
		z121_start_pattern(pattern, H, offs)
	if(pattern.next_band > length(pattern.waves))
		return
	if(pattern.resolving && length(offs) < pattern.tile_count)
		// 原生每完成一段就用尚未结算的偏移重新画图。同步打击只在最后一格关闭。
		if(!sweep_step && length(offs))
			return
		var/datum/z121_fight_wave/done = pattern.waves[pattern.next_band]
		done.z121_finish_impact()
		pattern.next_band++
		if(!length(offs))
			return
	var/turf/origin = get_pattern_origin(H)
	if(!origin)
		return
	var/changed = pattern.last_origin != origin || pattern.last_facing != facing
	pattern.last_origin = origin
	pattern.last_facing = facing
	// 仅以原生实际保留的标记为准。多段沿偏移区分结算时间，挡墙后缺格不能改变波次。
	var/list/by_tile
	if(length(pattern.waves) > 1)
		by_tile = list()
		for(var/index in pattern.next_band to length(pattern.bands))
			var/datum/z121_fight_wave/band = pattern.waves[index]
			if(changed)
				band.z121_redraw++
			for(var/list/off as anything in pattern.bands[index])
				var/list/r = rotate_offset(off[1], off[2], facing)
				var/turf/tile = locate(origin.x + r[1], origin.y + r[2], origin.z)
				if(tile)
					by_tile[tile] = band
	else if(changed)
		var/datum/z121_fight_wave/single = pattern.waves[1]
		single.z121_redraw++
	for(var/obj/effect/temp_visual/mark as anything in indicator)
		var/datum/z121_fight_wave/wave = by_tile ? by_tile[mark.loc] : pattern.waves[1]
		if(wave && (changed || mark.z121_recap_wave != wave))
			wave.z121_bind_spell_marker(mark)

/datum/action/cooldown/spell/telegraphed_strike/execute_hits(mob/living/H, facing, list/indicator, atom/movable/visual)
	var/datum/z121_spell_pattern/pattern = z121_drawing(indicator)
	if(pattern)
		pattern.resolving = TRUE
	return ..()

/datum/action/cooldown/spell/telegraphed_strike/hit_turf(mob/living/H, turf/T, facing, deflected = FALSE)
	var/datum/z121_fight_wave/wave
	for(var/datum/z121_spell_pattern/pattern as anything in z121_drawings)
		if(!pattern.resolving || pattern.next_band > length(pattern.waves) || (sweep_step && pattern.next_band != band_index))
			continue
		if(wave)
			// 强制重置冷却使同段重叠时，无法唯一归属就不记受击。
			return ..()
		wave = pattern.waves[pattern.next_band]
	var/list/watched = wave?.z121_watch_impact(T)
	. = ..()
	wave?.z121_finish_impact(watched, FALSE)

/datum/action/cooldown/spell/telegraphed_strike/clear_indicators(list/indicator)
	var/datum/z121_spell_pattern/pattern = z121_drawing(indicator)
	if(pattern)
		LAZYREMOVE(z121_drawings, pattern)
		for(var/datum/z121_fight_wave/wave as anything in pattern.waves)
			if(!wave.resolved)
				wave.z121_cancel_impact()
	return ..()
