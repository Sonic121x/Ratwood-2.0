// 只保留原版法术的施法形状和视觉。受击、抗魔、偏转、阵营和波次由王座控制器统一结算。
/datum/z121_lich_cast/wither
	label = "枯萎诅咒"
	warning = "枯萎诅咒！避开连成一线的咒印！"
	tint = GLOW_COLOR_HEX
	impact_sound = 'sound/magic/shadowstep_destination.ogg'
	major = FALSE
	counter = TRUE
	windup = 1.4 SECONDS
	cooldown = 12 SECONDS
	damage = 40
	armor_bypass = 0.3

/datum/z121_lich_cast/wither/select_tiles()
	for(var/mob/living/player in ground_targets())
		if(player.loc == origin || get_dist(origin, player) > 10)
			continue
		aim = player.loc
		for(var/turf/tile as anything in get_line(origin, aim))
			if(tile != origin && reachable(tile))
				tiles += tile
		return

/datum/z121_lich_cast/wither/hit(mob/living/victim, factor)
	controller.apply_wither(victim)
	return ..()

/datum/z121_lich_cast/pressure
	label = "冥界重压"
	warning = "冥界重压！快离开脚下的方阵！"
	tint = GLOW_COLOR_KINESIS
	impact_sound = 'sound/magic/gravity.ogg'
	major = FALSE
	counter = TRUE
	windup = 1.3 SECONDS
	cooldown = 10 SECONDS
	damage = 60

/datum/z121_lich_cast/pressure/select_tiles()
	var/list/targets = ground_targets()
	if(!length(targets))
		return
	var/mob/living/player = targets[1]
	for(var/mob/living/candidate in targets)
		if(controller.standing_still(candidate))
			player = candidate
			break
	aim = player.loc
	tiles += aim

/datum/z121_lich_cast/pressure/hit(mob/living/victim, factor)
	var/resisted = controller.apply_pressure(victim)
	area_damage(victim, resisted ? 30 : damage, BRUTE)

/datum/z121_lich_cast/mist
	label = "坟墓寒雾"
	tint = GLOW_COLOR_ICE
	impact_sound = 'sound/spellbooks/crystal.ogg'
	windup = 1.5 SECONDS
	cooldown = 15 SECONDS
	damage = 20
	waves = 3
	interval = 1 SECONDS
	var/list/footprint = list()

/datum/z121_lich_cast/mist/select_tiles()
	struck.Cut()
	if(wave == 1)
		var/list/targets = ground_targets()
		var/best = -1
		for(var/mob/living/player in targets)
			var/value = controller.standing_still(player) ? 1 : 0
			if(!controller.bolt_clear(origin, player.loc))
				value += 3
			for(var/mob/living/other in targets)
				if(player != other && get_dist(player, other) <= 1)
					value += 2
			if(value > best)
				best = value
				aim = player.loc
		if(best < 0)
			return
		warning = "坟墓寒雾！寒气将连续爆发三次，快离开雾区！"
		for(var/turf/tile in range(1, aim))
			if(reachable(tile) && controller.ground_clear(aim, tile))
				footprint += tile
	else
		warning = null
		charge_sound = null
		impact_sound = 'sound/spellbooks/icicle.ogg'
	// 后续只在原有预警区域内重验障碍，不刷新落点或扩大范围。
	if(!reachable(aim))
		return
	for(var/turf/tile as anything in footprint)
		add_area_tile(aim, tile)

/datum/z121_lich_cast/mist/hit(mob/living/victim, factor)
	controller.apply_chill(victim)
	area_damage(victim, damage, BURN)
