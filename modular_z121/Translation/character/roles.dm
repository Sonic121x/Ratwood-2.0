/// Bounty labels may be translated without changing the upstream switch values.
/proc/input_wretch_bounty_severity(mob/user)
	var/list/options = list(
		"轻罪" = "Misdeed",
		"伤人害命（+1 [get_stat_display_name(STATKEY_LCK)]）" = "Harm towards lyfe (+1 FOR)",
		"骇人暴行（全属性+1）" = "Horrific atrocities (+1 ALL STATS)"
	)
	var/choice = input(user, "你的罪行有多严重？", "悬赏金额") as anything in options
	return options[choice]

/proc/get_ancestral_blood_display(value)
	var/static/list/names = list("Rontz" = "隆兹石", "Saffira" = "蓝晶", "Gemerald" = "翠晶", "Toper" = "托珀石", "Amythortz" = "阿米索兹石")
	return names[value] || value

/proc/input_weapon_vow_display(mob/user, list/values)
	var/static/list/names = list("I still use weapons" = "我仍使用武器", "I forgo weapons" = "我放弃使用武器")
	var/list/options = list()
	for(var/value in values)
		options[names[value] || value] = value
	var/choice = input(user, "你是否已经放弃使用武器？", "你的决心有多坚定？") as anything in options
	return options[choice]

/proc/get_special_role_display(role)
	if(!role)
		return role
	if(role == "BANDIT")
		role = ROLE_BANDIT
	else if(role == "ASSASSIN")
		role = ROLE_ASSASSIN
	var/static/list/names = list(
		ROLE_BANDIT = "自由民", "强盗" = "自由民",
		ROLE_VAMPIRE = "吸血鬼", ROLE_NBEAST = "吸血鬼领主",
		"Thinblood" = "薄血吸血鬼", "Licker - Neonate" = "低阶吸血鬼",
		"Fledgling" = "初生吸血鬼", "Thin Blood" = "薄血吸血鬼", "Neonate" = "低阶吸血鬼",
		"Ancillae" = "资深吸血鬼", "Methuselah" = "血族始祖",
		"Vampire Spawn" = "吸血鬼衍体", "Death Knight" = "死亡骑士",
		ROLE_NECRO_SKELETON = "死灵法师骷髅", ROLE_LICH_SKELETON = "巫妖骷髅",
		ROLE_DARK_ITINERANT = "黑暗行者", "Varlet" = "扈从", "Wordbearer" = "传道者",
		ROLE_UNBOUND_DEATHKNIGHT = "无羁死亡骑士", ROLE_ASCENDANT = "飞升者",
		ROLE_CHOSEN = "天选者", ROLE_WRETCH = "弃民", ROLE_TRAITOR = "叛徒",
		"Supporter" = "支持者", "Court Agent" = "宫廷密探", "goblin" = "哥布林",
		"dreamwalker" = "梦行者"
	)
	if(names[role])
		return names[role]
	var/datum/antagonist/antag = GLOB.special_roles_rogue[role]
	return ispath(antag, /datum/antagonist) ? initial(antag.name) : role

/proc/get_antag_category_display(category)
	switch(category)
		if("Vampires")
			return "吸血鬼"
		if(ROLE_WEREWOLF, "Werewolves")
			return "狼人"
		if("Gnolls")
			return "豺狼人"
		if("Dreamwalker")
			return "梦行者"
		if("Roguetown")
			return "罗格镇"
	return get_special_role_display(category)

/proc/confirm_vampire_siring(mob/user)
	var/answer = alert(user, "要赐予对方初拥，让其成为你的血裔吗？", "该隐的诅咒", "赐予初拥", "作罢")
	return answer == "赐予初拥" ? "MAKE IT SO" : "I RESCIND"

/proc/get_rogue_trait_display(id)
	switch(id)
		if(TRAIT_DISCERNING_PALATE)
			return "敏锐味觉"
		if(TRAIT_INK_AFFINITY)
			return "颜料亲和"
		if(TRAIT_BLEED_PAINT)
			return "以彩为血"
		if(TRAIT_DREAM_FRAGMENTS)
			return "梦境碎片"
		if(TRAIT_INFUSION)
			return "晶柱灌注"
		if(TRAIT_POSSESSED)
			return "灵体附身"
	if(id == TRAIT_Z121_LIMIT_BREAK)
		return "突破极限"
	if(id == TRAIT_WEAK_HEART)
		return "心脏虚弱"
	return id == TRAIT_THINBLOOD ? "薄血之躯" : get_stat_display_name(id)

