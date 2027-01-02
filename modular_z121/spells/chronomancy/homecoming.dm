// 第四十八次归途：叛离者遗骸引出的独立隐藏支线，以及圣域行军饼与婚戒。
// 本文件只由 hunt_enemies.dm 引入，不占用监察委托或追缉地标。

GLOBAL_LIST_EMPTY(chrono_homecoming_quests)
GLOBAL_LIST_EMPTY(chrono_homeward_claims)

/proc/chrono_homecoming_safe_area(area/A)
	if(!istype(A, /area/rogue/outdoors))
		return FALSE
	if(istype(A, /area/rogue/outdoors/bog) || istype(A, /area/rogue/outdoors/bograt) || istype(A, /area/rogue/outdoors/bogsafe) || istype(A, /area/rogue/outdoors/dungeon1) || istype(A, /area/rogue/outdoors/mountains) || istype(A, /area/rogue/outdoors/banditcamp) || istype(A, /area/rogue/outdoors/caves) || istype(A, /area/rogue/outdoors/wretch))
		return FALSE
	switch(A.threat_region)
		if(THREAT_REGION_TERRORBOG, THREAT_REGION_ROCKHILL_BOG_NORTH, THREAT_REGION_ROCKHILL_BOG_WEST, THREAT_REGION_ROCKHILL_BOG_SOUTH, THREAT_REGION_ROCKHILL_BOG_SUNKMIRE)
			return FALSE
		if(THREAT_REGION_AZURE_BASIN, THREAT_REGION_AZURE_GROVE, THREAT_REGION_ROCKHILL_BASIN, THREAT_REGION_ROCKHILL_OUTER_GROVE, THREAT_REGION_ROCKHILL_WOODS_NORTH, THREAT_REGION_ROCKHILL_WOODS_SOUTH, THREAT_REGION_DESERT_NEAR, THREAT_REGION_ISLAND)
			return TRUE
	// 城镇与关道等无威胁分区的普通户外也算安全位置，其余危险分区仍排除。
	return isnull(A.threat_region) || A.threat_region == ""

/proc/chrono_homecoming_site_ok(turf/T)
	if(!T || !isturf(T))
		return FALSE
	if(!isopenturf(T) || T.density || isgroundlessturf(T))
		return FALSE
	if(!chrono_homecoming_safe_area(get_area(T)))
		return FALSE
	if(T.is_blocked_turf(exclude_mobs = TRUE))
		return FALSE
	return TRUE

/proc/chrono_homecoming_adjacent_spot(turf/center, list/used)
	if(!center)
		return null
	for(var/d in list(NORTH, EAST, SOUTH, WEST))
		var/turf/T = get_step(center, d)
		if(!T || T.z != center.z || !isopenturf(T) || T.density || isgroundlessturf(T))
			continue
		if(used && (T in used))
			continue
		return T
	return center

/proc/chrono_homecoming_carrier(atom/movable/A)
	if(!A)
		return null
	var/atom/loc_atom = A.loc
	while(loc_atom && !isturf(loc_atom))
		if(isliving(loc_atom))
			return loc_atom
		loc_atom = loc_atom.loc
	return null

/proc/chrono_homecoming_wearing_weathered(mob/living/L)
	if(!ishuman(L))
		return FALSE
	var/mob/living/carbon/human/H = L
	if(istype(H.cloak, /obj/item/clothing/cloak/zero_sanctum/weathered))
		return TRUE
	if(istype(H.wear_mask, /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered))
		return TRUE
	if(istype(H.head, /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/weathered))
		return TRUE
	return FALSE

/proc/chrono_homeward_round_tag()
	var/tag = GLOB.rogue_round_id || GLOB.round_id || "round"
	if(SSticker)
		tag = "[tag]_[SSticker.round_start_time]"
	return tag

/datum/chrono_homecoming
	var/datum/weakref/owner_ref
	var/datum/weakref/scroll_ref
	var/datum/weakref/portrait_ref
	var/datum/weakref/reward_recipient_ref
	var/reward_ckey
	var/datum/weakref/deliverer_ref
	var/turf/meeting_spot
	var/site_selected = FALSE
	var/revealed = FALSE
	var/delivering = FALSE
	var/completed = FALSE
	var/aborted = FALSE
	var/cleaned = FALSE
	var/notches = 47
	var/abort_reason
	var/list/ghosts = list()
	var/list/ghosts_by_role = list()
	var/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/father
	var/list/intro_timers = list()
	var/list/ending_timers = list()

/datum/chrono_homecoming/New(mob/living/creator)
	if(creator)
		owner_ref = WEAKREF(creator)
	..()
	GLOB.chrono_homecoming_quests += src
	START_PROCESSING(SSprocessing, src)

/datum/chrono_homecoming/Destroy()
	if(cleaned)
		return ..()
	cleaned = TRUE
	GLOB.chrono_homecoming_quests -= src
	cancel_intro_timers()
	cancel_ending_timers()
	cleanup_actors()
	var/obj/item/faded_writ/W = scroll_ref?.resolve()
	if(W && !QDELETED(W) && W.quest == src)
		W.quest = null
		W.close_window()
	var/obj/item/torn_portrait/P = portrait_ref?.resolve()
	if(P && !QDELETED(P) && P.quest == src)
		P.quest = null
	owner_ref = null
	scroll_ref = null
	portrait_ref = null
	reward_recipient_ref = null
	deliverer_ref = null
	meeting_spot = null
	ghosts.Cut()
	ghosts_by_role.Cut()
	return ..()

/datum/chrono_homecoming/proc/attach_items(obj/item/torn_portrait/P, obj/item/faded_writ/W)
	if(P)
		P.bind_quest(src)
		portrait_ref = WEAKREF(P)
	if(W)
		W.bind_quest(src)
		scroll_ref = WEAKREF(W)

/datum/chrono_homecoming/proc/get_scroll()
	var/obj/item/faded_writ/W = scroll_ref?.resolve()
	if(!W || QDELETED(W))
		return null
	return W

/datum/chrono_homecoming/proc/get_portrait()
	var/obj/item/torn_portrait/P = portrait_ref?.resolve()
	if(!P || QDELETED(P))
		return null
	return P

