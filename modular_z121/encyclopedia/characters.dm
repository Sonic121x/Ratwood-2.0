/obj/item/recipe_book/z121_jobs
	name = "职业详解"
	chapter_name = "职业详解"
	library_section = LIBRARY_SECTION_GUIDES
	can_spawn = FALSE
	encyclopedia_only = TRUE

/obj/item/recipe_book/z121_traits
	name = "角色特性详解"
	chapter_name = "特性详解"
	library_section = LIBRARY_SECTION_GUIDES
	can_spawn = FALSE
	encyclopedia_only = TRUE

/datum/z121_guide_index/proc/add_characters()
	var/datum/z121_character_catalog/catalog = new
	catalog.collect_backgrounds()
	catalog.collect_choices()
	catalog.write_jobs(src)
	catalog.write_choices(src)
	catalog.write_traits(src)
	qdel(catalog)

// 只在建章时建立反向索引，禁止把读者的个人设置、当局名额或资格检查结果写入共享页面。
/datum/z121_character_catalog
	var/list/trait_sources = list()
	var/list/choice_names = list()
	var/list/choice_limits = list()
	var/list/conflicts = list()
	var/list/job_names = list()
	// 本人自检面板还包含秘密身份、任务标记和敌对阵营，不能直接公开整张表。
	var/static/list/private_traits = list(
		TRAIT_ASSASSIN, TRAIT_ASSASSIN_TARGET, TRAIT_GNOLL_HUNTED, TRAIT_MANIAC_AWOKEN,
		TRAIT_CABAL, TRAIT_HORDE, TRAIT_HERESIARCH, TRAIT_ZURCH, TRAIT_FORBIDDEN_RESEARCH,
		TRAIT_GANG_A, TRAIT_GANG_B, TRAIT_BLOODPOOL_BORN, TRAIT_VAMPBITE, TRAIT_POSSESSED,
	)

/datum/z121_character_catalog/proc/remember(list/index, key, value)
	if(!key || !value)
		return
	if(!index[key])
		index[key] = list()
	index[key] |= value

// 教程和特性说明沿用了聊天框标签。百科只保留文字和换行。
/datum/z121_character_catalog/proc/prose(value)
	if(!value)
		return ""
	var/static/regex/breaks = regex(@"<\/?br\s*\/?>", "gi")
	var/plain = GLOB.html_tags.Replace(breaks.Replace(value, "\n"), "")
	return "<p>[replacetext(html_encode(html_decode(plain)), "\n", "<br>")]</p>"

/datum/z121_character_catalog/proc/lines(heading, list/values)
	if(!length(values))
		return ""
	return z121_guide_section(heading, "<p>[html_encode(values.Join("、"))]</p>")

/datum/z121_character_catalog/proc/collect_backgrounds()
	for(var/path in GLOB.origins)
		var/datum/origin/origin = GLOB.origins[path]
		for(var/id in origin.origin_traits)
			remember(trait_sources, id, "出身 · [origin.name]")
	for(var/race_name in get_selectable_species())
		var/race_path = GLOB.species_list[race_name]
		if(!ispath(race_path, /datum/species))
			continue
		var/datum/species/race = new race_path()
		var/label = get_species_display_name(race_name)
		for(var/id in race.inherent_traits)
			remember(trait_sources, id, "种族 · [label]")
		for(var/path in race.restricted_virtues)
			remember(choice_limits, path, "种族 · [label]")
		for(var/path in race.restricted_quirks)
			remember(choice_limits, path, "种族 · [label]")
		qdel(race)
	remember(trait_sources, TRAIT_Z121_CUISINE, "研读《风味美食录》")
	remember(trait_sources, TRAIT_PETITE, "缩小术或群体缩小术（暂时）")

/datum/z121_character_catalog/proc/traits(list/ids, source_label)
	var/list/labels = list()
	for(var/id in ids)
		if(id in private_traits)
			continue
		var/label = get_rogue_trait_display(id)
		if(!label || (!GLOB.roguetraits[id] && label == id && text2ascii(label) < 128))
			continue
		labels |= label
		if(source_label)
			remember(trait_sources, id, source_label)
	return labels

