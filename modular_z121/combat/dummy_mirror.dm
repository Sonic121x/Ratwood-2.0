// 镜像只属于这次连接的这个角色。切换流派时仅切换编辑对象，重新复制成功才替换旧快照。
/datum/z121_dummy_settings/proc/select_mirror(mob/living/carbon/human/user, recopy)
	if(mirror_config && mirror_owner?.resolve() != user)
		clear_mirror()
	if(!mirror_config || recopy)
		var/datum/z121_practice_config/combat_dummy/mirror/fresh = new
		var/error = fresh.copy_from(user)
		if(error)
			qdel(fresh)
			return error
		if(!mirror_config)
			mirror_owner = WEAKREF(user)
			RegisterSignal(user, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING), PROC_REF(clear_mirror))
		else
			if(config == mirror_config)
				config = null
			QDEL_NULL(mirror_config)
		mirror_config = fresh
	config = mirror_config
	return null

/datum/z121_dummy_settings/proc/clear_mirror()
	SIGNAL_HANDLER
	var/mob/owner = mirror_owner?.resolve()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_QDELETING))
	mirror_owner = null
	if(config == mirror_config)
		config = regular_config
	QDEL_NULL(mirror_config)

// 原始数据不保存来源角色、物品实例、容器内容或身份信息。装备快照按槽位只读复用。
/datum/z121_practice_config/combat_dummy/mirror
	preset = "mirror"
	tier = null
	var/source_race
	var/race_path = /datum/species/human/northern
	var/body_scale = BODY_SIZE_NORMAL
	var/size_trait
	var/list/trait_choices = list()
	var/list/observed_traits = list()
	var/list/gear = list()
	var/list/using_copy
	// 手动留空也必须锁定，不能仅根据 equipment 里是否有物品来判断。
	var/list/manual_slots = list()
	var/list/manual_stats = list()
	var/list/manual_skills = list()
	var/list/manual_traits = list()
	// 面板仍只接受 1～20。原身已有的溢出和小数只从服务器快照取值。
	var/list/base_offsets = list()
	var/list/extra_slots = list()
	var/list/omissions = list()

/datum/z121_practice_config/combat_dummy/mirror/Destroy()
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		qdel(entry)
	gear = null
	return ..()

/datum/z121_practice_config/combat_dummy/mirror/preset_name()
	return "镜像"

/datum/z121_practice_config/combat_dummy/mirror/is_customized()
	// 即使换成同类型的普通装备，也已丢失原快照的强化值。
	return length(manual_slots) || length(manual_stats) || length(manual_skills) || length(manual_traits) || attributes_changed()

/datum/z121_practice_config/combat_dummy/mirror/editable_skills()
	return SSskills.all_skills

/datum/z121_practice_config/combat_dummy/mirror/editable_traits()
	return trait_choices

// 复制清单只由服务器构建。面板仍然只能增删原来开放的特性。
/datum/z121_practice_config/combat_dummy/mirror/valid_trait(id)
	return (id in original_traits) || ..()

/mob/living/carbon/human/species/z121_practice/combat_dummy/z121_has_limit_break()
	return HAS_TRAIT_FROM(src, TRAIT_Z121_LIMIT_BREAK, "z121_practice") || ..()

/datum/z121_practice_config/combat_dummy/mirror/proc/read_failure(label, exception/problem)
	omissions |= "[label]读取异常，已跳过异常项并保留其余数据。"
	if(istype(problem))
		log_runtime("战斗人偶镜像：[label]：[problem.name]（[problem.file] 第 [problem.line] 行）")
	else
		log_runtime("战斗人偶镜像：[label]：[problem]")

