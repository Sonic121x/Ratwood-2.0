// 槽号转成文本传给面板，负号表示精确的持物手。穿戴顺序保证腰带和裤子先于挂点。
/proc/z121_practice_slots()
	var/static/list/slots = list(
		"[SLOT_SHIRT]" = "上衣", "[SLOT_PANTS]" = "裤子", "[SLOT_ARMOR]" = "护甲",
		"[SLOT_CLOAK]" = "披风", "[SLOT_HEAD]" = "头部", "[SLOT_WEAR_MASK]" = "面部",
		"[SLOT_NECK]" = "颈部", "[SLOT_MOUTH]" = "口部", "[SLOT_GLOVES]" = "手套",
		"[SLOT_WRISTS]" = "手腕", "[SLOT_RING]" = "戒指", "[SLOT_SHOES]" = "鞋子",
		"[SLOT_BELT]" = "腰带", "[SLOT_BELT_L]" = "左腰", "[SLOT_BELT_R]" = "右腰",
		"[SLOT_BACK_L]" = "左背", "[SLOT_BACK_R]" = "右背",
		"[SLOT_L_STORE]" = "左口袋", "[SLOT_R_STORE]" = "右口袋",
		"-1" = "左手", "-2" = "右手")
	return slots

/proc/z121_practice_species()
	var/static/list/catalog
	if(!catalog)
		catalog = list()
		for(var/species_name in GLOB.species_list)
			var/path = GLOB.species_list[species_name]
			catalog["[path]"] = get_species_display_name(species_name)
		// 同名变体在原生名称索引里只保留一个，镜像需要保留实际类型。
		for(var/datum/species/path as anything in subtypesof(/datum/species))
			if(!catalog["[path]"] && initial(path.name))
				catalog["[path]"] = get_species_display_name(initial(path.name))
	return catalog

/proc/z121_practice_traits()
	var/static/list/catalog
	if(!catalog)
		catalog = list()
		for(var/symbol in GLOB.all_traits)
			var/id = GLOB.all_traits[symbol]
			catalog[id] = symbol
		for(var/id in GLOB.roguetraits)
			if(!(id in catalog))
				catalog[id] = id
	return catalog

/proc/z121_practice_permanent(list/sources)
	var/static/list/permanent = list(JOB_TRAIT, ORIGIN_TRAIT, ROUNDSTART_TRAIT, INNATE_TRAIT, TRAIT_VIRTUE, ADVENTURER_TRAIT, TRAIT_GENERIC, ADMIN_TRAIT, "adminbus", "z121_golden_finger", "z121_antagonist_grant", "z121_sacrifice_reward")
	for(var/source in sources)
		if(source in permanent)
			return TRUE
	return FALSE

/datum/z121_practice_config
	var/species_id = "/datum/species/human/northern"
	var/list/stats = list()
	var/list/skills = list()
	var/list/traits = list()
	var/list/equipment = list()
	var/active_hand = 1
	var/copied_from

/datum/z121_practice_config/New()
	..()
	for(var/id in MOBSTATS)
		stats[id] = 10

// 只读快照，不在来源角色上初始化技能容器、换手或卸装。
/datum/z121_practice_config/proc/copy_from(mob/living/carbon/human/body)
	var/datum/species/race = body.dna?.species
	if(!race || !("[race.type]" in z121_practice_species()))
		return "该角色的种族不可用。"
	species_id = "[race.type]"
	copied_from = body.real_name
	active_hand = body.active_hand_index
	for(var/id in MOBSTATS)
		stats[id] = clamp(round(body.get_stat(id)), 1, 20)
	for(var/path in SSskills.all_skills)
		var/level = z121_role_skill_base(body, path)
		if(level)
			skills["[path]"] = level
	var/list/catalog = z121_practice_traits()
	for(var/id in body.status_traits)
		if((id in catalog) && z121_practice_permanent(body.status_traits[id]))
			traits += id
	for(var/key in z121_practice_slots())
		var/slot = text2num(key)
		var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(!item || (item.item_flags & ABSTRACT) || istype(item, /obj/item/grabbing) || (race.mutanthands && istype(item, race.mutanthands)))
			continue
		if(!("[item.type]" in z121_admin_item_catalog()))
			return "[z121_practice_slots()[key]]的[item.name]不在可生成目录中。"
		equipment[key] = "[item.type]"
	return null

/datum/z121_practice_config/proc/item_labels()
	var/list/names = list()
	var/list/catalog = z121_admin_item_catalog()
	for(var/key in equipment)
		names[key] = catalog[equipment[key]]
	return names

/datum/z121_practice_config/proc/apply_stats(mob/living/carbon/human/body)
	for(var/id in stats)
		z121_stat_delta(body, id, stats[id] - z121_stat_total(body, id))

