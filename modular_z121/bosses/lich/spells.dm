// 本体主动攻击与破墙共用 pending。军团、幻身和已离手的亡魂独立推进。
/datum/z121_lich_controller
	var/datum/z121_lich_cast/pending
	var/list/spell_cooldowns = list()
	var/list/pattern_history = list()
	var/next_major_spell = 0
	var/next_counter = 0
	var/major_index = 1
	var/majors_before_affliction = 1
	var/prefer_drowning = FALSE

/datum/z121_lich_controller/proc/try_affliction()
	if(phase < 2 || majors_before_affliction)
		return FALSE
	var/miasma = /datum/z121_lich_cast/affliction/miasma
	var/drowning = /datum/z121_lich_cast/affliction/drowning
	if(phase == 2)
		return begin_spell(miasma)
	if(prefer_drowning)
		return begin_spell(drowning) || begin_spell(miasma)
	return begin_spell(miasma) || begin_spell(drowning)

// 仅在最后一轮落地时推进。冷却或首次审判挡住两招时，下一次强攻仍优先尝试。
/datum/z121_lich_controller/proc/complete_major(datum/z121_lich_cast/cast)
	if(phase < 2 || istype(cast, /datum/z121_lich_cast/judgment))
		return
	if(istype(cast, /datum/z121_lich_cast/affliction))
		majors_before_affliction = 2
		prefer_drowning = istype(cast, /datum/z121_lich_cast/affliction/miasma)
	else if(majors_before_affliction)
		majors_before_affliction--

/datum/z121_lich_controller/proc/try_spell()
	if(pending || !active() || world.time < recover_until)
		return FALSE
	if(world.time >= next_major_spell)
		if(phase == 4 && !first_judgment_due && begin_spell(/datum/z121_lich_cast/judgment))
			return TRUE
		if(try_affliction())
			return TRUE
		// 在本阶段可用的强攻之间循环。没有合法预警格的技能不扣冷却。
		var/static/list/first = list(/datum/z121_lich_cast/bones, /datum/z121_lich_cast/bolt/fan)
		var/static/list/second = list(/datum/z121_lich_cast/lightning, /datum/z121_lich_cast/bloodblade, /datum/z121_lich_cast/mist, /datum/z121_lich_cast/bolt/fan, /datum/z121_lich_cast/bones)
		var/static/list/third = list(/datum/z121_lich_cast/rain, /datum/z121_lich_cast/bloodblade, /datum/z121_lich_cast/ring, /datum/z121_lich_cast/lightning/verdict, /datum/z121_lich_cast/sweep, /datum/z121_lich_cast/mist, /datum/z121_lich_cast/lightning, /datum/z121_lich_cast/bolt/fan, /datum/z121_lich_cast/bones)
		var/list/rotation = phase >= 3 ? third : (phase == 2 ? second : first)
		for(var/i in 1 to length(rotation))
			var/spell_type = rotation[major_index]
			major_index = (major_index % length(rotation)) + 1
			if(begin_spell(spell_type))
				return TRUE
	if(!focus)
		return FALSE
	if(phase >= 2 && begin_spell(/datum/z121_lich_cast/souls))
		return TRUE
	if(world.time < next_counter)
		return FALSE
	// 反制技能之间也保留喘息时间。优先压制站桩目标，否则先用直线诅咒。
	for(var/mob/living/player in visible_players)
		if(standing_still(player) && can_see_unit(player) && ground_clear(boss.loc, player.loc))
			if(begin_spell(/datum/z121_lich_cast/pressure))
				return TRUE
			break
	return begin_spell(/datum/z121_lich_cast/wither) || begin_spell(/datum/z121_lich_cast/pressure)

