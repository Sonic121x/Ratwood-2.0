// 元宝灵符和万箭齐发均不使用原生 projectile。只传递已经发生的位移，
// 观察者自行检查两端是否可见。寻敌表、选择的目标和投掷终点不参与预测。
#define COMSIG_Z121_ARTIFACT_CHANGED "z121_artifact_changed"

/datum/thrownthing
	var/datum/z121_fight_wave/artifact/z121_volley_wave

/datum/z121_fight_wave/artifact
	var/turf/from_tile
	var/moved_at

/datum/z121_fight_wave/artifact/proc/observe_step(turf/previous, atom/movable/source)
	if(resolved || !isturf(previous) || !isturf(source.loc) || source.z != previous.z || get_dist(source, previous) != 1)
		return
	from_tile = previous
	z121_origin = source.loc
	moved_at = world.time
	z121_redraw++
	if(z121_redraw == 1 && z121_cover_rule == "orbit")
		z121_wake_artifact_observers(source)
	SEND_SIGNAL(src, COMSIG_Z121_ARTIFACT_CHANGED)

/datum/z121_fight_wave/artifact/proc/close_flight()
	z121_finish_impact()
	SEND_SIGNAL(src, COMSIG_Z121_ARTIFACT_CHANGED)

/proc/z121_wake_artifact_observers(atom/source)
	for(var/mob/living/carbon/human/body in range(7, source))
		body.z121_combat_ai?.queue_warning_scan()

/datum/z121_ai_fight
	var/list/observed_artifacts
	var/turf/volley_source
	var/mob/living/volley_caster

/datum/z121_ai_fight/proc/clear_spell_artifacts()
	for(var/datum/source as anything in observed_artifacts)
		UnregisterSignal(source, observed_artifacts[source])
	observed_artifacts = null
	volley_source = null
	volley_caster = null

/datum/z121_ai_fight/proc/spell_artifact_changed(datum/source)
	SIGNAL_HANDLER
	if(istype(source, /obj/effect/z121_arrow_image))
		volley_caster = null
		volley_source = null
	queue_warning_scan()

/datum/z121_ai_fight/proc/observe_spell_artifacts(list/visible, list/artifacts)
	volley_source = null
	volley_caster = null
	if(!length(artifacts) && !length(observed_artifacts))
		return
	var/list/current
	for(var/obj/artifact as anything in artifacts)
		if(!spell_visible(artifact, visible))
			continue
		if(istype(artifact, /obj/effect/z121_void_anchor))
			var/obj/effect/z121_void_anchor/anchor = artifact
			if(anchor.loc == fighter.loc && anchor.victim_ref?.resolve() == fighter && anchor.z121_anchor_wave)
				LAZYSET(current, anchor, COMSIG_QDELETING)
				var/datum/z121_fight_wave/mark = anchor.z121_anchor_wave
				note_spell_hazard(mark, anchor.loc, max(world.time, mark.expected_at), "延迟")
				var/datum/z121_spell_sighting/event = spell_sightings[mark]
				if(event && !event.ranged_trace)
					event.ranged_kind = "虚空锚"
					event.ranged_trace = ranged_trace(event.ranged_kind, event.seen_at, mark.expected_at, anchor.loc)
					ranged_count("识别虚空锚")
			continue
		if(istype(artifact, /obj/effect/timestop_field))
			var/obj/effect/timestop_field/field = artifact
			// 时间冻结不经过抗魔判定。只在看见力场时记住固定边界。
			if(!field.z121_field_wave || field.caster == fighter || field.exempt_partner == fighter)
				continue
			LAZYSET(current, field, COMSIG_QDELETING)
			if(uses_pawn_vision() || !spell_sightings[field.z121_field_wave])
				for(var/turf/tile as anything in field.affected_turfs)
					note_spell_hazard(field.z121_field_wave, tile, -1, "持续", field.loc)
			if(field.affected_atoms[fighter])
				confirmed_spell_contact(field.z121_field_wave)
			continue
		if(istype(artifact, /obj/effect/z121_arrow_image))
			// 仅把悬浮动画作为可打断视线的机会。引导阶段没有公开的落点。
			var/obj/effect/z121_arrow_image/image = artifact
			var/mob/living/caster = image.z121_caster?.resolve()
			if(!group_can_see(caster, visible) || caster.loc != image.loc || get_dist(fighter, image) > 7)
				continue
			if(!volley_caster || caster == enemy || (volley_caster != enemy && get_dist(fighter, caster) < get_dist(fighter, volley_source)))
				volley_caster = caster
				volley_source = image.loc
			LAZYSET(current, image, COMSIG_QDELETING)
			continue
		var/datum/z121_fight_wave/artifact/wave
		if(istype(artifact, /obj/effect/z121_flying_weapon))
			var/obj/effect/z121_flying_weapon/orbiter = artifact
			wave = orbiter.z121_attack_wave
		else if(istype(artifact, /obj/item))
			if(artifact.throwing?.paused)
				continue
			wave = artifact.throwing?.z121_volley_wave
		if(!wave || wave.resolved || wave.caster?.resolve() == fighter || wave.z121_origin != artifact.loc)
			continue
		LAZYSET(current, wave, COMSIG_Z121_ARTIFACT_CHANGED)
		if(chase_tile_visible(wave.from_tile, visible))
			forecast_artifact(wave, artifact, visible)
	for(var/datum/source as anything in observed_artifacts)
		if(!current?[source])
			UnregisterSignal(source, observed_artifacts[source])
	for(var/datum/source as anything in current)
		if(!observed_artifacts?[source])
			RegisterSignal(source, current[source], PROC_REF(spell_artifact_changed))
	observed_artifacts = current

/datum/z121_ai_fight/proc/forecast_artifact(datum/z121_fight_wave/artifact/wave, obj/artifact, list/visible)
	var/orbit = wave.z121_cover_rule == "orbit"
	var/turf/tile = artifact.loc
	var/heading = get_dir(wave.from_tile, tile)
	// 灵符每次 fastprocess 只前进一格。齐射投掷一次可跨多格，不假设还有整格反应时间。
	var/steps = orbit ? 2 : 4
	for(var/index in 1 to steps)
		tile = get_step(tile, heading)
		if(!tile || tile.density || !chase_tile_visible(tile, visible))
			return
		for(var/atom/movable/barrier as anything in tile)
			if(!barrier.density || barrier == fighter || !spell_visible(barrier, visible))
				continue
			if(orbit)
				var/obj/structure/structure = barrier
				var/obj/machinery/machine = barrier
				if(ismob(barrier) || (istype(structure) && structure.climbable) || (istype(machine) && machine.climbable) || (barrier.pass_flags_self & artifact.pass_flags))
					continue
			else if((barrier.pass_flags & LETPASSTHROW) || (barrier.flags_1 & ON_BORDER_1) || barrier == wave.caster?.resolve())
				continue
			return
		var/eta = orbit ? index * SSfastprocess.wait : CEILING(index / max(1, artifact.throwing.speed), world.tick_lag)
		var/deadline = max(world.time, wave.moved_at + eta)
		if(deadline > world.time + 0.8 SECONDS)
			return
		note_spell_hazard(wave, tile, deadline, "飞行")

#undef COMSIG_Z121_ARTIFACT_CHANGED
