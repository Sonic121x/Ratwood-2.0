// 锁定和落地沿用同一套敌我规则。玩家共享 neutral 阵营，不能用 faction_check_mob 代替冒险团及实际召唤关系。
/proc/z121_staff_soul_target(mob/living/caster, mob/living/victim)
	if(!istype(caster) || !istype(victim) || QDELETED(caster) || QDELETED(victim) || caster == victim)
		return FALSE
	if(!isturf(victim.loc) || victim.stat == DEAD || (victim.status_flags & GODMODE) || istype(victim, /mob/living/carbon/spirit))
		return FALSE
	if(shares_fellowship(caster, victim) || (victim in caster.summoned_minions))
		return FALSE
	var/datum/component/conjured_minion/bond = victim.GetComponent(/datum/component/conjured_minion)
	if(bond?.summoner_ref?.resolve() == caster)
		return FALSE
	if(istype(victim, /mob/living/simple_animal/z121_stand))
		var/mob/living/simple_animal/z121_stand/stand = victim
		return stand.stand_host != caster
	if(istype(victim, /mob/living/simple_animal/pet/familiar))
		var/mob/living/simple_animal/pet/familiar/familiar = victim
		return familiar.familiar_summoner != caster
	if(istype(victim, /mob/living/carbon/human/species/skeleton/npc/summoned))
		var/mob/living/carbon/human/species/skeleton/npc/summoned/skeleton = victim
		return skeleton.caster != caster
	if(istype(victim, /mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser))
		var/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad/lesser/dryad = victim
		return dryad.owner_mob != caster
	if(ishuman(caster))
		var/mob/living/carbon/human/rider = caster
		if(rider.saddleborn_mount?.resolve() == victim || rider.spiderborn_mount?.resolve() == victim)
			return FALSE
	// 旧式亡灵和精怪有时只保存主人的姓名或专用阵营。
	if(victim.summoner && (victim.summoner == caster.real_name || victim.summoner == caster.name))
		return FALSE
	return !("[caster.real_name]_faction" in victim.faction) && !("[caster.name]_faction" in victim.faction)

// 仅屏蔽特殊边界。普通实体墙、冰墙、奥术力墙和高等庇护所的密度与不透明度不阻止追魂。
/proc/z121_staff_soul_blocked(turf/tile)
	if(!isturf(tile) || tile.teleport_restricted || (locate(/obj/effect/oneway) in tile))
		return TRUE
	return (locate(/obj/effect/solid_invisible_barrier) in tile) || (locate(/obj/structure/forcefield_weak/arcyne_prison) in tile) || (locate(/obj/effect/forcefield/z121_spatial_barrier) in tile)

// 选定目标时只比对两端。发射后逐格核对，允许穿越普通房间的区域分界。
/proc/z121_staff_soul_bounds(turf/origin, turf/tile)
	if(z121_staff_soul_blocked(origin) || z121_staff_soul_blocked(tile))
		return FALSE
	return z121_staff_soul_same_region(origin, tile)

/proc/z121_staff_soul_same_region(turf/origin, turf/tile)
	if(!origin || !tile || origin.z != tile.z)
		return FALSE
	var/area/start = get_area(origin)
	var/area/destination = get_area(tile)
	if(!start || !destination)
		return FALSE
	if(start == destination)
		return TRUE
	// ceiling_protected 也用于酒馆地下室等民用房间，副本按实际区域类型识别。
	var/static/list/protected_areas = typecacheof(list(
		/area/rogue/under/dungeon,
		/area/rogue/under/cave/dungeon1,
		/area/rogue/outdoors/dungeon1,
		/area/rogue/under/cave/licharena,
		/area/rogue/under/cave/inferno,
		/area/rogue/under/cave/dragonden,
		/area/rogue/under/cave/his_vault,
		/area/rogue/under/cave/fishmandungeon,
		/area/rogue/under/cavewet/fishmandungeon,
		/area/rogue/under/cave/mazedungeon,
		/area/rogue/under/cave/orcdungeon,
		/area/rogue/under/cave/goblindungeon,
		/area/rogue/under/cave/skeletoncrypt,
		/area/rogue/under/cave/goblinfort,
		/area/rogue/under/cave/scarymaze,
		/area/rogue/outdoors/mountains/decap/gunduzirak/bossarena,
		/area/rogue/outdoors/mountains/decap/minotaurfort,
	))
	return !start.noteleport && !destination.noteleport && !is_type_in_typecache(start, protected_areas) && !is_type_in_typecache(destination, protected_areas)

/obj/effect/z121_staff_soul
	name = "索魂魔咒"
	icon = 'icons/obj/magic_projectiles.dmi'
	icon_state = "seeker_orb"
	color = GLOW_COLOR_ZIZO
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/turf/origin
	var/datum/weakref/caster_ref
	var/datum/weakref/victim_ref
	var/obj/effect/spell_rune_under/mark
	var/expires
	var/next_trail = 0

/obj/effect/z121_staff_soul/Initialize(mapload, mob/living/caster, mob/living/victim, obj/effect/spell_rune_under/rune)
	. = ..()
	mark = rune
	origin = get_turf(src)
	if(!z121_staff_soul_target(caster, victim) || z121_staff_soul_blocked(origin) || !in_reach(victim))
		return INITIALIZE_HINT_QDEL
	caster_ref = WEAKREF(caster)
	victim_ref = WEAKREF(victim)
	RegisterSignal(caster, COMSIG_QDELETING, PROC_REF(lose_target))
	RegisterSignal(victim, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(lose_target))
	RegisterSignal(victim, COMSIG_MOVABLE_MOVED, PROC_REF(check_target))
	expires = world.time + 4 SECONDS
	START_PROCESSING(SSfastprocess, src)
	// 已经收到锁定提示的角色只检查自身视野，不传递光球位置。
	victim.z121_combat_ai?.queue_warning_scan()

