// 快照中仅存状态的值和定义路径。组件、信号、计时器与剩余使用次数均由训练装备独立管理。
/datum/z121_mirror_gear/proc/capture_effects(obj/item/source)
	effects = list()
	if(source.GetComponent(/datum/component/z121_item_stat_bonuses))
		effects["自定义属性"] = TRUE
	// 职业或契约绑定的原件不能直接生成。只模拟原件当前实际赋予的数值，
	// 交给副本的穿脱组件回收，不给人偶添加原主人的职业、权限或动词。
	if(item_path != source_type && source.z121_stat_bonus_mode == "手持或佩戴")
		var/list/intrinsic = applied_stats(source, source.loc, TRUE)
		if(length(intrinsic))
			var/static/list/fields = list(STATKEY_STR = "z121_bonus_strength", STATKEY_PER = "z121_bonus_perception",
				STATKEY_INT = "z121_bonus_intelligence", STATKEY_CON = "z121_bonus_constitution",
				STATKEY_WIL = "z121_bonus_willpower", STATKEY_SPD = "z121_bonus_speed", STATKEY_LCK = "z121_bonus_luck")
			for(var/stat in intrinsic)
				values[fields[stat]] += intrinsic[stat]
			effects["自定义属性"] = TRUE
			note += "已独立模拟当前装备属性加成。"
	var/datum/component/adjustable_clothing/adjust = source.GetComponent(/datum/component/adjustable_clothing)
	if(adjust)
		effects["开合"] = list("stage" = adjust.stage, "lost" = adjust.flags_removed)
	if(item_path == source_type && istype(source, /obj/item/clothing/head/roguetown/helmet/leather/shaman_hood))
		var/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/hood = source
		effects["兜帽灯光"] = list(hood.lux_consumed, hood.light_outer_range, hood.light_power, hood.light_color)
	var/datum/component/skill_blessed/skill = source.GetComponent(/datum/component/skill_blessed)
	if(skill && ispath(skill.weapon_skill, /datum/skill))
		var/unique = skill.unique && item_path == source_type
		effects["持械技能"] = list(skill.required_trait, skill.weapon_skill, skill.skill_amount, unique, skill.original_user == source.loc)
		if(skill.unique && !unique)
			note += "保留持械技能等级，未复现专属招式的命中修正。"
	var/datum/component/silverbless/silver = source.GetComponent(/datum/component/silverbless)
	if(silver && (ispath(item_path, /obj/item/rogueweapon) || ispath(item_path, /obj/item/clothing/gloves/roguetown/bandages/abboteer) || ispath(item_path, /obj/item/clothing/gloves/roguetown/knuckles)))
		effects["祝圣"] = list(silver.is_blessed, silver.silver_type, silver.added_force, silver.added_blade_int, silver.added_int, silver.added_def)
	else if(silver)
		note += "保留祝圣后的数值，替身不触发祝圣的穿脱效果。"
	var/datum/component/timed = source.GetComponent(/datum/component/enchanted_weapon) || source.GetComponent(/datum/component/fit_clothing)
	var/supported_enchant = (istype(timed, /datum/component/enchanted_weapon) && ispath(item_path, /obj/item/rogueweapon)) || (istype(timed, /datum/component/fit_clothing) && ispath(item_path, /obj/item/clothing))
	if(timed && !supported_enchant)
		note += "替身不支持该限时附魔，只保留开场数值，无法按时移除或续期。"
	else if(timed && timed.vars["endtime"] > world.time)
		effects["附魔"] = list("type" = timed.type, "end" = timed.vars["endtime"], "refresh" = timed.vars["allow_refresh"],
			"duration" = timed.vars["overridden_duration"], "skill" = timed.vars["refresh_skill"], "enchant" = timed.vars["enchant_type"])
	var/datum/component/anti_magic/ward = source.GetComponent(/datum/component/anti_magic)
	if(ward)
		effects["抗魔"] = list(ward.magic, ward.holy, ward.psychic, ward.allowed_slots, ward.charges, ward.blocks_self)
		if(ward.reaction || ward.expire)
			note += "抗魔仅使用镜像原型自己的回调。"
	if(istype(source, /obj/item/clothing/ring/active/nomag))
		var/obj/item/clothing/ring/active/nomag/ring = source
		if(ring.active)
			effects["临时抗魔"] = ring.cooldowny + ring.activetime
	var/datum/component/magic_item/enchantment = source.GetComponent(/datum/component/magic_item)
	if(!enchantment)
		return
	var/static/list/independent = list(
		/datum/magic_item/superior/nightvision, /datum/magic_item/superior/unbreaking,
		/datum/magic_item/superior/featherstep, /datum/magic_item/superior/fireresist,
		/datum/magic_item/superior/trekk, /datum/magic_item/greater/lifesteal,
		/datum/magic_item/mundane/nomagic, /datum/magic_item/mundane/silver, /datum/magic_item/mundane/xylix,
		/datum/magic_item/mythic/briarcurse)
	var/static/list/omissions = list(
		/datum/magic_item/greater/phoenixguard = "反击会点燃攻击者并可能蔓延",
		/datum/magic_item/greater/frostveil = "受击时会使场外攻击者受寒",
		/datum/magic_item/greater/lightning = "连锁放电会波及旁人",
		/datum/magic_item/mythic/chaos_storm = "范围伤害会波及旁人",
		/datum/magic_item/mythic/infernalflame = "点燃可能蔓延到场外",
		/datum/magic_item/mythic/rewind = "不复用原主人的地点或回溯计时",
		/datum/magic_item/greater/woundclosing = "不授予主动治疗法术",
		/datum/magic_item/greater/returningweapon = "不绑定召回法术或召回原件")
	var/list/runes = list()
	for(var/datum/magic_item/rune in enchantment.magical_effects)
		if(!(rune.type in independent))
			var/reason = omissions[rune.type] || "只保留已有数值，不触发该符文的额外效果"
			note += "未模拟[initial(rune.name)]（[reason]）。"
			continue
		runes += list(list(rune.type, rune_state(rune)))
	if(length(runes))
		effects["符文"] = runes
		var/mob/living/wearer = source.loc
		if(wearer.has_status_effect(/datum/status_effect/debuff/enchantmenttriggered))
			note += "保留物品自己的触发计时，角色共享的附魔冷却按开场状态重置。"

