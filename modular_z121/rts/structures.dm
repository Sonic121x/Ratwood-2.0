// Ratwood adaptation of the nest and door commands in Superlagg's Coyote Bayou PR #5423.
/datum/rts_session/proc/interact_tile(turf/target, nests_only = FALSE)
	set waitfor = FALSE // Gate animations may sleep while the commander starts the next gesture.
	if(!target || !is_active())
		return
	var/datum/component/spawner/nest = target.GetComponent(/datum/component/spawner)
	nest?.rts_spawn(src)
	for(var/atom/movable/occupant in target)
		if(!is_active())
			return
		nest = occupant.GetComponent(/datum/component/spawner)
		nest?.rts_spawn(src)
		if(!nests_only && isstructure(occupant) && is_active())
			var/obj/structure/door = occupant
			if(door.anchored && !door.locked && !door.obj_broken)
				door.rts_open(body)

// Door types opt in explicitly. Redstone triggers can toggle many unrelated objects.
/obj/structure/proc/rts_open(mob/user)
	return

/obj/structure/mineral_door/rts_open(mob/user)
	if(!door_opened && !isSwitchingStates && !brokenstate)
		Open(user = user)

/obj/structure/mineral_door/wood/donjon/stone/cult/rts_open(mob/user)
	if(is_zizo(user))
		return ..()

/obj/structure/gate/rts_open(mob/user)
	open()

/obj/structure/gate/psy_vault/rts_open(mob/user)
	// The vault has its own timed opening.
	return

/obj/structure/gate_vertical/rts_open(mob/user)
	open()

/datum/component/spawner
	COOLDOWN_DECLARE(rts_spawn_cooldown)

/datum/component/spawner/proc/rts_spawn(datum/rts_session/session)
	if(!COOLDOWN_FINISHED(src, rts_spawn_cooldown))
		var/seconds_left = CEILING(COOLDOWN_TIMELEFT(src, rts_spawn_cooldown) / (1 SECONDS), 1)
		to_chat(session.holder, span_warning("巢穴还需 [seconds_left] 秒才能再次响应指挥。"))
		return
	if(!islist(spawned_mobs) || length(spawned_mobs) >= max_mobs)
		to_chat(session.holder, span_warning("这个巢穴的怪物数量已达上限。"))
		return
	COOLDOWN_START(src, rts_spawn_cooldown, 5 SECONDS)
	var/amount = rand(1, 3)
	for(var/i in 1 to amount)
		if(!session?.is_active() || QDELETED(src) || QDELETED(parent) || !try_spawn_mob(ignore_spawn_delay = TRUE))
			break