/datum/z121_lich_controller/proc/begin_spell(spell_type, turf/aim_override)
	if(pending || blink_destination || !active() || world.time < recover_until || world.time < spell_cooldowns[spell_type])
		return FALSE
	var/datum/z121_lich_cast/cast = new spell_type
	var/duration = cast.windup + (cast.waves - 1) * cast.interval
	if(first_judgment_due && spell_type != /datum/z121_lich_cast/judgment && !fits_before_judgment(duration + (cast.major ? major_interval : cast.recovery)))
		qdel(cast)
		return FALSE
	cast.controller = src
	cast.origin = get_turf(boss)
	cast.caster_tile = cast.origin
	cast.aim = cast.room_spell ? cast.origin : (aim_override || get_turf(focus))
	if(!in_arena(cast.aim) || !cast.warn(cast.windup))
		qdel(cast)
		return FALSE
	pending = cast
	if(cast.aim != cast.origin)
		boss.face_atom(cast.aim)
	if(cast.major)
		next_major_spell = world.time + major_interval
	if(phase == 4 && spell_type == /datum/z121_lich_cast/bolt)
		cast.cooldown = 1.2 SECONDS
	spell_cooldowns[spell_type] = world.time + cast.cooldown
	return TRUE

/datum/z121_lich_controller/proc/advance_spell()
	var/datum/z121_lich_cast/cast = pending
	if(!cast)
		return
	if(!active() || boss.loc != cast.caster_tile || !in_arena(cast.origin))
		cancel_spell()
		return
	if(world.time < cast.due)
		return
	cast.finish_warning()
	var/released = cast.release()
	if(pending != cast || QDELETED(cast))
		return
	cast.z121_recap_wave?.z121_finish_impact()
	if(cast.major)
		next_major_spell = world.time + major_interval
		if(released && cast.wave == cast.waves)
			complete_major(cast)
	if(cast.wave < cast.waves)
		cast.wave++
		if(cast.warn(cast.interval))
			return
	if(istype(cast, /datum/z121_lich_cast/judgment) && cast.wave == cast.waves)
		first_judgment_due = 0
		weak_until = world.time + cast.recovery
		QDEL_NULL(domain)
		incoming_hits.Cut()
		announce(span_boldwarning("永夜审判结束！大巫妖陷入虚弱，四秒内无法行动！"))
	if(cast.counter)
		next_counter = world.time + 3 SECONDS
	recover_until = max(recover_until, world.time + cast.recovery)
	QDEL_NULL(pending)

/datum/z121_lich_controller/proc/cancel_spell()
	// 空场或外力打断首次审判时，重返战斗后重新预警。永生锁血仍按原截止时间解除。
	if(first_judgment_due && istype(pending, /datum/z121_lich_cast/judgment))
		spell_cooldowns -= /datum/z121_lich_cast/judgment
	QDEL_NULL(pending)

/datum/z121_lich_controller/proc/reset_spells()
	cancel_spell()
	QDEL_NULL(domain)
	clear_projectiles()
	clear_effects()
	clear_maladies()
	reset_barrier()
	spell_cooldowns.Cut()
	pattern_history.Cut()
	major_index = 1
	majors_before_affliction = 1
	prefer_drowning = FALSE
	next_major_spell = 0
	next_counter = 0

/datum/z121_lich_cast
	var/datum/z121_lich_controller/controller
	// 法阵中心和空间屏障判定始终用 origin。仅成功的紧急闪现可以更新施法者的预期位置。
	var/turf/origin
	var/turf/caster_tile
	var/turf/aim
	var/label
	var/warning
	var/tint = GLOW_COLOR_ZIZO
	var/charge_sound = 'sound/magic/charging.ogg'
	var/impact_sound = 'sound/magic/repulse.ogg'
	var/major = TRUE
	var/room_spell = FALSE
	var/counter = FALSE
	var/harmless = FALSE
	var/windup
	var/cooldown
	var/recovery = 0.8 SECONDS
	var/damage
	var/armor_bypass = 0
	var/due
	var/wave = 1
	var/waves = 1
	var/interval
	var/list/tiles = list()
	var/list/markers = list()
	var/list/struck = list()
	var/datum/z121_fight_wave/z121_recap_wave

/datum/z121_lich_cast/Destroy()
	z121_recap_wave?.z121_cancel_impact()
	telegraph_clear(markers)
	previous_safe = null
	controller = null
	origin = null
	caster_tile = null
	aim = null
	return ..()