// 触发时刻沿用世界时钟，穿戴产生的 active_item 等标记由副本自己的回调维护。
/datum/z121_mirror_gear/proc/rune_state(datum/magic_item/rune)
	var/list/state = list()
	for(var/field in list("last_used", "flat_heal", "warned"))
		if((field in rune.vars) && (isnum(rune.vars[field]) || isnull(rune.vars[field])))
			state[field] = rune.vars[field]
	return state

// 原生持械祝福由最先拿起的武器占用。镜像固定先装左手，双持时按原件的归属校正。
/datum/z121_practice_config/combat_dummy/mirror/proc/reconcile_blessing(mob/living/carbon/human/body)
	if(QDELETED(body))
		return
	var/datum/component/skill_blessed/preferred
	var/datum/component/skill_blessed/current
	for(var/hand in 1 to 2)
		var/key = "[-hand]"
		var/obj/item/item = body.get_item_for_held_index(hand)
		if(!item)
			continue
		var/datum/z121_mirror_gear/entry = gear[key]
		if(!(key in using_copy) || !entry || item.loc != body || item.type != entry.item_path || entry.held_index != hand)
			return
		var/list/skill = entry.effects["持械技能"]
		var/datum/component/skill_blessed/blessing = item.GetComponent(/datum/component/skill_blessed)
		if(!skill || !blessing || skill[2] != blessing.weapon_skill)
			continue
		if(skill[5])
			preferred = blessing
		if(blessing.original_user == body)
			current = blessing
	if(!preferred || preferred == current || !HAS_TRAIT(body, preferred.required_trait))
		return
	if(current)
		// 原生 remove_skill 在武器仍握在手里时直接返回。这里只撤回本副本先前授予的一级或多级技能，
		// 不卸下装备，不触发丢弃、重新拾取、银器反噬等无关回调。
		if(isnull(current.original_skill) || !HAS_TRAIT(body, TRAIT_SKILLBLESSED))
			return
		body.adjust_skillrank_down_to(current.weapon_skill, current.original_skill, silent = TRUE)
		REMOVE_TRAIT(body, TRAIT_SKILLBLESSED, TRAIT_GENERIC)
		if(current.unique)
			current.trait_unique_drop(body)
		current.original_user = null
		current.original_skill = null
	preferred.on_equip()
	if(current && preferred.original_user != body)
		current.on_equip()

