/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow
	invocations = list("以未至之时，护我此身！")
	dismiss_invocation = "时流归位，庇护消散。"
	regen_invocation = "令破碎的昨日复原！"
	name = "召唤时流结界"
	desc = "以六秒引导召出耐久225的时流结界。被击碎时持续六秒恢复体力、能量和生命。主动解除不会触发。"
	button_icon = 'modular_z121/spells/chronomancy/chronomancy.dmi'
	button_icon_state = "ward"
	ward_type = /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow
	regen_spell_type = /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow
	keep_at_end = TRUE

/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/get_spell_statistics()
	. = ..()
	. += "悖论：0（时流结界不产生悖论）"

/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden
	desc = "以六秒引导召出耐久120的时流结界。被击碎时持续六秒恢复体力、能量和生命。主动解除不会触发。"
	ward_type = /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow/warden

/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow
	name = "再生时流结界"
	button_icon = 'modular_z121/spells/chronomancy/chronomancy.dmi'
	button_icon_state = "renew"
	keep_at_end = TRUE
	sound = null

/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow/get_spell_statistics()
	. = ..()
	. += "悖论：0（时流结界不产生悖论）"

/datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow/cast(atom/cast_on)
	. = ..()
	if(.)
		var/mob/living/carbon/human/H = owner
		if(H)
			playsound(get_turf(H), 'sound/magic/heal.ogg', 50, TRUE)
	return .

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow
	name = "时流结界"
	break_sound = null
	var/released = FALSE

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow/warden
	name = "时流结界（守卫）"
	max_integrity = 120

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow/obj_break(damage_flag)
	if(!released && !dismissed)
		released = TRUE
		playsound(get_turf(src), 'sound/magic/magearmordown.ogg', 42, TRUE)
		if(!QDELETED(ward_owner) && ward_owner.stat != DEAD)
			ward_owner.apply_status_effect(/datum/status_effect/time_return)
	return ..()

/datum/status_effect/time_return
	id = "time_return"
	duration = 7 SECONDS
	tick_interval = 1 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_renew
	var/pulses = 6

/datum/status_effect/time_return/tick()
	if(owner.stat == DEAD || !pulses)
		qdel(src)
		return
	pulses--
	owner.stamina_add(-8)
	owner.energy_add(10)
	var/brute = min(2, owner.getBruteLoss())
	owner.heal_overall_damage(brute, 2 - brute)
	if(!pulses)
		qdel(src)

/datum/action/cooldown/spell/chrono/bolt
	invocations = list("尘归尘，土归土！")
	name = "土归土"
	desc = "射出一道七格射线，依次造成80/60/40凿伤。在命中首个目标前穿过引力井，射线会显现引力漩涡，首目标伤害 +40 且穿透 +1；命中物质屏障会直接将其引爆并继续飞行，不削减后续伤害。"
	button_icon_state = "dust"
	cooldown_time = 6 SECONDS
	strain = 4
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	primary_resource_cost = 10

/datum/action/cooldown/spell/chrono/bolt/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/start = get_turf(H)
	var/turf/dest = get_turf(target)
	if(!start || !dest || start.z != dest.z)
		return FALSE
	if(!time_ray(H, start, dest, list(80, 60, 40), FALSE, null, TRUE))
		return FALSE
	addtimer(CALLBACK(src, PROC_REF(fire_delayed), H, start, dest), 3)
	return TRUE

/datum/action/cooldown/spell/chrono/bolt/proc/fire_delayed(mob/living/carbon/human/H, turf/start, turf/dest)
	if(QDELETED(H) || H.stat == DEAD || H.z != start.z)
		return
	if(time_ray(H, start, dest, list(80, 60, 40)))
		playsound(start, 'sound/magic/soulshot.ogg', 45, TRUE)

