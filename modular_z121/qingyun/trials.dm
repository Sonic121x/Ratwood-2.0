/datum/qingyun_covenant
	var/trial_kind
	var/list/history = list()
	var/obj/effect/landmark/quest_spawner/site
	var/datum/weakref/first_resonance
	var/site_failure
	var/met_calamity = FALSE
	var/datum/qingyun_prologue/prologue
	var/turf/center
	var/obj/item/roguegem/qingyun_relic/relic
	var/mob/living/simple_animal/hostile/foe
	var/second_site = FALSE
	var/working = FALSE
	var/retreat_since = 0
	var/participated = FALSE
	var/list/combatants = list()

/datum/qingyun_covenant/proc/start_trial()
	if(trial_kind || stage >= 6)
		return
	if(stage == 5)
		trial_kind = "重对灭宗之兽"
	else
		var/list/kinds = list("爪牙追杀", "寻回遗物", "山河共鸣")
		if(stage < 3)
			kinds -= history
		else
			kinds -= history[length(history)]
		trial_kind = pick(kinds)
	history += trial_kind
	ensure_site()
	to_chat(master.current, span_notice("材料融入剑身，剑灵唤你完成「[trial_kind]」。打开交流面板可查看线索。"))

/datum/qingyun_covenant/proc/clear_encounter()
	QDEL_NULL(prologue)
	if(foe)
		UnregisterSignal(foe, list(COMSIG_LIVING_DEATH, COMSIG_ATOM_WAS_ATTACKED))
		foe.release_attack_relay()
		QDEL_NULL(foe)
	retreat_since = 0
	participated = FALSE
	combatants.Cut()
	STOP_PROCESSING(SSobj, src)

/datum/qingyun_covenant/proc/release_site()
	clear_encounter()
	QDEL_NULL(relic)
	if(site?.claimed_by?.resolve() == src)
		site.claimed_by = null
	site = null
	center = null

/datum/qingyun_covenant/proc/clear_trial()
	release_site()
	trial_kind = null
	second_site = FALSE
	first_resonance = null
	site_failure = null

/datum/qingyun_covenant/proc/has_trial_site()
	return !QDELETED(site) && site.claimed_by?.resolve() == src && isopenturf(center) && !center.density && site.z == center.z && get_area(site) == get_area(center) && get_dist(site, center) <= 7

/datum/qingyun_covenant/proc/has_relic()
	return !QDELETED(relic) && !!get_turf(relic)

/datum/qingyun_covenant/proc/ensure_site(obj/effect/landmark/quest_spawner/exclude)
	if(!trial_kind)
		return FALSE
	if(!has_trial_site())
		release_site()
		site_failure = null
		var/obj/effect/landmark/quest_spawner/first = first_resonance?.resolve()
		var/list/choices = list()
		var/list/remote = list()
		var/eligible = 0
		for(var/obj/effect/landmark/quest_spawner/mark as anything in GLOB.quest_landmarks_list)
			if(QDELETED(mark) || mark == first || mark == exclude)
				continue
			var/area/region = get_area(mark)
			if(!istype(region, /area/rogue/outdoors) || !region.threat_region)
				continue
			eligible++
			if(!mark.is_available_for_quest())
				continue
			if(stage >= 3 && (istype(mark, /obj/effect/landmark/quest_spawner/hard) || istype(mark, /obj/effect/landmark/quest_spawner/medium)))
				remote += mark
			else
				choices += mark
		if(!eligible)
			site_failure = exclude ? "原地标附近没有安全落脚点，暂时找不到其他地标。" : (second_site ? "这张地图缺少第二处可供共鸣的野外任务地标。" : "这张地图缺少试炼所需的野外任务地标。")
			return FALSE
		if(!length(choices) && !length(remote))
			site_failure = "野外任务地标暂被占用或尚未恢复，稍后可再感应。"
			return FALSE
		while(length(remote) || length(choices))
			var/obj/effect/landmark/quest_spawner/mark = length(remote) ? pick_n_take(remote) : pick_n_take(choices)
			var/turf/point = mark.get_safe_spawn_turf()
			if(!isopenturf(point) || point.is_blocked_turf(exclude_mobs = TRUE))
				continue
			site = mark
			center = point
			mark.claimed_by = WEAKREF(src)
			break
		if(!center)
			site_failure = "地标附近没有安全落脚点，稍后可再感应。"
			return FALSE
	if(trial_kind == "寻回遗物" && !has_relic())
		QDEL_NULL(relic)
		relic = new(center)
	return TRUE

