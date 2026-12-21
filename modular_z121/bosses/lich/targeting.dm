/datum/z121_lich_controller
	var/list/threat = list()
	var/list/recent_attackers = list()
	var/list/visible_players = list()
	var/list/still_since = list()
	var/mob/living/focus
	var/turf/last_seen
	var/search_until = 0
	var/list/search_visited = list()
	var/next_evaluation = 0
	var/next_decay = 0
	var/awaiting_hit = TRUE
	var/protected_until = 0

// 在场与可见是两个独立条件。躲入掩体不会让在场的队伍意外脱战。
/datum/z121_lich_controller/proc/valid_player(mob/living/player, allow_contained = FALSE)
	return !QDELETED(player) && player.stat == CONSCIOUS && hostile_player(player, allow_contained)

// 只承认直接放在地上的普通箱柜。矿车、尸袋、土坑及嵌套容器不属于法阵目标。
/datum/z121_lich_controller/proc/room_storage(obj/structure/closet/box)
	if(!istype(box) || !isturf(box.loc))
		return FALSE
	return box.type == /obj/structure/closet || (istype(box, /obj/structure/closet/crate) && !istype(box, /obj/structure/closet/crate/miningcar))

// 关盖仍在场，保留参战记录和仇恨衰减，不向常规索敌、护卫或投射物开放容器内目标。
/datum/z121_lich_controller/proc/room_challenger(mob/living/player)
	return valid_player(player, allow_contained = TRUE) && (isturf(player.loc) || room_storage(player.loc))

/datum/z121_lich_controller/proc/hostile_player(mob/living/player, allow_contained = FALSE)
	if(!player.client || (!allow_contained && !isturf(player.loc)) || !in_arena(player))
		return FALSE
	return player != boss && !(player.status_flags & GODMODE) && !is_summon(player) && !boss.faction_check_mob(player)

// 全倒时继续瞄准本场倒下的参战者。有清醒队友时仍只优先补刀真正濒死的伤员。
/datum/z121_lich_controller/proc/can_finish(mob/living/player)
	if(!started || !living_player(player) || player.stat == CONSCIOUS || !participants[player])
		return FALSE
	if(!isnull(all_down_since))
		return !all_down_expired()
	if(!iscarbon(player) || player.looks_dead())
		return FALSE
	if(player.InCritical())
		return TRUE
	if(player.stat != UNCONSCIOUS || HAS_TRAIT(player, TRAIT_NOHARDCRIT))
		return FALSE
	return player.getOxyLoss() > 75 || (player.get_blood_volume() <= BLOOD_VOLUME_SURVIVE && !HAS_TRAIT(player, TRAIT_BLOODLOSS_IMMUNE) && !HAS_TRAIT(player, TRAIT_NO_BLOODLOSS_EFFECTS))

/datum/z121_lich_controller/proc/visible_casualty()
	if(can_finish(focus) && can_see_unit(focus))
		return focus
	var/mob/living/nearest
	var/list/candidates = isnull(all_down_since) ? participants : down_targets
	for(var/mob/living/player in candidates)
		if(!can_finish(player) || !can_see_unit(player))
			continue
		if(!nearest || get_dist(boss, player) < get_dist(boss, nearest))
			nearest = player
	return nearest

/datum/z121_lich_controller/proc/can_hit(mob/living/unit, allow_finisher = FALSE)
	if(QDELETED(unit))
		return FALSE
	if(unit.stat != CONSCIOUS)
		return allow_finisher && soul_target(unit)
	if(!isturf(unit.loc) || !in_arena(unit) || (unit.status_flags & GODMODE))
		return FALSE
	if(unit.client && !is_summon(unit))
		return valid_player(unit)
	if(is_ally(unit) || boss.faction_check_mob(unit))
		return FALSE
	return valid_player(player_owner(unit))

/datum/z121_lich_controller/proc/can_see_unit(mob/living/unit)
	return can_see_from(boss, unit)

// 只在每秒索敌时主动侦测。受击、移动和挥击复核不额外掷潜行侦测。
/datum/z121_lich_controller/proc/can_see_from(mob/living/observer, mob/living/unit, detect_sneak = FALSE)
	if(QDELETED(observer) || !isturf(observer.loc) || !can_hit(unit, observer == boss) || unit.invisibility > observer.see_invisible)
		return FALSE
	var/hidden = !unit.alpha && unit.rogue_sneaking
	if(hidden && !detect_sneak)
		return FALSE
	if(!sight_clear(observer.loc, unit.loc))
		return FALSE
	if(!hidden)
		return TRUE
	var/mob/living/simple_animal/animal = observer
	return observer.npc_detect_sneak(unit, istype(animal) ? animal.simple_detect_bonus : 0)

/datum/z121_lich_controller/proc/searching()
	return world.time < search_until

// 只有亲眼丢失目标时才传入坐标。火幕伤害和护卫警戒只触发搜索，不提供目标位置。
/datum/z121_lich_controller/proc/begin_search(turf/observed)
	if(focus || searching() || !started || !isnull(empty_since))
		return
	last_seen = observed
	patrol_path.Cut()
	search_until = world.time + search_duration
	search_visited.Cut()
	stuck_since = null

