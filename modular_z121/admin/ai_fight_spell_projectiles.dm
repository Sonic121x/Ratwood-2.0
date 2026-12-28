// 每颗飞弹只有一张回执。各观察者的视野、上一轮方向和是否受威胁相互独立。
/obj/projectile/var/tmp/datum/z121_fight_wave/spell_flight/z121_flight_wave

/datum/z121_fight_wave/spell_flight
	var/datum/weakref/impact_source
	var/datum/weakref/flight_ref

/datum/z121_flight_sighting
	var/turf/observer_tile
	var/heading
	var/threatened = FALSE

/datum/z121_ai_fight
	var/list/observed_spell_flights

/datum/z121_ai_fight/proc/clear_spell_projectiles()
	for(var/obj/projectile/bolt as anything in observed_spell_flights)
		UnregisterSignal(bolt, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	observed_spell_flights = null

/datum/z121_ai_fight/proc/spell_flight_moved(obj/projectile/bolt)
	SIGNAL_HANDLER
	// 只唤醒一次视野复检。移动信号可能在一轮像素步进中间发出，不能在这里采样轨迹。
	if(observed_spell_flights?[bolt] && !spell_scan_pending)
		queue_warning_scan()

/datum/z121_ai_fight/proc/spell_flight_ended(obj/projectile/bolt)
	SIGNAL_HANDLER
	if(!observed_spell_flights?[bolt])
		return
	observed_spell_flights -= bolt
	if(!spell_scan_pending)
		queue_warning_scan()

// 分类供可见起手后的发射回执和轨迹识别共用。瞬发仅供记账，不能加入预测路线。
/obj/projectile/proc/z121_ranged_kind()
	var/static/list/flight_types = typecacheof(list(
		/obj/projectile/magic/frostbolt, /obj/projectile/magic/frost_shard,
		/obj/projectile/magic/greater_arcyne_bolt, /obj/projectile/magic/arcyne_salvo,
		/obj/projectile/magic/arcyne_barrage_bolt, /obj/projectile/magic/arcane_barrage,
		/obj/projectile/magic/ice_lance, /obj/projectile/magic/arcyne_lance,
		/obj/projectile/magic/gravel_blast, /obj/projectile/magic/boulder,
		/obj/projectile/magic/spitfire, /obj/projectile/magic/aoe/fireball,
		/obj/projectile/magic/firebolt, /obj/projectile/magic/spellblade,
		/obj/projectile/magic/ice_burst, /obj/projectile/magic/seeker_orb,
		/obj/projectile/energy/stygian, /obj/projectile/magic/azurean_pilum,
		/obj/projectile/magic/skyrend_arrow, /obj/projectile/magic/leyline_arrow,
		/obj/projectile/magic/time_bolt, /obj/projectile/chrono_singularity,
		/obj/projectile/magic/z121_spatial_slash, /obj/projectile/magic/acidsplash,
		/obj/projectile/energy/mini_magic_missile, /obj/projectile/energy/pain_spell_bolt,
		/obj/projectile/energy/aphrodisiac_spell_bolt, /obj/projectile/magic/mockery_note,
		/obj/projectile/energy/divineblast, /obj/projectile/energy/unholyblast,
		/obj/projectile/magic/sickness, /obj/projectile/magic/seize, /obj/projectile/magic/rot_leech,
		/obj/projectile/magic/profane, /obj/projectile/magic/blowingdust, /obj/projectile/magic/zizo_orb,
		/obj/projectile/magic/lightning, /obj/projectile/magic/arc_bolt, /obj/projectile/magic/astratablast,
		/obj/projectile/magic/soulshot, /obj/projectile/magic/bloodlightning, /obj/projectile/magic/bloodsteal,
		/obj/projectile/magic/dream_beam, /obj/projectile/magic/lich/lightning,
		/obj/projectile/magic/baroness/lightning, /obj/projectile/magic/sissean_jailer_mage/lightning,
		/obj/projectile/energy/airblade, /obj/projectile/energy/waterbolt))
	if(is_type_in_typecache(src, flight_types))
		return hitscan ? "瞬发法术" : "法术"

/obj/projectile/z121_alpha/z121_ranged_kind()
	return "魔导枪"

/obj/projectile/paint_splat/z121_ranged_kind()
	return "泼洒墨汁"

/obj/projectile/bullet/z121_ranged_kind()
	// 只识别实际有害的类型，灭火箭、灭火弩矢和普通手抛物不触发规避。
	if(istype(src, /obj/projectile/bullet/z121_magic_arrow))
		return "嗜血魔弓"
	// 三种箭共用同一外观，不从填装、蓄势或伤害字段猜测隐蔽的附加效果。
	if(istype(src, /obj/projectile/bullet/reusable/arrow/iron/paint))
		return "绘梦箭"
	if(istype(src, /obj/projectile/bullet/reusable/arrow) || istype(src, /obj/projectile/bullet/arrow/pyro))
		return "弓箭"
	if(istype(src, /obj/projectile/bullet/reusable/bolt) || istype(src, /obj/projectile/bullet/bolt/pyro))
		return "弩矢"
	if(istype(src, /obj/projectile/bullet/reusable/heavy_bolt/lux))
		return "圣辉弩矢"
	if(istype(src, /obj/projectile/bullet/reusable/heavy_bolt))
		return "重弩矢"
	if(istype(src, /obj/projectile/bullet/sling_bullet) || istype(src, /obj/projectile/bullet/reusable/sling_bullet))
		return "投石索"

/obj/projectile/bullet/firearm/z121_ranged_kind()
	if(hitscan)
		return "瞬发火器"
	if(istype(src, /obj/projectile/bullet/firearm/grapeshot))
		return "散射"
	if(istype(src, /obj/projectile/bullet/firearm/lead/runelock))
		return "符文锁"
	// 直接伤害为零，命中、消失时仍会点燃地面。
	if(istype(src, /obj/projectile/bullet/firearm/timesoldier_fire))
		return "黑龙炮"
	return "原版火器"

/obj/projectile/proc/z121_known_spell_flight()
	return fired && alpha && !hitscan && !paused && speed > 0 && trajectory && (trajectory.mpx || trajectory.mpy) && (arcshot || range > 0) && z121_ranged_kind()

// 原生 fire() 已在当拍完成首步。只唤醒附近会话做视野复查，不发送目标、方向或落点。
/obj/projectile/proc/z121_wake_flight_observers()
	if(QDELETED(src) || !isturf(loc) || !z121_known_spell_flight())
		return
	var/chrono = istype(src, /obj/projectile/magic/time_bolt) || istype(src, /obj/projectile/chrono_singularity)
	for(var/mob/living/carbon/human/body in range(5, src))
		if(chrono && body.z121_combat_ai?.dummy_level)
			continue
		body.z121_combat_ai?.queue_warning_scan()

/obj/projectile/magic/fire(angle, atom/direct_target)
	. = ..()
	z121_wake_flight_observers()

/obj/projectile/chrono_singularity/fire(angle, atom/direct_target)
	. = ..()
	z121_wake_flight_observers()

/obj/projectile/energy/fire(angle, atom/direct_target)
	. = ..()
	z121_wake_flight_observers()

/obj/projectile/paint_splat/fire(angle, atom/direct_target)
	. = ..()
	z121_wake_flight_observers()

// 弹射可能原地转向，没有 MOVED 信号。仅在原生完成弹射后通知附近会话复查。
/obj/projectile/magic/on_ricochet(atom/obstacle)
	. = ..()
	z121_wake_flight_observers()

/obj/projectile/magic/reflect_back(mob/living/reflector)
	. = ..()
	if(.)
		z121_wake_flight_observers()

/obj/projectile/energy/reflect_back(mob/living/reflector)
	. = ..()
	if(.)
		z121_wake_flight_observers()

// 原生的神术和疫病魔箭不检查普通反魔法。只读本人的确定性免疫，不触发护盾或抗魔判定。
/datum/z121_ai_fight/proc/spell_flight_harmful(obj/projectile/bolt, antimagic)
	// 奇点箭本体是物理直击，抗魔仅抵抗定身与落地收缩。同调同时免除两段。
	if(istype(bolt, /obj/projectile/chrono_singularity))
		return !dummy_level && !chrono_attuned(bolt.firer, fighter)
	if(istype(bolt, /obj/projectile/magic/time_bolt))
		return !dummy_level && !antimagic && !chrono_attuned(bolt.firer, fighter)
	if(istype(bolt, /obj/projectile/bullet) || istype(bolt, /obj/projectile/z121_alpha) || istype(bolt, /obj/projectile/paint_splat))
		return TRUE
	if(istype(bolt, /obj/projectile/magic/zizo_orb))
		return !is_zizo(fighter)
	if(istype(bolt, /obj/projectile/magic/profane) || istype(bolt, /obj/projectile/magic/blowingdust))
		return TRUE
	if(istype(bolt, /obj/projectile/energy/divineblast))
		return !(fighter.job in list("Templar", "Acolyte", "Bishop", "Martyr"))
	if(istype(bolt, /obj/projectile/energy/unholyblast) || istype(bolt, /obj/projectile/magic/sickness))
		return TRUE
	if(istype(bolt, /obj/projectile/energy/waterbolt))
		return fighter.is_noble() && !fighter.on_fire && fighter.fire_stacks <= 0
	if(antimagic)
		return FALSE
	if(istype(bolt, /obj/projectile/magic/seize))
		return !fighter.anchored
	if(istype(bolt, /obj/projectile/magic/mockery_note))
		return !HAS_TRAIT(fighter, TRAIT_HOLY) && fighter.can_hear()
	if(istype(bolt, /obj/projectile/energy/pain_spell_bolt))
		return !HAS_TRAIT(fighter, TRAIT_NOPAIN)
	if(istype(bolt, /obj/projectile/magic/acidsplash) || istype(bolt, /obj/projectile/magic/z121_spatial_slash))
		return !(fighter.status_flags & GODMODE)
	var/obj/projectile/magic/arcane_barrage/z121_lich/lich_bolt = bolt
	return !istype(lich_bolt) || lich_bolt.z121_can_threaten(fighter)

/datum/z121_ai_fight/proc/observe_spell_projectiles(list/visible, list/projectiles)
	if(!length(projectiles) && !length(observed_spell_flights))
		return
	var/list/current
	var/antimagic = HAS_TRAIT(fighter, TRAIT_ANTIMAGIC)
	for(var/obj/projectile/bolt as anything in projectiles)
		if(!bolt.z121_known_spell_flight())
			continue
		if(!spell_visible(bolt, visible) || (bolt.firer == fighter && !bolt.ignore_source_check))
			continue
		if(!spell_flight_harmful(bolt, antimagic))
			continue
		var/datum/z121_flight_sighting/sighting = observed_spell_flights?[bolt]
		if(sighting)
			observed_spell_flights -= bolt
		else
			sighting = new
			RegisterSignal(bolt, COMSIG_MOVABLE_MOVED, PROC_REF(spell_flight_moved))
			RegisterSignal(bolt, COMSIG_QDELETING, PROC_REF(spell_flight_ended))
		if(!current)
			current = list()
		current[bolt] = sighting
		if(!bolt.z121_flight_wave)
			var/label = (istype(bolt, /obj/projectile/bullet) || istype(bolt, /obj/projectile/z121_alpha) || istype(bolt, /obj/projectile/paint_splat)) ? bolt.z121_ranged_kind() : initial(bolt.name)
			bolt.z121_flight_wave = new(label, null, world.time)
			bolt.z121_flight_wave.flight_ref = WEAKREF(bolt)
		forecast_spell_flight(bolt, visible)
		var/datum/z121_spell_sighting/event = spell_sightings[bolt.z121_flight_wave]
		if(event)
			event.z121_flight_from = bolt.loc
		var/threatened = event && !isnull(event.tiles[fighter.loc])
		if(event && !event.was_threat)
			// 当前弹体在别处的占格时间不是对本体的预计命中时间。
			event.first_impact = event.tiles[fighter.loc]
		observe_ranged_flight(bolt, event, threatened, visible)
		if(event && sighting.observer_tile == fighter.loc && sighting.heading != bolt.Angle && sighting.threatened != threatened)
			spell_obstacle_for(event, "轨迹变化")
		sighting.observer_tile = fighter.loc
		sighting.heading = bolt.Angle
		sighting.threatened = threatened
	// 遮挡、换层、暂停或离开视锥后立即解绑，下一次看见时再从当时的飞行方向预测。
	clear_spell_projectiles()
	observed_spell_flights = current

/obj/projectile/proc/z121_spell_splash()
	return 0

/obj/projectile/bullet/reusable/heavy_bolt/lux/z121_spell_splash()
	return 1

/obj/projectile/magic/zizo_orb/z121_spell_splash()
	return 2

/obj/projectile/magic/aoe/fireball/z121_spell_splash()
	return max(0, exp_light, exp_heavy, exp_fire)

/obj/projectile/magic/aoe/fireball/rogue/z121_spell_splash()
	return arcyne_aoe_radius

/obj/projectile/magic/ice_burst/z121_spell_splash()
	return aoe_radius

/obj/projectile/magic/acidsplash/z121_spell_splash()
	return 1

// 只有引弦在命中时另起一段光束。强化箭使用可见的紫色弹体，不读施法者的动量或法术实例。
/obj/projectile/magic/leyline_arrow/proc/z121_beam_length()
	var/datum/action/cooldown/spell/leyline_nock/template = /datum/action/cooldown/spell/leyline_nock
	return istext(color) && uppertext(color) == "#B48CFF" ? initial(template.empowered_pierce_length) : initial(template.pierce_length)

// 不调用可能掷骰、改变状态的 CanPass、prehit、Bump。只把确实可见、能挡住这种飞弹的障碍作为掩体。
/datum/z121_ai_fight/proc/spell_flight_barrier(obj/projectile/bolt, turf/from, turf/tile, list/visible)
	return ranged_barrier(bolt.pass_flags, from, tile, visible, bolt.firer, istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich))

