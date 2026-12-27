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

/obj/effect/time_echo
	name = "时间残影"
	desc = "凝固在这一刻的身影，仍能替创造者挥剑或放箭。"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_ICON
	var/mob/living/owner

/obj/effect/time_echo/proc/try_dispel(mob/user)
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

/obj/effect/time_echo/attack_right(mob/user)
	return try_dispel(user)

/obj/effect/time_echo/attack_hand(mob/user)
	return TRUE

/obj/effect/time_echo/examine(mob/user)
	. = ..()
	var/owner_name = (owner && !QDELETED(owner)) ? "[owner]" : "无"
	. += span_notice("[owner_name]留下了这道残影。只有创造者能在七格内右键点击驱散它。")

/mob/living/carbon/human/RightClickOn(atom/A, params)
	if(istype(A, /obj/effect/time_echo))
		var/obj/effect/time_echo/E = A
		if(E.try_dispel(src))
			return TRUE
	return ..()

/obj/structure/time_wall
	name = "物质屏障"
	desc = "暗紫色的晶岩在半空中紧密咬合，蓝白色的沙漏符文在石面上流转。符文转为赤红时，屏障即将爆裂，碎片会波及周围一格。"
	icon = 'modular_z121/spells/chronomancy/time_wall.dmi'
	icon_state = "wall"
	anchored = TRUE
	density = TRUE
	max_integrity = 90
	var/mob/living/maker
	var/detonating = FALSE
	var/mute_fragments_sound = FALSE

/obj/structure/time_wall/Initialize(mapload)
	. = ..()
	QDEL_IN(src, 18 SECONDS)

/obj/structure/time_wall/examine(mob/user)
	. = ..()
	var/maker_name = (maker && !QDELETED(maker)) ? "[maker]" : "无"
	var/detonate_state = detonating ? "正在引爆" : "尚未引爆"
	. += span_notice("创造者：[maker_name]。")
	. += span_notice("当前耐久：[obj_integrity]/[max_integrity]，[detonate_state]。")

/obj/structure/time_wall/obj_destruction(damage_flag)
	if(!detonating && !QDELETED(maker))
		fragments(60, 4)
	return ..()

// time_hit 统一扣除 1 点凿伤穿透：普通破墙实际 3，主动引爆实际 2
/obj/structure/time_wall/proc/fragments(amount, pen)
	if(!mute_fragments_sound)
		playsound(src, 'sound/magic/charged.ogg', 52, TRUE)
	time_fx(src, "shards", 1, 4)
	visible_message(span_danger("[src]轰然碎裂，时空碎片扫过周围一格！"))
	if(!QDELETED(maker))
		maker.log_message("屏障碎片在([src.x], [src.y], [src.z])爆裂，周围一格危险，伤害 [amount]。", LOG_ATTACK)
	for(var/mob/living/L in view(1, src))
		if(time_clear(src, get_turf(L), 1))
			time_hit(maker, L, amount, "stab", pen, effect_name = "屏障碎片")

/obj/structure/time_wall/proc/shatter()
	if(QDELETED(src))
		return
	if(!QDELETED(maker))
		fragments(105, 3)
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
	for(var/mob/living/L in view(radius, center))
		if(L == H || !time_clear(center, get_turf(L), radius) || L.stat == DEAD || L.anti_magic_check())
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

/proc/time_fx(atom/center, style = "pulse", radius = 0, duration = 5)
	if(!center || QDELETED(center))
		return
	for(var/turf/T in range(radius, center))
		if(radius > 0 && !time_clear(center, T, radius))
			continue
		var/obj/effect/time_fx/F = new(T)
		F.icon_state = style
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
	var/attract = FALSE
	var/well = FALSE
	var/armed_at
	var/next_pulse = 0
	var/next_message = 0
	var/push_distance = 2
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