// 倒计时复核和开场说明使用同一份实装核对。只比较绝对到期时间，不以剩余秒数作为缓存键。
/datum/z121_mirror_gear/proc/check_effects(obj/item/item, list/issues)
	var/list/adjustment = effects["开合"]
	if(adjustment && item_path == source_type)
		var/datum/component/adjustable_clothing/adjust = item.GetComponent(/datum/component/adjustable_clothing)
		if(!adjust || adjust.stage != adjustment["stage"] || adjust.flags_removed != adjustment["lost"])
			issues += "穿戴档位或破损位置"
	var/list/skill = effects["持械技能"]
	if(skill)
		var/datum/component/skill_blessed/blessing = item.GetComponent(/datum/component/skill_blessed)
		if(!blessing || blessing.weapon_skill != skill[2] || blessing.skill_amount != skill[3] || (blessing.original_user == item.loc) != skill[5])
			issues += "持械技能或生效手"
	var/list/silver = effects["祝圣"]
	if(silver)
		var/datum/component/silverbless/blessing = item.GetComponent(/datum/component/silverbless)
		if(!blessing || blessing.is_blessed != silver[1] || blessing.silver_type != silver[2])
			issues += "祝圣"
	var/list/timed = effects["附魔"]
	var/datum/component/enchant = item.GetComponent(/datum/component/enchanted_weapon) || item.GetComponent(/datum/component/fit_clothing)
	if(timed && timed["end"] > world.time)
		if(!enchant || enchant.type != timed["type"] || enchant.vars["endtime"] != timed["end"] || enchant.vars["enchant_type"] != timed["enchant"])
			issues += "限时附魔或到期时间"
	else if(enchant)
		issues += "额外限时附魔"
	var/list/ward = effects["抗魔"]
	var/datum/component/anti_magic/protect = item.GetComponent(/datum/component/anti_magic)
	if(ward)
		if(!protect || ward[1] != protect.magic || ward[2] != protect.holy || ward[3] != protect.psychic || ward[4] != protect.allowed_slots || ward[5] != protect.charges || ward[6] != protect.blocks_self)
			issues += "抗魔范围或剩余次数"
	else if(protect)
		issues += "额外抗魔"
	if(effects["临时抗魔"] > world.time && !item.vars["active"])
		issues += "抗魔戒指未激活"
	var/datum/component/magic_item/magic = item.GetComponent(/datum/component/magic_item)
	var/list/actual = magic?.magical_effects?.Copy()
	for(var/list/row in effects["符文"])
		var/datum/magic_item/rune_type = row[1]
		var/datum/magic_item/rune
		if(length(actual))
			rune = locate(rune_type) in actual
		if(!rune || json_encode(rune_state(rune)) != json_encode(row[2]))
			issues += "[initial(rune_type.name)]符文或触发状态"
		if(rune)
			actual -= rune
	for(var/datum/magic_item/extra in actual)
		issues += "额外符文[initial(extra.name)]"