/datum/z121_character_catalog/proc/stats(list/changes, ceiling = FALSE)
	var/list/labels = list()
	for(var/stat in changes)
		var/value = changes[stat]
		labels += "[get_stat_display_name(stat)] [!ceiling && value > 0 ? "+" : ""][value]"
	return lines(ceiling ? "出生属性上限" : "属性加成", labels)

/datum/z121_character_catalog/proc/skills(list/levels, bonus = FALSE)
	var/list/labels = list()
	for(var/key in levels)
		var/datum/skill/skill
		var/amount
		var/cap
		if(islist(key))
			var/list/block = key
			skill = block[1]
			amount = block[2]
			cap = block[3]
		else
			skill = key
			amount = levels[key]
		if(!ispath(skill, /datum/skill) || !isnum(amount))
			continue
		var/rank = bonus ? "[amount > 0 ? "+" : ""][amount]" : "[skill_to_string(amount)]（[amount] 级）"
		if(cap)
			rank += "（上限 [cap] 级）"
		labels += "[initial(skill.name)] [rank]"
	return lines(bonus ? "技能加成" : "技能等级", labels)

/datum/z121_character_catalog/proc/extras(list/languages, list/stash)
	var/list/known = list()
	for(var/datum/language/language as anything in languages)
		if(ispath(language, /datum/language))
			known |= initial(language.name)
	var/list/items = list()
	for(var/key in stash)
		items += get_stashed_item_display(key, stash[key])
	return lines("语言", known) + lines("藏匿物品", items)

/datum/z121_character_catalog/proc/races(list/paths) as list
	var/list/labels = list()
	for(var/datum/species/race as anything in paths)
		if(ispath(race, /datum/species))
			labels |= get_species_display_name(initial(race.name))
	return labels

/datum/z121_character_catalog/proc/requirements(list/sexes, list/ages, list/allowed, list/excluded, list/patrons)
	var/list/limits = list()
	if(length(sexes) == 1)
		limits += "性别为[sexes[1] == MALE ? "男性" : "女性"]"
	if(length(ages) && length(ALL_AGES_LIST - ages))
		var/list/labels = list()
		for(var/age in ages)
			labels += get_character_identity_display(age)
		limits += "年龄为[labels.Join("、")]"
	if(length(allowed) && length(RACES_ALL_KINDS - allowed))
		limits += "可选种族为[races(allowed).Join("、")]"
	if(length(excluded))
		limits += "排除[races(excluded).Join("、")]"
	if(length(patrons))
		var/list/gods = list()
		for(var/datum/patron/god as anything in patrons)
			if(ispath(god, /datum/patron) && initial(god.name))
				gods |= initial(god.name)
		if(length(gods))
			limits += "信仰为[gods.Join("、")]"
	return limits

/datum/z121_character_catalog/proc/blocked_choices(list/paths, source_label)
	var/list/labels = list()
	for(var/path in paths)
		if(choice_names[path])
			labels |= choice_names[path]
			remember(choice_limits, path, source_label)
	return lines("互斥的创角选项", labels)

/datum/z121_character_catalog/proc/write_jobs(datum/z121_guide_index/index)
	for(var/datum/job/job in SSjob.occupations)
		if(!istype(job, /datum/job/roguetown) || job.hidden_job || job.obsfuscated_job || job.antag_job || !job.class_setup_examine || (job.title in GLOB.villain_positions))
			continue
		if(!job.spawn_positions && !job.total_positions && !job.always_show_on_latechoices)
			continue
		var/title = job.display_title || get_job_title_display(job.title)
		if(!title)
			continue
		job_names[job.type] = title
		var/department = get_job_department_display(SSjob.bitflag_to_department(job.department_flag))
		var/body = prose(job.tutorial)
		if(istype(job, /datum/job/roguetown/jester))
			index.add_guide(/obj/item/recipe_book/z121_jobs, "job:[job.type]", title, department, body + "<p>力量、意志、体质、感知、智力、幸运……全都是问号！</p>", department)
			continue
		var/list/limits = requirements(job.allowed_sexes, job.allowed_ages, job.allowed_races, job.disallowed_races, job.allowed_patrons)