/datum/chrono_homecoming/proc/get_holder()
	var/mob/living/locked = reward_recipient_ref?.resolve()
	if(locked && !QDELETED(locked))
		return locked
	var/obj/item/faded_writ/W = get_scroll()
	if(W)
		var/mob/living/M = chrono_homecoming_carrier(W)
		if(M && !QDELETED(M))
			return M
	var/mob/living/O = owner_ref?.resolve()
	if(O && !QDELETED(O))
		return O
	return null

/datum/chrono_homecoming/proc/is_participant(mob/living/H)
	if(!H || QDELETED(H))
		return FALSE
	if(owner_ref?.resolve() == H)
		return TRUE
	var/obj/item/faded_writ/W = get_scroll()
	if(W && chrono_homecoming_carrier(W) == H)
		return TRUE
	var/obj/item/torn_portrait/P = get_portrait()
	if(P && chrono_homecoming_carrier(P) == H)
		return TRUE
	return FALSE

/datum/chrono_homecoming/proc/ensure_site(mob/living/carbon/human/H)
	if(site_selected && meeting_spot)
		return TRUE
	if(completed || aborted || cleaned || !H)
		return FALSE
	var/turf/chosen = select_meeting_site(H)
	if(!chosen)
		return FALSE
	meeting_spot = chosen
	site_selected = TRUE
	return TRUE

/datum/chrono_homecoming/proc/select_meeting_site(mob/living/carbon/human/H)
	var/turf/start = get_turf(H)
	if(!start)
		return null
	// 从阅读者所在层向外走一遍可通行地面，优先选出真正能走到的安全户外位置。
	var/list/frontier = list(start)
	var/list/visited = list()
	visited[start] = TRUE
	var/head = 1
	var/list/near_found = list()
	var/list/far_found = list()
	while(head <= length(frontier) && length(visited) < 6000)
		var/turf/cur = frontier[head]
		head++
		if(chrono_homecoming_site_ok(cur))
			if(get_dist(start, cur) >= 8)
				far_found += cur
			else
				near_found += cur
		if(get_dist(start, cur) >= 80)
			continue
		for(var/d in GLOB.cardinals)
			var/turf/nb = get_step(cur, d)
			if(!nb || nb.z != start.z || visited[nb])
				continue
			if(!isopenturf(nb) || nb.density || isgroundlessturf(nb))
				continue
			visited[nb] = TRUE
			frontier += nb
			if(length(visited) >= 6000)
				break
	if(length(far_found))
		return pick(far_found)
	if(length(near_found))
		return pick(near_found)
	// 门扉或地形阻断步行枚举时，退回到同层安全区域里的最近一处可站立空地。
	var/turf/best
	var/best_dist = INFINITY
	for(var/area/A in GLOB.areas)
		if(!chrono_homecoming_safe_area(A))
			continue
		for(var/turf/T in A)
			if(T.z != start.z)
				continue
			if(!chrono_homecoming_site_ok(T))
				continue
			var/d = get_dist(start, T)
			if(d < best_dist)
				best_dist = d
				best = T
	return best

/datum/chrono_homecoming/proc/track_data(mob/living/H)
	var/list/data = list(
		"available" = FALSE,
		"direction" = "未知",
		"distance" = 0,
		"z_hint" = "未知楼层",
		"location" = "",
		"text" = "尚未选定归处"
	)
	if(!meeting_spot)
		return data
	data["available"] = TRUE
	var/area/A = get_area(meeting_spot)
	data["location"] = A ? A.name : ""
	var/turf/UT = H ? get_turf(H) : null
	if(!UT)
		data["direction"] = "位置不明"
		data["z_hint"] = "位置不明"
		data["text"] = "方位：位置不明　距离：未知　楼层：未知"
		return data
	var/z_diff = meeting_spot.z - UT.z
	if(z_diff > 0)
		data["z_hint"] = "你上方 [z_diff] 层"
	else if(z_diff < 0)
		data["z_hint"] = "你下方 [abs(z_diff)] 层"
	else
		data["z_hint"] = "本层"
	var/dx = meeting_spot.x - UT.x
	var/dy = meeting_spot.y - UT.y
	var/distance = max(abs(dx), abs(dy))
	var/dir_text = (dx == 0 && dy == 0) ? null : get_precise_direction_between(UT, meeting_spot)
	var/direction = dir_text ? get_direction_display(dir_text) : "正此处"
	data["distance"] = distance
	data["direction"] = direction
	data["text"] = "方位：[direction]　距离：[distance] 格　楼层：[data["z_hint"]]"
	return data

/datum/chrono_homecoming/process()
	if(cleaned || completed || aborted)
		return PROCESS_KILL
	if(!site_selected || !meeting_spot)
		return
	if(QDELETED(meeting_spot))
		abort_quest("选定的归处已经消失。")
		return PROCESS_KILL
	if(!revealed)
		var/mob/living/trigger = find_nearby_participant()
		if(trigger)
			reveal_ghosts(trigger)
		return
	if(delivering)
		return
	var/obj/item/torn_portrait/P = get_portrait()
	if(!P)
		abort_quest("残破的画像已经遗失。")
		return PROCESS_KILL
	if(length(ghosts) < 3)
		abort_quest("等候的身影散去了。")
		return PROCESS_KILL
	if(isturf(P.loc))
		check_ground_portrait(P)

/datum/chrono_homecoming/proc/find_nearby_participant()
	if(!meeting_spot)
		return null
	for(var/mob/living/H in range(7, meeting_spot))
		if(!H || QDELETED(H) || H.z != meeting_spot.z || H.stat == DEAD)
			continue
		if(!H.client)
			continue
		if(is_participant(H))
			return H
	return null

/datum/chrono_homecoming/proc/cancel_intro_timers()
	for(var/id in intro_timers)
		deltimer(id)
	intro_timers.Cut()

/datum/chrono_homecoming/proc/cancel_ending_timers()
	for(var/id in ending_timers)
		deltimer(id)
	ending_timers.Cut()

