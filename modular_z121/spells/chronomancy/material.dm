// 晶尘按施法者区分。刷新同格的到期时间，不叠加图层或另开处理循环。
/datum/component/chronomancy
	var/list/owned_crystal_dust = list()

/obj/effect/chrono_dust
	name = "晶尘"
	desc = "细小的晶屑浮在地表，强化创造者的物质法术。创造者站在自己的晶尘中时，智力提高 2 点。"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "dust"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = BELOW_MOB_LAYER
	var/mob/living/maker
	var/expires

/atom/movable/screen/alert/status_effect/buff/chrono_dust_focus
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "晶尘凝神"
	desc = "站在自己的晶尘中，智力提高 2 点。离开晶尘即失效。"
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "ashes"

/datum/status_effect/buff/chrono_dust_focus
	id = "chrono_dust_focus"
	duration = -1
	tick_interval = -1
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_dust_focus
	effectedstats = list(STATKEY_INT = 2)

/datum/component/chronomancy/proc/sync_dust_focus()
	var/mob/living/H = parent
	if(!mage || QDELETED(H))
		return
	var/active = H.has_status_effect(/datum/status_effect/buff/chrono_dust_focus)
	if(H.stat != DEAD && isturf(H.loc) && chrono_dust_at(H, H.loc))
		if(!active)
			H.apply_status_effect(/datum/status_effect/buff/chrono_dust_focus)
	else if(active)
		H.remove_status_effect(/datum/status_effect/buff/chrono_dust_focus)

/obj/effect/chrono_dust/Destroy()
	var/mob/living/H = maker
	if(!QDELETED(H))
		var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
		if(C)
			C.owned_crystal_dust -= src
			if(H.loc == loc)
				C.sync_dust_focus()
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
	var/dust_duration = chrono_focus(H, /obj/item/rogueweapon/woodstaff/implement/greater/constant) ? 15 SECONDS : 12 SECONDS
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
		var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
		if(C)
			C.owned_crystal_dust += D
		addtimer(CALLBACK(D, TYPE_PROC_REF(/obj/effect/chrono_dust, expire)), dust_duration)
		if(H.loc == T)
			C?.sync_dust_focus()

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
	desc = "慢速贯穿 7 格 · 晶尘 12 秒 · 自身智力 +2\n120 / 90 / 60 凿伤 · 穿甲 2\n已有晶尘　伤害 +25% · 穿甲 3\n建筑 60 钝伤"
	fluff_desc = "贯穿至 7 格，可命中倒地者，第三个目标起伤害不再递减。延时引爆自有屏障，穿过建筑不削减威力。先判定晶尘加成，再铺尘。"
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
	var/obj/projectile/magic/time_bolt/material/ashes/P = new(get_turf(H))
	P.firer = H
	P.set_spell_aim(H)
	P.preparePixelProjectile(T, get_turf(H))
	playsound(H, 'sound/magic/charged.ogg', 48, TRUE)
	P.fire()
	return TRUE

// 两种物质弹体按经过的格子结算，不因碰撞、倒地、格挡或命中人数提前终止。
/obj/projectile/magic/time_bolt/material
	movement_type = FLYING | UNSTOPPABLE
	// 斜射按像素消耗射程，实际终点由 Move 按地图格数确定。
	range = 11
	var/flight_tiles = 7
	var/turf/trail_tile
	var/was_dusty = FALSE
	var/list/observation = list()

/obj/projectile/magic/time_bolt/material/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(!isliving(target))
		return FALSE
	var/mob/living/L = target
	return L.stat != DEAD && ..(target, passthrough, TRUE, ignore_loc)

/obj/projectile/magic/time_bolt/material/Bump(atom/A)
	// Enter 在真正入格之前就会触发碰撞。只在入格后结算，避免抢先消耗晶尘。
	if(isliving(A) && trail_tile == loc && A.loc == loc && can_hit_target(A, permutated))
		return process_hit(loc, A)

/obj/projectile/magic/time_bolt/material/proc/alter_tile(turf/T)
	if(was_dusty)
		chrono_reshape_dust(firer, T)

/obj/projectile/magic/time_bolt/material/Move(atom/newloc, dir = NONE)
	// 弹道已经给出了下一格。避免移动系统把对角移动拆成随机的横纵步。
	. = ..(newloc, NONE)
	if(!. || QDELETED(src) || !fired || !isliving(firer))
		return
	var/turf/T = get_turf(src)
	if(!T || trail_tile == T)
		return
	trail_tile = T
	was_dusty = !!chrono_dust_at(firer, T)
	alter_tile(T)
	for(var/mob/living/L in T.contents.Copy())
		if(QDELETED(src))
			return
		if(can_hit_target(L, permutated))
			process_hit(T, L)
	if(!QDELETED(src))
		damage_building_tile(T)
		// 由原生 Range 在本次像素移动结束后回收，避免提前删除轨迹。
		if(get_dist(starting, src) >= flight_tiles)
			range = 1

