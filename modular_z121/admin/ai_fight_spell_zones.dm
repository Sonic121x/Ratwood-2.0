// 同一次持续施法只建一个凭据，迷雾边缘也能独立目击。不按施法者或法术名称合并。
/obj/effect/frozen_mist
	var/datum/z121_fight_wave/z121_recap_wave

/obj/effect/frozen_mist/Initialize(mapload, mob/living/summoner, datum/action/cooldown/spell/frozen_mist/spell_ref)
	. = ..()
	z121_recap_wave = new(initial(name), summoner, world.time, 1)
	z121_recap_wave.z121_blocked_by_antimagic = TRUE
	// 使用原生 QDEL_IN 的上限，逐秒处理提前结束时由 Destroy 当场放行。
	z121_recap_wave.z121_hold_until = world.time + (ticks_remaining + 1) * (1 SECONDS)
	for(var/obj/effect/temp_visual/frozen_mist_tile/mark as anything in mist_visuals)
		mark.z121_recap_wave = z121_recap_wave

/obj/effect/frozen_mist/Destroy()
	z121_recap_wave?.z121_finish_impact()
	return ..()

/obj/effect/blade_dance_zone
	var/datum/z121_fight_wave/z121_recap_wave

/obj/effect/blade_dance_zone/Initialize(mapload, mob/living/carbon/human/summoner, datum/action/cooldown/spell/blade_dance/spell_ref)
	. = ..()
	z121_recap_wave = new(initial(name), summoner, world.time, 1)
	z121_recap_wave.z121_blocked_by_antimagic = TRUE
	// 旋转的匕首在 vis_contents 中，不会在脚下生成独立的预警物件。这里只唤醒视野复查。
	for(var/mob/living/carbon/human/body in range(effect_radius, src))
		if(body != summoner)
			body.z121_combat_ai?.queue_warning_scan()

/obj/effect/blade_dance_zone/Destroy()
	z121_recap_wave?.z121_finish_impact()
	return ..()

// 每次结算只在原生调用栈内收集奥术打击回执，区域消散时才关闭整次施法。
/obj/effect/frozen_mist/process(delta_time)
	var/datum/z121_fight_wave/wave = z121_recap_wave
	var/list/watched
	if(ticks_remaining > 0)
		watched = wave?.z121_watch_impact(get_turf(src), effect_radius)
	. = ..()
	wave?.z121_finish_impact(watched, FALSE)

/obj/effect/blade_dance_zone/process(delta_time)
	var/datum/z121_fight_wave/wave = z121_recap_wave
	var/list/watched
	if(ticks_remaining > 0)
		watched = wave?.z121_watch_impact(get_turf(src), effect_radius)
	. = ..()
	wave?.z121_finish_impact(watched, FALSE)

// 闪现与攻击共用法印外观。只有 warn() 绘制的本波地格拥有施法凭据。
/obj/effect/z121_lich_warning
	var/datum/weakref/z121_lich_cast_ref

// 同一次扇形齐射的所有箭共用命中名单。不能为预测调用会消耗护盾或改写名单的 resolve_impact。
/obj/projectile/magic/arcane_barrage/z121_lich/proc/z121_can_threaten(mob/living/body)
	return controller?.can_hit(body) && !(body in struck) && !HAS_TRAIT(body, TRAIT_ANTIMAGIC)

/datum/z121_lich_cast/proc/z121_can_threaten(mob/living/carbon/human/body)
	if(!controller?.can_hit(body) || (body in struck))
		return FALSE
	if(istype(src, /datum/z121_lich_cast/rain))
		return !HAS_TRAIT(body, TRAIT_NOFIRE) && !HAS_TRAIT(body, TRAIT_RESISTHEAT)
	if(istype(src, /datum/z121_lich_cast/lightning))
		if(HAS_TRAIT(body, TRAIT_SHOCKIMMUNE))
			return FALSE
		return (body.gloves ? body.gloves.siemens_coefficient : 1) * body.physiology.siemens_coeff * body.dna.species.siemens_coeff > 0
	return TRUE

