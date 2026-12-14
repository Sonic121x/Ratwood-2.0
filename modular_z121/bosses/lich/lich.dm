/mob/living/simple_animal/hostile/boss/lich
	var/datum/z121_lich_controller/z121_lich

// 在 /boss/Initialize 注册行动点技能之前接管该实例。保留原版闪现、银弱点和死亡奖励的初始化链。
/mob/living/simple_animal/hostile/boss/lich/ComponentInitialize()
	. = ..()
	if(type != /mob/living/simple_animal/hostile/boss/lich || !isturf(loc) || !istype(get_area(src), /area/rogue/under/cave/licharena/bossroom))
		return
	var/datum/map_config/map = SSmapping.current_map
	if(!map || z < SSmapping.station_start || z >= SSmapping.station_start + length(map.traits))
		return
	var/map_name = islist(map.map_file) ? map.map_file[1] : map.map_file
	if(!(map_name in list("dun_world.dmm", "dun_worldredux.dmm", "dun_world_old.dmm", "deserttown.dmm")))
		return
	var/turf/spawn_tile = loc
	if(spawn_tile.teleport_restricted || (locate(/obj/effect/oneway/lich) in spawn_tile))
		return
	next_cast = INFINITY
	boss_abilities = list()
	ranged_ignores_vision = FALSE
	z121_lich = new(src)

// 关闭旧的主动搜索与受伤重选，避免两个调度器在同一拍修改目标。
/mob/living/simple_animal/hostile/boss/lich/AICanContinue(list/possible_targets)
	if(z121_lich)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/ListTargets()
	if(z121_lich)
		return list()
	return ..()

/mob/living/simple_animal/hostile/boss/lich/ListTargetsLazy(_Z)
	if(z121_lich)
		return list()
	return ..()

/mob/living/simple_animal/hostile/boss/lich/FindTarget(list/possible_targets, HasTargetsList = FALSE)
	if(z121_lich)
		return z121_lich.focus
	return ..()

/mob/living/simple_animal/hostile/boss/lich/GiveTarget(new_target)
	if(z121_lich && !client)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/CanAttack(atom/the_target)
	if(z121_lich && !client)
		return isliving(the_target) && z121_lich.can_hit(the_target)
	return ..()

/mob/living/simple_animal/hostile/boss/lich/MoveToTarget(list/possible_targets)
	if(z121_lich)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/OpenFire(atom/A)
	if(z121_lich && !client)
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/AttackingTarget()
	if(z121_lich && !client && (!melee_damage_upper || !z121_lich.active() || !isliving(target) || target != z121_lich.focus || !z121_lich.can_see_unit(target)))
		return FALSE
	return ..()

// 原生近战会在挥击后再次判定可达性。
/mob/living/simple_animal/hostile/boss/lich/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	if(z121_lich && !client && isliving(ultimate_target) && (!z121_lich.active() || ultimate_target != z121_lich.focus || !z121_lich.can_see_unit(ultimate_target)))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/boss/lich/death(gibbed)
	QDEL_NULL(z121_lich)
	return ..()