/datum/z121_practice_config/combat_dummy/mirror/copy_from(mob/living/carbon/human/body)
	if(QDELETED(body))
		return "镜像来源已离场。"
	// 每次采集都使用全新配置。先补齐所有键，读取失败时不取上一份镜像的值。
	original_stats = stats.Copy()
	original_traits = list()
	original_skills = list()
	for(var/path in SSskills.all_skills)
		original_skills["[path]"] = SKILL_LEVEL_NONE
	active_hand = body.active_hand_index == 1 ? 1 : 2
	try
		source_race = body.dna?.species?.type
		if(source_race && ("[source_race]" in z121_practice_species()))
			race_path = source_race
			species_id = "[race_path]"
		else
			omissions += "未能读取可生成的种族，使用人类身体。"
		if(isnum(body.dna?.current_body_size))
			body_scale = clamp(body.dna.current_body_size, BODY_SIZE_MIN, BODY_SIZE_MAX)
	catch(var/exception/problem)
		read_failure("种族与体型", problem)
	try
		capture_skills(body)
	catch(var/exception/skill_error)
		read_failure("技能", skill_error)
	try
		capture_gear(body)
	catch(var/exception/gear_error)
		read_failure("装备", gear_error)
	try
		capture_traits(body)
	catch(var/exception/trait_error)
		read_failure("特性", trait_error)
	try
		var/list/values = base_attributes(body)
		for(var/id in MOBSTATS)
			if(islist(values) && z121_role_integer(values[id], 1, 20))
				original_stats[id] = values[id]
			else
				base_offsets -= id
				omissions |= "[get_stat_display_name(id)]无法读取，基础值使用 10。"
	catch(var/exception/stat_error)
		base_offsets.Cut()
		read_failure("基础属性", stat_error)
	restore_original()
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/capture_skills(mob/living/carbon/human/body)
	if(!body.skills || body.skills.current != body || !islist(body.skills.known_skills))
		omissions += "当前角色的技能尚未就绪，基础技能使用 0 级。"
		return
	for(var/path in SSskills.all_skills)
		var/datum/skill/skill
		try
			skill = GetSkillRef(path)
			var/level = body.skills.known_skills[skill]
			if(isnull(level))
				continue
			if(z121_role_integer(level, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY))
				original_skills["[path]"] = level
			else
				omissions += "[skill.name]等级无效，使用 0 级。"
		catch(var/exception/problem)
			read_failure("技能 [skill?.name]", problem)
	// 工匠胸甲仅在已通晓对应技能且未满级时实际提高一级，穿戴副本时由原生流程重算。
	var/obj/item/clothing/suit/roguetown/armor/plate/ancient/artificer/plate = body.wear_armor
	if(istype(plate) && plate.active_item)
		var/training
		if(plate.mode == 1 && !plate.legendaryarcane)
			training = /datum/skill/magic/arcane
		if(plate.mode == 2 && !plate.legendaryathletics)
			training = /datum/skill/misc/athletics
		if(training && original_skills["[training]"])
			original_skills["[training]"]--

/datum/z121_practice_config/combat_dummy/mirror/proc/capture_traits(mob/living/carbon/human/body)
	// 这里只限定可以手动编辑的项目。其余特性同样读取，但不能通过界面自行授予。
	trait_choices = allowed_traits | list(TRAIT_LONGSWORDSMAN, TRAIT_SABRIST, TRAIT_BARBARICFIGHTER,
		TRAIT_TAVERN_FIGHTER, TRAIT_STRONGKICK, TRAIT_CIVILIZEDBARBARIAN, TRAIT_BLOOD_RESISTANCE,
		TRAIT_CRITICAL_WEAKNESS, TRAIT_STEELHEARTED, TRAIT_LIGHT_STEP, TRAIT_BREADY, TRAIT_SHARPER_BLADES,
		TRAIT_NATURALARMOR, TRAIT_COMBAT_AWARE, TRAIT_MAGEARMOR, TRAIT_MAGEDEXTERITY,
		TRAIT_UNCAPPED_SPEED, TRAIT_SHATTER_WEAKNESS, TRAIT_HARDDISMEMBER, TRAIT_EASYDISMEMBER,
		TRAIT_IGNOREDAMAGESLOWDOWN, TRAIT_FIRE_RESIST)
	var/datum/species/race = body.dna?.species
	if(race)
		trait_choices -= race.inherent_traits
		trait_choices -= race.banned_traits
	var/list/equipment_traits = list()
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		try
			if(!islist(entry.effects))
				continue
			var/list/granted = entry.effects["装备特性"]
			var/list/origins = entry.effects["特性来源"]
			if(!islist(granted))
				continue
			for(var/id in granted)
				if(!equipment_traits[id])
					equipment_traits[id] = list()
				if(islist(origins) && islist(origins[id]))
					equipment_traits[id] |= origins[id]
		catch(var/exception/gear_error)
			read_failure("[entry.source_name]的特性", gear_error)
	for(var/id in body.status_traits)
		if(!istext(id) || !length(id))
			continue
		observed_traits += id
		try
			if(!has_base_source(body, id, equipment_traits))
				continue
			if((id == TRAIT_BIGGUY || id == TRAIT_PETITE) && !size_trait && !(id in race?.inherent_traits))
				size_trait = id
				continue
			original_traits += id
		catch(var/exception/problem)
			read_failure("特性 [get_rogue_trait_display(id)]", problem)

