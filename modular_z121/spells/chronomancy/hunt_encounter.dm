/datum/chrono_case/proc/activate_hunt(mob/living/carbon/human/H, feedback = TRUE)
	if(QDELETED(H) || H.stat != CONSCIOUS || H != owner.parent || !can_start())
		return FALSE
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN) || !hunt_can_summon(H))
		return FALSE
	if(hunt_has_target())
		return FALSE
	if(side && owner.assignment?.knight_contract)
		return activate_knight_hunt(H, feedback)
	var/list/places = hunt_spawn_tiles(get_turf(H))
	if(!length(places))
		if(feedback)
			to_chat(H, span_warning("附近没有空位。地标不变，请在地标[CHRONO_HUNT_TRIGGER]格内换个位置。"))
		return FALSE
	var/list/types = list()
	if(side)
		types = owner.assignment.enemy_types()
	else if(owner.hunt_stage == 1)
		types = list(/mob/living/simple_animal/hostile/rogue/chrono_interferer/hound)
	else if(owner.hunt_stage == 2)
		types = list(/mob/living/simple_animal/hostile/rogue/chrono_interferer/renegade)
	else
		types = list(/mob/living/simple_animal/hostile/rogue/chrono_interferer)
	if(length(types) > length(places))
		if(feedback)
			to_chat(H, span_warning("附近空位不足，无法同时引出全部目标。地标不变，请在地标[CHRONO_HUNT_TRIGGER]格内换个位置。"))
		return FALSE
	// 与普通讨伐契约共用渐入预告，实体在预告结束前留在容器中。
	var/list/pods = list()
	var/list/mob/living/simple_animal/hostile/rogue/chrono_interferer/group = list()
	var/list/names = list()
	var/turf/first_spawn
	for(var/mobtype in types)
		var/turf/spawn_turf = pick_n_take(places)
		if(!first_spawn)
			first_spawn = spawn_turf
		var/obj/effect/quest_spawn/pod = new(spawn_turf)
		var/mob/living/simple_animal/hostile/rogue/chrono_interferer/M = new mobtype(pod)
		pod.contained_atom = M
		M.hunt_owner = src
		M.hunt_prey = H
		M.chapter_num = side ? 0 : owner.hunt_stage + 1
		if(side)
			var/mob/living/simple_animal/hostile/rogue/chrono_interferer/agent/A = M
			A.prepare(owner)
		pods += pod
		group += M
		names += M.name
	hunt_foe = group[1]
	if(side)
		hunt_group = group
		hunt_participants = list()
		hunt_expected = length(group)
		hunt_killed = 0
	hunt_outside_since = null
	hunt_idle = world.time
	for(var/obj/effect/quest_spawn/pod in pods)
		pod.reveal_contained()
	playsound(first_spawn, 'sound/magic/cosmic_expansion.ogg', 45, TRUE)
	if(length(names) > 1)
		var/joined_names = jointext(names, "」与「")
		to_chat(H, span_big("卷轴上的墨迹腾空而起，勾勒出「[joined_names]」的身影。它们就要现身了！"))
	else
		to_chat(H, span_big("卷轴上的墨迹腾空而起，勾勒出「[group[1].name]」的身影。它就要现身了！"))
	return TRUE

