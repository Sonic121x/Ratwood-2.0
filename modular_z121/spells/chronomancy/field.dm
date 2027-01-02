// 引力井和稳定现实共用一份速度修正，短暂的场地刷新不会截断稳定现实的时滞。
/datum/status_effect/debuff/chrono_drag
	id = "chrono_drag"
	duration = 1 SECONDS
	tick_interval = -1
	alert_type = /atom/movable/screen/alert/status_effect/debuff/chrono_drag
	effectedstats = list(STATKEY_SPD = -2)

/datum/status_effect/debuff/chrono_drag/on_creation(mob/living/new_owner, drag_duration = 1 SECONDS)
	duration = drag_duration
	return ..()

/datum/status_effect/debuff/chrono_drag/refresh(mob/living/new_owner, drag_duration = 1 SECONDS)
	duration = max(duration, world.time + drag_duration)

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
	max_integrity = 40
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
	desc = "暗紫色的晶岩在半空中紧密咬合。只有造墙者的时空法术可引爆它，符文转红后仍可击碎以阻止爆炸。"
	icon = 'modular_z121/spells/chronomancy/time_wall.dmi'
	icon_state = "wall"
	anchored = TRUE
	density = TRUE
	max_integrity = 40
	var/mob/living/maker
	var/summoned = FALSE
	var/detonating = FALSE
	var/burst_penetration
	var/burst_radius = 1
	var/disassembly = FALSE
	var/list/burst_warnings = list()

/obj/structure/time_wall/CanPass(atom/movable/mover, turf/target)
	if(istype(mover, /obj/projectile/magic/time_bolt/material))
		return TRUE

/obj/structure/time_wall/Initialize(mapload)
	. = ..()
	QDEL_IN(src, 18 SECONDS)

/obj/structure/time_wall/examine(mob/user)
	. = ..()
	var/maker_name = (maker && !QDELETED(maker)) ? "[maker]" : "无"
	var/detonate_state = detonating ? "正在引爆" : "尚未引爆"
	. += span_notice("创造者：[maker_name]。")
	. += span_notice("当前耐久：[obj_integrity]/[max_integrity]，[detonate_state]。")
	var/pen = detonating ? burst_penetration : (chrono_dust_at(maker, get_turf(src)) ? 3 : 1)
	var/area_text = (detonating ? burst_radius == 2 : pen == 3) ? "5×5 去四角" : "3×3"
	. += span_notice("碎片范围[area_text]，90 凿伤，穿甲 [pen]。[pen == 3 ? "晶尘外圈改为 60 凿伤、穿甲 2。" : "物质分解可扩大至 5×5 去四角。"]同一目标连续受击时伤害递减。")

/obj/structure/time_wall/Destroy()
	QDEL_LIST(burst_warnings)
	maker = null
	return ..()

/obj/structure/time_wall/obj_destruction(damage_flag)
	visible_message(span_notice("[src]被击碎，[detonating ? "引爆中止" : "晶岩随之消散"]。"))
	time_fx(src, "shards", 0, 3)
	return ..()

/proc/chrono_blocks_fragments(turf/tile)
	if(chrono_path_blocked(tile))
		return TRUE
	var/obj/structure/fence/door/gate = locate() in tile
	return gate?.density

// 除物质分解外，碎片可以打中掩体本身，但不能穿过掩体伤到后方。
// 半径最多两格。斜向跨两行一列时检查射线穿过的两个中间格，正对墙角时不能穿过封死的夹角。
/proc/chrono_burst_reaches(turf/center, turf/target, burst_radius, ignore_cover = FALSE)
	if(!target || target.z != center.z || get_dist(center, target) > burst_radius)
		return FALSE
	var/dx = target.x - center.x
	var/dy = target.y - center.y
	// 大范围爆炸保留第二圈的十二格，四个角不预警、不命中，也不铺尘。
	if(abs(dx) == 2 && abs(dy) == 2)
		return FALSE
	if(ignore_cover)
		return TRUE
	if(abs(dx) != abs(dy))
		if(abs(dx) == 2 || abs(dy) == 2)
			var/step_x = abs(dx) == 2 ? SIGN(dx) : 0
			var/step_y = abs(dy) == 2 ? SIGN(dy) : 0
			var/turf/first = locate(center.x + step_x, center.y + step_y, center.z)
			var/turf/last = locate(target.x - step_x, target.y - step_y, center.z)
			return !chrono_blocks_fragments(first) && (first == last || !chrono_blocks_fragments(last))
		return TRUE
	// 去掉第二圈四角后，只剩中心与相邻对角格。
	if(!dx)
		return TRUE
	return !chrono_blocks_fragments(locate(target.x, center.y, center.z)) || !chrono_blocks_fragments(locate(center.x, target.y, center.z))