/datum/chrono_homecoming/proc/schedule_intro_line(delay, role, words)
	var/id = addtimer(CALLBACK(src, PROC_REF(play_line), role, words), delay, TIMER_STOPPABLE)
	intro_timers += id

/datum/chrono_homecoming/proc/schedule_ending_step(delay, step)
	var/id = addtimer(CALLBACK(src, PROC_REF(run_sequence_step), step), delay, TIMER_STOPPABLE)
	ending_timers += id

/datum/chrono_homecoming/proc/play_line(role, words)
	if(cleaned || completed || aborted || !revealed)
		return
	var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G = ghosts_by_role[role]
	if(!G || QDELETED(G))
		return
	G.say_line(words)

/datum/chrono_homecoming/proc/reveal_ghosts(mob/living/trigger)
	if(revealed || cleaned || completed || aborted || !meeting_spot)
		return
	if(!trigger || QDELETED(trigger))
		return
	revealed = TRUE
	var/list/used = list()
	var/turf/mother_turf = meeting_spot
	used += mother_turf
	var/turf/elder_turf = chrono_homecoming_adjacent_spot(meeting_spot, used)
	if(elder_turf)
		used += elder_turf
	var/turf/younger_turf = chrono_homecoming_adjacent_spot(meeting_spot, used)
	if(!elder_turf)
		elder_turf = meeting_spot
	if(!younger_turf)
		younger_turf = meeting_spot
	var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/mother/M = new /mob/living/simple_animal/rogue/chrono_homecoming_ghost/mother(mother_turf)
	var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/elder/E = new /mob/living/simple_animal/rogue/chrono_homecoming_ghost/elder(elder_turf)
	var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/younger/Y = new /mob/living/simple_animal/rogue/chrono_homecoming_ghost/younger(younger_turf)
	for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in list(M, E, Y))
		if(QDELETED(G))
			continue
		G.quest = src
		G.dir = get_cardinal_dir(G, trigger)
		if(get_turf(G) == mother_turf && G != M)
			G.pixel_x = (G == E ? -10 : 10)
			G.pixel_y = (G == E ? 4 : -4)
		ghosts += G
		ghosts_by_role[G.role] = G
	if(length(ghosts) < 3)
		abort_quest("等候的身影未能完整显形。")
		return
	var/weathered = chrono_homecoming_wearing_weathered(trigger)
	if(!weathered)
		for(var/mob/living/carbon/human/H in range(7, meeting_spot))
			if(H && !QDELETED(H) && chrono_homecoming_wearing_weathered(H))
				weathered = TRUE
				break
	play_line("mother", "……是你吗？")
	schedule_intro_line(0.5 SECONDS, "elder", "娘，他穿着和爹一样的衣服。")
	schedule_intro_line(1 SECONDS, "mother", "不，孩子。那不是他。")
	if(weathered)
		schedule_intro_line(1.5 SECONDS, "mother", "那件衣服……是我替他缝好的。")
	var/obj/item/torn_portrait/P = get_portrait()
	if(P && isturf(P.loc))
		check_ground_portrait(P)

/datum/chrono_homecoming/proc/portrait_reaches_ghost(obj/item/torn_portrait/P, mob/living/simple_animal/rogue/chrono_homecoming_ghost/G)
	if(!P || QDELETED(P) || !G || QDELETED(G))
		return FALSE
	if(G.quest != src || !(G in ghosts))
		return FALSE
	var/turf/PT = get_turf(P)
	var/turf/GT = get_turf(G)
	if(!PT || !GT || PT.z != GT.z)
		return FALSE
	return get_dist(PT, GT) <= 1

/datum/chrono_homecoming/proc/check_ground_portrait(obj/item/torn_portrait/P)
	if(!P || QDELETED(P) || P.quest != src || !isturf(P.loc))
		return FALSE
	if(cleaned || completed || aborted || delivering || !revealed)
		return FALSE
	for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in ghosts)
		if(!QDELETED(G) && portrait_reaches_ghost(P, G))
			return try_deliver_portrait(null, P, G)
	return FALSE

/datum/chrono_homecoming/proc/try_deliver_portrait(mob/living/giver, obj/item/torn_portrait/P, mob/living/simple_animal/rogue/chrono_homecoming_ghost/target_ghost = null)
	if(cleaned || completed || aborted || delivering)
		return FALSE
	if(!revealed || !length(ghosts))
		return FALSE
	if(!P || QDELETED(P) || P.quest != src)
		return FALSE
	if(giver)
		if(QDELETED(giver) || giver.stat != CONSCIOUS)
			return FALSE
		if(!giver.is_holding(P))
			return FALSE
		if(!target_ghost || !(target_ghost in ghosts) || !portrait_reaches_ghost(P, target_ghost))
			return FALSE
	else
		if(!isturf(P.loc))
			return FALSE
		if(!target_ghost || !(target_ghost in ghosts) || !portrait_reaches_ghost(P, target_ghost))
			target_ghost = null
			for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in ghosts)
				if(!QDELETED(G) && portrait_reaches_ghost(P, G))
					target_ghost = G
					break
		if(!target_ghost || !portrait_reaches_ghost(P, target_ghost))
			return FALSE
	var/mob/living/holder = get_holder()
	if(!holder || QDELETED(holder) || !holder.ckey)
		var/mob/living/notify = giver && !QDELETED(giver) ? giver : holder
		if(notify && !QDELETED(notify))
			to_chat(notify, span_warning("持卷人此刻无法确认归途名册，请稍后再交付画像。"))
		return FALSE
	delivering = TRUE
	reward_recipient_ref = WEAKREF(holder)
	reward_ckey = holder.ckey
	deliverer_ref = giver ? WEAKREF(giver) : null
	cancel_intro_timers()
	// 先锁定持卷人并回收卷轴，再开始十四秒演出；后续步骤不得再依赖卷轴。
	var/obj/item/faded_writ/W = get_scroll()
	scroll_ref = null
	if(W)
		W.quest = null
		W.close_window()
		qdel(W)
	notches = 48
	if(!QDELETED(P))
		P.quest = null
		qdel(P)
	portrait_ref = null
	if(holder && !QDELETED(holder))
		to_chat(holder, span_big("磨损的卷轴背面浮现出第四十八道刻痕，卷轴随即化灰散落。"))
	run_sequence_step("mother_1")
	schedule_ending_step(1 SECONDS, "younger_1")
	schedule_ending_step(2 SECONDS, "mother_2")
	schedule_ending_step(2.6 SECONDS, "spawn_father")
	schedule_ending_step(3.1 SECONDS, "father_1")
	schedule_ending_step(4.4 SECONDS, "mother_3")
	schedule_ending_step(5.2 SECONDS, "complete")
	return TRUE

