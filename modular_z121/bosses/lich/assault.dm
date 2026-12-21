// 索魂的追踪对象只归本枚光球持有。控制器照常丢失视野、搜索和选敌。
/datum/z121_lich_controller
	var/list/soul_flights = list()

/datum/z121_lich_controller/proc/update_souls()
	if(!length(soul_flights))
		return
	for(var/obj/effect/z121_lich_soul/orb as anything in soul_flights.Copy())
		if(!QDELETED(orb))
			orb.advance()

/datum/z121_lich_controller/proc/clear_souls()
	for(var/obj/effect/z121_lich_soul/orb as anything in soul_flights.Copy())
		qdel(orb)

/datum/z121_lich_cast/souls
	label = "索魂魔咒"
	warning = "索魂魔咒！幽青面印将引来穿墙追踪的亡魂，准备偏转或施展空间屏障！"
	charge_sound = 'sound/magic/mark_max.ogg'
	impact_sound = 'sound/magic/vlightning.ogg'
	major = FALSE
	// 蓄力时没有地面伤害，实际碰撞由各自的光球处理。
	harmless = TRUE
	windup = 1.5 SECONDS
	cooldown = 5 SECONDS
	damage = 60
	armor_bypass = 0.2
	var/list/charging = list()

/datum/z121_lich_cast/souls/select_tiles()
	if(controller.phase < 2)
		return
	var/list/candidates = controller.visible_players.Copy()
	candidates |= controller.down_targets
	if(controller.focus)
		candidates |= controller.focus
	for(var/obj/effect/z121_lich_soul/orb as anything in controller.soul_flights)
		candidates -= orb.prey?.resolve()
	while(length(candidates) && length(charging) < 3)
		var/mob/living/chosen
		for(var/mob/living/player in candidates)
			if(!controller.soul_target(player) || !controller.can_see_unit(player))
				continue
			if(player == controller.focus)
				chosen = player
				break
			if(!chosen || controller.threat[player] > controller.threat[chosen])
				chosen = player
		if(!chosen)
			break
		candidates -= chosen
		charging += new /obj/effect/z121_lich_soul(null, controller, chosen, damage, armor_bypass, red)
	if(length(charging))
		tiles += origin

/datum/z121_lich_cast/souls/release()
	for(var/obj/effect/z121_lich_soul/orb as anything in charging)
		if(!QDELETED(orb))
			var/mob/living/player = orb.prey?.resolve()
			if(player)
				orb.transform = matrix().Turn(Get_Angle(controller.boss, player))
			orb.forceMove(origin)
	charging.Cut()

/datum/z121_lich_cast/souls/Destroy()
	// 被打断时撤下尚未发射的印记；已出手的光球随遭遇清理。
	for(var/obj/effect/z121_lich_soul/orb as anything in charging)
		if(!QDELETED(orb))
			qdel(orb)
	charging.Cut()
	return ..()

/obj/effect/z121_lich_soul
	name = "索魂魔咒"
	layer = ABOVE_MOB_LAYER
	plane = GAME_PLANE_UPPER
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/z121_lich_controller/controller
	var/datum/weakref/prey
	var/obj/effect/z121_lich_fx/mark
	var/next_step = 0
	var/power
	var/armor_bypass
	var/red

/obj/effect/z121_lich_soul/Initialize(mapload, datum/z121_lich_controller/encounter, mob/living/player, amount, bypass, enraged)
	. = ..()
	if(!encounter || !player)
		return INITIALIZE_HINT_QDEL
	controller = encounter
	controller.soul_flights += src
	prey = WEAKREF(player)
	power = amount
	armor_bypass = bypass
	red = enraged
	icon = z121_lich_icon(32)
	icon_state = z121_lich_state("soul", red)
	mark = new(null, "soul_mark", 32, red)
	mark.plane = GAME_PLANE_UPPER
	player.vis_contents += mark
	RegisterSignal(player, list(COMSIG_QDELETING, COMSIG_LIVING_DEATH, COMSIG_MOB_LOGOUT), PROC_REF(lose_prey))
	RegisterSignal(player, COMSIG_MOVABLE_MOVED, PROC_REF(check_boundary))
	to_chat(player, span_userdanger("大巫妖锁定了我的灵魂！墙壁与隐身都无法摆脱幽青的亡魂！"))

