/datum/status_effect/z121_bow_recovery
	id = "z121_bow_recovery"
	duration = 6 SECONDS
	tick_interval = -1
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null
	var/list/ready_at = list()

/datum/status_effect/z121_bow_marks
	id = "z121_bow_marks"
	duration = 4 SECONDS
	tick_interval = -1
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null
	var/list/dreams = list()
	var/list/locks = list()
	var/list/lock_tiles = list()

/datum/status_effect/z121_bow_marks/proc/strike(obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow, tile_lock, turf/hit_tile)
	var/datum/weakref/key = WEAKREF(bow)
	var/list/marks = tile_lock ? locks : dreams
	// 其他弓可以刷新该目标的状态，但不能延长这个印记。
	if(marks[key] > world.time && (!tile_lock || lock_tiles[key] == hit_tile))
		marks -= key
		if(tile_lock)
			lock_tiles -= key
		return 8
	marks[key] = world.time + 4 SECONDS
	if(tile_lock)
		lock_tiles[key] = hit_tile
	return 0

/datum/status_effect/z121_bow_glow
	id = "z121_bow_glow"
	duration = 5 SECONDS
	tick_interval = -1
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null
	var/obj/effect/dummy/lighting_obj/moblight/light

/datum/status_effect/z121_bow_glow/on_apply()
	light = new(owner, "#a8ddff", 2, 1)
	return TRUE

/datum/status_effect/z121_bow_glow/on_remove()
	QDEL_NULL(light)
	return ..()

/datum/status_effect/z121_bow_corrosion
	id = "z121_bow_corrosion"
	duration = -1
	status_type = STATUS_EFFECT_REFRESH
	alert_type = null
	needs_processing = FALSE
	var/ends_at
	var/next_damage
	var/timer_id

/datum/status_effect/z121_bow_corrosion/on_apply()
	ends_at = world.time + 3 SECONDS
	next_damage = world.time + 1 SECONDS
	timer_id = addtimer(CALLBACK(src, PROC_REF(corrode)), 1 SECONDS, TIMER_STOPPABLE)
	return TRUE

/datum/status_effect/z121_bow_corrosion/refresh()
	ends_at = world.time + 3 SECONDS

/datum/status_effect/z121_bow_corrosion/proc/corrode()
	timer_id = null
	while(next_damage <= min(world.time, ends_at) && !QDELETED(owner) && owner.stat != DEAD)
		next_damage += 1 SECONDS
		owner.apply_damage(2, BURN, BODY_ZONE_CHEST, owner.run_armor_check(BODY_ZONE_CHEST, "acid", damage = 2))
	if(QDELETED(owner) || owner.stat == DEAD || world.time >= ends_at)
		qdel(src)
		return
	timer_id = addtimer(CALLBACK(src, PROC_REF(corrode)), min(ends_at, next_damage) - world.time, TIMER_STOPPABLE)

/datum/status_effect/z121_bow_corrosion/on_remove()
	if(timer_id)
		deltimer(timer_id)
	return ..()

/datum/status_effect/z121_arrow_frost/bow_slow
	id = "z121_bow_slow"
	duration = 2 SECONDS
	tick_interval = 1
	alert_type = null
	var/web_until = 0

/datum/status_effect/z121_arrow_frost/bow_slow/on_creation(mob/living/new_owner, strength)
	slow_factor = 1 + strength
	if(strength == 0.25)
		web_until = world.time + 2 SECONDS
	return ..(new_owner, 2 SECONDS)

/datum/status_effect/z121_arrow_frost/bow_slow/refresh(mob/living/new_owner, strength)
	duration = world.time + 2 SECONDS
	if(strength == 0.25)
		web_until = duration
	update_strength()

/datum/status_effect/z121_arrow_frost/bow_slow/tick()
	update_strength()

/datum/status_effect/z121_arrow_frost/bow_slow/proc/update_strength()
	var/factor = world.time < web_until ? 1.25 : 1.15
	if(factor == slow_factor)
		return
	slow_factor = factor
	var/datum/component/z121_arrow_slow/slow = owner.GetComponent(/datum/component/z121_arrow_slow)
	slow?.set_factor(src, factor)

/obj/effect/z121_void_anchor
	name = "虚空锚"
	desc = "一圈紫光在脚下收紧。"
	icon = 'icons/effects/crayondecal.dmi'
	icon_state = "rune1"
	color = "#c59bff"
	light_color = "#c59bff"
	light_outer_range = 1
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/datum/weakref/victim_ref
	var/datum/weakref/bow_ref
	var/datum/z121_fight_wave/z121_anchor_wave

/obj/effect/z121_void_anchor/Initialize(mapload, mob/living/victim, obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow)
	. = ..()
	bow_ref = WEAKREF(bow)
	if(!QDELETED(victim) && victim.stat != DEAD)
		victim_ref = WEAKREF(victim)
		RegisterSignal(victim, COMSIG_MOVABLE_MOVED, PROC_REF(victim_moved))
	RegisterSignal(loc, COMSIG_ATOM_EXITED, PROC_REF(anchor_tile_exited))
	var/delay = 2 SECONDS
	z121_anchor_wave = new("虚空锚", null, world.time, 1, world.time + delay)
	addtimer(CALLBACK(src, PROC_REF(trigger)), delay)

/obj/effect/z121_void_anchor/proc/victim_moved(mob/living/victim)
	SIGNAL_HANDLER
	if(get_turf(victim) != loc)
		qdel(src)

/obj/effect/z121_void_anchor/proc/anchor_tile_exited(turf/tile, atom/movable/leaving, atom/destination)
	SIGNAL_HANDLER
	var/mob/living/victim = victim_ref?.resolve()
	if(victim && get_turf(destination) != tile && (leaving == victim || leaving.contains(victim)))
		qdel(src)

/obj/effect/z121_void_anchor/proc/trigger()
	var/mob/living/victim = victim_ref?.resolve()
	if(victim && victim.stat != DEAD && get_turf(victim) == loc)
		if(victim.apply_damage(10, BRUTE, BODY_ZONE_CHEST))
			victim.z121_combat_ai?.anchor_contact(z121_anchor_wave)
	z121_anchor_wave.settled_at = world.time
	qdel(src)

/obj/effect/z121_void_anchor/Destroy()
	if(z121_anchor_wave && isnull(z121_anchor_wave.settled_at))
		z121_anchor_wave.cancelled = TRUE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = bow_ref?.resolve()
	if(bow?.void_anchor == src)
		bow.void_anchor = null
	if(loc)
		UnregisterSignal(loc, COMSIG_ATOM_EXITED)
	var/mob/living/victim = victim_ref?.resolve()
	if(victim)
		UnregisterSignal(victim, COMSIG_MOVABLE_MOVED)
	return ..()
