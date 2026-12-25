/datum/admins/proc/create_panel_helper(template, mob/viewer) // 自定义修改：向当前创建面板的使用者发送名称拼音资源
	var/final_html = replacetext(template, "/* ref src */", "[REF(src)];[HrefToken()]")
	final_html = replacetext(final_html,"/* hreftokenfield */","[HrefTokenFormField()]")
	return replacetextEx(final_html, "<!-- pinyin -->", z121_pinyin_script(viewer.client)) // 自定义修改：给共用的旧版创建窗口加载缓存脚本

/datum/admins/proc/create_object(mob/user)
	var/static/create_object_html = null
	if (!create_object_html)
		var/objectjs = null
		objectjs = jointext(typesof(/obj), ";")

		var/objectnames = null
		var/list/object_name_list = list()
		for (var/obj/object as anything in typesof(/obj))
			// Null and empty names won't display; semicolon names will mess up the generated JS...
			if (object.name && object.name != "" && object.name != ";")
				object_name_list.Add(z121_game_catalog_display(object, object.name, TRUE))
			else
				// ...so display an appropriate "name" rather than removing the entry.
				// We want these arrays to be the same length!
				object_name_list.Add("（无名称）")
		objectnames = json_encode(object_name_list) // 自定义修改：使用数组传递含引号、分号或换行的名称
		objectnames = replacetext(objectnames, "<", "\\u003c") // 自定义修改：防止名称中的标签截断内嵌脚本

		create_object_html = file2text('html/create_object.html')
		create_object_html = replacetext(create_object_html, "null /* object types */", "\"[objectjs]\"")
		create_object_html = replacetext(create_object_html, "null /* object names */", objectnames) // 自定义修改：直接嵌入名称数组

	user << browse(create_panel_helper(create_object_html, user), "window=create_object;size=425x475") // 自定义修改：按窗口使用者加载拼音资源

/datum/admins/proc/quick_create_object(mob/user)
	var/static/list/create_object_forms = list(
	/obj, /obj/structure, /obj/machinery, /obj/effect,
	/obj/item, /obj/item/clothing, /obj/item,
	/obj/item/reagent_containers, /obj/item/gun)

	var/path = input("选择要生成的对象路径。", "路径", /obj) in sortList(create_object_forms, GLOBAL_PROC_REF(cmp_typepaths_asc))
	var/html_form = create_object_forms[path]

	if (!html_form)
		var/objectjs = jointext(typesof(path), ";")

		var/objectnames = null
		var/list/object_name_list = list()
		for (var/obj/object as anything in typesof(path))
			// Null and empty names won't display; semicolon names will mess up the generated JS...
			if (object.name && object.name != "" && object.name != ";")
				object_name_list.Add(z121_game_catalog_display(object, object.name, TRUE))
			else
				// ...so display an appropriate "name" rather than removing the entry.
				// We want these arrays to be the same length!
				object_name_list.Add("（无名称）")
		objectnames = json_encode(object_name_list) // 自定义修改：快速创建时同样按数组传递名称
		objectnames = replacetext(objectnames, "<", "\\u003c") // 自定义修改：防止名称中的标签截断内嵌脚本

		html_form = file2text('html/create_object.html')
		html_form = replacetext(html_form, "<title>创建物体</title>", "<title>快速创建 [path]</title>")
		html_form = replacetext(html_form, "null /* object types */", "\"[objectjs]\"")
		html_form = replacetext(html_form, "null /* object names */", objectnames) // 自定义修改：直接嵌入名称数组
		create_object_forms[path] = html_form

	user << browse(create_panel_helper(html_form, user), "window=qco[path];size=425x475") // 自定义修改：快速创建也向使用者发送拼音资源
