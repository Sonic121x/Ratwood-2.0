// 只取物品类型的默认名称及当前数值。刻字、命名、制作者、容器内容均不进入报告。
/proc/z121_dummy_record_item(obj/item/item, held)
	var/list/info = list("名称" = initial(item.name), "耐久" = item.obj_integrity, "最大耐久" = item.max_integrity)
	if(item.has_item_quality)
		info["品质等级"] = item.item_quality
	if(item.obj_broken)
		info["状态"] = "已损坏"
	if(held)
		var/datum/alt_grip/grip = item.current_alt_grip
		info["握持"] = item.wielded ? "双手" : "单手"
		if(grip)
			info["特殊握法"] = initial(grip.name)
		if(ispath(item.associated_skill, /datum/skill))
			var/datum/skill/skill = item.associated_skill
			info["关联技能"] = initial(skill.name)
		info["力度"] = item.force_dynamic
		info["防御"] = item.wdefense_dynamic
		info["可招架"] = item.can_parry ? "是" : "否"
		info["长度等级"] = item.wlength
		info["平衡"] = item.wbalance == WBALANCE_HEAVY ? "沉重" : (item.wbalance == WBALANCE_SWIFT ? "迅捷" : "普通")
		info["穿甲"] = item.armor_penetration
		info["破甲系数"] = item.intdamage_factor
		if(item.max_blade_int)
			info["锋利度"] = item.blade_int
			info["最大锋利度"] = item.max_blade_int
		if(istype(item, /obj/item/rogueweapon/shield))
			var/obj/item/rogueweapon/shield/shield = item
			info["盾牌覆盖率"] = shield.coverage
	else
		var/obj/item/clothing/worn = item
		info["护甲类别"] = worn.armor_class
		if(worn.body_parts_covered_dynamic)
			info["覆盖部位"] = jointext(body_parts_covered2organ_names(worn.body_parts_covered_dynamic, precise = TRUE), "、")
		if(worn.slowdown)
			info["减速"] = worn.slowdown
		var/datum/armor/ratings = worn.armor
		if(ratings)
			info["防护"] = list("钝击" = ratings.blunt, "劈砍" = ratings.slash, "刺击" = ratings.stab, "穿刺" = ratings.piercing,
				"火焰" = ratings.fire, "酸蚀" = ratings.acid, "魔法" = ratings.magic, "子弹" = ratings.bullet)
	return info

/proc/z121_dummy_record_config(mob/living/carbon/human/body, datum/z121_ai_fight/observer)
	// 对手可能遮面、骨化或变形。只记录开场已辨认的形态，不能用底层种族补全。
	var/species_name
	if(observer)
		species_name = observer.recognized_species_name
	else
		var/datum/species/race = body.dna?.species
		if(race)
			species_name = initial(race.name)
	var/list/stats = list()
	for(var/id in MOBSTATS)
		stats[get_stat_display_name(id)] = body.get_stat(id)
	// 直接读取已有技能容器，保留临时战斗修正，不因记录生成新容器。
	var/list/skills = list()
	for(var/datum/skill/path as anything in SSskills.all_skills)
		if(ispath(path, /datum/skill/combat) || path == /datum/skill/misc/athletics)
			skills[initial(path.name)] = body.skills?.get_skill_level(path) || SKILL_LEVEL_NONE
	var/static/list/combat_traits = list(
		TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_DODGEEXPERT, TRAIT_DUALWIELDER, TRAIT_NOPAINSTUN, TRAIT_CRITICAL_RESISTANCE,
		TRAIT_FENCERDEXTERITY, TRAIT_STRONGBITE, TRAIT_LONGSWORDSMAN, TRAIT_SABRIST, TRAIT_BARBARICFIGHTER, TRAIT_TAVERN_FIGHTER,
		TRAIT_STRONGKICK, TRAIT_CIVILIZEDBARBARIAN, TRAIT_BLOOD_RESISTANCE, TRAIT_CRITICAL_WEAKNESS, TRAIT_STEELHEARTED,
		TRAIT_LIGHT_STEP, TRAIT_BREADY, TRAIT_SHARPER_BLADES, TRAIT_BIGGUY, TRAIT_PETITE, TRAIT_INFINITE_STAMINA,
		TRAIT_INFINITE_ENERGY, TRAIT_FROZEN_STAMINA, TRAIT_FORTITUDE, TRAIT_NOPAIN, TRAIT_NODEF, TRAIT_MAGEARMOR, TRAIT_SCALEARMOR, TRAIT_NATURALARMOR,
		TRAIT_ARMOUR_LIKED, TRAIT_HARDSHELL, TRAIT_STRENGTH_UNCAPPED, TRAIT_BLOODLOSS_IMMUNE, TRAIT_NO_BLOODLOSS_EFFECTS,
		TRAIT_DECEIVING_MEEKNESS, TRAIT_SENTINELOFWITS, TRAIT_WEAPONLESS, TRAIT_NORUN)
	var/list/traits = list()
	for(var/id in combat_traits)
		if(HAS_TRAIT(body, id))
			traits += get_rogue_trait_display(id)
	var/list/equipment = list()
	var/list/slots = z121_practice_slots()
	slots = slots.Copy()
	slots["[SLOT_GLASSES]"] = "眼部"
	for(var/key in slots)
		var/slot = text2num(key)
		if(slot == SLOT_L_STORE || slot == SLOT_R_STORE || slot == SLOT_MOUTH)
			continue
		var/obj/item/item = slot < 0 ? body.get_item_for_held_index(-slot) : body.get_item_by_slot(slot)
		if(!item && (slot < 0 || slot == SLOT_SHOES))
			equipment[slots[key]] = slot < 0 ? "无独立持物" : "未穿戴"
			continue
		if(QDELETED(item) || item.loc != body || (item.item_flags & ABSTRACT))
			continue
		if(slot < 0)
			if(istype(item, /obj/item/grabbing) || istype(item, /obj/item/rogueweapon/scabbard) || (!istype(item, /obj/item/rogueweapon) && !ispath(item.associated_skill, /datum/skill/combat)))
				continue
		else if(!istype(item, /obj/item/clothing))
			continue
		equipment[slots[key]] = z121_dummy_record_item(item, slot < 0)
	return list("种族" = species_name ? get_species_display_name(species_name) : "未知", "体型倍率" = body.dna?.current_body_size,
		"属性" = stats, "战斗技能" = skills, "战斗特性" = traits, "主手" = body.active_hand_index == 1 ? "左手" : "右手", "装备" = equipment)
