// 管理员专属法术只在权限检查通过后向该管理员展示。
GLOBAL_LIST_INIT(z121_admin_learnable_spells, list(
	/datum/action/cooldown/spell/z121/invoked/heal_pristine/greater,
	/datum/action/cooldown/spell/z121/self/xray/greater,
	/datum/action/cooldown/spell/z121/invoked/adminkill,
	/datum/action/cooldown/spell/z121/invoked/adminheal,
	/datum/action/cooldown/spell/blink/z121_admin,
	/datum/action/cooldown/spell/z121/invoked/mimicry/copy,
))

/proc/z121_custom_spell_tier(datum/mind/learner)
	var/list/config = learner?.mage_aspect_config
	if(config?["mastery"])
		return 4
	if(config?["major"] > 0)
		return 3
	if(config?["minor"] > 0)
		return 2
	return config?["utilities"] > 0 ? 1 : 0

/proc/z121_can_learn_custom(mob/user, spell_path)
	if(spell_path in GLOB.z121_admin_learnable_spells)
		return user?.client && check_rights_for(user.client, R_ADMIN)
	if(!(spell_path in GLOB.custom_learnable_spells))
		return TRUE
	var/datum/action/cooldown/spell/S = spell_path
	return user?.mind && initial(S.spell_tier) <= z121_custom_spell_tier(user.mind) && initial(S.zizo_spell) <= get_user_evilness(user)

/datum/aspect_picker/build_utility_list()
	. = ..()
	if(owner?.client && check_rights_for(owner.client, R_ADMIN))
		for(var/path in GLOB.z121_admin_learnable_spells)
			. += list(build_spell_entry(path))
	var/list/entries = .
	for(var/list/entry as anything in entries.Copy())
		if(!z121_can_learn_custom(owner, text2path(entry["path"])))
			. -= list(entry)

/datum/aspect_picker/ui_act(action, list/params)
	if(!z121_valid_learner() || z121_learner.z121_confirming_picker == src)
		return TRUE
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		if(H.is_void_clone())
			to_chat(H, span_warning("虚空分身无法学习或调整法术。"))
			return TRUE
	var/requested_aspect = action == "attune" ? params["path"] : params["aspect_path"]
	if(action == "pointbuy_toggle" && requested_aspect == "[/datum/magic_aspect/z121_spatial]" && owner.mind.has_aspect(/datum/magic_aspect/z121_spatial))
		to_chat(owner, span_warning("这六道空间法术已铭刻。解除空间法相的绑定后可以重选。"))
		return TRUE
	if(requested_aspect == "[/datum/magic_aspect/z121_fulu]" && !owner.mind.z121_can_learn_fulu())
		to_chat(owner, span_warning("这门信义符法仅传予出身风郡、能够修习此主法相的人。"))
		return TRUE
	// 只允许从所选法相自己的候选列表学习。
	if(action == "pointbuy_toggle" || action == "choice_toggle")
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[text2path(params["aspect_path"])]
		var/list/options = action == "pointbuy_toggle" ? aspect?.pointbuy_spells : aspect?.choice_spells
		if(!(text2path(params["spell_path"]) in options))
			return TRUE
	if(action == "utility_toggle")
		var/path = text2path(params["spell_path"])
		if(!(path in (GLOB.utility_spells | GLOB.z121_admin_learnable_spells)) || !z121_can_learn_custom(owner, path))
			return TRUE
	. = ..()
	if(. && action == "pointbuy_toggle" && requested_aspect == "[/datum/magic_aspect/z121_spatial]" && (params["spell_path"] in pointbuy_selections[requested_aspect]))
		staged_utilities -= params["spell_path"]

