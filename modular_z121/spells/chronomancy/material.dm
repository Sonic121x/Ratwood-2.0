// 晶尘按施法者区分。刷新同格的到期时间，不叠加图层或另开处理循环。
/obj/effect/chrono_dust
	name = "晶尘"
	desc = "细小的晶屑浮在地表，强化创造者的物质法术，使未与创造者同调的其他生物陷入时滞。"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "dust"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = BELOW_MOB_LAYER
	var/mob/living/maker
	var/expires

// 铺尘和踏入时立即生效。只有格内存在目标时才持续刷新，离开后沿用时滞自身的倒计时。
/obj/effect/chrono_dust/proc/apply_drag(mob/living/L)
	if(world.time >= expires || QDELETED(maker) || maker.stat == DEAD || maker.z != z)
		return FALSE
	if(QDELETED(L) || L == maker || L.stat == DEAD || L.loc != loc)
		return FALSE
	// 留在晶尘中的同调者仍算占格，解除或到期后无需重新踏入。
	if(!chrono_attuned(maker, L) && !L.anti_magic_check())
		L.apply_status_effect(/datum/status_effect/z121_arrow_frost/time_drag, 1 SECONDS)
	return TRUE

/obj/effect/chrono_dust/Crossed(atom/movable/AM, oldloc)
	. = ..()
	if(isliving(AM) && apply_drag(AM))
		START_PROCESSING(SSfastprocess, src)

/obj/effect/chrono_dust/process()
	var/occupied = FALSE
	for(var/mob/living/L in loc)
		if(apply_drag(L))
			occupied = TRUE
	if(!occupied)
		return PROCESS_KILL

/obj/effect/chrono_dust/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	maker = null
	return ..()

/obj/effect/chrono_dust/proc/expire()
	if(QDELETED(src))
		return
	if(world.time >= expires)
		qdel(src)
	else
		addtimer(CALLBACK(src, PROC_REF(expire)), expires - world.time)

/proc/chrono_dust_at(mob/living/H, turf/T)
	for(var/obj/effect/chrono_dust/D in T)
		if(D.maker == H && D.expires > world.time && !QDELETED(D))
			return D

/proc/scatter_chrono_dust(mob/living/H, turf/center, radius = 0)
	if(QDELETED(H) || H.stat == DEAD || !center)
		return
	var/dust_duration = 12 SECONDS
	for(var/turf/T in range(radius, center))
		if(T.density || (radius && !time_clear(center, T, radius)))
			continue
		var/obj/effect/chrono_dust/D = chrono_dust_at(H, T)
		if(D)
			D.expires = world.time + dust_duration
			continue
		D = new(T)
		D.maker = H
		D.expires = world.time + dust_duration
		addtimer(CALLBACK(D, TYPE_PROC_REF(/obj/effect/chrono_dust, expire)), dust_duration)
		for(var/mob/living/L in T)
			if(D.apply_drag(L))
				START_PROCESSING(SSfastprocess, D)

/// 物质屏障落点检查：允许可通行结构（如门）与无碰撞装饰，阻挡实体墙和密集障碍。
/proc/chrono_barrier_tile_blocked(turf/T)
	if(QDELETED(T) || !isopenturf(T) || T.density)
		return TRUE
	for(var/obj/O in T.contents)
		if(!O.density)
			continue
		if(istype(O, /obj/structure/time_wall))
			return TRUE
		if(istype(O, /obj/structure/mineral_door) || istype(O, /obj/structure/fence/door))
			continue
		return TRUE
	return FALSE

/// 物质重构的飞弹经过自有晶尘时，将晶尘重塑为一道物质屏障。
/proc/chrono_reshape_dust(mob/living/H, turf/T)
	if(QDELETED(H) || H.stat == DEAD || !T || QDELETED(T))
		return FALSE
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return FALSE
	var/obj/effect/chrono_dust/D = chrono_dust_at(H, T)
	if(QDELETED(D))
		return FALSE
	if(chrono_barrier_tile_blocked(T))
		return FALSE
	qdel(D)
	var/obj/structure/time_wall/W = new(T)
	W.maker = H
	C.track(C.walls, W)
	time_fx(T, "pulse", 0, 3)
	return TRUE