// 提前走位只提供可见提示对应的通行标志，不生成模拟弹体，也不访问发射者未公开的配置。
/datum/z121_ai_fight/proc/ranged_barrier(projectile_flags, turf/from, turf/tile, list/visible, atom/observed_firer, lich_bolt = FALSE)
	var/static/list/directional = typecacheof(list(/obj/structure/fluff/statue, /obj/structure/fluff/clock, /obj/structure/fluff/psycross))
	var/static/list/windows = typecacheof(list(/turf/closed/wall/mineral/rogue/stone/window, /turf/closed/wall/mineral/rogue/wood/window, /turf/closed/wall/mineral/rogue/wooddark/window))
	// 方向性建筑还会从出发格拦截，溅射以障碍物所在格为中心。
	for(var/obj/structure/fluff/barrier in from)
		if(is_type_in_typecache(barrier, directional) && barrier.dir == get_dir(from, tile) && spell_visible(barrier, visible))
			return from
	// 原生窗洞在 CanPass 中单独放行，不能仅靠密度或 pass_flags_self 判断。窗洞内仍可能装有实体窗扇。
	if(tile.density && !(isclosedturf(tile) && (projectile_flags & PASSCLOSEDTURF)))
		if(!(projectile_flags & (PASSTABLE | PASSGRILLE)) || !is_type_in_typecache(tile, windows))
			return tile
	for(var/obj/obstacle in tile)
		if(!obstacle.density && !istype(obstacle, /obj/structure/chair/bench) && !is_type_in_typecache(obstacle, directional) && !istype(obstacle, /obj/structure/arrow_ward))
			continue
		if(!spell_visible(obstacle, visible))
			continue
		if(lich_bolt && (istype(obstacle, /obj/structure/forcefield_weak) || istype(obstacle, /obj/effect/forcefield/z121_spatial_barrier)))
			return tile
		if(is_type_in_typecache(obstacle, directional))
			if(get_dir(tile, from) == obstacle.dir || (obstacle.density && !istype(obstacle, /obj/structure/fluff/clock)))
				return tile
			continue
		if(istype(obstacle, /obj/structure/arrow_ward))
			// 结界以发射者所在半平面决定是否放行。看不到发射者时不视为可靠掩体。
			var/obj/structure/arrow_ward/ward = obstacle
			if(observed_firer && (observed_firer in visible) && spell_visible(observed_firer, visible) && !(get_dir(ward, observed_firer) & REVERSE_DIR(ward.shield_dir)))
				return tile
			continue
		if(lich_bolt && !obstacle.opacity && istype(obstacle, /obj/structure/chair))
			continue
		if(istype(obstacle, /obj/structure/chair/bench))
			if(obstacle.density || get_dir(from, tile) == obstacle.dir)
				return tile
			continue
		if(istype(obstacle, /obj/structure/closet))
			var/obj/structure/closet/locker = obstacle
			if(istype(locker, /obj/structure/closet/crate))
				var/obj/structure/closet/crate/prior = locate() in from
				if(prior && !prior.opened && spell_visible(prior, visible))
					continue
			if(!locker.wall_mounted)
				return tile
			continue
		if(istype(obstacle, /obj/structure/bars/nopassthrow))
			return tile
		if(obstacle.pass_flags_self & projectile_flags)
			continue
		if(istype(obstacle, /obj/structure/rack))
			if(!(projectile_flags & PASSTABLE))
				return tile
			continue
		if(istype(obstacle, /obj/structure/table) || istype(obstacle, /obj/machinery/light/rogue/firebowl))
			if(!(projectile_flags & PASSTABLE) && !spell_visible(get_table_surface(from), visible))
				return tile
			continue
		if(istype(obstacle, /obj/structure/roguewindow))
			var/obj/structure/roguewindow/window = obstacle
			if(window.climbable && (projectile_flags & PASSTABLE))
				continue
			return tile
		if(istype(obstacle, /obj/structure/bars) || istype(obstacle, /obj/gblock))
			if(!(projectile_flags & PASSGRILLE))
				return tile
			continue
		// 原生路障会随机放行投射物，不能预判本次是否会挡下。
		if(istype(obstacle, /obj/structure/barricade) || istype(obstacle, /obj/structure/fluff/railing))
			continue
		if(istype(obstacle, /obj/structure/mineral_door) || obstacle.opacity)
			return tile
	return null

