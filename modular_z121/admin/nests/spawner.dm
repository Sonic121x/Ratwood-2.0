/obj/structure/spawner/z121_custom
	icon = 'modular_helmsguard/icons/obj/structure/spawners.dmi'
	spawner_type = /datum/component/spawner/z121_custom
	mob_types = list(/mob/living/simple_animal/hostile/rogue/werewolf = 5)
	faction = list()
	var/spawn_mode = "random"

/obj/structure/spawner/z121_custom/Initialize(mapload, list/config, nest_icon, nest_state, nest_dir, team)
	if(config)
		name = html_encode(trim(config["name"]))
		desc = html_encode(config["desc"])
		icon = nest_icon
		icon_state = nest_state
		setDir(nest_dir)
		max_integrity = config["maximum"]
		obj_integrity = config["current"]
		spawn_time = config["seconds"] SECONDS
		spawn_mode = config["mode"]
		faction = team ? list(team) : list()
		mob_types = list()
		max_mobs = 0
		for(var/list/row as anything in config["rows"])
			mob_types[text2path(row["id"])] = row["cap"]
			max_mobs += row["cap"]
		if(length(config["drops"]))
			var/list/loot = list()
			for(var/list/drop as anything in config["drops"])
				loot[text2path(drop["id"])] = drop["n"]
			static_debris = loot
		flags_1 |= ADMIN_SPAWNED_1
	return ..()

/datum/component/spawner/z121_custom
	var/next_species = 1

// 同一具遗体可能走多种复活流程。保留归属直到删除，每轮按实际存活状态计算。
/datum/component/spawner/z121_custom/proc/living_counts()
	var/list/counts = list()
	for(var/mob/living/creature as anything in spawned_mobs)
		if(!QDELETED(creature) && creature.stat != DEAD)
			var/species = spawned_mobs[creature]
			counts[species] = (counts[species] || 0) + 1
	return counts

/datum/component/spawner/z121_custom/proc/forget_creature(mob/living/creature)
	SIGNAL_HANDLER
	spawned_mobs -= creature

/datum/component/spawner/z121_custom/stop_spawning(force)
	for(var/mob/living/creature as anything in spawned_mobs)
		UnregisterSignal(creature, COMSIG_QDELETING)
	return ..()

/datum/component/spawner/z121_custom/Destroy(force, silent)
	if(islist(spawned_mobs))
		stop_spawning()
	return ..()

/datum/component/spawner/z121_custom/rts_spawn(datum/rts_session/session)
	if(!session?.is_active())
		return
	if(!COOLDOWN_FINISHED(src, rts_spawn_cooldown))
		to_chat(session.holder, span_warning("巢穴仍在指挥冷却中。"))
		return
	COOLDOWN_START(src, rts_spawn_cooldown, 5 SECONDS)
	if(!try_spawn_mob(TRUE))
		to_chat(session.holder, span_warning("巢穴正在刷新或已没有可用名额。"))

/datum/component/spawner/z121_custom/try_spawn_mob(ignore_spawn_delay = FALSE)
	if(spawn_in_progress || !islist(spawned_mobs) || (!ignore_spawn_delay && world.time < spawn_delay))
		return FALSE
	var/obj/structure/spawner/z121_custom/nest = parent
	if(!istype(nest) || !get_turf(nest))
		return FALSE
	spawn_in_progress = TRUE
	spawn_delay = world.time + spawn_time
	try
		. = spawn_round(nest)
	catch(var/exception/error)
		log_runtime("怪物巢穴刷新失败：[error]")
	spawn_in_progress = FALSE

/datum/component/spawner/z121_custom/proc/spawn_round(obj/structure/spawner/z121_custom/nest)
	var/list/counts = living_counts()
	var/counted_at = world.time
	var/list/limits = mob_types
	var/list/eligible = list()
	for(var/i in 1 to length(limits))
		var/index = nest.spawn_mode == "cycle" ? ((next_species + i - 2) % length(limits)) + 1 : i
		var/species = limits[index]
		if(counts[species] >= limits[species])
			continue
		eligible += species
	if(nest.spawn_mode == "random" && length(eligible))
		eligible = list(pick(eligible))
	var/spawned = 0
	for(var/species in eligible)
		if(QDELETED(src) || QDELETED(nest) || !islist(spawned_mobs))
			break
		var/mob/living/creature = new species(get_turf(nest))
		if(QDELETED(creature))
			continue
		// 初始化可能让出执行权：此时巢穴可能已被摧毁，或旧生物刚刚复活。
		if(QDELETED(src) || QDELETED(nest) || !islist(spawned_mobs))
			qdel(creature)
			break
		if(world.time != counted_at)
			counts = living_counts()
			counted_at = world.time
		if(counts[species] >= limits[species])
			qdel(creature)
			continue
		spawned_mobs[creature] = species
		RegisterSignal(creature, COMSIG_QDELETING, PROC_REF(forget_creature))
		creature.flags_1 |= (nest.flags_1 & ADMIN_SPAWNED_1)
		if(length(faction))
			creature.faction = faction.Copy()
			if(ishuman(creature))
				// 骷髅等人形 NPC 在一秒后的装备初始化中还会改写阵营。
				addtimer(CALLBACK(creature, TYPE_PROC_REF(/mob/living, z121_finish_nest_faction), faction[1]), 1 SECONDS + 1)
		nest.visible_message(span_danger("[creature] 从 [nest] 中出现！"))
		spawned++
		if(nest.spawn_mode == "cycle")
			next_species = (limits.Find(species) % length(limits)) + 1
			break
	return spawned

/mob/living/proc/z121_finish_nest_faction(team)
	faction = list(team)
