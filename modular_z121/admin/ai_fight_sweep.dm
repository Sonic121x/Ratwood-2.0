// _manage_grid 起手时锁定整套地格。每波实际结算后再过一拍，方可重入。
/datum/z121_fight_wave
	var/drawn_at
	var/settled_at
	var/datum/weakref/pilot
	var/pilot_vision_revision

/datum/special_intent
	var/z121_wave_start
	var/z121_recap_started_at
	var/list/z121_recap_waves
	var/datum/z121_fight_wave/z121_resolving_wave

// 首次辨认连段时后续格可能还没绘制。按施放、波次复用同一凭据，绘制和结算只补实测时间。
/datum/special_intent/proc/z121_wave_for_offset(offset)
	var/datum/z121_fight_wave/wave = z121_recap_waves[offset]
	if(!wave)
		var/ordinal = 1
		for(var/earlier in affected_turfs)
			if(earlier < offset && length(affected_turfs[earlier]))
				ordinal++
		wave = new(name, howner, z121_recap_started_at, ordinal)
		if(offset)
			var/datum/z121_fight_wave/first = z121_recap_waves[0]
			wave.pilot = first?.pilot
			wave.pilot_vision_revision = first?.pilot_vision_revision
		else
			var/datum/z121_ai_fight/session = howner?.z121_combat_ai
			if(session && session.started_special == src && session.cast_pending && session.unhit_cast == src)
				wave.pilot = WEAKREF(session)
				wave.pilot_vision_revision = session.vision_revision
			else if(session?.player && session.started_special == src)
				// 玩家手动再次使用同一件武器，旧会话不能记录、打断或取消本次战技。
				session.started_special = null
				session.unhit_cast = null
				session.consuming_feint_special = null
		z121_recap_waves[offset] = wave
	return wave

// 将本波凭据随原生回调传递。两波命中相同一格或计时器积压时仍可分辨。
/datum/special_intent/_delay(list/turfs, newdelay)
	if(cancelled)
		return
	var/offset = newdelay || 0
	var/datum/z121_fight_wave/wave = z121_recap_waves?[offset]
	if(use_doafter && !is_doing)
		if(succeeded || _try_doafter())
			z121_resolve_wave(turfs, wave, offset)
		else
			z121_cancel_pending_waves()
	else
		addtimer(CALLBACK(src, PROC_REF(z121_resolve_wave), turfs, wave, offset), delay)

/datum/special_intent/proc/z121_cancel_pending_waves()
	var/datum/z121_fight_wave/first = z121_recap_waves?[0]
	var/datum/z121_ai_fight/session = first?.pilot?.resolve()
	session?.interrupt_stationary_cast(src)
	for(var/pending_offset in z121_recap_waves)
		var/datum/z121_fight_wave/pending = z121_recap_waves[pending_offset]
		if(!pending.resolved)
			pending.cancelled = TRUE
			pending.resolved = TRUE

// 只撤销本会话亲自发动且尚有攻击待结算的战技。后续波可能还没有画预警，
// 普通链枷和藤蔓则先在地格圈定受击者，稍后才真正打出第二阶段的效果。
/datum/z121_ai_fight/proc/cancel_unseen_cast()
	var/datum/special_intent/special = started_special
	if(!special || special.cancelled || special.howner != fighter)
		return FALSE
	var/datum/z121_fight_wave/first = special.z121_recap_waves?[0]
	if(first?.pilot?.resolve() != src)
		return FALSE
	for(var/offset in special.affected_turfs)
		var/datum/z121_fight_wave/wave = special.z121_recap_waves[offset]
		if(!length(special.affected_turfs[offset]))
			continue
		if(wave && (wave.resolved || wave == special.z121_resolving_wave) && !length(wave.pending_victims))
			continue
		special.cancelled = TRUE
		special.z121_cancel_pending_waves()
		return TRUE
	return FALSE

// 弱引用随本次施放建立。换身、换会话或同一件装备再次发动时，旧回调不能认领新目标。
/datum/special_intent/proc/z121_cast_session(datum/z121_fight_wave/wave)
	var/datum/z121_ai_fight/session = wave.pilot.resolve()
	if(!cancelled && session && session.started_special == src && session.fighter == howner && wave.caster?.resolve() == howner && session.vision_revision == wave.pilot_vision_revision && session.validate(committed = TRUE))
		return session

