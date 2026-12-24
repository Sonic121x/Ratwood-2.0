/datum/advclass/manorguard/field_priest
	name = "随军司祭"
	tutorial = "行军时你背着药钵与绷带，交锋时你替伤兵祈祷。圣战士受过锁甲训练，持盾作战，通一阶神术。僧侣穿轻型板甲衣，精于医术、仪式与二阶神术。"
	category_tags = list(CTAG_MENATARMS)
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/manorguard/specialist/field_priest
	allowed_patrons = ALL_PATRONS
	subclass_stashed_items = list(
		"《十神箴行录》" = /obj/item/book/rogue/bibble,
		"《普赛顿圣典》" = /obj/item/book/rogue/bibble/psy,
	)
	traits_applied = list(TRAIT_ALCHEMY_EXPERT)
	subclass_stats = list(STATKEY_INT = 1, STATKEY_CON = 1, STATKEY_WIL = 2)
	subclass_skills = list(
		/datum/skill/magic/holy = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/staves = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/manorguard/specialist/field_priest/select_kit(mob/living/carbon/human/H)
	backpack_contents[/obj/item/natural/bundle/cloth/bandage/full] = 1
	backpack_contents[/obj/item/needle] = 1
	var/style = input(H, "你如何照料同袍？", "随军司祭") as anything in list("圣战士", "僧侣")
	var/datum/devotion/faith
	if(H.patron && H.mind)
		var/symbol = patron_symbol(H.patron)
		if(symbol)
			backpack_contents[symbol] = 1
		faith = new /datum/devotion(H, H.patron)
	if(style == "僧侣")
		forgo_mail(H)
		r_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/steel
		backpack_contents[/obj/item/ritechalk] = 1
		backpack_contents[/obj/item/reagent_containers/glass/mortar] = 1
		backpack_contents[/obj/item/pestle] = 1
		ADD_TRAIT(H, TRAIT_RITUALIST, ADVENTURER_TRAIT)
		H.change_stat(STATKEY_INT, 1)
		H.adjust_skillrank_up_to(/datum/skill/magic/holy, SKILL_LEVEL_JOURNEYMAN, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/misc/medicine, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/misc/reading, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/staves, SKILL_LEVEL_JOURNEYMAN, TRUE)
		faith?.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_MINOR, devotion_limit = CLERIC_REQ_2)
	else
		beltl = dagger_sheath
		var/sword_type = desert_uniform ? /obj/item/rogueweapon/sword/short/falchion : /obj/item/rogueweapon/sword
		var/list/weapons = list(
			(sword_type) = initial(shield_type.name),
			/obj/item/rogueweapon/mace/warhammer = initial(shield_type.name),
			/obj/item/rogueweapon/flail = initial(shield_type.name),
		)
		if(desert_uniform)
			weapons[/obj/item/rogueweapon/whip/urumi] = initial(shield_type.name)
		beltr = choose_arms(H, weapons, SKILL_LEVEL_EXPERT)
		backr = shield_type
		H.change_stat(STATKEY_STR, 1)
		H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_JOURNEYMAN, TRUE)
		faith?.grant_miracles(H, cleric_tier = CLERIC_T1, passive_gain = CLERIC_REGEN_WEAK, devotion_limit = CLERIC_REQ_1)

/datum/outfit/job/roguetown/manorguard/specialist/field_priest/proc/patron_symbol(datum/patron/patron)
	switch(patron.type)
		if(/datum/patron/old_god)
			return /obj/item/clothing/neck/roguetown/psicross
		if(/datum/patron/divine/astrata)
			return /obj/item/clothing/neck/roguetown/psicross/astrata
		if(/datum/patron/divine/noc)
			return /obj/item/clothing/neck/roguetown/psicross/noc
		if(/datum/patron/divine/abyssor)
			return /obj/item/clothing/neck/roguetown/psicross/abyssor
		if(/datum/patron/divine/dendor)
			return /obj/item/clothing/neck/roguetown/psicross/dendor
		if(/datum/patron/divine/necra)
			return /obj/item/clothing/neck/roguetown/psicross/necra
		if(/datum/patron/divine/malum)
			return /obj/item/clothing/neck/roguetown/psicross/malum
		if(/datum/patron/divine/eora)
			return /obj/item/clothing/neck/roguetown/psicross/eora
		if(/datum/patron/divine/xylix)
			return /obj/item/clothing/neck/roguetown/psicross/xylix
		if(/datum/patron/divine/pestra)
			return /obj/item/clothing/neck/roguetown/psicross/pestra
		if(/datum/patron/divine/ravox)
			return /obj/item/clothing/neck/roguetown/psicross/ravox
		if(/datum/patron/inhumen/zizo)
			return /obj/item/clothing/neck/roguetown/psicross/inhumen
		if(/datum/patron/inhumen/matthios)
			return /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios
		if(/datum/patron/inhumen/graggar)
			return /obj/item/clothing/neck/roguetown/psicross/inhumen/graggar
		if(/datum/patron/inhumen/baotha)
			return /obj/item/clothing/neck/roguetown/psicross/inhumen/baotha