/obj/effect/z121_lich_soul/Destroy()
	if(controller)
		controller.soul_flights -= src
		controller = null
	QDEL_NULL(mark)
	prey = null
	return ..()

/obj/effect/z121_lich_soul/proc/lose_prey()
	SIGNAL_HANDLER
	qdel(src)

/obj/effect/z121_lich_soul/proc/check_boundary(mob/living/player)
	SIGNAL_HANDLER
	if(!isturf(player.loc) || !controller?.in_arena(player))
		qdel(src)

// 只允许这枚追踪光球穿过厅内的普通实体。空间墙、王座厅边界和单向屏障不可穿过。
/obj/effect/z121_lich_soul/proc/can_cross(turf/tile)
	return controller.in_arena(tile) && !(locate(/obj/effect/forcefield/z121_spatial_barrier) in tile)

/obj/effect/z121_lich_soul/proc/advance()
	var/mob/living/player = prey?.resolve()
	if(!controller?.battle_open() || !controller.soul_target(player))
		qdel(src)
		return
	// 引导期间只有玩家身上的符印。计时单独限速，避免法术唤醒和常规处理同拍推进两次。
	if(!loc || world.time < next_step)
		return
	next_step = world.time + 0.2 SECONDS
	if(!can_cross(loc))
		controller.lich_fx(loc, "soul_break", 32, 5, red)
		qdel(src)
		return
	for(var/i in 1 to 2)
		if(loc == player.loc)
			break
		var/direction = get_dir(src, player)
		transform = matrix().Turn(dir2angle(direction))
		var/turf/destination = get_step(src, direction)
		if(!can_cross(destination) || (destination.x != x && destination.y != y && !can_cross(locate(x, destination.y, z)) && !can_cross(locate(destination.x, y, z))))
			controller.lich_fx(loc, "soul_break", 32, 5, red)
			qdel(src)
			return
		forceMove(destination)
		if(QDELETED(src))
			return
	if(loc != player.loc)
		return
	if(!player.z121_has_spatial_barrier() && !player.anti_magic_check() && !player.guard_deflect_spell(name, FALSE, controller.boss, FALSE))
		controller.lich_fx(loc, "soul_hit", 32, 5, red)
		playsound(loc, 'sound/magic/mark_det.ogg', 65, TRUE)
		var/blocked = player.run_armor_check(BODY_ZONE_CHEST, "blunt", damage = power, blade_dulling = BCLASS_BLUNT, intdamfactor = BLUNT_DEFAULT_INT_DAMAGEFACTOR, no_debuff = TRUE)
		player.apply_damage(power, BRUTE, BODY_ZONE_CHEST, z121_lich_armor_block(blocked, power, armor_bypass), spread_damage = TRUE)
	else if(!QDELETED(src))
		controller.lich_fx(loc, "soul_break", 32, 5, red)
	qdel(src)

/datum/z121_lich_cast/sweep
	label = "冥刃横扫"
	warning = "冥刃横扫！快向两侧避开紫色刀光！"
	impact_sound = 'sound/magic/soulshot.ogg'
	windup = 1.4 SECONDS
	cooldown = 10 SECONDS
	damage = 70
	armor_bypass = 0.2
	var/beam_dir

/datum/z121_lich_cast/sweep/reachable(turf/tile)
	return tile && controller.area_clear(origin, tile)

