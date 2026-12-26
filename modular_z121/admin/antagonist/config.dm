// 配置只包含普通文本、目录键和数量；预设与正在进行的阵营各自持有快照。
/proc/z121_role_catalog()
	RETURN_TYPE(/list)
	var/static/list/catalog
	if(catalog)
		return catalog
	var/list/stats = list()
	for(var/key in MOBSTATS)
		stats[key] = get_stat_display_name(key)
	var/list/skills = list()
	for(var/path in SSskills.all_skills)
		var/datum/skill/skill = GetSkillRef(path)
		skills["[path]"] = skill.name
	var/list/traits = list()
	for(var/symbol in GLOB.all_traits)
		var/id = GLOB.all_traits[symbol]
		traits[id] = "[id]（[symbol]）"
	for(var/id in GLOB.roguetraits)
		if(!(id in traits))
			traits[id] = id
	var/list/abilities = list()
	var/list/kinds = list()
	var/list/patrons = list()
	var/list/miracle_patrons = list()
	var/list/arcane = GLOB.utility_spells | GLOB.custom_learnable_spells
	for(var/path in GLOB.magic_aspect_singletons)
		var/datum/magic_aspect/aspect = GLOB.magic_aspect_singletons[path]
		arcane |= aspect.fixed_spells
		arcane |= aspect.choice_spells
		arcane |= aspect.pointbuy_spells
		for(var/variant in aspect.variants)
			var/list/swaps = aspect.variants[variant]
			for(var/original in swaps)
				arcane |= swaps[original]
	for(var/datum/action/cooldown/spell/spell as anything in arcane)
		if(!ispath(spell, /datum/action/cooldown/spell) || initial(spell.abstract_type) == spell || (spell in GLOB.z121_admin_learnable_spells))
			continue
		abilities["[spell]"] = initial(spell.name)
		kinds["[spell]"] = "法术"
	for(var/key in GLOB.patronlist)
		var/datum/patron/patron = GLOB.patronlist[key]
		for(var/path in patron.miracles)
			if(ispath(path, /obj/effect/proc_holder/spell))
				var/obj/effect/proc_holder/spell/spell = path
				abilities["[path]"] = initial(spell.name)
			else if(ispath(path, /datum/action/cooldown/spell))
				var/datum/action/cooldown/spell/spell = path
				abilities["[path]"] = initial(spell.name)
			else
				continue
			kinds["[path]"] = "神术"
			patrons["[patron.type]"] = patron.name
			LAZYADD(miracle_patrons["[path]"], "[patron.type]")
	for(var/obj/effect/proc_holder/spell/skill as anything in list(/obj/effect/proc_holder/spell/invoked/huntersyell, /obj/effect/proc_holder/spell/invoked/mineroresight, /obj/effect/proc_holder/spell/invoked/digclay, /obj/effect/proc_holder/spell/invoked/engineeranalyze, /obj/effect/proc_holder/spell/invoked/fittedclothing, /obj/effect/proc_holder/spell/invoked/massage, /obj/effect/proc_holder/spell/self/martial_prowess))
		abilities["[skill]"] = initial(skill.name)
		kinds["[skill]"] = "主动技能"
	var/list/items = z121_admin_item_catalog()
	var/list/patterns = list()
	var/list/pattern_icons = list()
	// 阵营预设用原版符文的图标状态作键，只取图案，不继承对应的神明仪式。
	var/list/circle_patrons = list(
		/obj/structure/ritualcircle/astrata = /datum/patron/divine/astrata,
		/obj/structure/ritualcircle/noc = /datum/patron/divine/noc,
		/obj/structure/ritualcircle/dendor = /datum/patron/divine/dendor,
		/obj/structure/ritualcircle/malum = /datum/patron/divine/malum,
		/obj/structure/ritualcircle/xylix = /datum/patron/divine/xylix,
		/obj/structure/ritualcircle/necra = /datum/patron/divine/necra,
		/obj/structure/ritualcircle/pestra = /datum/patron/divine/pestra,
		/obj/structure/ritualcircle/eora = /datum/patron/divine/eora,
		/obj/structure/ritualcircle/ravox = /datum/patron/divine/ravox,
		/obj/structure/ritualcircle/abyssor = /datum/patron/divine/abyssor,
		/obj/structure/ritualcircle/zizo = /datum/patron/inhumen/zizo,
		/obj/structure/ritualcircle/matthios = /datum/patron/inhumen/matthios,
		/obj/structure/ritualcircle/graggar = /datum/patron/inhumen/graggar,
		/obj/structure/ritualcircle/baotha = /datum/patron/inhumen/baotha,
		/obj/structure/ritualcircle/psydon = /datum/patron/old_god,
	)
	for(var/obj/structure/ritualcircle/circle as anything in circle_patrons)
		var/datum/patron/patron = GLOB.patronlist[circle_patrons[circle]]
		if(!patron)
			continue
		var/state = initial(circle.icon_state)
		patterns[state] = patron.name
		pattern_icons[state] = icon2base64(icon(initial(circle.icon), state, SOUTH, 1))
	catalog = list("stats" = stats, "skills" = skills, "traits" = traits, "abilities" = abilities, "kinds" = kinds, "items" = items, "patrons" = patrons, "miraclePatrons" = miracle_patrons, "patterns" = patterns, "patternIcons" = pattern_icons)
	return catalog

