/mob/living/simple_animal/hostile/rogue/deepone/wiz/z121_tide
	name = "深潮祭司"
	desc = "海水从祭司掌间滴落。它举手唤潮时，快避开地面泛起的蓝色水纹。"
	maxHealth = 360
	health = 360

/mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder/ravager/z121_foreman
	name = "碎岩督军"
	desc = "一身石粉的兽人督军。它举起武器时，前方的地面会裂开一道扇形的红痕。"
	maxHealth = 500
	health = 500
	loot = list(/obj/effect/decal/cleanable/blood)

// 只给房内指定的首领附加技能，死亡和奖箱仍由守卫控制器结算。
/proc/z121_bind_dungeon_boss(mob/living/guard, list/room_tiles)
	if(istype(guard, /mob/living/simple_animal/hostile/rogue/deepone/wiz/z121_tide))
		guard.AddComponent(/datum/component/z121_dungeon_boss/tide, room_tiles)
	else if(istype(guard, /mob/living/simple_animal/hostile/retaliate/rogue/orc/orc_marauder/ravager/z121_foreman))
		guard.AddComponent(/datum/component/z121_dungeon_boss, room_tiles)

/obj/effect/temp_visual/telegraph/z121_dungeon
	name = "碎岩重劈"
	light_outer_range = 0
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 150

/obj/effect/temp_visual/telegraph/z121_dungeon/tide
	name = "深潮涌泉"
	color = list(0.15, 0.7, 1, 0, 0, 0, 0, 0, 0)

/datum/component/z121_dungeon_boss
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/windup = 1.8 SECONDS
	var/cooldown = 12 SECONDS
	var/damage = 55
	var/warning = "碎岩重劈！督军高举武器，快闪到红痕两侧！"
	var/mark_type = /obj/effect/temp_visual/telegraph/z121_dungeon
	var/impact_sound = 'sound/misc/bamf.ogg'
	var/list/floor_tiles = list()
	var/list/marks = list()
	var/turf/origin
	var/next_attack = 0
	var/impact_timer
	var/resume_at

/datum/component/z121_dungeon_boss/tide
	windup = 2 SECONDS
	cooldown = 14 SECONDS
	damage = 35
	warning = "深潮涌泉！水流正在脚下汇聚，快避开蓝色水纹！"
	mark_type = /obj/effect/temp_visual/telegraph/z121_dungeon/tide
	impact_sound = 'sound/foley/water_land2.ogg'

/datum/component/z121_dungeon_boss/Initialize(list/room_tiles)
	if(!istype(parent, /mob/living/simple_animal/hostile) || !length(room_tiles))
		return COMPONENT_INCOMPATIBLE
	var/mob/living/simple_animal/boss = parent
	// 相邻房间可以共用同一个 area，仅保留本次载图内首领出生层的地格。
	for(var/turf/tile as anything in room_tiles)
		if(tile.z == boss.z)
			floor_tiles[tile] = TRUE
		var/obj/effect/z121_tomb_controller/encounter/room = locate() in tile
		if(room)
			RegisterSignal(room, COMSIG_QDELETING, PROC_REF(on_room_deleted))

/datum/component/z121_dungeon_boss/RegisterWithParent()
	RegisterSignal(parent, COMSIG_LIVING_LIFE, PROC_REF(try_attack))
	RegisterSignal(parent, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_STATCHANGE, COMSIG_LIVING_DEATH), PROC_REF(interrupt))

/datum/component/z121_dungeon_boss/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_LIVING_LIFE, COMSIG_MOVABLE_MOVED, COMSIG_MOB_STATCHANGE, COMSIG_LIVING_DEATH))
	interrupt()

/datum/component/z121_dungeon_boss/proc/on_room_deleted()
	SIGNAL_HANDLER
	qdel(src)

/datum/component/z121_dungeon_boss/Destroy(force = FALSE, silent = FALSE)
	interrupt()
	floor_tiles.Cut()
	return ..()

/datum/component/z121_dungeon_boss/proc/interrupt()
	SIGNAL_HANDLER
	if(!origin)
		return
	if(impact_timer)
		deltimer(impact_timer)
		impact_timer = null
	telegraph_clear(marks)
	origin = null
	var/mob/living/simple_animal/boss = parent
	// 其他效果可能在蓄力期间接管 AI，只撤回本次暂停。
	if(resume_at && !QDELETED(boss) && boss.ai_controller?.paused_until == resume_at)
		boss.ai_controller.PauseAi(0)
	resume_at = null

/datum/component/z121_dungeon_boss/proc/open_tile(turf/tile)
	return isopenturf(tile) && floor_tiles[tile] && !isopenspace(tile) && !tile.opacity && !tile.is_blocked_turf(exclude_mobs = TRUE)

