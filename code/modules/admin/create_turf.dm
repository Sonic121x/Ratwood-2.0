/datum/admins/proc/create_turf(mob/user)
	var/static/create_turf_html
	if (!create_turf_html)
		var/turfjs = null
		turfjs = jointext(typesof(/turf), ";")
		create_turf_html = file2text('html/create_object.html')
		create_turf_html = admin_spawn_template(create_turf_html, "创建地块", /turf) // 自定义修改：为地块搜索补齐与路径一一对应的名称
		create_turf_html = replacetext(create_turf_html, "null /* object types */", "\"[turfjs]\"")

	user << browse(create_panel_helper(create_turf_html, user), "window=create_turf;size=425x475") // 自定义修改：创建面板向使用者发送名称拼音资源
