/proc/z121_whitelist_account(value)
	if(!istext(value) || length(value) > 64)
		return
	var/static/regex/invalid = regex(@"[^A-Za-z0-9_. -]")
	if(invalid.Find(value))
		return
	var/account = ckey(value)
	if(account && length(account) <= 32)
		return account

/datum/z121_job_whitelist/proc/parse_jobs(list/values)
	if(!islist(values) || length(values) > length(catalog))
		return
	var/list/titles = list()
	for(var/title in values)
		if(!istext(title) || !catalog[title] || (title in titles) || !isnull(values[title]))
			return
		titles += title
	return titles

/datum/z121_job_whitelist/proc/parse_group(datum/z121_job_rules/rules, id, list/row)
	var/group_name = row["name"]
	if(!istext(group_name))
		return
	group_name = trim(group_name)
	var/static/regex/invalid = regex(@"[<>[:cntrl:]]")
	if(!length(group_name) || length_char(group_name) > 32 || invalid.Find(group_name))
		return
	for(var/other_id in rules.groups)
		if(other_id != id && lowertext(rules.groups[other_id]["name"]) == lowertext(group_name))
			return
	var/list/jobs = parse_jobs(row["jobs"])
	if(isnull(jobs))
		return
	return list("id" = id, "name" = group_name, "jobs" = jobs)

/datum/z121_job_whitelist/proc/parse_source(datum/z121_job_rules/rules, list/row)
	var/source = row["key"]
	if(!istext(source))
		return
	if(row["kind"] == "job" && catalog[source])
		return source
	if(row["kind"] == "group" && rules.groups[source])
		return source

/datum/z121_job_rules/proc/set_grant(source, account, scope)
	if(!members[source])
		members[source] = list()
	members[source][account] = scope

/datum/z121_job_whitelist/proc/apply_edit(datum/z121_job_rules/draft, action, list/params)
	switch(action)
		if("save_jobs")
			var/list/titles = parse_jobs(params["jobs"])
			if(isnull(titles))
				return "受限职业列表无效，请刷新后重试。"
			draft.restricted = titles

		if("save_group", "delete_group")
			var/id = params["id"]
			if(!istext(id) || (id != "" && !draft.groups[id]))
				return "该权限组不存在，请刷新后重试。"
			if(action == "delete_group")
				if(!id)
					return "请选择要删除的权限组。"
				draft.groups -= id
				draft.members -= id
				return
			if(!id)
				id = "g:[draft.version]"
			var/list/group = parse_group(draft, id, params)
			if(!group)
				return "请核对组内职业及组名。组名须唯一，限 1 至 32 个字符，不能包含尖括号和控制字符。"
			if(!islist(params["members"]))
				return "权限组成员列表无效。"
			draft.groups[id] = group
			draft.members -= id
			for(var/row in params["members"])
				if(!islist(row) || !(row["scope"] in list("permanent", "round")))
					return "成员授权期限无效。"
				var/account = z121_whitelist_account(row["account"])
				if(!account || draft.members[id]?[account])
					return "成员列表含有无效或重复的 BYOND 账号。"
				draft.set_grant(id, account, row["scope"])

		if("save_player")
			var/account = z121_whitelist_account(params["account"])
			if(!account || !islist(params["grants"]))
				return "请核对 BYOND 账号及授权列表。"
			// 只替换目标账号的直接授权与组成员资格，保留其他账号的全部来源。
			for(var/source in draft.members.Copy())
				var/list/accounts = draft.members[source]
				accounts -= account
				if(!length(accounts))
					draft.members -= source
			for(var/row in params["grants"])
				if(!islist(row) || !(row["scope"] in list("permanent", "round")))
					return "玩家授权期限无效。"
				var/source = parse_source(draft, row)
				if(!source || draft.members[source]?[account])
					return "存在未知或重复的授权项目，请刷新后重试。"
				draft.set_grant(source, account, row["scope"])
		else
			return "未知的职业白名单操作。"

