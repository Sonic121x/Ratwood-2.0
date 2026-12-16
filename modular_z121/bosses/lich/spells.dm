// 所有攻击、召唤和破墙共用 pending。预警到期只唤醒同一个调度器。
/datum/z121_lich_controller
	var/datum/z121_lich_cast/pending
	var/list/spell_cooldowns = list()
	var/next_major_spell = 0
	var/next_counter = 0
	var/major_index = 1

/datum/z121_lich_controller/proc/try_spell()
	if(pending || !active() || world.time < recover_until || !can_see_unit(focus))
		return FALSE
	if(world.time >= next_major_spell)
		if(phase == 4 && get_dist(boss, focus) <= 10 && begin_spell(/datum/z121_lich_cast/judgment))
			return TRUE
		// 在本阶段可用的强攻之间循环。没有合法预警格的技能不扣冷却。
		var/static/list/first = list(/datum/z121_lich_cast/bolt/fan)
		var/static/list/second = list(/datum/z121_lich_cast/lightning, /datum/z121_lich_cast/mist, /datum/z121_lich_cast/bolt/fan)
		var/static/list/third = list(/datum/z121_lich_cast/rain, /datum/z121_lich_cast/ring, /datum/z121_lich_cast/lightning/verdict, /datum/z121_lich_cast/mist, /datum/z121_lich_cast/lightning, /datum/z121_lich_cast/bolt/fan)
		var/list/rotation = phase >= 3 ? third : (phase == 2 ? second : first)
		for(var/i in 1 to length(rotation))
			var/spell_type = rotation[major_index]
			major_index = (major_index % length(rotation)) + 1
			if(begin_spell(spell_type))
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
	var/turf/target_tile = aim_override || get_turf(focus)
	if(!in_arena(target_tile))
		return FALSE
	var/datum/z121_lich_cast/cast = new spell_type
	cast.controller = src
	cast.origin = get_turf(boss)
	cast.aim = target_tile
	if(!cast.warn(cast.windup))
		qdel(cast)
		return FALSE
	pending = cast
	if(cast.aim != cast.origin)
		boss.face_atom(cast.aim)
	if(cast.major)
		next_major_spell = world.time + 4 SECONDS
	if(phase == 4 && spell_type == /datum/z121_lich_cast/bolt)
		cast.cooldown = 1.6 SECONDS
	spell_cooldowns[spell_type] = world.time + cast.cooldown
	return TRUE

/datum/z121_lich_controller/proc/advance_spell()
	var/datum/z121_lich_cast/cast = pending
	if(!cast)
		return
	if(!active() || boss.loc != cast.origin || !in_arena(cast.origin))
		cancel_spell()
		return
	if(world.time < cast.due)
		return
	cast.finish_warning()
	cast.release()
	if(pending != cast || QDELETED(cast))
		return
	cast.z121_recap_wave?.z121_finish_impact()
	if(cast.major)
		next_major_spell = world.time + 4 SECONDS
	if(cast.wave < cast.waves)
		cast.wave++
		if(cast.warn(cast.interval))
			return
	if(cast.counter)
		next_counter = world.time + 4 SECONDS
	recover_until = max(recover_until, world.time + cast.recovery)
	QDEL_NULL(pending)

/datum/z121_lich_controller/proc/cancel_spell()
	if(pending)
		clear_effects()
	QDEL_NULL(pending)

/datum/z121_lich_controller/proc/reset_spells()
	cancel_spell()
	clear_projectiles()
	clear_effects()
	clear_maladies()
	reset_barrier()
	spell_cooldowns.Cut()
	major_index = 1
	next_major_spell = 0
	next_counter = 0

/datum/z121_lich_cast
	var/datum/z121_lich_controller/controller
	var/turf/origin
	var/turf/aim
	var/label
	var/warning
	var/tint = GLOW_COLOR_ZIZO
	var/charge_sound = 'sound/magic/charging.ogg'
	var/impact_sound = 'sound/magic/repulse.ogg'
	var/major = TRUE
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
	var/list/impact_sources
	var/list/markers = list()
	var/list/struck = list()
	var/datum/z121_fight_wave/z121_recap_wave

/datum/z121_lich_cast/Destroy()
	z121_recap_wave?.z121_cancel_impact()
	telegraph_clear(markers)
	controller = null
	origin = null
	aim = null
	return ..()

/datum/z121_lich_cast/proc/reachable(turf/tile)
	return tile && controller.ground_clear(origin, tile)

