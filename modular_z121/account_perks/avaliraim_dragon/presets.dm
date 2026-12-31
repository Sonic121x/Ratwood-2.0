// 预设跟随账号。龙形身体只拿配色副本，编辑中的内容只属于窗口。
/client/var/datum/z121_dragon_presets/z121_dragon_book

/proc/z121_dragon_default_style()
	return list(
		"head" = "#FFF3DB", "body" = "#FFEACC", "belly" = "#FFDAAD",
		"horn" = "#FFB256", "horn_shape" = "curved",
		"eye_left" = "#22CACE", "eye_right" = "#22CACE",
		"wing_bone" = "#80A8DA", "wing_membrane" = "#FFDFBA",
		"spine" = "#83B2E6", "spine_shape" = "short",
		"claw" = "#80B5DF", "claw_tip" = "#3B628A",
		"tail" = "#FFEBD1", "tail_tip" = "#87B8EA",
		"head_pattern" = "none", "head_pattern_color" = "#98C8EE",
		"body_pattern" = "none", "body_pattern_color" = "#82B4E2",
		"wing_pattern" = "none", "wing_pattern_color" = "#A4CFEF",
		"tail_pattern" = "none", "tail_pattern_color" = "#538ECB",
	)

// 窗口选项和读档校验共用同一份样式目录。
/proc/z121_dragon_options(field)
	var/static/list/horns
	var/static/list/spines
	var/static/list/patterns
	if(!horns)
		horns = list("short" = "短角", "curved" = "弯角", "long" = "长角")
		spines = list("short" = "短棘", "tall" = "高棘", "none" = "无棘")
		patterns = list("none" = "无纹", "stripe" = "条纹", "spot" = "斑点", "cloud" = "云纹", "gradient" = "渐变")
	switch(field)
		if("horn_shape")
			return horns
		if("spine_shape")
			return spines
		if("head_pattern", "body_pattern", "wing_pattern", "tail_pattern")
			return patterns

/proc/z121_dragon_color(value)
	// TGUI 选色器返回六位颜色，原生选色器还带有井号。
	var/static/regex/hex
	if(!hex)
		hex = regex("^#\[0-9A-Fa-f\]{6}$")
	if(!istext(value))
		return
	if(length(value) == 6)
		value = "#[value]"
	if(length(value) == 7 && hex.Find(value))
		return uppertext(value)

/proc/z121_dragon_preset_name(value)
	if(!istext(value))
		return
	value = trim(replacetext(replacetext(value, "\n", " "), ascii2text(13), " "))
	if(length_char(value) && length_char(value) <= 24)
		return value

/datum/z121_dragon_presets
	var/list/entries
	var/selected
	var/load_failed = FALSE
	var/account_key

/datum/z121_dragon_presets/New(key_name)
	..()
	account_key = key_name
	entries = list("p1" = list("name" = "霜雪", "style" = z121_dragon_default_style()))
	selected = "p1"
	if(!fexists(save_path()))
		return
	load_failed = TRUE
	try
		var/savefile/storage = new(save_path())
		var/list/data
		storage["presets"] >> data
		if(!islist(data) || data["version"] != 1)
			return
		var/list/loaded = validated_entries(data["entries"], data["selected"])
		if(!loaded)
			return
		entries = loaded
		selected = data["selected"]
		load_failed = FALSE
	catch(var/exception/error)
		log_game("小龙外观：读取 [account_key] 的预设失败：[error]")

/datum/z121_dragon_presets/proc/save_path()
	return "data/player_saves/[copytext(account_key, 1, 2)]/[account_key]/z121_dragon_presets.sav"

/datum/z121_dragon_presets/proc/validated_entries(list/candidates, active_id)
	var/static/regex/preset_id
	if(!preset_id)
		preset_id = regex("^p\[1-9\]\[0-9\]*$")
	if(!islist(candidates) || !istext(active_id) || !(active_id in candidates))
		return
	var/list/result = list()
	var/list/defaults = z121_dragon_default_style()
	var/list/names = list()
	for(var/id in candidates)
		if(!istext(id) || !preset_id.Find(id) || !islist(candidates[id]))
			return
		var/list/entry = candidates[id]
		var/label = z121_dragon_preset_name(entry["name"])
		var/list/style = entry["style"]
		if(!label || (lowertext(label) in names) || !islist(style))
			return
		names += lowertext(label)
		var/list/clean = list()
		for(var/field in defaults)
			var/list/options = z121_dragon_options(field)
			var/value = style[field]
			if(options)
				if(!istext(value) || !(value in options))
					return
			else
				value = z121_dragon_color(value)
				if(!value)
					return
			clean[field] = value
		result[id] = list("name" = label, "style" = clean)
	return result

/datum/z121_dragon_presets/proc/commit(list/drafts, active_id)
	var/list/updated = validated_entries(drafts, active_id)
	if(!updated)
		return "预设中有无效的名称、颜色或样式，请检查后重试。"
	try
		var/savefile/storage = new(save_path())
		storage["presets"] << list("version" = 1, "selected" = active_id, "entries" = updated)
		storage.Flush()
	catch(var/exception/error)
		log_game("小龙外观：保存 [account_key] 的预设失败：[error]")
		return "保存失败，已保留草稿。请稍后重试。"
	entries = updated
	selected = active_id
	load_failed = FALSE
	return null

/mob/living/carbon/human/proc/z121_dragon_presets()
	if(!z121_is_dragon_account())
		return
	if(!client.z121_dragon_book)
		client.z121_dragon_book = new(client.ckey)
	return client.z121_dragon_book

/mob/living/carbon/human/proc/z121_current_dragon_style()
	var/datum/z121_dragon_presets/book = z121_dragon_presets()
	if(!book)
		return z121_dragon_default_style()
	var/list/style = book.entries[book.selected]["style"]
	return style.Copy()
