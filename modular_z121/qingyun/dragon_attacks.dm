// 同一条路径用于选招、画预警和命中。不得穿墙、跨层或借道战场外的地格。
/datum/qingyun_duel/proc/open_tile(turf/tile)
	return contract.in_arena(tile) && !tile.opacity && !tile.is_blocked_turf(exclude_mobs = TRUE)

/datum/qingyun_duel/proc/clear_path(turf/start, turf/end)
	if(!contract.in_arena(start) || !contract.in_arena(end))
		return FALSE
	for(var/turf/tile as anything in get_line(start, end))
		if(tile == start)
			continue
		if(!open_tile(tile))
			return FALSE
	return TRUE

// 两轮震环共用一次出招的命中记录。落点一经预告，只能缩小，不能随目标移动。
/datum/qingyun_strike
	var/primary = TRUE
	var/knockdown = FALSE
	var/windup
	var/damage
	var/warning
	var/tint
	var/impact_sound = 'sound/misc/bamf.ogg'
	var/impact_visual = /obj/effect/temp_visual/small_smoke/halfsecond
	var/turf/origin
	var/turf/focus
	var/mob/living/victim
	var/obj/structure/qingyun_pillar/pillar
	var/impact_at
	var/list/tiles = list()
	var/list/outer = list()
	var/list/marks = list()
	var/list/outer_marks = list()
	var/list/struck = list()

/datum/qingyun_strike/Destroy()
	telegraph_clear(marks)
	telegraph_clear(outer_marks)
	victim = null
	if(!QDELETED(pillar))
		pillar.color = initial(pillar.color)
	pillar = null
	struck.Cut()
	tiles.Cut()
	outer.Cut()
	return ..()

/datum/qingyun_strike/proc/prepare(datum/qingyun_duel/duel, mob/living/quarry, obj/structure/qingyun_pillar/source)
	if(!isturf(quarry.loc) || !duel.dragon.CanAttack(quarry))
		return FALSE
	victim = quarry
	pillar = source
	origin = get_turf(pillar || duel.dragon)
	focus = get_turf(victim)
	if(!duel.clear_path(origin, focus))
		return FALSE
	build_pattern(duel)
	return (focus in tiles)

/datum/qingyun_strike/proc/build_pattern(datum/qingyun_duel/duel)
	tiles += focus

/datum/qingyun_strike/proc/warn(datum/qingyun_duel/duel)
	impact_at = world.time + windup
	duel.contract.field_message(span_danger(warning))
	for(var/turf/tile as anything in tiles)
		marks += new /obj/effect/temp_visual/telegraph/qingyun(tile, windup, tint)
	for(var/turf/tile as anything in outer)
		outer_marks += new /obj/effect/temp_visual/telegraph/qingyun(tile, windup + 1.5 SECONDS, "#eda23a")

/obj/effect/temp_visual/telegraph/qingyun
	name = "噬云的攻势"
	light_outer_range = 0
	alpha = 115

/obj/effect/temp_visual/telegraph/qingyun/Initialize(mapload, custom_duration, tint)
	// 结算时主动移除，额外留出调度器的取整时间，避免预警先消失。
	. = ..(mapload, custom_duration + 1 SECONDS)
	// 原图偏红，用红通道的明暗重着色，保留雷纹和龙息的蓝紫色。
	var/list/channels = rgb2num(tint)
	color = list(channels[1] / 255, channels[2] / 255, channels[3] / 255, 0, 0, 0, 0, 0, 0)
	animate(src, alpha = 240, time = custom_duration)

/datum/qingyun_strike/proc/resolve(datum/qingyun_duel/duel)
	var/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/beast = duel.dragon
	telegraph_clear(marks)
	if(!duel.active() || beast.incapacitated() || beast.binded || !beast.can_act || get_turf(pillar || beast) != origin)
		return TRUE
	if(!before_impact(duel))
		return TRUE
	playsound(origin, impact_sound, 55, TRUE)
	for(var/turf/tile as anything in tiles)
		if(!can_land(duel, tile))
			continue
		if(impact_visual)
			new impact_visual(tile, get_dir(origin, tile))
		for(var/mob/living/fighter in tile)
			if(fighter == beast || (fighter in struck) || !beast.CanAttack(fighter))
				continue
			struck += fighter
			hit(duel, fighter)
			if(QDELETED(src) || QDELETED(duel) || !duel.active())
				return TRUE
	if(!length(outer))
		return TRUE
	tiles = outer
	outer = list()
	marks = outer_marks
	outer_marks = list()
	impact_at = world.time + 1.5 SECONDS
	return FALSE

/datum/qingyun_strike/proc/before_impact(datum/qingyun_duel/duel)
	return TRUE

/datum/qingyun_strike/proc/can_land(datum/qingyun_duel/duel, turf/tile)
	return duel.clear_path(origin, tile)

/datum/qingyun_strike/proc/hit(datum/qingyun_duel/duel, mob/living/fighter)
	fighter.apply_damage(damage, BRUTE)
	if(knockdown && !QDELETED(fighter) && fighter.stat != DEAD)
		shake_camera(fighter, 2, 1)
		fighter.Knockdown(1 SECONDS)
		duel.is_protected(fighter)

