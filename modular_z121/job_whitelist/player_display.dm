// 普通职业保留封禁、名额已满等更具体的原因。
/proc/z121_job_whitelist_status(account, job_title)
	return z121_job_whitelist_allows(account, job_title) ? JOB_AVAILABLE : JOB_UNAVAILABLE_Z121_WHITELIST

/proc/z121_job_whitelist_label(job_title)
	var/reason = html_encode(get_job_unavailable_error_message(JOB_UNAVAILABLE_Z121_WHITELIST, job_title))
	if(GLOB.z121_job_whitelist.read_only)
		return "<span title='[reason]'>白名单暂不可用</span>"
	return "<span title='[reason]'>需要职业白名单</span>"

// 撤销授权后保留原志愿。只在所有已选职业都被锁定时提示玩家改选。
/datum/preferences/proc/z121_all_job_preferences_locked()
	var/has_locked_job = FALSE
	for(var/job_title in job_preferences)
		if(!job_preferences[job_title])
			continue
		if(z121_job_whitelist_allows(parent?.ckey, job_title))
			return FALSE
		has_locked_job = TRUE
	return has_locked_job
