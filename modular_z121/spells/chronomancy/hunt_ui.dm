/obj/item/chrono_hunt_writ/ui_state(mob/user)
	return GLOB.hold_or_view_state

/obj/item/chrono_hunt_writ/proc/get_valid_chronomancy(mob/user)
	if(!user || QDELETED(user) || !ishuman(user))
		return null
	var/mob/living/carbon/human/H = user
	if(H.stat != CONSCIOUS)
		return null
	if(!H.is_holding(src))
		return null
	if(!HAS_TRAIT(H, TRAIT_TIME_WARDEN))
		return null
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C || QDELETED(C) || C.hunt_disabled)
		return null
	return C

/obj/item/chrono_hunt_writ/ui_interact(mob/user, datum/tgui/ui)
	if(!opened)
		opened = TRUE
		update_icon_state()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ChronoWrit")
		ui.open()

/obj/item/chrono_hunt_writ/ui_data(mob/user)
	var/datum/component/chronomancy/C = get_valid_chronomancy(user)
	if(!C)
		return list("invalid" = TRUE)
	var/mob/living/carbon/human/H = user
	var/stage = C.hunt_stage
	var/located = C.main_case.hunt_site_ok()
	var/near = located && C.main_case.hunt_can_summon(H)
	var/fighting = C.main_case.hunt_foe && !QDELETED(C.main_case.hunt_foe) && C.main_case.hunt_foe.stat != DEAD
	var/list/chapters = list()
	var/max_chapter = min(stage + 1, 3)
	for(var/n = 1 to max_chapter)
		var/ending = ""
		if(n <= stage || (C.hunt_completed && n == stage + 1))
			ending = chrono_story(n, TRUE)
		var/list/chapter = list(
			"title" = C.hunt_chapter_name(n),
			"target" = C.hunt_target_name(n),
			"cap_gain" = C.hunt_chapter_cap(n) - C.hunt_chapter_cap(n - 1),
			"intro" = n > stage && world.time < C.chapter_opens ? "封蜡未干，下一封追缉令尚在途中。可翻阅卷背的监察委托。" : chrono_story(n),
			"ending" = ending
		)
		chapters += list(chapter)
	var/list/track = C.main_case.hunt_track_data()
	return list(
		"stage" = stage,
		"wait" = world.time < C.chapter_opens ? chrono_wait(C.chapter_opens) : "",
		"board" = C.contract_data(),
		"pending" = !!C.hunt_completed,
		"bearing" = C.main_case.hunt_bearing(),
		"compass_direction" = track["compass_direction"],
		"z_hint" = track["z_hint"],
		"hunt_location" = track["location"],
		"hunt_region" = track["region"],
		"located" = !!located,
		"near" = !!near,
		"trigger" = CHRONO_HUNT_TRIGGER,
		"radius" = CHRONO_HUNT_RADIUS,
		"revealing" = fighting && istype(C.main_case.hunt_foe.loc, /obj/effect/quest_spawn),
		"fighting" = !!fighting,
		"chapters" = chapters
	)

/obj/item/chrono_hunt_writ/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui.user != usr || ui_status(ui.user, state) != UI_INTERACTIVE)
		return FALSE
	var/datum/component/chronomancy/C = get_valid_chronomancy(usr)
	if(!C)
		return FALSE
	if(!params)
		return FALSE
	var/requested_stage = params["stage"]
	if(isnull(requested_stage) || text2num("[requested_stage]") != C.hunt_stage)
		return FALSE
	if(action in list("accept", "settle", "abandon", "side_locate"))
		return C.contract_action(action, params)
	if(C.hunt_stage >= 3 || world.time < C.chapter_opens)
		return FALSE
	var/mob/living/carbon/human/H = usr
	switch(action)
		if("claim")
			if(!C.hunt_completed)
				return FALSE
			return C.claim_hunt_reward(H)
		if("locate")
			if(C.hunt_completed || C.main_case.hunt_site_ok())
				return FALSE
			C.main_case.hunt_select()
			return TRUE
	return FALSE
