// 法阵覆盖与移动通行无关。建筑上的角色仍受地板攻击，特殊屏障同格有家具时也必须生效。
/datum/z121_lich_controller
	var/const/room_open_floor = 1
	var/const/room_building = 2

/datum/z121_lich_controller/proc/room_floor_kind(turf/tile)
	if(!istype(tile, /turf/open/floor) && tile?.type != /turf/open/water/cleanshallow)
		return FALSE
	if(!in_arena(tile) || tile.density || tile.opacity || !tile.can_traverse_safely(boss))
		return FALSE
	var/kind = room_open_floor
	for(var/obj/obstacle in tile)
		if(istype(obstacle, /obj/structure/forcefield_weak))
			// 临时墙不抹去同格法印，管理员囚笼等特殊墙仍拦截。
			if(obstacle.type == /obj/structure/forcefield_weak || obstacle.type == /obj/structure/forcefield_weak/ice || obstacle.type == /obj/structure/forcefield_weak/shelter_wall)
				continue
			return FALSE
		if(istype(obstacle, /obj/effect))
			if(istype(obstacle, /obj/effect/forcefield) || istype(obstacle, /obj/effect/solid_invisible_barrier) || istype(obstacle, /obj/effect/oneway))
				return FALSE
			continue
		if((isstructure(obstacle) || istype(obstacle, /obj/machinery)) && (obstacle.density || obstacle.opacity || attack_surface(obstacle)))
			kind = room_building
	return kind

/datum/z121_lich_controller/proc/spatial_wall_between(turf/from, turf/destination)
	for(var/turf/tile as anything in get_line(from, destination))
		if(locate(/obj/effect/forcefield/z121_spatial_barrier) in tile)
			return TRUE
	return FALSE

/datum/z121_lich_cast/bones
	label = "万骨裂阵"
	warning = "万骨裂阵！骨矛即将刺出地面，快躲到裂隙间的空地上！"
	impact_sound = 'sound/combat/hits/hi_arrow2.ogg'
	room_spell = TRUE
	windup = 1.6 SECONDS
	cooldown = 12 SECONDS
	damage = 55

/datum/z121_lich_cast/bones/hit(mob/living/victim, factor)
	var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "piercing", armor_penetration = PEN_HEAVY, damage = damage, blade_dulling = BCLASS_PIERCE, intdamfactor = 1, no_debuff = TRUE)
	victim.apply_damage(damage, BRUTE, BODY_ZONE_CHEST, blocked, spread_damage = TRUE)

/datum/z121_lich_cast/bones/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/zizo_crack/z121_lich(tile))
	remember_effect(new /obj/effect/temp_visual/z121_lich_bone_spear(tile))

// 复用原生骨矛的斜向图标。矛尾固定在裂隙处，只有抽样播放动画的地格生成短效外观。
/obj/effect/temp_visual/z121_lich_bone_spear
	name = "骨矛"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "bonespear"
	pixel_x = -16
	pixel_y = -16
	randomdir = FALSE
	duration = 0.6 SECONDS

/obj/effect/temp_visual/z121_lich_bone_spear/Initialize(mapload)
	. = ..()
	transform = turn(matrix() * 0.1, -45)
	animate(src, transform = turn(matrix() * 0.7, -45), pixel_y = 0, time = 0.2 SECONDS, easing = QUAD_EASING | EASE_OUT)
	animate(alpha = 0, time = 0.4 SECONDS)

/datum/z121_lich_cast
	var/shift_x
	var/shift_y

