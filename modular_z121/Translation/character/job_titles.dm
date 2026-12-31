/datum/advclass/proc/class_selection_name()
	return get_advclass_name_display(name)

/proc/get_advclass_name_display(raw_name)
	if(!istext(raw_name))
		return raw_name
	if(raw_name == /datum/advclass/watchcaptain/watchcaptain::name && SSmapping?.current_map?.map_name == "Pilgrim")
		return get_job_title_display(/datum/job/roguetown/watchcaptain::title)
	var/static/list/names = list(
		"Atgervi Varangian" = "阿特格维瓦兰吉安战士",
		"Atgervi Shaman" = "阿特格维萨满",
		"Gronnic Nöküd" = "格隆恩那兀惕",
		"Kheshig Bahadur" = "怯薛勇士",
		"Hammerholdian Privateer" = "铁锤堡私掠者",
		"Fjall Járnklæddur" = "菲亚尔铁甲卫",
	)
	return names[raw_name] || raw_name

/proc/advclass_option_label(label, list/options, datum/advclass/class_value)
	if(label in options && options[label] != class_value)
		return "[label]（[ispath(class_value) ? class_value : class_value.type]）"
	return label

/proc/add_translated_role_option(list/options, list/label_counts, base_label, value)
	if(!base_label)
		return null
	var/label = avoid_assoc_duplicate_keys(base_label, label_counts)
	while(label in options)
		label = avoid_assoc_duplicate_keys(base_label, label_counts)
	options[label] = value
	return label

/proc/input_advclass(client/player, list/possible_classes, prompt, window_title)
	if(!player || !length(possible_classes))
		return null
	var/list/options = list()
	var/list/label_counts = list()
	for(var/datum/advclass/candidate in possible_classes)
		add_translated_role_option(options, label_counts, candidate.class_selection_name() || "[candidate]", candidate)
	var/choice = input(player, prompt, window_title) as null|anything in options
	return choice ? options[choice] : null

/proc/get_migrant_wave_display(wave_type)
	var/datum/migrant_wave/wave = MIGRANT_WAVE(wave_type)
	return wave?.name || "[wave_type]"

/proc/input_migrant_wave(mob/user)
	if(!length(GLOB.migrant_waves))
		return null
	var/list/options = list()
	var/list/label_counts = list()
	for(var/wave_type in GLOB.migrant_waves)
		add_translated_role_option(options, label_counts, get_migrant_wave_display(wave_type), wave_type)
	var/choice = input(user, "选择要强制生成的移民批次：", "移民") as null|anything in options
	return choice ? options[choice] : null

/datum/advclass/steward/class_selection_name()
	return "宫廷总管"

/datum/advclass/pick_everything/class_selection_name()
	return "自由选择职业"

/proc/get_class_category_display(category)
	switch(category)
		if(CLASS_CAT_CLERIC)
			return "神职者"
		if(CLASS_CAT_MAGE)
			return "法师"
		if(CLASS_CAT_NOBLE)
			return "贵族"
		if(CLASS_CAT_RANGER)
			return "游侠"
		if(CLASS_CAT_ROGUE)
			return "游荡者"
		if(CLASS_CAT_WARRIOR)
			return "战士"
		if(CLASS_CAT_NOMAD)
			return "游牧民"
		if(CLASS_CAT_TRADER)
			return "商贩"
		if(CLASS_CAT_ACCURSED)
			return "受诅者"
		if(CLASS_CAT_ETRUSCA)
			return "伊特鲁斯卡"
		if(CLASS_CAT_FERENTIA)
			return "费伦提亚"
		if(CLASS_CAT_GRENZELHOFT)
			return "格伦泽尔霍夫特"
		if(CLASS_CAT_NALEDI)
			return "纳莱迪"
		if(CLASS_CAT_ZYBANTU)
			return "兹班图"
		if(CLASS_CAT_AAVNR)
			return "阿瓦尔"
		if(CLASS_CAT_HAMMERHOLD)
			return "铁锤堡"
		if(CLASS_CAT_GRONN)
			return "格隆恩"
		if(CLASS_CAT_OTAVA)
			return "奥塔瓦"
		if(CLASS_CAT_KAZENGUN)
			return "风郡"
		if(CLASS_CAT_RACIAL)
			return "种族专属"
		if(CLASS_CAT_HFT_COURT)
			return "上层宫廷"
		if(CLASS_CAT_HFT_GUARD)
			return "府卫"
		if(CLASS_CAT_HFT_WORKER)
			return "劳工"
		if(SOCIAL_RANK_MINOR_NOBLE)
			return "小贵族"
	return category

/datum/job/roguetown/magician
	display_title = "宫廷法师"

/datum/job/roguetown/zizocultist
	display_title = "齐佐教徒"

/datum/job/roguetown/wapprentice
	display_title = "魔法师助手"

/datum/job/roguetown/chaplain
	display_title = "宫廷司祭"

