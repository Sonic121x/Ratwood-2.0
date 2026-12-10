// null 表示非预警；0 表示只影响标记本格。旧陨星只标记中心，但原生冲击半径为三格。
/obj/effect/temp_visual
	var/z121_warning_radius

/obj/effect/temp_visual/telegraph
	z121_warning_radius = 0

/obj/effect/temp_visual/telegraph/z121_spatial_fracture/burst
	z121_warning_radius = null

/obj/effect/temp_visual/grasp_telegraph
	z121_warning_radius = 0

/obj/effect/temp_visual/grasp_telegraph/long
	z121_warning_radius = null

/obj/effect/temp_visual/slick_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/lava_warning
	z121_warning_radius = 0

/obj/effect/temp_visual/marker
	z121_warning_radius = 0

/obj/effect/temp_visual/target
	z121_warning_radius = 3

/obj/effect/temp_visual/proc/z121_get_warning_radius()
	return z121_warning_radius

// 陨石与火球在地面标记消失后仍会下落；飞行阶段沿用此次施法的实际溅射范围。
/obj/effect/temp_visual/falling_boulder/z121_get_warning_radius()
	var/datum/action/cooldown/spell/source_spell = on_impact?.object
	if(istype(source_spell, /datum/action/cooldown/spell/grenzel_meteor))
		var/datum/action/cooldown/spell/grenzel_meteor/meteor = source_spell
		return meteor.blast_radius
	if(istype(source_spell, /datum/action/cooldown/spell/fire_strike))
		var/datum/action/cooldown/spell/fire_strike/fireball = source_spell
		return fireball.blast_radius
	return 1

/datum/z121_ai_fight
	var/list/warned_turfs = list()
	var/evading = FALSE
	var/moving = FALSE

/datum/z121_ai_fight/proc/refresh_warnings()
	warned_turfs.Cut()
	for(var/obj/effect/temp_visual/warning in view(player.view, fighter))
		var/radius = warning.z121_get_warning_radius()
		if(isnull(radius) || QDELETED(warning) || !isturf(warning.loc))
			continue
		var/turf/center = warning.loc
		warned_turfs[center] = TRUE
		if(radius)
			for(var/turf/tile in RANGE_TURFS(radius, center))
				warned_turfs[tile] = TRUE

// A* 搜索和实际落脚共用判定；已处于预警区时则由撤离逻辑单独控制。
/turf/proc/z121_fight_path_step(mob/living/carbon/human/mover, turf/destination, id)
	var/datum/z121_ai_fight/session = mover.client?.z121_fight
	if(!session || !destination || destination.z != z || session.warned_turfs[destination])
		return FALSE
	if(destination.x != x && destination.y != y)
		// 原生斜移可能只迈出一个正交子步，因此两侧都不能是预警格。
		if(session.warned_turfs[locate(destination.x, y, z)] || session.warned_turfs[locate(x, destination.y, z)])
			return FALSE
	return reachableTurftest(mover, destination, id)

#define Z121_AI_ESCAPE_DISTANCE 6

/datum/z121_ai_fight/proc/badly_hurt()
	if(fighter.health <= fighter.maxHealth * 0.35)
		return TRUE
	if(fighter.get_blood_volume() <= BLOOD_VOLUME_BAD && !(NOBLOOD in fighter.dna?.species?.species_traits) && !HAS_TRAIT(fighter, TRAIT_BLOODLOSS_IMMUNE) && !HAS_TRAIT(fighter, TRAIT_NO_BLOODLOSS_EFFECTS))
		return TRUE
	// 人形身体的普通钝伤、斩伤可重创头胸，而总生命值仍然很高。
	var/static/list/vital_zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST)
	for(var/zone in vital_zones)
		var/obj/item/bodypart/part = fighter.get_bodypart(zone)
		if(part && part.max_damage > 0 && part.get_damage() >= part.max_damage * 0.8)
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/check_retreat()
	SIGNAL_HANDLER
	if(QDELETED(src) || fleeing || !badly_hurt())
		return
	fleeing = TRUE
	path = null
	blocked_since = null
	if(started_special?.howner == fighter)
		started_special.cancelled = TRUE
	if(releasing)
		fighter.swing_state = FALSE
	to_chat(player, span_warning("伤势危急，近战 AI 正在脱离[enemy]。"))

/datum/z121_ai_fight/proc/withdraw()
	if(!validate())
		return
	var/leaving_warning = warned_turfs[fighter.loc]
	if(!fleeing && !leaving_warning)
		evading = FALSE
		return
	if(leaving_warning || get_dist(fighter, enemy) < Z121_AI_ESCAPE_DISTANCE)
		var/turf/step
		if((fighter.mobility_flags & MOBILITY_MOVE) && !fighter.incapacitated() && !fighter.restrained())
			step = escape_step(leaving_warning)
		if(step && move_one(step))
			blocked_since = null
		else if(QDELETED(src))
			return
		else if(isnull(blocked_since))
			blocked_since = world.time
		else if(world.time >= blocked_since + 3 SECONDS)
			finish(fleeing ? "已连续三秒无法脱身，身体交还给你。" : "已连续三秒无法撤出预警区。")
			return
	if(fleeing && !warned_turfs[fighter.loc] && get_dist(fighter, enemy) >= Z121_AI_ESCAPE_DISTANCE)
		finish("已与敌人拉开距离，身体交还给你。")
		return
	evading = FALSE

// 在预警中找最近的出口；在安全格撤退时找能拉开距离的路线，允许先绕过墙角。
/datum/z121_ai_fight/proc/escape_step(leaving_warning)
	var/turf/origin = get_turf(fighter)
	var/list/queue = list(origin)
	var/list/first_steps = list()
	var/list/directions = GLOB.cardinals
	var/best_distance = get_dist(origin, enemy)
	var/turf/best_step
	if(fleeing)
		var/away = get_dir(enemy, origin)
		directions = list()
		for(var/direction in GLOB.cardinals)
			if(direction & away)
				directions += direction
		directions |= GLOB.cardinals
	first_steps[origin] = origin
	for(var/i = 1; i <= length(queue); i++)
		var/turf/current = queue[i]
		for(var/direction in directions)
			var/turf/next = get_step(current, direction)
			if(!next || next == enemy.loc || first_steps[next] || get_dist(origin, next) > 8)
				continue
			if((!leaving_warning && warned_turfs[next]) || !current.reachableTurftest(fighter, next, null))
				continue
			var/turf/first = current == origin ? next : first_steps[current]
			if(leaving_warning && !warned_turfs[next])
				return first
			if(!leaving_warning)
				var/distance = get_dist(next, enemy)
				if(distance >= Z121_AI_ESCAPE_DISTANCE)
					return first
				if(distance > best_distance)
					best_distance = distance
					best_step = first
			first_steps[next] = first
			queue += next
	return best_step

#undef Z121_AI_ESCAPE_DISTANCE
