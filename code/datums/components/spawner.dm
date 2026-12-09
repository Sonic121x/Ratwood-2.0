/datum/component/spawner
	var/mob_types = list(/mob/living/simple_animal/hostile/rogue/werewolf)
	var/spawn_time = 300 //30 seconds default
	var/list/spawned_mobs = list()
	var/spawn_delay = 0
	var/spawn_in_progress = FALSE // 自定义修改：防止自然刷新和指挥刷怪同时占用最后一个名额。
	var/max_mobs = 5
	var/spawn_text = "从中现身"
	var/list/faction = list("mining")



/datum/component/spawner/Initialize(_mob_types, _spawn_time, _faction, _spawn_text, _max_mobs)
	if(_spawn_time)
		spawn_time=_spawn_time
	if(_mob_types)
		mob_types=_mob_types
	if(_faction)
		faction=_faction
	if(_spawn_text)
		spawn_text=_spawn_text
	if(_max_mobs)
		max_mobs=_max_mobs

	RegisterSignal(parent, list(COMSIG_QDELETING), PROC_REF(stop_spawning))
	START_PROCESSING(SSprocessing, src)

/datum/component/spawner/process()
	try_spawn_mob()


/datum/component/spawner/proc/stop_spawning(force)
	STOP_PROCESSING(SSprocessing, src)
	for(var/mob/living/simple_animal/L in spawned_mobs)
		if(L.nest == src)
			L.nest = null
	spawned_mobs = null

/datum/component/spawner/proc/try_spawn_mob(ignore_spawn_delay = FALSE) // 自定义修改：允许指挥刷怪使用独立冷却，复用巢穴原有的生成流程。
	var/atom/P = parent
	if(spawn_in_progress || !islist(spawned_mobs) || spawned_mobs.len >= max_mobs) // 自定义修改：每次生成前校验巢穴状态和剩余名额。
		return 0
	if(!ignore_spawn_delay && spawn_delay > world.time) // 自定义修改：自然刷新继续遵守原有计时。
		return 0
	spawn_delay = world.time + spawn_time
	var/chosen_mob_type = pick(mob_types)
	spawn_in_progress = TRUE // 自定义修改：创建怪物期间保留本次生成名额。
	var/mob/living/simple_animal/L = new chosen_mob_type(isturf(P) ? P : P.loc) // 自定义修改：挂载于地块的巢穴也在该地块上生成怪物。
	spawn_in_progress = FALSE // 自定义修改：创建完成后允许后续指挥或自然刷新。
	if(QDELETED(L) || QDELETED(P) || QDELETED(src) || !islist(spawned_mobs)) // 自定义修改：巢穴销毁时终止正在进行的生成。
		qdel(L) // 自定义修改：清理未登记到巢穴的怪物。
		return FALSE // 自定义修改：向指挥命令反馈这次生成失败。
	L.flags_1 |= (P.flags_1 & ADMIN_SPAWNED_1)
	spawned_mobs += L
	L.nest = src
	L.faction = src.faction
	P.visible_message("<span class='danger'>[L] [spawn_text] [P].</span>")
	return L // 自定义修改：让指挥命令统计实际生成的怪物数量。