/datum/z121_lich_cast/proc/allows_blink()
	return room_spell && !istype(src, /datum/z121_lich_cast/judgment)

/datum/z121_lich_cast/proc/reachable(turf/tile)
	if(room_spell)
		return !!controller.room_floor_kind(tile)
	return tile && controller.ground_clear(origin, tile)

/datum/z121_lich_cast/proc/can_resolve(turf/tile)
	return reachable(tile)

/datum/z121_lich_cast/proc/warn(delay)
	tiles.Cut()
	var/new_pattern = length(pattern_names) && (wave == 1 || !continuous_pattern)
	if(new_pattern)
		choose_pattern()
	select_tiles()
	if(!length(tiles))
		return FALSE
	due = world.time + delay
	// 无伤害预警不会被代打 AI 计入伤害或闪避统计。
	if(!harmless)
		z121_recap_wave = new(label, controller.boss, world.time, wave, due)
		z121_recap_wave.z121_blocked_by_antimagic = TRUE
	show_charge()
	var/datum/weakref/cast_ref = harmless ? null : WEAKREF(src)
	for(var/turf/tile as anything in tiles)
		var/obj/effect/z121_lich_warning/marker = new(tile)
		marker.z121_lich_cast_ref = cast_ref
		marker.name = label
		marker.color = tint
		dress_marker(marker, delay)
		markers += marker
		if(!room_spell)
			show_warning(tile, delay)
	if(new_pattern)
		record_pattern()
	if(warning)
		var/message = pattern_index ? "「[pattern_names[pattern_index]]」[warning]" : warning
		controller.announce(span_boldwarning(message))
	if(room_spell && !harmless)
		// 关盖会遮挡视野。只向本轮危险格内躲进箱柜的玩家补发提示。
		for(var/mob/living/player in SSmobs.clients_by_zlevel[origin.z])
			if(!isturf(player.loc) && controller.room_challenger(player) && (get_turf(player) in tiles))
				to_chat(player, span_userdanger("「[label]」的法印正在下方亮起！躲进箱柜也无法避开，快离开这里！"))
	if(charge_sound)
		playsound(origin, charge_sound, 50, TRUE)
	// 例如 0.5 秒前摇不应被 0.2 秒的处理间隔拖到 0.6 秒。打断时随本次施法一同删除。
	addtimer(CALLBACK(src, PROC_REF(wake_controller), wave), delay, TIMER_DELETE_ME)
	return TRUE

/datum/z121_lich_cast/proc/wake_controller(expected_wave)
	if(!QDELETED(controller) && controller.pending == src && wave == expected_wave && world.time >= due)
		controller.process()

/datum/z121_lich_cast/proc/select_tiles()
	if(room_spell)
		draw_pattern()

// 结算时读取当前占位，不保存预警时的角色。只取箱柜的直属玩家，不递归查找其他容器。
/datum/z121_lich_cast/proc/targets_on(turf/tile)
	var/list/targets
	for(var/mob/living/unit in tile)
		LAZYADD(targets, unit)
	if(room_spell)
		for(var/obj/structure/closet/box in tile)
			if(!controller.room_storage(box))
				continue
			for(var/mob/living/player in box)
				if(player.client)
					LAZYADD(targets, player)
	return targets

/datum/z121_lich_cast/proc/release()
	for(var/turf/tile as anything in tiles)
		if(!can_resolve(tile))
			continue
		// 全厅只在稀疏的固定格播放大型动画。预警覆盖和命中判定仍逐格执行。
		if(!room_spell || room_impact(tile))
			show_impact(tile)
		for(var/mob/living/victim as anything in targets_on(tile))
			if(QDELETED(victim) || (victim in struck) || get_turf(victim) != tile)
				continue
			if(isturf(victim.loc))
				if(!controller.can_hit(victim))
					continue
			else if(!room_spell || !controller.room_challenger(victim))
				continue
			if(room_spell && controller.spatial_wall_between(origin, tile))
				continue
			struck += victim
			var/factor = damage_factor(victim)
			if(factor <= 0 || victim.z121_has_spatial_barrier() || victim.anti_magic_check() || victim.guard_deflect_spell(label, FALSE, controller.boss, FALSE))
				continue
			remember_effect(new /obj/effect/temp_visual/spell_impact(tile, tint))
			victim.z121_combat_ai?.confirmed_spell_contact(z121_recap_wave)
			hit(victim, factor)
			if(QDELETED(src))
				return
	return TRUE

