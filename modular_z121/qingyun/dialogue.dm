/datum/asset/simple/qingyun_portraits
	assets = list(
		"qingyun-calm.png" = 'modular_z121/qingyun/portraits/calm.png',
		"qingyun-brow.png" = 'modular_z121/qingyun/portraits/brow.png',
		"qingyun-smile.png" = 'modular_z121/qingyun/portraits/smile.png',
		"qingyun-flustered.png" = 'modular_z121/qingyun/portraits/flustered.png',
		"qingyun-annoyed.png" = 'modular_z121/qingyun/portraits/annoyed.png',
		"qingyun-downcast.png" = 'modular_z121/qingyun/portraits/downcast.png',
	)

/datum/qingyun_covenant/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/qingyun_portraits))

/datum/qingyun_covenant
	var/static/list/portrait_names = list("calm" = "qingyun-calm.png", "brow" = "qingyun-brow.png", "smile" = "qingyun-smile.png", "flustered" = "qingyun-flustered.png", "annoyed" = "qingyun-annoyed.png", "downcast" = "qingyun-downcast.png")
	var/static/list/affinity_changes = list(5, 2, -6)
	var/static/list/scenes_by_stage
	var/list/remaining_scenes = list()
	var/list/read_scenes = list()
	var/list/read_counts = list(0, 0, 0, 0, 0, 0, 0)
	var/list/archive_index = list()
	var/list/archive_rows = list()
	var/list/review
	var/dialogue_day = -1
	var/scenes_today = 0
	var/scene_number = 0
	var/pool_index
	var/list/current_scene
	var/scene_step
	var/list/option_order
	var/list/chosen_branch
	var/scene_result

/datum/qingyun_covenant/proc/refresh_dialogue_day()
	if(dialogue_day == GLOB.dayspassed)
		return
	dialogue_day = GLOB.dayspassed
	scenes_today = 0
	// A reply already belongs to the day on which its choice was made.
	if(!chosen_branch)
		end_scene()

/datum/qingyun_covenant/proc/end_scene()
	current_scene = null
	scene_step = null
	option_order = null
	chosen_branch = null
	scene_result = null

/datum/qingyun_covenant/proc/begin_scene(rank)
	if(current_scene || scenes_today >= 3 || !isnum(rank) || rank < 0 || rank > stage || rank != round(rank))
		return FALSE
	if(!scenes_by_stage)
		var/list/catalog = json_decode(file2text('modular_z121/qingyun/dialogue_early.json'))
		catalog += json_decode(file2text('modular_z121/qingyun/dialogue_late.json'))
		scenes_by_stage = list()
		for(var/list/scene as anything in catalog)
			var/key = "[scene["stage"]]"
			if(!scenes_by_stage[key])
				scenes_by_stage[key] = list()
			var/list/entries = scenes_by_stage[key]
			entries += list(scene)
	var/list/pool = remaining_scenes["[rank]"]
	if(!length(pool))
		var/list/catalog_stage = scenes_by_stage["[rank]"]
		pool = catalog_stage.Copy()
		remaining_scenes["[rank]"] = pool
	// Only answering removes this scene from the shuffle bag.
	pool_index = rand(1, length(pool))
	current_scene = pool[pool_index]
	scene_number++
	scene_step = "intro"
	option_order = shuffle(list(1, 2, 3))
	return TRUE

/datum/qingyun_covenant/proc/answer_scene(option_id)
	if(scene_step != "choice" || !(option_id in list("1", "2", "3")))
		return FALSE
	var/branch_number = option_order[text2num(option_id)]
	chosen_branch = current_scene["choices"][branch_number]
	scene_step = "reply"
	var/rank = current_scene["stage"]
	var/id = current_scene["id"]
	var/list/pool = remaining_scenes["[rank]"]
	pool.Cut(pool_index, pool_index + 1)
	if(!read_scenes[id])
		read_scenes[id] = TRUE
		read_counts[rank + 1]++
	var/archive_key = "[id]-[branch_number]"
	if(!archive_index[archive_key])
		archive_index[archive_key] = list("id" = archive_key, "title" = current_scene["title"], "intro" = current_scene["intro"], "line" = current_scene["line"], "face" = current_scene["face"], "choice" = chosen_branch[1], "reply" = chosen_branch[2], "replyFace" = chosen_branch[3])
		archive_rows += list(list("id" = archive_key, "title" = current_scene["title"], "stage" = rank, "choice" = chosen_branch[1]))
	scenes_today++
	if(scenes_today > 1)
		scene_result = "今日第[scenes_today]场。今日好感已在首场结算。"
		return TRUE
	var/before = affinity
	affinity = clamp(before + affinity_changes[branch_number], 0, 100)
	var/change = affinity - before
	scene_result = "好感 [before] → [affinity]（[change > 0 ? "+" : ""][change]）"
	grant_arts()
	for(var/datum/action/cooldown/qingyun/art as anything in arts)
		if(!art.rank || art.rank > stage)
			continue
		var/threshold = thresholds[art.rank]
		if(before >= threshold && affinity < threshold)
			scene_result += "　「[art.name]」暂时封闭。"
		else if(before < threshold && affinity >= threshold)
			scene_result += "　「[art.name]」现可施展。"
	return TRUE

/datum/qingyun_covenant/proc/dialogue_action(action, list/params)
	refresh_dialogue_day()
	switch(action)
		if("review_scene")
			if(!istext(params["id"]) || !archive_index[params["id"]])
				return FALSE
			review = archive_index[params["id"]]
			return TRUE
		if("begin_scene")
			if(params["day"] == dialogue_day)
				return begin_scene(params["stage"])
			return FALSE
	if(!current_scene || params["token"] != "[scene_number]")
		return FALSE
	if(action == "answer_scene")
		return answer_scene(params["id"])
	if(action != "advance_scene" || params["step"] != scene_step)
		return FALSE
	switch(scene_step)
		if("intro")
			scene_step = "line"
		if("line")
			scene_step = "choice"
		if("reply")
			scene_step = "result"
		if("result")
			end_scene()
		else
			return FALSE
	return TRUE

/datum/qingyun_covenant/proc/dialogue_data()
	refresh_dialogue_day()
	var/list/memories = list()
	for(var/i in 1 to stage + 1)
		memories += list(list("question" = questions[i], "reply" = replies[i]))
	var/list/data = list("day" = dialogue_day, "completed" = scenes_today, "readCounts" = read_counts, "session" = null, "archive" = archive_rows, "memories" = memories, "review" = review)
	add_chapter_data(data)
	if(!current_scene)
		return data
	var/list/page = list("token" = "[scene_number]", "step" = scene_step, "title" = current_scene["title"], "stage" = current_scene["stage"], "speaker" = "青云", "face" = current_scene["face"], "text" = current_scene["line"])
	switch(scene_step)
		if("intro")
			page["speaker"] = "旁白"
			page["text"] = current_scene["intro"]
		if("choice")
			var/list/options = list()
			for(var/i in 1 to length(option_order))
				var/list/branch = current_scene["choices"][option_order[i]]
				options += list(list("id" = "[i]", "text" = branch[1]))
			page["options"] = options
		if("reply", "result")
			page["face"] = chosen_branch[3]
			page["text"] = chosen_branch[2]
			if(scene_step == "result")
				page["speaker"] = "剑契"
				page["text"] = scene_result
				page["result"] = scene_result
	data["session"] = page
	return data