/datum/chrono_case/proc/activate_knight_hunt(mob/living/carbon/human/H, feedback = TRUE)
	if(QDELETED(H) || H.stat != CONSCIOUS || H != owner.parent || !can_start())
		return FALSE
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN) || !hunt_can_summon(H) || hunt_has_target())
		return FALSE
	var/list/places = hunt_spawn_tiles(get_turf(H))
	if(!length(places))
		if(feedback)
			to_chat(H, span_warning("附近没有空位。地标不变，请在地标[CHRONO_HUNT_TRIGGER]格内换个位置。"))
		return FALSE
	var/turf/spawn_turf = pick_n_take(places)
	var/obj/effect/quest_spawn/pod = new(spawn_turf)
	var/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission/K = new(pod)
	pod.contained_atom = K
	K.hunt_owner = src
	K.hunt_prey = H
	K.prepare_commission(owner)
	knight = K
	hunt_foe = null
	hunt_group = list()
	hunt_participants = list()
	hunt_expected = 1
	hunt_killed = 0
	hunt_outside_since = null
	hunt_idle = world.time
	pod.reveal_contained()
	playsound(spawn_turf, 'sound/magic/cosmic_expansion.ogg', 45, TRUE)
	to_chat(H, span_big("卷轴上的墨迹被裂隙撕开，重甲的脚步声由远及近——「[K.name]」就要现身了！"))
	addtimer(CALLBACK(K, TYPE_PROC_REF(/mob/living/carbon/human/species/human/northern/deranged_knight/zizo/commission, begin_commission)), QUEST_SPAWN_REVEAL_TIME + 1)
	return TRUE

/datum/chrono_case/proc/hunt_spawn_tiles(turf/origin, first_only = FALSE)
	var/list/places = list()
	for(var/turf/open/floor/T in view(6, hunt_center))
		if(get_dist(T, origin) < 3 || !hunt_inside(T) || !hunt_safe_area(get_area(T)) || T.is_blocked_turf())
			continue
		if(time_clear(origin, T, CHRONO_HUNT_TRIGGER))
			places += T
			if(first_only)
				break
	return places

// 抵达地标视野范围内自动现身，行为与普通委托相同，不再要求打开卷轴点击按钮。
/datum/chrono_case/proc/hunt_check_arrival(mob/living/carbon/human/H)
	if(!H || QDELETED(H) || H != owner?.parent || !H.client || H.stat != CONSCIOUS)
		return FALSE
	if(hunt_has_target() || !can_start() || !HAS_TRAIT(H, TRAIT_TIME_WARDEN) || !hunt_can_summon(H))
		return FALSE
	if(world.time < hunt_arrival_retry)
		return FALSE
	if(activate_hunt(H, TRUE))
		return TRUE
	hunt_arrival_retry = world.time + 3 SECONDS
	return FALSE