// 同名特性可能同时来自角色、物品和多个状态。只要存在常驻来源，就保留独立的一份。
/datum/z121_practice_config/combat_dummy/mirror/proc/has_base_source(mob/living/carbon/human/body, id, list/equipment_traits)
	var/list/sources = body.status_traits[id]
	if(!islist(sources))
		return FALSE
	var/static/list/permanent = list(JOB_TRAIT, ORIGIN_TRAIT, ROUNDSTART_TRAIT, TRAIT_VIRTUE, ADVENTURER_TRAIT, SPECIES_TRAIT, ADMIN_TRAIT)
	for(var/source in sources)
		if(source in permanent)
			return TRUE
	var/list/remaining = sources.Copy()
	for(var/datum/status_effect/effect in body.status_effects)
		if(!QDELETED(effect) && effect.owner == body)
			remaining -= effect_sources(effect, id)
			if(!length(remaining))
				return FALSE
	if(id == TRAIT_SKILLBLESSED)
		remaining -= TRAIT_GENERIC
	if(id in equipment_traits)
		remaining -= equipment_traits[id]
	for(var/source in remaining)
		if(isitem(source) || ispath(source, /obj/item) || ispath(source, /datum/magic_item))
			continue
		if((id in equipment_traits) && istext(source) && (findtext(source, "/obj/item/") || findtext(source, "/datum/magic_item/") || findtext(source, "\[0x")))
			continue
		return TRUE
	return FALSE

/datum/z121_practice_config/combat_dummy/mirror/proc/capture_gear(mob/living/carbon/human/body)
	var/list/slots = z121_practice_slots()
	var/mutant_hands = body.dna?.species?.mutanthands
	for(var/key in slots)
		var/slot = text2num(key)
		try
			var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
			if(QDELETED(item) || item.loc != body || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing) || (mutant_hands && istype(item, mutant_hands)))
				continue
			capture_slot(body, item, slot, key)
		catch(var/exception/problem)
			read_failure(slots[key], problem)
	// 原生 SLOT_BACK 穿戴时实际写入左右背槽。旧存档保留的独立背槽只映射到空位。
	var/obj/item/old_back = body.back
	if(!QDELETED(old_back) && old_back.loc == body && old_back != body.backl && old_back != body.backr)
		if(!body.backl && (old_back.slot_flags & ITEM_SLOT_BACK_L))
			capture_slot(body, old_back, SLOT_BACK, "[SLOT_BACK_L]")
		else if(!body.backr && (old_back.slot_flags & ITEM_SLOT_BACK_R))
			capture_slot(body, old_back, SLOT_BACK, "[SLOT_BACK_R]")
		else
			omissions += "旧背槽没有可用的左右背位。"
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		try
			entry.strip_skill_bonuses(original_skills)
		catch(var/exception/problem)
			read_failure("[slots[key]]的技能加成", problem)