/datum/chrono_homecoming/proc/run_sequence_step(step)
	if(cleaned || aborted)
		return
	if(step == "cleanup_actors")
		cleanup_actors()
		return
	if(completed || !delivering)
		return
	switch(step)
		if("mother_1")
			play_line("mother", "原来他一直带着它。")
		if("younger_1")
			play_line("younger", "可是，爹还没有画上去呢。")
		if("mother_2")
			play_line("mother", "嗯……现在可以了。")
		if("spawn_father")
			spawn_father()
		if("father_1")
			if(!father || QDELETED(father))
				abort_quest("归来的身影未能显形。")
				return
			father.say_line("抱歉，让你们等了这么久。")
		if("mother_3")
			play_line("mother", "欢迎回家。")
		if("complete")
			finish_completion()

/datum/chrono_homecoming/proc/spawn_father()
	if(cleaned || aborted || completed || !meeting_spot)
		return
	if(father && !QDELETED(father))
		return
	var/list/used = list()
	for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in ghosts)
		if(!QDELETED(G) && isturf(G.loc))
			used += get_turf(G)
	var/turf/T = chrono_homecoming_adjacent_spot(meeting_spot, used)
	if(!T)
		T = meeting_spot
	var/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/F = new(T)
	F.prepare_appearance()
	F.quest = src
	var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/mother/M = ghosts_by_role["mother"]
	if(M && !QDELETED(M))
		F.dir = get_cardinal_dir(F, M)
	father = F

/datum/chrono_homecoming/proc/award_homeward_ring()
	var/claim_ckey = reward_ckey
	if(!claim_ckey)
		return
	var/round_tag = chrono_homeward_round_tag()
	var/mob/living/H = reward_recipient_ref?.resolve()
	var/original_body = H && !QDELETED(H) && (!H.ckey || H.ckey == claim_ckey)
	if(GLOB.chrono_homeward_claims[claim_ckey] == round_tag)
		if(original_body)
			to_chat(H, span_notice("这一世，婚戒「归途」已经交到过你手中。"))
		return
	var/turf/T
	if(original_body)
		T = get_turf(H)
	if(!T && meeting_spot && !QDELETED(meeting_spot))
		T = get_turf(meeting_spot)
	if(!T)
		return
	var/obj/item/clothing/ring/homeward/R = new(T)
	if(!R || QDELETED(R))
		return
	if(original_body && get_turf(H) == T)
		H.put_in_hands(R)
	GLOB.chrono_homeward_claims[claim_ckey] = round_tag
	if(original_body)
		to_chat(H, span_big("婚戒「归途」交到了你手中。"))

/datum/chrono_homecoming/proc/finish_completion()
	if(cleaned || completed || aborted)
		return
	if(!delivering)
		return
	completed = TRUE
	delivering = FALSE
	notches = 48
	GLOB.chrono_homecoming_quests -= src
	award_homeward_ring()
	var/faded_any = FALSE
	for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in ghosts)
		if(QDELETED(G))
			continue
		animate(G, alpha = 0, time = 0.8 SECONDS)
		faded_any = TRUE
	if(father && !QDELETED(father))
		animate(father, alpha = 0, time = 0.8 SECONDS)
		faded_any = TRUE
	if(faded_any)
		schedule_ending_step(0.9 SECONDS, "cleanup_actors")
	else
		cleanup_actors()

/datum/chrono_homecoming/proc/cleanup_actors()
	for(var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G in ghosts.Copy())
		ghosts -= G
		if(!QDELETED(G))
			G.quest = null
			qdel(G)
	ghosts.Cut()
	ghosts_by_role.Cut()
	if(father)
		var/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/F = father
		father = null
		if(!QDELETED(F))
			F.quest = null
			qdel(F)

/datum/chrono_homecoming/proc/abort_quest(reason)
	if(cleaned || completed || aborted)
		return
	aborted = TRUE
	delivering = FALSE
	abort_reason = reason
	cancel_intro_timers()
	cancel_ending_timers()
	GLOB.chrono_homecoming_quests -= src
	cleanup_actors()
	var/obj/item/faded_writ/W = get_scroll()
	if(W)
		W.refresh_view(TRUE)
	var/mob/living/H = get_holder()
	if(H && !QDELETED(H))
		to_chat(H, span_warning("归途中断：[reason]"))

/datum/chrono_homecoming/proc/on_scroll_destroyed(obj/item/faded_writ/W)
	scroll_ref = null
	// 已锁定持卷人并进入演出后，卷轴回收不再中断归途；其他时点仍正常失败并提示。
	if(cleaned || completed || aborted || delivering)
		return
	abort_quest("磨损的时空追缉卷轴已经毁去。")

/datum/chrono_homecoming/proc/on_portrait_destroyed(obj/item/torn_portrait/P)
	portrait_ref = null
	if(cleaned || completed || aborted || delivering)
		return
	abort_quest("残破的画像已经毁去。")

/datum/chrono_homecoming/proc/handle_ghost_destroyed(mob/living/simple_animal/rogue/chrono_homecoming_ghost/G)
	ghosts -= G
	if(ghosts_by_role[G.role] == G)
		ghosts_by_role -= G.role
	if(cleaned || completed || aborted)
		return
	abort_quest("等候的身影散去了。")

/datum/chrono_homecoming/proc/handle_father_destroyed(mob/living/carbon/human/species/human/northern/chrono_homecoming_father/F)
	if(father == F)
		father = null
	if(cleaned || completed || aborted)
		return
	abort_quest("归来的身影散去了。")

