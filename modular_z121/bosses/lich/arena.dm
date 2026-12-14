/datum/z121_lich_controller
	var/turf/throne
	var/area/arena
	var/mutable_appearance/ward
	var/empty_since
	var/started = FALSE

// 单向门外的走廊也被地图标为 bossroom，须同时过滤禁传送地毯和屏障。
/datum/z121_lich_controller/proc/in_arena(atom/place)
	var/turf/tile = get_turf(place)
	return tile && throne && tile.z == throne.z && get_area(tile) == arena && !tile.teleport_restricted && !(locate(/obj/effect/oneway/lich) in tile)

/datum/z121_lich_controller/proc/open_tile(turf/tile, for_movement = FALSE)
	if(!isopenturf(tile) || !in_arena(tile) || tile.density || tile.opacity)
		return FALSE
	for(var/obj/obstacle in tile)
		if(obstacle.opacity)
			return FALSE
		if(obstacle.density)
			// 魔箭能穿过桌子，椅子有人坐下时也不应挡住视线。两者均不能作为落点。
			if(for_movement || (!istype(obstacle, /obj/structure/table) && !istype(obstacle, /obj/structure/chair)))
				return FALSE
	return TRUE

/datum/z121_lich_controller/proc/vacant(turf/tile)
	return open_tile(tile, TRUE) && !(locate(/mob/living) in tile)

/datum/z121_lich_controller/proc/clear_path(turf/start, turf/end)
	if(!in_arena(start) || !in_arena(end))
		return FALSE
	var/turf/previous = start
	for(var/turf/tile as anything in get_line(start, end))
		if(tile == start)
			continue
		if(!open_tile(tile))
			return FALSE
		if(tile.x != previous.x && tile.y != previous.y)
			if(!open_tile(locate(previous.x, tile.y, tile.z)) && !open_tile(locate(tile.x, previous.y, tile.z)))
				return FALSE
		previous = tile
	return TRUE

/datum/z121_lich_controller/proc/announce(message)
	for(var/mob/living/listener in SSmobs.clients_by_zlevel[throne.z])
		if(get_area(listener) == arena)
			to_chat(listener, message)

/datum/z121_lich_controller/proc/set_ward(enabled)
	if(enabled)
		if(ward)
			return
		ward = mutable_appearance('icons/effects/effects.dmi', "m_shield")
		ward.color = "#bd91ff"
		boss.add_overlay(ward)
	else if(ward)
		boss.cut_overlay(ward)
		ward = null

/datum/z121_lich_controller/proc/return_home()
	walk(boss, 0)
	if(boss.loc == throne)
		return
	if(vacant(throne))
		boss.forceMove(throne)
		return
	for(var/turf/open/tile in range(3, throne))
		if(vacant(tile))
			boss.forceMove(tile)
			return

/datum/z121_lich_controller/proc/has_challenger()
	if(valid_player(focus))
		return TRUE
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(valid_player(player))
			return TRUE
	return FALSE

// 首击可以发生在下一次待机轮询之前。归属检查和轮询使用相同的开战条件。
/datum/z121_lich_controller/proc/engage()
	if(!ward && started && isnull(empty_since))
		return
	empty_since = null
	set_ward(FALSE)
	next_evaluation = 0
	awaiting_hit = TRUE
	if(started)
		announce(span_danger("王座的护盾消散了，大巫妖再次迎战！"))
		return
	started = TRUE
	recover_until = world.time + opening_delay
	announce(span_boldwarning("大巫妖喝道：“谁敢惊扰我的王座？”"))

/datum/z121_lich_controller/proc/stand_down()
	if(!started)
		return
	if(isnull(empty_since))
		empty_since = world.time
		interrupt_combat()
		clear_focus()
		visible_players.Cut()
		set_ward(TRUE)
		command_guards()
		announce(span_warning("紫色护盾重新笼罩大巫妖。三十秒内无人应战，它便会恢复全部力量。"))
	else if(world.time >= empty_since + reset_delay)
		reset_encounter()

/datum/z121_lich_controller/proc/reset_encounter()
	started = FALSE
	empty_since = null
	clear_guards()
	reset_spells()
	reset_movement()
	reset_targets()
	phase = 1
	recover_until = 0
	next_wave = 0
	elite_due = FALSE
	next_melee = 0
	return_home()
	if(QDELETED(src) || QDELETED(boss))
		return
	boss.swinging = FALSE
	boss.fully_heal()
	for(var/datum/wound/wound as anything in boss.get_wounds())
		boss.simple_remove_wound(wound)
	remove_all_scorch_stacks(boss)
	for(var/datum/status_effect/debuff/debuff in boss.status_effects?.Copy())
		if(debuff.duration != -1)
			qdel(debuff)
	boss.adjustHealth(-boss.maxHealth, TRUE, TRUE)
	announce(span_notice("大巫妖已在王座上恢复力量。"))
