/// browse() 的独立页面要从 html 标签开始，正文由调用处生成，保留其中的管理链接。
/proc/admin_html_page(title, content)
	return "<html><head><meta http-equiv='Content-Type' content='text/html; charset=UTF-8'><title>[html_encode(title)]</title></head><body>[content]</body></html>"

/proc/admin_html_name(value)
	return html_encode(admin_display_name(value))

/// HTML 页面和原生引用选择框共用显示名。保留玩家改名及没有映射的原名。
/proc/admin_display_name(value)
	var/label = "[value]"
	if(ispath(value, /atom))
		var/atom/path = value
		label = z121_game_catalog_display(path, initial(path.name), TRUE)
	else if(isatom(value))
		var/atom/target = value
		if(istext(target.name) && length(target.name))
			label = target.building_label_display("name", target.name)
			if(label == target.name && target.name == initial(target.name) && !ismob(target))
				label = isarea(target) ? get_building_display(target.name) : z121_game_catalog_display(target.type, target.name, TRUE)
	else if(istype(value, /datum/species))
		var/datum/species/species = value
		label = get_species_display_name(species.name)
	else if(istype(value, /datum/job))
		var/datum/job/job = value
		label = job.display_title || get_job_title_display(job.title)
	else if(istype(value, /datum/advclass))
		var/datum/advclass/role = value
		label = role.class_selection_name()
	return format_text(label || "[value]")

/proc/admin_html_coords(atom/location)
	if(!location)
		return "无有效位置"
	var/area/place = get_area(location)
	return "[place ? admin_html_name(place) : "未知区域"] ([location.x], [location.y], [location.z])"

/proc/admin_damage_display(key)
	var/static/list/labels = list(
		"brute" = "物理伤害", "fire" = "烧伤", "toxin" = "毒素伤害", "oxygen" = "缺氧伤害",
		"burn" = "烧伤", "oxy" = "窒息伤害",
		"clone" = "克隆损伤", "brain" = "脑损伤", "stamina" = "耐力损耗",
	)
	return labels[key] || key

/proc/admin_vv_class_display(key)
	var/static/list/names = list(
		VV_NUM = "数值", VV_TEXT = "文本", VV_MESSAGE = "多行文本", VV_ICON = "图标",
		VV_ATOM_REFERENCE = "场景对象引用", VV_DATUM_REFERENCE = "数据对象引用",
		VV_MOB_REFERENCE = "生物引用", VV_CLIENT = "客户端", VV_ATOM_TYPE = "场景对象类型路径",
		VV_DATUM_TYPE = "数据对象类型路径", VV_TYPE = "自定义类型路径", VV_FILE = "文件",
		VV_LIST = "列表", VV_NEW_ATOM = "新建场景对象", VV_NEW_DATUM = "新建数据对象",
		VV_NEW_TYPE = "按自定义路径新建对象", VV_NEW_LIST = "新建列表", VV_NULL = "空值（NULL）",
		VV_RESTORE_DEFAULT = "恢复默认值", VV_MARKED_DATUM = "已标记的数据对象", VV_BITFIELD = "位字段",
		VV_TEXT_LOCATE = "按引用查找对象", VV_PROCCALL_RETVAL = "过程调用返回值",
	)
	return names[key] || key

/// 变量类型还会用于 switch 和权限限制。仅向输入框传递译名。
/proc/input_admin_vv_class(client/user, list/classes, default_class)
	var/list/options = list()
	var/selected
	for(var/key in classes)
		var/label = admin_vv_class_display(key)
		if(label in options)
			label = "[label]（[key]）"
		options[label] = key
		if(key == default_class)
			selected = label
	var/choice = input(user, "选择数据类型：", "变量类型", selected) as null|anything in options
	return isnull(choice) ? null : options[choice]

/// 生物与地块共用物体生成模板。名称仅用于筛选，表单仍提交原始类型路径。
/proc/admin_spawn_template(template, title, root_type)
	var/list/names = list()
	for(var/atom/path as anything in typesof(root_type))
		names += z121_game_catalog_display(path, initial(path.name), TRUE)
	template = replacetext(template, "<title>创建物体</title>", "<title>[html_encode(title)]</title>")
	return replacetext(template, "null /* object names */", replacetext(json_encode(names), "<", "\\u003c"))
