/datum/qingyun_covenant
	var/trial_kind
	var/list/history = list()
	var/obj/effect/landmark/quest_spawner/site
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

/datum/qingyun_covenant/proc/has_trial_site()
	return !QDELETED(site) && site.claimed_by?.resolve() == src && isopenturf(center) && !center.density

/datum/qingyun_covenant/proc/ensure_site(obj/effect/landmark/quest_spawner/exclude)
	if(!trial_kind)
		return FALSE
	if(!has_trial_site())
		release_site()
		var/list/choices = list()
		var/list/remote = list()
		for(var/obj/effect/landmark/quest_spawner/mark as anything in GLOB.quest_landmarks_list)
			var/area/region = get_area(mark)
			if(mark == exclude || !istype(region, /area/rogue/outdoors) || !region.threat_region || !mark.is_available_for_quest())
				continue
			choices += mark
			if(istype(mark, /obj/effect/landmark/quest_spawner/hard) || istype(mark, /obj/effect/landmark/quest_spawner/medium))
				remote += mark
		if(stage >= 3 && length(remote))
			choices = remote
		while(length(choices))
			var/obj/effect/landmark/quest_spawner/mark = pick_n_take(choices)
			var/turf/point = mark.get_safe_spawn_turf()
			if(!isopenturf(point) || point.is_blocked_turf(exclude_mobs = TRUE))
				continue
			site = mark
			center = point
			mark.claimed_by = WEAKREF(src)
			break
	if(!center)
		return FALSE
	if(trial_kind == "寻回遗物" && (QDELETED(relic) || !get_turf(relic)))
		QDEL_NULL(relic)
		relic = new(center)
	return TRUE

/datum/qingyun_covenant/proc/in_arena(atom/point)
	var/turf/tile = get_turf(point)
	return center && tile && tile.z == center.z && get_area(tile) == get_area(center) && get_dist(tile, center) <= 9

/datum/qingyun_covenant/proc/trial_data(mob/living/user)
	if(!has_trial_site() || (trial_kind == "寻回遗物" && (QDELETED(relic) || !get_turf(relic))))
		return list("name" = trial_kind, "hint" = "剑灵暂时失去了踪迹。持剑重新感应，即可再次寻找线索。", "action" = "重新感应", "lost" = TRUE)
	var/area/place = get_area(center)
	var/turf/destination = trial_kind == "寻回遗物" && !user.is_holding(relic) ? get_turf(relic) : center
	var/bearing = "与你不在同一层"
	if(destination && destination.z == user.z)
		bearing = destination == get_turf(user) ? "就在脚下" : "在你的[get_direction_display(get_dir(user, destination))]方"
	var/hint
	var/button
	switch(trial_kind)
		if("爪牙追杀")
			button = foe ? null : "引出追兵"
			hint = foe ? "巨兽的爪牙已循气息而来，在这片荒野击退它。" : "持剑接近地标三格内，循剑鸣引出追兵。"
		if("寻回遗物")
			button = user.is_holding(relic) ? "辨认青云佩" : "感应青云佩"
			hint = stage >= 3 ? "找到青云佩，持剑携佩返回地标，以六息解开封印。" : "寻回青云佩，一手持剑、一手执佩，交由剑灵辨认。"
		if("山河共鸣")
			button = "与地脉共鸣"
			hint = second_site ? "已记下第一道剑痕，持剑前往第二处共鸣。" : "到地标三格内，持剑静候地脉回应。"
		if("重对灭宗之兽")
			button = foe ? null : "向灭宗巨兽邀战"
			hint = foe ? "巨兽已经降临。留在此地参战，同伴也能替你完成最后一击。" : "可邀同伴同行。准备好后，在地标三格内持剑邀战。"
	return list("name" = trial_kind, "location" = place.name, "bearing" = bearing, "hint" = hint, "action" = button)

