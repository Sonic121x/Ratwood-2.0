// 仅提供具有特殊效果的器官。嫁接大脑占用独立胸腔槽位，不动承载角色意识的大脑。
/datum/z121_golden_finger/proc/organ_catalog()
	var/static/list/catalog = list(
		/obj/item/organ/heart/t1 = "佩斯特拉一阶 · 免疫电击。",
		/obj/item/organ/heart/t2 = "佩斯特拉二阶 · 免疫电击和刺膝草等荆棘伤害。",
		/obj/item/organ/heart/t3 = "佩斯特拉三阶 · 免疫电击和荆棘伤害，获得板甲训练。",
		/obj/item/organ/heart/cursed = "须手动泵血。成功时恢复血量，逾时会持续失血。",
		/obj/item/organ/lungs/t1 = "佩斯特拉一阶 · 可以在水下呼吸。",
		/obj/item/organ/lungs/t2 = "佩斯特拉二阶 · 水下呼吸、临战就绪、高跃。",
		/obj/item/organ/lungs/t3 = "佩斯特拉三阶 · 无须呼吸、临战就绪、高跃、跃袭者、长足者。",
		/obj/item/organ/liver/t1 = "佩斯特拉一阶 · 可以饮用海水。",
		/obj/item/organ/liver/t2 = "佩斯特拉二阶 · 可以饮用海水，免疫毒素伤害和尸鬼疫。",
		/obj/item/organ/liver/t3 = "佩斯特拉三阶 · 可饮海水，免疫毒素伤害和尸鬼疫，免除饥渴。",
		/obj/item/organ/stomach/t1 = "佩斯特拉一阶 · 可以食用腐食。",
		/obj/item/organ/stomach/t2 = "佩斯特拉二阶 · 可以食用腐食、生食和器官，饮用脏水。",
		/obj/item/organ/stomach/t3 = "佩斯特拉三阶 · 异民消化、格拉加尔的赐福，可食用更多种类的食物。",
		/obj/item/organ/stomach/ethereal/golden_finger = "占用胃部槽位，能吸收电击能量并储存电量。",
		/obj/item/organ/eyes/t1 = "佩斯特拉一阶 · 智力 +2，幸运 +2。",
		/obj/item/organ/eyes/t2 = "佩斯特拉二阶 · 感知 +2，速度 +1。",
		/obj/item/organ/eyes/t3 = "佩斯特拉三阶 · 力量、体质、意志各 +1。",
		/obj/item/organ/eyes/night_vision = "可切换多档夜视。",
		/obj/item/organ/eyes/night_vision/werewolf = "可切换多档夜视。",
		/obj/item/organ/eyes/night_vision/nightmare = "可切换多档夜视。",
		/obj/item/organ/eyes/night_vision/vampire = "可调夜视，减弱天气遮挡，高亮有血液的活体。",
		/obj/item/organ/eyes/night_vision/zombie = "可调夜视。非亡灵有概率受到毒素伤害。",
		/obj/item/organ/eyes/night_vision/wild_goblin = "可调夜视。异族可能受到毒伤、眼部损伤并出现视野模糊。",
		/obj/item/organ/eyes/elf = "增强弱光视觉。",
		/obj/item/organ/eyes/halfelf = "轻度增强弱光视觉。",
		/obj/item/organ/eyes/goblin = "增强暗视，暗视范围为 15。",
		/obj/item/organ/eyes/moth = "对闪光更敏感。",
		/obj/item/organ/eyes/robotic/xray = "透视生物、物品和地形。",
		/obj/item/organ/eyes/robotic/thermals = "热成像能显示生物，对闪光更敏感。",
		/obj/item/organ/eyes/robotic/shield = "强化闪光防护，抵御电磁脉冲。",
		/obj/item/organ/eyes/robotic/glow = "可开关照明光束，调整颜色和距离。",
		/obj/item/organ/eyes/robotic/flashlight = "提供强光防护，但遮蔽视野。主动照明可选高亮度眼睛。",
		/obj/item/organ/zizo_graft/bleed = "齐佐嫁接 · 力量 +5，解除力量伤害加成递减。",
		/obj/item/organ/zizo_graft/crit = "齐佐嫁接 · 免疫常规眩晕、击倒和轻重度濒危状态。",
		/obj/item/organ/zizo_graft/fatigue = "齐佐嫁接 · 每次器官更新恢复 25 点精力，治疗 5 点耐力损伤。",
		/obj/item/organ/zizo_graft/health = "齐佐嫁接 · 重创抗性，持续治疗物理伤害、烧伤和伤口。",
		/obj/item/organ/z121_internal_distiller = "在体内蒸馏饮品，消耗血量，最多储存 240 单位。",
		/obj/item/organ/wings/moth = "跳跃距离增加 1 格。",
		/obj/item/organ/wings/harpy = "哈比可主动飞行，受护甲和耐力限制。",
		/obj/item/organ/tail/manticore = "提供蝎狮尾专属互动和独立的妊娠状态。",
		/obj/item/organ/ears/cat = "耳部损伤和临时失聪累积量翻倍。",
		/obj/item/organ/ears/cybernetic/upgraded = "耳部损伤和临时失聪累积量减半。",
		/obj/item/organ/ears/penguin = "走路时摇摇摆摆。",
		/obj/item/organ/tongue/wild_tongue = "可以发出多种野兽叫声。",
		/obj/item/organ/tongue/harpy = "可以发出鸟鸣，辨味阈值为 5%。",
		/obj/item/organ/tongue/lizard = "可以发出嘶声，辨味阈值为 10%。",
		/obj/item/organ/tongue/lamia_forked = "说话时拉长部分嘶音，辨味阈值为 5%。",
		/obj/item/organ/tongue/moth = "可以发出特殊虫鸣。",
		/obj/item/organ/tongue/zombie = "说话时随机停顿或插入词语，味觉迟钝。",
		/obj/item/organ/tongue/construct = "说话带有噼啪声，味觉迟钝。",
		/obj/item/organ/tongue/robot = "以机械声发言，辨味阈值为 25%。",
		/obj/item/organ/vocal_cords/harpy = "获得哈比之歌，可以选择曲目演唱。",
		/obj/item/organ/vocal_cords/adamantine = "向拥有精金共鸣器的角色传递消息。",
		/obj/item/organ/vocal_cords/colossus = "巨像声带，可用神之声发出指令。",
		/obj/item/organ/adamantine_resonator = "接收精金声带发出的共鸣消息。",
		/obj/item/organ/soul/fire = "还魂者头身分离时提供照明。",
		/obj/item/organ/dullahan_vision = "还魂者可切换身体和离体头颅的视角。",
	)
	return catalog

