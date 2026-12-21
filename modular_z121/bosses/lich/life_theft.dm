/datum/z121_lich_controller
	var/list/claws = list()
	// 记住本场已被窃取的角色，离场、重连或提前解除减益都不刷新次数。
	var/list/stolen_lux = list()

/datum/z121_lich_controller/proc/can_steal_lux(mob/living/player)
	return living_player(player) && !stolen_lux[WEAKREF(player)] && !player.has_status_effect(/datum/status_effect/debuff/devitalised/lux_ripped)

/datum/z121_lich_controller/proc/update_claws()
	if(!length(claws))
		return
	if(!battle_open() || locked() || first_judgment_due)
		clear_claws()
		return
	for(var/obj/effect/z121_lich_claw/claw as anything in claws.Copy())
		if(!QDELETED(claw))
			claw.advance()

/datum/z121_lich_controller/proc/clear_claws(reset = FALSE)
	for(var/obj/effect/z121_lich_claw/claw as anything in claws.Copy())
		qdel(claw)
	if(reset)
		stolen_lux.Cut()

// 简单动物的常规伤害共用 bruteloss，直接写入的其他损失也要共用这一份治疗额度。
/datum/z121_lich_controller/proc/heal_stolen_lux()
	var/remaining = round(boss.maxHealth * 0.1, DAMAGE_PRECISION)
	var/amount = min(remaining, boss.getBruteLoss())
	boss.adjustHealth(-amount, FALSE)
	remaining -= amount
	if(remaining > 0)
		amount = min(remaining, boss.getOxyLoss())
		boss.setOxyLoss(boss.getOxyLoss() - amount, FALSE)
		remaining -= amount
	if(remaining > 0)
		amount = min(remaining, boss.getToxLoss())
		boss.setToxLoss(boss.getToxLoss() - amount, FALSE)
		remaining -= amount
	if(remaining > 0)
		amount = min(remaining, boss.getCloneLoss())
		boss.setCloneLoss(boss.getCloneLoss() - amount, FALSE)
		remaining -= amount
	boss.fireloss = max(0, boss.fireloss - remaining)
	boss.updatehealth()

/datum/z121_lich_cast/life_theft
	label = "窃命"
	warning = "窃命！黑爪将追猎你们十秒，被抓住超过两秒便会失去灵辉！"
	charge_sound = 'sound/magic/mark_max.ogg'
	major = FALSE
	harmless = TRUE
	windup = 1.5 SECONDS
	cooldown = 30 SECONDS

/datum/z121_lich_cast/life_theft/select_tiles()
	if(controller.phase < 3 || controller.locked() || controller.first_judgment_due || length(controller.claws))
		return
	for(var/mob/living/player in SSmobs.clients_by_zlevel[origin.z])
		if(controller.can_steal_lux(player))
			tiles += origin
			return

// 施法结束时按现有站位选人。魔爪没有碰撞体积，其他人占住落点也不会免除追猎。
/datum/z121_lich_cast/life_theft/release()
	if(controller.locked() || controller.first_judgment_due)
		return
	for(var/mob/living/player in SSmobs.clients_by_zlevel[origin.z])
		if(!controller.can_steal_lux(player))
			continue
		var/list/choices = list()
		var/farthest = 1
		for(var/turf/open/tile in range(4, player))
			var/distance = get_dist(tile, player)
			if(distance < farthest || !controller.open_tile(tile, controller.path_occupy) || !tile.can_traverse_safely(player))
				continue
			if(distance > farthest)
				farthest = distance
				choices.Cut()
			choices += tile
		if(length(choices))
			new /obj/effect/z121_lich_claw(pick(choices), controller, player, red)
	return TRUE

/obj/effect/z121_lich_claw
	name = "窃命魔爪"
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/z121_lich_controller/controller
	var/datum/weakref/prey
	var/expires
	var/next_step
	var/contact_since
	var/red

/obj/effect/z121_lich_claw/Initialize(mapload, datum/z121_lich_controller/encounter, mob/living/player, enraged)
	. = ..()
	if(!encounter || !player)
		return INITIALIZE_HINT_QDEL
	controller = encounter
	controller.claws += src
	prey = WEAKREF(player)
	expires = world.time + 10 SECONDS
	next_step = world.time + 0.4 SECONDS
	red = enraged
	icon = z121_lich_icon(32)
	icon_state = z121_lich_state("claw", red)
	RegisterSignal(player, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT), PROC_REF(lose_prey))
	RegisterSignal(player, COMSIG_MOVABLE_MOVED, PROC_REF(check_contact))
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(check_contact))
	to_chat(player, span_userdanger("一只漆黑的魔爪正向我爬来！快跑，别让它抓住我！"))

/obj/effect/z121_lich_claw/Destroy()
	if(controller)
		controller.claws -= src
		controller = null
	prey = null
	return ..()

/obj/effect/z121_lich_claw/proc/lose_prey()
	SIGNAL_HANDLER
	qdel(src)