/datum/z121_mirror_gear/proc/restore_effects(obj/item/item)
	var/list/hood_light = effects["兜帽灯光"]
	if(hood_light)
		// 同步兜帽注能及光源，不触发手动切换时的音效和火花。
		var/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/hood = item
		hood.lux_consumed = hood_light[1]
		hood.set_light_range_power_color(hood_light[2], hood_light[3], hood_light[4])
		hood.set_light_on(values["on"])
	var/list/skill = effects["持械技能"]
	var/datum/component/skill_blessed/skill_copy = item.GetComponent(/datum/component/skill_blessed)
	if(skill)
		if(!skill_copy)
			item.AddComponent(/datum/component/skill_blessed, skill[1], skill[2], skill[3], skill[4])
		else
			skill_copy.required_trait = skill[1]
			skill_copy.weapon_skill = skill[2]
			skill_copy.skill_amount = skill[3]
			skill_copy.unique = skill[4]
	else if(skill_copy)
		qdel(skill_copy)
	var/list/silver = effects["祝圣"]
	if(silver)
		var/datum/component/silverbless/blessing = item.GetComponent(/datum/component/silverbless)
		if(!blessing)
			item.AddComponent(/datum/component/silverbless, silver[1], silver[2], silver[3], silver[4], silver[5], silver[6])
		else
			blessing.silver_type = silver[2]
			blessing.added_force = silver[3]
			blessing.added_blade_int = silver[4]
			blessing.added_int = silver[5]
			blessing.added_def = silver[6]
			if(silver[1] && silver[1] != blessing.is_blessed)
				blessing.apply_bless(silver[1])
			else
				blessing.is_blessed = silver[1]
	var/list/timed = effects["附魔"]
	var/datum/component/default_enchant = item.GetComponent(/datum/component/enchanted_weapon) || item.GetComponent(/datum/component/fit_clothing)
	if(default_enchant)
		qdel(default_enchant)
	if(timed && timed["end"] > world.time)
		var/datum/component/enchantment = item.AddComponent(timed["type"], timed["end"] - world.time, timed["refresh"], timed["skill"], timed["enchant"])
		if(enchantment)
			enchantment.vars["allow_refresh"] = timed["refresh"]
			enchantment.vars["overridden_duration"] = timed["duration"]
	var/list/ward = effects["抗魔"]
	var/datum/component/anti_magic/ward_copy = item.GetComponent(/datum/component/anti_magic)
	if(ward)
		if(!ward_copy)
			ward_copy = item.AddComponent(/datum/component/anti_magic, ward[1], ward[2], ward[3], ward[4], ward[5], ward[6])
		if(ward_copy)
			ward_copy.magic = ward[1]
			ward_copy.holy = ward[2]
			ward_copy.psychic = ward[3]
			ward_copy.allowed_slots = ward[4]
			ward_copy.charges = ward[5]
			ward_copy.blocks_self = ward[6]
	else if(ward_copy)
		qdel(ward_copy)
	if(effects["临时抗魔"] > world.time && istype(item, /obj/item/clothing/ring/active/nomag))
		var/obj/item/clothing/ring/active/nomag/ring = item
		ring.active = TRUE
		addtimer(CALLBACK(ring, TYPE_PROC_REF(/obj/item/clothing/ring/active, demagicify)), effects["临时抗魔"] - world.time)
	var/datum/component/magic_item/innate = item.GetComponent(/datum/component/magic_item)
	var/list/existing = innate?.magical_effects?.Copy()
	for(var/list/row in effects["符文"])
		// 部分原型自带符文，一个原生实例只能对应一次记录。
		var/rune_type = row[1]
		var/datum/magic_item/rune
		if(length(existing))
			rune = locate(rune_type) in existing
		if(rune)
			existing -= rune
		else
			rune = new rune_type()
			item.AddComponent(/datum/component/magic_item, rune)
		var/list/state = row[2]
		for(var/field in state)
			rune.vars[field] = state[field]

