/datum/z121_lich_cast/domain
	label = "永寂法域"
	tint = "#8137ba"
	room_spell = TRUE
	major = FALSE
	harmless = TRUE
	windup = 2 SECONDS
	cooldown = 30 SECONDS
	charge_sound = null
	impact_sound = 'sound/magic/zizo_snuff.ogg'

// 法域没有可躲避的地板伤害，只在原点显示无伤害法印。
/datum/z121_lich_cast/domain/select_tiles()
	warning = "永寂法域！大巫妖宣告：“在我的王座之前，奥术当归于沉寂，诸神亦不得回应！”[windup / (1 SECONDS)] 秒后全厅将禁止施法！"
	tiles += origin

/datum/z121_lich_cast/domain/show_charge()
	..()
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/wide(origin, windup, tint)
	markers += new /obj/effect/temp_visual/cult/rune_spawn/rune7/inner(origin, windup, "#311047")
	for(var/mob/living/listener in SSmobs.clients_by_zlevel[origin.z])
		if(controller.in_arena(listener))
			listener.playsound_local(null, 'sound/magic/antimagic.ogg', 60, FALSE)

/datum/z121_lich_cast/domain/release()
	remember_effect(new /obj/effect/temp_visual/kinetic_blast(origin))
	remember_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(origin))
	remember_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7/center(origin, 0.6 SECONDS, tint))
	controller.domain = new(controller)
	return TRUE

/datum/z121_lich_controller
	var/datum/z121_lich_domain/domain

/area/rogue/under/cave/licharena/bossroom
	var/list/z121_lich_domains

// 施法资格以当前楼层、地格和截止时间为准，不依赖移动信号顺序或状态图标。
/proc/z121_lich_silenced(mob/living/caster)
	if(!istype(caster) || !caster.client)
		return FALSE
	var/area/rogue/under/cave/licharena/bossroom/room = get_area(caster)
	if(!istype(room))
		return FALSE
	for(var/datum/z121_lich_domain/field as anything in room.z121_lich_domains)
		if(field.affects(caster))
			return TRUE
	return FALSE

/atom/movable/screen/alert/z121_lich_domain
	name = "永寂法域"
	desc = "王座大厅内无法主动施展魔法和神术。仍可战斗、包扎和使用物品。"
	icon = 'icons/mob/screen_alert_combat.dmi'
	icon_state = "castdisrupted"

/datum/z121_lich_domain
	var/datum/z121_lich_controller/controller
	var/area/rogue/under/cave/licharena/bossroom/room
	var/expires
	// 入口走廊与王座共用区域，区域内移动也要检查。值记录上次是否已中断施法。
	var/list/watched = list()

/datum/z121_lich_domain/New(datum/z121_lich_controller/fight)
	..()
	controller = fight
	room = fight.arena
	expires = world.time + 6 SECONDS
	LAZYADD(room.z121_lich_domains, src)
	RegisterSignal(room, COMSIG_AREA_ENTERED, PROC_REF(on_entered))
	QDEL_IN(src, 6 SECONDS)
	refresh_players()

/datum/z121_lich_domain/proc/affects(mob/living/player)
	// 腹内等兼容入口允许在容器中施法，仍按实际所在的战场地格判断，不放宽常规索敌。
	return world.time < expires && !QDELETED(controller) && controller.battle_open() && controller.valid_player(player, allow_contained = TRUE)

/datum/z121_lich_domain/proc/on_entered(area/source, atom/movable/arrival)
	SIGNAL_HANDLER
	if(isliving(arrival))
		sync_player(arrival)

// 移动时即时处理。控制器另行补查原地醒来、登录及更换角色的玩家。
/datum/z121_lich_domain/proc/refresh_players()
	if(world.time >= expires)
		qdel(src)
		return
	for(var/mob/living/player in SSmobs.clients_by_zlevel[controller.throne.z])
		if((player in watched) || get_area(player) == room)
			sync_player(player)

/datum/z121_lich_domain/proc/sync_player(mob/living/player)
	SIGNAL_HANDLER
	var/turf/tile = get_turf(player)
	if(!player.client || !tile || get_area(tile) != room || tile.z != controller.throne.z)
		forget_player(player)
		return
	if(isnull(watched[player]))
		RegisterSignal(player, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_STATCHANGE), PROC_REF(sync_player))
		RegisterSignal(player, COMSIG_QDELETING, PROC_REF(forget_player))
		RegisterSignal(player, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))
		watched[player] = FALSE
	var/blocked = affects(player)
	if(watched[player] == blocked)
		return
	watched[player] = blocked
	if(blocked)
		z121_interrupt_blocked_magic(player)
		player.throw_alert("z121_lich_domain", /atom/movable/screen/alert/z121_lich_domain)
		player.update_mob_action_buttons(UPDATE_BUTTON_STATUS)
	else
		release_player(player)

/datum/z121_lich_domain/proc/release_player(mob/living/player)
	if(!QDELETED(player) && !z121_lich_silenced(player))
		player.clear_alert("z121_lich_domain")
		player.update_mob_action_buttons(UPDATE_BUTTON_STATUS)

// Logout 信号可能早于 client 解除绑定，不能把旧角色的法域提示留给下次登录。
/datum/z121_lich_domain/proc/on_logout(mob/living/player)
	SIGNAL_HANDLER
	player.clear_alert("z121_lich_domain")
	forget_player(player)

/datum/z121_lich_domain/proc/forget_player(mob/living/player)
	SIGNAL_HANDLER
	if(isnull(watched[player]))
		return
	UnregisterSignal(player, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_STATCHANGE, COMSIG_QDELETING, COMSIG_MOB_LOGOUT))
	if(watched[player])
		release_player(player)
	watched -= player

/datum/z121_lich_domain/Destroy()
	UnregisterSignal(room, COMSIG_AREA_ENTERED)
	LAZYREMOVE(room.z121_lich_domains, src)
	for(var/mob/living/player in watched.Copy())
		forget_player(player)
	var/still_blocked = FALSE
	for(var/datum/z121_lich_domain/other as anything in room.z121_lich_domains)
		if(other.controller.throne.z == controller.throne.z && other.controller.battle_open() && world.time < other.expires)
			still_blocked = TRUE
			break
	if(!still_blocked)
		controller.announce(span_notice("笼罩王座的禁魔法阵破碎了，魔力重新开始流动！"))
	if(controller.domain == src)
		controller.domain = null
	room = null
	controller = null
	return ..()
