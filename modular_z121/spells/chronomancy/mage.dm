/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow
	invocations = list("以未至之时，护我此身！")
	dismiss_invocation = "时流归位，庇护消散。"
	regen_invocation = "令破碎的昨日复原！"
	name = "召唤时流结界"
	desc = "耐久 225 · 破碎后恢复体力、能量和生命，持续 6 秒。"
	button_icon = 'modular_z121/spells/chronomancy/chronomancy.dmi'
	button_icon_state = "ward"
	ward_type = /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/timeflow
	regen_spell_type = /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow
	keep_at_end = TRUE

/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/get_spell_statistics()
	. = ..()
	. += "悖论：0（时流结界不产生悖论）"

/datum/action/cooldown/spell/conjure_arcyne_ward/timeflow/warden
	desc = "耐久 120 · 破碎后恢复体力、能量和生命，持续 6 秒。"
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
	if(obj_broken)
		return
	var/mob/living/carbon/human/H = ward_owner
	if(!released && !dismissed)
		released = TRUE
		playsound(get_turf(src), 'sound/magic/magearmordown.ogg', 42, TRUE)
		// 只有真正位于表皮结界槽且主人存活的破盾才结算恢复。
		if(H && !QDELETED(H) && H.stat != DEAD && H.skin_armor == src)
			var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
			var/stitched = C?.mage && chrono_garment_worn(H, /obj/item/clothing/suit/roguetown/armor/gambeson/sanctum/continuum, allow_broken = TRUE)
			if(stitched)
				H.apply_status_effect(/datum/status_effect/time_return, TRUE)
				apply_chrono_stitch_adrenaline(H)
				if(C.paradox)
					C.change(-C.paradox)
				refresh_chrono_status_ui(H)
			else
				H.apply_status_effect(/datum/status_effect/time_return)
	return ..()

/proc/apply_chrono_stitch_adrenaline(mob/living/H)
	if(!H || QDELETED(H))
		return
	var/desired = world.time + 12 SECONDS
	var/datum/status_effect/buff/adrenaline_rush/rush = H.has_status_effect(/datum/status_effect/buff/adrenaline_rush)
	if(!rush)
		rush = H.apply_status_effect(/datum/status_effect/buff/adrenaline_rush)
		if(rush)
			rush.duration = desired
	else if(rush.duration != -1 && rush.duration < desired)
		// 已有更长同类效果时保持原样；较短时只延长到十二秒，不重新触发覆盖。
		rush.duration = desired

/proc/refresh_chrono_status_ui(mob/living/carbon/human/H)
	if(!H || QDELETED(H))
		return
	for(var/datum/action/A in H.actions)
		if(istype(A, /datum/action/cooldown/spell/chrono) || istype(A, /datum/action/cooldown/spell/conjure_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/spell/regenerate_arcyne_ward/timeflow) || istype(A, /datum/action/cooldown/chrono_hunt_command))
			A.build_all_button_icons(UPDATE_BUTTON_STATUS)
	H.update_action_buttons()
	if(H.client?.stat_tab == "时空守卫" && H.client.stat_panel?.is_ready())
		H.client.stat_panel.send_message("chrono_status", H.get_chrono_status_items())

/datum/status_effect/time_return
	id = "time_return"
	duration = 7 SECONDS
	tick_interval = 1 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_renew
	var/pulses = 6