/datum/special_intent/proc/z121_resolve_wave(list/turfs, datum/z121_fight_wave/wave, offset)
	var/datum/z121_ai_fight/session
	var/check_slow = FALSE
	if(wave?.pilot)
		if(z121_recap_waves?[offset] != wave || wave.resolved)
			return
		session = z121_cast_session(wave)
		if(!session || !session.cast_area_clear(turfs, wave))
			cancelled = TRUE
			z121_cancel_pending_waves()
			return
		session.observe_stationary_impact(turfs)
		// 环扫直接改变移动速度。只核对本波前后新出现的减速，不读取剩余时间，也不改变追击窗口。
		if(session.stationary_cast_state && (istype(src, /datum/special_intent/greatsword_swing) || istype(src, /datum/special_intent/greatflail_swing)))
			check_slow = (session.enemy.loc in turfs) && !session.enemy.has_movespeed_modifier(MOVESPEED_ID_LIVING_SLOWDOWN_STATUS)
	var/datum/z121_fight_wave/previous = z121_resolving_wave
	z121_resolving_wave = wave
	if(wave?.pilot && istype(src, /datum/special_intent/flail_sweep))
		var/datum/special_intent/flail_sweep/sweep = src
		sweep.z121_queue_flail_hit(turfs, wave)
	else
		post_delay(turfs)
		if(wave?.pilot && istype(src, /datum/special_intent/martyr_dendor_vine_reap))
			var/datum/special_intent/martyr_dendor_vine_reap/vines = src
			for(var/mob/living/victim as anything in vines.entangled_targets)
				if(!QDELETED(victim))
					wave.queue_recipient(victim)
					// 倒地目标也会被藤蔓标记。站立目标的武器伤害回执已按本波去重。
					wave.record_area_impact(session, victim)
	z121_resolving_wave = previous
	if(wave)
		wave.cancelled = cancelled
		wave.resolved = TRUE
		if(!cancelled)
			wave.settled_at = world.time
			if(!QDELETED(session) && session.started_special == src && z121_recap_waves?[offset] == wave)
				if(check_slow && session.can_observe_enemy() && session.enemy.has_movespeed_modifier(MOVESPEED_ID_LIVING_SLOWDOWN_STATUS))
					session.confirm_stationary_control()
				session.finish_stationary_wave(src)
			if(length(affected_turfs) > 1 && length(turfs) && z121_recap_waves?[offset] == wave)
				addtimer(CALLBACK(src, PROC_REF(z121_wave_elapsed), wave, offset), world.tick_lag)

// 与原生 apply_hit 使用相同的受击者集合，包括格内载具中的角色。只撤销余波，不返还资源。
/datum/z121_ai_fight/proc/cast_area_clear(list/turfs, datum/z121_fight_wave/wave)
	var/list/others = !duel && opponent_count() > 1 ? list() : null
	for(var/turf/tile in turfs)
		if(!special_tile_safe(tile, others))
			recap_casts_stopped++
			return FALSE
	wave.area_victims = list()
	if(get_turf(enemy) in turfs)
		wave.area_victims += WEAKREF(enemy)
		// 已发动的波次仍可施加控制、损耗普通护甲，不能以当前免伤替代原生结算。
		if(spell_direct_protected(enemy))
			spell_tally["战技波次覆盖受保护目标"]++
			clear_turn_cache()
	for(var/mob/living/other as anything in others)
		wave.area_victims += WEAKREF(other)
	group_wave_coverage(wave)
	return TRUE

// 普通链枷先在本波圈定目标，0.1 秒后才调用 apply_effect。只给代打的延迟回调附带原波次，
// 沿用原生命中格、站姿、计数和效果；玩家手动施放仍完整经过 post_delay。
/datum/special_intent/flail_sweep/proc/z121_queue_flail_hit(list/turfs, datum/z121_fight_wave/wave)
	for(var/turf/tile in turfs)
		var/obj/effect/temp_visual/special_intent/fx = new(tile, fade_delay)
		fx.icon = _icon
		fx.icon_state = post_icon_state
		for(var/mob/living/victim in get_hearers_in_view(0, tile))
			if(victim != howner && victim.stat != DEAD && (victim.mobility_flags & MOBILITY_STAND) && wave.queue_recipient(victim))
				victim_count++
				addtimer(CALLBACK(src, PROC_REF(z121_finish_flail_hit), victim, wave), 0.1 SECONDS)

/datum/special_intent/flail_sweep/proc/z121_finish_flail_hit(mob/living/victim, datum/z121_fight_wave/wave)
	if(z121_recap_waves?[0] != wave || !wave.take_recipient(victim))
		return
	var/datum/z121_ai_fight/session = z121_cast_session(wave)
	if(!session || !session.area_enemy(victim))
		return
	z121_resolving_wave = wave
	apply_effect(victim)
	z121_resolving_wave = null