/datum/z121_practice_config/combat_dummy/mirror/proc/capture_slot(mob/living/carbon/human/body, obj/item/item, slot, key)
	var/list/slots = z121_practice_slots()
	var/datum/z121_mirror_gear/entry = new
	var/captured = FALSE
	try
		if(slot < 0)
			var/datum/component/skill_blessed/blessing = item.GetComponent(/datum/component/skill_blessed)
			if(blessing && blessing.original_user == body && isnum(blessing.original_skill) && (blessing.weapon_skill in SSskills.all_skills))
				original_skills["[blessing.weapon_skill]"] = clamp(blessing.original_skill, SKILL_LEVEL_NONE, SKILL_LEVEL_LEGENDARY)
		captured = entry.capture(item, slot, body)
	catch(var/exception/problem)
		read_failure("[slots[key]] · [initial(item.name)]", problem)
	if(captured)
		// 可选效果读坏时仍保留本件的类型、品质、耐久、战技与已经读取的数值。
		try
			entry.ratings = entry.armor_ratings(item)
		catch(var/exception/armor_error)
			read_failure("[slots[key]] · [entry.source_name]护甲抗性", armor_error)
		try
			entry.stat_bonus = entry.applied_stats(item, body)
		catch(var/exception/stat_error)
			read_failure("[slots[key]] · [entry.source_name]装备加成", stat_error)
		try
			entry.capture_effects(item)
		catch(var/exception/effect_error)
			read_failure("[slots[key]] · [entry.source_name]附加效果", effect_error)
	else
		qdel(entry)
		// 丢弃未写完的记录。手持道具不换成武器，盾牌也不换成短剑。
		var/list/stock = equipment_options()[key]
		var/obj/item/replacement
		if(slot < 0)
			if(istype(item, /obj/item/rogueweapon/shield))
				replacement = /obj/item/rogueweapon/shield/iron
			else if(istype(item, /obj/item/rogueweapon))
				replacement = /obj/item/rogueweapon/mace
			else
				replacement = /obj/item/z121_mirror_prop
		else if(length(stock))
			replacement = text2path(stock[1])
		if(!replacement)
			omissions |= "[slots[key]]没有可用的训练替身，已留空。"
			return
		entry = new
		entry.item_path = replacement
		entry.source_type = item.type
		entry.source_name = initial(item.name)
		entry.label = initial(replacement.name)
		entry.note = "[entry.source_name]无法完整读取，改用[entry.label]。"
		entry.values = list()
		entry.effects = list()
		entry.equipped_state = list()
		if(slot < 0)
			entry.held_index = -slot
	if(!(key in equipment_options()))
		extra_slots[key] = slots[key]
	gear[key] = entry

/datum/z121_practice_config/combat_dummy/mirror/proc/use_human_fallback()
	race_path = /datum/species/human/northern
	species_id = "[race_path]"
	omissions |= "同族身体无法生成，本场使用人类身体。"
	return validate_config()

// 开战前按来源角色重新采集，倒计时末保留已经生成的身体，避免把回退误判为换角。
/datum/z121_practice_config/combat_dummy/mirror/proc/for_round(datum/z121_practice_config/combat_dummy/mirror/saved, mob/living/carbon/human/body, mob/living/carbon/human/spawned)
	if(QDELETED(saved))
		return "镜像配置已失效，请重新复制。"
	. = copy_from(body)
	if(.)
		return
	if(spawned)
		var/actual_race = spawned.dna?.species?.type
		if(!actual_race || actual_race != saved.race_path)
			return "人偶身体已变化，请重新发起挑战。"
		race_path = actual_race
		species_id = "[race_path]"
		if(source_race != race_path)
			omissions |= "本场继续使用已生成人偶的种族。"
	manual_stats = saved.manual_stats.Copy()
	manual_skills = saved.manual_skills.Copy()
	manual_traits = saved.manual_traits.Copy()
	for(var/id in manual_stats)
		stats[id] = saved.stats[id]
	for(var/id in manual_skills)
		skills[id] = saved.skills[id]
	for(var/id in manual_traits.Copy())
		if(!(id in trait_choices))
			manual_traits -= id
			continue
		if(id in saved.traits)
			traits |= id
		else
			traits -= id
	manual_slots = saved.manual_slots.Copy()
	for(var/key in manual_slots)
		using_copy -= key
		equipment -= key
		if(saved.equipment[key])
			equipment[key] = saved.equipment[key]
	var/list/slots = z121_practice_slots()
	for(var/key in using_copy.Copy())
		var/slot = text2num(key)
		if(((slot == SLOT_BELT_L || slot == SLOT_BELT_R) && !equipment["[SLOT_BELT]"]) || (slot == SLOT_S_STORE && !equipment["[SLOT_ARMOR]"]))
			using_copy -= key
			equipment -= key
			omissions += "[slots[key]]缺少对应的穿戴部位，已留空。"
	return validate_config()

/datum/z121_practice_config/combat_dummy/mirror/proc/base_value(id)
	return stats[id] + ((id in manual_stats) ? 0 : (base_offsets[id] || 0))

