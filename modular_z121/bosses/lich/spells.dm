// 施法和分波都由同一个控制器推进。没有脱离战斗后仍能触发的技能定时器。
/datum/z121_lich_controller
	var/datum/z121_lich_cast/pending
	var/list/spell_cooldowns = list()
	var/next_major_spell = 0

/datum/z121_lich_controller/proc/try_spell()
	if(pending || !active() || world.time < recover_until || !can_see_unit(focus))
		return FALSE
	if(world.time >= next_major_spell)
		if(phase >= 4 && get_dist(boss, focus) <= 10 && begin_spell(/datum/z121_lich_cast/judgment))
			return TRUE
		if(phase >= 3)
			for(var/mob/living/player in visible_players)
				if(can_see_unit(player) && get_dist(boss, player) <= 4 && begin_spell(/datum/z121_lich_cast/ring))
					return TRUE
			if(begin_spell(/datum/z121_lich_cast/rain))
				return TRUE
		if(phase >= 2 && begin_spell(/datum/z121_lich_cast/lightning))
			return TRUE
		if(begin_spell(/datum/z121_lich_cast/bolt/fan))
			return TRUE
	return begin_spell(/datum/z121_lich_cast/bolt)

/datum/z121_lich_controller/proc/begin_spell(spell_type)
	if(world.time < spell_cooldowns[spell_type])
		return FALSE
	var/datum/z121_lich_cast/cast = new spell_type
	cast.controller = src
	cast.origin = get_turf(boss)
	cast.aim = get_turf(focus)
	if(!cast.warn(cast.windup))
		qdel(cast)
		return FALSE
	pending = cast
	boss.face_atom(focus)
	if(cast.major)
		next_major_spell = world.time + 4 SECONDS
	spell_cooldowns[spell_type] = world.time + cast.cooldown
	return TRUE

/datum/z121_lich_controller/proc/advance_spell()
	var/datum/z121_lich_cast/cast = pending
	if(!cast)
		return
	if(!active() || get_turf(boss) != cast.origin || !in_arena(cast.origin))
		cancel_spell()
		return
	if(world.time < cast.due)
		return
	cast.z121_recap_wave?.z121_finish_impact()
	cast.release()
	if(pending != cast || QDELETED(cast))
		return
	if(cast.wave < cast.waves)
		cast.wave++
		if(cast.warn(cast.interval))
			return
	if(cast.major)
		next_major_spell = world.time + 4 SECONDS
	recover_until = max(recover_until, world.time + cast.recovery)
	cancel_spell()

/datum/z121_lich_controller/proc/cancel_spell()
	QDEL_NULL(pending)

/datum/z121_lich_controller/proc/reset_spells()
	cancel_spell()
	clear_projectiles()
	spell_cooldowns.Cut()
	next_major_spell = 0

/datum/z121_lich_cast
	var/datum/z121_lich_controller/controller
	var/turf/origin
	var/turf/aim
	var/label
	var/warning
	var/tint = GLOW_COLOR_ZIZO
	var/impact_sound = 'sound/magic/repulse.ogg'
	var/major = TRUE
	var/windup
	var/cooldown
	var/recovery = 0.8 SECONDS
	var/damage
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
	controller = null
	origin = null
	aim = null
	return ..()

/datum/z121_lich_cast/proc/reachable(turf/tile)
	return tile && !tile.density && controller.in_arena(tile) && controller.clear_path(origin, tile)

/datum/z121_lich_cast/proc/warn(delay)
	tiles.Cut()
	select_tiles()
	if(!length(tiles))
		return FALSE
	due = world.time + delay
	z121_recap_wave = new(label, controller.boss, world.time, wave, due)
	z121_recap_wave.z121_blocked_by_antimagic = TRUE
	var/datum/weakref/cast_ref = WEAKREF(src)
	for(var/turf/tile as anything in tiles)
		var/obj/effect/z121_lich_warning/marker = new(tile)
		marker.z121_lich_cast_ref = cast_ref
		marker.name = label
		marker.color = tint
		markers += marker
	if(warning)
		controller.announce(span_boldwarning(warning))
	playsound(origin, 'sound/magic/charging.ogg', 50, TRUE)
	return TRUE

/datum/z121_lich_cast/proc/select_tiles()
	return

/datum/z121_lich_cast/proc/release()
	telegraph_clear(markers)
	playsound(origin, impact_sound, 75, TRUE)
	for(var/turf/tile as anything in tiles)
		if(!reachable(tile))
			continue
		for(var/mob/living/victim in tile)
			if((victim in struck) || !controller.can_hit(victim) || (victim.status_flags & GODMODE))
				continue
			struck += victim
			if(victim.anti_magic_check() || victim.guard_deflect_spell(label, FALSE, controller.boss, FALSE))
				continue
			new /obj/effect/temp_visual/spell_impact(tile, tint)
			hit(victim)
			if(QDELETED(src))
				return

/datum/z121_lich_cast/proc/hit(mob/living/victim)
	victim.z121_combat_ai?.confirmed_spell_contact(z121_recap_wave)
	victim.adjustBruteLoss(damage)

/datum/z121_lich_cast/bolt
	label = "奥术魔箭"
	tint = GLOW_COLOR_ARCANE
	major = FALSE
	windup = 0.6 SECONDS
	cooldown = 2.4 SECONDS
	recovery = 0.4 SECONDS
	var/list/angles = list(0)
	var/datum/weakref/aimed_unit

