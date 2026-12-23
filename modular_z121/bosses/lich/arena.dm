/datum/z121_lich_controller
	var/turf/throne
	var/area/arena
	var/list/room_tiles = list()
	var/mutable_appearance/ward
	var/empty_since
	var/all_down_since
	var/started = FALSE
	var/const/path_sight = 1
	var/const/path_bolt = 2
	var/const/path_occupy = 3
	var/const/path_ground = 4
	var/const/path_breach = 5
	var/obj/projectile/magic/arcane_barrage/z121_lich/bolt_probe

// 单向门外的走廊也被地图标为 bossroom，须同时过滤禁传送地毯和屏障。
/datum/z121_lich_controller/proc/in_arena(atom/place)
	var/turf/tile = get_turf(place)
	return tile && throne && tile.z == throne.z && get_area(tile) == arena && !tile.teleport_restricted && !(locate(/obj/effect/oneway/lich) in tile)

// 军团分区和召唤仍只使用同楼层地板，不扩大到法阵能覆盖的浅水。
/datum/z121_lich_controller/proc/collect_room_tiles()
	room_tiles.Cut()
	for(var/turf/open/floor/tile in arena)
		if(in_arena(tile))
			room_tiles += tile

// 复用一枚从不发射、不放入地图的火球查询原生 CanPass，避免逐个复制火盆、窗和铁栏的通行规则。
/datum/z121_lich_controller/proc/bolt_passes(atom/obstacle, turf/from, atom/firer)
	if(istype(obstacle, /obj/structure/chair))
		return TRUE
	// 箭矢结界按发射者所在的半平面判定。选位时发射点是假想的落脚格，不能取火球的上一格。
	if(istype(obstacle, /obj/structure/arrow_ward))
		var/obj/structure/arrow_ward/ward = obstacle
		return firer && (get_dir(ward, firer) & REVERSE_DIR(ward.shield_dir))
	// 固定路障会随机格挡远处的投射物。选位及预警时只接受确定能通过的角度。
	if(istype(obstacle, /obj/structure/barricade))
		var/obj/structure/barricade/barrier = obstacle
		return !barrier.anchored || (firer && barrier.Adjacent(firer))
	if(QDELETED(bolt_probe))
		bolt_probe = new(null)
		bolt_probe.firer = boss
	return obstacle.CanPass(bolt_probe, from)

// 家具上可以有站立或躺卧的角色。不能仅按密度判断，开柜和攀爬过程中密度也会变化。
/datum/z121_lich_controller/proc/attack_surface(obj/obstacle)
	if(obstacle.flags_1 & ON_BORDER_1)
		return FALSE
	if(istype(obstacle, /obj/machinery))
		var/obj/machinery/machine = obstacle
		return machine.climbable
	if(!isstructure(obstacle))
		return FALSE
	var/obj/structure/surface = obstacle
	if(istype(surface, /obj/structure/closet))
		return room_storage(surface)
	if(istype(surface, /obj/structure/rack))
		return surface.density || surface.climbable
	return surface.climbable || istype(surface, /obj/structure/table) || istype(surface, /obj/structure/bed) || istype(surface, /obj/structure/chair)

// 安全格寻路避开火焰与临时墙。强制位移另查落点和原生通行，此处只拦截换层及有方向的障碍。
/datum/z121_lich_controller/proc/transfer_edges(turf/tile, forced_exit = FALSE)
	var/edges = ALL_CARDINALS
	for(var/obj/obstacle in tile)
		if(istype(obstacle, /obj/structure/fluff/railing))
			// 普通斜角只封斜向，木栏转角还会挡住对应的两条正交边。
			if(!ISDIAGONALDIR(obstacle.dir) || obstacle.icon_state == "woodrailing")
				edges &= ~obstacle.dir
			continue
		if(!forced_exit && (obstacle.density || istype(obstacle, /obj/effect/curtain_fire) || istype(obstacle, /obj/effect/hotspot) || istype(obstacle, /obj/structure/forcefield_weak)))
			return 0
		if(!isstructure(obstacle) || ISDIAGONALDIR(obstacle.dir))
			continue
		if(istype(obstacle, /obj/structure/fluff/statue))
			edges &= ~obstacle.dir
		else if(istype(obstacle, /obj/structure/chair))
			// 从椅背穿行会掀翻木椅并打断这一步。王座没有可掀翻的椅子物品。
			var/obj/structure/chair/seat = obstacle
			if(istype(seat, /obj/structure/chair/bench) || (seat.item_chair && istype(seat, /obj/structure/chair/wood/rogue)))
				edges &= ~REVERSE_DIR(seat.dir)
		else if(istype(obstacle, /obj/structure/stairs))
			// 仅配对的楼梯会把行人带离本层。
			var/obj/structure/stairs/stairs = obstacle
			if(stairs.get_target_loc(stairs.dir))
				edges &= ~stairs.dir
			var/back = REVERSE_DIR(stairs.dir)
			if(stairs.get_target_loc(back))
				edges &= ~back
	return edges