/datum/job/roguetown/druid
	display_title = "德鲁伊"

/datum/job/roguetown/keeper
	display_title = "守护人"

/datum/job/roguetown/councillor
	display_title = "参议"

/datum/job/roguetown/monk
	display_title = "侍僧"

/datum/job/roguetown/martyr
	display_title = "殉道者"

/datum/job/roguetown/templar
	display_title = "圣堂武士"

/datum/job/roguetown/dungeoneer
	display_title = "典狱官"

/datum/job/roguetown/baron_retainer
	display_title = "男爵家臣"

/datum/job/roguetown/sergeant
	display_title = "军士长"
	f_title = "女军士长"

/datum/job/roguetown/squire
	display_title = "侍从"

/datum/job/roguetown/vanguard
	display_title = "先锋守卒"

/datum/job/roguetown/marshal
	display_title = "执法官"

/datum/job/roguetown/baron
	display_title = "男爵"

/datum/job/roguetown/tribalshaman
	display_title = "部落萨满"

/datum/job/roguetown/lord
	display_title = "大公"

/datum/job/roguetown/prince
	display_title = "王子"

/datum/job/roguetown/hand
	display_title = "执政之手"

/datum/job/roguetown/exlady
	display_title = "寡居王配"

/datum/job/roguetown/archivist
	display_title = "档案官"

/datum/job/roguetown/crier
	display_title = "镇报官"

/datum/job/roguetown/guildmaster
	display_title = "工匠行会长"

/datum/job/roguetown/guildsman
	display_title = "行会工匠"

/datum/job/roguetown/prisonerr
	display_title = "囚犯（城镇）"

/datum/job/roguetown/bandit
	display_title = "自由民"

/datum/job/roguetown/wretch
	display_title = "弃民"

/datum/job/roguetown/heartfelt/hand
	display_title = "赤心执政之手"

/datum/job/roguetown/heartfelt/lord
	display_title = "赤心领主"

/datum/job/roguetown/goblin
	display_title = "哥布林"

/datum/job/roguetown/greater_skeleton
	display_title = "高等骷髅"

/datum/job/roguetown/greater_skeleton/lich
	display_title = "强化骷髅"

/datum/job/roguetown/vampire_guard
	display_title = "吸血鬼卫兵"

/datum/job/roguetown/vampire_servant
	display_title = "吸血鬼仆从"

/datum/job/roguetown/vampire_spawn
	display_title = "吸血鬼衍体"

/datum/job/roguetown/tester
	display_title = "测试员"

/proc/get_job_title_display(job_title)
	if(!job_title)
		return job_title
	var/datum/job/job = SSjob.GetJob(job_title)
	if(job?.display_title)
		return job.display_title
	var/static/list/fallback_titles = list(
		"Mortician" = "殡葬师", "Guild Handler" = "行会经办人", "Confessor" = "告解官",
		"Scribe" = "抄写官", "Miner" = "矿工", "Hunter" = "猎人", "Fisher" = "渔夫",
		"Lumberjack" = "樵夫", "Villager" = "村民", "Nightmaster" = "夜主",
		"Prisoner" = "囚犯", "Pilgrim" = "朝圣者", "Skeleton" = "骷髅",
		"Grenzelhoft Mercenary" = "格伦泽尔霍夫特佣兵", "Desert Rider Mercenary" = "沙海骑手佣兵",
		"Headslave" = "奴隶总管（未匹配职业）",
		"AI" = "人工智能", "Cyborg" = "半机械人", ROLE_PAI = "个人智能助理",
		"Assistant" = "助手", "Captain" = "站长", "Head of Personnel" = "人事主管",
		"Bartender" = "酒保", "Cook" = "厨师", "Botanist" = "植物学家",
		"Quartermaster" = "军需官", "Cargo Technician" = "货运技师", "Shaft Miner" = "矿工",
		"Clown" = "小丑", "Mime" = "默剧演员", "Janitor" = "清洁工",
		"Curator" = "馆长", "Lawyer" = "律师", "Chaplain" = "牧师",
		"Chief Engineer" = "总工程师", "Station Engineer" = "空间站工程师", "Atmospheric Technician" = "大气技师",
		"Chief Medical Officer" = "医疗主管", "Medical Doctor" = "医生", "Chemist" = "化学家",
		"Geneticist" = "遗传学家", "Virologist" = "病毒学家", "Research Director" = "科研主管",
		"Scientist" = "科学家", "Roboticist" = "机器人工程师", "Head of Security" = "安保主管",
		"Warden" = "典狱长", "Detective" = "侦探", "Security Officer" = "安保员"
	)
	return fallback_titles[job_title] || job_title

/proc/get_loadout_job_display(datum/job/job_type)
	var/datum/job/current_job = SSjob.GetJobType(job_type)
	var/base_title = initial(job_type.display_title) || get_job_title_display(initial(job_type.title))
	// 地图可能把不同职业改成同一个称号，保留原职业名供管理员区分。
	if(current_job?.display_title && current_job.display_title != base_title)
		return "[current_job.display_title]（[base_title]）"
	return base_title