/datum/qingyun_covenant/proc/near_site(mob/living/user)
	return in_arena(user) && get_dist(user, center) <= 3

/datum/qingyun_covenant/proc/attempt_trial(mob/living/carbon/human/user)
	if(!holds_blade(user) || working || !ensure_site())
		return
	if(trial_kind == "寻回遗物" && !user.is_holding(relic))
		if(near_site(user) && !in_arena(relic))
			var/mob/carrier = relic.loc
			if(ismob(carrier))
				carrier.dropItemToGround(relic, TRUE)
			relic.forceMove(center)
			to_chat(user, span_notice("你循地脉呼唤，远去的青云佩重新显现在剑痕旁。"))
			return
		to_chat(user, span_warning("还须把本次失落的青云佩握在手中。"))
		return
	if(!(trial_kind == "寻回遗物" && stage < 3) && !near_site(user))
		to_chat(user, span_warning("剑鸣仍远，再走近些。"))
		return
	if(trial_kind == "爪牙追杀" || trial_kind == "重对灭宗之兽")
		if(QDELETED(foe))
			begin_encounter(user)
		return
	working = TRUE
	var/obj/effect/landmark/quest_spawner/original = site
	var/completed = do_after(user, stage >= 3 ? 6 SECONDS : 2 SECONDS, target = user)
	working = FALSE
	if(!completed || !holds_blade(user) || QDELETED(original) || site != original)
		return
	if(trial_kind == "寻回遗物")
		if(user.is_holding(relic) && (stage < 3 || near_site(user)))
			breakthrough()
	else if(trial_kind == "山河共鸣" && near_site(user))
		if(stage >= 3 && !second_site)
			second_site = TRUE
			release_site()
			ensure_site(original)
			to_chat(user, span_notice("第一道剑痕亮起。循面板中的新线索寻找第二处地脉。"))
		else
			breakthrough()

/datum/qingyun_covenant/proc/begin_encounter(mob/living/carbon/human/user)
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
		foe = new /mob/living/simple_animal/hostile/retaliate/rogue/voiddragon/qingyun(spawn_tile)
	else
		var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/qingyun/hunter = new(spawn_tile)
		if(stage >= 3)
			hunter.maxHealth *= 2
			hunter.health = hunter.maxHealth
			hunter.melee_damage_lower += 6
			hunter.melee_damage_upper += 6
		hunter.ai_controller?.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, user)
		foe = hunter
	foe.GiveTarget(user)
	combatants |= user
	foe.request_attack_relay()
	RegisterSignal(foe, COMSIG_LIVING_DEATH, PROC_REF(on_foe_death))
	RegisterSignal(foe, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_strike))
	START_PROCESSING(SSobj, src)
	user.visible_message(span_danger("[user]拔剑长鸣，[foe]循声现身！"))

/datum/qingyun_covenant/proc/on_strike(datum/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(!isliving(attacker) || !attacker.client || !in_arena(attacker))
		return
	combatants |= attacker
	if(attacker == master.current)
		participated = TRUE

/datum/qingyun_covenant/proc/on_foe_death(mob/living/slain)
	SIGNAL_HANDLER
	var/mob/living/user = master.current
	var/credit = user && user.stat != DEAD && in_arena(user) && in_arena(slain) && (participated || foe.target == user || trial_kind == "爪牙追杀")
	// Let normal death and its loot finish before disposing of encounter actors.
	addtimer(CALLBACK(src, PROC_REF(settle_encounter), slain, credit), 1)

/datum/qingyun_covenant/proc/settle_encounter(mob/living/slain, credit)
	if(foe != slain || !trial_kind)
		return
	if(credit)
		breakthrough()
	else
		clear_encounter()
		to_chat(master.current, span_notice("剑灵未能在战场上与你共鸣。持剑重返地标，可以再次邀战。"))

/datum/qingyun_covenant/process()
	if(QDELETED(foe) || QDELETED(site))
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