/datum/qingyun_covenant/proc/in_arena(atom/point)
	var/turf/tile = get_turf(point)
	return center && tile && tile.z == center.z && get_area(tile) == get_area(center) && get_dist(tile, center) <= 9

/datum/qingyun_covenant/proc/trial_bearing(mob/living/user, turf/destination)
	var/turf/origin = get_turf(user)
	if(!origin || !destination)
		return "暂无法辨明方位"
	if(origin.z != destination.z)
		return "[destination.z > origin.z ? "上方" : "下方"] [abs(destination.z - origin.z)] 层"
	if(origin == destination)
		return "就在脚下 · 0 格"
	return "[get_direction_display(get_precise_direction_between(origin, destination))] · [get_dist(origin, destination)] 格"

/datum/qingyun_covenant/proc/trial_data(mob/living/user)
	var/armed = !!holds_blade(user)
	var/list/conditions = list(armed ? "已持青云剑" : "须手持青云剑")
	var/list/data = list("name" = trial_kind, "ready" = FALSE, "near" = FALSE, "action" = null, "progress" = null)
	if(trial_kind == "山河共鸣")
		data["progress"] = "地脉 [second_site ? 1 : 0] / [stage >= 3 ? 2 : 1]"
	var/valid = has_trial_site()
	if(!valid || (trial_kind == "寻回遗物" && !has_relic()))
		var/retry = valid || !!length(GLOB.quest_landmarks_list)
		data["lost"] = TRUE
		data["ready"] = retry && armed && !working
		data["action"] = retry ? "重新感应" : null
		if(valid)
			data["location"] = "试炼地标 · [get_area_name(center)]"
			data["bearing"] = trial_bearing(user, center)
			data["near"] = near_site(user)
			data["hint"] = "青云佩已遗失或失效。重新感应可让它在原地标重现。"
		else if(!retry)
			data["hint"] = "这张地图没有任务地标，暂时无法开始试炼。"
		else
			data["hint"] = site_failure || "原试炼地标已失效。重新感应可另寻地标。"
		data["condition"] = "[conditions[1]] · 已保留材料和试炼进度"
		return data
	var/near = near_site(user)
	var/turf/destination = center
	var/target_name = "试炼地标"
	var/can_act = near
	var/needs_site = TRUE
	var/hint
	var/button
	switch(trial_kind)
		if("爪牙追杀")
			button = QDELETED(foe) ? "引出追兵" : null
			hint = button ? "持剑接近地标三格内，循剑鸣引出追兵。" : "巨兽的爪牙已循气息而来，留在这片荒野击退它。"
		if("寻回遗物")
			var/holding_relic = user.is_holding(relic)
			var/carrying_relic = get(relic, /mob) == user
			conditions += holding_relic ? "已手执青云佩" : (carrying_relic ? "青云佩须拿在手中" : "尚未取得青云佩")
			hint = stage >= 3 ? "一手持剑、一手执佩，回地标三格内静候六息解封。" : "一手持剑、一手执佩，原地即可辨认。"
			button = "辨认青云佩"
			needs_site = stage >= 3
			can_act = holding_relic && (!needs_site || near)
			if(!carrying_relic)
				destination = get_turf(relic)
				target_name = "青云佩"
				if(!in_arena(relic))
					button = "召回青云佩"
					needs_site = TRUE
					can_act = near
					hint = "佩玉流落远方。也可持剑回到[get_area_name(center)]（[trial_bearing(user, center)]）的地标三格内召回。"
		if("山河共鸣")
			button = "与地脉共鸣"
			target_name = second_site ? "第二处地脉" : "地脉"
			hint = second_site ? "第一道剑痕已亮。持剑前往第二处地脉三格内共鸣。" : "到地标三格内，持剑静候地脉回应。"
		if("重对灭宗之兽")
			if(prologue)
				hint = "剑鸣已经传入云中。可在战场内调整站位，离开将中止邀战。"
			else
				button = QDELETED(foe) ? "向灭宗巨兽邀战" : null
				hint = button ? "可邀同伴同行。准备好后，在地标三格内持剑邀战。" : "巨兽已经降临。留在此地参战，同伴也能替你完成最后一击。"
	if(!button)
		conditions += in_arena(user) ? "身在战场" : "须回到战场"
	else if(needs_site)
		conditions += near ? "已到达地标" : "须进入地标所在区域三格内"
	data["location"] = "[target_name] · [get_area_name(destination)]"
	data["bearing"] = trial_bearing(user, destination)
	data["hint"] = hint
	data["condition"] = jointext(conditions, " · ")
	var/turf/here = get_turf(user)
	data["near"] = near || (destination != center && here?.z == destination.z && get_dist(here, destination) <= 3)
	data["action"] = button
	data["ready"] = !!button && armed && can_act && !working
	return data

