/// 秘密模式中，secret 表示沿用随机抽取。未识别的模式优先显示配置名称。
/proc/get_admin_game_mode_display(mode, forced = FALSE)
	switch(mode)
		if("secret")
			return forced ? "随机（默认）" : "秘密模式"
		if("random")
			return "随机模式"
		if("roguemode")
			return "罗格镇模式"
		if("extended")
			return "扩展模式"
	return config.mode_names?[mode] || mode

/proc/get_admin_skill_display(skill_path)
	var/datum/skill/skill = GetSkillRef(text2path(skill_path))
	return skill?.name || skill_path

/// 权限位的表单字段与 rights2text() 中的音效权限拼写不同。
/proc/get_admin_flag_display(flag)
	var/static/list/labels = list(
		"BUILDMODE" = "建造模式", "ADMIN" = "管理", "BAN" = "封禁", "FUN" = "趣味指令",
		"SERVER" = "服务器", "DEBUG" = "调试", "POSSESS" = "附身", "PERMISSIONS" = "权限管理",
		"STEALTH" = "隐身", "POLL" = "投票", "VAREDIT" = "编辑变量", "SOUNDS" = "音效",
		"SOUND" = "音效", "SPAWN" = "生成", "AUTOLOGIN" = "自动登录", "WATCH" = "观察",
		"DBRANKS" = "数据库职级", "NONE" = "无"
	)
	return labels[flag] || flag

/proc/get_admin_rights_display(rights, prefix = "+")
	var/list/labels = list()
	var/list/flags = GLOB.bitfields["admin_flags"]
	for(var/flag in flags)
		if(rights & flags[flag])
			labels += "[prefix][get_admin_flag_display(flag)]"
	return length(labels) ? labels.Join(" ") : "无"

/proc/get_admin_operation_display(operation)
	var/static/list/labels = list(
		"add admin" = "添加管理员", "remove admin" = "移除管理员",
		"add rank" = "新增职级", "remove rank" = "删除职级",
		"change admin rank" = "修改管理员职级", "change rank flags" = "修改职级权限"
	)
	return labels[operation] || operation

/// 仅翻译权限页能识别的历史记录格式，保留自定义职级及数据库中的原始日志。
/proc/get_admin_permission_log_display(operation, details)
	if(!istext(details))
		return details
	var/static/list/prefixes = list(
		"add admin" = "New admin added: ", "remove admin" = "Admin removed: ",
		"add rank" = "New rank added: ", "remove rank" = "Rank removed: "
	)
	var/prefix = prefixes[operation]
	if(prefix && findtextEx(details, prefix) == 1)
		return "[get_admin_operation_display(operation)]：[copytext(details, length(prefix) + 1)]"
	if(operation == "change admin rank")
		var/static/regex/rank_change = regex(@"^Rank of (.+) changed from (.*) to (.*)$")
		if(rank_change.Find(details))
			return "[rank_change.group[1]] 的职级由「[rank_change.group[2]]」变为「[rank_change.group[3]]」。"
	if(operation == "change rank flags")
		var/static/regex/flag_change = regex(@"^Permissions of (.+) changed from([A-Z +*-]+) to([A-Z +*-]+)$")
		if(flag_change.Find(details))
			var/before = flag_change.group[2]
			var/after = flag_change.group[3]
			var/static/regex/flag_names = regex(@"NONE|[A-Z]+?(?=NONE|[^A-Z]|$)", "g")
			return "[flag_change.group[1]] 的权限由「[flag_names.Replace(before, GLOBAL_PROC_REF(get_admin_flag_display))]」变为「[flag_names.Replace(after, GLOBAL_PROC_REF(get_admin_flag_display))]」。"
	return details

/// 玩家输入的原因与角色名保持原样。这里只处理诅咒创建菜单写入的枚举值。
/proc/get_admin_curse_field_display(field, value)
	if(!istext(value))
		return value
	switch(field)
		if("trait")
			return get_rogue_trait_display(z121_restore_trait_id(value))
		if("trigger")
			var/static/list/triggers = list(
				"on spawn" = "出生时", "on death" = "死亡时", "on beheaded" = "被斩首时",
				"on dismembered" = "肢体被切断时", "on sleep" = "睡眠时", "on attack" = "攻击时",
				"on receive damage" = "受到伤害时", "on cast spell" = "施放法术时",
				"on spell or miracle target" = "成为法术或奇迹目标时", "on cut tree" = "砍树时",
				"on kiss" = "亲吻他人时", "on kissed" = "被亲吻时", "on orgasm" = "高潮时",
				"on move" = "移动时", "on dawn" = "黎明时", "on day" = "白昼时",
				"on dusk" = "黄昏时", "on night" = "夜晚时"
			)
			return triggers[value] || value
		if("effect")
			var/static/list/effects = list(
				"buff or debuff" = "增益或减益", "remove trait" = "移除特质", "add trait" = "添加特质",
				"scream" = "尖叫", "cry" = "哭泣", "add reagent" = "添加试剂",
				"add arousal" = "增加性欲", "orgasm" = "高潮", "shrink sex organs" = "缩小性器官",
				"enlarge sex organs" = "增大性器官", "add nausea" = "增加恶心感", "clothesplosion" = "装备迸飞",
				"slip" = "滑倒", "arcyne prison" = "奥术囚笼", "make deadite" = "变为尸鬼",
				"shock" = "电击", "add fire stack" = "增加燃烧层数", "cbt" = "下体折磨",
				"explode" = "爆炸", "shapeshift" = "变形", "gib" = "炸成碎块"
			)
			return effects[value] || value
		if("flavor")
			var/static/list/styles = list("divine" = "神圣", "demonic" = "恶魔", "witchcraft" = "巫术", "fey" = "妖精", "mutation" = "变异")
			return styles[value] || value
	return value

/proc/get_admin_curse_name_display(curse_name)
	var/static/regex/generated = regex(@"^([0-9.]+)percent_(.+)_(on_.+)_([0-9]{4})$")
	if(!generated.Find(curse_name))
		return curse_name
	var/effect = replacetext(generated.group[2], "_", " ")
	var/trigger = replacetext(generated.group[3], "_", " ")
	return "[get_admin_curse_field_display("trigger", trigger)]有 [generated.group[1]]% 概率触发「[get_admin_curse_field_display("effect", effect)]」（编号 [generated.group[4]]）"