/obj/projectile/magic/time_bolt/material/resolve_impact(atom/target, pointblank = FALSE)
	var/power = base_damage * (1 - 0.25 * min(penetrated_hits, 2))
	damage = round(power * (was_dusty ? 1.25 : 1) + 0.5)
	. = ..()
	if(. == BULLET_ACT_HIT || . == BULLET_ACT_FORCE_PIERCE)
		if(was_dusty)
			chrono_observe(firer, observation)
		penetrated_hits++

/obj/projectile/magic/time_bolt/material/ashes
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
	building_damage = 60

/obj/projectile/magic/time_bolt/material/ashes/alter_tile(turf/T)
	armor_penetration = was_dusty ? 3 : 2
	if(!T.density)
		var/obj/structure/time_wall/W = locate() in T
		W?.trigger_burst(firer, observation = observation)
		scatter_chrono_dust(firer, T)

/datum/action/cooldown/spell/chrono/crystal
	allow_cross_z = TRUE
	name = "聚尘成锋"
	desc = "射程 7 格 · 预警 0.4 秒\n普通　单格 90 凿伤 · 穿甲 1\n晶尘　中心 110 · 周围八格 55 · 穿甲 3\n爆发后铺目标周围 3×3 晶尘"
	fluff_desc = "预警时锁定自有晶尘，本次强化只看预警时已有的自有晶尘。中心只受 110 直击，外围各受 55 范围伤害。晶锋无法用盾牌格挡，会延时引爆范围内的自有屏障，不伤自身，仍波及未同调的友军。建筑受 60 钝伤，强化后中心 90、外围 30。伤害、引爆和建筑结算后铺尘。"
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
	var/datum/z121_fight_wave/chrono/wave = new(H, TELEGRAPH_SKILLSHOT)
	for(var/turf/tile in tiles)
		time_fx(tile, "danger", 0, TELEGRAPH_SKILLSHOT, wave)
	playsound(T, 'sound/items/stonestone.ogg', 38, TRUE)
	addtimer(CALLBACK(src, PROC_REF(erupt), H, T, check_zone(H.zone_selected), tiles, enhanced, H.z), TELEGRAPH_SKILLSHOT)
	return TRUE

/obj/effect/time_fx/crystal_spire
	icon = 'modular_z121/spells/chronomancy/crystal.dmi'
	icon_state = "erupt"
	layer = ABOVE_ALL_MOB_LAYER
	pixel_y = -6

/datum/action/cooldown/spell/chrono/crystal/proc/erupt(mob/living/H, turf/T, zone, list/tiles, enhanced, caster_z)
	if(QDELETED(H) || H.stat == DEAD || !T || H.z != caster_z || owner != H)
		return
	var/list/observation = list()
	if(enhanced)
		chrono_observe(H, observation)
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
				time_hit(H, L, enhanced ? 110 : 90, "stab", enhanced ? 4 : 2, effect_name = name, aim_zone = zone, blockable_by_shield = FALSE)
			else if(enhanced)
				time_hit(H, L, 55, "stab", 4, effect_name = "晶尘爆裂", aim_zone = zone, blockable_by_shield = FALSE)
		var/obj/structure/time_wall/W = locate() in tile
		if(W)
			W.trigger_burst(H, structure_damage = enhanced ? (tile == T ? 90 : 30) : 60, observation = observation)
		chrono_damage_buildings(H, tile, enhanced ? (tile == T ? 90 : 30) : 60, name)
	scatter_chrono_dust(H, T, 1)

// 范围法术每格各结算一次，不伤地板、掉落物、地雷或其他物质屏障。
/proc/chrono_damage_buildings(mob/living/H, turf/T, amount, source_name)
	if(QDELETED(T) || amount <= 0)
		return
	for(var/obj/structure/S in T.contents.Copy())
		if(QDELETED(S) || (!S.density && !istype(S, /obj/structure/chrono_prop)) || istype(S, /obj/structure/time_wall) || istype(S, /obj/structure/chrono_mine))
			continue
		S.take_damage_from(H, amount, BRUTE, "blunt", FALSE, "with [source_name]")
	if(istype(T, /turf/closed/wall) && !QDELETED(T))
		T.take_damage(amount, BRUTE, "blunt", FALSE)
