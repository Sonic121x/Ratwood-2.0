// 生成点只承载本波预警。由委托统一计时，玩家靠近不能提前放出部分敌人。
/obj/effect/quest_spawn/z121_hell
	prox_range = 0
	var/obj/effect/temp_visual/contract_phantom/phantom

/obj/effect/quest_spawn/z121_hell/reveal_contained()
	if(revealing || QDELETED(contained_atom) || contained_atom.loc != src)
		return FALSE
	revealing = TRUE
	phantom = new(get_turf(src), contained_atom)
	return TRUE

/obj/effect/quest_spawn/z121_hell/Destroy(force)
	QDEL_NULL(phantom)
	var/mob/living/body = contained_atom
	if(istype(body) && body.z121_has_player_history())
		contained_atom = null
		if(body.loc == src)
			body.forceMove(get_turf(src))
	return ..()

/datum/quest/kill/z121_hell/proc/is_wave_member(mob/living/target)
	return !QDELETED(target) && (target.weak_reference in tracked_atoms)

/datum/quest/kill/z121_hell/proc/hell_spawn_tiles(obj/effect/landmark/quest_spawner/landmark, ignore_mobs = FALSE)
	var/list/places = list()
	var/area/spawn_area = get_area(landmark)
	for(var/turf/open/floor/tile in view(Z121_HELL_RANGE, landmark))
		if(tile.z == landmark.z && get_area(tile) == spawn_area && !tile.is_blocked_turf(exclude_mobs = ignore_mobs))
			places += tile
	return places

/datum/quest/kill/z121_hell/proc/prepare_hell_wave(obj/effect/landmark/quest_spawner/landmark, groups)
	var/list/places = hell_spawn_tiles(landmark)
	if(length(places) < wave_size)
		fail_hell("此地已无列阵之处，贼众改道了。")
		return

	var/list/squad = hell_squad(current_wave)
	for(var/i in 1 to groups)
		for(var/mob_path in squad)
			CHECK_TICK
			if(QDELETED(src) || hell_phase != Z121_HELL_SPAWNING)
				return
			var/turf/place = pick_n_take(places)
			var/obj/effect/quest_spawn/z121_hell/pod = new(place)
			pending_pods += pod
			var/mob/living/carbon/human/body = new mob_path(pod)
			if(QDELETED(body) || QDELETED(pod) || body.loc != pod)
				if(!QDELETED(body) && !body.z121_has_player_history())
					qdel(body)
				fail_hell("贼众尚未集结便已散去。")
				return
			pod.contained_atom = body
			body.faction |= "quest"
			if(faction?.faction_tag)
				body.faction |= faction.faction_tag
			body.mark_contract_spawned()
			body.flee_in_pain = FALSE
			ADD_TRAIT(body, TRAIT_FRESHSPAWN, "[type]")
			addtimer(TRAIT_CALLBACK_REMOVE(body, TRAIT_FRESHSPAWN, "[type]"), 60 SECONDS)
			add_tracked_atom(body)
			body.AddComponent(/datum/component/quest_object/kill/z121_hell, src, current_wave)

	if(!hell_landmark() || length(pending_pods) != wave_size)
		fail_hell("贼众并未在约定之地露面。")
		return
	hell_phase = Z121_HELL_REVEAL
	for(var/obj/effect/quest_spawn/z121_hell/pod as anything in pending_pods)
		if(QDELETED(pod) || !pod.reveal_contained())
			fail_hell("贼众尚在集结，卷上的踪迹便断了。")
			return
	on_first_pop()
	reveal_timer_id = addtimer(CALLBACK(src, PROC_REF(reveal_hell_wave), current_wave), QUEST_SPAWN_REVEAL_TIME, TIMER_STOPPABLE)
	announce_to_bearer("<b>第 [current_wave] 拨贼众逼近了！</b>听脚步声，约有 [wave_size] 人，再过 [QUEST_SPAWN_REVEAL_TIME / (1 SECONDS)] 秒就到眼前！")

