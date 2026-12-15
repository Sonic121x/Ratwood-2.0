// 请求保存在遭遇中。打断仪式只清理这次预警，成功落地的骷髅才占用额度。
/datum/z121_lich_wave
	var/guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/z121_lich
	var/spell_type = /datum/z121_lich_cast/summon
	var/live_limit = 4
	var/total_limit = 10
	var/spawned = 0
	var/requested = 3
	var/opening = TRUE
	var/next_attempt = 0

/datum/z121_lich_wave/elite
	guard_type = /mob/living/simple_animal/hostile/rogue/skeleton/guard/z121_lich
	spell_type = /datum/z121_lich_cast/summon/elite
	live_limit = 2
	total_limit = 4
	requested = 0
	opening = FALSE

/datum/z121_lich_wave/proc/available(list/guard_refs)
	var/slots = live_limit
	for(var/datum/weakref/guard_ref as anything in guard_refs)
		var/mob/living/guard = guard_ref.resolve()
		if(istype(guard, guard_type) && guard.stat != DEAD)
			slots--
	return max(0, min(slots, total_limit - spawned))

/datum/z121_lich_controller
	var/datum/z121_lich_wave/ordinary_wave = new
	var/datum/z121_lich_wave/elite/elite_wave = new

/datum/z121_lich_controller/proc/reset_summons()
	ordinary_wave = new
	elite_wave = new
	next_rally = 0

/datum/z121_lich_controller/proc/on_summon_phase()
	if(phase >= 4)
		ordinary_wave.requested = 0
		elite_wave.requested = 0
		return
	// 跨阶段也只补当前缺额，普通增援的进度不受影响。
	elite_wave.requested = elite_wave.available(guard_refs)
	elite_wave.next_attempt = elite_wave.requested ? world.time : world.time + reinforcement_delay

/datum/z121_lich_controller/proc/try_summon()
	if(phase >= 4 || !active() || pending || blink_destination || world.time < recover_until || boss.swinging)
		return FALSE
	if(ordinary_wave.opening && try_wave(ordinary_wave))
		return TRUE
	if((phase == 3 || elite_wave.requested) && try_wave(elite_wave))
		return TRUE
	return !ordinary_wave.opening && try_wave(ordinary_wave)

/datum/z121_lich_controller/proc/try_wave(datum/z121_lich_wave/request)
	if(world.time < request.next_attempt || request.spawned >= request.total_limit)
		return FALSE
	var/slots = request.available(guard_refs)
	if(slots)
		if(!request.requested)
			request.requested = min(2, slots)
		if(begin_spell(request.spell_type, get_turf(boss)))
			return TRUE
	request.next_attempt = world.time + 2 SECONDS
	return FALSE

/datum/z121_lich_cast/summon
	label = "唤醒骷髅"
	warning = "地面浮现死灵符文，大巫妖正唤醒骷髅！"
	impact_sound = 'sound/magic/magnet.ogg'
	harmless = TRUE
	major = FALSE
	windup = 1.5 SECONDS
	cooldown = 0
	recovery = 1 SECONDS
	var/datum/z121_lich_wave/request

/datum/z121_lich_cast/summon/elite
	label = "召来骷髅守卫"
	warning = "重重法阵旋转交叠，骷髅守卫即将破土而出！"
	impact_sound = 'sound/magic/unmagnet.ogg'

/datum/z121_lich_cast/summon/proc/can_spawn_at(turf/tile)
	if(!istype(tile, /turf/open/floor) || !controller.vacant(tile) || !tile.can_traverse_safely(controller.boss))
		return FALSE
	var/distance = get_dist(origin, tile)
	if(distance < 2 || distance > (request.opening ? 6 : 10) || (locate(/obj/effect/curtain_fire) in tile))
		return FALSE
	// 距离保护不依赖索敌，潜行玩家同样不会被贴身召唤。
	for(var/mob/living/player in range(1, tile))
		if(player.client)
			return FALSE
	return request.opening ? controller.clear_path(origin, tile) : reachable(tile)

/datum/z121_lich_cast/summon/select_tiles()
	request = istype(src, /datum/z121_lich_cast/summon/elite) ? controller.elite_wave : controller.ordinary_wave
	var/list/reinforce = list()
	var/list/nearby = list()
	var/list/fallback = list()
	var/list/players = request.opening ? null : ground_targets()
	var/radius = request.opening ? 6 : 10
	for(var/turf/open/floor/tile in range(radius, origin))
		if(!can_spawn_at(tile))
			continue
		// 后续波次优先落在可见玩家身边的空地，隔着透明召唤墙也能在同一侧接敌。
		for(var/mob/living/player as anything in players)
			if(get_dist(player, tile) <= 4 && controller.clear_path(player.loc, tile))
				reinforce += tile
				break
		if(tile in reinforce)
			continue
		if(get_dist(origin, tile) <= 4)
			nearby += tile
		else
			fallback += tile
	var/amount = min(request.requested, request.available(controller.guard_refs))
	for(var/list/choices as anything in list(reinforce, nearby, fallback))
		while(length(tiles) < amount && length(choices))
			tiles += pick_n_take(choices)

/datum/z121_lich_cast/summon/show_warning(turf/tile, delay)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7(tile, delay, tint)

/datum/z121_lich_cast/summon/elite/show_warning(turf/tile, delay)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/wide(tile, delay, tint)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/inner(tile, delay, "#e7c7ff")
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/center(tile, delay, "#ffffff")

/datum/z121_lich_cast/summon/release()
	if(!controller.active() || controller.phase >= 4)
		return
	// 只对预告过的地格结算，抢占或封住落点会让对应名额延后到下次仪式。
	var/slots = request.available(controller.guard_refs)
	for(var/turf/tile as anything in tiles)
		if(!slots || !request.requested)
			break
		if(!can_spawn_at(tile) || !controller.spawn_guard(tile, request.guard_type))
			continue
		slots--
		request.spawned++
		request.requested--
		show_impact(tile)
	if(request.requested)
		request.next_attempt = world.time + 2 SECONDS
		return
	request.opening = FALSE
	request.next_attempt = world.time + controller.reinforcement_delay

/datum/z121_lich_cast/summon/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/bluespace_fissure(tile))

/datum/z121_lich_cast/summon/elite/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/revenant/cracks(tile))
	remember_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(tile))

/obj/effect/temp_visual/zizo_ring/z121_lich
	name = "亡灵光环"
	color = GLOW_COLOR_ZIZO
