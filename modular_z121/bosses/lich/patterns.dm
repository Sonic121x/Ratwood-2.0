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
	var/list/pattern_names
	var/pattern_index
	var/continuous_pattern = FALSE
	var/shift_x
	var/shift_y
	var/list/previous_safe

// 按本场的确切法术类型去重，雷阵和裁决各自独立。寒雾与震环整次施法只抽一次。
/datum/z121_lich_cast/proc/choose_pattern()
	var/list/choices = list()
	for(var/index in 1 to length(pattern_names))
		choices += index
	var/list/recent = controller.pattern_history[type]
	if(length(recent))
		choices -= recent
	pattern_index = pick(choices)
	shift_x = rand(0, 23)
	shift_y = rand(0, 23)

// 预警已经显示才记入历史。打断、升阶和短暂离场不会撤销玩家已经见过的图案。
/datum/z121_lich_cast/proc/record_pattern()
	var/list/recent = controller.pattern_history[type]
	if(!recent)
		recent = list()
		controller.pattern_history[type] = recent
	if(length(recent) >= 2)
		recent.Cut(1, 2)
	recent += pattern_index

// 先整厅向上取整，再按各区面积分配整数份额，剩余名额按最大余数分配。
/datum/z121_lich_cast/proc/sector_budgets(list/sizes, percent, quota)
	var/list/budgets = list()
	var/list/remainders = list()
	for(var/sector in sizes)
		var/scaled = sizes[sector] * percent
		budgets[sector] = round(scaled / 100)
		quota -= budgets[sector]
		remainders[sector] = scaled % 100
	if(quota)
		shuffle_inplace(remainders)
		sortTim(remainders, /proc/cmp_numeric_dsc, associative = TRUE)
		for(var/i in 1 to quota)
			budgets[remainders[i]]++
	return budgets

// 从一个旧安全格出发做有限的四向搜索。已有落脚点能覆盖这里时，把名额留给别处。
// 每轮缓存通行方向，只看地形，既不试走，也不读取任何玩家的位置。
/datum/z121_lich_cast/proc/transfer_from(turf/start, steps, list/edges, list/safe, list/ranks, list/sectors, list/budgets)
	if(!edges[start])
		return
	var/list/queue = list()
	queue[start] = 0
	// 推荐距离内无路时，再逐层多找两步。找到首层候选就停，仍无解才交给跨区补位。
	var/search_limit = steps + 2
	var/best_rank = 16
	var/list/best = list()
	for(var/i = 1, i <= length(queue), i++)
		var/turf/current = queue[i]
		var/distance = queue[current] + 1
		if(distance > search_limit)
			break
		for(var/direction in GLOB.cardinals)
			if(!(edges[current] & direction))
				continue
			var/turf/next = get_step(current, direction)
			if(!next || (next in queue) || !(edges[next] & REVERSE_DIR(direction)))
				continue
			if(next in safe)
				return
			queue[next] = distance
			var/rank = ranks[next]
			if(isnull(rank) || rank > best_rank || budgets[sectors[next]] <= 0)
				continue
			search_limit = max(steps, distance)
			if(rank < best_rank)
				best.Cut()
				best_rank = rank
			best += next
	if(length(best))
		return pick(best)

/datum/z121_lich_cast/proc/draw_pattern()
	var/static/list/percent_by_phase = list(25, 18, 12, 6)
	var/percent = controller.raging ? 1 : percent_by_phase[controller.phase]
	var/list/floors = list()
	var/list/sizes = list()
	var/list/sectors = list()
	var/list/edges = list()
	var/list/ranks = list()
	var/list/bands = new /list(16)
	var/list/hazards = list()
	var/total = 0
	// 浅水也能站人，不能直接用只包含地板的军团召唤列表。
	for(var/turf/open/tile in controller.arena)
		var/kind = controller.room_floor_kind(tile)
		if(!kind)
			continue
		floors += tile
		if(length(previous_safe))
			edges[tile] = controller.transfer_edges(tile)
		// 建筑格始终危险。旧安全格仍计入面积，但绝不进入任何一档候选或补位列表。
		if(kind == controller.room_building)
			continue
		total++
		var/sector = "[round((tile.x - controller.throne.x) / 8)],[round((tile.y - controller.throne.y) / 8)]"
		sizes[sector]++
		if(tile in previous_safe)
			continue
		if((locate(/obj/effect/curtain_fire) in tile) || (locate(/obj/effect/hotspot) in tile) || (locate(/obj/structure/forcefield_weak) in tile))
			hazards += tile
			continue
		sectors[tile] = sector
		var/rank = safety_rank(tile, tile.x + shift_x, tile.y + shift_y)
		ranks[tile] = rank
		var/list/band = bands[rank + 1]
		if(!band)
			band = list()
			bands[rank + 1] = band
		band += tile

	var/quota = CEILING(total * percent / 100, 1)
	var/list/budgets = sector_budgets(sizes, percent, quota)
	var/list/safe = list()
	if(length(previous_safe))
		// 寒雾、震环和其余多轮法阵分别优先两步、三步和四步内的落脚点。
		var/steps = round(interval / (0.5 SECONDS))
		for(var/turf/start as anything in shuffle(previous_safe))
			if(length(safe) >= quota)
				break
			var/turf/landing = transfer_from(start, steps, edges, safe, ranks, sectors, budgets)
			if(landing)
				safe += landing
				budgets[sectors[landing]]--

	// 分区名额用不完时，按图案顺序跨区补足。火幕和临时墙仅作最后候选。
	var/list/spare = list()
	for(var/list/band in bands)
		shuffle_inplace(band)
		for(var/turf/candidate as anything in band)
			if(candidate in safe)
				continue
			var/sector = sectors[candidate]
			if(budgets[sector] > 0)
				safe += candidate
				budgets[sector]--
			else
				spare += candidate
	if(length(safe) < quota)
		shuffle_inplace(hazards)
		spare += hazards
		var/count = min(length(spare), quota - length(safe))
		safe += spare.Copy(1, count + 1)
	tiles = floors - safe
	previous_safe = wave < waves ? safe : null
	finalize_pattern()

// 0 最优先，15 最后。同档随机打散，主带决定形状，沿带次序控制后期稀疏落点。
/datum/z121_lich_cast/proc/band_rank(position, along)
	return MODULUS(position, 4) * 4 + MODULUS(along, 4)

/datum/z121_lich_cast/proc/safety_rank(turf/tile, column, row)
	return band_rank(column, row)

// 仅对最终危险格安排雷柱、火柱等效果和伤害核心。
/datum/z121_lich_cast/proc/finalize_pattern()
	return

// 原生爆发动画只按稀疏网格采样，雷暴与火柱的中心额外保留。每轮只有一次音效和一个计时器。
/datum/z121_lich_cast/proc/room_impact(turf/tile)
	return (tile.x * 3 + tile.y * 5 + shift_x + wave) % 23 == 0

/datum/z121_lich_cast/lightning/room_impact(turf/tile)
	return (tile in centers) || ..()

/datum/z121_lich_cast/rain/room_impact(turf/tile)
	return (tile in centers) || ..()
