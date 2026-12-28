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

// 闪现与攻击共用法印外观。只有攻击预警才拥有本波的施法凭据。
/obj/effect/z121_lich_warning
	var/datum/weakref/z121_lich_cast_ref

// 同一次扇形齐射的所有箭共用命中名单。不能为预测调用会消耗护盾或改写名单的 resolve_impact。
/obj/projectile/magic/arcane_barrage/z121_lich/proc/z121_can_threaten(mob/living/body)
	return controller?.can_hit(body) && !(body in struck) && !body.z121_has_spatial_barrier() && !HAS_TRAIT(body, TRAIT_ANTIMAGIC) && !HAS_TRAIT(body, TRAIT_NOFIRE) && !HAS_TRAIT(body, TRAIT_RESISTHEAT)

/datum/z121_lich_cast/proc/z121_can_threaten(mob/living/carbon/human/body)
	return !harmless && controller?.can_hit(body) && !(body in struck) && !body.z121_has_spatial_barrier() && damage_factor(body) > 0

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

// 共享图案的同调、命中闪光和系绳提示没有预警凭据。只将真正画出的危险格交给观察者。
// 施法者引用只用于排除本人及本人的同调，不提供施法目标、法力、视野外的落点或周围人员。
/datum/z121_fight_wave/chrono
	var/datum/weakref/wall_trigger

/datum/z121_fight_wave/chrono/New(mob/living/source, delay, title = "时空预警", mob/living/trigger)
	..(title, source, world.time, null, delay ? world.time + delay : null)
	z121_blocked_by_antimagic = TRUE
	if(trigger && trigger != source)
		wall_trigger = WEAKREF(trigger)

/datum/z121_fight_wave/chrono/proc/affects(mob/living/body)
	var/mob/living/source = caster?.resolve()
	var/mob/living/trigger = wall_trigger?.resolve()
	return body != source && body != trigger && !chrono_attuned(source, body) && (!trigger || !chrono_attuned(trigger, body))

/datum/z121_fight_wave/chrono/proc/wake_observers(turf/tile)
	for(var/mob/living/carbon/human/body in tile)
		var/datum/z121_ai_fight/session = body.z121_combat_ai
		if(session && !session.dummy_level)
			session.queue_warning_scan()

/obj/effect/time_fx/var/tmp/datum/z121_fight_wave/chrono/z121_time_wave
/obj/effect/time_field/var/tmp/datum/z121_fight_wave/chrono/z121_time_wave
/obj/structure/chrono_mine/var/tmp/datum/z121_fight_wave/chrono/z121_time_wave

// 与 time_clear 的阻挡条件一致。看不清中间格时返回未知，既不延伸危险区也不认作掩体。
/datum/z121_ai_fight/proc/time_line_blocked(turf/center, turf/tile, list/visible)
	if(get_dist(tile, center) <= 1)
		return FALSE
	for(var/turf/between in getline(center, tile))
		if(between == center || between == tile)
			continue
		if(!chase_tile_visible(between, visible))
			return null
		if(between.density)
			return TRUE
		for(var/obj/barrier in between)
			if(barrier.density && (barrier.opacity || istype(barrier, /obj/structure/time_wall) || istype(barrier, /obj/structure/mineral_door) || istype(barrier, /obj/structure/roguewindow)) && spell_visible(barrier, visible))
				return TRUE
	return FALSE

// 只有本人收到锁定提示且亲眼看到施法者时，才尝试在定身前离开射程或切断视线。
/datum/z121_ai_fight/proc/notice_time_freeze(mob/living/source, delay)
	if(dummy_level || !has_control() || !group_can_see(source))
		return
	var/datum/z121_fight_wave/chrono/wave = new(source, delay, "时间停滞")
	wave.z121_cover_rule = "freeze"
	note_spell_hazard(wave, fighter.loc, wave.expected_at, "延迟")
	queue_warning_scan()

/datum/z121_ai_fight/proc/time_freeze_cover(turf/from, turf/tile, list/visible)
	if(!from || !tile || from.z != tile.z)
		return FALSE
	var/datum/action/cooldown/spell/chrono/freeze/spell = /datum/action/cooldown/spell/chrono/freeze
	return get_dist(from, tile) > initial(spell.cast_range) || time_line_blocked(from, tile, visible)

// 区域边缘只证明该格有危险。只有中心本身可见时才按公开半径展开。
/datum/z121_ai_fight/proc/observe_time_area(datum/z121_fight_wave/chrono/wave, turf/center, radius, list/visible)
	for(var/turf/tile in RANGE_TURFS(radius, center))
		if(!chase_tile_visible(tile, visible))
			continue
		var/blocked = time_line_blocked(center, tile, visible)
		if(!isnull(blocked) && !blocked)
			note_spell_hazard(wave, tile, -1, "持续", center)