/datum/qingyun_strike/claw
	primary = FALSE
	windup = 0.8 SECONDS
	warning = "噬云扣起利爪，直取身前！"
	tint = "#ff5245"
	impact_visual = null
	impact_sound = 'sound/combat/wooshes/bladed/wooshsmall (2).ogg'

/datum/qingyun_strike/claw/hit(datum/qingyun_duel/duel, mob/living/fighter)
	if(fighter != victim || !duel.dragon.Adjacent(fighter))
		return
	// 仅普攻进入原生近战链，沿用 90 点龙爪、招架、闪避、盾牌与护甲。
	if(duel.dragon.target != fighter)
		duel.dragon.GiveTarget(fighter)
	duel.releasing_claw = TRUE
	duel.dragon.AttackingTarget()
	if(!QDELETED(duel))
		duel.releasing_claw = FALSE

/datum/qingyun_strike/tail
	primary = FALSE
	windup = 1 SECONDS
	damage = 25
	warning = "噬云回身甩尾，长尾朝拖住它的人扫来！"
	tint = "#e99953"
	impact_sound = 'sound/combat/wooshes/blunt/wooshhuge (1).ogg'
	impact_visual = /obj/effect/temp_visual/dir_setting/cleave_visual

/datum/qingyun_strike/sweep
	windup = 1.4 SECONDS
	damage = 50
	warning = "噬云压低肩膀，左爪深深陷进泥土。碎石沿着爪尖滚了出去。"
	tint = "#ff7833"
	impact_sound = 'sound/combat/wooshes/bladed/wooshhuge (2).ogg'
	impact_visual = /obj/effect/temp_visual/dir_setting/cleave_visual

// 从正北顺时针计算地格夹角，不受巨兽 96 像素立绘偏移影响。
/datum/qingyun_strike/proc/bearing(turf/tile)
	var/dx = tile.x - origin.x
	var/dy = tile.y - origin.y
	return ATAN2(dy, dx)

/datum/qingyun_strike/sweep/build_pattern(datum/qingyun_duel/duel)
	var/facing = focus == origin ? dir2angle(duel.dragon.dir) : bearing(focus)
	var/limit = cos(duel.dragon.enraged ? 60 : 45)
	for(var/turf/tile in RANGE_TURFS(3, origin))
		if(tile == origin || cos(bearing(tile) - facing) + 0.0001 >= limit)
			if(duel.clear_path(origin, tile))
				tiles += tile

/datum/qingyun_strike/breath
	windup = 1.8 SECONDS
	damage = 40
	warning = "噬云胸腹间的鳞片逐次亮起。它张开巨口，四周的光仿佛都被吸了进去。"
	tint = "#c38aff"
	impact_sound = 'sound/magic/fireball.ogg'
	impact_visual = /obj/effect/temp_visual/dragonfire/qingyun
	var/list/rays = list()

/obj/effect/temp_visual/dragonfire/qingyun
	color = "#bc6aff"
	light_color = "#b654fb"
	light_outer_range = 1

/datum/qingyun_strike/breath/build_pattern(datum/qingyun_duel/duel)
	var/facing = bearing(focus)
	var/list/angles = duel.dragon.enraged ? list(-30, 0, 30) : list(0)
	for(var/angle in angles)
		var/list/ray = list()
		var/dx = sin(facing + angle)
		var/dy = cos(facing + angle)
		var/scale = max(abs(dx), abs(dy))
		for(var/i in 1 to 7)
			var/turf/tile = locate(origin.x + round(i * dx / scale, 1), origin.y + round(i * dy / scale, 1), origin.z)
			if(!duel.open_tile(tile))
				break
			ray += tile
			tiles |= tile
		rays += list(ray)

// 按每条射线预告时的格序复核。中途筑墙会截断后半段，拆墙不会延长龙息。
/datum/qingyun_strike/breath/can_land(datum/qingyun_duel/duel, turf/tile)
	for(var/list/ray as anything in rays)
		if(!(tile in ray))
			continue
		for(var/turf/step as anything in ray)
			if(!duel.open_tile(step))
				break
			if(step == tile)
				return TRUE
	return FALSE

/datum/qingyun_strike/breath/hit(datum/qingyun_duel/duel, mob/living/fighter)
	if(!fighter.anti_magic_check())
		fighter.apply_damage(damage, BURN)

/datum/qingyun_strike/ring
	windup = 2 SECONDS
	damage = 35
	tint = "#ffef94"

