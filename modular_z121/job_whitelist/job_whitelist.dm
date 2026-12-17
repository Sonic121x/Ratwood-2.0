// 参考 Bubberstation 1dc8656aebf 的 modular_zubbers/code/modules/job_exempt/job_exempt.dm。
// 职业白名单只增加入职条件，不豁免时长、PQ、旧白名单或职业封禁。
GLOBAL_DATUM_INIT(z121_job_whitelist, /datum/z121_job_whitelist, new)
GLOBAL_PROTECT(z121_job_whitelist)

/datum/z121_job_whitelist
	/// 原始 job.title -> 中文部门名。地图改名、角色性别与当前空缺数量不改变授权键。
	var/list/catalog = list()
	var/datum/z121_job_rules/current
	var/read_only = FALSE
	var/warning = ""

/datum/z121_job_whitelist/proc/initialize()
	if(current)
		return
	var/list/departments = list(
		"Nobles" = GLOB.noble_positions,
		"Courtiers" = GLOB.courtier_positions,
		"Garrison" = GLOB.garrison_positions,
		"Church" = GLOB.church_positions,
		"Inquisition" = GLOB.inquisition_positions,
		"Yeomen" = GLOB.yeoman_positions,
		"Peasants" = GLOB.peasant_positions,
		"Wanderers" = GLOB.wanderer_positions,
		"Sidefolk" = GLOB.youngfolk_positions,
		"Tribe" = GLOB.tribal_positions,
	)
	for(var/department in departments)
		for(var/title in departments[department])
			if(SSjob.name_occupations[title] && !(title in GLOB.villain_positions))
				catalog[title] = get_job_department_display(department)

	// 开局菜单还会列出未在迟入分类表中登记的常规职业，如 Prisoner (Town)。
	for(var/datum/job/job in SSjob.occupations)
		if(catalog[job.title] || (job.title in GLOB.villain_positions) || istype(job, /datum/job/roguetown/migrant) || istype(job, /datum/job/roguetown/heartfelt))
			continue
		if(!(job.department_flag in list(NOBLEMEN, COURTIERS, GARRISON, CHURCHMEN, INQUISITION, YEOMEN, GUILDSMEN, PEASANTS, WANDERERS, YOUNGFOLK, TRIBAL)))
			continue
		if(initial(job.spawn_positions) || initial(job.total_positions))
			catalog[job.title] = get_job_department_display(SSjob.bitflag_to_department(job.department_flag))
	load_rules()

/proc/z121_job_whitelist_allows(account, job_title)
	var/datum/z121_job_whitelist/manager = GLOB.z121_job_whitelist
	if(!manager.catalog[job_title])
		return TRUE
	if(manager.read_only)
		return FALSE
	var/list/allowed = manager.current?.access?[job_title]
	if(isnull(allowed))
		return TRUE
	return account && allowed[ckey(account)]

/// 每次编辑在副本中完成。按授权来源存储，避免删除某一组时误删其他授权。
/datum/z121_job_rules
	var/version = 0
	var/list/restricted = list()
	/// g:版本号 -> {id, name, jobs}。组名可变，ID 不重用。
	var/list/groups = list()
	/// 原始职位名或权限组 ID -> (ckey -> permanent / round)
	var/list/members = list()
	/// 只缓存受限职业。未登记表示开放，空表表示无人可选。
	var/list/access = list()

/datum/z121_job_rules/proc/copy_for_edit()
	var/datum/z121_job_rules/draft = new
	draft.version = version + 1
	draft.restricted = restricted
	draft.groups = groups.Copy()
	draft.members = deep_copy_list_alt(members)
	return draft

/datum/z121_job_rules/proc/index_access()
	access = list()
	for(var/title in restricted)
		access[title] = list()
	for(var/source in members)
		var/list/titles = groups[source]?["jobs"] || list(source)
		for(var/title in titles)
			var/list/allowed = access[title]
			if(isnull(allowed))
				continue
			for(var/account in members[source])
				allowed[account] = TRUE

/datum/z121_job_rules/proc/grant_rows(permanent_only = FALSE)
	var/list/rows = list()
	for(var/source in members)
		var/list/accounts = members[source]
		for(var/account in accounts)
			var/scope = accounts[account]
			if(permanent_only && scope != "permanent")
				continue
			rows += list(list("account" = account, "kind" = groups[source] ? "group" : "job", "key" = source, "scope" = scope))
	return rows

/datum/z121_job_rules/proc/group_rows()
	var/list/rows = list()
	for(var/id in groups)
		rows += list(groups[id])
	return rows
