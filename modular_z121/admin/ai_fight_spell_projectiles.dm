// 每颗飞弹只有一张回执。各观察者的视野、上一轮方向和是否受威胁相互独立。
/obj/projectile/var/tmp/datum/z121_fight_wave/spell_flight/z121_flight_wave

/datum/z121_fight_wave/spell_flight
	var/datum/weakref/impact_source
	var/datum/weakref/flight_ref
	/// 最近一次实际看见的弹体所在格，不使用发射点或瞄点。
	var/turf/z121_flight_from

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

/obj/projectile/proc/z121_known_spell_flight()
	var/static/list/flight_types = typecacheof(list(
		/obj/projectile/magic/frostbolt, /obj/projectile/magic/frost_shard,
		/obj/projectile/magic/greater_arcyne_bolt, /obj/projectile/magic/arcyne_salvo,
		/obj/projectile/magic/arcyne_barrage_bolt, /obj/projectile/magic/arcane_barrage/z121_lich,
		/obj/projectile/magic/ice_lance, /obj/projectile/magic/arcyne_lance,
		/obj/projectile/magic/gravel_blast, /obj/projectile/magic/boulder,
		/obj/projectile/magic/spitfire, /obj/projectile/magic/aoe/fireball/rogue,
		/obj/projectile/magic/ice_burst, /obj/projectile/magic/seeker_orb,
		/obj/projectile/energy/stygian, /obj/projectile/magic/azurean_pilum,
		/obj/projectile/magic/skyrend_arrow, /obj/projectile/magic/leyline_arrow,
		/obj/projectile/magic/z121_spatial_slash, /obj/projectile/magic/acidsplash,
		/obj/projectile/energy/mini_magic_missile, /obj/projectile/energy/pain_spell_bolt,
		/obj/projectile/energy/aphrodisiac_spell_bolt, /obj/projectile/magic/mockery_note,
		/obj/projectile/energy/divineblast, /obj/projectile/energy/unholyblast,
		/obj/projectile/magic/sickness,
		/obj/projectile/energy/airblade, /obj/projectile/energy/waterbolt))
	return fired && alpha && !hitscan && !paused && speed > 0 && trajectory && (trajectory.mpx || trajectory.mpy) && range > 0 && is_type_in_typecache(src, flight_types)

// 原生 fire() 已在当拍完成首步。只唤醒附近会话做视野复查，不发送目标、方向或落点。
/obj/projectile/proc/z121_wake_flight_observers()
	if(QDELETED(src) || !isturf(loc) || !z121_known_spell_flight())
		return
	for(var/mob/living/carbon/human/body in range(5, src))
		body.z121_combat_ai?.queue_warning_scan()

/obj/projectile/magic/fire(angle, atom/direct_target)
	. = ..()
	z121_wake_flight_observers()