/datum/z121_practice_config/combat_dummy/mirror/apply_stats(mob/living/carbon/human/body)
	for(var/id in stats)
		z121_stat_delta(body, id, base_value(id) - z121_stat_total(body, id))

/datum/z121_practice_config/combat_dummy/mirror/proc/restore_original()
	stats = original_stats.Copy()
	skills = original_skills.Copy()
	traits = original_traits.Copy()
	equipment = list()
	manual_slots.Cut()
	manual_stats.Cut()
	manual_skills.Cut()
	manual_traits.Cut()
	load_copies()

/datum/z121_practice_config/combat_dummy/mirror/proc/load_copies()
	using_copy = list()
	for(var/key in gear)
		var/datum/z121_mirror_gear/entry = gear[key]
		equipment[key] = "[entry.item_path]"
		using_copy += key

/datum/z121_practice_config/combat_dummy/mirror/valid_preset()
	return preset == "mirror" && isnull(tier) && ispath(race_path, /datum/species) && species_id == "[race_path]"

/datum/z121_practice_config/combat_dummy/mirror/valid_item(slot)
	if(!(slot in using_copy))
		return ..()
	var/datum/z121_mirror_gear/entry = gear[slot]
	return entry && ispath(entry.item_path, /obj/item) && equipment[slot] == "[entry.item_path]"

/datum/z121_practice_config/combat_dummy/mirror/edit(action, list/params)
	if(action == "reset")
		restore_original()
		return null
	if(!islist(params) || !istext(params["id"]))
		return ..()
	var/key = params["id"]
	if(action != "equip")
		. = ..()
		if(!.)
			switch(action)
				if("stat")
					manual_stats |= key
				if("skill")
					manual_skills |= key
				if("trait")
					manual_traits |= key
		return
	if((key in extra_slots) && isnull(params["value"]))
		equipment -= key
	else
		. = ..()
		if(.)
			return
	// 换成同类型普通装备也会丢弃本槽的强化值。只能通过重置整份镜像取回。
	using_copy -= key
	manual_slots |= key

/datum/z121_practice_config/combat_dummy/mirror/panel_data()
	. = ..()
	var/list/notes = omissions.Copy()
	notes += "面板显示基础值。开战时重读未手调的项目，增益和减益按剩余时间生效。"
	var/list/automatic = list()
	for(var/id in (original_traits - trait_choices))
		automatic += get_rogue_trait_display(id)
	if(length(automatic))
		notes += "自动复制的其他特性：[jointext(automatic, "、")]。"
	for(var/id in base_offsets)
		if(base_offsets[id] && !(id in manual_stats))
			notes += "[get_stat_display_name(id)]的实际基础值为 [base_value(id)]，已保留面板范围外的数值或小数。"
	for(var/id in manual_stats)
		notes += "[get_stat_display_name(id)] · 手调为 [stats[id]]。"
	for(var/id in manual_skills)
		var/datum/skill/skill = GetSkillRef(text2path(id))
		notes += "[skill.name] · 手调为 [skills[id]] 级。"
	for(var/id in manual_traits)
		notes += "[get_rogue_trait_display(id)] · 手动[(id in traits) ? "启用" : "关闭"]。"
	var/list/display = equipment.Copy()
	var/list/slots = z121_practice_slots()
	for(var/key in manual_slots)
		notes += "[slots[key]] · [equipment[key] ? "手动指定" : "手动留空"]，不随开战更新。"
	for(var/key in using_copy)
		var/datum/z121_mirror_gear/entry = gear[key]
		display[key] = "mirror"
		.["labels"][key] = entry.label
		if(entry.note)
			notes += "[slots[key]] · [entry.note]"
		if(entry.two_handed && equipment[key == "-1" ? "-2" : "-1"])
			notes += "[slots[key]] · 另一只手已有装备，原双手握法无法使用。必须双手持用的武器需先清空另一只手。"
		else if(entry.alt_grip_type)
			notes += "[slots[key]] · 若替身、技能或特性不支持复制时的特殊握法，开局将使用常规握法。"
	.["equipment"] = display
	.["mirror"] = list("species" = z121_practice_species()[species_id], "size" = "[size_trait || "原生体型"] [round(body_scale * 100)]%",
		"hand" = active_hand == 1 ? "左手" : "右手", "slots" = extra_slots, "notes" = notes)