/datum/qingyun_covenant/proc/near_site(mob/living/user)
	return in_arena(user) && get_dist(get_turf(user), center) <= 3

/datum/qingyun_covenant/proc/attempt_trial(mob/living/carbon/human/user)
	var/list/status = trial_data(user)
	if(!status["ready"] || status["lost"])
		return
	if(trial_kind == "寻回遗物" && !user.is_holding(relic))
		recall_item(relic, center)
		to_chat(user, span_notice("你循地脉呼唤，远去的青云佩重新显现在剑痕旁。"))
		return
	if(trial_kind == "爪牙追杀" || trial_kind == "重对灭宗之兽")
		if(QDELETED(foe))
			begin_encounter(user)
		return
	working = TRUE
	var/obj/effect/landmark/quest_spawner/original = site
	var/obj/item/roguegem/qingyun_relic/original_relic = relic
	var/completed = do_after(user, stage >= 3 ? 6 SECONDS : 2 SECONDS, target = user)
	working = FALSE
	if(!completed || !holds_blade(user) || !has_trial_site() || site != original)
		return
	if(trial_kind == "寻回遗物")
		if(has_relic() && relic == original_relic && user.is_holding(relic) && (stage < 3 || near_site(user)))
			breakthrough()
	else if(trial_kind == "山河共鸣" && near_site(user))
		if(stage >= 3 && !second_site)
			second_site = TRUE
			first_resonance = WEAKREF(original)
			release_site()
			ensure_site()
			to_chat(user, span_notice("第一道剑痕亮起。循面板中的新线索寻找第二处地脉。"))
		else
			breakthrough()

/datum/qingyun_covenant/proc/begin_encounter(mob/living/carbon/human/user)
	if(working || prologue || !QDELETED(foe))
		return
	var/list/tiles = list()
	for(var/turf/open/floor/tile in view(6, center))
		if(in_arena(tile) && get_dist(tile, user) >= 3 && !tile.is_blocked_turf())
			tiles += tile
	if(!length(tiles))
		to_chat(user, span_warning("此地无处落脚，剑灵正重新感应地脉。"))
		var/obj/effect/landmark/quest_spawner/old_site = site
		release_site()
		ensure_site(old_site)
		return
	var/turf/spawn_tile = pick(tiles)
	if(trial_kind == "重对灭宗之兽")
		working = TRUE
		prologue = new
		SStgui.close_uis(src)
		prologue.begin(src, user, spawn_tile)
		return
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/qingyun/hunter = new(spawn_tile)
	if(stage >= 3)
		hunter.maxHealth *= 2
		hunter.health = hunter.maxHealth
		hunter.melee_damage_lower += 6
		hunter.melee_damage_upper += 6
	hunter.ai_controller?.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, user)
	engage_foe(user, hunter)
	user.visible_message(span_danger("[user]拔剑长鸣，[foe]循声现身！"))

