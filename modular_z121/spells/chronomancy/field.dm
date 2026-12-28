/datum/status_effect/z121_arrow_frost/time_drag
	id = "chrono_drag"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/chrono_drag
	slow_factor = 1.2

/datum/status_effect/chrono_shift_immune
	id = "chrono_shift_immune"
	duration = 2 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_shift_immune

/datum/status_effect/debuff/chrono_tethered
	id = "chrono_tethered"
	duration = 12 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/debuff/chrono_tethered
	var/obj/effect/time_field/source

// 与战阵符文一样，通过非阻路结构的标准攻击流程结算耐久。
/obj/structure/chrono_construct
	anchored = TRUE
	density = FALSE
	obj_flags = CAN_BE_HIT
	mouse_opacity = MOUSE_OPACITY_ICON
	attacked_sound = 'sound/magic/magic_nulled.ogg'
	max_integrity = 50

/obj/structure/chrono_construct/examine(mob/user)
	. = ..()
	. += span_notice("耐久 [obj_integrity]/[max_integrity]。可用武器击碎。")

/obj/structure/chrono_construct/obj_destruction(damage_flag)
	visible_message(span_notice("[src]被击碎，化作点点微光。"))
	time_fx(src, "shards", 0, 4)
	return ..()

/obj/structure/time_echo
	parent_type = /obj/structure/chrono_construct
	name = "时间残影"
	desc = "凝固在这一刻的身影，仍能替创造者挥剑或放箭。"
	var/mob/living/owner
	var/obj/effect/time_field/tether

/obj/structure/time_echo/Destroy()
	QDEL_NULL(tether)
	return ..()

/obj/structure/time_echo/proc/try_dispel(mob/user)
	if(QDELETED(src) || !owner || user != owner || !ishuman(user))
		return FALSE
	var/mob/living/carbon/human/H = user
	if(H.stat || H.z != z || get_dist(H, src) > 7)
		return FALSE
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || !(src in C.echoes))
		return FALSE
	H.visible_message(span_notice("[H]挥手驱散了一道时间残影。"), span_notice("我驱散了一道时间残影。"))
	C.take_echo(src)
	return TRUE

/obj/structure/time_echo/attack_right(mob/user)
	return try_dispel(user)

/obj/structure/time_echo/examine(mob/user)
	. = ..()
	if(ishuman(owner))
		. += span_notice("[owner]留下了这道残影。创造者可在七格内右键驱散待命的残影。")

/mob/living/carbon/human/RightClickOn(atom/A, params)
	if(istype(A, /obj/structure/time_echo))
		var/obj/structure/time_echo/E = A
		if(E.try_dispel(src))
			return TRUE
	return ..()

/obj/structure/time_wall
	name = "物质屏障"
	desc = "暗紫色的晶岩在半空中紧密咬合。符文转红时即将爆裂。碎片与晶尘波及周围一格，屏障位于晶尘中时扩大到两格。"
	icon = 'modular_z121/spells/chronomancy/time_wall.dmi'
	icon_state = "wall"
	anchored = TRUE
	density = TRUE
	max_integrity = 90
	var/mob/living/maker
	var/summoned = FALSE
	var/detonating = FALSE
	var/mob/living/impact_caster

/obj/structure/time_wall/CanPass(atom/movable/mover, turf/target)
	if(istype(mover, /obj/projectile/magic/time_bolt/ashes))
		return TRUE
	if(istype(mover, /obj/projectile/magic/time_bolt))
		var/obj/projectile/magic/time_bolt/P = mover
		if(P.reconstruct && P.firer == maker)
			return TRUE
	return ..()

/obj/structure/time_wall/Initialize(mapload)
	. = ..()
	QDEL_IN(src, 18 SECONDS)

/obj/structure/time_wall/examine(mob/user)
	. = ..()
	var/maker_name = (maker && !QDELETED(maker)) ? "[maker]" : "无"
	var/detonate_state = detonating ? "正在引爆" : "尚未引爆"
	. += span_notice("创造者：[maker_name]。")
	. += span_notice("当前耐久：[obj_integrity]/[max_integrity]，[detonate_state]。")
	var/radius = burst_radius()
	. += span_notice("碎片 90 凿伤，穿甲 [radius == 2 ? 3 : 1]。爆炸与铺尘半径 [radius] 格。")