// 两端移动都立即更新接触时间。被暗日拉走后即使同拍又被追上，也要从头计时。
/obj/effect/z121_lich_claw/proc/check_contact()
	SIGNAL_HANDLER
	if(QDELETED(src))
		return
	var/mob/living/player = prey?.resolve()
	if(!player || !isturf(player.loc) || !controller?.in_arena(player))
		qdel(src)
		return
	if(player.loc != loc)
		if(!isnull(contact_since))
			contact_since = null
			icon = z121_lich_icon(32)
			icon_state = z121_lich_state("claw", red)
			pixel_x = 0
			pixel_y = 0
			to_chat(player, span_notice("我挣脱了窃命魔爪！"))
	else if(isnull(contact_since))
		contact_since = world.time
		icon = z121_lich_icon(48)
		icon_state = z121_lich_state("grip1", red)
		pixel_x = -8
		pixel_y = -8
		to_chat(player, span_userdanger("魔爪扣住了我的灵辉！快离开脚下的地格！"))
		// 在两秒后的第一个世界刻复核，避免等到下一轮常规处理才判定。
		addtimer(CALLBACK(src, PROC_REF(check_grip), contact_since), 2 SECONDS + world.tick_lag, TIMER_DELETE_ME)

/obj/effect/z121_lich_claw/proc/check_grip(since)
	if(!isnull(contact_since) && contact_since == since && controller?.active() && !controller.locked() && !controller.first_judgment_due)
		advance()

/obj/effect/z121_lich_claw/proc/can_cross(turf/tile)
	return controller.in_arena(tile) && !(locate(/obj/effect/forcefield/z121_spatial_barrier) in tile)

/obj/effect/z121_lich_claw/proc/advance()
	var/mob/living/player = prey?.resolve()
	if(world.time >= expires || !controller.can_steal_lux(player))
		qdel(src)
		return
	if(!can_cross(loc))
		controller.lich_fx(loc, "claw_break", 48, 5, red)
		qdel(src)
		return
	if(loc == player.loc)
		if(isnull(contact_since))
			return
		// 只从这一次接触起点计算姿态。第八姿态仍允许挣脱，严格超过两秒才结算。
		var/elapsed = world.time - contact_since
		if(elapsed > 2 SECONDS)
			steal_lux(player)
		else
			var/pose = min(8, 1 + round(8 * elapsed / (2 SECONDS)))
			icon_state = z121_lich_state("grip[pose]", red)
		return
	if(world.time < next_step)
		return
	next_step = world.time + 0.4 SECONDS
	var/turf/destination = get_step(src, get_dir(src, player))
	if(!can_cross(destination) || (destination.x != x && destination.y != y && !can_cross(locate(x, destination.y, z)) && !can_cross(locate(destination.x, y, z))))
		controller.lich_fx(loc, "claw_break", 48, 5, red)
		qdel(src)
		return
	forceMove(destination)

/obj/effect/z121_lich_claw/proc/steal_lux(mob/living/player)
	var/datum/z121_lich_controller/fight = controller
	var/turf/start = loc
	var/enraged = red
	qdel(src)
	if(player.z121_has_spatial_barrier() || player.anti_magic_check() || player.guard_deflect_spell("窃命", FALSE, fight.boss, FALSE))
		if(!QDELETED(fight) && fight.battle_open())
			fight.lich_fx(start, "claw_break", 48, 5, enraged)
		return
	if(QDELETED(fight) || !fight.battle_open() || fight.locked() || fight.first_judgment_due || !fight.can_steal_lux(player) || player.loc != start)
		return
	var/datum/status_effect/effect = player.apply_status_effect(/datum/status_effect/debuff/devitalised/lux_ripped)
	if(QDELETED(effect) || QDELETED(fight) || QDELETED(player))
		return
	fight.stolen_lux[WEAKREF(player)] = TRUE
	fight.heal_stolen_lux()
	player.visible_message(span_danger("漆黑的魔爪从[player]胸口掏出一缕灵辉，献给了大巫妖！"), span_userdanger("魔爪从我胸口掏走了灵辉！大巫妖正用它愈合伤口！"))
	playsound(start, 'sound/magic/mark_det.ogg', 65, TRUE)
	fight.lich_fx(start, "lux_pull", 48, 5, enraged)
	fight.track_effect(new /obj/effect/temp_visual/z121_stolen_lux(null, fight, start, enraged))

/obj/effect/temp_visual/z121_stolen_lux
	name = "被夺走的灵辉"
	appearance_flags = RESET_COLOR
	plane = GAME_PLANE_UPPER
	duration = 0.7 SECONDS
	randomdir = FALSE
	var/datum/weakref/lich_ref
	var/red

/obj/effect/temp_visual/z121_stolen_lux/Initialize(mapload, datum/z121_lich_controller/fight, turf/start, enraged)
	. = ..()
	lich_ref = WEAKREF(fight)
	red = enraged
	icon = z121_lich_icon(32)
	icon_state = z121_lich_state("lux", red)
	// 回流附在巫妖身上，途中本体走动也能收到光点。治疗已在窃取成功时结算。
	pixel_x = (start.x - fight.boss.x) * world.icon_size
	pixel_y = (start.y - fight.boss.y) * world.icon_size
	transform = matrix().Turn(delta_to_angle(-pixel_x, -pixel_y))
	fight.boss.vis_contents += src
	animate(src, pixel_x = 0, pixel_y = 0, time = duration, easing = QUAD_EASING | EASE_IN)

/obj/effect/temp_visual/z121_stolen_lux/timed_out()
	var/datum/z121_lich_controller/fight = lich_ref?.resolve()
	if(!QDELETED(src) && fight?.battle_open())
		fight.lich_fx(get_turf(fight.boss), "lux_absorb", 48, 5, red)
	return ..()