/proc/z121_admin_item_catalog()
	var/static/list/items
	if(!items)
		items = list()
		for(var/obj/item/item as anything in subtypesof(/obj/item))
			if(item != initial(item.abstract_type) && initial(item.name) && z121_admin_can_spawn_path(item))
				items["[item]"] = initial(item.name)
	return items

/proc/z121_admin_item_page(query, page)
	var/list/items = z121_admin_item_catalog()
	var/list/results = list()
	var/skipped = 0
	var/more = FALSE
	var/list/needle = z121_pinyin_query(query)
	for(var/id in items)
		if(length(query) && !findtext(id, query) && !findtext(items[id], query) && !z121_pinyin_find(items[id], needle))
			continue
		if(skipped++ < page * 40)
			continue
		if(length(results) >= 40)
			more = TRUE
			break
		results[id] = items[id]
	return list("items" = results, "query" = query, "page" = page, "more" = more)

/proc/z121_role_text(value, limit)
	return istext(value) && length(trim(value)) && length_char(value) <= limit

/proc/z121_role_integer(value, low, high)
	return isnum(value) && value >= low && value <= high && value == round(value)

/proc/z121_role_keys(list/keys, list/catalog)
	if(!islist(keys) || length(keys) > 100)
		return FALSE
	var/list/seen = list()
	for(var/key in keys)
		if(!istext(key) || !(key in catalog) || (key in seen))
			return FALSE
		seen += key
	return TRUE

/proc/z121_role_quantities(list/rows, list/catalog, low, high)
	if(!islist(rows) || length(rows) > 60)
		return FALSE
	var/list/seen = list()
	for(var/list/row as anything in rows)
		if(!islist(row) || !istext(row["id"]) || !(row["id"] in catalog) || (row["id"] in seen) || !z121_role_integer(row["n"], low, high))
			return FALSE
		seen += row["id"]
	return TRUE

// 旧预设没有仪式属性和特性奖励。编辑草稿和冻结成员模板时使用同一份默认值。
/proc/z121_decode_role_config(json)
	var/list/config = json_decode(json)
	if(!islist(config))
		return config
	z121_restore_trait_ids(config["add"])
	z121_restore_trait_ids(config["remove"])
	if(islist(config["rites"]))
		for(var/list/rite in config["rites"])
			if(!("stats" in rite))
				rite["stats"] = list()
			if(!("traits" in rite))
				rite["traits"] = list()
			z121_restore_trait_ids(rite["traits"])
	return config