/datum/component/z121_dungeon_boss/proc/reachable(turf/tile)
	if(!tile || !floor_tiles[tile])
		return FALSE
	var/turf/previous = origin
	for(var/turf/step_tile as anything in get_line(origin, tile))
		if(step_tile == origin)
			continue
		if(!open_tile(step_tile))
			return FALSE
		if(step_tile.x != previous.x && step_tile.y != previous.y)
			if(!open_tile(locate(previous.x, step_tile.y, origin.z)) && !open_tile(locate(step_tile.x, previous.y, origin.z)))
				return FALSE
		previous = step_tile
	return TRUE

/datum/component/z121_dungeon_boss/proc/pattern(turf/aim, facing)
	// 斜向按距首领一、二、三格展开，同样覆盖 1 + 3 + 5 格。
	if(ISDIAGONALDIR(facing))
		return block(get_step(origin, facing), get_ranged_target_turf(origin, facing, 3))
	var/static/list/offsets = list(list(0, 1), list(-1, 2), list(0, 2), list(1, 2), list(-2, 3), list(-1, 3), list(0, 3), list(1, 3), list(2, 3))
	return telegraph_resolve_turfs(origin, facing, offsets, FALSE)

/datum/component/z121_dungeon_boss/tide/pattern(turf/aim, facing)
	var/list/tiles = list(aim)
	for(var/direction in GLOB.cardinals)
		tiles += get_step(aim, direction)
	return tiles

/datum/component/z121_dungeon_boss/proc/can_cast(mob/living/simple_animal/boss)
	return !QDELETED(boss) && !boss.client && !boss.stat && !boss.binded && !boss.incapacitated() && !HAS_TRAIT(boss, TRAIT_PACIFISM) && floor_tiles[boss.loc] && boss.ai_controller?.ai_status == AI_STATUS_ON

/datum/component/z121_dungeon_boss/proc/try_attack(mob/living/simple_animal/hostile/boss)
	SIGNAL_HANDLER
	if(origin || world.time < next_attack || !can_cast(boss))
		return
	var/datum/ai_controller/ai = boss.ai_controller
	var/mob/living/target = ai.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	var/datum/targetting_datum/criteria = ai.blackboard[BB_TARGETTING_DATUM]
	if(!ai.able_to_run() || !isliving(target) || QDELETED(target) || !floor_tiles[target.loc] || !criteria?.can_attack(boss, target) || get_dist(boss, target) > boss.vision_range)
		return
	origin = boss.loc
	var/dx = target.x - boss.x
	var/dy = target.y - boss.y
	var/facing = abs(dx) > abs(dy) ? (dx > 0 ? EAST : WEST) : (dy > 0 ? NORTH : SOUTH)
	if(dx && abs(dx) == abs(dy))
		facing = get_dir(boss, target)
	var/list/tiles = pattern(target.loc, facing)
	if(!(target.loc in tiles) || !reachable(target.loc))
		origin = null
		return
	boss.setDir(facing)
	ai.ai_movement.stop_moving_towards(ai)
	ai.PauseAi(windup + 1 SECONDS)
	resume_at = ai.paused_until
	next_attack = world.time + cooldown
	for(var/turf/tile in tiles)
		if(!reachable(tile))
			continue
		var/obj/effect/mark = new mark_type(tile, windup + 1 SECONDS)
		animate(mark, alpha = 255, time = windup)
		marks += mark
	for(var/mob/living/listener in SSmobs.clients_by_zlevel[boss.z])
		if(floor_tiles[get_turf(listener)])
			to_chat(listener, span_boldwarning(warning))
	impact_timer = addtimer(CALLBACK(src, PROC_REF(impact)), windup, TIMER_STOPPABLE | TIMER_DELETE_ME)

/datum/component/z121_dungeon_boss/proc/impact()
	impact_timer = null
	var/mob/living/simple_animal/boss = parent
	if(!can_cast(boss) || boss.loc != origin || boss.ai_controller.paused_until != resume_at)
		interrupt()
		return
	// 起手后不再跟踪目标。新出现的障碍只会缩小范围，移出预警格即可避开。
	var/datum/targetting_datum/criteria = boss.ai_controller.blackboard[BB_TARGETTING_DATUM]
	var/list/struck = list()
	playsound(origin, impact_sound, 55, TRUE)
	for(var/obj/effect/mark as anything in marks)
		if(QDELETED(mark) || !reachable(mark.loc))
			continue
		for(var/mob/living/victim in mark.loc)
			if(QDELETED(victim) || victim == boss || (victim in struck) || !criteria?.can_attack(boss, victim))
				continue
			struck += victim
			var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "blunt", damage = damage, blade_dulling = BCLASS_BLUNT, intdamfactor = BLUNT_DEFAULT_INT_DAMAGEFACTOR, no_debuff = TRUE)
			victim.apply_damage(damage, BRUTE, BODY_ZONE_CHEST, blocked, spread_damage = TRUE)
			if(QDELETED(src) || !origin)
				return
	interrupt()
