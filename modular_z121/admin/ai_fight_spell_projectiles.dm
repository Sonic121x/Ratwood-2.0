// 每颗飞弹只有一张回执。各观察者的视野、上一轮方向和是否受威胁相互独立。
/obj/projectile/var/tmp/datum/z121_fight_wave/spell_flight/z121_flight_wave

/datum/z121_fight_wave/spell_flight
	var/datum/weakref/impact_source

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
		/obj/projectile/energy/airblade, /obj/projectile/energy/waterbolt))
	return fired && !hitscan && !paused && speed > 0 && trajectory && range > 0 && is_type_in_typecache(src, flight_types)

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
		var/obj/projectile/magic/arcane_barrage/z121_lich/lich_bolt = bolt
		if(istype(lich_bolt) && !lich_bolt.z121_can_threaten(fighter))
			continue
		// 水箭为贵族带来压力，但也能灭火。不能读取施法者选择的部位。
		if(istype(bolt, /obj/projectile/energy/waterbolt))
			if(!fighter.is_noble() || fighter.on_fire || fighter.fire_stacks > 0)
				continue
		else if(antimagic)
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

// 不调用可能掷骰、改变状态的 CanPass、prehit、Bump。只把确实可见、能挡住这种飞弹的障碍作为掩体。
/datum/z121_ai_fight/proc/spell_flight_blocked(obj/projectile/bolt, turf/from, turf/tile, list/visible)
	if(tile.density && !(tile.pass_flags_self & bolt.pass_flags))
		return TRUE
	for(var/obj/obstacle in tile)
		if(!obstacle.density && !istype(obstacle, /obj/structure/chair/bench))
			continue
		if(!spell_visible(obstacle, visible))
			continue
		if(istype(bolt, /obj/projectile/magic/arcane_barrage/z121_lich) && obstacle.density && !istype(obstacle, /obj/structure/table) && !istype(obstacle, /obj/structure/chair))
			return TRUE
		if(istype(obstacle, /obj/structure/chair/bench))
			if(obstacle.density || get_dir(from, tile) == obstacle.dir)
				return TRUE
			continue
		if(obstacle.pass_flags_self & bolt.pass_flags)
			continue
		if(istype(obstacle, /obj/structure/roguewindow))
			var/obj/structure/roguewindow/window = obstacle
			if(window.climbable && (bolt.pass_flags & PASSTABLE))
				continue
			return TRUE
		if(istype(obstacle, /obj/structure/bars) || istype(obstacle, /obj/gblock))
			if(!(bolt.pass_flags & PASSGRILLE))
				return TRUE
			continue
		if(istype(obstacle, /obj/structure/mineral_door) || obstacle.opacity)
			return TRUE
	// 弧线会越过中间角色，冰枪、奥术长枪及奥术弹幕可以贯穿。追踪光球会忽略沿途非目标角色。
	if(bolt.arcshot || bolt.homing || (bolt.pass_flags & PASSMOB) || (bolt.movement_type & UNSTOPPABLE) || istype(bolt, /obj/projectile/magic/arcyne_barrage_bolt))
		return FALSE
	for(var/mob/living/body in tile)
		if(body != fighter && body != bolt.firer && body.density && spell_visible(body, visible))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/forecast_spell_flight(obj/projectile/bolt, list/visible)
	var/datum/z121_fight_wave/spell_flight/wave = bolt.z121_flight_wave
	var/turf/previous = bolt.loc
	// 原生 Crossed 也会结算走进弹体所在格的角色。已经同格的飞弹不倒推一次受击。
	if(previous != fighter.loc && !(bolt.pass_flags & PASSMOB))
		note_spell_hazard(wave, previous, world.time, "飞行")
	var/splash = bolt.z121_spell_splash()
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
			var/blocked = spell_flight_blocked(bolt, previous, tile, visible)
			if(!blocked)
				note_spell_hazard(wave, tile, deadline, "飞行")
			// 只在预期碰撞处加溅射。横移可使直射弹继续飞行，不能把整条弹道都当成爆炸区。
			if(splash && (blocked || (tile == fighter.loc && bolt.arcshot)))
				for(var/turf/nearby in range(splash, tile))
					if(nearby != tile || blocked)
						note_spell_hazard(wave, nearby, deadline, "飞行")
			if(blocked)
				return
			previous = tile

// COMSIG_PROJECTILE_PREHIT 在格挡前发送。直击只采信这次同步结算实际进入了本体伤害流程，
// 溅射则在同一次调用中核对 arcyne_strike 通过盾护和抗魔后发出的回执。两者都不推定实伤。
/datum/z121_fight_wave/spell_flight/proc/splash_contact(mob/living/victim, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker && attacker == impact_source?.resolve())
		victim.z121_combat_ai?.confirmed_spell_contact(src)

/obj/projectile/magic/resolve_impact(atom/target, pointblank = FALSE)
	var/datum/z121_fight_wave/spell_flight/wave = z121_flight_wave
	if(!wave)
		return ..()
	var/list/watched
	var/radius = z121_spell_splash()
	if(radius && isliving(firer))
		wave.impact_source = WEAKREF(firer)
		for(var/mob/living/carbon/human/body in range(radius, target))
			if(body == target || !body.z121_combat_ai?.observed_spell_flights?[src])
				continue
			LAZYADD(watched, body)
			wave.RegisterSignal(body, COMSIG_ATOM_WAS_ATTACKED, TYPE_PROC_REF(/datum/z121_fight_wave/spell_flight, splash_contact))
	var/mob/living/carbon/human/victim = ishuman(target) ? target : null
	var/datum/z121_ai_fight/session = victim?.z121_combat_ai
	var/generation = session?.observed_spell_flights?[src] ? victim.z121_damage_generation : null
	. = ..()
	for(var/mob/living/carbon/human/body as anything in watched)
		wave.UnregisterSignal(body, COMSIG_ATOM_WAS_ATTACKED)
	wave.impact_source = null
	if(!isnull(generation) && !QDELETED(victim) && victim.z121_combat_ai == session && victim.z121_damage_generation == generation + 1)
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
	else if(victim.z121_damage_generation == generation + 1)
		session.confirmed_spell_contact(wave)