/datum/z121_lich_cast/bolt/fan
	label = "扇形魔箭"
	warning = "五道魔箭在大巫妖掌中展开！"
	major = TRUE
	windup = 1.2 SECONDS
	cooldown = 8 SECONDS
	recovery = 0.8 SECONDS
	angles = list(-30, -15, 0, 15, 30)

/datum/z121_lich_cast/bolt/reachable(turf/tile)
	return controller.bolt_clear(origin, tile)

/datum/z121_lich_cast/bolt/select_tiles()
	if(aim != origin && reachable(aim))
		aimed_unit = WEAKREF(controller.focus)
		tiles += aim

/datum/z121_lich_cast/bolt/release()
	telegraph_clear(markers)
	// 蓄力后目标仍须可见，只能射向原预警格。
	if(!controller.can_see_unit(aimed_unit?.resolve()) || !reachable(aim))
		return
	playsound(origin, 'sound/magic/charged.ogg', 65, TRUE)
	for(var/offset in angles)
		controller.launch_bolt(aim, offset, struck)

/datum/z121_lich_cast/lightning
	label = "亡灵雷阵"
	warning = "亡灵雷阵！快离开十字雷印！"
	tint = GLOW_COLOR_LIGHTNING
	impact_sound = 'sound/magic/lightning.ogg'
	windup = 1.8 SECONDS
	cooldown = 14 SECONDS
	damage = 35

/datum/z121_lich_cast/lightning/select_tiles()
	var/list/centers = list()
	for(var/mob/living/player in shuffle(controller.visible_players))
		if(!controller.can_see_unit(player))
			continue
		var/turf/center = get_turf(player)
		if(!reachable(center) || (center in centers))
			continue
		centers += center
		tiles |= center
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(center, direction)
			if(reachable(tile) && controller.clear_path(center, tile))
				tiles |= tile
		if(length(centers) == 3)
			break

/datum/z121_lich_cast/lightning/hit(mob/living/victim)
	// 仅对预警格内目标结算，避免 electrocute_act 沿拖拽、骑乘关系传到格外。
	if(HAS_TRAIT(victim, TRAIT_SHOCKIMMUNE))
		return
	var/conductivity = 1
	if(ishuman(victim))
		var/mob/living/carbon/human/human = victim
		conductivity = (human.gloves ? human.gloves.siemens_coefficient : 1) * human.physiology.siemens_coeff * human.dna.species.siemens_coeff
	if(conductivity > 0)
		new /obj/effect/temp_visual/thunderstrike_actual(get_turf(victim))
		victim.z121_combat_ai?.confirmed_spell_contact(z121_recap_wave)
		victim.adjustFireLoss(damage * conductivity)

/datum/z121_lich_cast/rain
	label = "毁灭火雨"
	warning = "毁灭火雨！避开燃烧的印记！"
	tint = GLOW_COLOR_FIRE
	impact_sound = 'sound/magic/fireball.ogg'
	windup = 2 SECONDS
	cooldown = 18 SECONDS
	damage = 45

/datum/z121_lich_cast/rain/select_tiles()
	var/list/centers = list()
	for(var/mob/living/player in shuffle(controller.visible_players))
		if(!controller.can_see_unit(player))
			continue
		var/turf/center = get_turf(player)
		if(reachable(center))
			centers |= center
		if(length(centers) == 5)
			break
	if(length(centers) < 5)
		var/list/options = list()
		for(var/turf/tile in range(4, aim))
			if(!(tile in centers) && reachable(tile))
				options += tile
		while(length(options) && length(centers) < 5)
			centers += pick_n_take(options)
	for(var/turf/center as anything in centers)
		for(var/turf/tile in range(1, center))
			if(reachable(tile) && controller.clear_path(center, tile))
				tiles |= tile

/datum/z121_lich_cast/rain/hit(mob/living/victim)
	if(HAS_TRAIT(victim, TRAIT_NOFIRE) || HAS_TRAIT(victim, TRAIT_RESISTHEAT))
		return
	new /obj/effect/temp_visual/fire/shortduration(get_turf(victim))
	victim.z121_combat_ai?.confirmed_spell_contact(z121_recap_wave)
	victim.adjustFireLoss(damage)

/datum/z121_lich_cast/ring
	label = "死亡震环"
	windup = 1.6 SECONDS
	cooldown = 16 SECONDS
	damage = 35
	waves = 2
	interval = 1.5 SECONDS

/datum/z121_lich_cast/ring/select_tiles()
	warning = wave == 1 ? "死亡震环！退开，或准备冲进内圈！" : "震环正向外扩散！"
	var/outer = wave * 2
	for(var/turf/tile in range(outer, origin))
		if(get_dist(tile, origin) > outer - 2 && reachable(tile))
			tiles += tile

/datum/z121_lich_cast/judgment
	label = "永夜审判"
	windup = 2.5 SECONDS
	cooldown = 30 SECONDS
	damage = 40
	waves = 3
	interval = 2 SECONDS
	recovery = 4 SECONDS
	impact_sound = 'sound/magic/cosmic_expansion.ogg'

/datum/z121_lich_cast/judgment/select_tiles()
	struck.Cut()
	var/list/directions = list("纵列", "横排", "斜线")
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
		if(controller.vacant(tile))
			open_counts[index]++
			open_total++
	for(var/index in shuffle(list(1, 2, 3)))
		if(!length(bands[index]) || length(bands[index]) * 2 > total || open_counts[index] * 2 > open_total)
			continue
		tiles = bands[index]
		return