#ifdef USES_PQ
		var/pq_when = job.required ? "晚加入时" : ""
		if(!isnull(job.min_pq))
			limits += "[pq_when]最低 PQ [job.min_pq]"
		if(!isnull(job.max_pq))
			limits += "[pq_when]最高 PQ [job.max_pq]"
#endif
		if(job.minimal_player_age > 0)
			limits += "账号至少 [job.minimal_player_age] 天"
		if(job.whitelist_req)
			limits += "需要白名单资格"
		if(job.no_virtue)
			limits += "不授予创角美德"
		body += lines("选择条件", limits)
		body += blocked_choices(job.virtue_restrictions, title)
		body += blocked_choices(job.quirk_restrictions, title)
		body += blocked_choices(job.vice_restrictions, title)
		body += stats(job.job_stats) + stats(job.stat_ceilings, TRUE)
		var/list/perks = traits(job.job_traits, "职业 · [title]")
		body += lines("职业特性", perks)
		// 职业说明中列出的子职和实际选择池可能不同，按类型合并，保留各自的主职归属。
		var/list/paths = list()
		for(var/path in job.job_subclasses)
			paths |= path
		for(var/tag in job.advclass_cat_rolls)
			if(tag == CTAG_DISABLED || tag == CTAG_ALLCLASS)
				continue
			for(var/datum/advclass/role as anything in SSrole_class_handler.sorted_class_categories[tag])
				paths |= role.type
		var/list/children = list()
		var/list/counts = list()
		for(var/path in paths)
			var/datum/advclass/role = SSrole_class_handler.classes_by_type[path]
			if(!role?.name || role.maximum_possible_slots == 0 || role.pickprob <= 0 || (CTAG_DISABLED in role.category_tags))
				continue
			var/label = avoid_assoc_duplicate_keys(role.class_selection_name(), counts)
			children += label
			write_subclass(index, job, role, title, label)
		body += lines("子职业", children)
		body += "<p>实际资格、名额和可选分支以职业选择界面为准。</p>"
		index.add_guide(/obj/item/recipe_book/z121_jobs, "job:[job.type]", title, department, body, "[job.f_title]|[department]|[children.Join("|")]|[perks.Join("|")]")

/datum/z121_character_catalog/proc/write_subclass(datum/z121_guide_index/index, datum/job/job, datum/advclass/role, parent_title, label)
	var/title = "[label]（[parent_title]）"
	var/body = prose(role.tutorial) + prose(role.extra_context)
	var/category = get_class_category_display(role.class_select_category)
	if(category)
		body += "<p>选职分类为「[html_encode(category)]」。</p>"
	var/list/limits = requirements(role.allowed_sexes, role.allowed_ages, role.allowed_races, role.disallowed_races, role.allowed_patrons)
#ifdef USES_PQ
	if(role.min_pq != -100 && !isnull(role.min_pq))
		limits += "最低 PQ [role.min_pq]"