/datum/z121_lich_controller/proc/clear_focus(search = TRUE)
	var/turf/observed = last_seen
	focus = null
	boss.target = null
	protected_until = 0
	awaiting_hit = TRUE
	if(search)
		begin_search(observed)
	else
		last_seen = null
		reset_patrol()
		search_until = 0
		search_visited.Cut()
		stuck_since = null

/datum/z121_lich_controller/proc/reset_targets()
	clear_focus(FALSE)
	clear_observations()
	clear_participants()
	next_evaluation = 0
	next_decay = 0
	threat.Cut()
	recent_attackers.Cut()
	visible_players.Cut()
	clear_damage_source()

// 只观察已发现的玩家。移动信号仅重置时间，不能为巫妖提供视野外的坐标。
/datum/z121_lich_controller/proc/observe_step(mob/living/player)
	SIGNAL_HANDLER
	still_since[player] = world.time

/datum/z121_lich_controller/proc/clear_observations()
	for(var/mob/living/player in still_since)
		UnregisterSignal(player, COMSIG_MOVABLE_MOVED)
	still_since.Cut()

/datum/z121_lich_controller/proc/standing_still(mob/living/player)
	return !isnull(still_since[player]) && world.time >= still_since[player] + 2 SECONDS

/datum/z121_lich_controller/proc/lock_target(mob/living/unit)
	patrol_path.Cut()
	refresh_contact()
	focus = unit
	boss.target = unit
	last_seen = get_turf(unit)
	search_until = 0
	search_visited.Cut()
	stuck_since = null

/datum/z121_lich_controller/proc/credit_damage(mob/living/unit, amount)
	if(amount <= 0 || !started || !isnull(empty_since) || QDELETED(unit))
		return
	var/mob/living/player = (unit.client && !is_summon(unit)) ? unit : player_owner(unit)
	if(!valid_player(player))
		return
	register_participant(player)
	if(isnull(threat[player]))
		threat[player] = entry_threat
	threat[player] += amount
	recent_attackers |= player
	if(focus && !can_see_unit(focus))
		clear_focus()
	if(awaiting_hit && can_see_unit(player))
		lock_target(player)
		protected_until = world.time + first_hit_lock
		awaiting_hit = FALSE
	else if(!focus)
		begin_search()

/datum/z121_lich_controller/proc/score(mob/living/player)
	var/value = threat[player]
	if(get_dist(boss, player) <= 2)
		value += close_threat
	if(player == focus)
		value += focus_threat
	return value

/datum/z121_lich_controller/proc/evaluate_threat(detect_sneak = TRUE)
	if(detect_sneak)
		next_evaluation = world.time + 1 SECONDS
	visible_players.Cut()
	down_targets.Cut()
	if(!isnull(all_down_since))
		for(var/mob/living/player in participants)
			if(can_finish(player) && can_see_from(boss, player, detect_sneak))
				down_targets += player
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(!valid_player(player))
			continue
		if(isnull(threat[player]))
			threat[player] = entry_threat
			recent_attackers |= player
		if(!can_see_from(boss, player, detect_sneak))
			continue
		visible_players += player
		if(isnull(still_since[player]))
			still_since[player] = world.time
			RegisterSignal(player, COMSIG_MOVABLE_MOVED, PROC_REF(observe_step))
	for(var/mob/living/player in still_since.Copy())
		if(!(player in visible_players))
			UnregisterSignal(player, COMSIG_MOVABLE_MOVED)
			still_since -= player
	if(world.time >= next_decay)
		next_decay = world.time + 1 SECONDS
		for(var/mob/living/player as anything in threat.Copy())
			if(!room_challenger(player))
				// 暂时昏迷后清空额外仇恨。参战者名册单独维护。
				if(participants[player])
					threat[player] = entry_threat
				else
					threat -= player
			else if(!(player in recent_attackers))
				threat[player] *= threat_decay
		recent_attackers.Cut()
	if(focus && !can_see_unit(focus))
		clear_focus()
	if(focus && world.time < protected_until)
		return
	// 补刀不参与清醒者的仇恨评分、护卫指令或贴身闪现计数。
	var/mob/living/casualty = visible_casualty()
	if(casualty)
		if(casualty != focus)
			lock_target(casualty)
		return
	var/mob/living/best
	for(var/mob/living/player as anything in visible_players)
		if(!best || score(player) > score(best))
			best = player
	if(best)
		if(!valid_player(focus) || score(best) > score(focus) * switch_ratio)
			lock_target(best)
		return
	// 玩家都藏在掩体后时，才允许转向附近有明确归属的敌方召唤物。
	if(!focus)
		for(var/mob/living/unit in hearers(boss.vision_range, boss))
			if(unit.stat == CONSCIOUS && !valid_player(unit) && can_see_unit(unit) && (!best || get_dist(unit, boss) < get_dist(best, boss)))
				best = unit
		if(best)
			lock_target(best)