/datum/z121_ai_fight/proc/spell_flight_body(obj/projectile/bolt, turf/tile, list/visible, possible_splinter = FALSE)
	// 时空弹体可以穿过同调者。不能查询旁人的同调关系，也不能把他们当成可靠掩体。
	if(istype(bolt, /obj/projectile/magic/time_bolt) || istype(bolt, /obj/projectile/chrono_singularity))
		return null
	// 弧射及追踪弹不能把中间角色当成掩体，弹射后原发射者也可能被命中。
	if((bolt.arcshot && !possible_splinter) || bolt.homing || (bolt.pass_flags & PASSMOB) || istype(bolt, /obj/projectile/magic/seeker_orb))
		return null
	var/obj/projectile/magic/arcane_barrage/z121_lich/fireball = bolt
	for(var/mob/living/body in tile)
		if(body == fighter || !body.density || !spell_visible(body, visible))
			continue
		// 巫妖火球穿过仆从。只以当前可见、可被直击的挑战者推算爆炸中心。
		if(istype(fireball) && !fireball.controller?.can_hit(body))
			continue
		// 只看眼前角色，不查询原锁定目标或飞弹在视野外命中过谁。
		if(!bolt.ignore_source_check && bolt.firer && (body == bolt.firer || body.buckled == bolt.firer || (bolt.firer in body.buckled_mobs)))
			continue
		return body
	return null