/datum/z121_practice_config/combat_dummy/mirror/prepare_item(obj/item/item, key, datum/z121_practice_round/duel)
	. = ..()
	if(. || !(key in using_copy))
		return
	var/datum/z121_mirror_gear/entry = gear[key]
	if(!entry || item.type != entry.item_path)
		return "训练替身与快照不符。"
	return entry.apply_to(item)

// 原生穿戴接口保留了旧槽的装卸回调，但 can_equip 不再接受这两个槽位。
// 仅对来自服务器快照的训练物品补齐前置检查，不开放手动选取。
/datum/z121_practice_config/combat_dummy/mirror/wear_item(mob/living/carbon/human/body, obj/item/item, slot)
	if(slot != SLOT_GLASSES && slot != SLOT_S_STORE)
		return ..()
	if(!("[slot]" in using_copy) || body.get_item_by_slot(slot) || (slot in body.dna.species.no_equip) || item.twohands_required)
		return FALSE
	if((item.is_silver || item.smeltresult == /obj/item/ingot/silver) && HAS_TRAIT(body, TRAIT_SILVER_WEAK))
		return FALSE
	if(slot == SLOT_GLASSES)
		if(!istype(item, /obj/item/clothing/glasses) || !body.get_bodypart(BODY_ZONE_HEAD))
			return FALSE
	else if(!body.wear_armor?.allowed || HAS_TRAIT(item, TRAIT_NODROP) || item.w_class > WEIGHT_CLASS_BULKY)
		return FALSE
	body.equip_to_slot(item, slot)
	body.update_a_intents()
	return body.get_item_by_slot(slot) == item

// 只回收尚未发放或仍由本场人偶持有的训练物品，绝不处理玩家身上的原件。
/datum/z121_practice_config/combat_dummy/mirror/proc/discard_failed_item(datum/z121_practice_round/combat_dummy/duel, key)
	var/obj/item/item = duel.issued_slots[key]
	if(!QDELETED(item))
		if(!(item in duel.issued) || (item.loc && item.loc != duel.pawn))
			return FALSE
		if(item.loc == duel.pawn && !duel.pawn.temporarilyRemoveItemFromInventory(item, TRUE, FALSE))
			return FALSE
		if(!QDELETED(item))
			duel.release_contents(item)
			qdel(item)
	duel.issued_slots -= key
	if(key == "[SLOT_SHOES]")
		duel.training_shoes = null
		duel.shoe_type = null
	return TRUE

/datum/z121_practice_config/combat_dummy/mirror/equip_slot(datum/z121_practice_round/combat_dummy/duel, key)
	if(duel.issued_slots[key] || !(key in using_copy) || (key in manual_slots))
		return ..()
	var/list/slots = z121_practice_slots()
	var/datum/z121_mirror_gear/entry = gear[key]
	var/problem
	for(var/attempt in 1 to 2)
		try
			problem = ..()
		catch(var/exception/error)
			read_failure("[slots[key]] · [entry.source_name]穿戴", error)
			problem = "穿戴时出现异常。"
		if(!problem)
			return null
		if(duel.ending || QDELETED(duel.pawn) || !discard_failed_item(duel, key))
			return problem
		if(attempt == 2 || text2num(key) > 0 || !ispath(entry.source_type, /obj/item/rogueweapon))
			break
		var/obj/item/replacement = ispath(entry.source_type, /obj/item/rogueweapon/shield) ? /obj/item/rogueweapon/shield/iron : /obj/item/rogueweapon/mace
		if(entry.item_path == replacement)
			break
		entry.note += "[slots[key]]使用[initial(replacement.name)]模拟，原型无法直接持用。"
		entry.item_path = replacement
		entry.intentsets = null
		entry.special_settings = null
		equipment[key] = "[replacement]"
	omissions |= "[slots[key]] · [entry.source_name]未穿戴。[problem]"
	using_copy -= key
	equipment -= key
	return null

/datum/z121_practice_config/combat_dummy/mirror/prepare(datum/z121_practice_round/duel)
	var/mob/living/carbon/human/body = duel.pawn
	// 不沿用新生角色随机的轻度饥渴，避免倒计时里先被扣去意志。
	body.set_nutrition(NUTRITION_LEVEL_WELL_FED)
	body.set_hydration((HYDRATION_LEVEL_SMALLTHIRST + HYDRATION_LEVEL_HYDRATED) / 2)
	apply_size(body)
	. = ..()
	if(.)
		return
	return finish_gear(duel)