/datum/aspect_picker/perform_confirm(max_majors, max_minors_resolved)
	if(!z121_valid_learner() || z121_learner.z121_confirming_picker)
		return
	if(!owner?.mind)
		return
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		if(H.is_void_clone())
			return
	if((/datum/magic_aspect/z121_fulu in staged_majors) || length(pointbuy_selections["[/datum/magic_aspect/z121_fulu]"]))
		if(!owner.mind.z121_can_learn_fulu())
			to_chat(owner, span_warning("我没有修习信义符法的资格。"))
			return
	var/datum/magic_aspect/spatial = GLOB.magic_aspect_singletons[/datum/magic_aspect/z121_spatial]
	var/list/spatial_choices = pointbuy_selections["[spatial.type]"]
	if(spatial.type in staged_majors)
		if(owner.mind.has_aspect(spatial.type))
			to_chat(owner, span_warning("空间法相已经绑定。请重新打开法术书。"))
			return
		if(length(spatial_choices) != spatial.pointbuy_budget)
			to_chat(owner, span_warning("绑定空间法相须从八道法术中选满六道，当前已选 [length(spatial_choices)] 道。"))
			return
	else if(length(spatial_choices))
		to_chat(owner, span_warning("请先选择绑定空间法相，再确认所选法术。"))
		return
	for(var/aspect_text in pointbuy_selections)
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[text2path(aspect_text)]
		if(!aspect || get_pointbuy_spent(aspect_text, aspect) > aspect.pointbuy_budget)
			to_chat(owner, span_warning("所选法术超过法相的选学额度，请重新选择。"))
			return
		for(var/spell_text in pointbuy_selections[aspect_text])
			if(!(text2path(spell_text) in aspect.pointbuy_spells))
				return
	for(var/aspect_text in staged_choices)
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[text2path(aspect_text)]
		if(!(text2path(staged_choices[aspect_text]) in aspect?.choice_spells))
			return
	for(var/path_text in staged_utilities)
		var/path = text2path(path_text)
		if(!(path in (GLOB.utility_spells | GLOB.z121_admin_learnable_spells)) || !z121_can_learn_custom(owner, path))
			to_chat(owner, span_warning("我的学习资格已改变，请重新选择法术。"))
			return
	var/datum/mind/learner = z121_learner
	learner.z121_confirming_picker = src
	. = ..()
	if(!QDELETED(z121_transferred_storage) && !learner.has_aspect(spatial.type))
		// 实用点已退，但新绑定的咏唱中断：按原有遗忘流程将物品退到脚下。
		learner.RemoveSpell(z121_transferred_storage)
	z121_transferred_storage = null
	if(learner.z121_confirming_picker == src)
		learner.z121_confirming_picker = null


// 学习窗口绑定打开时的心智与额度对象，切换后的旧窗口不能继续授法。
/datum/aspect_picker
	var/datum/mind/z121_learner
	var/list/z121_config
	var/datum/action/cooldown/spell/z121/self/storage_spell/z121_transferred_storage

/datum/aspect_picker/New(mob/living/new_owner, setup = TRUE, list/aspect_config)
	. = ..()
	z121_learner = new_owner?.mind
	z121_config = z121_learner?.mage_aspect_config

/datum/aspect_picker/proc/z121_valid_learner()
	if(!owner || owner.mind != z121_learner || z121_learner.current != owner || z121_learner.mage_aspect_config != z121_config)
		return FALSE
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		if(H.is_void_clone())
			return FALSE
	return TRUE

/datum/mind
	var/datum/aspect_picker/z121_confirming_picker

/datum/mind/AddSpell(datum/spell_or_action, mob/living/user)
	if(istype(spell_or_action, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/S = spell_or_action
		if(S.type == /datum/action/cooldown/spell/z121/self/xray/greater && !(S in spell_list) && !z121_can_learn_custom(current, S.type))
			qdel(S)
			return
		if(istype(S, /datum/action/cooldown/spell/z121_fulu) && !(S in spell_list))
			if(!z121_can_receive_fulu(S))
				qdel(S)
				return
		if(z121_confirming_picker && !(S in spell_list))
			if(!z121_confirming_picker.z121_valid_learner() || !z121_can_learn_custom(current, S.type))
				qdel(S)
				return
	return ..()

// 专属法术不进入公共池，但管理员实际学习后仍占用实用额度。
/datum/mind/get_utility_points_spent(list/exclude_path_strs)
	. = ..()
	for(var/path in GLOB.z121_admin_learnable_spells)
		if((path in GLOB.utility_spells) || ("[path]" in exclude_path_strs))
			continue
		if(is_utility_learned(path))
			. += get_spell_point_cost(path)

/datum/aspect_picker/ui_data(mob/user)
	. = ..()
	if(!islist(.) || !owner?.mind)
		return
	var/list/data = .
	data["reset_budget_max"] = owner.mind.get_aspect_reset_limit()
	z121_show_spatial_choices(data)
	for(var/path in GLOB.z121_admin_learnable_spells)
		if(!owner.mind.has_spell(path))
			continue
		data["known_utilities"] |= "[path]"
		if(!owner.mind.is_utility_learned(path))
			data["given_utilities"] |= "[path]"