// 记录预警时实际覆盖该格的中心。重叠区域只结算一次，新屏障可以切断其中一条或全部路径。
/datum/z121_lich_cast/proc/add_area_tile(turf/center, turf/tile)
	if(!reachable(tile) || !controller.ground_clear(center, tile))
		return
	tiles |= tile
	LAZYADDASSOCLIST(impact_sources, tile, center)

/datum/z121_lich_cast/proc/can_resolve(turf/tile)
	if(!reachable(tile))
		return FALSE
	if(!impact_sources)
		return TRUE
	for(var/turf/center as anything in impact_sources[tile])
		if(reachable(center) && controller.ground_clear(center, tile))
			return TRUE
	return FALSE

/datum/z121_lich_cast/proc/warn(delay)
	tiles.Cut()
	impact_sources = null
	select_tiles()
	if(!length(tiles))
		return FALSE
	due = world.time + delay
	// 破墙和召唤预警不会被代打 AI 计入伤害或闪避统计。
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
		show_warning(tile, delay)
	if(warning)
		controller.announce(span_boldwarning(warning))
	if(charge_sound)
		playsound(origin, charge_sound, 50, TRUE)
	// 例如 0.5 秒前摇不应被 0.2 秒的处理间隔拖到 0.6 秒。打断时随本次施法一同删除。
	addtimer(CALLBACK(src, PROC_REF(wake_controller), wave), delay, TIMER_DELETE_ME)
	return TRUE

/datum/z121_lich_cast/proc/wake_controller(expected_wave)
	if(!QDELETED(controller) && controller.pending == src && wave == expected_wave && world.time >= due)
		controller.process()

/datum/z121_lich_cast/proc/select_tiles()
	return

/datum/z121_lich_cast/proc/release()
	for(var/turf/tile as anything in tiles)
		if(!can_resolve(tile))
			continue
		// 即使挑战者已离开，固定格仍会播放爆发动画。
		show_impact(tile)
		for(var/mob/living/victim in tile)
			if((victim in struck) || !controller.can_hit(victim))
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
	label = "奥术魔箭"
	tint = GLOW_COLOR_ARCANE
	impact_sound = 'sound/magic/charged.ogg'
	major = FALSE
	windup = 0.5 SECONDS
	cooldown = 2 SECONDS
	recovery = 0.4 SECONDS
	var/list/angles = list(0)
	var/datum/weakref/aimed_unit

/datum/z121_lich_cast/bolt/fan
	label = "亡魂弹幕"
	warning = "七道魔箭在大巫妖掌中展开！"
	tint = GLOW_COLOR_ZIZO
	major = TRUE
	windup = 1 SECONDS
	cooldown = 8 SECONDS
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
	if(!controller.can_see_unit(aimed_unit?.resolve()) || !reachable(aim))
		return
	for(var/offset in angles)
		controller.launch_bolt(aim, offset, struck)
		if(QDELETED(src))
			return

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
	warning = "亡灵雷阵！快离开十字雷印！"
	tint = GLOW_COLOR_LIGHTNING
	impact_sound = 'sound/magic/lightning.ogg'
	windup = 1.6 SECONDS
	cooldown = 12 SECONDS
	damage = 75
	var/list/centers = list()

/datum/z121_lich_cast/lightning/select_tiles()
	for(var/mob/living/player in shuffle(ground_targets()))
		var/turf/center = player.loc
		if(center in centers)
			continue
		centers += center
		add_area_tile(center, center)
		for(var/direction in GLOB.cardinals)
			add_area_tile(center, get_step(center, direction))
		if(length(centers) == 3)
			break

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
	warning = "冥雷裁决！远离雷暴中心！"
	windup = 2 SECONDS
	cooldown = 20 SECONDS
	damage = 100

/datum/z121_lich_cast/lightning/verdict/select_tiles()
	var/list/targets = ground_targets()
	var/best = 0
	for(var/mob/living/player in targets)
		var/count = 0
		for(var/mob/living/other in targets)
			if(get_dist(player, other) <= 2)
				count++
		if(count > best)
			best = count
			aim = player.loc
	if(!best)
		return
	centers += aim
	for(var/turf/tile in range(2, aim))
		add_area_tile(aim, tile)

/datum/z121_lich_cast/lightning/verdict/hit(mob/living/victim, factor)
	shock(victim, victim.loc == aim ? damage : 60, factor)

/datum/z121_lich_cast/rain
	label = "毁灭火雨"
	warning = "毁灭火雨！避开燃烧的印记！"
	tint = GLOW_COLOR_FIRE
	impact_sound = 'sound/magic/fireball.ogg'
	windup = 1.8 SECONDS
	cooldown = 16 SECONDS
	damage = 90
	var/list/centers = list()