/obj/item/torn_portrait
	name = "残破的画像"
	desc = "一张被岁月磨得发脆的画像。画上有一个女人和两个孩子，站在一栋木屋前；父亲的位置空着，纸边留着反复描补的痕迹。"
	icon = 'modular_z121/spells/chronomancy/icons/provisions_relics.dmi'
	icon_state = "torn_portrait"
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FIRE_PROOF | ACID_PROOF
	max_integrity = 300
	var/datum/chrono_homecoming/quest
	var/delivered = FALSE
	var/datum/weakref/last_dropper_ref

/obj/item/torn_portrait/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSprocessing, src)

/obj/item/torn_portrait/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	var/datum/chrono_homecoming/Q = quest
	quest = null
	if(Q && !QDELETED(Q))
		Q.on_portrait_destroyed(src)
	return ..()

/obj/item/torn_portrait/proc/bind_quest(datum/chrono_homecoming/Q)
	quest = Q

/obj/item/torn_portrait/process()
	if(!quest || QDELETED(quest))
		return PROCESS_KILL
	if(quest.completed || quest.aborted)
		return PROCESS_KILL
	if(isturf(loc))
		quest.check_ground_portrait(src)

/obj/item/torn_portrait/dropped(mob/user, silent = FALSE)
	. = ..()
	last_dropper_ref = user ? WEAKREF(user) : null
	if(quest && !QDELETED(quest) && isturf(loc))
		quest.check_ground_portrait(src)

/obj/item/torn_portrait/afterattack(atom/target, mob/living/user, proximity_flag, params)
	if(!proximity_flag)
		return
	if(istype(target, /mob/living/simple_animal/rogue/chrono_homecoming_ghost))
		var/mob/living/simple_animal/rogue/chrono_homecoming_ghost/G = target
		G.try_receive_portrait(user, src)

/obj/item/torn_portrait/examine(mob/user)
	. = ..()
	if(!quest || quest.completed)
		return
	if(quest.aborted)
		. += span_warning("画像上的墨迹已经黯淡，再也找不到该交给谁。")
	else
		. += span_notice("手持画像左键或右键点击等候的幽魂，或把它放在幽魂脚边及相邻一格，即可交付。")

/obj/item/faded_writ
	name = "磨损的时空追缉卷轴"
	desc = "一卷被摩挲得发毛的旧追缉卷轴。封蜡早已磨尽，纸背刻着四十七道短痕；正面是圣域追缉文书的残页，字里行间却只剩一个想回家的人。"
	icon = 'modular_z121/spells/chronomancy/icons/provisions_relics.dmi'
	icon_state = "faded_writ"
	w_class = WEIGHT_CLASS_TINY
	resistance_flags = FIRE_PROOF | LAVA_PROOF | INDESTRUCTIBLE | UNACIDABLE
	max_integrity = 1000
	var/datum/chrono_homecoming/quest
	var/opened = FALSE
	var/browser_open = FALSE
	var/datum/weakref/viewer_ref
	var/window_id
	var/last_page_sig = ""

/obj/item/faded_writ/Initialize(mapload)
	. = ..()
	window_id = "chrono_homecoming_[REF(src)]"
	update_icon_state()
	START_PROCESSING(SSprocessing, src)

/obj/item/faded_writ/update_icon_state()
	icon_state = opened ? "faded_writ_open" : "faded_writ"

/obj/item/faded_writ/proc/bind_quest(datum/chrono_homecoming/Q)
	quest = Q

/obj/item/faded_writ/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	close_window()
	var/datum/chrono_homecoming/Q = quest
	quest = null
	if(Q && !QDELETED(Q))
		Q.on_scroll_destroyed(src)
	return ..()

/obj/item/faded_writ/proc/close_window()
	var/mob/living/M = viewer_ref?.resolve()
	if(M && !QDELETED(M) && M.client)
		M << browse(null, "window=[window_id]")
	browser_open = FALSE
	viewer_ref = null

/obj/item/faded_writ/proc/open_browser(mob/living/M)
	if(!M || QDELETED(M) || !M.client)
		return
	if(!window_id)
		window_id = "chrono_homecoming_[REF(src)]"
	viewer_ref = WEAKREF(M)
	browser_open = TRUE
	opened = TRUE
	update_icon_state()
	last_page_sig = ""
	push_page(TRUE)

/obj/item/faded_writ/proc/refresh_view(force = TRUE)
	if(!browser_open)
		return
	push_page(force)

/obj/item/faded_writ/proc/page_signature(mob/living/M)
	if(!quest)
		return "noquest|[opened]"
	var/list/TD = quest.track_data(M)
	return "[quest.completed]|[quest.aborted]|[quest.revealed]|[quest.delivering]|[quest.notches]|[quest.site_selected]|[TD["text"]]|[quest.abort_reason]"

/obj/item/faded_writ/proc/push_page(force = FALSE)
	if(!browser_open)
		return
	var/mob/living/M = viewer_ref?.resolve()
	if(!M || QDELETED(M) || !M.client)
		browser_open = FALSE
		viewer_ref = null
		return
	if(!quest || QDELETED(quest))
		close_window()
		return
	var/sig = page_signature(M)
	if(!force && sig == last_page_sig)
		return
	last_page_sig = sig
	var/html = build_page(M)
	M << browse(html, "window=[window_id];size=640x700;can_close=1;can_minimize=1;can_maximize=0;can_resize=1;titlebar=1;border=0")
	onclose(M, window_id, src)