/datum/action/cooldown/spell/chrono/ashes
	name = "尘归尘"
	desc = "慢速贯穿 7 格 · 晶尘持续 12 秒 · 移动延迟 +20%\n120 / 90 / 60 凿伤 · 穿甲 2\n已有晶尘　伤害 +25% · 穿甲 3\n建筑 60 钝伤"
	fluff_desc = "沿途破坏屏障与建筑，不消耗贯穿次数，不削减威力。可命中倒地者。先判定晶尘加成，再铺尘。"
	invocations = list("万象崩解，尘归尘！")
	button_icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	button_icon_state = "ashes"
	charge_required = TRUE
	charge_time = 0.8 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 9 SECONDS
	cast_range = 7
	self_cast_possible = FALSE
	primary_resource_cost = 15
	strain = 8

/datum/action/cooldown/spell/chrono/ashes/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T || T == get_turf(H))
		return FALSE
	var/obj/projectile/magic/time_bolt/ashes/P = new(get_turf(H))
	P.firer = H
	P.def_zone = check_zone(H.zone_selected)
	P.true_aim = TRUE
	P.preparePixelProjectile(T, get_turf(H))
	playsound(H, 'sound/magic/charged.ogg', 48, TRUE)
	P.fire()
	return TRUE

/obj/projectile/magic/time_bolt/ashes
	name = "尘归尘"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "orb"
	nondirectional_sprite = TRUE
	damage = 120
	base_damage = 120
	speed = 2.5
	flag = "stab"
	woundclass = BCLASS_PICK
	armor_penetration = 2
	npc_simple_damage_mult = 1
	penetrations = 2
	building_damage = 60
	var/turf/trail_tile

/obj/projectile/magic/time_bolt/ashes/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(istype(target, /obj/structure/time_wall))
		return FALSE
	if(isliving(target))
		var/mob/living/L = target
		if(L.lying)
			direct_target = TRUE
	return ..()

/obj/projectile/magic/time_bolt/ashes/proc/leave_trail(turf/T)
	if(!T || trail_tile == T || !isliving(firer))
		return
	trail_tile = T
	was_dusty = !!chrono_dust_at(firer, T)
	if(!T.density)
		var/obj/structure/time_wall/W = locate() in T
		W?.shatter(firer)
		scatter_chrono_dust(firer, T)

/obj/projectile/magic/time_bolt/ashes/resolve_impact(atom/target, pointblank = FALSE)
	leave_trail(get_turf(target))
	var/power = base_damage * (1 - 0.25 * penetrated_hits)
	damage = round(power * (was_dusty ? 1.25 : 1) + 0.5)
	armor_penetration = was_dusty ? 3 : 2
	return ..()

/obj/projectile/magic/time_bolt/ashes/Move(atom/newloc, dir = NONE)
	. = ..()
	if(!. || QDELETED(src) || !fired)
		return
	var/turf/T = get_turf(src)
	leave_trail(T)
	damage_building_tile(T)
	for(var/mob/living/L in loc)
		if(L.stat != DEAD && can_hit_target(L, permutated, TRUE))
			process_hit(get_turf(src), L)
			break

/datum/action/cooldown/spell/chrono/crystal
	name = "聚尘成锋"
	desc = "射程 7 格 · 预警 0.4 秒\n普通　单格 90 凿伤 · 穿甲 1\n晶尘　中心 165 · 周围八格 55 · 穿甲 2"
	fluff_desc = "预警时锁定自有晶尘。中心受 110 直击和 55 范围伤害。晶锋无法用盾牌格挡，会击碎范围内的屏障，不伤自身，仍波及未同调的友军。建筑受 60 钝伤，强化后中心 90、外围 30。"
	invocations = list("聚尘成锋，破土而出！")
	button_icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	button_icon_state = "spire"
	charge_required = TRUE
	charge_time = 0.3 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 4.5 SECONDS
	cast_range = 7
	primary_resource_cost = 9
	strain = 5