// 只按招式本身的上限和眼前可见的拦截者计数，不查询弹体在视野外命中过谁。
/obj/projectile/proc/z121_flight_hit_limit()
	return 1

/obj/projectile/bullet/z121_magic_arrow/z121_flight_hit_limit()
	// 穿魂没有独立可见标记，按可能穿过首个目标估计，不读取猎物特性。
	return 2

/obj/projectile/magic/arcyne_barrage_bolt/z121_flight_hit_limit()
	return max_hits

/obj/projectile/magic/ice_lance/z121_flight_hit_limit()
	return max_hits

/obj/projectile/magic/arcyne_lance/z121_flight_hit_limit()
	return max_hits

// 只给已观察到且足以挡住本次来弹的掩体加分。预判线路仍按弹体当前方向，绝不将候选格当作锁定点。
/datum/z121_ai_fight/proc/spell_flight_cover(datum/z121_fight_wave/spell_flight/wave, turf/landing, list/visible)
	var/obj/projectile/bolt = wave.flight_ref?.resolve()
	var/datum/z121_spell_sighting/event = spell_sightings[wave]
	var/turf/from = event?.z121_flight_from
	if(!landing || !from || !bolt || !event || !isnull(event.tiles[landing]) || !observed_spell_flights?[bolt] || bolt.loc != from || landing.z != from.z || get_dist(from, landing) < 2)
		return FALSE
	if(!spell_visible(bolt, visible))
		return FALSE
	var/turf/previous = from
	var/remaining = bolt.z121_flight_hit_limit()
	for(var/turf/tile in get_line(from, landing))
		if(tile == from)
			continue
		if(tile == landing || !spell_tile_visible(tile, visible))
			return FALSE
		var/turf/impact = spell_flight_barrier(bolt, previous, tile, visible)
		if(impact)
			if(istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich))
				return TRUE
			return get_dist(impact, landing) > bolt.z121_spell_splash()
		if(!istype(bolt, /obj/projectile/bullet/z121_magic_arrow) && spell_flight_body(bolt, tile, visible))
			if(istype(bolt, /obj/projectile/magic/leyline_arrow))
				return FALSE
			remaining--
			if(remaining <= 0)
				return get_dist(tile, landing) > bolt.z121_spell_splash()
		previous = tile
	return FALSE