/datum/action/cooldown/spell/chrono/stabilize
	invocations = list("昨日归于昨日，明日归于明日。以零点圣域之名，令此世重归唯一！")
	name = "稳定现实"
	desc = "将紊乱的时间重新编织，令现实归于唯一。选定五格内的地点，静止引导八秒，清空自身悖论。按引导开始时的悖论值，在目标周围三格释放异常，波及除你以外的生物，包括友军。悖论不足40时仅清除悖论。达到200时，你还将损失40点体力并眩晕一秒。"
	button_icon_state = "stabilize"
	cooldown_time = 45 SECONDS
	strain = 0
	cast_range = 5
	keep_at_end = TRUE
	blocks_defense_while_channeling = TRUE
	primary_resource_cost = 0
	charge_required = TRUE
	charge_time = 8 SECONDS
	charge_swingdelay_type = SWINGDELAY_CANCELSLOW
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	spell_requirements = SPELL_REQUIRES_NO_MOVE | SPELL_REQUIRES_NO_ANTIMAGIC | SPELL_REQUIRES_HUMAN | SPELL_REQUIRES_SAME_Z
	var/turf/locked_turf
	var/locked_paradox = 0
	var/list/warning_fields = list()

/datum/action/cooldown/spell/chrono/stabilize/get_spell_statistics(mob/living/user)
	. = ..()
	. += "按引导开始时的悖论值分档："
	. += "悖论 40–79：凿伤 30 / 实际穿透 1，体力损失 10，时滞 2 秒。"
	. += "悖论 80–119：凿伤 65 / 实际穿透 1，体力损失 20，无时滞、无失衡。"
	. += "悖论 120–159：凿伤 95 / 实际穿透 1，体力损失 25，时滞 3 秒。"
	. += "悖论 160–199：凿伤 120 / 实际穿透 2，体力损失 35，时滞 3 秒、失衡 0.5 秒。"
	. += "悖论 200+：凿伤 160 / 实际穿透 3，体力损失 45，时滞 3 秒、失衡 1 秒。"

/datum/action/cooldown/spell/chrono/stabilize/proc/clear_warning_fields()
	for(var/obj/effect/time_field/F in warning_fields)
		if(!QDELETED(F))
			qdel(F)
	warning_fields.Cut()

/datum/action/cooldown/spell/chrono/stabilize/proc/reset_locked()
	clear_warning_fields()
	locked_turf = null
	locked_paradox = 0

/datum/action/cooldown/spell/chrono/stabilize/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!C.paradox)
		if(feedback)
			to_chat(H, span_warning("当前没有需要稳定的悖论。"))
		return FALSE
	if(target)
		var/turf/T = get_turf(target)
		if(!T || !time_clear(H, T, 5))
			if(feedback)
				to_chat(H, span_warning("目标超出视野或路径受阻。"))
			return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/stabilize/on_start_charge()
	. = ..()
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H?.GetComponent(/datum/component/chronomancy)
	if(!C)
		return
	locked_paradox = C.paradox
	var/min_recover = world.time + max(8 SECONDS, get_magedex_charge_time())
	if(C.recover_at < min_recover)
		C.recover_at = min_recover

/datum/action/cooldown/spell/chrono/stabilize/start_casting(client/source, atom/_target, turf/location, control, params)
	var/old_charge_started_at = charge_started_at
	. = ..()
	if(!charge_started_at || charge_started_at == old_charge_started_at)
		return .
	var/mob/living/H = source?.mob
	var/turf/T = location || get_turf(_target) || get_turf(H)
	if(!H || !T)
		return .
	clear_warning_fields()
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	locked_turf = T
	locked_paradox = C ? C.paradox : 0
	if(C)
		var/min_recover = world.time + max(8 SECONDS, charge_target_time || 0)
		if(C.recover_at < min_recover)
			C.recover_at = min_recover
	if(!locked_paradox)
		cancel_casting()
		return .
	if(!time_clear(H, T, 5))
		to_chat(H, span_warning("目标超出视野或路径受阻。"))
		cancel_casting()
		return .
	for(var/turf/tile in view(3, T))
		if(!time_clear(T, tile, 3))
			continue
		var/obj/effect/time_field/F = new(tile)
		F.color = locked_paradox >= 160 ? "#FF4747" : "#C997FF"
		F.alpha = 220
		warning_fields += F