/obj/structure/time_wall/proc/burst_radius(mob/living/trigger)
	var/turf/T = get_turf(src)
	if(chrono_dust_at(maker, T) || (trigger && trigger != maker && chrono_dust_at(trigger, T)))
		return 2
	return 1

/obj/structure/time_wall/proc/burst_tiles(radius)
	var/turf/center = get_turf(src)
	var/list/tiles = list()
	for(var/turf/T in range(radius, center))
		if(T == center || time_clear(center, T, radius, maker))
			tiles += T
	return tiles

/obj/structure/time_wall/proc/warn_burst(radius, duration, mob/living/trigger)
	var/datum/z121_fight_wave/chrono/wave = new(maker, duration, "屏障碎片", trigger)
	for(var/turf/T in burst_tiles(radius))
		time_fx(T, "danger", 0, duration, wave)

// 逆时飞弹、重构直射可能通过原生弹体伤害打碎他人的屏障。只在本次命中期间记录施法者。
/obj/structure/time_wall/bullet_act(obj/projectile/P)
	if(!istype(P, /obj/projectile/magic/time_bolt) || !isliving(P.firer))
		return ..()
	impact_caster = P.firer
	. = ..()
	impact_caster = null

/obj/structure/time_wall/obj_destruction(damage_flag)
	if(!QDELETED(maker) && !obj_destroyed)
		fragments(burst_radius(impact_caster), impact_caster)
	return ..()

// 先确定范围，再铺尘。time_hit 会扣除一点凿伤穿甲。
/obj/structure/time_wall/proc/fragments(radius, mob/living/trigger)
	var/penetration = radius == 2 ? 3 : 1
	var/list/tiles = burst_tiles(radius)
	// 按实际爆裂限音。即使连爆第一段提前消失，其余屏障也能正常发声。
	var/datum/component/chronomancy/C = maker.GetComponent(/datum/component/chronomancy)
	if(!C || world.time >= C.next_wall_sound)
		if(C)
			C.next_wall_sound = world.time + 2
		playsound(get_turf(src), 'sound/combat/hits/onglass/glassbreak (2).ogg', 55, TRUE)
	visible_message(span_danger("[maker]的[src]轰然碎裂，碎片扫过周围 [radius] 格！"))
	maker.log_message("屏障在([x], [y], [z])爆裂，半径 [radius] 格，90 凿伤，穿甲 [penetration]。", LOG_ATTACK)
	for(var/turf/T in tiles)
		time_fx(T, "shards", 0, 4)
		scatter_chrono_dust(maker, T)
		// 碎片是范围伤害。倒地和昏迷者与站立者一样逐格结算，不走弹体碰撞。
		for(var/mob/living/L in T)
			if(L != maker && L != trigger && !chrono_attuned(trigger, L))
				time_hit(maker, L, 90, "stab", penetration + 1, effect_name = "屏障碎片")
		chrono_damage_buildings(maker, T, 90, "屏障碎片")

/obj/structure/time_wall/proc/shatter(mob/living/trigger, radius)
	if(QDELETED(src) || obj_destroyed)
		return
	if(!QDELETED(maker))
		fragments(isnull(radius) ? burst_radius(trigger) : radius, trigger)
	qdel(src)

/proc/time_shift(turf/center, mob/living/L, pull, steps, mob/living/caster = null)
	if(!center || !L || QDELETED(L) || L.stat == DEAD || L.anchored || L.buckled || !isturf(L.loc) || L.mob_size > MOB_SIZE_HUMAN || L.anti_magic_check() || L.has_status_effect(/datum/status_effect/chrono_shift_immune))
		return FALSE
	var/direction = pull ? get_dir(L, center) : get_dir(center, L)
	if(pull)
		if(!direction)
			return FALSE
		steps = min(steps, get_dist(L, center))
	else if(!direction)
		direction = L.dir ? L.dir : pick(NORTH, SOUTH, EAST, WEST)
	if(steps <= 0)
		return FALSE
	var/turf/target = get_ranged_target_turf(L, direction, steps)
	if(!target)
		return FALSE
	return !!L.safe_throw_at(target, steps, 1, caster, spin = FALSE, force = MOVE_FORCE_STRONG)

