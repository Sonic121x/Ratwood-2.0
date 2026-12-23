// 地面信号只唤醒观察，不提供全图落点。无客户端对练副本只记亲眼辨认的标记，
// 不持有特效或施法者，不靠标记被删除、施法取消等盲区消息修改退路。
/datum/z121_pawn_marker
	var/turf/center
	var/radius
	var/impact
	var/expires
	var/fire
	var/above_darkness
	var/observed
	var/pierce
	var/datum/weakref/weapon_wave
	var/datum/weakref/weapon_special

/datum/z121_ai_fight
	/// 普通地标及战技每个可见标记独立记忆，不能用同格新波延长旧波。
	var/list/pawn_markers

/datum/z121_ai_fight/proc/remember_pawn_marker(datum/source, turf/center, radius, impact, fire = FALSE, above_darkness = FALSE, pierce = FALSE)
	var/datum/weakref/key = WEAKREF(source)
	if(!key)
		return
	var/datum/z121_pawn_marker/mark = pawn_markers?[key]
	if(!mark)
		mark = new
		var/obj/effect/temp_visual/special_intent/marker = source
		if(istype(marker) && marker.z121_recap_wave)
			mark.weapon_wave = WEAKREF(marker.z121_recap_wave)
			mark.weapon_special = marker.z121_special_ref
		LAZYSET(pawn_markers, key, mark)
	mark.center = center
	mark.radius = radius
	mark.impact = impact
	mark.expires = impact >= 0 ? impact : world.time + 1 SECONDS
	mark.fire = fire
	mark.above_darkness = above_darkness
	mark.pierce = pierce
	mark.observed = TRUE

/datum/z121_ai_fight/proc/recall_pawn_markers(list/visible)
	var/list/live_specials
	for(var/datum/weakref/key as anything in pawn_markers)
		var/datum/z121_pawn_marker/mark = pawn_markers[key]
		if(mark.observed)
			if(mark.weapon_special)
				LAZYSET(live_specials, mark.weapon_special, TRUE)
			mark.observed = FALSE
			continue
		var/turf/center = mark.center
		var/expired = !center || center.z != fighter.z || world.time > mark.expires
		// 破虚一剑的可见凭据是施招者的剑尖，不是落脚格。
		if(!expired && visible)
			if(mark.pierce)
				expired = can_observe_enemy()
			else
				expired = mark.above_darkness ? ((center in visible) && in_fight_cone(center)) : chase_tile_visible(center, visible)
		if(expired)
			pawn_markers -= key
			if(mark.weapon_wave && last_wave_repath_at != world.time)
				// 复用旧连段的过波重寻路，不额外触发出手轮次。
				last_wave_repath_at = world.time
				path = null
				repath_at = 0
				entry_wait_until = world.time
			continue
		if(mark.radius)
			for(var/turf/tile in RANGE_TURFS(mark.radius, center))
				record_warning(tile, mark.impact, mark.fire)
		else
			record_warning(center, mark.impact, mark.fire)
	// 只保留仍有可见标记的连段监听。盲区的旧范围仅按时间过期。
	for(var/datum/weakref/ref as anything in observed_wave_starts)
		if(live_specials?[ref])
			continue
		var/datum/special_intent/special = ref.resolve()
		if(special)
			UnregisterSignal(special, COMSIG_Z121_WEAPON_TELEGRAPH)
		LAZYREMOVE(observed_wave_starts, ref)

/datum/z121_ai_fight/proc/pawn_wave_in_sight(datum/z121_fight_wave/wave)
	if(is_searching() || pawn_look_at == world.time || !can_observe_enemy())
		return FALSE
	for(var/datum/weakref/key as anything in pawn_markers)
		var/datum/z121_pawn_marker/mark = pawn_markers[key]
		if(mark.weapon_wave?.resolve() == wave && sees(mark.center))
			return TRUE
	return FALSE

// 法术沿用原有每次施放、每波独立的 sighting。按落点保存时间，避免另一侧仍有
// 一格可见，就把整片盲区里的未知预警无限续期。移动弹体仍只按当前可见轨迹计算。
/datum/z121_spell_sighting
	var/list/pawn_expiry
	var/list/pawn_centers
	var/pawn_observed = FALSE

/datum/z121_ai_fight/proc/prepare_pawn_spell(datum/z121_spell_sighting/event, list/visible)
	event.pawn_observed = FALSE
	if(event.kind == "飞行")
		event.tiles.Cut()
		return
	for(var/turf/tile as anything in event.tiles)
		var/turf/center = event.pawn_centers?[tile]
		if(world.time <= event.pawn_expiry?[tile] && (!center || !visible || !chase_tile_visible(center, visible)))
			continue
		event.tiles -= tile
		LAZYREMOVE(event.pawn_expiry, tile)
		if(center)
			event.pawn_centers -= tile

/datum/z121_spell_sighting/proc/remember_pawn_spell(turf/tile, deadline, turf/center)
	if((kind == "剑舞" || wave.z121_cover_rule == "immolation") && !pawn_observed)
		// 重新看见移动中的剑舞中心后，旧位置不再是独立的持续伤害区。
		tiles.Cut()
		pawn_expiry = null
		pawn_centers = null
	if(kind != "飞行")
		var/until = wave.z121_hold_until || deadline
		var/unknown = until < 0 || until == INFINITY
		LAZYSET(pawn_expiry, tile, unknown ? world.time + 1 SECONDS : until)
		// 部分法术地标早于伤害消失，固定落点仍按已知时间记忆。移动、重绘和
		// 持续区域只有看清原标记位置才能更新，不能因看见溅射边缘误判中心消失。
		if(unknown || field() || redraw_seen)
			LAZYSET(pawn_centers, tile, center || tile)
	pawn_observed = TRUE

// dview 用于收集高亮特效，不能让它额外揭示侧后方或黑暗中的实体掩体。
/datum/z121_ai_fight/proc/spell_tile_visible(turf/tile, list/visible)
	return uses_pawn_vision() ? chase_tile_visible(tile, visible) : (tile in visible)