/datum/z121_lich_cast/sweep/select_tiles()
	if(controller.phase < 3 || !controller.can_see_unit(controller.focus) || !reachable(aim))
		return
	var/distance = get_dist(origin, aim)
	if(!distance || distance > 12)
		return
	// 延长起手时的瞄准线，每个截面恰好三格；不随目标移动重画。
	var/dx = aim.x - origin.x
	var/dy = aim.y - origin.y
	var/horizontal = abs(dx) >= abs(dy)
	beam_dir = horizontal ? (dx > 0 ? EAST : WEST) : (dy > 0 ? NORTH : SOUTH)
	for(var/i in 1 to 12)
		var/cx = origin.x + round(dx * i / distance, 1)
		var/cy = origin.y + round(dy * i / distance, 1)
		for(var/offset in -1 to 1)
			var/turf/tile = locate(cx + (horizontal ? 0 : offset), cy + (horizontal ? offset : 0), origin.z)
			if(reachable(tile))
				tiles += tile

/datum/z121_lich_cast/sweep/show_impact(turf/tile)
	var/obj/effect/z121_lich_fx/segment = controller.lich_fx(tile, "sweep", 32, 5, red)
	segment.setDir(beam_dir)

/datum/z121_lich_cast/sweep/hit(mob/living/victim, factor)
	var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "slash", damage = damage, blade_dulling = BCLASS_CUT, intdamfactor = 1, no_debuff = TRUE)
	victim.apply_damage(damage, BRUTE, BODY_ZONE_CHEST, z121_lich_armor_block(blocked, damage, armor_bypass), spread_damage = TRUE)

/datum/z121_lich_cast/repulse
	label = "亡者斥退"
	warning = "亡者斥退！大巫妖周围的魔力即将爆发！"
	major = FALSE
	windup = 0.8 SECONDS
	cooldown = 12 SECONDS
	damage = 30

/datum/z121_lich_cast/repulse/reachable(turf/tile)
	return tile && controller.area_clear(origin, tile)

/datum/z121_lich_cast/repulse/select_tiles()
	var/nearby = 0
	for(var/mob/living/enemy in range(2, origin))
		if(controller.can_see_unit(enemy) && reachable(enemy.loc))
			nearby++
			if(nearby >= 2)
				break
	if(nearby < 2)
		return
	for(var/turf/tile in range(3, origin))
		if(reachable(tile))
			tiles += tile

/datum/z121_lich_cast/repulse/release()
	controller.lich_fx(origin, "repulse", 96, 6, red)
	return ..()

/datum/z121_lich_cast/repulse/hit(mob/living/victim, factor)
	..()
	if(!QDELETED(src))
		controller?.push_away(victim, origin)

// 亡者斥退和拒近只共用逐格位移，各自结算目标、伤害和冷却。
/datum/z121_lich_controller/proc/push_away(mob/living/victim, turf/origin)
	if(!can_receive_attack(victim) || victim.loc == origin)
		return
	var/direction = get_dir(origin, victim)
	for(var/i in 1 to 2)
		if(!forced_step(victim, direction) || !can_receive_attack(victim))
			return

// 震退和暗日都走原生 Move。斜移会拆成两步，两条路径都不能撞人、拐出大厅或从楼梯换层。
/datum/z121_lich_controller/proc/forced_step(mob/living/victim, direction)
	if(victim.buckled || victim.anchored || length(victim.buckled_mobs))
		return FALSE
	var/turf/from = victim.loc
	var/turf/destination = get_step(from, direction)
	if(!vacant(destination) || !destination.can_traverse_safely(victim) || (transfer_edges(from, TRUE) & direction) != direction)
		return FALSE
	if(from.x != destination.x && from.y != destination.y)
		var/turf/vertical = locate(from.x, destination.y, from.z)
		var/turf/horizontal = locate(destination.x, from.y, from.z)
		if(!vacant(vertical) || !vacant(horizontal) || !vertical.can_traverse_safely(victim) || !horizontal.can_traverse_safely(victim))
			return FALSE
		if(!(transfer_edges(vertical, TRUE) & get_dir(vertical, destination)) || !(transfer_edges(horizontal, TRUE) & get_dir(horizontal, destination)))
			return FALSE
	if(victim.pulling)
		victim.stop_pulling()
	return victim.Move(destination, direction) && !QDELETED(src) && !QDELETED(victim) && victim.loc == destination
