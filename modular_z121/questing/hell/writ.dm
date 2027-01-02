/datum/quest/kill/z121_hell/get_scroll_type()
	return /obj/item/quest_writ/z121_hell

/datum/quest/kill/z121_hell/get_scroll_icon()
	return "scroll_quest_high"

/datum/quest/kill/z121_hell/get_target_location()
	if(complete || failed)
		return null
	if(hell_phase == Z121_HELL_COMBAT)
		var/turf/nearest_enemy = ..()
		if(nearest_enemy)
			return nearest_enemy
	var/obj/effect/landmark/quest_spawner/landmark = hell_landmark()
	return landmark ? get_turf(landmark) : null

/datum/quest/kill/z121_hell/populate_scroll_ui_static_data(list/data)
	data["faction_progress_noun"] = "劫掠者"
	data["progress_required"] = 0

/datum/quest/kill/z121_hell/populate_scroll_ui_data(list/data)
	// 台账按清完的波数计数，只有卷轴在交战时显示本波杀敌进度。
	data["progress_current"] = 0
	data["progress_required"] = 0
	data["hunt_timer_label"] = ""
	data["hunt_timer_seconds"] = 0
	data["title"] = "地狱突袭 · [get_title()]"
	if(complete || failed || hell_phase == Z121_HELL_FINISHED)
		data["compass_direction"] = ""
		data["z_hint"] = ""
		return

	var/wave_number = current_wave
	var/stage
	switch(hell_phase)
		if(Z121_HELL_WAIT)
			wave_number = progress_current + 1
			stage = "待领契之人携卷赴战"
		if(Z121_HELL_SPAWNING)
			stage = "贼众正在集结"
		if(Z121_HELL_REVEAL)
			stage = "脚步声渐近"
		if(Z121_HELL_COMBAT)
			stage = "来敌 [wave_size] 人"
			data["progress_current"] = wave_kills
			data["progress_required"] = wave_size
		if(Z121_HELL_REST)
			var/rest_seconds = rest_timer_id ? CEILING(timeleft(rest_timer_id) / 10, 1) : 0
			stage = "已伏诛，尚可休整 [rest_seconds] 秒"
	var/wave_label = "第 [wave_number] 拨 · [stage]"
	if(!hunt_timer_id)
		// 计时尚未开始时，卷轴不会渲染倒计时栏。
		data["title"] = "地狱突袭 · [wave_label]"
		return
	data["hunt_timer_label"] = "[wave_label] · 距期满尚余"
	data["hunt_timer_seconds"] = CEILING(timeleft(hunt_timer_id) / 10, 1)

/obj/item/quest_writ/z121_hell
	name = "地狱突袭契约卷轴"
	base_icon_state = "scroll_quest_high"

/obj/item/quest_writ/z121_hell/Initialize(mapload)
	. = ..()
	desc = "卷首以朱墨写道：“每逢贼众来袭，领契之人须携此卷守在令状所指之地 [Z121_HELL_RANGE] 步之内。自头一拨逼近算起，限 [Z121_HELL_LIMIT / (1 MINUTES)] 分钟歼尽三拨来敌。两战之间仅有 [Z121_HELL_BREAK / (1 SECONDS)] 秒可供喘息，中途离去亦不宽限。”"

/obj/item/quest_writ/z121_hell/process()
	. = ..()
	var/datum/quest/kill/z121_hell/Q = assigned_quest
	if(istype(Q) && !QDELETED(Q))
		Q.hell_check_arrival()
