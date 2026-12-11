// _manage_grid 在起手时就锁定全部波次的地格。仅普通定时器驱动的
// 多波攻击能可靠外推命中时刻；单波蓄力技只认实际动作的结束或打断。
/datum/special_intent
	var/z121_wave_start
	var/z121_recap_started_at
	var/list/z121_recap_waves
	var/datum/z121_fight_wave/z121_resolving_wave
	/// 后续波由定时器另起。记录真正绘制后安排的命中时间，避免与理想时间重复计算。
	var/list/z121_drawn_impacts

// 将本波凭据随原生回调传递。两波命中相同一格或计时器积压时仍可分辨。
/datum/special_intent/_delay(list/turfs, newdelay)
	if(cancelled)
		return
	var/datum/z121_fight_wave/wave = z121_recap_waves?[newdelay || 0]
	if(use_doafter && !is_doing)
		if(succeeded || _try_doafter())
			z121_resolve_wave(turfs, wave)
		else if(wave)
			wave.cancelled = TRUE
			wave.resolved = TRUE
	else
		addtimer(CALLBACK(src, PROC_REF(z121_resolve_wave), turfs, wave), delay)

/datum/special_intent/proc/z121_resolve_wave(list/turfs, datum/z121_fight_wave/wave)
	var/datum/z121_fight_wave/previous = z121_resolving_wave
	z121_resolving_wave = wave
	post_delay(turfs)
	z121_resolving_wave = previous
	if(wave)
		wave.cancelled = cancelled
		wave.resolved = TRUE

/datum/special_intent/proc/z121_wave_elapsed(started_at, wave)
	if(z121_wave_start == started_at && z121_drawn_impacts)
		z121_drawn_impacts[wave] = 0

/datum/z121_ai_fight
	var/list/observed_wave_starts

// 真正看到锁定敌人的武器前摇后才辨认本次连招。换手发动第二个战技时保留第一套尚未落下的波次。
/datum/z121_ai_fight/proc/observe_sweep_warning(obj/effect/temp_visual/warning)
	var/obj/effect/temp_visual/special_intent/mark = warning
	if(!istype(mark))
		return
	var/datum/special_intent/special = mark.z121_special_ref?.resolve()
	if(!special || special.howner != enemy || special.cancelled || isnull(special.z121_wave_start))
		return
	if(special.use_doafter && (special.succeeded || length(special.affected_turfs) != 1))
		return
	if(observed_wave_starts?[mark.z121_special_ref] == special.z121_wave_start)
		return
	if(!z121_fight_enemy_visible(fighter, enemy))
		return
	LAZYSET(observed_wave_starts, mark.z121_special_ref, special.z121_wave_start)

/datum/z121_ai_fight/proc/mark_remaining_sweep()
	for(var/datum/weakref/source_ref as anything in observed_wave_starts)
		var/datum/special_intent/special = source_ref.resolve()
		var/started_at = observed_wave_starts[source_ref]
		var/pending = FALSE
		if(special && !special.cancelled && special.howner == enemy && special.z121_wave_start == started_at && !(special.use_doafter && special.succeeded))
			for(var/wave_delay in special.affected_turfs)
				var/impact_at = -1
				if(!special.use_doafter)
					var/drawn_hit = special.z121_drawn_impacts?[wave_delay]
					if(!isnull(drawn_hit))
						if(!drawn_hit)
							continue
						if(world.time <= drawn_hit)
							impact_at = drawn_hit
					else
						var/draw_at = started_at + max(world.tick_lag, CEILING(wave_delay, world.tick_lag))
						// 定时器晚于预期尚未画出这一波时，不能提前把这片区域当成已结算。
						if(world.time <= draw_at)
							impact_at = draw_at + max(world.tick_lag, CEILING(special.delay, world.tick_lag))
				pending = TRUE
				// 复用施放时的地格，施招者后来移动或转身不会改变这次范围。
				for(var/turf/tile as anything in special.affected_turfs[wave_delay])
					record_warning(tile, impact_at)
					if(tile == fighter.loc)
						var/datum/z121_fight_wave/wave = special.z121_recap_waves?[wave_delay]
						if(wave && wave_history[wave])
							waves_here |= wave
		if(!pending)
			LAZYREMOVE(observed_wave_starts, source_ref)