// 仅从时空法术的命中路径调用。敌方法术按结构伤害拆墙，无法借用造墙者的碎片。
/obj/structure/time_wall/proc/trigger_burst(mob/living/caster, direct = FALSE, structure_damage = 60, list/observation = null)
	if(QDELETED(src) || obj_destroyed || QDELETED(caster))
		return FALSE
	if(caster != maker)
		take_damage_from(caster, structure_damage, BRUTE, "blunt", FALSE, "with 时空冲击")
		return FALSE
	if(detonating)
		return FALSE
	detonating = TRUE
	disassembly = direct
	icon_state = "rupture"
	var/turf/center = get_turf(src)
	var/charged = !!chrono_dust_at(maker, center)
	if(charged)
		chrono_observe(caster, observation)
	burst_radius = (charged || direct) ? 2 : 1
	burst_penetration = charged ? 3 : 1
	var/delay = charged ? 1.5 SECONDS : 1 SECONDS
	if(direct)
		delay = charged ? 1.2 SECONDS : 0.8 SECONDS
	visible_message(span_warning("[src]迸出蛛网般的裂纹，缝隙间透出刺眼的白光。快击碎它，或是躲开！"))
	var/datum/z121_fight_wave/chrono/wave = new(maker, delay, "屏障碎片")
	for(var/turf/T in range(burst_radius, center))
		if(!chrono_burst_reaches(center, T, burst_radius, disassembly))
			continue
		var/obj/effect/time_fx/F = new(T)
		chrono_telegraph(F, delay)
		F.z121_time_wave = wave
		wave.wake_observers(T)
		burst_warnings += F
	addtimer(CALLBACK(src, PROC_REF(fragments)), delay)
	return TRUE

// 每个造墙者单独记录各目标最近半秒内的碎片命中，不保留生物引用。
/datum/component/chronomancy
	var/list/wall_hits = list()
	var/last_burst = -1

/datum/component/chronomancy/proc/fragment_damage(mob/living/L, base_damage)
	if(world.time > last_burst + 5)
		wall_hits.Cut()
	last_burst = world.time
	var/key = REF(L)
	var/list/times = wall_hits[key]
	if(!times)
		times = list()
		wall_hits[key] = times
	while(length(times) && world.time > times[1] + 5)
		times.Cut(1, 2)
	times += world.time
	return round(base_damage * max(0.25, 1 - (length(times) - 1) * 0.25) + 0.5)

/obj/structure/time_wall/proc/fragments()
	if(QDELETED(src) || obj_destroyed || QDELETED(maker) || maker.stat == DEAD)
		return
	var/penetration = burst_penetration
	var/turf/center = get_turf(src)
	// 只复核预警过的格子。先锁定整片范围，再破坏建筑，避免同次爆炸打穿遮挡。
	var/list/affected = list()
	for(var/obj/effect/time_fx/mark in burst_warnings)
		if(QDELETED(mark))
			continue
		var/turf/tile = get_turf(mark)
		if(chrono_burst_reaches(center, tile, burst_radius, disassembly))
			affected += tile
	// 多道屏障同时爆裂时限制音效叠加。
	var/datum/component/chronomancy/C = maker.GetComponent(/datum/component/chronomancy)
	if(!C || world.time >= C.next_wall_sound)
		if(C)
			C.next_wall_sound = world.time + 2
		playsound(get_turf(src), 'sound/combat/hits/onglass/glassbreak (2).ogg', 55, TRUE)
	visible_message(span_danger("[maker]的[src]轰然碎裂，锋利的晶片向四周迸射！"))
	maker.log_message("屏障在([x], [y], [z])爆裂，半径 [burst_radius] 格。", LOG_ATTACK)
	for(var/turf/T in affected)
		time_fx(T, "shards", 0, 4)
		var/outer = penetration == 3 && get_dist(center, T) > 1
		var/power = outer ? 60 : 90
		var/pen = outer ? 2 : penetration
		// 碎片是范围伤害。倒地和昏迷者与站立者一样逐格结算，不走弹体碰撞。
		for(var/mob/living/L in T)
			if(L == maker || L.stat == DEAD || chrono_attuned(maker, L))
				continue
			var/amount = C ? C.fragment_damage(L, power) : power
			time_hit(maker, L, amount, "stab", pen + 1, effect_name = "屏障碎片")
		chrono_damage_buildings(maker, T, 90, "屏障碎片")
	// 先结算整次爆炸，再按同一批实际命中格铺尘，避免当次爆炸受到新晶尘影响。
	for(var/turf/T in affected)
		scatter_chrono_dust(maker, T)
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
			L.apply_status_effect(/datum/status_effect/debuff/chrono_drag, power >= 120 ? 3 SECONDS : 2 SECONDS)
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

