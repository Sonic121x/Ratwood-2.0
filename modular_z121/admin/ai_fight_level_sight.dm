#define COMSIG_Z121_LADDER_ARRIVAL_CONTACT "z121_ladder_arrival_contact"

// 原生 travel 在读条成功、公开攀爬提示之后，才会在另一端梯子上调用此方法。
// 只转发调用事件，不检查指纹、手套或法证组件的返回值。
/obj/structure/ladder/add_fingerprint(mob/M, ignoregloves = FALSE)
	. = ..()
	if(isliving(M) && !QDELETED(src) && M.z != z)
		SEND_SIGNAL(M, COMSIG_Z121_LADDER_ARRIVAL_CONTACT, src)

/datum/z121_ai_fight
	var/list/seen_level_stairs
	var/datum/weakref/bumped_level_stair
	var/datum/weakref/seen_level_ladder
	var/level_action_ended_at
	var/level_ladder_seen_at
	var/level_stair_bump_at
	var/level_origin_confirmed_at
	var/level_sight_timer

/datum/z121_ai_fight/proc/watch_level_evidence()
	RegisterSignal(enemy, COMSIG_MOVABLE_BUMP, PROC_REF(observe_stair_exit))
	RegisterSignal(enemy, list(COMSIG_MOVABLE_PRE_THROW, COMSIG_ATOM_BUMPED), PROC_REF(discard_stair_sighting))
	RegisterSignal(enemy, COMSIG_DO_AFTER_ENDED, PROC_REF(observe_level_action_end))
	RegisterSignal(enemy, COMSIG_Z121_LADDER_ARRIVAL_CONTACT, PROC_REF(observe_ladder_exit))

/datum/z121_ai_fight/proc/unwatch_level_evidence()
	if(enemy)
		UnregisterSignal(enemy, list(COMSIG_MOVABLE_BUMP, COMSIG_MOVABLE_PRE_THROW, COMSIG_ATOM_BUMPED, COMSIG_DO_AFTER_ENDED, COMSIG_Z121_LADDER_ARRIVAL_CONTACT))
	if(level_sight_timer)
		deltimer(level_sight_timer)
		level_sight_timer = null
	seen_level_stairs = null
	bumped_level_stair = null
	seen_level_ladder = null

// 只在亲眼看到目标站上入口时记住实例。被推、投掷、拖行或随坐骑过层不提供脚步证据。
/datum/z121_ai_fight/proc/remember_level_entrance()
	if(level_sight_timer)
		// 合并回执之前已经重新目击目标，先前的追层证据作废。
		deltimer(level_sight_timer)
		level_sight_timer = null
	seen_level_stairs = null
	bumped_level_stair = null
	if(enemy.throwing || enemy.buckled || enemy.pulledby)
		return
	// 同格可放置多段朝向不同的楼梯。实际离格方向由原生 Bump 回执确认。
	for(var/obj/structure/stairs/stair in last_seen_tile)
		if(sees(stair))
			LAZYADD(seen_level_stairs, WEAKREF(stair))

/datum/z121_ai_fight/proc/discard_stair_sighting()
	SIGNAL_HANDLER
	if(!is_searching())
		seen_level_stairs = null
		bumped_level_stair = null

// 原生楼梯从入口离格才触发 Bump，可能晚于 Z_CHANGED 和强制移动回执。
/datum/z121_ai_fight/proc/observe_stair_exit(mob/living/source, atom/obstacle)
	SIGNAL_HANDLER
	if((is_searching() && !level_sight_timer) || !istype(obstacle, /obj/structure/stairs))
		return
	if(obstacle.loc == last_seen_tile && (WEAKREF(obstacle) in seen_level_stairs) && sees(obstacle))
		bumped_level_stair = WEAKREF(obstacle)
		level_stair_bump_at = world.time

/datum/z121_ai_fight/proc/observe_level_action_end()
	SIGNAL_HANDLER
	// 读条中断也会发此信号。只有下方同拍的配对梯子回执才有意义。
	if(!is_searching())
		level_action_ended_at = world.time

/datum/z121_ai_fight/proc/observe_ladder_exit(mob/living/source, obj/structure/ladder/other_end)
	SIGNAL_HANDLER
	if(is_searching() || level_action_ended_at != world.time || !can_observe_enemy() || source.buckled || source.throwing || source.pulledby)
		return
	var/going_up = other_end.z > source.z
	var/obj/structure/ladder/entrance = going_up ? other_end.down : other_end.up
	if(QDELETED(entrance) || !in_range(entrance, source) || !sees(entrance) || entrance_partner(entrance, going_up) != other_end)
		return
	remember_contact()
	seen_level_ladder = WEAKREF(entrance)
	level_ladder_seen_at = world.time

// 只核对同一次原生 forceMove 的起点，不使用失联后的目标坐标。
/datum/z121_ai_fight/proc/level_departure_origin(turf/old_loc)
	if(level_sight_timer && isnull(level_origin_confirmed_at) && old_loc == last_seen_tile)
		level_origin_confirmed_at = world.time

/datum/z121_ai_fight/proc/enemy_changed_level(old_z, new_z)
	if(level_sight_timer || !old_z || !new_z || old_z != fighter.z || last_seen_tile?.z != old_z || world.time > last_seen_at + SSfastprocess.wait)
		return
	// 原生强制移动也可能通过 step() 踩出楼梯并产生 Bump，不能据此认定主动走楼梯。
	if(enemy.force_moving || enemy.zfalling || enemy.throwing || enemy.buckled || enemy.pulledby)
		return
	var/obj/structure/ladder/ladder = level_ladder_seen_at == world.time ? seen_level_ladder?.resolve() : null
	if(!ladder && !length(seen_level_stairs))
		return
	// 调用者接下来才会执行 lose_contact() 并递增视野版本。下一拍只处理这次失联。
	level_origin_confirmed_at = null
	level_sight_timer = addtimer(CALLBACK(src, PROC_REF(check_level_evidence), vision_revision + 1, world.time, ladder, new_z), world.tick_lag, TIMER_STOPPABLE)

/datum/z121_ai_fight/proc/check_level_evidence(revision, departed_at, obj/structure/entrance, arrival_z)
	level_sight_timer = null
	if(QDELETED(src) || vision_revision != revision || !is_searching() || lost_at != departed_at || level_origin_confirmed_at != departed_at)
		return
	if(!entrance && level_stair_bump_at == departed_at)
		entrance = bumped_level_stair?.resolve()
	if(!session_valid() || QDELETED(entrance) || entrance.z != fighter.z)
		return
	var/going_up = arrival_z > entrance.z
	var/obj/structure/partner = entrance_partner(entrance, going_up)
	if(partner?.z != arrival_z)
		return
	confirm_level_exit(entrance, going_up)

#undef COMSIG_Z121_LADDER_ARRIVAL_CONTACT