// 闪现用默认通道。局部地面法术可越过透明召唤墙，崩解只能到达迎面第一段墙体。
/datum/z121_lich_controller/proc/open_tile(turf/tile, mode, turf/previous, atom/firer, obj/structure/forcefield_weak/breach_target, area_target = FALSE)
	if(!in_arena(tile) || tile.opacity)
		return FALSE
	if(mode != path_sight && (!isopenturf(tile) || tile.density))
		if(mode != path_bolt || !bolt_passes(tile, tile, firer))
			return FALSE
	// 王座厅雕像本身没有密度，但会从正面拦截进入和离开的投射物。
	if(mode == path_bolt)
		for(var/obj/structure/fluff/statue/statue in previous)
			if(get_dir(previous, tile) == statue.dir)
				return FALSE
	for(var/obj/obstacle in tile)
		if(mode == path_breach && obstacle == breach_target)
			continue
		if(area_target && attack_surface(obstacle))
			continue
		if(obstacle.opacity)
			return FALSE
		if(mode != path_sight && istype(obstacle, /obj/effect/forcefield/z121_spatial_barrier))
			return FALSE
		if(mode == path_bolt && istype(obstacle, /obj/structure/fluff/statue) && get_dir(tile, previous) == obstacle.dir)
			return FALSE
		if(istype(obstacle, /obj/machinery/light/rogue/firebowl))
			if(mode == path_occupy)
				return FALSE
			if(mode == path_ground || mode == path_breach)
				continue
		if(mode == path_bolt)
			// 箭矢结界没有密度，但仍会拦截正面飞来的投射物。
			if((obstacle.density || istype(obstacle, /obj/structure/arrow_ward)) && !bolt_passes(obstacle, previous, firer))
				return FALSE
			continue
		if(mode == path_sight || !obstacle.density)
			continue
		if(mode == path_ground && (obstacle.type == /obj/structure/forcefield_weak || obstacle.type == /obj/structure/forcefield_weak/ice))
			continue
		if(mode == path_occupy || (!istype(obstacle, /obj/structure/table) && !istype(obstacle, /obj/structure/chair)))
			return FALSE
	return TRUE

/datum/z121_lich_controller/proc/vacant(turf/tile)
	return open_tile(tile, path_occupy) && !(locate(/mob/living) in tile)

/datum/z121_lich_controller/proc/sight_clear(turf/start, turf/end)
	return clear_path(start, end, path_sight)

/datum/z121_lich_controller/proc/bolt_clear(turf/start, turf/end, atom/firer = src.boss)
	return clear_path(start, end, path_bolt, firer)

/datum/z121_lich_controller/proc/ground_clear(turf/start, turf/end)
	return clear_path(start, end, path_ground, area_attack = TRUE)

// 斩击、斥退和溅射仍受力墙阻挡。只放宽终点，路径和斜角两侧照常判定。
/datum/z121_lich_controller/proc/area_clear(turf/start, turf/end)
	return clear_path(start, end, area_attack = TRUE)

/datum/z121_lich_controller/proc/clear_path(turf/start, turf/end, mode, atom/firer, area_attack = FALSE)
	if(!in_arena(start) || !in_arena(end))
		return FALSE
	var/turf/previous = start
	for(var/turf/tile as anything in get_line(start, end))
		if(tile == start)
			continue
		if(!open_tile(tile, mode, previous, firer, area_target = area_attack && tile == end))
			return FALSE
		if(tile.x != previous.x && tile.y != previous.y)
			if(!open_tile(locate(previous.x, tile.y, tile.z), mode, previous, firer) && !open_tile(locate(tile.x, previous.y, tile.z), mode, previous, firer))
				return FALSE
		previous = tile
	return TRUE

/datum/z121_lich_controller/proc/announce(message)
	for(var/mob/living/listener in SSmobs.clients_by_zlevel[throne.z])
		if(get_area(listener) == arena)
			to_chat(listener, message)

/datum/z121_lich_controller/proc/set_ward(enabled)
	if(enabled)
		if(ward)
			return
		ward = z121_lich_overlay("ward", raging)
		boss.add_overlay(ward)
	else if(ward)
		boss.cut_overlay(ward)
		ward = null