/obj/item/faded_writ/proc/build_page(mob/living/M)
	var/datum/chrono_homecoming/Q = quest
	var/list/TD = list()
	if(Q && M)
		TD = Q.track_data(M)
	var/list/parts = list()
	parts += "<!DOCTYPE html><html><head><meta charset='utf-8'><title>磨损的时空追缉卷轴</title>"
	parts += {"<style>body{margin:0;padding:18px;background:#d8c39a;color:#2d2115;font-family:Georgia,'Times New Roman','Noto Serif SC',serif;} .sheet{max-width:580px;margin:0 auto;padding:26px 30px 34px;background:#f7ecd4;border:1px solid #9f8358;box-shadow:0 0 0 6px #e8d5ae,0 8px 24px rgba(40,25,10,.35);} h1{font-size:24px;letter-spacing:4px;text-align:center;margin:0 0 4px;} h2{font-size:16px;letter-spacing:2px;margin:20px 0 8px;border-bottom:1px solid #b59c70;padding-bottom:4px;} .sub{text-align:center;color:#6d5a3e;font-size:13px;letter-spacing:2px;} .rec{margin:6px 0;line-height:1.7;} .rec b{color:#7a2e22;} .track{margin:8px 0;line-height:1.9;font-size:15px;} .note{margin-top:10px;color:#5d4a30;font-size:13px;line-height:1.7;} .notch{margin-top:10px;font-family:monospace;font-size:13px;letter-spacing:2px;color:#6b3a20;word-break:break-all;} .epi{margin-top:12px;padding:10px 12px;border-left:3px solid #8c3b2b;background:#f0e1c0;line-height:1.8;color:#3a2416;} .stamp{margin-top:14px;color:#7a2e22;font-size:13px;text-align:center;letter-spacing:2px;}</style></head><body><div class='sheet'>"}
	parts += "<h1>第四十八次归途</h1><div class='sub'>磨损的时空追缉卷轴</div>"
	parts += "<h2>尝试回家的记录</h2>"
	parts += "<div class='rec'><b>第1次尝试回家</b>　圣域的人告诉我，等事情结束，他们会送我回去。我信了。</div>"
	parts += "<div class='rec'><b>第19次尝试回家</b>　我找到了那间屋子。屋顶已经塌了，门前的树比我记忆中高出许多。我来晚了六十三年。</div>"
	parts += "<div class='rec'><b>第36次尝试回家</b>　这一次我回来得太早了。她还不认识我。</div>"
	parts += "<div class='rec'><b>第47次尝试回家</b>　监察院已经发现了我。如果有人找到这张卷轴，请替我把画像带给他们。我答应过孩子们，下一次回来，就会把画补完。</div>"
	parts += "<h2>归处感应</h2>"
	if(!Q)
		parts += "<div class='track'>卷轴已经失去回应。</div>"
	else if(!Q.site_selected || !Q.meeting_spot)
		parts += "<div class='track'>尚未选定归处。</div>"
	else
		parts += "<div class='track'>方位：[TD["direction"]]　距离：[TD["distance"]] 格　楼层：[TD["z_hint"]]</div>"
		if(TD["location"])
			parts += "<div class='note'>归处所在：[TD["location"]]</div>"
	if(Q)
		if(Q.completed)
			parts += "<h2>卷轴背面</h2>"
			var/marks = ""
			for(var/i = 1 to 48)
				marks += "|"
			parts += "<div class='notch'>[marks]</div>"
			parts += "<div class='note'>第48道刻痕（第四十八次归途）深深落在纸背上。</div>"
			parts += "<div class='epi'>卷轴背面多出第四十八道刻痕，墨迹在刻痕旁写下结语：「第四十八次归途，这一次，他终于回到了家。」</div>"
		else if(Q.aborted)
			var/reason = Q.abort_reason || "卷轴不再回应"
			parts += "<div class='note'>这段归途已经中断：[reason]</div>"
		else if(Q.delivering)
			parts += "<div class='note'>画像已经交到了他们手中，归处正响起最后的话语……</div>"
		else if(Q.revealed)
			parts += "<div class='note'>三名身影已在归处显形。手持画像点击任一幽魂，或将画像放在他们脚边、相邻一格，即可交付。</div>"
		else
			parts += "<div class='note'>循着感应前往同层安全户外归处。靠近七格之内，卷轴会唤醒等候的人。</div>"
	parts += "<div class='stamp'>零点圣域 · 时序监察院 · 未归档残卷</div>"
	parts += "</div></body></html>"
	return jointext(parts, "\n")

/obj/item/faded_writ/process()
	if(!browser_open)
		return
	var/mob/living/M = viewer_ref?.resolve()
	if(!M || QDELETED(M) || !M.client)
		browser_open = FALSE
		viewer_ref = null
		return
	if(chrono_homecoming_carrier(src) != M)
		close_window()
		opened = FALSE
		update_icon_state()
		return
	push_page(FALSE)

