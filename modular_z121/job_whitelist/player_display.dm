// 普通职业保留封禁、名额已满等更具体的原因。
/proc/z121_job_whitelist_status(account, job_title)
	return z121_job_whitelist_allows(account, job_title) ? JOB_AVAILABLE : JOB_UNAVAILABLE_Z121_WHITELIST

/proc/z121_job_access_message(reason, job_title)
	if(reason == JOB_UNAVAILABLE_BANNED)
		return "你目前被禁止扮演[get_job_title_display(job_title)]。"
	if(GLOB.z121_job_whitelist.read_only)
		return "职业白名单暂时无法读取，请联系管理员。"
	return "「[get_job_title_display(job_title)]」需要职业白名单。你尚未获得该职业的游玩资格，请联系管理员申请。"

/mob/dead/new_player/proc/z121_notify_latejoin_failure(rank)
	var/reason = z121_job_whitelist_allows(ckey, rank) ? JOB_UNAVAILABLE_GENERIC : JOB_UNAVAILABLE_Z121_WHITELIST
	to_chat(src, span_warning(get_job_unavailable_error_message(reason, rank)))

/mob/dead/new_player/proc/z121_reject_locked_preferences()
	if(!ineligible_for_roles)
		to_chat(src, span_warning("你选择的职业都需要职业白名单，请改选其他职业或联系管理员申请。"))
	ineligible_for_roles = TRUE
	ready = PLAYER_NOT_READY
	return FALSE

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