/// 确认与审计使用同一份服务端差异，不依赖面板传入的摘要。
/datum/z121_job_changes
	var/list/entries = list()
	var/list/notices = list()
	var/list/empty_titles = list()
	var/revocations = 0
	var/deleted_group

/datum/z121_job_changes/proc/record(account, source, description)
	entries += "[account]（[source]）[description]"
	if(!notices[account])
		notices[account] = list()
	notices[account] += description

/datum/z121_job_changes/proc/describe_titles(list/titles)
	var/list/names = list()
	for(var/title in titles)
		names += get_job_title_display(title)
	return names.Join("、")

/datum/z121_job_changes/proc/describe_scope(scope)
	if(scope == "permanent")
		return "长期"
	if(scope == "round")
		return "仅本局"
	return "未授权"

/datum/z121_job_changes/proc/compare(datum/z121_job_rules/before, datum/z121_job_rules/after)
	for(var/title in after.restricted - before.restricted)
		entries += "启用职业限制 [get_job_title_display(title)]（[title]）"
		if(!length(after.access[title]))
			empty_titles += title
	for(var/title in before.restricted - after.restricted)
		entries += "关闭职业限制 [get_job_title_display(title)]（[title]）"

	for(var/id in (before.groups | after.groups))
		var/list/old_group = before.groups[id]
		var/list/new_group = after.groups[id]
		var/list/details = list()
		if(!new_group)
			deleted_group = old_group["name"]
			details += "删除权限组「[deleted_group]」"
		else
			if(!old_group)
				details += "创建权限组「[new_group["name"]]」"
			else if(old_group["name"] != new_group["name"])
				details += "权限组「[old_group["name"]]」更名为「[new_group["name"]]」"
			var/list/old_jobs = old_group?["jobs"] || list()
			var/list/added = new_group["jobs"] - old_jobs
			var/list/removed = old_jobs - new_group["jobs"]
			if(length(added))
				details += "「[new_group["name"]]」新增 [describe_titles(added)]"
			if(length(removed))
				details += "「[new_group["name"]]」移除 [describe_titles(removed)]"
				revocations += length(removed) * length(before.members[id])
		if(length(details))
			var/change = details.Join("，")
			var/list/jobs = new_group?["jobs"] || old_group["jobs"]
			entries += "[id] [change]，职业键 [jobs.Join(", ")]"
			// 新增或移除的成员在下方按授权期限单独记录。
			for(var/account in before.members[id])
				if(after.members[id]?[account])
					record(account, id, "[change]（[describe_scope(after.members[id][account])]）")

	for(var/source in (before.members | after.members))
		var/list/old_accounts = before.members[source] || list()
		var/list/new_accounts = after.members[source] || list()
		var/list/group = after.groups[source] || before.groups[source]
		var/label = group ? "权限组「[group["name"]]」" : "职业「[get_job_title_display(source)]」"
		for(var/account in (old_accounts | new_accounts))
			var/old_scope = old_accounts[account]
			var/new_scope = new_accounts[account]
			if(old_scope == new_scope)
				continue
			if(old_scope)
				revocations++
			record(account, source, "[label] [describe_scope(old_scope)] → [describe_scope(new_scope)]")

/datum/z121_job_changes/proc/confirmation()
	var/list/risks = list()
	if(deleted_group)
		risks += "将删除权限组「[deleted_group]」，该组提供的全部授权会失效。"
	if(revocations > 1)
		risks += "本次将撤销或变更 [revocations] 项已有授权。"
	if(length(empty_titles))
		risks += "[describe_titles(empty_titles)] 暂无授权玩家，启用后岗位将保持空缺。"
	if(length(risks))
		return risks.Join("\n")

/datum/z121_job_changes/proc/notify_players()
	for(var/account in notices)
		var/client/player = GLOB.directory[account]
		if(player)
			var/list/lines = notices[account]
			to_chat(player, span_notice("你的职业白名单已更新。[html_encode(lines.Join("。"))]。"))