// 此处必须是无副作用查询，供伤害结算和战斗人偶的危险区域预测共同使用。
/datum/z121_lich_cast/proc/damage_factor(mob/living/victim)
	return 1

/datum/z121_lich_cast/proc/hit(mob/living/victim, factor)
	area_damage(victim, damage, BRUTE)

// 只折减护甲实际吸收的部分。无甲时不增伤，超额格挡也只按本次伤害计算。
/proc/z121_lich_armor_block(blocked, amount, bypass)
	return clamp(blocked, 0, amount) * (1 - bypass)

// 沿用范围伤害的全身分配，同时让钝击和火焰经过装备减伤及耐久结算。
/datum/z121_lich_cast/proc/area_damage(mob/living/victim, amount, damage_type)
	var/burning = damage_type == BURN
	var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, burning ? "fire" : "blunt", damage = amount, blade_dulling = burning ? BCLASS_BURN : BCLASS_BLUNT, intdamfactor = burning ? 1 : BLUNT_DEFAULT_INT_DAMAGEFACTOR, no_debuff = TRUE)
	if(armor_bypass)
		blocked = z121_lich_armor_block(blocked, amount, armor_bypass)
	victim.apply_damage(amount, damage_type, BODY_ZONE_CHEST, blocked, spread_damage = TRUE)

/datum/z121_lich_cast/bolt
	label = "炼狱火球"
	tint = GLOW_COLOR_FIRE
	impact_sound = 'sound/magic/fireball.ogg'
	major = FALSE
	windup = 0.5 SECONDS
	cooldown = 1.6 SECONDS
	recovery = 0.4 SECONDS
	var/list/angles = list(0)
	var/datum/weakref/aimed_unit

/datum/z121_lich_cast/bolt/fan
	label = "炼狱弹幕"
	warning = "七团烈火在大巫妖掌中展开！"
	major = TRUE
	windup = 1 SECONDS
	cooldown = 7 SECONDS
	recovery = 0.8 SECONDS
	angles = list(-30, -20, -10, 0, 10, 20, 30)

/datum/z121_lich_cast/bolt/reachable(turf/tile)
	return controller.bolt_clear(origin, tile)

/datum/z121_lich_cast/bolt/select_tiles()
	if(aim != origin && reachable(aim))
		aimed_unit = WEAKREF(controller.focus)
		tiles += aim

/datum/z121_lich_cast/bolt/release()
	// 蓄力后目标仍须可见，只能射向原预警格。
	var/mob/living/victim = aimed_unit?.resolve()
	if(!controller.can_see_unit(victim) || !reachable(aim))
		return
	for(var/offset in angles)
		controller.launch_bolt(aim, offset, struck, aimed_unit = victim)
		if(QDELETED(src))
			return
	return TRUE

// 多目标落点只从此刻仍可见的挑战者中选择，包括本秒首击刚锁定的玩家。
/datum/z121_lich_cast/proc/ground_targets()
	var/list/targets = list()
	if(controller.valid_player(controller.focus) && controller.can_see_unit(controller.focus) && reachable(controller.focus.loc))
		targets += controller.focus
	for(var/mob/living/player in controller.visible_players)
		if(player != controller.focus && controller.can_see_unit(player) && reachable(player.loc))
			targets += player
	return targets

/datum/z121_lich_cast/lightning
	label = "亡灵雷阵"
	warning = "亡灵雷阵！快离开交错的雷印！"
	tint = GLOW_COLOR_LIGHTNING
	impact_sound = 'sound/magic/lightning.ogg'
	room_spell = TRUE
	windup = 1.6 SECONDS
	cooldown = 10 SECONDS
	damage = 75
	var/list/centers = list()