/datum/z121_ai_fight
	/// 同一片法术只监听一个可见物件，防止大范围标记同时消失时重复唤醒。
	var/list/observed_spell_zones

/datum/z121_ai_fight/proc/clear_spell_zones()
	for(var/datum/z121_fight_wave/wave as anything in observed_spell_zones)
		UnregisterSignal(observed_spell_zones[wave], list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED))
	observed_spell_zones = null

/datum/z121_ai_fight/proc/spell_zone_changed(atom/movable/source)
	SIGNAL_HANDLER
	queue_warning_scan()

/datum/z121_ai_fight/proc/observe_spell_zones(list/visible, list/zones)
	if(!length(zones) && !length(observed_spell_zones))
		return
	// anti_magic_check 会通知装备并可能扣除次数，规划只检查确定免疫。
	if(HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
		clear_spell_zones()
		return
	var/list/current
	for(var/obj/effect/frozen_mist/mist in zones)
		var/datum/z121_fight_wave/wave = mist.z121_recap_wave
		if(!wave || wave.resolved || !spell_visible(mist, visible))
			continue
		LAZYSET(current, wave, mist)
		for(var/turf/tile in range(mist.effect_radius, mist.loc))
			note_spell_hazard(wave, tile, -1, "持续")
	// 中心不可见时只记亲眼看见的雾格，不能从边缘读取隐藏的中心位置。
	for(var/obj/effect/temp_visual/frozen_mist_tile/mark in zones)
		var/datum/z121_fight_wave/wave = mark.z121_recap_wave
		if(!wave || wave.resolved || istype(current?[wave], /obj/effect/frozen_mist) || !spell_visible(mark, visible))
			continue
		if(!current?[wave])
			LAZYSET(current, wave, mark)
		note_spell_hazard(wave, mark.loc, -1, "持续")
	for(var/obj/effect/blade_dance_zone/blades in zones)
		var/datum/z121_fight_wave/wave = blades.z121_recap_wave
		if(!wave || wave.resolved || blades.caster == fighter || !spell_visible(blades, visible))
			continue
		LAZYSET(current, wave, blades)
		for(var/turf/tile in range(blades.effect_radius, blades.loc))
			if(tile != blades.loc)
				note_spell_hazard(wave, tile, -1, "剑舞")
	var/list/harmless
	for(var/obj/effect/z121_lich_warning/mark in zones)
		if(!mark.z121_lich_cast_ref || !spell_visible(mark, visible))
			continue
		var/datum/z121_lich_cast/cast = mark.z121_lich_cast_ref.resolve()
		var/datum/z121_fight_wave/wave = cast?.z121_recap_wave
		if(!wave || wave.cancelled || wave.resolved || harmless?[wave])
			continue
		if(!current?[wave])
			if(!cast.z121_can_threaten(fighter))
				LAZYSET(harmless, wave, TRUE)
				var/datum/z121_spell_sighting/event = spell_sightings[wave]
				if(event)
					event.tiles.Cut()
				continue
			LAZYSET(current, wave, mark)
		// 控制器可能迟于 due 推进。仍看得见的本波法印要等实际 release 才可通行。
		var/impact_at = wave.expected_at < world.time ? -1 : wave.expected_at
		note_spell_hazard(wave, mark.loc, impact_at, cast.waves > 1 ? "连续" : "延迟")
	for(var/datum/z121_fight_wave/wave as anything in observed_spell_zones)
		if(current?[wave] != observed_spell_zones[wave])
			UnregisterSignal(observed_spell_zones[wave], list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED))
	for(var/datum/z121_fight_wave/wave as anything in current)
		var/atom/movable/zone = current[wave]
		if(observed_spell_zones?[wave] == zone)
			continue
		RegisterSignal(zone, COMSIG_QDELETING, PROC_REF(spell_zone_changed))
		if(istype(zone, /obj/effect/blade_dance_zone))
			RegisterSignal(zone, COMSIG_MOVABLE_MOVED, PROC_REF(spell_zone_changed))
	observed_spell_zones = current