/datum/status_effect/time_return/on_creation(mob/living/new_owner, extended = FALSE)
	if(extended)
		// 「现实缝合」：改为 12 次、每秒一次的原量恢复，留出处理间隔确保十二次全部结算。
		duration += 8 SECONDS
		pulses = 12
	return ..()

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
	desc = "射线 7 格 · 最多 3 人\n80 / 60 / 40 凿伤 · 穿甲 1\n穿井首击 120 凿伤 · 穿甲 2"
	fluff_desc = "首击前穿过自有引力井才强化。延时引爆沿途自有屏障，不占用命中次数。对建筑造成 60 钝伤。"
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
	if(!time_ray(H, start, dest, list(80, 60, 40), preview = TRUE))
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
	desc = "静止引导清空悖论，并在目标区域释放异常。"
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
		if(!T || !chrono_visible_tile(H, T, cast_range))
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
	if(!chrono_visible_tile(H, T, cast_range))
		to_chat(H, span_warning("目标超出视野或路径受阻。"))
		cancel_casting()
		return .
	var/datum/z121_fight_wave/chrono/wave = new(H, null, "稳定现实预警")
	for(var/turf/tile in view(3, T))
		if(!time_clear(T, tile, 3))
			continue
		var/obj/effect/time_field/F = new(tile)
		chrono_telegraph(F, charge_target_time || get_magedex_charge_time())
		F.z121_time_wave = wave
		wave.wake_observers(tile)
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
	if(!power || !chrono_visible_tile(H, T, cast_range))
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
	desc = "贯穿沿途生物。每成功筑起一道屏障，消耗该格的自有晶尘。不引爆屏障。"
	button_icon_state = "split"
	cooldown_time = 18 SECONDS
	strain = 16
	cast_range = 6
	primary_resource_cost = 22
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
	allow_cross_z = disassemble_mode
	name = disassemble_mode ? "物质分解" : initial(name)
	desc = disassemble_mode ? "只引爆目标格的自有屏障。爆炸无视遮挡，随后在 5×5 去角范围铺尘。" : initial(desc)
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
	. = time_fire(H, H, target, 90, kind = "stab", pen = 3, reconstruct = TRUE, effect_name = "物质重构", building_damage = 60)
	if(.)
		playsound(get_turf(H), 'sound/magic/heraldzap.ogg', 56, TRUE)
	return .