// 不调用会沿拖拽、骑乘关系传播的 electrocute_act。只在已预警的本格结算。
/datum/z121_lich_cast/proc/conductivity(mob/living/victim)
	if(HAS_TRAIT(victim, TRAIT_SHOCKIMMUNE))
		return 0
	if(!ishuman(victim))
		return 1
	var/mob/living/carbon/human/human = victim
	return (human.gloves ? human.gloves.siemens_coefficient : 1) * human.physiology.siemens_coeff * human.dna.species.siemens_coeff

/datum/z121_lich_cast/lightning/damage_factor(mob/living/victim)
	return conductivity(victim)

/datum/z121_lich_cast/proc/shock(mob/living/victim, amount, factor)
	if(!iscarbon(victim))
		victim.electrocute_act(amount, controller.boss, factor, SHOCK_NOSTUN)
		return
	if(amount * factor < 1)
		return
	if(ishuman(victim))
		var/mob/living/carbon/human/human = victim
		human.electrocution_animation(10)
	SEND_SIGNAL(victim, COMSIG_LIVING_ELECTROCUTE_ACT, amount, controller.boss, factor, SHOCK_NOSTUN)
	victim.adjustFireLoss(amount * factor)

/datum/z121_lich_cast/lightning/hit(mob/living/victim, factor)
	shock(victim, damage, factor)

/datum/z121_lich_cast/lightning/verdict
	label = "冥雷裁决"
	warning = "冥雷裁决！红色雷印处将落下致命的雷柱！"
	windup = 2 SECONDS
	cooldown = 18 SECONDS
	damage = 100

/datum/z121_lich_cast/lightning/verdict/hit(mob/living/victim, factor)
	shock(victim, (get_turf(victim) in centers) ? damage : 60, factor)

/datum/z121_lich_cast/rain
	label = "毁灭火雨"
	warning = "毁灭火雨！避开燃烧的印记！"
	tint = GLOW_COLOR_FIRE
	impact_sound = 'sound/magic/fireball.ogg'
	room_spell = TRUE
	windup = 1.8 SECONDS
	cooldown = 14 SECONDS
	damage = 90
	var/list/centers = list()

/datum/z121_lich_cast/rain/damage_factor(mob/living/victim)
	return !HAS_TRAIT(victim, TRAIT_NOFIRE) && !HAS_TRAIT(victim, TRAIT_RESISTHEAT)

/datum/z121_lich_cast/rain/hit(mob/living/victim, factor)
	area_damage(victim, damage, BURN)

/datum/z121_lich_cast/ring
	label = "死亡震环"
	room_spell = TRUE
	windup = 1.5 SECONDS
	cooldown = 12 SECONDS
	damage = 75
	armor_bypass = 0.3
	waves = 2
	interval = 1.5 SECONDS

/datum/z121_lich_cast/ring/select_tiles()
	warning = wave == 1 ? "死亡震环！快寻找环带间的空隙！" : "震环正向外扩散！"
	return ..()

/datum/z121_lich_cast/judgment
	label = "永夜审判"
	room_spell = TRUE
	windup = 2.5 SECONDS
	cooldown = 26 SECONDS
	waves = 3
	interval = 2 SECONDS
	recovery = 4 SECONDS

/datum/z121_lich_cast/judgment/select_tiles()
	struck.Cut()
	var/static/list/damages = list(75, 80, 85)
	damage = damages[wave]
	tint = wave == 2 ? GLOW_COLOR_LIGHTNING : (wave == 3 ? "#ff4040" : GLOW_COLOR_ZIZO)
	impact_sound = wave == 2 ? 'sound/magic/lightning.ogg' : 'sound/magic/cosmic_expansion.ogg'
	warning = "永夜审判，第[wave]轮！避开亮起的印记！"
	return ..()

/datum/z121_lich_cast/judgment/damage_factor(mob/living/victim)
	return wave == 2 ? conductivity(victim) : 1

/datum/z121_lich_cast/judgment/hit(mob/living/victim, factor)
	if(wave == 2)
		shock(victim, damage, factor)
		return
	return ..()