// 仅扣除原生装备回调直接写入的属性。状态效果和临时技能由镜像配置分别处理。
/datum/z121_mirror_gear/proc/applied_stats(obj/item/item, mob/living/carbon/human/body, intrinsic_only = FALSE)
	var/list/bonus = list()
	if(QDELETED(item) || QDELETED(body) || item.loc != body)
		return bonus
	if(item.vars["active_item"])
		if(istype(item, /obj/item/clothing/ring/statgemerald))
			bonus = list(STATKEY_SPD = 1, STATKEY_LCK = 1)
		else if(istype(item, /obj/item/clothing/ring/statonyx))
			bonus = list(STATKEY_CON = 1, STATKEY_WIL = 1)
		else if(istype(item, /obj/item/clothing/ring/statamythortz))
			bonus = list(STATKEY_INT = 1, STATKEY_PER = 1)
		else if(istype(item, /obj/item/clothing/ring/statrontz))
			bonus = list(STATKEY_STR = 1)
		else if(istype(item, /obj/item/clothing/ring/statdorpel))
			bonus = list(STATKEY_SPD = 1, STATKEY_LCK = 1, STATKEY_STR = 1, STATKEY_INT = 1, STATKEY_PER = 1, STATKEY_CON = 1, STATKEY_WIL = 1)
		else if(istype(item, /obj/item/clothing/ring/dragon_ring))
			bonus = list(STATKEY_STR = 2, STATKEY_CON = 2, STATKEY_WIL = 2)
		else if(istype(item, /obj/item/rogueweapon/spear/keep_standard) && (body.job == "Man at Arms" || body.job == "Janissary"))
			bonus = list(STATKEY_LCK = 3, STATKEY_PER = 2)
		else if(istype(item, /obj/item/clothing/neck/roguetown/dragon_scale) && body.mind?.special_role == "Bandit")
			bonus = list(STATKEY_LCK = 2)
		else if(istype(item, /obj/item/clothing/neck/roguetown/psicross/malum/secret))
			bonus = list(STATKEY_INT = 3, STATKEY_LCK = 3, STATKEY_STR = -3)
		else if(istype(item, /obj/item/clothing/neck/roguetown/psicross/weeping))
			bonus = list(STATKEY_STR = 3, STATKEY_WIL = 3, STATKEY_CON = -3)
		else if(istype(item, /obj/item/clothing/head/roguetown/helmet/heavy/mimic))
			bonus = list(STATKEY_LCK = 5, STATKEY_CON = -5)
		else if(istype(item, /obj/item/clothing/suit/roguetown/armor/plate/ancient/artificer))
			bonus = item.vars["mode"] == 1 ? list(STATKEY_INT = 3) : list(STATKEY_STR = 2, STATKEY_WIL = 2)
	if(item.vars["goodluckactivated"])
		bonus[STATKEY_LCK] += 1
	if(item.vars["bronzeplatecumbersome"])
		bonus[STATKEY_CON] += 1
		bonus[STATKEY_SPD] -= 1
	if(istype(item, /obj/item/clothing/head/roguetown/wizhat/gen/wise) && body.head == item && body.statindex["wisehat"])
		bonus[STATKEY_INT] += 2
	if(intrinsic_only)
		return bonus
	var/datum/component/magic_item/enchantment = item.GetComponent(/datum/component/magic_item)
	for(var/datum/magic_item/superior/featherstep/feather in enchantment?.magical_effects)
		if(feather.active_item)
			bonus[STATKEY_SPD] += 1
	for(var/datum/magic_item/mundane/xylix/luck in enchantment?.magical_effects)
		if(luck.active_item)
			bonus[STATKEY_LCK] += 1
	var/datum/component/z121_item_stat_bonuses/custom = item.GetComponent(/datum/component/z121_item_stat_bonuses)
	if(custom?.holder == body)
		for(var/key in custom.actual_bonuses)
			bonus[key] += custom.actual_bonuses[key]
	return bonus
