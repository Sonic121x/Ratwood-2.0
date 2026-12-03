/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun
	name = "噬云 · 灭宗之兽"
	desc = "青云宗最后的钟声曾在它的爪下断绝。裂鳞间还嵌着当年折断的剑锋。"
	health = 6500
	maxHealth = 6500
	melee_damage_lower = 90
	melee_damage_upper = 90
	environment_smash = ENVIRONMENT_SMASH_NONE
	inherent_spells = list()
	var/list/pillars = list()
	var/next_dive = 0
	var/diving = FALSE

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Destroy()
	QDEL_LIST(pillars)
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/on_field(atom/point)
	return GLOB.qingyun_covenant?.in_arena(point)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/CanAttack(atom/the_target)
	return on_field(the_target) && ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Move(atom/newloc, direction)
	if(!on_field(newloc) || diving)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	var/datum/qingyun_covenant/contract = GLOB.qingyun_covenant
	if(contract?.foe == src && contract.center && !on_field(src))
		forceMove(contract.center)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/adjustHealth(amount, updating_health = TRUE)
	. = ..()
	if(!enraged && stat != DEAD && health > 0 && health <= maxHealth / 2)
		enraged = TRUE
		visible_message(span_userdanger("噬云折断胸前的残剑，虚空雷光自鳞下迸出。它狂怒了！"))

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/TailSwipe(mob/victim)
	if(on_field(victim))
		return ..()

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/AttackingTarget()
	if(!diving && on_field(target))
		return ..()

// The parent attacks create free-roaming lightning, lava and obelisks. Resolve each
// delayed impact against this encounter's field, including after a target retreats.
/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/OpenFire()
	if(diving || !on_field(target) || !on_field(src) || stat == DEAD)
		return
	ranged_cooldown = world.time + (enraged ? 2 SECONDS : 4 SECONDS)
	if(health <= maxHealth * 0.75 && world.time >= summon_cd)
		summon_obelisk()
	else if(world.time >= next_dive && get_dist(src, target) >= 3)
		begin_dive(get_turf(target))
	else if(world.time >= lightning_cd)
		create_lightning(target)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/create_lightning(atom/victim)
	if(!on_field(victim))
		return
	lightning_cd = world.time + (enraged ? 5 SECONDS : 8 SECONDS)
	visible_message(span_danger("噬云仰首嘶鸣，青白的雷纹在地面交错。"))
	for(var/turf/tile in range(enraged ? 2 : 1, victim))
		if(on_field(tile))
			new /obj/effect/temp_visual/qingyun_omen(tile)
			addtimer(CALLBACK(src, PROC_REF(lightning_hit), tile), 1 SECONDS)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/lightning_hit(turf/tile)
	if(stat == DEAD || !on_field(tile) || !on_field(src))
		return
	new /obj/effect/temp_visual/lightning(tile)
	playsound(tile, 'sound/magic/lightning.ogg', 50, TRUE)
	for(var/mob/living/victim in tile)
		if(CanAttack(victim) && !victim.anti_magic_check())
			victim.electrocute_act(65)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/begin_dive(turf/tile)
	next_dive = world.time + (enraged ? 10 SECONDS : 16 SECONDS)
	diving = TRUE
	icon_state = "shadow"
	visible_message(span_danger("噬云腾空而起，黑影笼住了落点！"))
	new /obj/effect/temp_visual/qingyun_omen(tile)
	addtimer(CALLBACK(src, PROC_REF(land_dive), tile), 1 SECONDS)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/proc/land_dive(turf/tile)
	diving = FALSE
	if(stat == DEAD)
		return
	icon_state = icon_living
	if(!on_field(tile) || tile.is_blocked_turf(exclude_mobs = TRUE))
		return
	forceMove(tile)
	dragon_slam(src, 2, 0, 0)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/dragon_slam(mob/owner, range, delay, throw_range)
	if(diving || stat == DEAD || !on_field(src))
		return
	slam_cd = world.time + (enraged ? 8 SECONDS : 15 SECONDS)
	visible_message(span_danger("噬云猛击大地，震波自足下迸开！"))
	for(var/turf/tile in RANGE_TURFS(range, src))
		if(!on_field(tile))
			continue
		new /obj/effect/temp_visual/small_smoke/halfsecond(tile)
		for(var/mob/living/victim in tile)
			if(CanAttack(victim))
				victim.apply_damage(20, BRUTE)
				shake_camera(victim, 2, 1)
				victim.Knockdown(10)

/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/summon_obelisk()
	summon_cd = world.time + (enraged ? 35 SECONDS : 50 SECONDS)
	var/list/tiles = list()
	for(var/turf/open/floor/tile in range(3, src))
		if(on_field(tile) && !tile.is_blocked_turf() && tile != get_turf(src))
			tiles += tile
	while(length(pillars) < 2 && length(tiles))
		var/obj/structure/qingyun_pillar/pillar = new(pick_n_take(tiles))
		pillar.dragon = src
		pillars += pillar
	visible_message(span_danger("两道虚空裂缝划破泥土，方尖碑自地底升起。"))

/obj/effect/temp_visual/qingyun_omen
	name = "噬云雷纹"
	icon = 'icons/effects/effects.dmi'
	icon_state = "trap"
	duration = 1 SECONDS
	layer = BELOW_MOB_LAYER

/obj/structure/qingyun_pillar
	name = "噬云方尖碑"
	desc = "一座不断积蓄虚空雷电的石碑。击碎它便能截断雷流。"
	icon = 'icons/mob/summonable/32x32.dmi'
	icon_state = "obelisk-combined"
	density = TRUE
	anchored = TRUE
	max_integrity = 200
	var/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/dragon
	var/next_bolt

/obj/structure/qingyun_pillar/Initialize(mapload)
	. = ..()
	next_bolt = world.time + 5 SECONDS
	START_PROCESSING(SSobj, src)

/obj/structure/qingyun_pillar/process()
	if(QDELETED(dragon) || dragon.stat == DEAD || !dragon.on_field(src))
		qdel(src)
		return
	if(world.time < next_bolt)
		return
	for(var/mob/living/victim in view(6, src))
		if(!dragon.CanAttack(victim))
			continue
		next_bolt = world.time + 6 SECONDS
		var/turf/marked = get_turf(victim)
		new /obj/effect/temp_visual/qingyun_omen(marked)
		addtimer(CALLBACK(src, PROC_REF(discharge), marked), 1 SECONDS)
		break

/obj/structure/qingyun_pillar/proc/discharge(turf/tile)
	if(!QDELETED(dragon) && dragon.on_field(src))
		dragon.lightning_hit(tile)

/obj/structure/qingyun_pillar/Destroy()
	STOP_PROCESSING(SSobj, src)
	if(dragon)
		dragon.pillars -= src
	dragon = null
	return ..()
