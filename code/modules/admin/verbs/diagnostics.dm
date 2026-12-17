/client/proc/fix_next_move()
	set category = "调试"
	set name = "解除所有人行动冻结"
	var/largest_move_time = 0
	var/largest_click_time = 0
	var/mob/largest_move_mob = null
	var/mob/largest_click_mob = null
	for(var/mob/M in world)
		if(!M.client)
			continue
		if(M.next_move >= largest_move_time)
			largest_move_mob = M
			if(M.next_move > world.time)
				largest_move_time = M.next_move - world.time
			else
				largest_move_time = 1
		if(M.next_click >= largest_click_time)
			largest_click_mob = M
			if(M.next_click > world.time)
				largest_click_time = M.next_click - world.time
			else
				largest_click_time = 0
		log_admin("DEBUG: [key_name(M)]  next_move = [M.next_move]  lastDblClick = [M.next_click]  world.time = [world.time]")
		M.next_move = 1
		M.next_click = 0
	message_admins("[ADMIN_LOOKUPFLW(largest_move_mob)] 的移动延迟最长，为 [largest_move_time] 帧／[DisplayTimeText(largest_move_time, chinese = TRUE)]！")
	message_admins("[ADMIN_LOOKUPFLW(largest_click_mob)] 的点击延迟最长，为 [largest_click_time] 帧／[DisplayTimeText(largest_click_time, chinese = TRUE)]！")
	message_admins("世界时间（world.time）为 [world.time]。")
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Unfreeze Everyone") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!
	return

/client/proc/radio_report()
	set category = "调试"
	set name = "无线电报告"

	var/output = "<b>无线电报告</b><hr>" // 自定义修改：由管理页面统一声明字符集
	for (var/fq in SSradio.frequencies)
		output += "<b>频率：[fq]</b><br>"
		var/datum/radio_frequency/fqs = SSradio.frequencies[fq]
		if (!fqs)
			output += "&nbsp;&nbsp;<b>错误</b><br>"
			continue
		for (var/filter in fqs.devices)
			var/list/f = fqs.devices[filter]
			if (!f)
				output += "&nbsp;&nbsp;[get_admin_radio_filter_display(filter)]：错误<br>"
				continue
			output += "&nbsp;&nbsp;[get_admin_radio_filter_display(filter)]：[f.len]<br>"
			for (var/device in f)
				if (istype(device, /atom))
					var/atom/A = device
					output += "&nbsp;&nbsp;&nbsp;&nbsp;[admin_html_name(A)] ([admin_html_coords(A)])<br>"
				else
					output += "&nbsp;&nbsp;&nbsp;&nbsp;[admin_html_name(device)]<br>"

	usr << browse(admin_html_page("无线电报告", output),"window=radioreport") // 自定义修改：以完整 UTF-8 页面显示无线电报告
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Show Radio Report") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!

/client/proc/reload_admins()
	set name = "重新加载管理员"
	set category = "Server"

	if(!src.holder)
		return

	var/confirm = alert(src, "确定要重新加载所有管理员吗？", "确认", "是", "否")
	if(confirm !="是")
		return

	load_admins()
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Reload All Admins") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!
	message_admins("[key_name_admin(usr)] 手动重新加载了管理员")

/client/proc/reload_whitelist()
	set name = "重新加载白名单"
	set category = "Server"

	if(!src.holder)
		return

	var/confirm = alert(src, "确定要重新加载白名单吗？", "确认", "是", "否")
	if(confirm !="是")
		return

	load_whitelist()
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Reload Whitelist") //If you are copy-pasting this, ensure the 2nd parameter is unique to the new proc!
	message_admins("[key_name_admin(usr)] 手动重新加载了白名单")