/proc/time_anomaly(mob/living/H, turf/center, power, radius)
	if(power < 40)
		return
	time_fx(center, "paradox", radius)
	for(var/mob/M in range(radius, center))
		M.show_message(span_danger("时空在[center]剧烈翻涌！"))
	var/structure_damage = power >= 200 ? 100 : (power >= 160 ? 80 : (power >= 120 ? 60 : 40))
	for(var/turf/T in range(radius, center))
		if(time_clear(center, T, radius))
			chrono_damage_buildings(H, T, structure_damage, "稳定现实")
	for(var/mob/living/L in view(radius, center))
		if(L == H || chrono_attuned(H, L) || !time_clear(center, get_turf(L), radius) || L.stat == DEAD || L.anti_magic_check())
			continue
		var/dmg = 30
		var/pen = 2
		var/stamina = 10
		if(power >= 200)
			dmg = 160
			pen = 4
			stamina = 45
		else if(power >= 160)
			dmg = 120
			pen = 3
			stamina = 35
		else if(power >= 120)
			dmg = 95
			stamina = 25
		else if(power >= 80)
			dmg = 65
			stamina = 20
		L.stamina_add(stamina)
		if(power < 80 || power >= 120)
			L.apply_status_effect(/datum/status_effect/z121_arrow_frost/time_drag, power >= 120 ? 3 SECONDS : 2 SECONDS)
		time_hit(H, L, dmg, "stab", pen, effect_name = "稳定现实")
		if(power >= 200)
			L.OffBalance(1 SECONDS)
		else if(power >= 160)
			L.OffBalance(0.5 SECONDS)

/obj/effect/time_fx
	icon = 'modular_z121/spells/chronomancy/time_fx.dmi'
	layer = ABOVE_MOB_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/proc/time_fx(atom/center, style = "pulse", radius = 0, duration = 5, datum/z121_fight_wave/chrono/wave)
	if(!center || QDELETED(center))
		return
	for(var/turf/T in range(radius, center))
		if(radius > 0 && !time_clear(center, T, radius))
			continue
		var/obj/effect/time_fx/F = new(T)
		F.icon_state = style
		if(wave)
			F.z121_time_wave = wave
			wave.wake_observers(T)
		QDEL_IN(F, duration)

/obj/effect/time_field
	name = "时空涟漪"
	desc = "时空技艺留下的涟漪，会随施法方式凝成不同形态。"
	icon = 'icons/mob/actions/roguespells.dmi'
	icon_state = "convergence"
	color = "#8ACFFF"
	alpha = 185
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/mob/living/maker
	var/mob/living/tethered
	var/datum/beam/tether_beam
	var/extended = FALSE
	var/expires_at
	var/well = FALSE
	var/armed_at
	var/next_pulse = 0
	var/next_message = 0
	var/list/borders = list()

/obj/effect/time_field/Destroy()
	QDEL_NULL(tether_beam)
	STOP_PROCESSING(SSfastprocess, src)
	QDEL_LIST(borders)
	if(tethered && !QDELETED(tethered))
		playsound(get_turf(src), 'sound/magic/mark_det.ogg', 62, TRUE)
	if(tethered && !QDELETED(tethered))
		var/datum/status_effect/debuff/chrono_tethered/T = tethered.has_status_effect(/datum/status_effect/debuff/chrono_tethered)
		if(T && T.source == src)
			tethered.remove_status_effect(/datum/status_effect/debuff/chrono_tethered)
	maker = null
	tethered = null
	return ..()

