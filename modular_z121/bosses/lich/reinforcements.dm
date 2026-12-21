// 五区按入口、左路、王座、右路、中央顺序相连。先从地图的单向门找入口，再以王座为轴分区。
/datum/z121_lich_controller
	var/list/guard_zones = list()
	var/list/guard_zone_by_tile = list()
	var/list/guard_waves = list()
	var/next_guard_update = 0
	var/const/guard_limit = 8

/datum/z121_lich_controller/proc/prepare_guard_zones()
	if(length(guard_zones) || !length(room_tiles))
		return
	var/turf/entrance
	var/turf/furthest = throne
	for(var/turf/tile as anything in room_tiles)
		if(get_dist(tile, throne) > get_dist(furthest, throne))
			furthest = tile
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(tile, direction)
			if((locate(/obj/effect/oneway/lich) in neighbor) || (istype(neighbor, /turf/open/floor/rogue/carpet/lord/center/no_teleport) && get_area(neighbor) == arena))
				if(!entrance || get_dist(tile, throne) < get_dist(entrance, throne))
					entrance = tile
				break
	if(!entrance)
		entrance = furthest
	var/vertical = abs(throne.y - entrance.y) >= abs(throne.x - entrance.x)
	var/end_radius = max(2, round(get_dist(throne, entrance) / 4))
	guard_zones = list(list(), list(), list(), list(), list())
	for(var/turf/tile as anything in room_tiles)
		var/zone = 5
		var/lateral = vertical ? tile.x - throne.x : tile.y - throne.y
		if(get_dist(tile, entrance) <= end_radius)
			zone = 1
		else if(get_dist(tile, throne) <= end_radius)
			zone = 3
		else if(abs(lateral) > 3)
			zone = lateral < 0 ? 2 : 4
		var/list/sector = guard_zones[zone]
		sector += tile
		guard_zone_by_tile[tile] = zone

// 每阶段只登记一次。已完成的波次留到整场重置，跨阶段及短暂离场都不会重新发兵。
/datum/z121_lich_controller/proc/queue_guard_phase(n)
	if(guard_waves["[n]"])
		return
	var/datum/z121_lich_cast/summon/request
	switch(n)
		if(1)
			request = new /datum/z121_lich_cast/summon
		if(2)
			request = new /datum/z121_lich_cast/summon/elite
		if(3)
			request = new /datum/z121_lich_cast/summon/elite/armored
		if(4)
			request = new /datum/z121_lich_cast/summon/elite/royal
		else
			return
	request.controller = src
	guard_waves["[n]"] = request
	next_guard_update = 0

/datum/z121_lich_controller/proc/free_guard_slots()
	var/slots = guard_limit
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(guard && guard.stat != DEAD)
			slots--
	for(var/key in guard_waves)
		var/datum/z121_lich_cast/summon/request = guard_waves[key]
		slots -= length(request.tiles)
	return max(0, slots)

/datum/z121_lich_controller/proc/update_summons()
	if(!length(guard_waves) || world.time < next_guard_update || !battle_open())
		return
	next_guard_update = world.time + 0.2 SECONDS
	prepare_guard_zones()
	if(!length(guard_zones))
		return
	for(var/key in guard_waves)
		var/datum/z121_lich_cast/summon/request = guard_waves[key]
		if(!length(request.posts))
			continue
		if(request.due)
			if(world.time >= request.due)
				request.wake_controller(request.wave)
			continue
		if(world.time < request.next_attempt || !free_guard_slots())
			continue
		request.origin = get_turf(boss)
		if(!request.warn(request.windup))
			request.next_attempt = world.time + 2 SECONDS

/datum/z121_lich_controller/proc/pause_summons()
	for(var/key in guard_waves)
		var/datum/z121_lich_cast/summon/request = guard_waves[key]
		request.withdraw()
	stop_guards()

/datum/z121_lich_controller/proc/reset_summons()
	for(var/key in guard_waves)
		var/datum/z121_lich_cast/summon/request = guard_waves[key]
		qdel(request)
	guard_waves.Cut()
	guard_zones.Cut()
	guard_zone_by_tile.Cut()
	next_guard_update = 0
	clear_guards()

// 仅复用法术的固定地格预警、音效和特效。每一波有自己的计时器，不占用巫妖的 pending。
/datum/z121_lich_cast/summon
	label = "唤醒骷髅"
	warning = "大厅地面浮现死灵符文，骷髅即将破土而出！"
	impact_sound = 'sound/magic/magnet.ogg'
	harmless = TRUE
	major = FALSE
	windup = 1.5 SECONDS
	var/guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/z121_lich
	var/list/posts = list(1, 3, 5)
	var/next_attempt = 0
	var/failed_post = FALSE

