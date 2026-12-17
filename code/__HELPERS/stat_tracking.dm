/proc/render_stats(list/stats, user, sort = /proc/cmp_generic_stat_item_time)
	sortTim(stats, sort, TRUE)

	var/list/lines = list()

	for (var/entry in stats)
		var/list/data = stats[entry]
		lines += user ? get_admin_timing_display(entry, data[STAT_ENTRY_TIME], data[STAT_ENTRY_COUNT]) : "[entry] => [num2text(data[STAT_ENTRY_TIME], 10)]ms ([data[STAT_ENTRY_COUNT]]) (avg:[num2text(data[STAT_ENTRY_TIME]/(data[STAT_ENTRY_COUNT] || 1), 99)])"

	if (user)
		user << browse(admin_html_page("叠加图层日志", "<ol><li>[lines.Join("</li><li>")]</li></ol>"), "window=[url_encode("stats:[REF(stats)]")]") // 自定义修改：使用完整的 UTF-8 页面显示叠加图层日志。

	. = lines.Join("\n")
