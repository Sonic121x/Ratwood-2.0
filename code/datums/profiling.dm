//these are real globals so you can use profiling to profile early world init stuff.
GLOBAL_REAL_VAR(list/PROFILE_STORE)
GLOBAL_REAL_VAR(PROFILE_LINE)
GLOBAL_REAL_VAR(PROFILE_FILE)
GLOBAL_REAL_VAR(PROFILE_SLEEPCHECK)
GLOBAL_REAL_VAR(PROFILE_TIME)


/proc/profile_show(user, sort = /proc/cmp_profile_avg_time_dsc)
	sortTim(PROFILE_STORE, sort, TRUE)

	var/list/lines = list()

	for (var/entry in PROFILE_STORE)
		var/list/data = PROFILE_STORE[entry]
		lines += get_admin_timing_display(entry, data[PROFILE_ITEM_TIME], data[PROFILE_ITEM_COUNT])

	user << browse(admin_html_page("逐行性能分析", "<ol><li>[lines.Join("</li><li>")]</li></ol>"), "window=[url_encode(GUID())]") // 自定义修改：使用完整的 UTF-8 页面显示逐行性能分析。