// 保留时空波次标记，供战斗 AI 识别。贴图与渐入方式沿用通用法术预警。
/proc/chrono_telegraph(obj/effect/mark, delay)
	mark.icon = 'icons/effects/telegraph.dmi'
	mark.icon_state = "warning"
	mark.layer = HUD_LAYER
	mark.plane = ABOVE_LIGHTING_PLANE
	mark.color = null
	mark.alpha = 255
	if(delay >= 1 SECONDS)
		mark.alpha = 0
		animate(mark, alpha = 255, time = delay)

/proc/time_fx(atom/center, style = "pulse", radius = 0, duration = 5, datum/z121_fight_wave/chrono/wave)
	if(!center || QDELETED(center))
		return
	for(var/turf/T in range(radius, center))
		if(radius > 0 && !time_clear(center, T, radius))
			continue
		var/obj/effect/time_fx/F = new(T)
		if(wave || style == "danger" || style == "warning")
			chrono_telegraph(F, duration)
		else
			F.icon_state = style
		if(wave)
			F.z121_time_wave = wave
			wave.wake_observers(T)
		QDEL_IN(F, duration)

// 敌人被击杀后的独立消散演出：青蓝重影渐隐、裂隙合拢；不阻路、不延迟结算。

/obj/effect/chrono_dissipate
	name = "消散的时序裂隙"
	desc = "一道正在合拢的裂隙，重影在微光中渐渐褪去。"
	icon = 'modular_z121/spells/chronomancy/time_fx.dmi'
	icon_state = "paradox"
	anchored = TRUE
	density = FALSE
	opacity = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	alpha = 0

/obj/effect/chrono_dissipate/Initialize(mapload, mob/living/source, dissipate_tint = "#74DBFF")
	. = ..()
	color = dissipate_tint
	alpha = 210
	transform = matrix().Scale(1.35)
	animate(src, alpha = 0, transform = matrix().Scale(0.12), time = 1.2 SECONDS, easing = SINE_EASING | EASE_IN)
	if(source && !QDELETED(source))
		var/turf/T = get_turf(src)
		if(T)
			new /obj/effect/chrono_dissipate_echo(T, source, dissipate_tint, -2, 1)
			new /obj/effect/chrono_dissipate_echo(T, source, dissipate_tint, 2, -1)
	QDEL_IN(src, 1.2 SECONDS)

/obj/effect/chrono_dissipate_echo
	name = "褪去的重影"
	desc = ""
	icon = null
	icon_state = null
	anchored = TRUE
	density = FALSE
	opacity = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	alpha = 0

/obj/effect/chrono_dissipate_echo/Initialize(mapload, mob/living/source, dissipate_tint = "#74DBFF", offset_x = 0, offset_y = 0)
	. = ..()
	if(source && !QDELETED(source))
		appearance = new /mutable_appearance(source)
		color = dissipate_tint
		alpha = 170
		layer = ABOVE_MOB_LAYER
		mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		pixel_x += offset_x
		pixel_y += offset_y
		animate(src, alpha = 0, time = 1.2 SECONDS, easing = SINE_EASING | EASE_OUT)
	QDEL_IN(src, 1.2 SECONDS)