// 首个可见活物触发光束后，穿透段在同一拍结算。按原生 arcyne_can_leap_into 的条件只看已见建筑。
/datum/z121_ai_fight/proc/forecast_leyline_beam(obj/projectile/magic/leyline_arrow/arrow, turf/impact, deadline, list/visible)
	var/datum/z121_fight_wave/spell_flight/wave = arrow.z121_flight_wave
	var/remaining = arrow.z121_beam_length()
	var/turf/start = arrow.loc
	var/turf/far_end = get_ranged_target_turf_direct(start, impact, (get_dist(start, impact) + remaining) * 2)
	for(var/turf/tile in get_line(impact, far_end))
		if(tile == impact)
			continue
		if(!remaining || !spell_tile_visible(tile, visible) || tile.density)
			break
		for(var/obj/structure/barrier in tile)
			if(barrier.density && !barrier.climbable && spell_visible(barrier, visible))
				return
		remaining--
		note_spell_hazard(wave, tile, deadline, "飞行")
		if(tile == fighter.loc)
			var/datum/z121_spell_sighting/event = spell_sightings[wave]
			if(event)
				event.pierce_threat = TRUE

// 骨片与本箭同拍结算，按可见来向只补一格。弧射即使飞越中间人也不能推测实际落点。
/datum/z121_ai_fight/proc/forecast_magic_splinter(obj/projectile/bolt, turf/impact, deadline, list/visible)
	var/turf/behind = get_step(impact, angle2dir(bolt.Angle))
	if(!behind || !spell_tile_visible(behind, visible) || behind.density || spell_flight_barrier(bolt, impact, behind, visible))
		return
	if(diagonally_blocked(impact, behind))
		return
	note_spell_hazard(bolt.z121_flight_wave, behind, deadline, "飞行")
	if(behind == fighter.loc)
		var/datum/z121_spell_sighting/event = spell_sightings[bolt.z121_flight_wave]
		if(event)
			event.splash_threat = TRUE