/datum/qingyun_strike/ring/build_pattern(datum/qingyun_duel/duel)
	var/radius = duel.dragon.enraged ? 6 : 4
	var/limit = cos(45)
	var/facing = bearing(focus)
	var/list/directions = shuffle(GLOB.alldirs.Copy())
	var/gap
	for(var/direction in directions)
		if(cos(facing - dir2angle(direction)) >= limit)
			continue
		var/turf/step_out = get_step(origin, direction)
		if(step_out && duel.clear_path(origin, get_step(step_out, direction)))
			gap = direction
			break
	if(!gap)
		return
	warning = "巨兽双翼猛然展开，一圈裂纹绕着它的脚下蔓延。唯独[get_direction_display(gap)]那片土地，仍旧完好。"
	if(duel.dragon.enraged)
		warning += "更远处，第二圈裂纹也亮了起来！"
	for(var/turf/tile in RANGE_TURFS(radius, origin))
		var/distance = get_dist(origin, tile)
		if(distance < 2 || cos(bearing(tile) - dir2angle(gap)) >= limit || !duel.clear_path(origin, tile))
			continue
		if(distance <= 4)
			tiles += tile
		else
			outer += tile

/datum/qingyun_strike/slam
	windup = 1.5 SECONDS
	damage = 25
	knockdown = TRUE
	warning = "噬云抬起双爪，脚下的地面寸寸隆起！"
	tint = "#eb5350"

/datum/qingyun_strike/slam/build_pattern(datum/qingyun_duel/duel)
	for(var/turf/tile in RANGE_TURFS(2, origin))
		if(duel.clear_path(origin, tile))
			tiles += tile

/datum/qingyun_strike/dive
	windup = 2 SECONDS
	damage = 35
	knockdown = TRUE
	warning = "噬云腾空而起，黑影笼住了落点！"
	tint = "#d8419b"

/datum/qingyun_strike/dive/build_pattern(datum/qingyun_duel/duel)
	for(var/turf/tile in RANGE_TURFS(1, focus))
		if(can_land(duel, tile))
			tiles += tile

/datum/qingyun_strike/dive/can_land(datum/qingyun_duel/duel, turf/tile)
	return ..() && duel.clear_path(focus, tile)

/datum/qingyun_strike/dive/warn(datum/qingyun_duel/duel)
	..()
	duel.dragon.icon_state = "shadow"

/datum/qingyun_strike/dive/before_impact(datum/qingyun_duel/duel)
	if(!duel.clear_path(origin, focus))
		return FALSE
	duel.dragon.forceMove(focus)
	return duel.dragon.loc == focus

/datum/qingyun_strike/thunder
	windup = 1.6 SECONDS
	damage = 35
	warning = "噬云仰首嘶鸣，青白的雷纹在地面交错。"
	tint = "#88ddff"
	impact_sound = 'sound/magic/lightning.ogg'
	impact_visual = /obj/effect/temp_visual/lightning

/datum/qingyun_strike/thunder/build_pattern(datum/qingyun_duel/duel)
	var/radius = duel.dragon.enraged ? 3 : 1
	for(var/turf/tile in RANGE_TURFS(radius, focus))
		if(duel.dragon.enraged && tile.x != focus.x && tile.y != focus.y)
			continue
		if(can_land(duel, tile))
			tiles += tile

/datum/qingyun_strike/thunder/before_impact(datum/qingyun_duel/duel)
	return duel.clear_path(origin, focus)

/datum/qingyun_strike/thunder/can_land(datum/qingyun_duel/duel, turf/tile)
	return ..() && duel.clear_path(focus, tile)

/datum/qingyun_strike/bolt
	parent_type = /datum/qingyun_strike/thunder
	primary = FALSE
	windup = 1.8 SECONDS
	damage = 18
	warning = "方尖碑嗡鸣，脚下浮起一道细小的雷纹。"
	tint = "#62ffef"

/datum/qingyun_strike/bolt/build_pattern(datum/qingyun_duel/duel)
	tiles += focus

/datum/qingyun_strike/bolt/warn(datum/qingyun_duel/duel)
	..()
	pillar.color = tint
	to_chat(victim, span_userdanger("方尖碑已锁定脚下这块地，快移开！"))

/datum/qingyun_strike/bolt/before_impact(datum/qingyun_duel/duel)
	return !QDELETED(pillar) && pillar.duel == duel && get_dist(origin, focus) <= 6 && ..()

// 与符阵一样逐人结算。原生 electrocute_act 即便禁用麻痹，仍会传导给救援者。
/datum/qingyun_strike/thunder/hit(datum/qingyun_duel/duel, mob/living/fighter)
	if(fighter.anti_magic_check() || HAS_TRAIT(fighter, TRAIT_SHOCKIMMUNE))
		return
	var/conductivity = 1
	if(ishuman(fighter))
		var/mob/living/carbon/human/person = fighter
		conductivity = (person.gloves ? person.gloves.siemens_coefficient : 1) * person.physiology.siemens_coeff * person.dna.species.siemens_coeff
		if(conductivity <= 0)
			return
		person.electrocution_animation(10)
	var/atom/source = pillar || duel.dragon
	SEND_SIGNAL(fighter, COMSIG_LIVING_ELECTROCUTE_ACT, damage, source, conductivity, SHOCK_NOSTUN)
	fighter.adjustFireLoss(damage * conductivity)
	SEND_SIGNAL(fighter, COMSIG_ATOM_WAS_ATTACKED, duel.dragon, damage * conductivity)