// 分区内用四档优先级挑选安全通道。按累计面积向上取整，避免每个边角都额外多留一格。
// 火幕地格最后才可分配，其余分区尚有空地时优先把缺少的安全格补到空地。
/datum/z121_lich_cast/proc/draw_pattern()
	if(wave == 1)
		shift_x = rand(0, 11)
		shift_y = rand(0, 11)
	var/list/sectors = list()
	var/list/unsafe = list()
	var/list/floors = list()
	// 浅水也能站人，不能直接用只包含地板的军团召唤列表。
	for(var/turf/open/tile in controller.arena)
		var/kind = controller.room_floor_kind(tile)
		if(!kind)
			continue
		floors += tile
		// 雷柱、火柱的中心也要在建筑格上生成。建筑格必定危险，不占用空地的安全格配额。
		var/rank = safety_rank(tile, tile.x + shift_x, tile.y + shift_y)
		if(kind == controller.room_building)
			continue
		var/sector = "[round((tile.x - controller.throne.x) / 8)],[round((tile.y - controller.throne.y) / 8)]"
		var/list/bands = sectors[sector]
		if(!bands)
			bands = list(list(), list(), list(), list(), list())
			sectors[sector] = bands
		if((locate(/obj/effect/curtain_fire) in tile) || (locate(/obj/structure/forcefield_weak) in tile))
			bands[5] += tile
		else
			bands[rank + 1] += tile
	var/list/safe = list()
	var/list/spare = list()
	var/total = 0
	for(var/sector in sectors)
		var/list/bands = sectors[sector]
		for(var/list/band as anything in bands)
			total += length(band)
		var/quota = CEILING(total / 4, 1)
		for(var/i in 1 to 4)
			for(var/turf/tile as anything in bands[i])
				if(length(safe) < quota)
					safe += tile
				else
					spare += tile
		unsafe += bands[5]
	var/remaining = CEILING(total / 4, 1) - length(safe)
	if(remaining)
		spare += unsafe
		safe += spare.Copy(1, remaining + 1)
	tiles = floors - safe

// 0 最先作为安全格，3 最后。一个技能的连续波次共用图案偏移，各自固定本轮的预警。
/datum/z121_lich_cast/proc/safety_rank(turf/tile, column, row)
	return (column + row) % 4

/datum/z121_lich_cast/bones/safety_rank(turf/tile, column, row)
	return (column + (round(row / 4) % 2)) % 4

/datum/z121_lich_cast/lightning/safety_rank(turf/tile, column, row)
	if(column % 8 == 0 && row % 8 == 0)
		centers += tile
	return (column % 4 < 2 ? 1 : 0) + (row % 4 < 2 ? 2 : 0)

/datum/z121_lich_cast/mist/safety_rank(turf/tile, column, row)
	return (round(column / 2) + 2 * round(row / 2) + wave) % 4

/datum/z121_lich_cast/rain/safety_rank(turf/tile, column, row)
	if(column % 8 == 0 && row % 8 == 0)
		centers += tile
		return 3
	return (round(column / 2) + round(row / 2) + rand(0, 1)) % 4

/datum/z121_lich_cast/ring/safety_rank(turf/tile, column, row)
	var/radius = round(sqrt((tile.x - origin.x) ** 2 + (tile.y - origin.y) ** 2))
	return (radius + shift_x + 2 * (wave - 1)) % 4

/datum/z121_lich_cast/lightning/verdict/safety_rank(turf/tile, column, row)
	var/distance = max(abs(column % 7 - 3), abs(row % 7 - 3))
	if(!distance)
		centers += tile
	return 3 - distance

/datum/z121_lich_cast/judgment/safety_rank(turf/tile, column, row)
	switch(wave)
		if(1)
			return column % 4
		if(2)
			return row % 4
		if(3)
			return (column + row) % 4

// 原生爆发动画只按稀疏网格采样，雷暴与火柱的中心额外保留。每轮只有一次音效和一个计时器。
/datum/z121_lich_cast/proc/room_impact(turf/tile)
	return (tile.x * 3 + tile.y * 5 + shift_x + wave) % 23 == 0

/datum/z121_lich_cast/lightning/room_impact(turf/tile)
	return (tile in centers) || ..()

/datum/z121_lich_cast/rain/room_impact(turf/tile)
	return (tile in centers) || ..()