/proc/z121_role_validate(list/config)
	if(!islist(config) || !z121_role_text(config["name"], 64))
		return "请填写反派名称（最多 64 字）。"
	var/list/catalog = z121_role_catalog()
	for(var/key in list("killSlots", "sacrificeSlots"))
		if((key in config) && !z121_role_integer(config[key], 0, 30))
			return "每类指定角色目标最多 30 个。"
	if(("pattern" in config) && (!istext(config["pattern"]) || !(config["pattern"] in catalog["patterns"])))
		return "请选择有效的献祭法阵图案。"
	if(!z121_role_quantities(config["stats"], catalog["stats"], -100, 100) || !z121_role_quantities(config["skills"], catalog["skills"], 1, 6))
		return "请检查属性修正和技能增量。"
	if(!z121_role_quantities(config["items"], catalog["items"], 1, 50) || !z121_role_keys(config["abilities"], catalog["abilities"]))
		return "装备或能力条目无效，请核对目录与数量。"
	if(!z121_role_keys(config["add"], catalog["traits"]) || !z121_role_keys(config["remove"], catalog["traits"]) || length(config["add"] & config["remove"]))
		return "特性无效，或同时出现在添加和删除清单中。"
	for(var/section in list("goals", "commands", "rites"))
		if(!islist(config[section]) || length(config[section]) > 30)
			return "目标、指令和仪式每类最多 30 条。"
	for(var/goal in config["goals"])
		if(!z121_role_text(goal, 512))
			return "目标不能为空，最多 512 字。"
	var/list/names = list()
	for(var/list/command as anything in config["commands"])
		if(!islist(command) || !z121_role_text(command["name"], 64) || !z121_role_text(command["text"], 1024) || (command["name"] in names))
			return "剧情指令需要唯一名称及正文。"
		names += command["name"]
	if(!istext(config["member"]) || length_char(config["member"]) > 64 || !z121_role_integer(config["limit"], 0, 100))
		return "请检查成员模板及招募名额（0 至 100）。"
	if(!(config["recruit"] in list(0, 1)) || !(config["sacrifice"] in list(0, 1)))
		return "请检查招募与献祭开关。"
	if(config["recruit"] && !z121_role_text(config["member"], 64))
		return "请指定招募成员使用的预设。"
	if(config["sacrifice"] && !length(config["rites"]))
		return "请为绘阵献祭至少添加一条仪式。"
	names.Cut()
	for(var/list/rite as anything in config["rites"])
		if(!islist(rite) || !z121_role_text(rite["name"], 64) || (rite["name"] in names) || !z121_role_integer(rite["count"], 1, 999))
			return "每条仪式需要唯一名称和 1 至 999 次的完成目标。"
		names += rite["name"]
		if(!(rite["mode"] in list("item", "corpse", "living", "lethal")))
			return "祭品类型无效。"
		if(!z121_role_quantities(rite["offerings"], catalog["items"], 1, 100) || (rite["mode"] == "item" && !length(rite["offerings"])))
			return "物品仪式必须指定有效祭品和数量。"
		if(!z121_role_quantities(rite["rewards"], catalog["items"], 1, 50) || !z121_role_keys(rite["abilities"], catalog["abilities"]))
			return "仪式奖励包含无效的装备或能力。"
		if(!z121_role_quantities(rite["stats"], catalog["stats"], -100, 100))
			return "请检查仪式的属性奖励，每项修正须为 -100 至 100 的整数。"
		if(!z121_role_keys(rite["traits"], catalog["traits"]))
			return "仪式的特性奖励包含无效或重复的特性。"
	return null

/proc/z121_active_role_config(list/config)
	var/list/active = config.Copy()
	if(!active["recruit"])
		active["member"] = ""
	if(!active["sacrifice"])
		active["rites"] = list()
	return active

/proc/z121_role_skill_base(mob/living/carbon/human/body, path)
	return body.skills?.known_skills[GetSkillRef(path)] || 0

/proc/z121_role_has_ability(mob/living/carbon/human/body, path)
	if(body.mind.has_spell(path, TRUE))
		return TRUE
	for(var/datum/known as anything in body.mob_spell_list)
		if(known.type == path)
			return TRUE
	for(var/datum/known as anything in body.actions)
		if(known.type == path)
			return TRUE
	return FALSE

/proc/z121_role_will_have_trait(mob/living/body, trait, list/add_traits, list/remove_traits)
	return (trait in add_traits) || (HAS_TRAIT(body, trait) && !(trait in remove_traits))