/datum/action/cooldown/spell/chrono/stabilize/on_end_charge(success, quiet = FALSE)
	clear_warning_fields()
	if(!success)
		locked_turf = null
		locked_paradox = 0
	return ..()

/datum/action/cooldown/spell/chrono/stabilize/cancel_casting(voluntary = FALSE, cost_mult_override = 0)
	reset_locked()
	return ..()

/datum/action/cooldown/spell/chrono/stabilize/after_cast(atom/cast_on)
	reset_locked()
	return ..()

/datum/action/cooldown/spell/chrono/stabilize/Destroy()
	reset_locked()
	return ..()

/datum/action/cooldown/spell/chrono/stabilize/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = locked_turf || get_turf(target)
	var/power = locked_paradox
	reset_locked()
	if(!C.paradox || QDELETED(H) || H.stat || H.anti_magic_check() || !T)
		return FALSE
	if(!power || !time_clear(H, T, 5))
		return FALSE
	C.paradox = 0
	playsound(T, 'sound/magic/timereverse.ogg', 60, TRUE)
	time_anomaly(H, T, power, 3)
	T.visible_message(span_warning("现实稳定场骤然扩散，悖论被强行平息！"))
	time_fx(T, "pulse")
	if(power >= 200)
		H.stamina_add(40)
		H.Stun(1 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/dust
	invocations = list("形骸破碎，万象重铸！")
	name = "物质重构"
	desc = "重构模式：发射分解弹，依次造成90/68/45凿伤。瞄准自己的屏障可短暂预警后引爆所有相邻屏障，每道屏障对周围一格造成105碎片伤害。分解模式：锁定六格内一个目标格，预警1.2秒后引爆：对该格所有活物造成80凿伤（穿透 3），并对该格所有结构造成200钝击与200挥砍伤害。选中后按 Shift+G 切换重构与分解，两种模式共享冷却。"
	button_icon_state = "split"
	cooldown_time = 12 SECONDS
	strain = 10
	cast_range = 6
	primary_resource_cost = 14
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	var/disassemble_mode = FALSE
	var/static/list/dust_mode_labels = list("重构", "分解")

/datum/action/cooldown/spell/chrono/dust/Grant(mob/grant_to)
	. = ..()
	apply_dust_mode()

/datum/action/cooldown/spell/chrono/dust/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, dust_mode_labels[disassemble_mode + 1], GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/dust/proc/apply_dust_mode()
	invocations = list(disassemble_mode ? "解开维系万物的丝线！" : "形骸破碎，万象重铸！")
	if(disassemble_mode)
		button_icon = 'modular_z121/spells/chronomancy/time_fx.dmi'
		button_icon_state = "disassemble"
	else
		button_icon = initial(button_icon)
		button_icon_state = initial(button_icon_state)
	build_all_button_icons()

/datum/action/cooldown/spell/chrono/dust/toggle_alt_mode(mob/user)
	var/mode_label
	if(user != owner || user.click_intercept != src || currently_charging)
		return FALSE
	disassemble_mode = !disassemble_mode
	apply_dust_mode()
	mode_label = dust_mode_labels[disassemble_mode + 1]
	to_chat(user, span_notice("物质重构已切换为：[mode_label]模式。"))
	return TRUE

/datum/action/cooldown/spell/chrono/dust/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(disassemble_mode)
		return perform_disassemble(H, C, target)
	var/obj/structure/time_wall/W = locate() in get_turf(target)
	if(W && (W in C.walls))
		if(W.detonating)
			return FALSE
		var/list/cluster = list(W)
		for(var/i = 1, i <= length(cluster), i++)
			var/obj/structure/time_wall/current = cluster[i]
			for(var/obj/structure/time_wall/other in C.walls)
				if(other in cluster)
					continue
				if(get_dist(get_turf(current), get_turf(other)) <= 1)
					cluster += other
		var/started = FALSE
		var/obj/structure/time_wall/sound_anchor
		for(var/obj/structure/time_wall/candidate as anything in cluster)
			if(QDELETED(candidate) || candidate.detonating)
				continue
			sound_anchor = candidate
			break
		for(var/obj/structure/time_wall/detonate as anything in cluster)
			if(QDELETED(detonate) || detonate.detonating)
				continue
			if(detonate != sound_anchor)
				detonate.mute_fragments_sound = TRUE
			detonate.detonating = TRUE
			detonate.icon_state = "rupture"
			detonate.visible_message(span_warning("物质屏障开始龟裂！"))
			time_fx(detonate, "danger", 1, 10)
			addtimer(CALLBACK(detonate, TYPE_PROC_REF(/obj/structure/time_wall, shatter)), 10)
			started = TRUE
		if(started)
			playsound(get_turf(H), 'sound/magic/heraldzap.ogg', 56, TRUE)
		return started
	. = time_fire(H, H, target, 90, 2, kind = "stab", pen = 3, effect_name = "物质重构")
	if(.)
		playsound(get_turf(H), 'sound/magic/heraldzap.ogg', 56, TRUE)
	return .

/datum/action/cooldown/spell/chrono/dust/proc/perform_disassemble(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T || !H || QDELETED(H) || H.stat || H.anti_magic_check())
		return FALSE
	T.visible_message(span_warning("物质分解锁定了目标格，危险区域即将引爆！"))
	time_fx(T, "warning", 0, 12)
	playsound(T, 'sound/magic/charged.ogg', 50, TRUE)
	addtimer(CALLBACK(src, PROC_REF(detonate), H, T), 1.2 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/dust/proc/detonate(mob/living/carbon/human/H, turf/T)
	if(QDELETED(src) || QDELETED(T))
		return
	if(!H || QDELETED(H) || H.stat == DEAD)
		return
	time_fx(T, "shards")
	T.visible_message(span_warning("物质分解在目标格轰然引爆！"))
	log_game("[H]引爆了物质分解（[T.x],[T.y],[T.z]）。")
	for(var/mob/living/L in T)
		if(QDELETED(L) || L.stat == DEAD)
			continue
		time_hit(H, L, 80, kind = "stab", pen = 4, effect_name = "物质分解")
	for(var/obj/structure/S in T)
		if(QDELETED(S))
			continue
		S.take_damage(200, BRUTE, "blunt")
		if(QDELETED(S))
			continue
		S.take_damage(200, BRUTE, "slash")
	if(istype(T, /turf/closed/wall))
		T.take_damage(200, BRUTE, "blunt")
		if(!QDELETED(T) && istype(T, /turf/closed/wall))
			T.take_damage(200, BRUTE, "slash")

/datum/action/cooldown/spell/chrono/wall
	invocations = list("虚无凝形，晶岩成壁！")
	name = "物质具现"
	desc = "在五格内制造最多三段耐久90的屏障，持续十八秒。屏障横向或纵向成排生成，可在生物所在格生成，不能覆盖建筑或机械。普通击碎时，碎片对周围一格造成60凿伤（穿透 3）。"
	button_icon_state = "wall"
	cooldown_time = 16 SECONDS
	strain = 18
	cast_range = 5
	self_cast_possible = FALSE
	primary_resource_cost = 22
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM

/datum/action/cooldown/spell/chrono/wall/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	var/dx = T.x - H.x
	var/dy = T.y - H.y
	var/side = abs(dx) >= abs(dy) ? NORTH : EAST
	var/list/tiles = list()
	for(var/turf/tile in list(T, get_step(T, side), get_step(T, turn(side, 180))))
		if(length(tiles) >= 3 - length(C.walls) || !isopenturf(tile) || tile.density || !time_clear(H, tile, 5))
			continue
		if((locate(/obj/structure) in tile) || (locate(/obj/machinery) in tile))
			continue
		tiles += tile
	if(!length(tiles))
		return FALSE
	for(var/turf/tile as anything in tiles)
		time_fx(tile, "warning", 0, 5)
	addtimer(CALLBACK(src, PROC_REF(spawn_wall), tiles, H, C), 5)
	return TRUE

/datum/action/cooldown/spell/chrono/wall/proc/spawn_wall(list/tiles, mob/living/carbon/human/H, datum/component/chronomancy/C)
	if(QDELETED(H) || QDELETED(C))
		return FALSE
	var/list/ready = list()
	for(var/turf/tile as anything in tiles)
		if(QDELETED(tile) || H.z != tile.z || length(C.walls) + length(ready) >= 3)
			continue
		if(!isopenturf(tile) || tile.density || !time_clear(H, tile, 5))
			continue
		if((locate(/obj/structure) in tile) || (locate(/obj/machinery) in tile))
			continue
		ready += tile
	if(!length(ready))
		return FALSE
	var/played = FALSE
	for(var/turf/tile as anything in ready)
		var/obj/structure/time_wall/W = new(tile)
		W.maker = H
		C.track(C.walls, W)
		if(!played)
			played = TRUE
			playsound(tile, 'sound/items/stonestone.ogg', 48, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/pull
	invocations = list("万物向心，坠落！")
	name = "引力尖峰"
	desc = "尖峰模式：将两格范围的生物牵向中心，造成75钝伤。大型目标免位移时仍受伤害。排斥模式：向前方 3 格、约 90° 的扇形区域施加排斥力，造成 85 钝伤并推离最多 2 格。消耗范围内的引力井使井内目标受 115 钝伤。选中后按 Shift+G 切换尖峰与排斥，两种模式共享冷却。"
	button_icon_state = "pull"
	cooldown_time = 12 SECONDS
	strain = 12
	primary_resource_cost = 16
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	var/blast_mode = FALSE
	var/blast_range = 3
	var/static/list/pull_mode_labels = list("尖峰", "排斥")

/datum/action/cooldown/spell/chrono/pull/Grant(mob/grant_to)
	. = ..()
	apply_pull_mode()

/datum/action/cooldown/spell/chrono/pull/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, pull_mode_labels[blast_mode + 1], GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/pull/proc/apply_pull_mode()
	invocations = list(blast_mode ? "以我为界，退散！" : "万物向心，坠落！")
	button_icon_state = blast_mode ? "push" : "pull"
	build_all_button_icons()

/datum/action/cooldown/spell/chrono/pull/toggle_alt_mode(mob/user)
	var/mode_label
	if(user != owner || user.click_intercept != src || currently_charging)
		return FALSE
	blast_mode = !blast_mode
	apply_pull_mode()
	mode_label = pull_mode_labels[blast_mode + 1]
	to_chat(user, span_notice("引力尖峰已切换为：[mode_label]模式。"))
	return TRUE

/datum/action/cooldown/spell/chrono/pull/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(blast_mode)
		return perform_blast(H, C, target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	T.visible_message(span_warning("引力尖峰将周围生物猛然扯向中心！"))
	var/list/turfs = list()
	for(var/turf/tile in range(2, T))
		if(!time_clear(T, tile, 2))
			continue
		time_fx(tile, "gravity", 0, 10)
		turfs += tile
	addtimer(CALLBACK(src, PROC_REF(complete_pull), H, C, T, turfs), 10)
	return TRUE

/datum/action/cooldown/spell/chrono/pull/proc/complete_pull(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/T, list/turfs)
	if(!H || QDELETED(H) || H.stat == DEAD || H.z != T.z || !C || QDELETED(C))
		return
	playsound(T, 'sound/magic/gravity.ogg', 65, TRUE)
	time_fx(T, "gravity")
	for(var/turf/tile in turfs)
		if(!time_clear(T, tile, 2))
			continue
		time_fx(tile, "hit", 0, 3)
		for(var/mob/living/L in tile)
			if(L != H && !L.anti_magic_check())
				time_shift(T, L, TRUE, 2, H)
				time_hit(H, L, 75, kind = "blunt", pen = 0, effect_name = "引力尖峰")

/datum/action/cooldown/spell/chrono/pull/proc/get_cone_turfs(turf/start, facing)
	var/list/turfs = list()
	if(!start || !facing)
		return turfs
	var/turf/forward = get_step(start, facing)
	if(!forward)
		return turfs
	var/fx = forward.x - start.x
	var/fy = forward.y - start.y
	for(var/turf/tile in range(blast_range, start))
		if(!tile || tile.z != start.z || tile == start)
			continue
		var/dx = tile.x - start.x
		var/dy = tile.y - start.y
		if(max(abs(dx), abs(dy)) > blast_range)
			continue
		var/dot = dx * fx + dy * fy
		if(dot <= 0)
			continue
		if(abs(dx * fy - dy * fx) > dot)
			continue
		if(time_clear(start, tile, blast_range))
			turfs += tile
	return turfs

/datum/action/cooldown/spell/chrono/pull/proc/perform_blast(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/direction = get_dir(H, target)
	if(!direction)
		return FALSE
	var/turf/start = get_turf(H)
	if(!start)
		return FALSE
	var/list/turfs = get_cone_turfs(start, direction)
	if(!length(turfs))
		return FALSE
	start.visible_message(span_warning("排斥冲击向前方扇形区域席卷而出！"))
	time_fx(start, "pulse")
	var/obj/effect/time_field/well
	for(var/obj/effect/time_field/F in C.fields)
		if(F.well && (get_turf(F) in turfs))
			well = F
			break
	for(var/turf/tile in turfs)
		time_fx(tile, "danger", 0, 8)
	addtimer(CALLBACK(src, PROC_REF(resolve_blast), H, C, start, turfs, well), 8)
	return TRUE

/datum/action/cooldown/spell/chrono/pull/proc/resolve_blast(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/start, list/turfs, obj/effect/time_field/well)
	if(QDELETED(H) || QDELETED(C) || H.stat == DEAD || !get_turf(H) || H.z != start.z)
		return
	playsound(start, 'sound/magic/repulse.ogg', 62, TRUE)
	for(var/turf/tile in turfs)
		if(!time_clear(start, tile, blast_range))
			continue
		time_fx(tile, "hit", 0, 3)
		for(var/mob/living/L in tile)
			if(L == H || L.stat == DEAD || L.anti_magic_check())
				continue
			var/bonus = !QDELETED(well) && get_dist(well, L) <= 2
			var/turf/start_turf = get_turf(L)
			var/knock_dir = get_dir(start, start_turf)
			var/turf/step_one = get_step(start_turf, knock_dir)
			var/turf/step_two = step_one ? get_step(step_one, knock_dir) : null
			if((step_one && (step_one.density || locate(/obj/structure/time_wall, step_one))) || (step_two && (step_two.density || locate(/obj/structure/time_wall, step_two))))
				L.stamina_add(15)
			time_shift(start, L, FALSE, 2, H)
			time_hit(H, L, bonus ? 115 : 85, kind = "blunt", pen = 0, effect_name = "排斥冲击")
	if(!QDELETED(well))
		qdel(well)

/datum/action/cooldown/spell/chrono/well
	invocations = list("群星沉降，深渊洞开！")
	name = "引力井"
	desc = "在目标区域生成持续十二秒的引力井，影响四格内非施法者：持续减速，并每秒造成10钝伤。穿过引力井的土归土首目标伤害 +40 且穿透 +1；穿过的逆时飞弹伤害 +40 且穿透 +2。"
	button_icon_state = "well"
	cooldown_time = 18 SECONDS
	strain = 16
	primary_resource_cost = 20
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM

/datum/action/cooldown/spell/chrono/well/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	T.visible_message(span_warning("引力井在目标区域展开，周围空间开始扭曲！"))
	var/list/turfs = list()
	for(var/turf/tile in range(4, T))
		if(!time_clear(T, tile, 4))
			continue
		time_fx(tile, "gravity", 0, 10)
		turfs += tile
	addtimer(CALLBACK(src, PROC_REF(complete_well), H, C, T, turfs), 10)
	return TRUE

/datum/action/cooldown/spell/chrono/well/proc/complete_well(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/T, list/turfs)
	if(!H || QDELETED(H) || H.stat == DEAD || H.z != T.z || !C || QDELETED(C))
		return
	var/obj/effect/time_field/created_well = C.field(T, TRUE, TRUE)
	playsound(T, 'sound/magic/magnet.ogg', 62, TRUE)
	for(var/turf/tile in turfs)
		if(!is_well_boundary(T, tile, turfs))
			continue
		var/obj/effect/time_fx/border = new(tile)
		border.icon_state = "gravity"
		created_well.borders += border

/datum/action/cooldown/spell/chrono/well/proc/is_well_boundary(turf/T, turf/tile, list/turfs)
	if(get_dist(T, tile) >= 4)
		return TRUE
	for(var/d in list(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST))
		var/turf/neighbor = get_step(tile, d)
		if(!neighbor || !(neighbor in turfs))
			return TRUE
	return FALSE

/datum/action/cooldown/spell/chrono/reverse
	invocations = list("果先于因，逆流而返！")
	name = "逆时飞弹"
	desc = "点击七格内可见位置（无需沿途通畅），预警0.5秒后从该处向施法时脚下位置反向发射实体飞弹，贯穿沿途目标，依次造成95/71/48凿伤（穿透 1）。穿过引力井时伤害 +40 且穿透 +2。倒地者也会被击中。强化后的飞弹呈引力漩涡状。"
	button_icon_state = "reverse"
	cooldown_time = 6 SECONDS
	strain = 8
	cast_range = 7
	primary_resource_cost = 12
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_SMALL

/datum/action/cooldown/spell/chrono/reverse/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	var/turf/end = get_turf(H)
	if(!T || !end || T.z != end.z || T == end || !(T in view(7, H)))
		return FALSE
	time_fx(T, "warning", 0, 5)
	for(var/turf/tile in getline(T, end))
		time_fx(tile, "pulse")
	T.visible_message(span_warning("逆时飞弹在起点凝聚，即将沿原路贯穿！"))
	addtimer(CALLBACK(src, PROC_REF(fire_reverse), H, T, end), 0.5 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/reverse/proc/fire_reverse(mob/living/carbon/human/H, turf/T, turf/end)
	if(QDELETED(src) || QDELETED(H) || QDELETED(T) || QDELETED(end))
		return
	if(H.stat == DEAD || H.z != T.z || T.z != end.z || T == end)
		return
	var/empowered = time_path_crosses_gravity_well(H, getline(T, end))
	var/fired
	if(empowered)
		fired = time_fire(H, T, end, 135, kind = "stab", pen = 4, pierce = 2, effect_name = "逆时飞弹", reverse_bolt = TRUE, empowered = empowered)
	else
		fired = time_fire(H, T, end, 95, kind = "stab", pen = 2, pierce = 2, effect_name = "逆时飞弹", reverse_bolt = TRUE, empowered = empowered)
	if(fired)
		playsound(T, 'sound/magic/cosmic_expansion.ogg', 48, TRUE)

/datum/action/cooldown/spell/chrono/repel
	invocations = list("踏足此地者，远去！")
	name = "空间地雷"
	desc = "选定七格内位置布置持续十二秒的可见地雷，一秒后武装。非施法者进入一格内触发，触发后预警0.4秒：两格内除施法者外的生物受到 40 钝击伤害，排斥模式推离最多 2 格，聚合模式牵引最多 2 格，并获得两秒位移免疫。选中后按 Shift+G 切换模式：排斥／聚合。"
	button_icon_state = "repel"
	click_to_activate = TRUE
	cooldown_time = 16 SECONDS
	strain = 12
	primary_resource_cost = 12
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	var/mine_mode = 1
	var/static/list/mine_labels = list(1 = "排斥", 2 = "聚合")

/datum/action/cooldown/spell/chrono/repel/Grant(mob/grant_to)
	. = ..()
	apply_mine_mode()

/datum/action/cooldown/spell/chrono/repel/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, mine_labels[mine_mode], GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/repel/proc/apply_mine_mode()
	invocations = list(mine_mode == 2 ? "踏足此地者，归来！" : "踏足此地者，远去！")
	button_icon_state = mine_mode == 2 ? "attract" : "repel"
	build_all_button_icons()

/datum/action/cooldown/spell/chrono/repel/toggle_alt_mode(mob/user)
	if(user != owner || user.click_intercept != src)
		return FALSE
	mine_mode = mine_mode == 2 ? 1 : 2
	apply_mine_mode()
	to_chat(user, span_notice("空间地雷已切换为：[mine_labels[mine_mode]]模式。"))
	return TRUE

/datum/action/cooldown/spell/chrono/repel/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	T.visible_message(span_warning("空间地雷在目标位置显露，周围空间开始扭曲！"))
	time_fx(T, "gravity")
	C.field(T, mine_mode == 2)
	return TRUE

/datum/action/cooldown/spell/chrono/freeze
	invocations = list("留在这一刻！")
	name = "时间停滞"
	desc = "在目标脚下留下预警，0.6秒后重新验证视野、距离、路径与抗魔，定身目标两秒：期间可攻击防御、不缴械，并同时给予空间屏障。抵抗成功则两者都不施加。"
	button_icon_state = "stop"
	cooldown_time = 30 SECONDS
	strain = 22
	primary_resource_cost = 25
	cast_range = 5
	charge_required = TRUE
	charge_time = 1.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_CANCEL
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	self_cast_possible = FALSE

/datum/action/cooldown/spell/chrono/freeze/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!ishuman(target) || target == H)
		return FALSE
	var/mob/living/L = target
	if(L.anti_magic_check() || L.stat == DEAD)
		return FALSE
	time_fx(L, "warning", 0, 6)
	L.visible_message(span_warning("[L]脚下浮现时间停滞的预警！"))
	addtimer(CALLBACK(src, PROC_REF(freeze_target), H, L), 0.6 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/freeze/proc/freeze_target(mob/living/carbon/human/H, mob/living/L)
	if(QDELETED(src) || QDELETED(H) || QDELETED(L))
		return
	if(H.stat == DEAD || L.stat == DEAD)
		return
	var/turf/T = get_turf(L)
	if(!T || H.z != L.z || get_dist(get_turf(H), T) > 5 || !time_clear(H, T, 5))
		return
	if(L.anti_magic_check())
		return
	if(!L.Immobilize(2 SECONDS))
		return
	L.apply_status_effect(/datum/status_effect/buff/z121_spatial_barrier)
	playsound(T, 'sound/magic/timestop.ogg', 60, TRUE)
	L.visible_message(span_warning("[L]被时间停滞冻结在原地！"))
	time_fx(L, "pulse")

/datum/action/cooldown/spell/chrono/delay
	invocations = list("此刻之创，明日偿还！")
	name = "延迟伤害"
	desc = "六秒内暂缓所受伤害的50%，最多150点；结束时以钝击偿还实际暂缓值。不可与护体灵符并用。"
	button_icon_state = "defer"
	cooldown_time = 24 SECONDS
	strain = 16
	primary_resource_cost = 18
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	click_to_activate = FALSE

/datum/action/cooldown/spell/chrono/delay/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(H?.z121_fulu_ward)
		if(feedback)
			to_chat(H, span_warning("已有护盾或延迟效果生效中。"))
		return FALSE
	return ..()

/datum/action/cooldown/spell/chrono/delay/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(H.z121_fulu_ward)
		return FALSE
	var/had_effect = H.has_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed)
	var/datum/status_effect/S = H.apply_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed)
	if(S && !had_effect)
		playsound(get_turf(H), 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	return TRUE