/datum/z121_ai_fight/proc/observe_spell_zones(list/visible, list/zones)
	if(!length(zones) && !length(observed_spell_zones))
		return
	// anti_magic_check 会通知装备并可能扣除次数，规划只检查确定免疫。
	if(HAS_TRAIT(fighter, TRAIT_ANTIMAGIC))
		clear_spell_zones()
		// 追缉战的引力坍缩在伤害被抵抗后仍会拉动角色。只保留该波的可见预警。
		for(var/obj/effect/time_fx/mark in zones)
			var/datum/z121_fight_wave/chrono/wave = mark.z121_time_wave
			if(wave && !wave.z121_blocked_by_antimagic && spell_visible(mark, visible) && wave.affects(fighter))
				note_spell_hazard(wave, mark.loc, max(world.time, wave.expected_at), "延迟")
		return
	var/list/current
	for(var/obj/structure/chrono_mine/mine in zones)
		if(!spell_visible(mine, visible))
			continue
		var/datum/z121_fight_wave/chrono/wave = mine.z121_time_wave
		if(!wave || !wave.affects(fighter))
			continue
		// 布雷即避开一格触发区，不猜武装进度。爆炸前两格范围由独立的可见预警给出。
		LAZYSET(current, wave, mine)
		observe_time_area(wave, mine.loc, 1, visible)
	var/list/harmless
	for(var/obj/effect/time_field/field in zones)
		if(!spell_visible(field, visible))
			continue
		var/datum/z121_fight_wave/chrono/wave = field.z121_time_wave
		if(!wave || harmless?[wave])
			continue
		if(!current?[wave] && !wave.affects(fighter))
			LAZYSET(harmless, wave, TRUE)
			continue
		if(field.well)
			LAZYSET(current, wave, field)
			observe_time_area(wave, field.loc, 4, visible)
		else
			// 稳定现实由对方松开蓄力时结算，不能提前读取其悖论值或实际松手时间。
			if(!current?[wave])
				LAZYSET(current, wave, field)
			note_spell_hazard(wave, field.loc, -1, "持续")
	for(var/obj/effect/time_fx/mark in zones)
		if(!spell_visible(mark, visible))
			continue
		var/datum/z121_fight_wave/chrono/wave = mark.z121_time_wave
		if(!wave || harmless?[wave])
			continue
		if(!current?[wave])
			if(!wave.affects(fighter))
				LAZYSET(harmless, wave, TRUE)
				continue
			LAZYSET(current, wave, mark)
		if(isnull(wave.expected_at))
			note_spell_hazard(wave, mark.loc, -1, "持续")
		else
			note_spell_hazard(wave, mark.loc, max(world.time, wave.expected_at), length(wave.z121_spell_hits) ? "连续" : "延迟")
	for(var/obj/effect/frozen_mist/mist in zones)
		var/datum/z121_fight_wave/wave = mist.z121_recap_wave
		if(!wave || wave.resolved || !spell_visible(mist, visible))
			continue
		LAZYSET(current, wave, mist)
		for(var/turf/tile in range(mist.effect_radius, mist.loc))
			note_spell_hazard(wave, tile, -1, "持续", mist.loc)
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
				note_spell_hazard(wave, tile, -1, "剑舞", blades.loc)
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

// 维系者和受术者都有橙色轮廓，只有实际着火的受术者向周围结算。
// 火源本人的反噬无法靠走位解除。圣焰直接伤害肢体，不经过反魔法判定。
/datum/component/immolation/partner
	var/tmp/datum/z121_fight_wave/z121_holy_wave

/datum/z121_ai_fight/proc/observe_holy_flames(list/visible, rear_check)
	for(var/mob/living/carbon/bearer in visible)
		if(bearer == fighter || bearer.stat == DEAD || !bearer.overlays_standing?[FIRE_LAYER] || !spell_visible(bearer, visible) || !bearer.get_filter("immolation_glow"))
			continue
		var/datum/component/immolation/partner/flames = bearer.GetComponent(/datum/component/immolation/partner)
		if(!flames || flames.partner != bearer || flames.caster == fighter)
			continue
		if(!flames.z121_holy_wave)
			flames.z121_holy_wave = new("圣焰焚身", null, world.time, 1)
			flames.z121_holy_wave.z121_cover_rule = "immolation"
		// 原生使用 view 而非 range。每次复看取当前可见范围，不能透墙追踪。
		for(var/turf/tile in view(2, bearer))
			if(tile == fighter.loc || spell_tile_visible(tile, visible))
				note_spell_hazard(flames.z121_holy_wave, tile, -1, "持续", bearer.loc)

// 圣焰直接调用肢体的 receive_damage，只在原生这一波确有新增蛮力伤害时计入。
/datum/component/immolation/partner/process()
	var/datum/z121_fight_wave/wave = z121_holy_wave
	if(!wave || world.time < next_damage || QDELETED(partner))
		return ..()
	var/list/before
	for(var/mob/living/carbon/human/body in view(2, partner))
		if(body != partner && body != caster && body.stat != DEAD && body.z121_combat_ai?.spell_sightings?[wave])
			LAZYSET(before, body, body.getBruteLoss())
	var/previous = next_damage
	. = ..()
	if(QDELETED(src) || next_damage == previous)
		return
	wave.z121_settled_hits++
	for(var/mob/living/carbon/human/body as anything in before)
		if(!QDELETED(body) && body.getBruteLoss() > before[body])
			body.z121_combat_ai?.confirmed_spell_contact(wave)
