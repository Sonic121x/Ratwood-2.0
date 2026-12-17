/mob/living/simple_animal/hostile/boss/lich
	var/datum/z121_lich_controller/z121_lich
	var/z121_lich_staff_due = FALSE

// 先让原生初始化完整授予银弱点、闪现和行动点技能，再在同一轮初始化结束时接管。
/mob/living/simple_animal/hostile/boss/lich/ComponentInitialize()
	. = ..()
	if(type == /mob/living/simple_animal/hostile/boss/lich && isturf(loc))
		RegisterSignal(src, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZE, PROC_REF(z121_lich_initialized))

/mob/living/simple_animal/hostile/boss/lich/proc/z121_lich_initialized()
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZE)
	z121_try_lich_controller(loc)

/mob/living/simple_animal/hostile/boss/lich/proc/z121_try_lich_controller(turf/spawn_tile, retry = TRUE)
	if(QDELETED(src) || stat == DEAD || z121_lich || !isturf(spawn_tile) || loc != spawn_tile)
		return
	if(spawn_tile.teleport_restricted || (locate(/obj/effect/oneway/lich) in spawn_tile))
		return
	var/area/spawn_area = get_area(spawn_tile)
	if(spawn_area && !istype(spawn_area, /area/rogue/under/cave/licharena/bossroom))
		return
	var/datum/map_config/map = SSmapping?.current_map
	var/map_name = map?.map_file
	if(islist(map_name))
		map_name = length(map_name) ? map_name[1] : null
	if(!spawn_area || !map_name || !SSmapping.station_start)
		if(retry)
			addtimer(CALLBACK(src, PROC_REF(z121_try_lich_controller), spawn_tile, FALSE), 1 SECONDS)
		return
	if(!(map_name in list("dun_world.dmm", "dun_worldredux.dmm", "dun_world_old.dmm", "deserttown.dmm", "jagged_jaw.dmm")))
		return
	// 未显式配置 traits 的地图由 LoadGroup 在实际楼层上补 ZTRAITS_STATION。
	if(z < SSmapping.station_start || (length(map.traits) ? z >= SSmapping.station_start + length(map.traits) : !is_station_level(z)))
		return

	// 行动点计时器会复制并打乱技能列表。先停止它，再移除本体持有的动作实例。
	if(atb)
		STOP_PROCESSING(SSobj, atb)
		atb.boss = null
		QDEL_NULL(atb)
	for(var/datum/action/boss/ability in boss_abilities)
		ability.boss = null
		qdel(ability)
	boss_abilities.Cut()
	next_cast = INFINITY
	ranged_ignores_vision = FALSE
	z121_lich = new(src)
	loot = loot.Copy()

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
		return isliving(the_target) && z121_lich.can_hit(the_target, TRUE)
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
	// 父级死亡流程在控制器清理后才调用 drop_loot。重置及直接删除不经过这里。
	if(!QDELETED(z121_lich))
		z121_lich_staff_due = TRUE
	QDEL_NULL(z121_lich)
	return ..()

/mob/living/simple_animal/hostile/boss/lich/drop_loot()
	if(!z121_lich_staff_due)
		return ..()
	z121_lich_staff_due = FALSE
	// 仅在这次原生掉落中追加法杖，钥匙仍由原版死亡动画结束时生成。
	loot |= /obj/item/rogueweapon/woodstaff/implement/grand/z121_lich
	. = ..()
	loot -= /obj/item/rogueweapon/woodstaff/implement/grand/z121_lich
	visible_message(span_boldannounce("随着不死教皇的身躯化为尘埃，一柄缠绕着紫色魂火的权杖坠落在地。它的主人已经死去，杖中的亡魂却仍在低语。"))
