// 回合内的绑定与可跨回合保存的目标数量分开。递增标识避免删除角色后复用对象引用。
/datum/mind/var/z121_target_id

/datum/mind/proc/z121_round_target_id()
	var/static/sequence = 0
	if(!z121_target_id)
		z121_target_id = "character[++sequence]"
	return z121_target_id

/mob/living/carbon/human/proc/z121_offering_identity()
	return mind || (stat == DEAD ? last_mind : null)

/proc/z121_target_candidates()
	var/list/result = list()
	for(var/mob/living/carbon/human/body as anything in GLOB.human_list)
		if(QDELETED(body))
			continue
		var/dead = body.stat == DEAD
		var/datum/mind/identity = body.z121_offering_identity()
		if(QDELETED(identity) || !identity.key || !get_turf(body) || (!dead && (identity.current != body || !considered_alive(identity))))
			continue
		var/id = identity.z121_round_target_id()
		if(!result[id] || !dead)
			result[id] = body
	return result

/proc/z121_target_slots(list/config, list/templates, root_key)
	var/list/result = list()
	z121_append_target_slots(result, config, "")
	for(var/key in templates)
		z121_append_target_slots(result, templates[key], key, key == root_key ? config : null)
	return result

/proc/z121_append_target_slots(list/slots, list/config, source, list/shared_root)
	for(var/kind in list("kill", "sacrifice"))
		var/count_key = "[kind]Slots"
		var/count = config[count_key] || 0
		for(var/index in 1 to count)
			if(shared_root && index <= shared_root[count_key])
				continue
			var/id = "[kind]:[index]:[source]"
			slots += list(list("id" = id, "source" = source, "kind" = kind, "index" = index))

/proc/z121_bind_targets(list/slots, list/choices, datum/mind/recipient, list/bound, list/notes)
	if(!length(slots))
		return
	var/list/candidates = z121_target_candidates()
	for(var/list/slot as anything in slots)
		var/kind = slot["kind"]
		var/label = "[slot["source"] || "当前草稿"] · [kind == "kill" ? "击杀" : "献祭"]目标 [slot["index"]]"
		var/id = choices[slot["id"]]
		var/mob/living/carbon/human/body = istext(id) ? candidates[id] : null
		if(!body || (kind == "kill" && body.stat == DEAD))
			return "请为「[label]」选择有效角色。"
		var/datum/mind/identity = body.z121_offering_identity()
		if(identity == recipient)
			return "「[label]」不能指定初始反派本人。"
		var/list/group = bound[kind]
		if(identity in group)
			return "「[label]」重复指定了同一角色。"
		group[identity] = body.real_name
		notes += "[label]：[body.real_name]（[ckey(identity.key)]）"
	return null

/datum/objective/z121_sacrifice_target
	name = "献祭指定角色"
	var/character_name

/datum/objective/z121_sacrifice_target/update_explanation_text()
	explanation_text = "由本阵营成功献祭[character_name]（[completed ? 1 : 0]／1）。"
	team_explanation_text = explanation_text

/datum/team/z121_custom/proc/install_target_goals(list/bound)
	for(var/kind in bound)
		var/list/group = bound[kind]
		for(var/datum/mind/identity as anything in group)
			var/datum/objective/goal
			var/character = html_encode(group[identity])
			if(kind == "kill")
				goal = new /datum/objective/assassinate
				goal.explanation_text = "确保[character]在回合结束时死亡。"
			else
				var/datum/objective/z121_sacrifice_target/sacrifice = new
				sacrifice.character_name = character
				sacrifice.update_explanation_text()
				goal = sacrifice
			goal.target = identity
			goal.team = src
			goal.team_explanation_text = goal.explanation_text
			objectives += goal

/datum/team/z121_custom/proc/pending_sacrifice(datum/mind/identity)
	if(identity)
		for(var/datum/objective/z121_sacrifice_target/goal in objectives)
			if(goal.target == identity && !goal.completed)
				return goal