// 只应用与战斗和装备相关的体型，不读取角色的脸部、器官外观或身份资料。
/datum/z121_practice_config/combat_dummy/mirror/proc/apply_size(mob/living/carbon/human/body, previous_size)
	// 只取常驻缩放。开战复核时不重复叠加大个子或娇小。
	if(previous_size && previous_size != size_trait && HAS_TRAIT_FROM(body, previous_size, "z121_practice"))
		REMOVE_TRAIT(body, previous_size, "z121_practice")
		if(previous_size == TRAIT_PETITE)
			if(!z121_small_size_exempt(body))
				z121_remove_small_size_scale(body)
		else
			body.transform = body.transform.Translate(0, -4)
			body.transform = body.transform.Scale(0.8, 0.8)
			body.update_transform()
	body.dna.features["body_size"] = body_scale
	body.dna.update_body_size()
	if(size_trait && !HAS_TRAIT(body, size_trait))
		ADD_TRAIT(body, size_trait, "z121_practice")
		if(size_trait == TRAIT_PETITE)
			z121_apply_small_size_scale(body)
		else
			body.transform = body.transform.Scale(1.25, 1.25)
			body.transform = body.transform.Translate(0, 4)
			body.update_transform()
	body.queue_icon_update(PENDING_UPDATE_BODY_REDRAW)

/datum/z121_practice_config/combat_dummy/mirror/proc/finish_gear(datum/z121_practice_round/duel, list/updated)
	var/mob/living/carbon/human/body = duel.pawn
	var/list/slots = z121_practice_slots()
	// 手动换上强制双手装备时，玩家取样时的活动手可能恰好是留空的那一侧。
	for(var/key in list("-1", "-2"))
		var/obj/item/held = duel.issued_slots[key]
		if(!held?.twohands_required)
			continue
		var/hand = -text2num(key)
		if(active_hand != hand)
			omissions |= "[slots[key]]需要双手持握，已切至该手。"
			active_hand = hand
		if(!held.wielded || body.get_item_for_held_index(3 - hand))
			return "[slots[key]]需要双手持握，当前握法已失效，请复核两手配置。"
	body.active_hand_index = active_hand
	try
		reconcile_blessing(body)
	catch(var/exception/blessing_error)
		read_failure("持械祝福", blessing_error)
	for(var/key in equipment)
		var/slot = text2num(key)
		var/obj/item/item = duel.issued_slots[key]
		var/obj/item/actual = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(QDELETED(item) || item != actual || item.loc != body || !(item in duel.issued) || "[item.type]" != equipment[key])
			return "镜像[slots[key]]的装备发生变化，请重新配置。"
		if(!(key in using_copy) || (updated && !(key in updated)))
			continue
		var/datum/z121_mirror_gear/entry = gear[key]
		try
			entry.after_equip(body, item)
			if(slot < 0)
				var/problem = entry.restore_grip(body, item)
				if(problem)
					omissions |= "[slots[key]]未能还原握法。[problem]"
			var/datum/component/z121_item_stat_bonuses/bonus = item.GetComponent(/datum/component/z121_item_stat_bonuses)
			bonus?.refresh()
		catch(var/exception/error)
			read_failure("[slots[key]]穿戴效果", error)
	body.stamina = 0
	body.updatehealth()
	body.update_energy()
	body.energy = body.max_energy
	body.update_stamina()
	body.update_move_intent_slowdown()
	body.update_a_intents()
	body.regenerate_icons()
	return null

// 复核时继续使用独立的本场配置，不能把再次采样的值写回玩家编辑稿。
/datum/z121_practice_round/combat_dummy/proc/sync_mirror_gear()
	if(settings.mirror_owner?.resolve() != target || !istype(settings.config, /datum/z121_practice_config/combat_dummy/mirror))
		return "无法确认原镜像角色。"
	var/datum/z121_practice_config/combat_dummy/mirror/fresh = new
	try
		. = fresh.for_round(round_mirror, target, pawn)
		if(!.)
			. = replace_mirror_slots(fresh)
	catch(var/exception/error)
		qdel(fresh)
		throw error
	if(.)
		qdel(fresh)
		return
	qdel(round_mirror)
	round_mirror = fresh

