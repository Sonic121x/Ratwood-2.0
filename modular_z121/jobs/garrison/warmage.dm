/datum/class_age_mod/garrison_warmage
	target_age = AGE_OLD
	minor_mod = 1
	utility_mod = 3

/datum/advclass/manorguard/warmage
	name = "军阵术士"
	tutorial = "破门槌撞上城门时，守军便要仰仗你的法术。战地法师受过锁甲训练，主修战阵防护术。魔导师穿轻装，拥有法师敏捷，可自选主法相。"
	category_tags = list(CTAG_MENATARMS)
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/manorguard/specialist/warmage
	age_mod = /datum/class_age_mod/garrison_warmage
	traits_applied = list(TRAIT_ARCYNE)
	subclass_stats = list(STATKEY_INT = 2, STATKEY_PER = 1, STATKEY_WIL = 1)
	subclass_skills = list(
		/datum/skill/magic/arcane = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/arcyne = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/staves = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/maces = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_NOVICE,
	)

/datum/outfit/job/roguetown/manorguard/specialist/warmage/select_kit(mob/living/carbon/human/H)
	beltr = /obj/item/storage/magebag
	backpack_contents[/obj/item/rogueweapon/spellbook/greater] = 1
	backpack_contents[/obj/item/chalk] = 1
	backpack_contents[/obj/item/reagent_containers/glass/bottle/rogue/manapot] = 1
	var/style = input(H, "选择你的施法传统。", "军阵术士") as anything in list("战地法师", "魔导师")
	backr = choose_implement(H, "greater")
	// setup_mage_aspects checks this before equipme applies subclass traits.
	if(!(TRAIT_ARCYNE in H.dna.species.banned_traits))
		ADD_TRAIT(H, TRAIT_ARCYNE, ADVENTURER_TRAIT)
	if(style == "魔导师")
		forgo_mail(H)
		armor = null
		head = /obj/item/clothing/head/roguetown/helmet/sallet
		neck = /obj/item/clothing/neck/roguetown/coif/heavypadding
		shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
		wrists = desert_uniform ? /obj/item/clothing/wrists/roguetown/bracers/leather : /obj/item/clothing/wrists/roguetown/bracers/jackchain
		gloves = /obj/item/clothing/gloves/roguetown/leather
		ADD_TRAIT(H, TRAIT_MAGEDEXTERITY, ADVENTURER_TRAIT)
		H.change_stat(STATKEY_INT, 1)
		H.adjust_skillrank_up_to(/datum/skill/magic/arcane, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/arcyne, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/misc/reading, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/craft/alchemy, SKILL_LEVEL_APPRENTICE, TRUE)
		H.mind?.setup_mage_aspects(list("mastery" = FALSE, "major" = 1, "minor" = 2, "utilities" = 6, "ward" = TRUE))
	else
		H.change_stat(STATKEY_CON, 1)
		H.adjust_skillrank_up_to(/datum/skill/combat/staves, SKILL_LEVEL_EXPERT, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_APPRENTICE, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_APPRENTICE, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_APPRENTICE, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_APPRENTICE, TRUE)
		H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_JOURNEYMAN, TRUE)
		H.mind?.setup_mage_aspects(list("mastery" = FALSE, "major" = 1, "minor" = 1, "utilities" = 4, "ward" = TRUE, "locked_aspects" = list(/datum/magic_aspect/battlewardry)))