/proc/chrono_enemy_dissipate(mob/living/source, dissipate_tint = "#74DBFF")
	var/turf/T = get_turf(source)
	if(!T)
		return
	var/nearby_dissipating = FALSE
	for(var/obj/effect/chrono_dissipate/D in range(7, T))
		if(!QDELETED(D))
			nearby_dissipating = TRUE
			break
	if(source && !QDELETED(source))
		new /obj/effect/chrono_dissipate(T, source, dissipate_tint)
	if(!nearby_dissipating)
		playsound(T, 'sound/combat/hits/onglass/glassbreak (2).ogg', 26, TRUE)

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
	var/caster_z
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
	F.caster_z = F.maker.z
	F.well = gravity
	F.tethered = link
	if(gravity && chrono_focus(parent, /obj/item/rogueweapon/woodstaff/implement/greater/constant))
		duration += 3 SECONDS
	F.expires_at = world.time + duration
	F.armed_at = world.time + (gravity ? 0 : 10)
	if(gravity)
		F.z121_time_wave = new(parent, null, "引力井")
		F.next_pulse = world.time
		F.name = "引力井"
		F.desc = "井边的尘土悬在半空。除施法者及其同调者外，[CHRONO_WELL_RADIUS] 格内的生物会陷入时滞（速度 −2）。穿过此处的「土归土」首目标伤害 +40 且穿甲 +1；「逆时飞弹」伤害 +40 且穿甲 +2。"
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
		if(time_clear(F, T, CHRONO_WELL_RADIUS))
			return TRUE
	return FALSE

/obj/effect/time_field/process()
	if(world.time >= expires_at || QDELETED(maker) || maker.stat == DEAD || maker.z != caster_z)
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
		for(var/mob/living/slow_target in view(CHRONO_WELL_RADIUS, src))
			if(slow_target != maker && !chrono_attuned(maker, slow_target) && slow_target.stat != DEAD && !slow_target.anti_magic_check() && time_clear(src, get_turf(slow_target), CHRONO_WELL_RADIUS))
				slow_target.apply_status_effect(/datum/status_effect/debuff/chrono_drag, 1 SECONDS)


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
	var/intended_zone
	var/building_damage = 0
	var/turf/last_building_turf

/obj/projectile/magic/time_bolt/proc/set_spell_aim(mob/living/user, zone)
	intended_zone = zone || user.zone_selected
	def_zone = intended_zone
	user.apply_spell_accuracy(src)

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
	return ..()

/obj/projectile/magic/time_bolt/proc/damage_building_tile(turf/T)
	if(building_damage <= 0 || !T || T == last_building_turf)
		return
	last_building_turf = T
	var/mob/living/user = isliving(firer) ? firer : null
	chrono_damage_buildings(user, T, building_damage, name)

/obj/projectile/magic/time_bolt/resolve_impact(atom/target, pointblank = FALSE)
	if(temporary_unstoppable_movement)
		temporary_unstoppable_movement = FALSE
		DISABLE_BITFIELD(movement_type, UNSTOPPABLE)
	var/turf/impact_tile = get_turf(target)
	// 原生 obj.bullet_act 会再扣一次弹体伤害，建筑命中只走专用结算。
	if(building_damage && ((istype(target, /obj/structure) && !istype(target, /obj/structure/time_wall) && target.density) || istype(target, /turf/closed/wall)))
		damage_building_tile(impact_tile)
		return BULLET_ACT_HIT
	if(isliving(target))
		// 原生命中判定会回写 def_zone，贯穿后对下一个目标重新按发射时的部位判定。
		def_zone = intended_zone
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
	else if(reconstruct)
		P = new /obj/projectile/magic/time_bolt/material(start)
	else
		P = new(start)
	P.firer = H
	P.name = effect_name ? effect_name : (kind == "piercing" ? "残影魔法箭" : "时流尖刺")
	P.set_spell_aim(H, aim_zone)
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
	P.building_damage = building_damage
	P.preparePixelProjectile(aim, start)
	if(angle_offset)
		P.fire(P.Angle + angle_offset)
	else
		P.fire()
	return TRUE