/datum/component/chronomancy/proc/field(turf/T, gravity = FALSE, mob/living/link = null, duration = 12 SECONDS)
	var/obj/effect/time_field/F = new(T)
	F.mouse_opacity = MOUSE_OPACITY_ICON
	F.maker = parent
	F.well = gravity
	F.tethered = link
	F.expires_at = world.time + duration
	F.armed_at = world.time + (gravity ? 0 : 10)
	if(gravity)
		F.z121_time_wave = new(parent, null, "引力井")
		F.next_pulse = world.time
		F.name = "引力井"
		F.desc = "井边的尘土悬在半空。除施法者及其同调者外，四格内的生物会持续减速，每秒受到 10 点钝伤。穿过此处的「土归土」首目标伤害 +40 且穿甲 +1；「逆时飞弹」伤害 +40 且穿甲 +2。"
	else if(link)
		F.name = "空间系绳"
		F.tether_beam = F.Beam(link, icon_state = "chain", time = duration, beam_color = "#74DBFF", alpha = 210)
		F.desc = "时空涟漪凝成的空间系绳。目标距离系绳超过三格时每秒受伤，越远越痛。"
	F.color = gravity ? "#8ACFFF" : "#74DBFF"
	if(link)
		var/datum/status_effect/debuff/chrono_tethered/TS = link.apply_status_effect(/datum/status_effect/debuff/chrono_tethered)
		if(!TS)
			TS = link.has_status_effect(/datum/status_effect/debuff/chrono_tethered)
		if(TS)
			TS.source = F
			TS.duration = world.time + 12 SECONDS
	track(fields, F)
	START_PROCESSING(SSfastprocess, F)
	return F

/datum/component/chronomancy/proc/gravity_well_covers_turf(mob/living/H, turf/T)
	if(!H || !T)
		return FALSE
	for(var/obj/effect/time_field/F in fields)
		if(QDELETED(F) || !F.well || F.maker != H)
			continue
		if(time_clear(F, T, 4))
			return TRUE
	return FALSE

/obj/effect/time_field/process()
	if(world.time >= expires_at || QDELETED(maker) || maker.stat == DEAD || maker.z != z)
		qdel(src)
		return
	if(world.time < armed_at)
		return
	if(tethered)
		if(QDELETED(tethered) || tethered.z != z || tethered.stat == DEAD || chrono_attuned(maker, tethered))
			qdel(src)
		else
			armed_at = world.time + 10
			var/link_dist = get_dist(src, tethered)
			if(link_dist > 3)
				time_fx(src, "warning", 1)
				if(world.time >= next_message)
					next_message = world.time + 3 SECONDS
					tethered.visible_message(span_warning("[tethered]被空间系绳勒紧！"), span_warning("空间系绳勒紧了我！"))
					if(!QDELETED(maker))
						to_chat(maker, span_warning("你的空间系绳正在勒紧[tethered]。"))
				time_hit(maker, tethered, min(30, link_dist * 3), "stab", 3, effect_name = "空间系绳")
		return
	if(well)
		if(world.time >= next_pulse)
			next_pulse = world.time + 10
			time_fx(src, "gravity")
			var/hit_any = FALSE
			for(var/mob/living/L in view(4, src))
				if(L != maker && !chrono_attuned(maker, L) && L.stat != DEAD && time_clear(src, get_turf(L), 4))
					time_hit(maker, L, 10, "blunt", 0, effect_name = "引力井")
					hit_any = TRUE
			for(var/turf/T in view(4, src))
				if(!istype(T, /turf/closed/wall) && !(locate(/obj/structure) in T))
					continue
				if(time_clear(src, T, 4))
					chrono_damage_buildings(maker, T, 10, "引力井")
			if(hit_any && world.time >= next_message)
				next_message = world.time + 3 SECONDS
				visible_message(span_warning("[src]向内猛拽着周围的一切！"))
				if(!QDELETED(maker))
					to_chat(maker, span_notice("引力井正在牵引周围的生物。"))
		for(var/mob/living/slow_target in view(4, src))
			if(slow_target != maker && !chrono_attuned(maker, slow_target) && slow_target.stat != DEAD && !slow_target.anti_magic_check() && time_clear(src, get_turf(slow_target), 4))
				slow_target.apply_status_effect(/datum/status_effect/z121_arrow_frost/time_drag, 1 SECONDS)