/obj/effect/z121_staff_soul/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	QDEL_NULL(mark)
	caster_ref = null
	victim_ref = null
	origin = null
	return ..()

/obj/effect/z121_staff_soul/proc/lose_target()
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/z121_staff_soul/proc/in_reach(mob/living/victim)
	return !QDELETED(victim) && victim.stat != DEAD && isturf(victim.loc) && can_cross(victim.loc)

/obj/effect/z121_staff_soul/proc/check_target(mob/living/victim)
	SIGNAL_HANDLER
	if(!in_reach(victim))
		qdel(src)

// 只核对光球正经过的地格，飞过后才在原点生成的屏障不会追溯拦截。
/obj/effect/z121_staff_soul/proc/can_cross(turf/tile)
	return !z121_staff_soul_blocked(tile) && z121_staff_soul_same_region(origin, tile) && get_dist(origin, tile) <= 14

// SSfastprocess 每 0.2 秒推进两格。只有已发射的光球追踪潜行及闪现，不把目标位置传回施法者。
/obj/effect/z121_staff_soul/process()
	var/mob/living/caster = caster_ref?.resolve()
	var/mob/living/victim = victim_ref?.resolve()
	var/turf/caster_tile = get_turf(caster)
	if(world.time >= expires || !in_reach(victim) || !caster_tile || caster_tile.z != origin.z || !isturf(loc))
		dissipate()
		return
	if(!can_cross(loc))
		dissipate(TRUE)
		return
	for(var/i in 1 to 2)
		if(loc == victim.loc)
			break
		var/turf/destination = get_step(src, get_dir(src, victim))
		if(!can_cross(destination) || (destination.x != x && destination.y != y && !can_cross(locate(x, destination.y, z)) && !can_cross(locate(destination.x, y, z))))
			dissipate(TRUE)
			return
		if(world.time >= next_trail)
			var/obj/effect/temp_visual/dir_setting/wraith/out/trail = new(loc, get_dir(src, destination))
			trail.color = color
			trail.alpha = 95
			next_trail = world.time + 0.4 SECONDS
		forceMove(destination)
		if(QDELETED(src))
			return
		if(loc != destination)
			qdel(src)
			return
	if(loc == victim.loc)
		strike(caster, victim)

// 先停止追踪并撤除紫印，渐隐期间不再参与任何结算。
/obj/effect/z121_staff_soul/proc/dissipate(warded = FALSE)
	STOP_PROCESSING(SSfastprocess, src)
	QDEL_NULL(mark)
	if(warded && isturf(loc))
		new /obj/effect/temp_visual/dir_setting/cult/phase/out(loc, dir)
		playsound(loc, 'sound/magic/magic_nulled.ogg', 65, TRUE)
	animate(src, alpha = 0, time = 0.3 SECONDS)
	QDEL_IN(src, 0.3 SECONDS)

/obj/effect/z121_staff_soul/proc/strike(mob/living/caster, mob/living/victim)
	if(!z121_staff_soul_target(caster, victim) || !can_cross(victim.loc))
		qdel(src)
		return
	if(victim.z121_has_spatial_barrier() || victim.anti_magic_check() || victim.guard_deflect_spell(name, FALSE, caster, FALSE))
		dissipate(TRUE)
		return
	// 致命一击可能立刻删除怪物。命中后解除跟踪信号，由本次结算负责收尾。
	UnregisterSignal(victim, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOVABLE_MOVED))
	new /obj/effect/temp_visual/spell_impact(loc, color)
	var/obj/effect/temp_visual/zizo_ring/z121_lich/ring = new(loc)
	ring.color = "#632193"
	playsound(loc, 'sound/magic/mark_det.ogg', 65, TRUE)
	var/power = 60
	var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "blunt", damage = power, blade_dulling = BCLASS_BLUNT, intdamfactor = BLUNT_DEFAULT_INT_DAMAGEFACTOR, no_debuff = TRUE)
	var/before = victim.getBruteLoss()
	// 死亡回调在 apply_damage 返回前已读取最后攻击者。若伤害被完全吸收，保留原来的记录。
	var/old_attacker = victim.lastattacker
	var/old_key = victim.lastattackerckey
	var/datum/weakref/old_ref = victim.lastattacker_weakref
	victim.lastattacker = caster.real_name
	victim.lastattackerckey = caster.ckey
	victim.lastattacker_weakref = caster_ref
	// 王座的 guard_deflect_spell 已核验施法者是否在厅内。实际扣血后同拍报告，由控制器认领一次。
	log_combat(caster, victim, "以[name]命中了", log_seen = FALSE, zone = BODY_ZONE_CHEST, damtype = BRUTE)
	victim.apply_damage(power, BRUTE, BODY_ZONE_CHEST, z121_lich_armor_block(blocked, power, 0.2), spread_damage = TRUE)
	if(!QDELETED(victim))
		var/loss = victim.getBruteLoss() - before
		if(loss > 0)
			if(z121_soul_wave)
				victim.z121_combat_ai?.confirmed_spell_contact(z121_soul_wave)
			SEND_SIGNAL(victim, COMSIG_ATOM_WAS_ATTACKED, caster, loss)
		else if(victim.lastattacker_weakref == caster_ref)
			victim.lastattacker = old_attacker
			victim.lastattackerckey = old_key
			victim.lastattacker_weakref = old_ref
	qdel(src)