// 原生藤蔓延迟 1.5 秒后直接对受击者施加控制和伤害，不再经过地格结算。
/datum/special_intent/martyr_dendor_vine_reap/begin_entangle(mob/living/L)
	var/datum/z121_fight_wave/wave = z121_recap_waves?[0]
	if(wave?.pilot)
		if(!wave.take_recipient(L))
			return
		var/datum/z121_ai_fight/session = z121_cast_session(wave)
		if(!session || !session.area_enemy(L))
			return
		z121_resolving_wave = wave
		. = ..()
		z121_resolving_wave = null
		return
	return ..()

// 定时器只属于这次施放。原会话结束时已经解绑，下一场还需独立看到本次起手。
/datum/special_intent/proc/z121_wave_elapsed(datum/z121_fight_wave/wave, offset)
	if(!cancelled && z121_wave_start == wave.cast_at && z121_recap_waves?[offset] == wave && howner && wave.caster?.resolve() == howner)
		SEND_SIGNAL(src, COMSIG_Z121_WEAPON_TELEGRAPH, wave)

/datum/z121_ai_fight
	var/list/observed_wave_starts
	var/last_wave_repath_at
	var/datum/z121_fight_wave/special_reply_wave
	var/special_reply_grip
	var/pending_special_until

// 只有亲眼见到起手才估计这次点击锁定。定身、易伤和战技本身的冷却均不能阻止敌人普攻。
/datum/z121_ai_fight/proc/observe_special_start(datum/special_intent/special, datum/z121_fight_wave/wave)
	if(!wave || wave == special_reply_wave || wave.cast_at != world.time || special.howner != enemy || !can_observe_enemy())
		return
	reset_attack_rhythm()
	observe_new_attack()
	var/click_lock = special.z121_click_lock()
	if(click_lock <= world.tick_lag || !ishuman(enemy))
		return
	var/obj/item/rogueweapon/weapon = enemy.get_active_held_item()
	if(!special_reply_visible(weapon, wave))
		return
	special_reply_wave = wave
	special_reply_grip = current_grip(weapon)
	pending_special_until = wave.cast_at + click_lock

/datum/z121_ai_fight/proc/clear_special_reply()
	special_reply_wave = null
	special_reply_grip = null
	pending_special_until = null

// 同一件武器的下一次施放也会创建新的首波凭据，旧计时和后续波次不能延长窗口。
/datum/z121_ai_fight/proc/special_reply_visible(obj/item/rogueweapon/weapon, datum/z121_fight_wave/wave)
	if(!istype(weapon) || weapon.obj_broken || !weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, enemy)))
		return FALSE
	var/datum/special_intent/special = weapon.special
	return special && !special.cancelled && special.howner == enemy && special.iparent == weapon && special.z121_recap_waves?[0] == wave

/datum/z121_ai_fight/proc/special_reply_valid()
	var/obj/item/rogueweapon/weapon = enemy?.get_active_held_item()
	return special_reply_visible(weapon, special_reply_wave) && current_grip(weapon) == special_reply_grip

// 全部预警合并后或确实走到安全格后才登记。有后续波次时仍按本次施放的实际危险格选位置。
/datum/z121_ai_fight/proc/try_observed_special_reply()
	if(!pending_special_until)
		return FALSE
	if(world.time >= pending_special_until || world.time < enemy_opening_until || !can_observe_enemy() || !special_reply_valid())
		clear_special_reply()
		return FALSE
	if(warned_turfs[fighter.loc])
		return FALSE
	enemy_opening_until = pending_special_until
	pending_special_until = null
	record_counter_window()
	return TRUE

// 同时看到标记和施放者才跟踪连招。第三方只提供危险格，不为锁定目标增加反击窗口。
/datum/z121_ai_fight/proc/observe_sweep_warning(obj/effect/temp_visual/warning)
	var/obj/effect/temp_visual/special_intent/mark = warning
	if(!istype(mark))
		return
	var/datum/special_intent/special = mark.z121_special_ref?.resolve()
	if(!special || !special.howner || special.howner == fighter || special.cancelled || isnull(special.z121_wave_start))
		return
	var/datum/z121_fight_wave/first = special.z121_recap_waves?[0]
	if(!first || mark.z121_recap_wave?.cast_at != special.z121_wave_start || first.caster?.resolve() != special.howner)
		return
	if(observed_wave_starts?[mark.z121_special_ref] == first)
		return
	if(!isturf(special.howner.loc) || !sees(special.howner))
		return
	if(!observed_wave_starts?[mark.z121_special_ref])
		RegisterSignal(special, COMSIG_Z121_WEAPON_TELEGRAPH, PROC_REF(observed_wave_settled))
	LAZYSET(observed_wave_starts, mark.z121_special_ref, first)