/obj/projectile/magic/time_bolt
	name = "时流尖刺"
	desc = "时空法师以时间技艺凝聚射出的投射物。"
	icon = 'icons/obj/magic_projectiles.dmi'
	icon_state = "arcyne_bolt"
	damage = 25
	nodamage = FALSE
	damage_type = BRUTE
	woundclass = BCLASS_BLUNT
	flag = "blunt"
	range = 7
	speed = 2
	guard_deflectable = TRUE
	var/penetrations = 0
	var/list/shared_hits
	var/shared_cap = 0
	var/base_damage = 0
	var/penetrated_hits = 0
	var/reconstruct = FALSE
	var/building_damage = 0
	var/turf/last_building_turf
	var/turf/reshape_tile
	var/was_dusty = FALSE

/obj/projectile/magic/time_bolt/play_living_hitsound(atom/source)
	if(flag != "stab" && flag != "blunt")
		return ..()
	if(damage > 0 && !nodamage)
		chrono_impact_sound(firer, source, flag)

/obj/projectile/magic/time_bolt/prehit(atom/target)
	if(isliving(target))
		var/mob/living/L = target
		if(L.stat == DEAD)
			return FALSE
	if(target == firer || chrono_attuned(firer, target) || (shared_cap == 0 && shared_hits && (target in shared_hits)))
		return FALSE
	return ..()

/obj/projectile/magic/time_bolt/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(chrono_attuned(firer, target))
		return FALSE
	if(reconstruct && istype(target, /obj/structure/time_wall))
		var/obj/structure/time_wall/W = target
		if(W.maker == firer)
			return FALSE
	return ..()

/obj/projectile/magic/time_bolt/proc/damage_building_tile(turf/T)
	if(building_damage <= 0 || !T || T == last_building_turf)
		return
	last_building_turf = T
	var/mob/living/user = isliving(firer) ? firer : null
	chrono_damage_buildings(user, T, building_damage, name)

// 相邻生物可能在 Move 返回前触发碰撞。入格和命中共用一次晶尘判定。
/obj/projectile/magic/time_bolt/proc/reshape_tile_dust(turf/T)
	if(!reconstruct || !T || T == reshape_tile || !isliving(firer))
		return
	reshape_tile = T
	was_dusty = !!chrono_dust_at(firer, T)
	if(was_dusty)
		chrono_reshape_dust(firer, T)

/obj/projectile/magic/time_bolt/resolve_impact(atom/target, pointblank = FALSE)
	if(temporary_unstoppable_movement)
		temporary_unstoppable_movement = FALSE
		DISABLE_BITFIELD(movement_type, UNSTOPPABLE)
	var/turf/impact_tile = get_turf(target)
	reshape_tile_dust(impact_tile)
	// 原生 obj.bullet_act 会再扣一次弹体伤害，建筑命中只走专用结算。
	if(building_damage && ((istype(target, /obj/structure) && !istype(target, /obj/structure/time_wall) && target.density) || istype(target, /turf/closed/wall)))
		damage_building_tile(impact_tile)
		return BULLET_ACT_HIT
	if(reconstruct && isliving(target))
		var/base_hit = round(base_damage * (1 - 0.25 * penetrated_hits) + 0.5)
		damage = was_dusty ? round(base_hit * 1.25 + 0.5) : base_hit
	if(isliving(target))
		var/mob/living/L = target
		if(L.anti_magic_check())
			L.visible_message(span_warning("[src]在[L]身上消散了！"), span_warning("[src]在我身上消散了！"))
			return BULLET_ACT_BLOCK
	if(shared_hits && isliving(target))
		if(shared_cap > 0)
			var/dealt = shared_hits[target] || 0
			var/hit_damage = dealt == 0 ? base_damage : (dealt == base_damage ? round(base_damage * 0.65) : round(base_damage * 0.4))
			var/remaining = shared_cap - dealt
			damage = remaining > 0 ? min(hit_damage, remaining) : 0
			shared_hits[target] = dealt + damage
		else
			shared_hits |= target
	. = ..(target, FALSE)
	if(isliving(target) && (. == BULLET_ACT_HIT || . == BULLET_ACT_FORCE_PIERCE))
		time_fx(target, "hit")
	if(. == BULLET_ACT_HIT && penetrations > 0 && isliving(target) && !QDELETED(src))
		penetrations--
		penetrated_hits++
		damage = round(base_damage * max(0, 1 - 0.25 * penetrated_hits))
		return BULLET_ACT_FORCE_PIERCE