/datum/chrono_case/proc/hunt_tick()
	if(owner.hunt_disabled)
		release_hunt()
		return
	var/mob/living/active = hunt_target()
	if(!hunt_site && !hunt_center && !active)
		return
	if(!hunt_site_ok())
		to_chat(owner.parent, span_warning("原追缉地标已失效，请使用卷轴重新定位。本章进度保留。"))
		release_hunt()
		return
	if(side && knight && !QDELETED(knight) && knight.stat == DEAD && knight.death_pending)
		return
	if(side && !active && length(hunt_group))
		reset_hunt_encounter()
		return
	if(!active)
		var/mob/living/carbon/human/H = owner.parent
		if(H.client && H.stat != DEAD)
			hunt_idle = world.time
		else if(world.time >= hunt_idle + 15 MINUTES)
			release_hunt()
			return
		hunt_check_arrival(H)
		return
	if(knight && active == knight)
		if(QDELETED(knight) || knight.stat == DEAD)
			reset_hunt_encounter()
			return
		if(!hunt_inside(knight))
			if(isnull(hunt_outside_since))
				hunt_outside_since = world.time
			else if(world.time >= hunt_outside_since + CHRONO_HUNT_GRACE)
				reset_hunt_encounter()
				to_chat(owner.parent, span_warning("目标已远离裂隙，形迹渐渐消散。回到卷轴标记的地方，还能再次引它现身。"))
			return
		hunt_outside_since = null
		var/list/knight_watchers = list(owner.parent)
		knight_watchers |= knight.contributors
		if(knight.hunt_prey)
			knight_watchers += knight.hunt_prey
		for(var/mob/living/L in knight_watchers)
			if(L && L.client && L.stat != DEAD && hunt_inside(L))
				hunt_idle = world.time
				return
		if(world.time >= hunt_idle + CHRONO_HUNT_GRACE)
			reset_hunt_encounter()
			to_chat(owner.parent, span_warning("四下重归寂静，目标也隐去了踪迹。回到卷轴标记的地方，还能再次引它现身。"))
		return
	var/mob/living/simple_animal/hostile/rogue/chrono_interferer/foe = active
	if(QDELETED(foe) || foe.stat == DEAD)
		reset_hunt_encounter()
		return
	var/list/foes = list()
	if(side)
		var/missing = FALSE
		for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in hunt_group)
			if(QDELETED(F))
				missing = TRUE
				continue
			if(F.stat == DEAD)
				continue
			foes += F
		if(missing)
			reset_hunt_encounter()
			to_chat(owner.parent, span_warning("一名目标失去踪迹，整组遭遇已重置。回到地标可再次引它现身。"))
			return
		if(hunt_expected && hunt_killed + length(foes) < hunt_expected)
			reset_hunt_encounter()
			to_chat(owner.parent, span_warning("目标失去踪迹，整组遭遇已重置。回到地标可再次引它现身。"))
			return
	if(!(foe in foes))
		foes = list(foe)
	if(!length(foes) || QDELETED(foe) || foe.stat == DEAD)
		reset_hunt_encounter()
		return
	// 击退或坠落后，留在地标旁的玩家不应让越界的目标永久占用遭遇。
	var/any_outside = FALSE
	for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in foes)
		if(!hunt_inside(F))
			any_outside = TRUE
			break
	if(any_outside)
		if(isnull(hunt_outside_since))
			hunt_outside_since = world.time
		else if(world.time >= hunt_outside_since + CHRONO_HUNT_GRACE)
			reset_hunt_encounter()
			to_chat(owner.parent, span_warning("目标已远离裂隙，形迹渐渐消散。回到卷轴标记的地方，还能再次引它现身。"))
		return
	hunt_outside_since = null
	// 以参战者所在的战场判定脱战，视线和路过的旁观者都不改变这场追缉。
	var/list/watchers = list(owner.parent)
	for(var/mob/living/simple_animal/hostile/rogue/chrono_interferer/F in foes)
		watchers |= F.contributors
		if(F.hunt_prey)
			watchers += F.hunt_prey
	for(var/mob/living/L in watchers)
		if(L && L.client && L.stat != DEAD && hunt_inside(L))
			hunt_idle = world.time
			return
	if(world.time >= hunt_idle + CHRONO_HUNT_GRACE)
		reset_hunt_encounter()
		to_chat(owner.parent, span_warning("四下重归寂静，目标也隐去了踪迹。回到卷轴标记的地方，还能再次引它现身。"))

/datum/component/chronomancy/proc/finish_hunt(mob/living/simple_animal/hostile/rogue/chrono_interferer/M)
	if(!M || QDELETED(M))
		return FALSE
	if(hunt_disabled)
		return FALSE
	if(M != main_case.hunt_foe)
		return FALSE
	if(hunt_stage >= 3 || M.chapter_num != hunt_stage + 1)
		return FALSE
	// 击退可能把目标推出边界，按参战者的位置判定结算。
	if(!main_case.hunt_center)
		return FALSE
	main_case.hunt_foe = null
	M.hunt_owner = null
	var/valid = FALSE
	var/list/qualified = list()
	for(var/mob/living/L in M.contributors)
		if(!L || QDELETED(L) || !isliving(L) || L.stat == DEAD)
			continue
		if(!L.client)
			continue
		if(!main_case.hunt_inside(L))
			continue
		var/datum/component/chronomancy/C = L.GetComponent(/datum/component/chronomancy)
		if(!C || QDELETED(C))
			continue
		if(C.hunt_disabled || world.time < C.chapter_opens)
			continue
		if(C.hunt_completed)
			continue
		if(C.hunt_stage + 1 != M.chapter_num)
			continue
		qualified += C
	for(var/datum/component/chronomancy/C in qualified)
		if(C.mark_hunt_completed())
			valid = TRUE
	if(!hunt_completed)
		to_chat(parent, span_warning("本次追缉未结案。请亲自参战，并在目标死亡时存活且位于地标同层[CHRONO_HUNT_RADIUS]格内。可在原地标重试。"))
	return valid