/datum/z121_lich_cast/summon/elite
	label = "召来骷髅守卫"
	warning = "重重法阵旋转交叠，骷髅守卫即将破土而出！"
	impact_sound = 'sound/magic/unmagnet.ogg'
	guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich
	posts = list(2, 4)

/datum/z121_lich_cast/summon/elite/armored
	label = "召来重甲骷髅"
	warning = "法阵中传来沉重的铠甲碰撞声，重甲骷髅即将现身！"
	guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich/armored
	posts = list(5, 1)
	tint = "#80bfff"

/datum/z121_lich_cast/summon/elite/royal
	label = "召来王座禁卫"
	warning = "金色法阵亮起，身披重甲、手持剑盾的骷髅禁卫即将现身！"
	guard_type = /mob/living/carbon/human/species/skeleton/npc/dungeon/lich/z121_royal
	posts = list(3, 5)
	tint = "#ffd16e"

/datum/z121_lich_cast/summon/proc/can_spawn_at(turf/tile)
	if(!istype(tile, /turf/open/floor) || tile == controller.throne || !controller.vacant(tile) || !tile.can_traverse_safely(controller.boss))
		return FALSE
	if((locate(/obj/effect/curtain_fire) in tile) || (locate(/obj/structure/fluff/statue) in tile))
		return FALSE
	for(var/mob/living/player in range(2, tile))
		if(player.client)
			return FALSE
	return TRUE

/datum/z121_lich_cast/summon/proc/free_tile(list/sector, list/reserved)
	var/list/choices = sector.Copy()
	while(length(choices))
		var/turf/tile = pick_n_take(choices)
		if(!(tile in reserved) && can_spawn_at(tile))
			return tile

/datum/z121_lich_cast/summon/select_tiles()
	failed_post = FALSE
	var/slots = controller.free_guard_slots()
	var/list/reserved = list()
	for(var/key in controller.guard_waves)
		var/datum/z121_lich_cast/summon/other = controller.guard_waves[key]
		reserved |= other.tiles
	for(var/post in posts)
		if(!slots)
			break
		var/turf/tile = free_tile(controller.guard_zones[post], reserved)
		// 首波的入口、王座各保留一个位置，暂时被堵时按原分区重试。
		if(!tile && !(type == /datum/z121_lich_cast/summon && (post == 1 || post == 3)))
			tile = free_tile(controller.room_tiles, reserved)
		if(!tile)
			failed_post = TRUE
			continue
		tiles[tile] = post
		reserved += tile
		slots--

/datum/z121_lich_cast/summon/proc/withdraw()
	if(!due)
		return
	wave++
	due = 0
	telegraph_clear(markers)
	tiles.Cut()

/datum/z121_lich_cast/summon/wake_controller(expected_wave)
	if(QDELETED(controller) || !due || expected_wave != wave || world.time < due)
		return
	if(!controller.battle_open() || !controller.has_challenger())
		controller.pause_summons()
		return
	wave++
	due = 0
	finish_warning()
	release()
	tiles.Cut()
	// 只有落点失效才延迟重试。单纯等名额的后备兵在空位出现后即可预警。
	next_attempt = failed_post ? world.time + 2 SECONDS : 0

/datum/z121_lich_cast/summon/show_warning(turf/tile, delay)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7(tile, delay, tint)

/datum/z121_lich_cast/summon/elite/show_warning(turf/tile, delay)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/wide(tile, delay, tint)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/inner(tile, delay, "#e7c7ff")
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/center(tile, delay, "#ffffff")

/datum/z121_lich_cast/summon/release()
	// 只能结算原先预警的格。无效落点保留对应的岗位，不在同次结算中偷换地格。
	for(var/turf/tile as anything in tiles)
		if(!can_spawn_at(tile) || !controller.spawn_guard(tile, guard_type))
			failed_post = TRUE
			continue
		posts -= tiles[tile]
		show_impact(tile)

/datum/z121_lich_cast/summon/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/bluespace_fissure(tile))

/datum/z121_lich_cast/summon/elite/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/revenant/cracks(tile))
	remember_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(tile))

/obj/effect/temp_visual/zizo_ring/z121_lich
	name = "亡灵光环"
	color = GLOW_COLOR_ZIZO