/obj/projectile/magic/time_bolt/Move(atom/newloc, dir = NONE)
	. = ..()
	if(. && !QDELETED(src) && fired && reconstruct)
		reshape_tile_dust(get_turf(src))

// 倒地者不一定触发碰撞。沿途和起点均走原投射物结算，沿用去重、抗魔与贯穿次数。
/obj/projectile/magic/time_bolt/reverse
	var/checked_start = FALSE

/obj/projectile/magic/time_bolt/reverse/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(isliving(target))
		var/mob/living/L = target
		if(L.stat == DEAD)
			return FALSE
		if(L.lying)
			return ..(target, passthrough, TRUE, ignore_loc)
	return ..()

/obj/projectile/magic/time_bolt/reverse/proc/check_tile(include_standing = FALSE)
	for(var/mob/living/L in loc)
		if((include_standing || L.lying) && can_hit_target(L, permutated))
			process_hit(get_turf(src), L)
			return

/obj/projectile/magic/time_bolt/reverse/pixel_move(trajectory_multiplier, hitscanning = FALSE)
	if(!checked_start)
		checked_start = TRUE
		// 投射物从目标格内部发射，站立者也不会触发入格碰撞。
		check_tile(TRUE)
		if(QDELETED(src))
			return
	return ..()

/obj/projectile/magic/time_bolt/reverse/Move(atom/newloc, dir = NONE)
	. = ..()
	if(. && !QDELETED(src) && fired)
		check_tile()

/proc/time_fire(mob/living/H, atom/origin, atom/aim, amount, pierce = 0, list/hits = null, shards = FALSE, kind = "stab", pen = 2, cap = 0, angle_offset = 0, reconstruct = FALSE, effect_name = null, aim_zone = null, reverse_bolt = FALSE, empowered = FALSE, building_damage = 0)
	var/turf/start = get_turf(origin)
	if(!start || !get_turf(aim) || start == get_turf(aim) || start.z != aim.z)
		return FALSE
	var/obj/projectile/magic/time_bolt/P
	if(reverse_bolt)
		P = new /obj/projectile/magic/time_bolt/reverse(start)
		if(empowered)
			P.icon = 'modular_z121/spells/chronomancy/time_fx.dmi'
			P.icon_state = "gravity"
			P.nondirectional_sprite = TRUE
	else
		P = new(start)
	P.firer = H
	P.name = effect_name ? effect_name : (kind == "piercing" ? "残影魔法箭" : "时流尖刺")
	P.def_zone = check_zone(aim_zone || (ishuman(H) ? H.zone_selected : null))
	P.true_aim = TRUE
	if(istype(origin, /obj/structure/time_echo))
		time_fx(origin, "pulse")
	if(cap > 0)
		amount = min(amount, cap)
	P.damage = amount
	P.base_damage = amount
	P.penetrations = pierce
	P.shared_hits = hits
	P.shared_cap = cap
	P.flag = kind
	P.armor_penetration = pen
	if(kind == "stab")
		P.armor_penetration = max(0, P.armor_penetration - 1)
	P.woundclass = kind == "piercing" ? BCLASS_PIERCE : BCLASS_PICK
	P.npc_simple_damage_mult = kind == "piercing" ? 2 : 1
	P.reconstruct = reconstruct
	P.building_damage = building_damage
	P.preparePixelProjectile(aim, start)
	if(angle_offset)
		P.fire(P.Angle + angle_offset)
	else
		P.fire()
	return TRUE