/datum/z121_lich_cast/rain/select_tiles()
	for(var/mob/living/player in ground_targets())
		centers |= player.loc
		if(length(centers) == 5)
			break
	if(!length(centers))
		return
	// 先选玩家格，剩余火柱优先封锁通向周边的退路，所有重叠格共用命中表。
	aim = centers[1]
	if(length(centers) < 5)
		var/list/exits = list()
		var/list/options = list()
		for(var/turf/tile in range(4, aim))
			if((tile in centers) || !controller.vacant(tile) || !reachable(tile))
				continue
			if(get_dist(aim, tile) == 2 && controller.ground_clear(aim, tile))
				exits += tile
			else
				options += tile
		while(length(centers) < 5 && (length(exits) || length(options)))
			centers += pick_n_take(length(exits) ? exits : options)
	for(var/turf/center as anything in centers)
		for(var/turf/tile in range(1, center))
			add_area_tile(center, tile)

/datum/z121_lich_cast/rain/damage_factor(mob/living/victim)
	return !HAS_TRAIT(victim, TRAIT_NOFIRE) && !HAS_TRAIT(victim, TRAIT_RESISTHEAT)

/datum/z121_lich_cast/rain/hit(mob/living/victim, factor)
	area_damage(victim, damage, BURN)

/datum/z121_lich_cast/ring
	label = "死亡震环"
	windup = 1.5 SECONDS
	cooldown = 14 SECONDS
	damage = 75
	armor_bypass = 0.3
	waves = 2
	interval = 1.5 SECONDS

/datum/z121_lich_cast/ring/reachable(turf/tile)
	return tile && controller.clear_path(origin, tile)

/datum/z121_lich_cast/ring/select_tiles()
	if(wave == 1)
		var/has_target = FALSE
		for(var/mob/living/player in ground_targets())
			if(player.loc != origin && get_dist(player, origin) <= 4)
				has_target = TRUE
				break
		if(!has_target)
			return
	warning = wave == 1 ? "死亡震环！退开，或准备冲进内圈！" : "震环正向外扩散！"
	var/outer = wave * 2
	for(var/turf/tile in range(outer, origin))
		if(get_dist(tile, origin) > outer - 2 && reachable(tile))
			tiles += tile

/datum/z121_lich_cast/judgment
	label = "永夜审判"
	windup = 2.5 SECONDS
	cooldown = 30 SECONDS
	waves = 3
	interval = 2 SECONDS
	recovery = 4 SECONDS

/datum/z121_lich_cast/judgment/select_tiles()
	if(wave == 1 && !reachable(aim))
		return
	struck.Cut()
	var/static/list/directions = list("纵列", "横排", "斜线")
	var/static/list/damages = list(75, 80, 85)
	damage = damages[wave]
	tint = wave == 2 ? GLOW_COLOR_LIGHTNING : (wave == 3 ? "#ff4040" : GLOW_COLOR_ZIZO)
	impact_sound = wave == 2 ? 'sound/magic/lightning.ogg' : 'sound/magic/cosmic_expansion.ogg'
	warning = "永夜审判，第[wave]轮！避开[directions[wave]]上的印记！"
	// 每三条只选一条。障碍物、边界和角色占位会改变各条带中真正可走的格数。
	var/list/bands = list(list(), list(), list())
	var/list/open_counts = list(0, 0, 0)
	var/open_total = 0
	var/total = 0
	for(var/turf/tile in range(10, origin))
		if(!reachable(tile))
			continue
		var/stripe = tile.x
		if(wave == 2)
			stripe = tile.y
		else if(wave == 3)
			stripe = tile.x + tile.y
		var/index = (stripe % 3) + 1
		bands[index] += tile
		total++
		if(controller.vacant(tile) && tile.can_traverse_safely(controller.boss) && !(locate(/obj/effect/curtain_fire) in tile))
			open_counts[index]++
			open_total++
	for(var/index in shuffle(list(1, 2, 3)))
		if(!length(bands[index]) || length(bands[index]) * 2 > total || open_counts[index] * 2 > open_total)
			continue
		tiles = bands[index]
		return

/datum/z121_lich_cast/judgment/damage_factor(mob/living/victim)
	return wave == 2 ? conductivity(victim) : 1

/datum/z121_lich_cast/judgment/hit(mob/living/victim, factor)
	if(wave == 2)
		shock(victim, damage, factor)
		return
	return ..()