// 同一份资质计算用于预览和提交。先计算配置后的等级，再取各法术所需等级最大值。
/proc/z121_role_requirements(mob/living/carbon/human/body, list/abilities, list/add_traits, list/remove_traits, list/levels, list/notes, apply = FALSE)
	var/list/catalog = z121_role_catalog()
	var/list/groups = list()
	for(var/datum/action/cooldown/spell/known in body.mind.spell_list)
		if(known.exclusive_group)
			groups[known.exclusive_group] = known.type
	var/devotion_floor = 0
	var/needs_arcane = FALSE
	var/datum/magic_aspect/fulu = GLOB.magic_aspect_singletons[/datum/magic_aspect/z121_fulu]
	var/fulu_count = 0
	for(var/datum/action/cooldown/spell/z121_fulu/formula in body.mind.spell_list)
		if(formula.type in fulu.pointbuy_spells)
			fulu_count++
	for(var/id in abilities)
		var/path = text2path(id)
		var/kind = catalog["kinds"][id]
		var/label = catalog["abilities"][id]
		if(body.mind.z121_confirming_picker)
			return "请先关闭目标正在使用的法相学习窗口。"
		if(z121_role_will_have_trait(body, TRAIT_CURSE_NOC, add_traits, remove_traits))
			return "[label]受到诺克诅咒阻止。"
		var/skill_path
		var/minimum = 0
		if(catalog["miraclePatrons"][id])
			if(body.mind.has_spellmiracle_block_antag() || (body.mind.has_antag_datum(/datum/antagonist/vampire) && get_miracle_tier(path) > CLERIC_T1))
				return "[label]与角色现有反派身份冲突。"
			skill_path = /datum/skill/magic/holy
			minimum = max(1, get_miracle_tier(path))
			if(ispath(path, /obj/effect/proc_holder/spell))
				var/obj/effect/proc_holder/spell/legacy = path
				devotion_floor = max(1, devotion_floor, initial(legacy.devotion_cost))
			else
				var/datum/action/cooldown/spell/miracle = path
				devotion_floor = max(1, devotion_floor, initial(miracle.devotion_cost))
				var/cost = 0
				if(initial(miracle.primary_resource_type) == SPELL_COST_DEVOTION)
					cost += initial(miracle.primary_resource_cost)
				if(initial(miracle.secondary_resource_type) == SPELL_COST_DEVOTION)
					cost += initial(miracle.secondary_resource_cost)
				devotion_floor = max(devotion_floor, cost)
		if(kind == "法术")
			if(body.mind.has_spellmiracle_block_antag() || (TRAIT_ARCYNE in remove_traits))
				return "[label]与身份或移除奥术资质的设置冲突。"
			var/datum/action/cooldown/spell/arcane = path
			if(initial(arcane.zizo_spell))
				var/eligible = FALSE
				for(var/trait in list(TRAIT_CABAL, TRAIT_HORDE, TRAIT_COMMIE, TRAIT_DEPRAVED, TRAIT_WITCH))
					if(z121_role_will_have_trait(body, trait, add_traits, remove_traits))
						eligible = TRUE
						break
				if(!eligible)
					return "[label]需要与禁术相容的阵营或巫术特性。"
			if(ispath(path, /datum/action/cooldown/spell/z121_fulu) && !z121_role_has_ability(body, path))
				if(!body.mind.z121_can_learn_fulu() || !body.mind.has_aspect(/datum/magic_aspect/z121_fulu))
					return "[label]需要风郡出身并已绑定符箓主法相。"
				if(path in fulu.pointbuy_spells)
					fulu_count++
					if(fulu_count > fulu.pointbuy_budget)
						return "[label]超过符箓主法相的可选符法上限。"
				else if(!body.mind.mage_aspect_config?["mastery"])
					return "[label]需要符箓精通。"
			skill_path = /datum/skill/magic/arcane
			minimum = clamp(initial(arcane.spell_tier), 1, SKILL_LEVEL_LEGENDARY)
			needs_arcane = TRUE
		if(ispath(path, /datum/action/cooldown/spell))
			var/datum/action/cooldown/spell/spell = path
			if(z121_role_will_have_trait(body, TRAIT_SPELL_VAMPIRE_BLOCK, add_traits, remove_traits))
				return "[label]受到角色血能阻止。"
			if(!(initial(spell.spell_flags) & SPELL_IGNORE_SPELLBLOCK) && (z121_role_will_have_trait(body, TRAIT_SPELLBLOCK, add_traits, remove_traits) || z121_role_will_have_trait(body, TRAIT_SPELLCOCKBLOCK, add_traits, remove_traits)))
				return "[label]与角色的施法封锁特性冲突。"
			var/group = initial(spell.exclusive_group)
			if(group && groups[group] && groups[group] != path)
				return "[label]与其他已选或已掌握的同组能力互斥。"
			if(group)
				groups[group] = path
		else
			var/obj/effect/proc_holder/spell/legacy = path
			if(!initial(legacy.ignore_cockblock) && z121_role_will_have_trait(body, TRAIT_SPELLCOCKBLOCK, add_traits, remove_traits))
				return "[label]与角色的施法封锁特性冲突。"
		if(skill_path)
			levels[skill_path] = max(levels[skill_path], minimum, z121_role_skill_base(body, skill_path))
		if(z121_role_has_ability(body, path))
			notes += "[label]（已掌握）"
	if(needs_arcane && !HAS_TRAIT(body, TRAIT_ARCYNE) && !(TRAIT_ARCYNE in add_traits))
		notes += "补授奥术资质"
		if(apply)
			ADD_TRAIT(body, TRAIT_ARCYNE, "z121_antagonist_grant")
	if(devotion_floor)
		if(!body.devotion || body.devotion.max_devotion < devotion_floor || body.devotion.devotion < devotion_floor)
			notes += "补足虔诚至至少 [devotion_floor] 点[body.devotion ? "" : "并建立虔诚恢复机制"]"
		if(!body.devotion || !body.hud_used?.bloodpool || (body.get_vampire_generation() && !istype(body.hud_used.bloodpool, /atom/movable/screen/bloodpool/z121_devotion)))
			notes += "补上虔诚条，显示当前值和上限。"
		if(apply)
			body.z121_ensure_devotion(devotion_floor)
	return null