/datum/z121_practice_round/combat_dummy/proc/replace_mirror_slots(datum/z121_practice_config/combat_dummy/mirror/fresh)
	var/list/slots = z121_practice_slots()
	var/list/changed = list()
	synced_slots = list()
	var/refit_skills = !z121_dummy_config_matches(round_mirror.skills, fresh.skills) || length(round_mirror.traits ^ fresh.traits)
	for(var/key in (round_mirror.using_copy | fresh.using_copy))
		var/datum/z121_mirror_gear/before = (key in round_mirror.using_copy) ? round_mirror.gear[key] : null
		var/datum/z121_mirror_gear/after = (key in fresh.using_copy) ? fresh.gear[key] : null
		var/obj/item/worn = issued_slots[key]
		var/skill_item = refit_skills && worn && (before?.effects?["技能符文"] || worn.GetComponent(/datum/component/skill_blessed) || istype(worn, /obj/item/clothing/suit/roguetown/armor/plate/ancient/artificer))
		if(before && after && !skill_item)
			try
				if(before.matches(after, worn))
					continue
			catch(var/exception/problem)
				fresh.read_failure("[slots[key]]的装备比对", problem)
		changed += key
		synced_slots[slots[key]] = !before ? "新增" : (!after ? "清空" : "更新")
	pawn.active_hand_index = fresh.active_hand
	if(!("[SLOT_SHOES]" in changed) && !check_shoes())
		return "原鞋已失效。"
	var/list/refit = changed.Copy()
	// 原生卸腰带会把挂件丢在地上。先取下挂件，腰带换好后复用原实例。
	if("[SLOT_BELT]" in changed)
		refit |= list("[SLOT_BELT_L]", "[SLOT_BELT_R]")
	if("[SLOT_PANTS]" in changed)
		refit |= list("[SLOT_L_STORE]", "[SLOT_R_STORE]")
	if("[SLOT_ARMOR]" in changed)
		refit |= "[SLOT_S_STORE]"
	if("[SLOT_SHOES]" in changed)
		if(!QDELETED(training_shoes))
			UnregisterSignal(training_shoes, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_BROKEN, COMSIG_QDELETING))
		training_shoes = null
		shoe_type = fresh.equipment["[SLOT_SHOES]"]
	for(var/i = length(slots), i >= 1, i--)
		var/key = slots[i]
		if(!(key in refit) || !round_mirror.equipment[key])
			continue
		var/obj/item/item = issued_slots[key]
		if(QDELETED(item) || !(item in issued) || item.loc != pawn || !pawn.temporarilyRemoveItemFromInventory(item, TRUE, FALSE))
			return "无法安全卸下[slots[key]]的旧装备。"
		if(key in changed)
			issued_slots -= key
			if(!QDELETED(item))
				release_contents(item)
				qdel(item)
	// 仅应用裸身变化的差值，未卸下的装备加成仍由各自的组件管理。
	for(var/id in MOBSTATS)
		z121_stat_delta(pawn, id, fresh.base_value(id) - round_mirror.base_value(id))
	for(var/id in (round_mirror.traits - fresh.traits))
		REMOVE_TRAIT(pawn, id, "z121_practice")
	for(var/id in (fresh.traits - round_mirror.traits))
		ADD_TRAIT(pawn, id, "z121_practice")
	if(refit_skills)
		fresh.apply_skills(pawn, round_mirror.skills)
	fresh.apply_size(pawn, round_mirror.size_trait)
	if(!length(refit))
		return fresh.finish_gear(src, changed)
	var/list/previous = issued.Copy()
	. = fresh.equip_items(src, refit)
	if(.)
		return
	. = fresh.finish_gear(src, refit)
	if(.)
		return
	secure_training_items(issued - previous)
	if(("[SLOT_SHOES]" in changed) && training_shoes)
		RegisterSignal(training_shoes, list(COMSIG_ITEM_DROPPED, COMSIG_ITEM_BROKEN, COMSIG_QDELETING), PROC_REF(log_shoe_loss))

#include "dummy_mirror_buffs.dm"