/datum/action/cooldown/spell/chrono/crystal/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	// 预警与爆发共用同一组格子，期间新增或消散的晶尘不改变范围。
	var/enhanced = !!chrono_dust_at(H, T)
	var/list/tiles = list(T)
	if(enhanced)
		for(var/turf/tile in range(1, T))
			if(tile != T && time_clear(T, tile, 1))
				tiles += tile
	var/list/wall_radii = list()
	var/datum/z121_fight_wave/chrono/wave = new(H, 4)
	for(var/turf/tile in tiles)
		time_fx(tile, "danger", 0, 4, wave)
		var/obj/structure/time_wall/W = locate() in tile
		if(W)
			wall_radii[W] = W.burst_radius(H)
			W.warn_burst(wall_radii[W], 4, H)
	playsound(T, 'sound/items/stonestone.ogg', 38, TRUE)
	addtimer(CALLBACK(src, PROC_REF(erupt), H, T, check_zone(H.zone_selected), tiles, enhanced, wall_radii), 4)
	return TRUE

/obj/effect/time_fx/crystal_spire
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "erupt"
	layer = ABOVE_ALL_MOB_LAYER
	pixel_y = -6

/datum/action/cooldown/spell/chrono/crystal/proc/erupt(mob/living/H, turf/T, zone, list/tiles, enhanced, list/wall_radii)
	if(QDELETED(H) || H.stat == DEAD || !T || T.z != H.z || owner != H)
		return
	var/eruption_text = enhanced ? "晶尘沸腾，成片晶锋破土而出！" : "一簇晶锋刺穿地面！"
	T.visible_message(span_danger(eruption_text))
	playsound(T, 'sound/magic/charged.ogg', 48, TRUE)
	new /obj/effect/temp_visual/spell_impact(T, "#b39aff", SPELL_IMPACT_MEDIUM)
	for(var/turf/tile in tiles)
		var/obj/effect/time_fx/crystal_spire/F = new(tile)
		animate(F, pixel_y = 0, time = 2)
		QDEL_IN(F, 10)
		time_fx(tile, "shards", 0, 6)
		for(var/mob/living/L in tile)
			if(L == H || chrono_attuned(H, L))
				continue
			if(tile == T)
				time_hit(H, L, enhanced ? 110 : 90, "stab", enhanced ? 3 : 2, effect_name = name, aim_zone = zone, blockable_by_shield = FALSE)
			if(enhanced)
				time_hit(H, L, 55, "stab", 3, effect_name = "晶尘爆裂", aim_zone = zone, blockable_by_shield = FALSE)
		var/obj/structure/time_wall/W = locate() in tile
		if(W)
			W.shatter(H, wall_radii[W])
		chrono_damage_buildings(H, tile, enhanced ? (tile == T ? 90 : 30) : 60, name)

// 范围法术每格各结算一次，不伤地板、掉落物、地雷或其他物质屏障。
/proc/chrono_damage_buildings(mob/living/H, turf/T, amount, source_name)
	if(QDELETED(T) || amount <= 0)
		return
	for(var/obj/structure/S in T.contents.Copy())
		if(QDELETED(S) || !S.density || istype(S, /obj/structure/time_wall) || istype(S, /obj/structure/chrono_mine))
			continue
		S.take_damage_from(H, amount, BRUTE, "blunt", FALSE, "with [source_name]")
	if(istype(T, /turf/closed/wall) && !QDELETED(T))
		T.take_damage(amount, BRUTE, "blunt", FALSE)