/proc/z121_role_powers(mob/living/carbon/human/body, list/config, list/notes, apply = FALSE)
	var/list/levels = list()
	for(var/list/row as anything in config["skills"])
		var/path = text2path(row["id"])
		levels[path] = min(SKILL_LEVEL_LEGENDARY, z121_role_skill_base(body, path) + row["n"])
	var/error = z121_role_requirements(body, config["abilities"], config["add"], config["remove"], levels, notes, apply)
	if(error)
		return error
	for(var/path in levels)
		var/current = z121_role_skill_base(body, path)
		var/datum/skill/skill = GetSkillRef(path)
		notes += "[skill.name]：[current] → [levels[path]]"
		if(apply && levels[path] > current)
			body.adjust_skillrank(path, levels[path] - current)
	if(apply)
		for(var/id in config["abilities"])
			var/path = text2path(id)
			if(z121_role_has_ability(body, path))
				continue
			var/datum/ability = new path()
			if(istype(ability, /datum/action/cooldown/spell/z121_fulu))
				var/datum/action/cooldown/spell/z121_fulu/formula = ability
				formula.source_aspect = /datum/magic_aspect/z121_fulu
			body.mind.AddSpell(ability, body)
			if(!body.mind.has_spell(path, TRUE))
				return "角色未能接收能力「[z121_role_catalog()["abilities"][id]]」。"
			if(istype(ability, /datum/action/cooldown/spell))
				body.mind.z121_keep_independent_spell(ability)
	return null

/proc/z121_role_deliver(mob/living/carbon/human/body, list/items)
	var/list/delivered = list()
	for(var/list/row as anything in items)
		var/obj/item/path = text2path(row["id"])
		var/worn = 0
		var/held = 0
		var/dropped = 0
		var/failed = 0
		for(var/i in 1 to row["n"])
			var/obj/item/item = new path(get_turf(body))
			if(QDELETED(item))
				failed++
				continue
			if(z121_role_equip(body, item))
				worn++
			else if(body.put_in_hands(item))
				held++
			else
				dropped++
		delivered += "[initial(path.name)]：穿戴 [worn]，手持 [held]，脚边 [dropped][failed ? "，生成失败 [failed]" : ""]"
	return delivered

// 原版自动穿戴可能等待角色读条，角色发放必须在同一次提交中完成。
/proc/z121_role_equip(mob/living/carbon/human/body, obj/item/item)
	var/static/list/default_slots = list(SLOT_BACK, SLOT_RING, SLOT_WRISTS, SLOT_PANTS, SLOT_ARMOR, SLOT_WEAR_MASK, SLOT_HEAD, SLOT_NECK, SLOT_SHOES, SLOT_GLOVES, SLOT_GLASSES, SLOT_BELT, SLOT_S_STORE, SLOT_MOUTH, SLOT_BACK_R, SLOT_BACK_L, SLOT_BELT_L, SLOT_BELT_R, SLOT_CLOAK, SLOT_SHIRT, SLOT_L_STORE, SLOT_R_STORE, SLOT_GENERC_DEXTROUS_STORAGE)
	for(var/slot in (item.slot_equipment_priority || default_slots))
		if(body.equip_to_slot_if_possible(item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
			return TRUE
	return FALSE