/obj/item/faded_writ/attack_self(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(H.stat != CONSCIOUS)
		to_chat(H, span_warning("你无法在无意识状态下展开卷轴。"))
		return
	if(!H.is_holding(src))
		to_chat(H, span_warning("你需要将磨损的卷轴握在手中才能展开。"))
		return
	if(!quest || QDELETED(quest))
		to_chat(H, span_warning("这卷旧纸已经不再回应任何人了。"))
		return
	if(!quest.site_selected && !quest.completed && !quest.aborted)
		if(!quest.ensure_site(H))
			to_chat(H, span_warning("卷轴在指尖轻轻颤动，却找不到同层安全的户外归处。"))
			return
	if(!opened)
		H.playsound_local(H, 'sound/items/book_page.ogg', 20, TRUE)
	open_browser(H)

/obj/item/faded_writ/rmb_self(mob/user)
	if(!opened && !browser_open)
		return
	close_window()
	opened = FALSE
	update_icon_state()
	to_chat(user, span_notice("你将磨损的时空追缉卷轴卷起合拢。"))

/obj/item/faded_writ/Topic(href, list/href_list)
	if(href_list["close"])
		var/mob/living/M = viewer_ref?.resolve()
		if(usr && M == usr)
			browser_open = FALSE
			viewer_ref = null
			opened = FALSE
			update_icon_state()
		return
	return ..()

/obj/item/faded_writ/examine(mob/user)
	. = ..()
	if(!quest)
		. += span_notice("这卷旧纸已经不再回应任何人了。")
		return
	if(quest.completed)
		. += span_notice("卷轴背面刻着第四十八道刻痕，旁边多出一行结语。")
	else if(quest.aborted)
		var/reason = quest.abort_reason || "卷轴不再回应"
		. += span_warning("这段归途已经中断：[reason]")
	else
		. += span_notice("手持使用即可展开阅读。")

/mob/living/simple_animal/rogue/chrono_homecoming_ghost
	name = "幽魂"
	desc = "一道等候在归处的淡薄身影。"
	icon = 'modular_z121/spells/chronomancy/icons/lost_family.dmi'
	icon_state = "mother"
	icon_living = "mother"
	icon_dead = "mother"
	faction = list("chrono_homecoming_ghost")
	mob_biotypes = MOB_UNDEAD|MOB_HUMANOID
	density = FALSE
	pass_flags = PASS_ALL
	status_flags = GODMODE
	atmos_requirements = list("min_oxy" = 0, "max_oxy" = 0, "min_tox" = 0, "max_tox" = 0, "min_co2" = 0, "max_co2" = 0, "min_n2" = 0, "max_n2" = 0)
	minbodytemp = 0
	maxbodytemp = INFINITY
	see_in_dark = 8
	mob_size = MOB_SIZE_HUMAN
	can_have_ai = FALSE
	AIStatus = AI_OFF
	wander = FALSE
	stop_automated_movement = TRUE
	anchored = TRUE
	alpha = 230
	var/datum/chrono_homecoming/quest
	var/role = "mother"

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/Initialize(mapload)
	. = ..()
	density = FALSE
	status_flags |= GODMODE
	pass_flags = PASS_ALL

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/Destroy()
	var/datum/chrono_homecoming/Q = quest
	quest = null
	if(Q && !QDELETED(Q))
		Q.handle_ghost_destroyed(src)
	return ..()

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/proc/say_line(words)
	if(QDELETED(src) || !loc || !words)
		return
	audible_message(span_notice("[name]轻声说：「[words]」"), runechat_message = words)

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/proc/try_receive_portrait(mob/living/user, obj/item/torn_portrait/P)
	if(!P || QDELETED(P))
		return FALSE
	if(!quest || P.quest != quest)
		if(user)
			to_chat(user, span_warning("这张画像并不属于这里。"))
		return FALSE
	if(!quest.portrait_reaches_ghost(P, src))
		return FALSE
	return quest.try_deliver_portrait(user, P, src)

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/CanPass(atom/movable/mover, turf/target)
	return TRUE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/CanAtmosPass(turf/T)
	return ATMOS_PASS_YES

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/torn_portrait))
		try_receive_portrait(user, I)
	return TRUE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/attack_hand(mob/user, params)
	if(user && isliving(user))
		var/mob/living/L = user
		for(var/obj/item/torn_portrait/P in L.held_items)
			if(try_receive_portrait(L, P))
				break
	return TRUE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/attack_right(mob/user, params)
	if(user && isliving(user))
		var/mob/living/L = user
		for(var/obj/item/torn_portrait/P in L.held_items)
			if(try_receive_portrait(L, P))
				break
	return TRUE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/attack_animal(mob/user)
	return TRUE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	return BULLET_ACT_FORCE_PIERCE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum, damage_flag = "blunt")
	return FALSE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/ex_act(severity, target, epicenter, devastation_range, heavy_impact_range, light_impact_range, flame_range)
	return

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/acid_act(acidpwr, acid_volume)
	return FALSE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/death(gibbed)
	return FALSE

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/mother
	name = "女人"
	desc = "站在木屋前的女人。她的轮廓被岁月磨得发白，眼里却还留着等候的神色。"
	icon_state = "mother"
	icon_living = "mother"
	icon_dead = "mother"
	role = "mother"

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/elder
	name = "孩子"
	desc = "稍大的孩子，仰着脸看向陌生的来客。"
	icon_state = "elder"
	icon_living = "elder"
	icon_dead = "elder"
	role = "elder"

/mob/living/simple_animal/rogue/chrono_homecoming_ghost/younger
	name = "小孩"
	desc = "年幼的孩子，安静地站在母亲和兄姐身旁。"
	icon_state = "younger"
	icon_living = "younger"
	icon_dead = "younger"
	role = "younger"

/datum/outfit/chrono_homecoming_father
	name = "归来的征召者"
	cloak = /obj/item/clothing/cloak/zero_sanctum/embroidered
	mask = /obj/item/clothing/head/roguetown/roguehood/zero_sanctum/embroidered
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather
	gloves = /obj/item/clothing/gloves/roguetown/leather
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father
	name = "归来的征召者"
	desc = "穿着未磨损的刺绣制服，双手空空的征召者身影。"
	gender = MALE
	faction = list("chrono_homecoming_ghost")
	mode = NPC_AI_OFF
	aggressive = FALSE
	wander = FALSE
	anchored = TRUE
	density = FALSE
	pass_flags = PASS_ALL
	status_flags = GODMODE
	alpha = 235
	var/datum/chrono_homecoming/quest

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/proc/prepare_appearance()
	if(QDELETED(src) || !dna)
		return
	real_name = "归来的征召者"
	name = real_name
	density = FALSE
	status_flags |= GODMODE
	pass_flags = PASS_ALL
	equipOutfit(/datum/outfit/chrono_homecoming_father, TRUE)
	regenerate_icons()

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/proc/say_line(words)
	if(QDELETED(src) || !loc || !words)
		return
	audible_message(span_notice("[name]轻声说：「[words]」"), runechat_message = words)

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/Destroy()
	var/datum/chrono_homecoming/Q = quest
	quest = null
	if(Q && !QDELETED(Q))
		Q.handle_father_destroyed(src)
	return ..()

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/CanPass(atom/movable/mover, turf/target)
	return TRUE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/CanAtmosPass(turf/T)
	return ATMOS_PASS_YES

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/attackby(obj/item/I, mob/user, params)
	return TRUE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/attack_hand(mob/user, params)
	return TRUE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/attack_right(mob/user, params)
	return TRUE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/attack_animal(mob/user)
	return TRUE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/bullet_act(obj/projectile/P, def_zone = BODY_ZONE_CHEST)
	return BULLET_ACT_FORCE_PIERCE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/hitby(atom/movable/AM, skipcatch, hitpush = TRUE, blocked = FALSE, datum/thrownthing/throwingdatum, damage_flag = "blunt")
	return FALSE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/ex_act(severity, target, epicenter, devastation_range, heavy_impact_range, light_impact_range, flame_range)
	return

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/acid_act(acidpwr, acid_volume, bodyzone_hit)
	return FALSE