// 原生装备流程负责判定。仅在失败时为面板解释常见冲突。
/datum/z121_practice_config/proc/equip_error(mob/living/carbon/human/body, obj/item/item, slot)
	if(QDELETED(item))
		return "物品在装备时失效。"
	if(item.twohands_required)
		return "需要双手持用，请选择一只手并留空另一只手。"
	if((item.is_silver || item.smeltresult == /obj/item/ingot/silver) && HAS_TRAIT(body, TRAIT_SILVER_WEAK))
		return "副本无法接触白银。"
	if(slot < 0)
		return body.get_item_for_held_index(-slot) ? "这只手已被占用。" : "副本无法用这只手持握该物品。"
	if(body.get_item_by_slot(slot))
		return "该槽位已被占用。"
	if(slot == SLOT_L_STORE || slot == SLOT_R_STORE)
		if(!body.wear_pants)
			return "口袋需要先穿上裤子。"
		return "物品过大或不允许放入口袋。"
	if(!(item.slot_flags & slotdefine2slotbit(slot)))
		return "该物品不支持此槽位。"
	if((slot in body.dna.species.no_equip) || (slot == SLOT_SHOES && (DIGITIGRADE in body.dna.species.species_traits)))
		return "该种族无法在此槽位穿戴这件装备。"
	if(slot == SLOT_ARMOR && body.wear_shirt)
		return "请检查与上衣[body.wear_shirt.name]的叠穿限制。"
	if(slot == SLOT_CLOAK && (body.wear_armor || body.wear_shirt))
		return "请检查披风与已有上衣、护甲的叠穿限制。"
	return "副本的体型、特性或已有穿戴不符合该物品的装备条件。"

/datum/z121_practice_config/proc/prepare_item(obj/item/item, key, datum/z121_practice_round/duel)
	return null

/datum/z121_practice_config/proc/prepare(datum/z121_practice_round/duel)
	var/mob/living/carbon/human/body = duel.pawn
	apply_stats(body)
	for(var/id in traits)
		if(!HAS_TRAIT(body, id))
			ADD_TRAIT(body, id, "z121_practice")
	var/datum/skill_holder/holder = body.ensure_skills()
	for(var/path in SSskills.all_skills)
		var/level = skills["[path]"] || SKILL_LEVEL_NONE
		if(level != z121_role_skill_base(body, path))
			var/datum/skill/skill = GetSkillRef(path)
			var/list/brackets = holder.get_xp_brackets(level)
			holder.adjust_experience(path, brackets[1] - (holder.skill_experience[skill] || 0), TRUE)
	body.active_hand_index = active_hand
	var/list/slots = z121_practice_slots()
	var/list/catalog = z121_admin_item_catalog()
	for(var/key in slots)
		var/id = equipment[key]
		if(!id)
			continue
		if(!(id in catalog))
			return "[slots[key]]的物品已不在目录中。"
		var/obj/item/path = text2path(id)
		var/slot = text2num(key)
		if(!ispath(path, /obj/item) || (initial(path.item_flags) & ABSTRACT) || ispath(path, /obj/item/grabbing))
			return "[slots[key]]不能生成该物品。"
		if((slot == SLOT_BELT_L || slot == SLOT_BELT_R) && !body.belt)
			return "[slots[key]]需要先装备腰带。"
		if(slot < 0 && initial(path.twohands_required))
			var/other_hand = slot == -1 ? "-2" : "-1"
			if(equipment[other_hand])
				return "[slots[key]]的[catalog[id]]需要双手，另一只手必须留空。"
			body.active_hand_index = -slot
		var/obj/item/item = new path()
		if(QDELETED(item))
			return "[slots[key]]的[catalog[id]]生成失败。"
		duel.issued |= item.GetAllContents(/obj/item)
		var/problem = prepare_item(item, key, duel)
		if(problem)
			return "[slots[key]]：[problem]"
		if(slot < 0)
			if(!body.put_in_hand(item, -slot) || body.get_item_for_held_index(-slot) != item || (item.twohands_required && !item.wielded))
				return "[slots[key]]无法持用[catalog[id]]。[equip_error(body, item, slot)]"
		else if(!body.equip_to_slot_if_possible(item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE) || body.get_item_by_slot(slot) != item)
			return "[slots[key]]无法穿戴[catalog[id]]。[equip_error(body, item, slot)]"
	// 保留左右手的配置，优先以武器为主手，让盾牌走副手防护决策。
	var/obj/item/offhand = body.get_inactive_held_item()
	if(istype(offhand, /obj/item/rogueweapon) && !istype(offhand, /obj/item/rogueweapon/shield) && (!body.get_active_held_item() || istype(body.get_active_held_item(), /obj/item/rogueweapon/shield)))
		body.active_hand_index = body.get_inactive_hand_index()
	// 配置代表开场实际数值。装备正常登记增减来源，穿戴完成再结算一次差额。
	apply_stats(body)
	body.updatehealth()
	body.update_stamina()
	body.update_move_intent_slowdown()
	body.update_a_intents()
	body.regenerate_icons()
	return null