/datum/action/cooldown/spell/chrono/dust/proc/perform_disassemble(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T || !H || QDELETED(H) || H.stat || H.anti_magic_check())
		return FALSE
	T.visible_message(span_warning("地面浮起刺眼的晶光，细密的裂纹正向四周蔓延！"))
	time_fx(T, "warning", 0, 12, new /datum/z121_fight_wave/chrono(H, 12))
	playsound(T, 'sound/magic/charged.ogg', 50, TRUE)
	addtimer(CALLBACK(src, PROC_REF(detonate), H, T, H.z), 1.2 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/dust/proc/detonate(mob/living/carbon/human/H, turf/T, caster_z)
	if(QDELETED(src) || QDELETED(T))
		return
	if(!H || QDELETED(H) || H.stat == DEAD || H.z != caster_z)
		return
	time_fx(T, "shards")
	var/obj/structure/time_wall/W = locate() in T
	// 只有引爆前已存在的晶尘能强化爆炸。屏障自行在碎片结算后铺尘。
	var/armed = W?.maker == H && W.trigger_burst(H, direct = TRUE)
	T.visible_message(span_warning("一声巨响，迸裂的晶尘腾空而起！"))
	log_game("[H]引爆了物质分解（[T.x],[T.y],[T.z]）。")
	for(var/mob/living/L in T)
		if(L == H || chrono_attuned(H, L) || QDELETED(L) || L.stat == DEAD)
			continue
		time_hit(H, L, 80, kind = "stab", pen = 4, effect_name = "物质分解", blockable_by_shield = FALSE)
	if(!armed)
		// 没有引爆屏障时也能铺尘，直接伤害仍只作用于目标格。
		for(var/turf/tile in range(2, T))
			if(chrono_burst_reaches(T, tile, 2, ignore_cover = TRUE))
				scatter_chrono_dust(H, tile)
	for(var/obj/structure/S in T)
		if(QDELETED(S) || (S == W && W.maker == H))
			continue
		S.take_damage_from(H, 200, BRUTE, "blunt", cause = "with 物质分解")
		if(QDELETED(S))
			continue
		S.take_damage_from(H, 200, BRUTE, "slash", cause = "with 物质分解")
	if(istype(T, /turf/closed/wall))
		T.take_damage(200, BRUTE, "blunt")
		if(!QDELETED(T) && istype(T, /turf/closed/wall))
			T.take_damage(200, BRUTE, "slash")

/datum/action/cooldown/spell/chrono/wall
	invocations = list("虚无凝形，晶岩成壁！")
	name = "物质具现"
	desc = "射程 5 格 · 最多五段 · 持续 18 秒 · 耐久 40\n普通 3×3 · 90 凿伤 · 穿甲 1\n晶尘 5×5 去角 · 内圈 90 穿甲 3 · 外圈 60 穿甲 2"
	fluff_desc = "物质分解只引爆目标格的自有屏障，爆炸无视遮挡，覆盖 5×5 去四角。预警 0.8 秒，晶尘中 1.2 秒。其他引爆预警 1 秒，晶尘中 1.5 秒。击碎或到期会取消爆炸。碎片留下 12 秒晶尘，连续受击伤害递减。"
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

/datum/action/cooldown/spell/chrono/wall/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(C.count_summoned_walls() >= CHRONO_WALL_MAX)
		if(feedback)
			to_chat(H, span_warning("已维持五道具现屏障，请先拆除或等待它们消散。重构晶尘不受此限。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/wall/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	var/side = abs(T.x - H.x) >= abs(T.y - H.y) ? NORTH : EAST
	var/list/tiles = list()
	var/available = CHRONO_WALL_MAX - C.count_summoned_walls()
	var/list/visible = view(cast_range, H)
	var/list/candidates = list(T)
	for(var/distance in 1 to FLOOR(CHRONO_WALL_MAX / 2, 1))
		candidates |= get_ranged_target_turf(T, side, distance)
		candidates |= get_ranged_target_turf(T, turn(side, 180), distance)
	for(var/turf/tile in candidates)
		if(length(tiles) >= available)
			break
		if(!(tile in visible) || get_dist(H, tile) > cast_range || chrono_barrier_tile_blocked(tile))
			continue
		tiles += tile
	if(!length(tiles))
		to_chat(H, span_warning("这排位置没有可见的空地或门口，无法具现屏障。"))
		return FALSE
	for(var/turf/tile as anything in tiles)
		time_fx(tile, "warning", 0, 5)
	addtimer(CALLBACK(src, PROC_REF(spawn_wall), tiles, H, C), 5)
	return TRUE

/datum/action/cooldown/spell/chrono/wall/proc/spawn_wall(list/tiles, mob/living/carbon/human/H, datum/component/chronomancy/C)
	if(QDELETED(H) || QDELETED(C) || H.stat == DEAD || owner != H)
		return FALSE
	var/list/ready = list()
	var/summoned = C.count_summoned_walls()
	for(var/turf/tile as anything in tiles)
		if(QDELETED(tile) || H.z != tile.z || summoned + length(ready) >= CHRONO_WALL_MAX)
			continue
		if(chrono_barrier_tile_blocked(tile))
			continue
		ready += tile
	if(!length(ready))
		to_chat(H, span_warning("预警期间落点已被占用，屏障未能成形。"))
		return FALSE
	var/played = FALSE
	for(var/turf/tile as anything in ready)
		var/obj/structure/time_wall/W = new(tile)
		W.maker = H
		W.summoned = TRUE
		C.track(C.walls, W)
		if(!played)
			played = TRUE
			playsound(tile, 'sound/items/stonestone.ogg', 48, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/pull
	allow_cross_z = TRUE
	invocations = list("万物向心，坠落！")
	name = "引力尖峰"
	desc = "牵引周围生物，消耗范围内的引力井强化伤害。"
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
	allow_cross_z = !blast_mode
	name = blast_mode ? "排斥冲击" : initial(name)
	desc = blast_mode ? "推开前方扇形区域的生物，消耗引力井强化伤害。" : initial(desc)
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
	T.visible_message(span_warning("碎石悬空，四周的尘土正向一点聚拢！"))
	var/list/turfs = list()
	var/datum/z121_fight_wave/chrono/wave = new(H, 10)
	for(var/turf/tile in range(2, T))
		if(!time_clear(T, tile, 2))
			continue
		time_fx(tile, "gravity", 0, 10, wave)
		turfs += tile
	var/obj/effect/time_field/well
	for(var/obj/effect/time_field/F in C.fields)
		if(F.well && (get_turf(F) in turfs))
			well = F
			break
	addtimer(CALLBACK(src, PROC_REF(complete_pull), H, C, T, turfs, well, H.z), 10)
	return TRUE

/datum/action/cooldown/spell/chrono/pull/proc/complete_pull(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/T, list/turfs, obj/effect/time_field/well, caster_z)
	if(!H || QDELETED(H) || H.stat == DEAD || H.z != caster_z || !C || QDELETED(C))
		return
	playsound(T, 'sound/magic/gravity.ogg', 65, TRUE)
	time_fx(T, "gravity")
	var/list/affected = list()
	for(var/turf/tile in turfs)
		if(!time_clear(T, tile, 2))
			continue
		time_fx(tile, "hit", 0, 3)
		chrono_damage_buildings(H, tile, 60, "引力尖峰")
		for(var/mob/living/L in tile)
			if(L != H && L.stat != DEAD && !chrono_attuned(H, L))
				affected[L] = !QDELETED(well) && get_dist(well, tile) <= 2
	// 先锁定落点上的所有生物，再逐一结算。移动、重叠或免疫牵引均不影响命中。
	for(var/mob/living/L as anything in affected)
		if(QDELETED(L) || L.stat == DEAD)
			continue
		var/empowered = affected[L]
		var/zone = istype(L, /mob/living/simple_animal) ? BODY_ZONE_CHEST : null
		if(time_hit(H, L, empowered ? 80 : 75, kind = empowered ? "stab" : "blunt", pen = empowered ? 4 : 0, effect_name = "引力尖峰", aim_zone = zone))
			time_shift(T, L, TRUE, 2, H)
	if(!QDELETED(well))
		chrono_observe(H)
		qdel(well)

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
	// 扇形负责触发井心，井爆覆盖自己的两格范围。两区重合只结算一次。
	var/list/burst = list()
	if(well)
		for(var/turf/tile in range(2, well))
			if(time_clear(well, tile, 2))
				burst += tile
	var/delay = 1 SECONDS
	var/datum/z121_fight_wave/chrono/wave = new(H, delay)
	for(var/turf/tile in turfs | burst)
		time_fx(tile, "danger", 0, delay, wave)
	addtimer(CALLBACK(src, PROC_REF(resolve_blast), H, C, start, turfs, well, burst), delay)
	return TRUE

/datum/action/cooldown/spell/chrono/pull/proc/resolve_blast(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/start, list/turfs, obj/effect/time_field/well, list/burst)
	if(QDELETED(H) || QDELETED(C) || H.stat == DEAD || !get_turf(H) || H.z != start.z)
		return
	playsound(start, 'sound/magic/repulse.ogg', 62, TRUE)
	var/list/affected = list()
	var/turf/epicenter = !QDELETED(well) ? get_turf(well) : null
	if(epicenter && !time_clear(start, epicenter, blast_range))
		epicenter = null
	if(epicenter)
		chrono_observe(H)
		epicenter.visible_message(span_danger("引力井猛然翻涌，沉重的冲击向四周炸开！"))
		qdel(well)
	for(var/turf/tile in turfs | burst)
		var/in_cone = (tile in turfs) && time_clear(start, tile, blast_range)
		var/in_burst = epicenter && (tile in burst) && time_clear(epicenter, tile, 2)
		if(!in_cone && !in_burst)
			continue
		time_fx(tile, "hit", 0, 3)
		if(in_cone)
			chrono_damage_buildings(H, tile, 60, "排斥冲击")
		for(var/mob/living/L in tile)
			if(L != H && L.stat != DEAD && !chrono_attuned(H, L))
				affected[L] = in_burst ? 200 : 85
	for(var/mob/living/L as anything in affected)
		if(QDELETED(L) || L.stat == DEAD)
			continue
		var/turf/start_turf = get_turf(L)
		if(!time_hit(H, L, affected[L], kind = "blunt", pen = 0, effect_name = "排斥冲击") || QDELETED(L) || L.stat == DEAD)
			continue
		if(!(start_turf in turfs))
			continue
		var/knock_dir = get_dir(start, start_turf)
		var/turf/step_one = get_step(start_turf, knock_dir)
		var/turf/step_two = step_one ? get_step(step_one, knock_dir) : null
		if((step_one && (step_one.density || locate(/obj/structure/time_wall, step_one))) || (step_two && (step_two.density || locate(/obj/structure/time_wall, step_two))))
			L.stamina_add(15)
		time_shift(start, L, FALSE, 2, H)

/datum/action/cooldown/spell/chrono/well
	allow_cross_z = TRUE
	invocations = list("群星沉降，深渊洞开！")
	name = "引力井"
	desc = "半径 4 格 · 预警 1 秒 · 持续 12 秒\n时滞（速度 −2）\n穿井攻击 +40 伤害"
	fluff_desc = "土归土首击穿甲 +1。逆时飞弹穿甲 +2。排斥冲击或引力尖峰可消耗引力井。"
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
	var/datum/z121_fight_wave/chrono/wave = new(H, 10)
	for(var/turf/tile in range(CHRONO_WELL_RADIUS, T))
		if(!time_clear(T, tile, CHRONO_WELL_RADIUS))
			continue
		time_fx(tile, "gravity", 0, 10, wave)
		turfs += tile
	addtimer(CALLBACK(src, PROC_REF(complete_well), H, C, T, turfs, H.z), 10)
	return TRUE

/datum/action/cooldown/spell/chrono/well/proc/complete_well(mob/living/carbon/human/H, datum/component/chronomancy/C, turf/T, list/turfs, caster_z)
	if(!H || QDELETED(H) || H.stat == DEAD || H.z != caster_z || !C || QDELETED(C))
		return
	var/obj/effect/time_field/created_well = C.field(T, TRUE)
	playsound(T, 'sound/magic/magnet.ogg', 62, TRUE)
	for(var/turf/tile in turfs)
		if(!is_well_boundary(T, tile, turfs))
			continue
		var/obj/effect/time_fx/border = new(tile)
		border.icon_state = "gravity"
		border.z121_time_wave = created_well.z121_time_wave
		created_well.borders += border

/datum/action/cooldown/spell/chrono/well/proc/is_well_boundary(turf/T, turf/tile, list/turfs)
	if(get_dist(T, tile) >= CHRONO_WELL_RADIUS)
		return TRUE
	for(var/d in list(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST))
		var/turf/neighbor = get_step(tile, d)
		if(!neighbor || !(neighbor in turfs))
			return TRUE
	return FALSE

/datum/action/cooldown/spell/chrono/reverse
	invocations = list("果先于因，逆流而返！")
	name = "逆时飞弹"
	desc = "从可见目标格向自己发射 · 射程 7 格\n95 / 71 / 48 凿伤 · 穿甲 1\n穿井 +40 伤害 · 穿甲 3"
	fluff_desc = "预警 0.5 秒。选点无需路径通畅，飞弹仍受实体阻挡。建筑受 60 钝伤。最多命中三人，可命中倒地者。"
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
	time_fx(T, "warning", 0, 5, new /datum/z121_fight_wave/chrono(H, 5, "逆时飞弹起点"))
	for(var/turf/tile in getline(T, end))
		if(tile != T && tile != end)
			time_fx(tile, "warning", 0, 5)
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
		fired = time_fire(H, T, end, 135, kind = "stab", pen = 4, pierce = 2, effect_name = "逆时飞弹", reverse_bolt = TRUE, empowered = empowered, building_damage = 60)
		if(fired)
			chrono_observe(H)
	else
		fired = time_fire(H, T, end, 95, kind = "stab", pen = 2, pierce = 2, effect_name = "逆时飞弹", reverse_bolt = TRUE, empowered = empowered, building_damage = 60)
	if(fired)
		playsound(T, 'sound/magic/cosmic_expansion.ogg', 48, TRUE)

/datum/action/cooldown/spell/chrono/repel
	invocations = list("踏足此地者，远去！")
	name = "空间地雷"
	desc = "以 X 形布下五枚可破坏的地雷，触发后定身并推离或牵引目标。"
	button_icon_state = "repel"
	click_to_activate = TRUE
	cooldown_time = 20 SECONDS
	strain = 12
	primary_resource_cost = 12
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	var/mine_mode = 1
	var/static/list/mine_labels = list("排斥", "聚合")

/datum/action/cooldown/spell/chrono/repel/Grant(mob/grant_to)
	. = ..()
	apply_mine_mode()

/datum/action/cooldown/spell/chrono/repel/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	update_chrono_mode_label(button, mine_labels[mine_mode], GLOW_COLOR_ARCANE)

/datum/action/cooldown/spell/chrono/repel/proc/apply_mine_mode()
	name = "[initial(name)] · [mine_labels[mine_mode]]"
	desc = mine_mode == 2 ? "布下五枚聚合地雷，触发后牵引并定身。" : "布下五枚排斥地雷，触发后推离并定身。"
	invocations = list(mine_mode == 2 ? "踏足此地者，归来！" : "踏足此地者，远去！")
	button_icon_state = mine_mode == 2 ? "attract" : "repel"
	build_all_button_icons()

/datum/action/cooldown/spell/chrono/repel/toggle_alt_mode(mob/user)
	if(user != owner || user.click_intercept != src || currently_charging)
		return FALSE
	mine_mode = mine_mode == 2 ? 1 : 2
	apply_mine_mode()
	to_chat(user, span_notice("空间地雷已切换为：[mine_labels[mine_mode]]模式。"))
	return TRUE

/datum/action/cooldown/spell/chrono/repel/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	return C.lay_mines(get_turf(target), mine_mode == 2)

/datum/action/cooldown/spell/chrono/freeze
	invocations = list("留在这一刻！")
	name = "时间停滞"
	desc = "射程 5 格 · 预警 0.6 秒 · 定身 2 秒\n无心智目标「破绽大开」4 秒 · 有心智目标「脆弱」4 秒"
	fluff_desc = "作用于人形或简单生物。抗魔可抵抗整次法术，免疫定身不阻止破绽生效。重复施加不会缩短已有的同类效果。"
	button_icon_state = "stop"
	cooldown_time = 24 SECONDS
	strain = 16
	primary_resource_cost = 18
	cast_range = 5
	charge_required = TRUE
	charge_time = 0.5 SECONDS
	charge_swingdelay_type = SWINGDELAY_CANCEL
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	self_cast_possible = FALSE

/datum/action/cooldown/spell/chrono/freeze/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if((!ishuman(target) && !isanimal(target)) || target == H || chrono_attuned(H, target))
		return FALSE
	var/mob/living/L = target
	if(L.anti_magic_check() || L.stat == DEAD)
		return FALSE
	time_fx(L, "warning", 0, 6)
	playsound(get_turf(L), 'sound/items/stonestone.ogg', 35, TRUE)
	L.visible_message(span_warning("[L]脚下的尘埃忽然悬停在半空！"), span_userdanger("我脚下的尘埃忽然停住了，连风声也在远去！"))
	L.z121_combat_ai?.notice_time_freeze(H, 0.6 SECONDS)
	addtimer(CALLBACK(src, PROC_REF(freeze_target), H, L), 0.6 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/freeze/proc/freeze_target(mob/living/carbon/human/H, mob/living/L)
	if(QDELETED(src) || QDELETED(H) || QDELETED(L))
		return
	if(H.stat == DEAD || L.stat == DEAD || chrono_attuned(H, L))
		return
	var/turf/T = get_turf(L)
	if(!T || H.z != L.z || get_dist(get_turf(H), T) > cast_range || !time_clear(H, T, cast_range))
		to_chat(H, span_warning("目标脱离了时间停滞的范围。"))
		return
	if(L.anti_magic_check())
		L.visible_message(span_notice("[L]抵抗了时间停滞！"), span_notice("你抵抗了时间停滞！"))
		log_combat(H, L, name, addition = "抗魔抵抗")
		return
	// 简单生物通常没有 CANKNOCKDOWN。定身与破绽分别结算，保留原有控制免疫。
	var/immobilized = L.Immobilize(2 SECONDS)
	var/status_path = L.mind ? /datum/status_effect/debuff/vulnerable : /datum/status_effect/debuff/exposed
	var/status_label = L.mind ? "脆弱" : "破绽大开"
	var/datum/status_effect/opening = L.has_status_effect(status_path)
	if(opening)
		// 通用 refresh() 会重置成默认的 10 秒。
		if(opening.duration != -1)
			opening.duration = max(opening.duration, world.time + 4 SECONDS)
	else
		opening = L.apply_status_effect(status_path, 4 SECONDS)
	var/result = immobilized ? "定身 2 秒" : "抵抗定身"
	var/scene = immobilized ? "[L]的脚步骤然凝住" : "[L]挣脱了停滞的时流"
	var/personal = immobilized ? "我迈不动脚了" : "我挣脱了停滞的时流"
	if(opening && !QDELETED(opening))
		result += "，陷入「[status_label]」"
		scene += "，露出了破绽"
		personal += "，一时门户大开"
	playsound(T, 'sound/magic/timestop.ogg', 60, TRUE)
	L.visible_message(span_danger("[H]扭曲了时流，[scene]！"), span_userdanger("[H]扭曲了时流，[personal]！"))
	log_combat(H, L, name, addition = result)
	time_fx(L, "pulse")

/datum/action/cooldown/spell/chrono/delay
	invocations = list("此刻之创，明日偿还！")
	name = "延迟伤害"
	desc = "自己或同伴 · 5 格内 · 持续 12 秒\n暂缓 50% 伤害 · 上限 225\n到期偿还 80% 钝伤 · 最多 180"
	fluff_desc = "按胸部钝伤护甲结算。与护体灵符和并行守护互斥。"
	button_icon_state = "defer"
	cooldown_time = 24 SECONDS
	strain = 16
	primary_resource_cost = 18
	charge_required = TRUE
	charge_time = 1 SECONDS
	charge_swingdelay_type = SWINGDELAY_PENALTY
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	click_to_activate = TRUE
	self_cast_possible = TRUE
	cast_range = 5

/datum/action/cooldown/spell/chrono/delay/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!target)
		return TRUE
	var/mob/living/carbon/human/recipient = target
	if(!ishuman(recipient) || recipient.stat == DEAD)
		if(feedback)
			to_chat(H, span_warning("请选中自己或一名活着的同伴。"))
		return FALSE
	if(recipient.z121_fulu_ward)
		if(feedback)
			to_chat(H, span_warning("[recipient]已有伤害分担效果。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/delay/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!precast_requirements(H, C, TRUE, target) || !target)
		return FALSE
	var/mob/living/carbon/human/recipient = target
	if(!recipient.apply_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard/delayed))
		return FALSE
	time_fx(recipient, "pulse")
	to_chat(recipient, span_notice("[H]替你暂缓了即将到来的伤害。"))
	playsound(recipient, 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	return TRUE

// 制式钢制四分杖「抢拍」：时空法师近战命中后，下一道现代法术吟唱耗时减半。
/atom/movable/screen/alert/status_effect/buff/chrono_tempo
	parent_type = /atom/movable/screen/alert/status_effect/buff/chronomancy
	name = "抢先一息"
	desc = "趁这一口气还没散，下一道咒只需平日一半的工夫。再次命中可刷新时限。"
	icon = 'modular_z121/spells/chronomancy/icons/weapons/tempo_buff.dmi'
	icon_state = "tempo"

/datum/status_effect/buff/chrono_tempo
	id = "chrono_tempo"
	duration = 6 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/buff/chrono_tempo

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(chrono_tempo_on_hit))

/obj/item/rogueweapon/woodstaff/quarterstaff/steel/tempo/proc/chrono_tempo_on_hit(datum/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(QDELETED(src) || QDELETED(target) || QDELETED(user))
		return
	if(!ishuman(user) || !isliving(target))
		return
	var/mob/living/carbon/human/H = user
	if(H.stat == DEAD || !H.is_holding(src))
		return
	if(obj_broken || obj_destroyed || (max_integrity && obj_integrity <= 0))
		return
	if(target == H || target.stat == DEAD || chrono_attuned(H, target))
		return
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || !C.mage || C.clearing)
		return
	H.apply_status_effect(/datum/status_effect/buff/chrono_tempo)

// spell_cooldown.dm 两处开吟都是先填 charge_started_at 再算 charge_target_time；
// 仅在正在结算开吟耗时的窗口消费，检视等其它调用不应消费。
/datum/action/cooldown/spell/proc/chrono_tempo_duration(normal_time)
	if(QDELETED(src))
		return normal_time
	if(!currently_charging || !charge_started_at || charge_started_at != world.time)
		return normal_time
	if(charge_target_time)
		return normal_time
	if(owner?.channeling_spell != src)
		return normal_time
	if(!charge_required || normal_time <= 0)
		return normal_time
	if(click_to_activate && !npc_controlled() && HAS_TRAIT(owner, TRAIT_SWIFTCAST))
		return normal_time
	var/mob/living/carbon/human/H = owner
	if(!ishuman(H) || QDELETED(H) || H.stat == DEAD)
		return normal_time
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return normal_time
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || !C.mage || C.clearing)
		return normal_time
	if(!H.has_status_effect(/datum/status_effect/buff/chrono_tempo))
		return normal_time
	if(!H.remove_status_effect(/datum/status_effect/buff/chrono_tempo))
		return normal_time
	return normal_time * 0.5

/datum/action/cooldown/spell/get_magedex_charge_time()
	return chrono_tempo_duration(..())