/datum/quest/kill/z121_hell/proc/reveal_hell_wave(wave_number)
	if(wave_number != current_wave || hell_phase != Z121_HELL_REVEAL || failed || complete)
		return
	reveal_timer_id = null
	if(!hell_landmark())
		fail_hell("卷上的路标已褪去，贼众再无踪迹。")
		return
	var/list/bodies = list()
	var/threat_points = 0
	for(var/obj/effect/quest_spawn/z121_hell/pod as anything in pending_pods)
		var/mob/living/carbon/human/body = pod?.contained_atom
		if(QDELETED(pod) || !is_wave_member(body) || body.loc != pod || body.stat == DEAD)
			break
		// 父过程会在移出身体后删除生成点，此后只使用保存的身体引用。
		pod.finish_reveal(body)
		bodies |= body
	if(length(bodies) != wave_size)
		fail_hell("来敌中有几人不知去向，卷轴再也寻不到他们。")
		return
	pending_pods.Cut()
	// 移到地面可能触发机关，最后一人落地后再核对整波。
	for(var/mob/living/carbon/human/body as anything in bodies)
		if(!is_wave_member(body) || !isturf(body.loc) || body.stat == DEAD)
			fail_hell("两军尚未接阵，卷上的踪迹便断了。")
			return
		threat_points += initial_threat_point(body.type)
	var/enlightened_count = z121_enlighten_wave(bodies)
	if(enlightened_count != wave_size / 4)
		fail_hell("来敌与斥候所报不符，卷轴认不出那些红眼的凶徒。")
		return
	if(!record_wave_reward(wave_number, threat_points, enlightened_count))
		fail_hell("卷上记载赏金的字迹已模糊难辨。")
		return
	hell_phase = Z121_HELL_COMBAT
	quest_scroll?.update_quest_text()
	announce_to_bearer("卷轴低语道：“这拨人里有 [enlightened_count] 个狠角色。交手时，留神他们眼里的红光。”")

// 普通击杀委托把删除也视为击杀。这里只接受本波首次死亡，防止清理或移除目标时推进波次。
/datum/component/quest_object/kill/z121_hell
	var/wave_number

/datum/component/quest_object/kill/z121_hell/Initialize(datum/quest/target_quest, wave)
	. = ..(target_quest)
	wave_number = wave

/datum/component/quest_object/kill/z121_hell/on_target_death(mob/living/dead_mob, gibbed)
	if(counted)
		return
	var/datum/quest/kill/z121_hell/contract = quest_ref?.resolve()
	if(!contract?.is_wave_member(dead_mob) || contract.current_wave != wave_number)
		return
	if(contract.hell_phase != Z121_HELL_COMBAT)
		on_parent_qdel(dead_mob)
		return
	counted = TRUE
	dead_mob.remove_filter(outline_filter_id)
	contract.hell_target_died(wave_number)

/datum/component/quest_object/kill/z121_hell/on_parent_qdel(datum/source)
	if(counted)
		return
	counted = TRUE
	var/datum/quest/kill/z121_hell/contract = quest_ref?.resolve()
	if(contract && contract.current_wave == wave_number && !contract.failed && !contract.complete)
		addtimer(CALLBACK(contract, TYPE_PROC_REF(/datum/quest/kill/z121_hell, fail_hell), "有贼人脱了身，卷轴再也寻不到他的踪迹。"), 0)

/datum/component/quest_object/kill/z121_hell/on_mob_examine(datum/source, mob/user, list/examine_list)
	var/datum/quest/kill/z121_hell/contract = quest_ref?.resolve()
	if(counted || !contract || contract.current_wave != wave_number || contract.hell_phase != Z121_HELL_COMBAT)
		return
	if(contract.quest_scroll && get_atom_on_turf(contract.quest_scroll, /mob/living) == user)
		examine_list += span_notice("你认出了此人，正是契约上要剿杀的荒岛劫掠者之一。")