// 生物电池原有的充电回调只接收伤害、导电率和标志，电击信号还会传入电源对象。
/obj/item/organ/stomach/ethereal/golden_finger/on_electrocute(datum/source, shock_damage, shock_source, siemens_coeff = 1, flags = NONE)
	return ..(source, shock_damage, siemens_coeff, flags)

/datum/z121_golden_finger/proc/organ_display_name(organ_type, name)
	var/label = format_text(name)
	switch(organ_type)
		if(/obj/item/organ/eyes/night_vision/vampire)
			return "[label]（吸血鬼）"
		if(/obj/item/organ/tongue/lamia_forked)
			return "[label]（拉弥亚）"
	return label

/datum/z121_golden_finger/proc/organ_catalog_data()
	var/list/catalog = organ_catalog()
	var/list/groups = list()
	for(var/obj/item/organ/path as anything in catalog)
		var/slot = initial(path.slot)
		if(!groups[slot])
			groups[slot] = list("label" = parse_organ_slot(slot), "options" = list())
		var/list/options = groups[slot]["options"]
		options += list(list(
			"id" = "[path]",
			"name" = organ_display_name(path, initial(path.name)),
			"effect" = catalog[path],
		))
	return groups

/datum/z121_golden_finger/proc/organ_block_reason(obj/item/organ/path, obj/item/organ/current)
	if(!owner.get_bodypart(initial(path.zone)))
		return "缺少对应身体部位"
	if(current && (current.organ_flags & (ORGAN_INTERNAL_ONLY | ORGAN_SURGERY_HIDDEN)))
		return "此器官受种族保护"
	if(path == /obj/item/organ/wings/harpy && !isharpy(owner))
		return "仅限哈比"
	if((path == /obj/item/organ/wings/harpy || path == /obj/item/organ/vocal_cords/harpy) && owner.mind?.current != owner)
		return "需要角色心智"
	if((path == /obj/item/organ/soul/fire || path == /obj/item/organ/dullahan_vision) && !isdullahan(owner))
		return "仅限还魂者"