/proc/get_loadout_migrant_display(datum/migrant_role/role_type)
	var/role_name = initial(role_type.name)
	// 同名移民只在管理员的配置界面区分来源和隐藏身份。
	switch(role_type)
		if(/datum/migrant_role/grenzel/envoy)
			role_name = "格伦泽尔霍夫特[role_name]"
		if(/datum/migrant_role/otavan/envoy)
			role_name = "奥塔万[role_name]"
		if(/datum/migrant_role/werewolf)
			role_name = /datum/migrant_wave/werewolf::name
		if(/datum/migrant_role/vampire)
			role_name = /datum/migrant_wave/vampire::name
	return "[role_name]（移民）"

/proc/add_loadout_job_option(list/options, job_type)
	var/base_label = ispath(job_type, /datum/migrant_role) ? get_loadout_migrant_display(job_type) : get_loadout_job_display(job_type)
	var/label = base_label
	var/index = 1
	while(label in options)
		index++
		label = "[base_label]（[index]）"
	options[label] = job_type

/proc/get_loadout_role_key(job_type)
	if(ispath(job_type, /datum/migrant_role))
		return /datum/job/roguetown/migrant::title
	var/datum/job/job = job_type
	return initial(job.title)

/proc/get_playtime_category_display(category)
	var/static/list/names = list(
		EXP_TYPE_LIVING = "生存", EXP_TYPE_GHOST = "幽灵", EXP_TYPE_ADMIN = "管理员",
		EXP_TYPE_CREW = "船员", EXP_TYPE_COMMAND = "指挥", EXP_TYPE_ENGINEERING = "工程",
		EXP_TYPE_MEDICAL = "医疗", EXP_TYPE_SCIENCE = "科研", EXP_TYPE_SUPPLY = "后勤",
		EXP_TYPE_SECURITY = "安保", EXP_TYPE_SILICON = "硅基", EXP_TYPE_SERVICE = "服务",
		EXP_TYPE_ANTAG = "反派", EXP_TYPE_SPECIAL = "特殊角色",
		"Lifebringer" = "生命使者", "Ash Walker" = "灰烬行者", "Exile" = "流放者",
		"Servant Golem" = "仆役魔像", "Free Golem" = "自由魔像", "Hermit" = "隐士",
		"Translocated Vet" = "被传送的兽医", "Escaped Prisoner" = "越狱囚犯",
		"Hotel Staff" = "酒店员工", "SuperFriend" = "超级好友",
		"Space Syndicate" = "太空辛迪加成员", "Ancient Crew" = "古代船员",
		"Space Doctor" = "太空医生", "Space Bartender" = "太空酒保", "Beach Bum" = "海滩游民",
		"Skeleton" = "骷髅", "Zombie" = "僵尸", "Space Bar Patron" = "太空酒吧常客",
		"Lavaland Syndicate" = "熔岩星辛迪加成员", "Ghost Role" = "幽灵角色",
	)
	return names[category] || get_job_title_display(category)

/proc/input_assigned_job(mob/user, current_job)
	return input_job_title(user, sortList(get_all_jobs()), "选择新职业", "分配职业", current_job)

/proc/input_job_title(mob/user, list/job_titles, prompt, window_title, current_job = null)
	if(!length(job_titles))
		return null
	var/list/options = list()
	var/list/label_counts = list()
	var/default_label
	for(var/job_title in job_titles)
		var/label = add_translated_role_option(options, label_counts, get_job_title_display(job_title), job_title)
		if(job_title == current_job)
			default_label = label
	var/choice = input(user, prompt, window_title, default_label) as null|anything in options
	return choice ? options[choice] : null

/proc/get_job_department_display(department)
	var/static/list/department_names = list(
		"Noblemen" = "贵族",
		"Nobles" = "贵族",
		"Courtiers" = "廷臣",
		"Garrison" = "驻军",
		"Church" = "教会",
		"Inquisition" = "宗教审判所",
		"Dreamers" = "梦者",
		"Yeomen" = "自耕民",
		"Guildsmen" = "行会成员",
		"Peasants" = "农民",
		"Sidefolk" = "边缘居民",
		"Wanderers" = "漫游者",
		"WANDERERS" = "漫游者",
		"Mercenaries" = "佣兵",
		"Youngfolk" = "边缘居民",
		"Abstract" = "其他权限",
		"Ghost and Other Roles" = "幽灵与其他角色",
		"Antagonist Positions" = "反派角色",
		"Tribe" = "部族",
	)
	return department_names[department] || department

/proc/format_eligible_jobs(list/job_titles)
	var/list/display_titles = list()
	for(var/job_title in job_titles)
		display_titles += get_job_title_display(job_title)
	return english_list(display_titles, nothing_text = "无", and_text = "或", comma_text = "、")