/datum/z121_ai_fight/proc/forecast_spell_flight(obj/projectile/bolt, list/visible)
	var/datum/z121_fight_wave/spell_flight/wave = bolt.z121_flight_wave
	var/turf/previous = bolt.loc
	// 原生 Crossed 也会结算走进弹体所在格的角色。已经同格的飞弹不倒推一次受击。
	if(previous != fighter.loc && !(bolt.pass_flags & PASSMOB))
		note_spell_hazard(wave, previous, world.time, "飞行")
	var/splash = bolt.z121_spell_splash()
	var/pierced = FALSE
	var/remaining = bolt.z121_flight_hit_limit()
	var/tracking = bolt.homing || istype(bolt, /obj/projectile/magic/seeker_orb)
	var/magic_arrow = istype(bolt, /obj/projectile/bullet/z121_magic_arrow)
	// 弧射的 range 由鼠标落点计算，不能用于预判其终点。
	var/steps = tracking ? 2 : 4
	if(!bolt.arcshot)
		steps = min(bolt.range, steps)
	// 正交且每步不超过一格时只需原生终点。斜线可能擦过两个中间格，按相同向量逐像素检查。
	var/axial = (!bolt.trajectory.mpx || !bolt.trajectory.mpy) && max(abs(bolt.trajectory.mpx), abs(bolt.trajectory.mpy)) * SSprojectiles.global_iterations_per_move <= world.icon_size
	var/iterations = axial ? 1 : SSprojectiles.global_iterations_per_move
	var/datum/point/vector/projection = axial ? null : bolt.trajectory.copy_to()
	// 原生 process() 在未走满一步的拍次也会累积 time_offset，不能简单按格数乘 speed。
	var/interval = max(1, SSprojectiles.wait) * world.tick_lag
	var/deadline = max(SSprojectiles.next_fire, world.time, bolt.last_process + interval) - interval
	var/last_move = bolt.last_projectile_move
	var/carry = bolt.time_offset
	var/due_steps = 0
	for(var/step_index in 1 to steps)
		while(!due_steps)
			deadline += interval
			if(deadline > world.time + 0.8 SECONDS)
				return
			var/elapsed = deadline - last_move + carry
			due_steps = min(SSprojectiles.global_max_tick_moves, FLOOR(elapsed / bolt.speed, 1))
			carry = elapsed - due_steps * bolt.speed
			if(due_steps)
				last_move = deadline
		due_steps--
		for(var/substep in 1 to iterations)
			var/turf/tile
			if(axial)
				tile = bolt.return_predicted_turf_after_moves(step_index)
			else
				projection.increment()
				tile = projection.return_turf()
			if(tile == previous)
				continue
			if(!tile || tile.z != fighter.z || !spell_tile_visible(tile, visible))
				return
			var/turf/impact = spell_flight_barrier(bolt, previous, tile, visible)
			if(impact && istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich))
				return
			var/mob/living/interceptor = impact ? null : spell_flight_body(bolt, tile, visible, magic_arrow)
			if(magic_arrow && interceptor && interceptor.stat != DEAD)
				forecast_magic_splinter(bolt, tile, deadline, visible)
			if(bolt.arcshot)
				interceptor = null
			if(interceptor)
				remaining--
			if(remaining <= 0)
				impact = tile
				if(interceptor.stat != DEAD && istype(bolt, /obj/projectile/magic/leyline_arrow))
					forecast_leyline_beam(bolt, tile, deadline, visible)
			if(!impact)
				note_spell_hazard(wave, tile, deadline, "飞行")
				if(pierced && tile == fighter.loc)
					var/datum/z121_spell_sighting/event = spell_sightings[wave]
					if(event)
						event.pierce_threat = TRUE
				if(interceptor)
					pierced = TRUE
			// 只在预期碰撞处加溅射。横移可使直射弹继续飞行，不能把整条弹道都当成爆炸区。
			if(splash && (impact || (tile == fighter.loc && bolt.arcshot)))
				for(var/turf/nearby in range(splash, impact || tile))
					if(nearby == tile && !impact)
						continue
					note_spell_hazard(wave, nearby, deadline, "飞行")
					if(nearby == fighter.loc && impact)
						var/datum/z121_spell_sighting/event = spell_sightings[wave]
						if(event)
							event.splash_threat = TRUE
			if(impact)
				return
			previous = tile

