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
	if(skill && ispath(skill.weapon_skill, /datum/skill) && item_path == source_type)
		effects["持械技能"] = list(skill.required_trait, skill.weapon_skill, skill.skill_amount, skill.unique)
	var/datum/component/silverbless/silver = source.GetComponent(/datum/component/silverbless)
	if(silver && item_path == source_type)
		effects["祝圣"] = list(silver.is_blessed, silver.silver_type, silver.added_force, silver.added_blade_int, silver.added_int, silver.added_def)
	var/datum/component/timed = source.GetComponent(/datum/component/enchanted_weapon) || source.GetComponent(/datum/component/fit_clothing)
	if(timed && timed.vars["endtime"] > world.time)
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
		/datum/magic_item/greater/frostveil, /datum/magic_item/greater/phoenixguard,
		/datum/magic_item/mundane/nomagic, /datum/magic_item/mundane/silver)
	var/list/runes = list()
	for(var/datum/magic_item/rune in enchantment.magical_effects)
		if(!(rune.type in independent))
			note += "未模拟[initial(rune.name)]。"
			continue
		var/last_used = rune.vars["last_used"]
		runes += list(list(rune.type, isnum(last_used) ? last_used : null))
	if(length(runes))
		effects["符文"] = runes
		var/mob/living/wearer = source.loc
		var/datum/status_effect/lock = wearer.has_status_effect(/datum/status_effect/debuff/enchantmenttriggered)
		if(lock && lock.duration > world.time)
			effects["符文冷却"] = lock.duration

/datum/z121_mirror_gear/proc/restore_effects(obj/item/item)
	var/list/hood_light = effects["兜帽灯光"]
	if(hood_light)
		// 同步兜帽注能及光源，不触发手动切换时的音效和火花。
		var/obj/item/clothing/head/roguetown/helmet/leather/shaman_hood/hood = item
		hood.lux_consumed = hood_light[1]
		hood.set_light_range_power_color(hood_light[2], hood_light[3], hood_light[4])
		hood.set_light_on(values["on"])
	var/list/skill = effects["持械技能"]
	if(skill && !item.GetComponent(/datum/component/skill_blessed))
		item.AddComponent(/datum/component/skill_blessed, skill[1], skill[2], skill[3], skill[4])
	var/list/silver = effects["祝圣"]
	if(silver)
		var/datum/component/silverbless/blessing = item.GetComponent(/datum/component/silverbless)
		if(!blessing)
			item.AddComponent(/datum/component/silverbless, silver[1], silver[2], silver[3], silver[4], silver[5], silver[6])
		else if(silver[1] && !blessing.is_blessed)
			blessing.apply_bless(silver[1])
	var/list/timed = effects["附魔"]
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
		else
			ward_copy.charges = ward[5]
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
		if(isnum(row[2]) && ("last_used" in rune.vars))
			rune.vars["last_used"] = row[2]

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
	var/datum/component/z121_item_stat_bonuses/custom = item.GetComponent(/datum/component/z121_item_stat_bonuses)
	if(custom?.holder == body)
		for(var/key in custom.actual_bonuses)
			bonus[key] += custom.actual_bonuses[key]
	return bonus