/datum/component/chronomancy/proc/field(turf/T, pull = FALSE, gravity = FALSE, mob/living/link = null, push_distance = 2, duration = 12 SECONDS)
	var/obj/effect/time_field/F = new(T)
	F.mouse_opacity = MOUSE_OPACITY_ICON
	F.maker = parent
	F.attract = pull
	F.well = gravity
	F.tethered = link
	F.push_distance = push_distance
	F.armed_at = world.time + (gravity ? 0 : 10)
	if(gravity)
		F.next_pulse = world.time
		F.name = "引力井"
		F.desc = "井边的尘土悬在半空。除施法者外，四格内的生物会持续减速，每秒受到 10 点钝伤。穿过此处的「土归土」首目标伤害 +40 且穿透 +1；「逆时飞弹」伤害 +40 且穿透 +2。"
	else if(link)
		F.name = "空间系绳"
		F.tether_beam = F.Beam(link, icon_state = "chain", time = duration, beam_color = "#74DBFF", alpha = 210)
		F.desc = "时空涟漪凝成的空间系绳。目标距离系绳超过三格时每秒受伤，越远越痛。"
	else if(pull)
		F.name = "聚合地雷"
		F.desc = "时空涟漪凝成的聚合地雷，触发后将附近目标拉向中心。"
	else
		F.name = "排斥地雷"
		F.desc = "时空涟漪凝成的排斥地雷，触发后将附近目标推离中心。"
	F.color = gravity ? "#8ACFFF" : (link ? "#74DBFF" : (pull ? "#B098FF" : "#FFB580"))
	if(link)
		var/datum/status_effect/debuff/chrono_tethered/TS = link.apply_status_effect(/datum/status_effect/debuff/chrono_tethered)
		if(!TS)
			TS = link.has_status_effect(/datum/status_effect/debuff/chrono_tethered)
		if(TS)
			TS.source = F
			TS.duration = world.time + 12 SECONDS
	track(fields, F)
	START_PROCESSING(SSfastprocess, F)
	QDEL_IN(F, gravity ? 12 SECONDS : duration)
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
	if(QDELETED(maker) || maker.stat == DEAD || maker.z != z)
		qdel(src)
		return
	if(world.time < armed_at)
		return
	if(tethered)
		if(QDELETED(tethered) || tethered.z != z || tethered.stat == DEAD)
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
				time_hit(maker, tethered, min(30, link_dist * 3), "stab", 2, effect_name = "空间系绳")
		return
	if(well)
		if(world.time >= next_pulse)
			next_pulse = world.time + 10
			time_fx(src, "gravity")
			var/hit_any = FALSE
			for(var/mob/living/L in view(4, src))
				if(L != maker && L.stat != DEAD && time_clear(src, get_turf(L), 4))
					time_hit(maker, L, 10, "blunt", 0, effect_name = "引力井")
					hit_any = TRUE
			if(hit_any && world.time >= next_message)
				next_message = world.time + 3 SECONDS
				visible_message(span_warning("[src]向内猛拽着周围的一切！"))
				if(!QDELETED(maker))
					to_chat(maker, span_notice("引力井正在牵引周围的生物。"))
		for(var/mob/living/slow_target in view(4, src))
			if(slow_target != maker && slow_target.stat != DEAD && !slow_target.anti_magic_check() && time_clear(src, get_turf(slow_target), 4))
				slow_target.apply_status_effect(/datum/status_effect/z121_arrow_frost/time_drag, 1 SECONDS)
		return
	for(var/mob/living/trigger in view(1, src))
		if(trigger == maker || trigger.stat == DEAD)
			continue
		STOP_PROCESSING(SSfastprocess, src)
		time_fx(src, "danger", 2, 4)
		playsound(get_turf(src), 'sound/items/stonestone.ogg', 40, TRUE)
		var/mine_kind = attract ? "聚合" : "排斥"
		visible_message(span_danger("[src]被[trigger]触发，将在0.4秒后爆炸，并[mine_kind]周围目标！"))
		if(!QDELETED(maker))
			to_chat(maker, span_warning("你布下的[src]被[trigger]触发了，将在0.4秒后爆炸，并[mine_kind]周围目标！"))
		addtimer(CALLBACK(src, PROC_REF(detonate_mine)), 4)
		break

/obj/effect/time_field/proc/detonate_mine()
	if(QDELETED(src))
		return
	if(QDELETED(maker) || maker.stat == DEAD || maker.z != z)
		qdel(src)
		return
	time_fx(src, "hit", 2, 3)
	var/mine_kind = attract ? "聚合" : "排斥"
	visible_message(span_danger("[src]轰然爆炸，向周围释放[mine_kind]之力！"))
	for(var/mob/living/mine_target in view(2, src))
		if(mine_target != maker && mine_target.stat != DEAD && time_clear(src, get_turf(mine_target), 2))
			time_hit(maker, mine_target, 40, "blunt", 0, effect_name = "空间地雷")
			if(QDELETED(mine_target))
				continue
			if(time_shift(get_turf(src), mine_target, attract, push_distance, maker))
				if(!QDELETED(mine_target))
					mine_target.apply_status_effect(/datum/status_effect/chrono_shift_immune)
	qdel(src)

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
	var/singularity_mult = 0