// COMSIG_PROJECTILE_PREHIT 在格挡前发送。直击只采信这次同步结算实际进入了本体伤害流程，
// 溅射则在同一次调用中核对 arcyne_strike 通过盾护和抗魔后发出的回执。两者都不推定实伤。
/obj/projectile/proc/z121_spell_effect_applied(mob/living/victim)
	if(z121_flight_wave && victim.z121_combat_ai?.observed_spell_flights?[src])
		victim.z121_combat_ai.confirmed_spell_contact(z121_flight_wave)

/datum/z121_fight_wave/spell_flight/proc/splash_contact(mob/living/victim, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker && attacker == impact_source?.resolve())
		victim.z121_combat_ai?.confirmed_spell_contact(src)

/obj/projectile/magic/resolve_impact(atom/target, pointblank = FALSE)
	var/datum/z121_fight_wave/spell_flight/wave = z121_flight_wave
	if(!wave)
		return ..()
	var/list/watched
	// 引弦在 on_hit 内触发 do_bolt，首个受击者和穿透段分别结算。酸泡由状态生效处确认。
	var/obj/projectile/magic/leyline_arrow/arrow = src
	var/beam = istype(arrow) && isliving(target)
	var/radius = beam ? arrow.z121_beam_length() : z121_spell_splash()
	if(radius && isliving(firer) && !istype(src, /obj/projectile/magic/acidsplash))
		wave.impact_source = WEAKREF(firer)
		for(var/mob/living/carbon/human/body in range(radius, target))
			if((body == target && !beam) || !body.z121_combat_ai?.observed_spell_flights?[src])
				continue
			LAZYADD(watched, body)
			wave.RegisterSignal(body, COMSIG_ATOM_WAS_ATTACKED, TYPE_PROC_REF(/datum/z121_fight_wave/spell_flight, splash_contact))
	var/mob/living/carbon/human/victim = ishuman(target) ? target : null
	var/datum/z121_ai_fight/session = victim?.z121_combat_ai
	var/generation = session?.observed_spell_flights?[src] ? victim.z121_damage_generation : null
	var/datum/status_effect/debuff/mockery_stack/insult
	var/old_stacks
	var/old_expiry
	var/old_toxin
	if(!isnull(generation))
		if(istype(src, /obj/projectile/magic/mockery_note))
			insult = victim.has_status_effect(/datum/status_effect/debuff/mockery_stack)
			old_stacks = insult?.stacks
			old_expiry = insult?.duration
		else if(istype(src, /obj/projectile/magic/sickness))
			old_toxin = victim.reagents?.get_reagent_amount(/datum/reagent/toxin)
	. = ..()
	for(var/mob/living/carbon/human/body as anything in watched)
		wave.UnregisterSignal(body, COMSIG_ATOM_WAS_ATTACKED)
	wave.impact_source = null
	if(isnull(generation) || QDELETED(victim) || victim.z121_combat_ai != session)
		return
	if(istype(src, /obj/projectile/magic/mockery_note))
		insult = victim.has_status_effect(/datum/status_effect/debuff/mockery_stack)
		if(insult && (insult.stacks > old_stacks || insult.duration > old_expiry))
			session.confirmed_spell_contact(wave)
	else if(istype(src, /obj/projectile/magic/sickness))
		if(victim.reagents?.get_reagent_amount(/datum/reagent/toxin) > old_toxin)
			session.confirmed_spell_contact(wave)
	else if(victim.z121_damage_generation == generation + 1)
		session.confirmed_spell_contact(wave)