/datum/z121_golden_finger/proc/organ_slot_data()
	var/list/slots = list()
	for(var/obj/item/organ/path as anything in organ_catalog())
		var/slot = initial(path.slot)
		var/obj/item/organ/current = owner.getorganslot(slot)
		if(!slots[slot])
			slots[slot] = list(
				"id" = current ? "[current.type]" : null,
				"name" = current ? organ_display_name(current.type, current.name) : null,
				"ref" = current ? REF(current) : "",
				"blocked" = list(),
			)
		var/reason = organ_block_reason(path, current)
		if(reason)
			slots[slot]["blocked"]["[path]"] = reason
	return slots

/datum/z121_golden_finger/proc/install_organ(id, expected)
	var/obj/item/organ/path = text2path(id)
	if(!path || !(path in organ_catalog()))
		return FALSE
	var/slot = initial(path.slot)
	var/obj/item/organ/current = owner.getorganslot(slot)
	if(expected != (current ? REF(current) : "") || current?.type == path)
		return TRUE
	var/reason = organ_block_reason(path, current)
	if(reason)
		to_chat(owner, span_warning(reason))
		return TRUE
	var/turf/spot = get_turf(owner)
	if(!spot || (current && current.owner != owner))
		return FALSE
	var/obj/item/organ/replacement = new path
	if(QDELETED(replacement) || replacement.slot != slot)
		qdel(replacement)
		return FALSE
	if(path == /obj/item/organ/wings/moth)
		replacement.set_accessory_type(/datum/sprite_accessory/wings/moth/plain)
	else if(path == /obj/item/organ/wings/harpy)
		replacement.set_accessory_type(/datum/sprite_accessory/wings/large/harpyfolded)
	if(replacement.accessory_type)
		replacement.build_colors_for_accessory(color_key_source_list_from_carbon(owner))

	// 先保留旧件，避免眼睛等器官的默认替换行为直接销毁旧件。正常走卸除与植入回调。
	current?.Remove(owner, special = TRUE)
	// 部分强化器官的 Insert 覆写没有声明 special 参数，按位置传递。
	replacement.Insert(owner, TRUE)
	if(QDELETED(replacement) || replacement.owner != owner || owner.getorganslot(slot) != replacement)
		qdel(replacement)
		if(!QDELETED(current) && !owner.getorganslot(slot))
			current.Insert(owner, TRUE)
		to_chat(owner, span_warning("器官未能装入。"))
		return TRUE
	if(!QDELETED(current))
		current.forceMove(spot)
	if(istype(current, /obj/item/organ/eyes/night_vision/vampire))
		var/atom/movable/screen/plane_master/weather = owner.hud_used?.plane_masters?["[WEATHER_EFFECT_PLANE]"]
		if(weather)
			weather.alpha = initial(weather.alpha)
	owner.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)
	owner.updatehealth()
	to_chat(owner, span_notice("已装入[organ_display_name(path, replacement.name)]。[current ? "旧器官已放在脚边。" : ""]"))
	return TRUE
