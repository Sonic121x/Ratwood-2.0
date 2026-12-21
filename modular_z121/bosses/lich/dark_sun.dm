/datum/z121_lich_cast/dark_sun
	label = "暗日"
	var/obj/effect/z121_lich_fx/countdown
	warning = "暗日！黑太阳正在吞噬王座大厅！十秒后暗日坍缩，越近伤势越重，快与它拉开至少九格距离！"
	charge_sound = 'sound/magic/cosmic_expansion.ogg'
	impact_sound = 'modular_z121/spells/arcane/star_creation/sound/collapse.ogg'
	room_spell = TRUE
	windup = 10 SECONDS
	cooldown = 40 SECONDS
	damage = 150

// 以整座大厅的地板求中心，选最近的空地。紧急闪现只会更新 caster_tile，暗日和预警始终留在原地。
/datum/z121_lich_cast/dark_sun/select_tiles()
	if(!length(controller.room_tiles))
		return
	var/center_x = 0
	var/center_y = 0
	for(var/turf/tile as anything in controller.room_tiles)
		center_x += tile.x
		center_y += tile.y
	center_x /= length(controller.room_tiles)
	center_y /= length(controller.room_tiles)
	var/best = INFINITY
	var/turf/center
	for(var/turf/tile as anything in controller.room_tiles)
		var/dx = tile.x - center_x
		var/dy = tile.y - center_y
		var/distance = dx * dx + dy * dy
		if(distance >= best || controller.room_floor_kind(tile) != controller.room_open_floor || !controller.vacant(tile))
			continue
		if((locate(/obj/effect/curtain_fire) in tile) || (locate(/obj/effect/hotspot) in tile))
			continue
		center = tile
		best = distance
	if(!center)
		return
	origin = center
	aim = center
	for(var/turf/tile in range(8, center))
		if(reachable(tile))
			tiles += tile

// 每一圈最外沿加亮，与最终按格数结算的三档范围一致。
/datum/z121_lich_cast/dark_sun/dress_marker(obj/effect/z121_lich_warning/marker, delay)
	var/distance = get_dist(marker, origin)
	var/band = distance <= 2 ? 1 : (distance <= 5 ? 2 : 3)
	var/edge = distance == 2 || distance == 5 || distance == 8
	marker.icon_state = z121_lich_state(edge ? "sun_edge[band]" : "sun_zone[band]", red)
	marker.alpha = edge ? 245 : 125

/datum/z121_lich_cast/dark_sun/show_charge()
	..()
	var/obj/effect/z121_lich_fx/sun = new(origin, "sun", 160, red)
	sun.layer = BELOW_MOB_LAYER
	markers += sun
	countdown = new(origin, "sun10", 160, red)
	// 只有日冕外围的计时符文盖过地格预警，日核仍位于角色身后。
	countdown.plane = ABOVE_LIGHTING_PLANE
	countdown.layer = HUD_LAYER + 0.01
	markers += countdown
	for(var/i in 1 to 12)
		var/obj/effect/z121_lich_fx/spark = new(origin, "gravity", 32, red)
		var/start_x = round(245 * cos(i * 30))
		var/start_y = round(245 * sin(i * 30))
		spark.pixel_x = start_x
		spark.pixel_y = start_y
		animate(spark, pixel_x = 0, pixel_y = 0, alpha = 0, time = 8 + i % 5, easing = QUAD_EASING | EASE_IN, loop = -1)
		animate(pixel_x = start_x, pixel_y = start_y, alpha = 255, time = 1)
		markers += spark
	addtimer(CALLBACK(src, PROC_REF(draw_in)), 0.5 SECONDS, TIMER_LOOP | TIMER_DELETE_ME)

// 每拍重新读取全部在场玩家，远离伤害区或脱离视野也仍会受引力影响。末次牵引由爆发统一处理。
/datum/z121_lich_cast/dark_sun/proc/draw_in(final_pull = FALSE)
	if(!final_pull && world.time >= due)
		return
	if(!controller?.is_casting(src) || controller.phase != controller.announced_phase || !controller.active() || controller.boss.loc != caster_tile)
		return
	if(!final_pull && !QDELETED(countdown))
		var/remaining = clamp(CEILING((due - world.time) / (1 SECONDS), 1), 1, 10)
		countdown.icon_state = z121_lich_state("sun[remaining]", red)
	for(var/mob/living/player in SSmobs.clients_by_zlevel[origin.z])
		if(!controller.living_player(player) || player.loc == origin)
			continue
		if(player.z121_has_spatial_barrier() || controller.spatial_wall_between(origin, player.loc) || player.anti_magic_check(chargecost = 0))
			continue
		controller.forced_step(player, get_dir(player, origin))
		if(QDELETED(src) || !controller?.active())
			return
	return TRUE

/datum/z121_lich_cast/dark_sun/release()
	if(!draw_in(TRUE))
		return FALSE
	controller.lich_fx(origin, "collapse", 160, 8, red)
	return ..()

/datum/z121_lich_cast/dark_sun/damage_factor(mob/living/victim)
	return controller.living_player(victim, TRUE)

/datum/z121_lich_cast/dark_sun/hit(mob/living/victim, factor)
	var/distance = get_dist(origin, get_turf(victim))
	area_damage(victim, distance <= 2 ? damage : (distance <= 5 ? 90 : 45), BRUTE)
	if(distance <= 5 && !QDELETED(victim) && victim.stat != DEAD)
		victim.Knockdown(distance <= 2 ? 3 SECONDS : 1.5 SECONDS)
