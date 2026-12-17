// 封禁列表混用职业、反派和权限键。Bandit 等同名键在此指反派。
/proc/get_ban_role_display(role)
	switch(role)
		if("Server")
			return "服务器"
		if("Appearance")
			return "外观设置"
		if("Emote")
			return "表情动作"
		if("Deadchat")
			return "幽灵聊天"
		if("Observer")
			return "观察者"
		if(ROLE_DELF)
			return get_species_display_name(role)
		if(ROLE_MANIAC)
			return "[get_special_role_display(role)]（反派）"
	var/special_role = get_antag_category_display(role)
	if(special_role != role)
		return special_role
	// 整组勾选时，封禁记录也可能包含分组键。
	var/department = get_job_department_display(role)
	if(department != role)
		return department
	var/datum/job/job = SSjob.GetJob(role)
	return job ? get_loadout_job_display(job.type) : get_job_title_display(role)

/proc/format_ban_roles(list/roles, separator = "、")
	var/list/labels = list()
	for(var/role in roles)
		labels += get_ban_role_display(role)
	return jointext(labels, separator)

/proc/get_ban_field_display(field)
	var/static/list/labels = list("Key" = "账号", "Applies to admins" = "适用于管理员", "Duration" = "封禁时长", "Reason" = "封禁原因")
	return labels[field] || field

/proc/get_ban_duration_display(duration, interval)
	if(isnull(duration) || duration == "")
		return "永久"
	var/static/list/units = list("SECOND" = "秒", "MINUTE" = "分钟", "HOUR" = "小时", "DAY" = "天", "WEEK" = "周", "MONTH" = "个月", "YEAR" = "年")
	return "[duration] [units[interval] || interval]"