/mob/living/carbon/human/species/human/northern/chrono_homecoming_father/death(gibbed, nocutscene = FALSE)
	return FALSE

/obj/item/clothing/ring/homeward
	name = "婚戒「归途」"
	desc = "一枚温润的婚戒，内圈刻着「归途」。佩戴在戒指栏时，悖论的自然恢复速度提高 25%。"
	icon = 'modular_z121/spells/chronomancy/icons/provisions_relics.dmi'
	icon_state = "homeward"
	slot_flags = ITEM_SLOT_RING
	sellprice = 0
	smeltresult = null

/obj/item/clothing/ring/homeward/build_worn_icon(default_layer = 0, default_icon_file = null, isinhands = FALSE, femaleuniform = NO_FEMALE_UNIFORM, override_state = null, female = FALSE, customi = null, sleeveindex, boobed_overlay = FALSE, icon/clip_mask = null)
	// 戒指层不传袖部索引。只替换穿戴状态，保留地面和物品栏的独立图标。
	if(!isinhands && default_layer == RING_LAYER && !override_state)
		override_state = female ? "g_ring_wedding_f" : "g_ring_wedding"
	return ..(default_layer, default_icon_file, isinhands, femaleuniform, override_state, female, customi, sleeveindex, boobed_overlay, clip_mask)

/obj/item/clothing/ring/homeward/examine(mob/user)
	. = ..()
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.wear_ring == src)
			. += span_notice("戒指贴着掌心，悖论的自然恢复正被它轻轻托住。")
		else
			. += span_notice("只有将它佩戴在戒指栏中，归途的安宁才会生效。")

/obj/item/reagent_containers/food/snacks/rogue/sanctum_ration
	name = "圣域行军饼「昨日的麦香」"
	desc = "圣域配给册里的一叠行军麦饼，硬实耐放，却始终带着刚出炉似的麦香。一叠五口，共十点营养；永远不会腐坏，每一口都像一份好点心。"
	icon = 'modular_z121/spells/chronomancy/icons/provisions_relics.dmi'
	icon_state = "ration5"
	w_class = WEIGHT_CLASS_TINY
	bitesize = 5
	list_reagents = list(/datum/reagent/consumable/nutriment = 10)
	faretype = FARE_NEUTRAL
	foodtype = GRAIN
	tastes = list("昨日的麦香" = 1)
	rotprocess = null
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/sanctum_ration/On_Consume(mob/living/eater)
	. = ..()
	switch(bitecount)
		if(1)
			icon_state = "ration4"
		if(2)
			icon_state = "ration3"
		if(3)
			icon_state = "ration2"
		if(4, 5)
			icon_state = "ration1"

/obj/effect/decal/remains/human/chrono_renegade/proc/mark_valid_kill(list/contributors, mob/living/owner_mob)
	valid_kill = TRUE
	eligible_ckeys.Cut()
	for(var/mob/living/L in contributors)
		if(!L || QDELETED(L) || !L.ckey)
			continue
		var/datum/component/chronomancy/C = L.GetComponent(/datum/component/chronomancy)
		if(!C || QDELETED(C) || C.hunt_disabled)
			continue
		if(C.hunt_stage == 2 && C.hunt_completed)
			eligible_ckeys |= L.ckey
	if(owner_mob && !QDELETED(owner_mob) && owner_mob.ckey)
		var/datum/component/chronomancy/OC = owner_mob.GetComponent(/datum/component/chronomancy)
		if(OC && !QDELETED(OC) && !OC.hunt_disabled && OC.hunt_stage == 2 && OC.hunt_completed)
			eligible_ckeys |= owner_mob.ckey

/obj/effect/decal/remains/human/chrono_renegade/proc/can_search_holder(mob/living/carbon/human/H)
	if(!valid_kill || !H || QDELETED(H) || !H.ckey)
		return FALSE
	if(!(H.ckey in eligible_ckeys))
		return FALSE
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || QDELETED(C) || C.hunt_disabled)
		return FALSE
	if(C.hunt_stage >= 3)
		return TRUE
	if(C.hunt_stage == 2 && C.hunt_completed)
		return TRUE
	return FALSE

/obj/effect/decal/remains/human/chrono_renegade/attack_hand(mob/living/user)
	if(!ishuman(user))
		return ..()
	var/mob/living/carbon/human/H = user
	if(searched)
		to_chat(H, span_notice("遗骸已经被翻找过了。"))
		return
	if(searching)
		return
	if(H.stat != CONSCIOUS)
		return
	if(H.get_active_held_item())
		to_chat(H, span_warning("你需要空出手来翻找遗骸。"))
		return
	searching = TRUE
	H.visible_message(span_warning("[H]开始翻找[src]。"), span_notice("我开始翻找[src]。"))
	var/finished = do_after(H, 3 SECONDS, needhand = TRUE, target = src)
	searching = FALSE
	if(!finished || QDELETED(src) || searched)
		return
	if(!can_search_holder(H))
		H.visible_message(span_warning("[H]在[src]里翻找了一阵，只拨出一些碎骨与灰烬。"), span_notice("我在[src]里翻找了一阵，只找到一些碎骨与灰烬。"))
		return
	searched = TRUE
	var/turf/T = get_turf(src)
	if(!T)
		return
	var/datum/chrono_homecoming/Q = new(H)
	var/obj/item/torn_portrait/P = new(T)
	var/obj/item/faded_writ/W = new(T)
	Q.attach_items(P, W)
	H.visible_message(span_notice("[H]从遗骸的衣襟里找到了残破的画像与磨损的时空追缉卷轴。"), span_notice("我从遗骸的衣襟里找到了残破的画像与磨损的时空追缉卷轴。"))
	playsound(T, 'sound/items/book_page.ogg', 30, TRUE)
	qdel(src)