/obj/projectile/energy/fire(angle, atom/direct_target)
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
	if(istype(bolt, /obj/projectile/energy/divineblast))
		return !(fighter.job in list("Templar", "Acolyte", "Bishop", "Martyr"))
	if(istype(bolt, /obj/projectile/energy/unholyblast) || istype(bolt, /obj/projectile/magic/sickness))
		return TRUE
	if(istype(bolt, /obj/projectile/energy/waterbolt))
		return fighter.is_noble() && !fighter.on_fire && fighter.fire_stacks <= 0
	if(antimagic)
		return FALSE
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
			bolt.z121_flight_wave = new(initial(bolt.name), null, world.time)
			bolt.z121_flight_wave.flight_ref = WEAKREF(bolt)
		bolt.z121_flight_wave.z121_flight_from = bolt.loc
		forecast_spell_flight(bolt, visible)
		var/datum/z121_spell_sighting/event = spell_sightings[bolt.z121_flight_wave]
		var/threatened = event && !isnull(event.tiles[fighter.loc])
		if(event && !event.was_threat)
			// 当前弹体在别处的占格时间不是对本体的预计命中时间。
			event.first_impact = event.tiles[fighter.loc]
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
	var/static/list/directional = typecacheof(list(/obj/structure/fluff/statue, /obj/structure/fluff/clock, /obj/structure/fluff/psycross))
	var/static/list/windows = typecacheof(list(/turf/closed/wall/mineral/rogue/stone/window, /turf/closed/wall/mineral/rogue/wood/window, /turf/closed/wall/mineral/rogue/wooddark/window))
	// 方向性建筑还会从出发格拦截，溅射以障碍物所在格为中心。
	for(var/obj/structure/fluff/barrier in from)
		if(is_type_in_typecache(barrier, directional) && barrier.dir == get_dir(from, tile) && spell_visible(barrier, visible))
			return from
	// 原生窗洞在 CanPass 中单独放行，不能仅靠密度或 pass_flags_self 判断。窗洞内仍可能装有实体窗扇。
	if(tile.density && !(isclosedturf(tile) && (bolt.pass_flags & PASSCLOSEDTURF)))
		if(!(bolt.pass_flags & (PASSTABLE | PASSGRILLE)) || !is_type_in_typecache(tile, windows))
			return tile
	for(var/obj/obstacle in tile)
		if(!obstacle.density && !istype(obstacle, /obj/structure/chair/bench) && !is_type_in_typecache(obstacle, directional) && !istype(obstacle, /obj/structure/arrow_ward))
			continue
		if(!spell_visible(obstacle, visible))
			continue
		if(is_type_in_typecache(obstacle, directional))
			if(get_dir(tile, from) == obstacle.dir || (obstacle.density && !istype(obstacle, /obj/structure/fluff/clock)))
				return tile
			continue
		if(istype(obstacle, /obj/structure/arrow_ward))
			// 结界以发射者所在半平面决定是否放行。看不到发射者时不视为可靠掩体。
			var/obj/structure/arrow_ward/ward = obstacle
			if(!bolt.firer || ((bolt.firer in visible) && spell_visible(bolt.firer, visible) && !(get_dir(ward, bolt.firer) & REVERSE_DIR(ward.shield_dir))))
				return tile
			continue
		if(istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich) && !obstacle.opacity && istype(obstacle, /obj/structure/chair))
			continue
		if(istype(obstacle, /obj/structure/chair/bench))
			if(obstacle.density || get_dir(from, tile) == obstacle.dir)
				return tile
			continue
		if(obstacle.pass_flags_self & bolt.pass_flags)
			continue
		if((bolt.pass_flags & PASSTABLE) && (istype(obstacle, /obj/structure/table) || istype(obstacle, /obj/structure/rack) || istype(obstacle, /obj/machinery/light/rogue/firebowl)))
			continue
		if(istype(obstacle, /obj/structure/roguewindow))
			var/obj/structure/roguewindow/window = obstacle
			if(window.climbable && (bolt.pass_flags & PASSTABLE))
				continue
			return tile
		if(istype(obstacle, /obj/structure/bars) || istype(obstacle, /obj/gblock))
			if(!(bolt.pass_flags & PASSGRILLE))
				return tile
			continue
		if(istype(obstacle, /obj/structure/mineral_door) || obstacle.opacity)
			return tile
	return null

/datum/z121_ai_fight/proc/spell_flight_body(obj/projectile/bolt, turf/tile, list/visible)
	// 弧射及追踪弹不能把中间角色当成掩体，弹射后原发射者也可能被命中。
	if(bolt.arcshot || bolt.homing || (bolt.pass_flags & PASSMOB) || istype(bolt, /obj/projectile/magic/seeker_orb) || istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich))
		return null
	for(var/mob/living/body in tile)
		if(body == fighter || !body.density || !spell_visible(body, visible))
			continue
		// 只验已见的中间人能否被间接命中，不查询原始锁定目标。已结算过的人不能再挡同一发弹射。
		if(!bolt.can_hit_target(body, bolt.permutated, FALSE, TRUE))
			continue
		return body
	return null

// 只按招式本身的上限和眼前可见的拦截者计数，不查询弹体在视野外命中过谁。
/obj/projectile/proc/z121_flight_hit_limit()
	return 1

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
	var/turf/from = wave.z121_flight_from
	if(!landing || !from || !bolt || !event || !isnull(event.tiles[landing]) || !observed_spell_flights?[bolt] || bolt.loc != from || landing.z != from.z || get_dist(from, landing) < 2)
		return FALSE
	if(!spell_visible(bolt, visible))
		return FALSE
	var/turf/previous = from
	var/remaining = bolt.z121_flight_hit_limit()
	for(var/turf/tile in get_line(from, landing))
		if(tile == from)
			continue
		if(tile == landing || !(tile in visible))
			return FALSE
		var/turf/impact = spell_flight_barrier(bolt, previous, tile, visible)
		if(impact)
			return get_dist(impact, landing) > bolt.z121_spell_splash()
		if(spell_flight_body(bolt, tile, visible))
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
	var/turf/start = wave.z121_flight_from
	var/turf/far_end = get_ranged_target_turf_direct(start, impact, (get_dist(start, impact) + remaining) * 2)
	for(var/turf/tile in get_line(impact, far_end))
		if(tile == impact)
			continue
		if(!remaining || !(tile in visible) || tile.density)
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
	var/steps = min(bolt.range, tracking ? 2 : 4)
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
			if(!tile || tile.z != fighter.z || !(tile in visible))
				return
			var/turf/impact = spell_flight_barrier(bolt, previous, tile, visible)
			var/mob/living/interceptor = impact ? null : spell_flight_body(bolt, tile, visible)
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
