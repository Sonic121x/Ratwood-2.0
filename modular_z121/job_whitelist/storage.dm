#define Z121_JOB_LIST_FILE "data/job_whitelist.json"
#define Z121_JOB_LIST_BACKUP "data/job_whitelist.json.bak"

/datum/z121_job_rules/proc/encode()
	return json_encode(list(
		"schema" = 1,
		"version" = version,
		"restricted" = restricted,
		"groups" = group_rows(),
		"grants" = grant_rows(permanent_only = TRUE),
	))

/datum/z121_job_whitelist/proc/decode_rules(text)
	var/list/data = safe_json_decode(text)
	if(!islist(data) || data["schema"] != 1 || !islist(data["groups"]) || !islist(data["grants"]))
		return
	var/datum/z121_job_rules/rules = new
	rules.version = data["version"]
	if(!isnum(rules.version) || rules.version < 0 || round(rules.version) != rules.version)
		return
	rules.restricted = parse_jobs(data["restricted"])
	if(isnull(rules.restricted))
		return
	var/static/regex/group_key = regex(@"^g:[1-9][0-9]*$")
	for(var/row in data["groups"])
		if(!islist(row))
			return
		var/id = row["id"]
		if(!istext(id) || !group_key.Find(id) || text2num(copytext(id, 3)) > rules.version || rules.groups[id])
			return
		var/list/group = parse_group(rules, id, row)
		if(!group)
			return
		rules.groups[id] = group
	for(var/row in data["grants"])
		if(!islist(row) || row["scope"] != "permanent")
			return
		var/account = z121_whitelist_account(row["account"])
		var/source = parse_source(rules, row)
		if(!account || account != row["account"] || !source || rules.members[source]?[account])
			return
		rules.set_grant(source, account, "permanent")
	rules.index_access()
	return rules

/datum/z121_job_whitelist/proc/load_rules()
	if(!fexists(Z121_JOB_LIST_FILE) && !fexists(Z121_JOB_LIST_BACKUP))
		current = new
		return
	if(fexists(Z121_JOB_LIST_FILE))
		current = decode_rules(file2text(Z121_JOB_LIST_FILE))
		if(current)
			return
	if(fexists(Z121_JOB_LIST_BACKUP))
		current = decode_rules(file2text(Z121_JOB_LIST_BACKUP))
	if(current)
		warning = "职业白名单主文件缺失或损坏，已从备份恢复。"
		if(!write_verified(Z121_JOB_LIST_FILE, current.encode()))
			warning += "主文件修复失败，请检查写入权限。"
	else
		current = new
		read_only = TRUE
		warning = "职业白名单和备份均无法读取，已暂停常规职业分配及名单写入。请恢复 data/job_whitelist.json 后重启。"
	log_admin(warning)
	log_world(warning)
	message_admins(warning)

/datum/z121_job_whitelist/proc/write_verified(path, text)
	if(IsAdminAdvancedProcCall() || !(path in list(Z121_JOB_LIST_FILE, Z121_JOB_LIST_BACKUP)))
		return FALSE
	rustg_file_write(text, path)
	return file2text(path) == text

/// 先确保有可恢复的旧版本，再写入并回读新版本。失败时不发布草稿。
/datum/z121_job_whitelist/proc/store_rules(datum/z121_job_rules/draft)
	if(read_only || draft.version != current.version + 1 || IsAdminAdvancedProcCall())
		return FALSE
	var/previous = current.encode()
	var/updated = draft.encode()
	if((!fexists(Z121_JOB_LIST_BACKUP) || file2text(Z121_JOB_LIST_BACKUP) != previous) && !write_verified(Z121_JOB_LIST_BACKUP, previous))
		return FALSE
	if(!write_verified(Z121_JOB_LIST_FILE, updated))
		if(!write_verified(Z121_JOB_LIST_FILE, previous))
			warning = "职业白名单主文件写入失败，保留当前权限和上次成功保存的备份。"
			message_admins(warning)
		return FALSE
	// 备份也保留最近一次撤权，避免重启时因回退到更早的名单恢复已撤销的权限。
	if(!write_verified(Z121_JOB_LIST_BACKUP, updated))
		var/restored = write_verified(Z121_JOB_LIST_FILE, previous)
		var/backup_restored = write_verified(Z121_JOB_LIST_BACKUP, previous)
		warning = "职业白名单备份更新失败，未应用变更。请检查服务器文件权限。"
		if(!restored || !backup_restored)
			warning += "磁盘回滚未完全成功，重启前请核对主文件及备份。"
		log_admin(warning)
		message_admins(warning)
		return FALSE
	current = draft
	warning = ""
	return TRUE

#undef Z121_JOB_LIST_FILE
#undef Z121_JOB_LIST_BACKUP