/obj/projectile/magic/time_bolt/play_living_hitsound(atom/source)
	if(flag != "stab" && flag != "blunt")
		return ..()
	if(damage > 0 && !nodamage)
		chrono_impact_sound(firer, source, flag)

/obj/projectile/magic/time_bolt/prehit(atom/target)
	if(target == firer || (shared_cap == 0 && shared_hits && (target in shared_hits)))
		return FALSE
	return ..()

/obj/projectile/magic/time_bolt/resolve_impact(atom/target, pointblank = FALSE)
	if(temporary_unstoppable_movement)
		temporary_unstoppable_movement = FALSE
		DISABLE_BITFIELD(movement_type, UNSTOPPABLE)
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
	var/turf/hit_turf = get_turf(target)
	. = ..(target, FALSE)
	if(isliving(target) && (. == BULLET_ACT_HIT || . == BULLET_ACT_FORCE_PIERCE))
		time_fx(target, "hit")
	if(singularity_mult > 0 && (. == BULLET_ACT_HIT || . == BULLET_ACT_FORCE_PIERCE) && isliving(firer) && !QDELETED(src))
		var/pulse_mult = singularity_mult
		singularity_mult = 0
		if(hit_turf)
			time_singularity_pulse(firer, hit_turf, pulse_mult)
	if(. == BULLET_ACT_HIT && penetrations > 0 && isliving(target) && !QDELETED(src))
		penetrations--
		penetrated_hits++
		damage = round(base_damage * max(0, 1 - 0.25 * penetrated_hits))
		return BULLET_ACT_FORCE_PIERCE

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

/obj/projectile/magic/time_bolt/reverse/proc/check_prone()
	for(var/mob/living/L in loc)
		if(L.lying && can_hit_target(L, permutated))
			process_hit(get_turf(src), L)
			return

/obj/projectile/magic/time_bolt/reverse/pixel_move(trajectory_multiplier, hitscanning = FALSE)
	if(!checked_start)
		checked_start = TRUE
		check_prone()
		if(QDELETED(src))
			return
	return ..()

/obj/projectile/magic/time_bolt/reverse/Move(atom/newloc, dir = NONE)
	. = ..()
	if(. && !QDELETED(src) && fired)
		check_prone()

/proc/time_singularity_pulse(mob/living/H, turf/T, mult = 1)
	if(!H || !T)
		return FALSE
	time_fx(T, "gravity", 2, 6)
	for(var/mob/M in viewers(T))
		M.show_message(span_danger("奇点箭在[T]留下预警：奇异点将在0.6秒后收缩！"))
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(time_singularity_impact), H, T, mult), 6)
	return TRUE

/proc/time_singularity_impact(mob/living/H, turf/T, mult = 1)
	if(!H || !T || QDELETED(H) || QDELETED(T) || H.stat == DEAD || H.z != T.z)
		return FALSE
	var/datum/component/chronomancy/singularity_caster = isliving(H) ? H.GetComponent(/datum/component/chronomancy) : null
	if(!singularity_caster || world.time >= singularity_caster.next_singularity_sound)
		playsound(T, 'sound/magic/gravity.ogg', 65, TRUE)
		if(singularity_caster)
			singularity_caster.next_singularity_sound = world.time + 3
	time_fx(T, "pulse", 2, 3)
	var/affected = FALSE
	var/dmg = max(1, round(40 * mult))
	for(var/mob/living/L in view(2, T))
		if(L == H || L.stat == DEAD || !time_clear(T, get_turf(L), 2))
			continue
		affected = TRUE
		time_hit(H, L, dmg, "blunt", 0, effect_name = "奇点箭")
		time_shift(T, L, TRUE, 1, H)
	return affected

/proc/time_fire(mob/living/H, atom/origin, atom/aim, amount, pierce = 0, list/hits = null, shards = FALSE, kind = "stab", pen = 2, cap = 0, angle_offset = 0, singularity_mult = 0, effect_name = null, aim_zone = null, reverse_bolt = FALSE, empowered = FALSE)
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
	if(istype(origin, /obj/effect/time_echo))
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
	P.singularity_mult = singularity_mult
	P.preparePixelProjectile(aim, start)
	if(angle_offset)
		P.fire(P.Angle + angle_offset)
	else
		P.fire()
	return TRUE