/datum/qingyun_covenant/proc/engage_foe(mob/living/carbon/human/user, mob/living/simple_animal/hostile/enemy)
	foe = enemy
	foe.GiveTarget(user)
	combatants |= user
	foe.request_attack_relay()
	RegisterSignal(foe, COMSIG_LIVING_DEATH, PROC_REF(on_foe_death))
	RegisterSignal(foe, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_strike))
	START_PROCESSING(SSobj, src)
	var/mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun/dragon = foe
	if(istype(dragon))
		met_calamity = TRUE
		dragon.start_duel(src)

/datum/qingyun_covenant/proc/on_strike(datum/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(!isliving(attacker) || !attacker.client || !in_arena(attacker))
		return
	end_duel_protection(attacker)
	combatants |= attacker
	if(attacker == master.current)
		participated = TRUE

/datum/qingyun_covenant/proc/on_foe_death(mob/living/slain)
	SIGNAL_HANDLER
	var/mob/living/user = master.current
	var/credit = user && user.mind == master && user.stat != DEAD && in_arena(user) && in_arena(slain) && (participated || foe.target == user || trial_kind == "爪牙追杀")
	// Let normal death and its loot finish before disposing of encounter actors.
	addtimer(CALLBACK(src, PROC_REF(settle_encounter), slain, credit), 1)

/datum/qingyun_covenant/proc/settle_encounter(mob/living/slain, credit)
	if(foe != slain || !trial_kind)
		return
	if(!has_trial_site())
		clear_encounter()
		return
	if(credit)
		if(trial_kind == "重对灭宗之兽")
			whisper("victory", TRUE)
		breakthrough()
	else
		if(trial_kind == "重对灭宗之兽")
			whisper("retreat", TRUE)
		clear_encounter()
		to_chat(master.current, span_notice("剑灵未能在战场上与你共鸣。持剑重返地标，可以再次邀战。"))

/datum/qingyun_covenant/process()
	if(QDELETED(foe) || !has_trial_site())
		clear_encounter()
		return
	var/mob/living/user = master.current
	var/mob/living/quarry = foe.target
	if(isliving(quarry) && quarry.client && in_arena(quarry))
		combatants |= quarry
		if(quarry == user)
			participated = TRUE
	for(var/mob/living/fighter in combatants)
		if(fighter.stat != DEAD && fighter.client && in_arena(fighter))
			retreat_since = 0
			return
	if(!retreat_since)
		retreat_since = world.time
	else if(world.time >= retreat_since + 30 SECONDS)
		if(trial_kind == "重对灭宗之兽")
			whisper("retreat", TRUE)
		clear_encounter()
		to_chat(user, span_notice("荒野重归寂静。准备好后仍可持剑再战。"))

/obj/item/roguegem/qingyun_relic
	name = "青云佩"
	desc = "残玉上还留着山门的印记，贴近青云剑时便会发亮。"
	icon = 'modular_z121/qingyun/qingyun_relic.dmi'
	icon_state = "qingyun_relic"
	sellprice = 0

/mob/living/simple_animal/hostile/retaliate/rogue/wolf/qingyun
	name = "噬云兽爪牙"
	desc = "形似瘦狼，脊背却嵌着和灭宗巨兽一样的虚空鳞片。"
	color = "#917eab"
	faction = list("abberant")
	butcher_results = list()