#endif
	if(role.maximum_possible_slots > 0)
		limits += "最多 [role.maximum_possible_slots] 人"
	if(role.pickprob < 100)
		limits += "符合条件后仍需随机抽取"
	body += lines("选择条件", limits)
	body += blocked_choices(role.virtue_restrictions, title)
	body += blocked_choices(role.vice_restrictions, title)
	body += stats(role.subclass_stats) + stats(role.adv_stat_ceiling, TRUE)
	var/list/perks = traits(role.traits_applied, "子职业 · [title]")
	body += lines("主职特性", traits(job.job_traits))
	body += lines("子职业特性", perks)
	var/list/grants = list()
	for(var/path in role.subclass_virtues)
		if(choice_names[path])
			grants += choice_names[path]
	body += lines("附带美德", grants)
	body += skills(role.subclass_skills)
	body += extras(role.subclass_languages, role.subclass_stashed_items)
	var/list/aspects = role.subclass_mage_aspects
	if(length(aspects))
		var/list/magic = list("主法相 [aspects["major"] || 0] 个", "次法相 [aspects["minor"] || 0] 个", "实用法术点 [aspects["utilities"] || 0] 点")
		if(aspects["mastery"])
			magic += "可使用精通法术"
		body += lines("法相与法术", magic)
	var/datum/class_age_mod/modifier = role.age_mod
	if(istype(modifier) && modifier.target_age)
		var/age = get_character_identity_display(modifier.target_age)
		var/list/bonuses = traits(modifier.traits_added, "子职业 · [title]（[age]）")
		if(length(aspects) && modifier.minor_mod)
			bonuses += "次法相 +[modifier.minor_mod]"
		if(length(aspects) && modifier.utility_mod)
			bonuses += "实用法术点 +[modifier.utility_mod]"
		body += z121_guide_section("[age]阶段的额外调整", "<p>以下调整仅在这个年龄段生效。技能若低于所列等级，会提升至该等级。</p>")
		body += stats(modifier.stat_mods) + skills(modifier.skill_mods) + lines("额外能力", bonuses)
	body += "<p>还需满足主职「[html_encode(parent_title)]」的条件。所列技能是子职业提供的基础等级，实际能力还会受角色背景和后续选择影响。</p>"
	index.add_guide(/obj/item/recipe_book/z121_jobs, "subjob:[job.type]:[role.type]", title, "子职业", body, "[parent_title]|[category]|[perks.Join("|")]")

/datum/z121_character_catalog/proc/write_traits(datum/z121_guide_index/index)
	var/list/skill_limits = list()
	for(var/skill_path in SSskills.all_skills)
		var/datum/skill/skill = SSskills.all_skills[skill_path]
		for(var/id in skill.trait_uncap)
			var/limit = skill.trait_uncap[id]
			remember(skill_limits, id, "[skill.name]可达[skill_to_string(limit)]（[limit] 级）")
	var/list/options = get_rogue_trait_options(GLOB.roguetraits - private_traits)
	for(var/label in options)
		var/id = options[label]
		if(!GLOB.roguetraits[id])
			continue
		var/list/sources = trait_sources[id]
		var/list/limits = skill_limits[id]
		var/body = prose(GLOB.roguetraits[id]) + lines("已知来源", sources)
		if(id == TRAIT_PETITE)
			body += "<p>潜行判定提高 1 级，最高为传奇，不改变已积累的经验。「小体型」美德和缩小法术各自另有速度 +1 的效果，速度加成不由特性本身提供。</p>"
		if(id == TRAIT_Z121_CUISINE)
			body += "<p>手持《风味美食录》研读 10 秒即可掌握。各道菜的投料顺序、用量和火候见「烹饪」中的「信义料理」。</p>"
		if(length(limits))
#ifdef USES_TRAIT_SKILL_GATING
			body += lines("技能上限", limits)
#else
			body += "<p>本服务器已关闭特性对技能等级上限的限制。</p>"
#endif
		index.add_guide(/obj/item/recipe_book/z121_traits, "trait:[id]", label, "角色特性", body, "[sources?.Join("|")]|[limits?.Join("|")]")
	for(var/path in GLOB.special_traits)
		var/datum/special_trait/special = GLOB.special_traits[path]
		if(!special.name || !special.greet_text || special.weight <= 0 || length(special.allowed_migrants))
			continue
		var/list/jobs = list()
		for(var/job_path in special.allowed_jobs)
			if(job_names[job_path])
				jobs |= job_names[job_path]
		if(length(special.allowed_jobs) && !length(jobs))
			continue
		var/body = prose(special.greet_text) + prose(special.req_text)
		body += lines("限定职业", jobs)
		body += lines("获得条件", requirements(special.allowed_sexes, special.allowed_ages, special.allowed_races, special.restricted_races, special.allowed_patrons))
		body += lines("互斥特性", traits(special.restricted_traits))
		body += "<p>角色满足条件后才会进入随机抽取范围。</p>"
		index.add_guide(/obj/item/recipe_book/z121_traits, "special:[path]", special.name, "随机特性", body, jobs.Join("|"))