/proc/get_character_flaw_options()
	var/list/options = list()
	var/list/counts = list()
	for(var/id in GLOB.character_flaws)
		var/base = id == "Weak Heart (+2 Q-Points)" ? "[get_rogue_trait_display(TRAIT_WEAK_HEART)] (+2 特质点)" : id
		var/label = avoid_assoc_duplicate_keys(base, counts)
		while(label in options)
			label = avoid_assoc_duplicate_keys(base, counts)
		options[label] = GLOB.character_flaws[id]
	return options

/mob/living/carbon/human/proc/get_recognized_examine_display(used_name, race_name, default_display)
	var/override_title = title_examine || get_role_title_override()
	if(override_title)
		return span_info("这是 <EM>[used_name]</EM>，[race_name][html_encode(override_title)]。")
	return default_display

/proc/get_rogue_trait_options(list/ids)
	var/list/options = list()
	var/list/counts = list()
	for(var/id in ids)
		var/base = get_rogue_trait_display(id)
		var/label = avoid_assoc_duplicate_keys(base, counts)
		while(label in options)
			label = avoid_assoc_duplicate_keys(base, counts)
		options[label] = id
	return options

/proc/get_butt_size_display(size_key)
	var/static/list/labels = list("Flat" = "平坦", "Small" = "小", "Medium" = "中等", "Large" = "大", "Extra-large" = "特大")
	return labels[size_key] || size_key

/proc/input_butt_size(mob/user, current_size)
	var/list/options = list()
	var/list/counts = list()
	for(var/size_key in GLOB.named_butt_sizes)
		options[avoid_assoc_duplicate_keys(get_butt_size_display(size_key), counts)] = size_key
	var/selection = input(user, "选择臀部大小。", "角色偏好", get_butt_size_display(find_key_by_value(GLOB.named_butt_sizes, current_size))) as anything in options
	return selection ? options[selection] : null

/proc/select_admin_traits(mob/user, datum/target, list/ids, list/owned, list/descriptions)
	// 单独加入角色的 VV 菜单，避免全局特性表被其他玩法收录。
	if(isliving(target))
		ids |= TRAIT_Z121_LIMIT_BREAK
		descriptions[TRAIT_Z121_LIMIT_BREAK] = "七项属性上限提高至 [Z121_LIMIT_BREAK_CAP]，不额外加点。移除后恢复 20 点上限并保留溢出值。"
	var/list/options = get_rogue_trait_options(ids)
	var/list/labels = list()
	var/list/defaults = list()
	var/list/help = list()
	for(var/label in options)
		var/id = options[label]
		labels += label
		help[label] = descriptions[id]
		if(id in owned)
			defaults += label
	var/list/selected = tgui_input_checkboxes(user, "勾选的特质将成为 [target] 最终拥有的特质。", "修改 [target] 的特质", labels, min_checked = 0, max_checked = length(labels), default_checked = defaults, descriptions = help, strict_modern = TRUE, window_width = 600, window_height = 700)
	if(isnull(selected))
		return null
	var/list/result = list()
	for(var/label in selected)
		result += options[label]
	return result

/datum/antagonist/proc/get_panel_display_name()
	if(name != initial(name) || istype(src, /datum/antagonist/custom))
		return name
	return get_special_role_display(name)

/datum/mind/proc/get_objective_role_display(use_special_role)
	return use_special_role ? get_special_role_display(special_role) : get_job_title_display(assigned_role)

/proc/input_objective_antagonist(mob/user, list/antagonists)
	var/new_custom = "（新建自定义反派）"
	var/list/options = list()
	var/list/label_counts = list()
	label_counts[new_custom] = 1
	for(var/datum/antagonist/antag in sortList(antagonists))
		var/base_label = antag.get_panel_display_name() || "反派"
		var/label = avoid_assoc_duplicate_keys(base_label, label_counts)
		while(label in options)
			label = avoid_assoc_duplicate_keys(base_label, label_counts)
		options[label] = antag
	options[new_custom] = new_custom
	var/choice = input(user, "将目标分配给哪个反派？", "反派", new_custom) as null|anything in options
	return options[choice]