/obj/projectile/energy/resolve_impact(atom/target, pointblank = FALSE)
	var/datum/z121_fight_wave/spell_flight/wave = z121_flight_wave
	if(!wave || !ishuman(target))
		return ..()
	var/mob/living/carbon/human/victim = target
	var/datum/z121_ai_fight/session = victim.z121_combat_ai
	if(!session?.observed_spell_flights?[src])
		return ..()
	var/generation = victim.z121_damage_generation
	var/water = istype(src, /obj/projectile/energy/waterbolt)
	var/datum/stressevent/stress = water ? victim.get_stress_event(/datum/stressevent/water_splashed_noble) : null
	var/previous = stress?.time_added
	. = ..()
	if(QDELETED(victim) || victim.z121_combat_ai != session)
		return
	if(water)
		stress = victim.get_stress_event(/datum/stressevent/water_splashed_noble)
		if(stress && stress.time_added != previous)
			session.confirmed_spell_contact(wave)
	else if(!nodamage && victim.z121_damage_generation == generation + 1)
		session.confirmed_spell_contact(wave)

// 泼洒的直接碰撞沿用原生飞弹回执，落地生成或刷新墨迹并不对范围内的人立即结算。
/obj/projectile/paint_splat/resolve_impact(atom/target, pointblank = FALSE)
	var/datum/z121_fight_wave/spell_flight/wave = z121_flight_wave
	var/mob/living/carbon/human/victim = ishuman(target) ? target : null
	var/datum/z121_ai_fight/session = victim?.z121_combat_ai
	if(!wave || !session?.observed_spell_flights?[src])
		return ..()
	var/generation = victim.z121_damage_generation
	. = ..()
	if(!QDELETED(session) && !QDELETED(victim) && victim.z121_combat_ai == session && !z121_shield_stopped && . == BULLET_ACT_HIT && victim.z121_damage_generation == generation + 1)
		session.confirmed_spell_contact(wave)

// 只在效果真实落到本人后记录。原生 on_hit 中的护盾和拖拽不一定进入伤害流程。
/obj/projectile/bullet/reusable/arrow/iron/paint/resolve_impact(atom/target, pointblank = FALSE)
	if(!ishuman(target))
		return ..()
	var/mob/living/carbon/human/victim = target
	var/datum/z121_ai_fight/session = victim.z121_combat_ai
	if(!session)
		return ..()
	var/atom/previous = victim.loc
	var/old_ward = victim.skin_armor
	var/datum/status_effect/leak = victim.has_status_effect(/datum/status_effect/debuff/ink_leak)
	var/old_end = leak?.duration
	. = ..()
	if(QDELETED(session) || QDELETED(victim) || victim.z121_combat_ai != session)
		return
	var/datum/status_effect/remaining = victim.has_status_effect(/datum/status_effect/debuff/ink_leak)
	if(remaining && (remaining != leak || remaining.duration > old_end))
		session.ranged_impact(src, "附加·墨汁渗漏")
	if(!old_ward && istype(victim.skin_armor, /obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/bestowed/paint))
		session.spell_event("绘梦箭", "获得彩绘护盾", "实际生效")
	if(victim.loc != previous && istype(src, /obj/projectile/bullet/reusable/arrow/iron/paint/grasp) && HAS_TRAIT(victim, TRAIT_INK_AFFINITY))
		session.ranged_impact(src, "附加·触须位移")
		session.queue_warning_scan()