/datum/z121_ai_fight/proc/observed_wave_settled(datum/special_intent/special, datum/z121_fight_wave/wave)
	SIGNAL_HANDLER
	if(observed_wave_starts?[WEAKREF(special)] == special.z121_recap_waves?[0])
		INVOKE_ASYNC(src, PROC_REF(check_sweep_wake), special, wave)

// 已绘制的波以它自己的定时器为准。斧击等首波 do_after 会阻塞后续绘制，
// 在动作真正完成以前，后续格仅标记有危险，不假定可以从两波之间穿过。
/datum/special_intent/proc/z121_pending_impact(offset, datum/z121_fight_wave/wave)
	if(!isnull(wave.drawn_at))
		return !isnull(wave.expected_at) && world.time <= wave.expected_at ? wave.expected_at : -1
	var/base_at = z121_wave_start
	if(use_doafter)
		var/datum/z121_fight_wave/first = z121_recap_waves?[0]
		base_at = first?.settled_at
		if(isnull(base_at))
			return -1
	var/draw_at = base_at + max(world.tick_lag, CEILING(offset, world.tick_lag))
	if(world.time > draw_at)
		return -1
	return draw_at + max(world.tick_lag, CEILING(delay, world.tick_lag))

/datum/z121_ai_fight/proc/mark_remaining_sweep()
	for(var/datum/weakref/source_ref as anything in observed_wave_starts)
		var/datum/special_intent/special = source_ref.resolve()
		var/datum/z121_fight_wave/first = observed_wave_starts[source_ref]
		var/pending = FALSE
		if(special && !special.cancelled && special.howner && first.caster?.resolve() == special.howner && special.z121_recap_waves?[0] == first && special.z121_wave_start == first.cast_at && !(special.use_doafter && special.succeeded && length(special.affected_turfs) == 1))
			for(var/wave_delay in special.affected_turfs)
				var/list/tiles = special.affected_turfs[wave_delay]
				if(!length(tiles))
					continue
				var/datum/z121_fight_wave/wave = special.z121_wave_for_offset(wave_delay)
				if(!isnull(wave.settled_at) && world.time > wave.settled_at)
					// 地格重新开放后立即重算路线，保留连续受阻时长。
					if(isnull(last_wave_repath_at) || wave.settled_at > last_wave_repath_at)
						last_wave_repath_at = wave.settled_at
						path = null
						repath_at = 0
						entry_wait_until = world.time
					continue
				var/impact_at = special.z121_pending_impact(wave_delay, wave)
				pending = TRUE
				// 复用施放时的地格，施招者后来移动或转身不会改变这次范围。
				for(var/turf/tile as anything in tiles)
					record_warning(tile, impact_at)
				see_recap_wave(wave, impact_at, (fighter.loc in tiles), predicted = TRUE)
		if(!pending)
			if(special)
				UnregisterSignal(special, COMSIG_Z121_WEAPON_TELEGRAPH)
			LAZYREMOVE(observed_wave_starts, source_ref)

// 结算只唤醒一次正常决策，不重置起手时观察到的反击时限。剩余波次、重叠法术及移动冷却照常生效。
/datum/z121_ai_fight/proc/check_sweep_wake(datum/special_intent/special, datum/z121_fight_wave/wave)
	if(QDELETED(src) || QDELETED(special) || special.cancelled || !special.howner || wave.caster?.resolve() != special.howner || special.z121_wave_start != wave.cast_at || observed_wave_starts?[WEAKREF(special)] != special.z121_recap_waves?[0])
		return
	if(uses_pawn_vision() && (special.howner != enemy || !pawn_wave_in_sight(wave)))
		return
	if(!session_valid() || !fighter.cmode)
		return
	observe_displacement()
	if(QDELETED(src) || is_blind(fighter) || react_to_warnings())
		return
	if(QDELETED(src) || busy || evading || moving || last_combat_turn_at == world.time || !validate() || !fighter.cmode)
		return
	turn_control_revision = control_revision
	busy = TRUE
	recap_wave_turns++
	take_turn("wave")