/datum/z121_lich_controller/proc/return_home()
	walk(boss, 0)
	if(boss.loc == throne)
		return
	if(vacant(throne))
		boss.forceMove(throne)
		return
	for(var/turf/open/tile in range(3, throne))
		if(vacant(tile))
			boss.forceMove(tile)
			return

/datum/z121_lich_controller/proc/has_challenger()
	if(valid_player(focus))
		return TRUE
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(room_challenger(player))
			return TRUE
	return FALSE

// 全倒期限先于复苏、入场和同拍施法检查。仍有本场伤员时本体继续战斗，墙壁只影响目视锁敌。
/datum/z121_lich_controller/proc/continue_battle()
	// 先结清上一场的期限，避免登记新入场者后又在 engage 中清空参战记录。
	if(all_down_expired() || (!isnull(empty_since) && world.time >= empty_since + reset_delay))
		return FALSE
	if(refresh_participants())
		if(!isnull(all_down_since))
			next_evaluation = 0
			down_targets.Cut()
		all_down_since = null
		return TRUE
	if(!started || !isnull(empty_since) || !isturf(boss.loc) || !in_arena(boss))
		return FALSE
	if(isnull(all_down_since))
		all_down_since = world.time
		next_evaluation = 0
		pause_summons()
		pause_echoes()
		addtimer(CALLBACK(src, PROC_REF(check_all_down), all_down_since), reset_delay, TIMER_DELETE_ME)
	return length(participants) > 0

/datum/z121_lich_controller/proc/check_all_down(since)
	if(all_down_since == since && all_down_expired())
		process()

// 首击可以发生在下一次待机轮询之前。归属检查和轮询使用相同的开战条件。
/datum/z121_lich_controller/proc/engage(mob/living/opener)
	if(!ward && started && isnull(empty_since))
		return
	empty_since = null
	if(ward)
		lich_fx(get_turf(boss), "ward_open", 64, 4)
	set_ward(FALSE)
	refresh_contact()
	next_evaluation = 0
	awaiting_hit = TRUE
	if(started)
		announce(span_danger("王座的护盾消散了，大巫妖再次迎战！"))
		return
	// 首击有明确归属时优先采用。轮询同时发现多人时，登记顺序不能代表先手。
	if(!opener || !participants[opener])
		opener = length(participants) == 1 ? participants[1] : null
	hard_start = is_hard_challenger(opener)
	started = TRUE
	lich_fx(get_turf(boss), "awakening", 64, opening_delay)
	collect_room_tiles()
	opening_at = world.time + opening_delay
	recover_until = opening_at
	announce(span_boldwarning("大巫妖喝道：“谁敢惊扰我的王座？”"))

/datum/z121_lich_controller/proc/stand_down()
	if(!started)
		return
	if(isnull(empty_since))
		empty_since = isnull(all_down_since) ? world.time : all_down_since
		interrupt_combat()
		set_ward(TRUE)
		var/remaining = empty_since + reset_delay - world.time
		if(remaining > 0)
			lich_fx(get_turf(boss), "ward_close", 64, 4)
			announce(span_warning("王座护盾重新笼罩大巫妖。[DisplayTimeText(remaining, chinese = TRUE)]内无人应战，它便会恢复全部力量。"))
	if(world.time >= empty_since + reset_delay)
		reset_encounter()

/datum/z121_lich_controller/proc/reset_encounter()
	started = FALSE
	reset_enrage()
	if(ward)
		set_ward(FALSE)
		set_ward(TRUE)
	empty_since = null
	all_down_since = null
	reset_defenses()
	clear_echoes()
	reset_summons()
	reset_spells()
	reset_movement()
	reset_targets()
	phase = 1
	announced_phase = 1
	queued_phase = 0
	opening_at = 0
	room_tiles.Cut()
	recover_until = 0
	next_regeneration = 0
	next_melee = 0
	return_home()
	if(QDELETED(src) || QDELETED(boss))
		return
	boss.swinging = FALSE
	boss.fully_heal()
	for(var/datum/wound/wound as anything in boss.get_wounds())
		boss.simple_remove_wound(wound)
	remove_all_scorch_stacks(boss)
	for(var/datum/status_effect/debuff/debuff in boss.status_effects?.Copy())
		if(debuff.duration != -1)
			qdel(debuff)
	boss.adjustHealth(-boss.maxHealth, TRUE, TRUE)
	clear_challenge_supplies()
	announce(span_notice("大巫妖已在王座上恢复力量。"))
