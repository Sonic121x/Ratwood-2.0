// 参战资格属于本场持续在场的角色。仇恨可以衰减或清空，不能据此判断伤员是否参加过战斗。
/datum/z121_lich_controller
	var/list/participants = list()
	var/list/down_targets = list()
	// 脱离参战名单后仍能认出本轮遗体。复活尝试可能失败，重置时还要核对死亡时刻。
	var/list/fallen_challengers = list()

/datum/z121_lich_controller/proc/all_down_expired()
	return !isnull(all_down_since) && world.time >= all_down_since + reset_delay

// 只有本人清醒进入过大厅才能让战斗延续。只承认地面及普通箱柜内的在场玩家。
/datum/z121_lich_controller/proc/living_player(mob/living/player, allow_contained = FALSE)
	if(QDELETED(player) || player.stat == DEAD || !hostile_player(player, allow_contained))
		return FALSE
	return isturf(player.loc) || (allow_contained && room_storage(player.loc))

/datum/z121_lich_controller/proc/register_participant(mob/living/player)
	if(!participants[player])
		if(player.weak_reference)
			fallen_challengers -= player.weak_reference
		participants[player] = new /datum/z121_lich_participant(src, player)

/datum/z121_lich_controller/proc/forget_participant(mob/living/player)
	var/datum/z121_lich_participant/entry = participants[player]
	if(entry && !QDELETED(player) && player.stat == DEAD && in_arena(player))
		fallen_challengers[WEAKREF(player)] = player.timeofdeath
	participants -= player
	down_targets -= player
	qdel(entry)

/datum/z121_lich_controller/proc/clear_participants()
	QDEL_LIST_ASSOC_VAL(participants)
	down_targets.Cut()

// 首击可能先于下一次常规索敌。登记所有清醒挑战者，包括视野外和箱中的玩家。
/datum/z121_lich_controller/proc/refresh_participants()
	var/awake = FALSE
	for(var/i = length(participants), i >= 1, i--)
		var/mob/living/player = participants[i]
		if(!living_player(player, TRUE))
			forget_participant(player)
		else if(player.stat == CONSCIOUS)
			awake = TRUE
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(!participants[player] && room_challenger(player))
			register_participant(player)
			awake = TRUE
	return awake

// 索魂只能锁定地面玩家。锁定后由亡魂自身追踪，施法者仍需独立检查视野。
/datum/z121_lich_controller/proc/soul_target(mob/living/player)
	return living_player(player) && (player.stat == CONSCIOUS || participants[player])

// 附带伤害只看当下的敌我和存活状态。即使被抬进来的伤员也会受波及，但不会因此开战。
/datum/z121_lich_controller/proc/can_receive_attack(mob/living/unit, allow_contained = FALSE)
	if(QDELETED(unit) || unit.stat == DEAD || (unit.status_flags & GODMODE) || all_down_expired())
		return FALSE
	if(unit.client && !is_summon(unit))
		return living_player(unit, allow_contained)
	if(!isturf(unit.loc) || !in_arena(unit) || is_ally(unit) || boss.faction_check_mob(unit))
		return FALSE
	return living_player(player_owner(unit))

// 独立监听移动，避免和索敌对站桩时间的监听互相注销。连人带箱搬离也立即失去本场资格。
/datum/z121_lich_participant
	var/datum/z121_lich_controller/controller
	var/mob/living/player
	var/obj/structure/closet/box

/datum/z121_lich_participant/New(datum/z121_lich_controller/encounter, mob/living/body)
	..()
	controller = encounter
	player = body
	RegisterSignal(player, list(COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_QDELETING), PROC_REF(leave))
	RegisterSignal(player, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))
	watch_box()

/datum/z121_lich_participant/proc/watch_box()
	if(box)
		UnregisterSignal(box, COMSIG_MOVABLE_MOVED)
		box = null
	if(controller.room_storage(player.loc))
		box = player.loc
		RegisterSignal(box, COMSIG_MOVABLE_MOVED, PROC_REF(check_position))

/datum/z121_lich_participant/proc/check_position()
	SIGNAL_HANDLER
	if(!controller.living_player(player, TRUE))
		leave()
	else if(player.loc != box && (box || !isturf(player.loc)))
		watch_box()

/datum/z121_lich_participant/proc/leave()
	SIGNAL_HANDLER
	controller.forget_participant(player)

/datum/z121_lich_participant/Destroy()
	if(player)
		UnregisterSignal(player, list(COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT, COMSIG_QDELETING, COMSIG_MOVABLE_MOVED))
	if(box)
		UnregisterSignal(box, COMSIG_MOVABLE_MOVED)
	player = null
	box = null
	controller = null
	return ..()
