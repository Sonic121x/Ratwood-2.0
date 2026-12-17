/// 仅在管理窗口翻译，保留写入 initialize.log 的原文。
/proc/get_admin_init_log_display(log_text)
	if(!length(log_text))
		return "未发现初始化异常。"
	var/static/list/messages = list(
		"Path : " = "类型路径：",
		"Didn't call atom/Initialize()" = "未调用 atom/Initialize()",
		"Didn't return an Initialize hint" = "未返回初始化提示值",
		"Qdel'd in New()" = "在 New() 中被 qdel 删除",
		"Slept during Initialize()" = "在 Initialize() 期间休眠",
	)
	for(var/message in messages)
		log_text = replacetextEx(log_text, message, messages[message])
	return replacetext(html_encode(log_text), "\n", "<br>")

/proc/get_admin_faction_display(faction)
	var/static/list/names = list(
		"orcs" = "兽人",
		"undead" = "亡灵",
		"caves" = "洞穴",
		"wolfs" = "狼群",
		"rats" = "鼠群",
		"spiders" = "蜘蛛",
		"crabs" = "螃蟹",
		"deepone" = "深潜者",
		"infernal" = "炼狱",
		"dream" = "梦境",
		"trolls" = "巨魔",
	)
	return names[faction] || faction

/proc/get_admin_radio_filter_display(filter)
	var/static/list/labels = list(
		"_default" = "默认",
		RADIO_TO_AIRALARM = "发往空气警报器",
		RADIO_FROM_AIRALARM = "来自空气警报器",
		RADIO_SIGNALER = "信号器",
		RADIO_ATMOSIA = "大气系统",
		RADIO_AIRLOCK = "气闸",
		RADIO_MAGNETS = "磁铁",
	)
	return labels[filter] ? "[labels[filter]]（[html_encode(filter)]）" : html_encode(filter)

/proc/get_admin_sound_holder_display(holder)
	return holder == "NO_DATUM" ? "无关联对象（NO_DATUM）" : admin_html_name(holder)

/// 仅处理日志标题和位置字段。正文、账号以及检索、分页所用的原始键保持不变。
/proc/get_admin_log_header_display(value)
	var/log_marker = " (LOG #"
	var/log_pos = findlasttext(value, log_marker)
	var/suffix = ""
	if(log_pos)
		suffix = " (日志 #[copytext(value, log_pos + length(log_marker))]"
		value = copytext(value, 1, log_pos)
		// 账号字段从时间戳后的第 23 字节开始，与 pov_key_with_ckey_spans 一致。
		if(copytext(value, 1, 2) == "\[" && copytext(value, 23, 31) == "*no key*")
			value = "[copytext(value, 1, 23)]*无账号*[copytext(value, 31)]"
	var/static/list/locations = list("(UNKNOWN (?, ?, ?))" = "(未知位置 (?, ?, ?))", "(INVALID LOCATION)" = "(无效位置)")
	for(var/marker in locations)
		if(endswith(value, marker))
			value = "[copytext(value, 1, -length(marker))][locations[marker]]"
			break
	return log_normalize_html("[value][suffix]")

/// 叠加图层与逐行性能分析共用的统计行。类型路径、文件名和行号按原文显示。
/proc/get_admin_timing_display(entry, elapsed, count)
	return "[html_encode("[entry]")] 总耗时 [num2text(elapsed, 10)] 毫秒，调用 [count] 次，平均耗时 [num2text(elapsed / (count || 1), 99)] 毫秒"

/// 静默提示始终追加在堆栈末尾。只替换查看器的副本，保留服务器日志。
/proc/get_admin_silenced_runtime_display(list/lines, duration)
	var/list/display_lines = lines.Copy()
	display_lines[display_lines.len] = "  （接下来 [DisplayTimeText(duration, chinese = TRUE)] 内不再重复报告此错误。）"
	return display_lines
