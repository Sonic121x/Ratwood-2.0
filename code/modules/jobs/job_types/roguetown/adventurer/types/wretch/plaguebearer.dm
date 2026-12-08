/datum/advclass/wretch/plaguebearer
	name = "黑医"
	tutorial = "你曾是声名扫地的医师，被迫流亡并历经多年困苦，如今转而经营起地下私医。你游走于法外，为叛徒、异端与寻常罪犯行医，就像你的同行会为农夫或工匠诊治那样自然。"
	allowed_races = RACES_ALL_KINDS
	outfit = /datum/outfit/job/roguetown/wretch/plaguebearer
	cmode_music = 'sound/music/combat_physician.ogg'
	class_select_category = CLASS_CAT_TRADER
	category_tags = list(CTAG_WRETCH)
	traits_applied = list(TRAIT_CICERONE, TRAIT_NOSTINK, TRAIT_MEDICINE_EXPERT, TRAIT_ALCHEMY_EXPERT)
	maximum_possible_slots = 1 //They spawn with killer's ice lol I'm limiting this shit 
	extra_context = "该子职业开局可在以下路线中选择：腐蚀匕首加反曲弓与毒箭、腐蚀匕首加魔法，或刺剑加高超闪避能力。"
	subclass_stats = list(
		STATKEY_INT = 2,
		STATKEY_PER = 3,
		STATKEY_CON = 2,
		STATKEY_WIL = 2
	)
	subclass_skills = list(
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT, // To escape grapplers, fuck you
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/carpentry = SKILL_LEVEL_JOURNEYMAN, //Build your gooncave
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_LEGENDARY, //Disgraced medicine man.
		/datum/skill/craft/sewing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_LEGENDARY, // This is literally their whole thing
		/datum/skill/labor/farming = SKILL_LEVEL_JOURNEYMAN, // Farm ingredients so you have something to do that isn't grinding skills
	)
	subclass_stashed_items = list(
		"缝纫工具包" =	/obj/item/repair_kit,
	)
/datum/outfit/job/roguetown/wretch/plaguebearer/pre_equip(mob/living/carbon/human/H)
	head = /obj/item/clothing/head/roguetown/physician/plaguebearer
	mask = /obj/item/clothing/mask/rogue/physician/plaguebearer
	neck = /obj/item/clothing/neck/roguetown/chaincoif
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
	armor = /obj/item/clothing/suit/roguetown/shirt/robe/physician/plaguebearer
	backl = /obj/item/storage/backpack/rogue/satchel
	l_hand = /obj/item/storage/belt/rogue/surgery_bag/full/physician
	belt = /obj/item/storage/belt/rogue/leather/black
	gloves = /obj/item/clothing/gloves/roguetown/angle
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	backpack_contents = list(
		/obj/item/reagent_containers/glass/bottle/rogue/poison = 1, // You get one epic poison. As a treat because you're valid. Don't waste it. 
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/reagent_containers/glass/bottle/rogue/stampoison = 1,
		/obj/item/recipe_book/alchemy = 1,
		/obj/item/flashlight/flare/torch/lantern/prelit = 1,
		/obj/item/reagent_containers/glass/bottle/rogue/strongpoison = 1,
		/obj/item/reagent_containers/glass/bottle/alchemical/healthpot = 1,
		/obj/item/natural/worms/leech/cheele = 1,
		)
	H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/diagnose/secular)
	H.dna.species.soundpack_m = new /datum/voicepack/male/wizard()
	if(H.mind)
		var/primary_weapons = list("腐蚀匕首", "刺剑与敏捷")
		var/primary_weapon_choice = input(H, "选择你的招牌武器。", "你的行当工具") as anything in primary_weapons
		H.set_blindness(0)
		switch(primary_weapon_choice)
			if("腐蚀匕首")
				backpack_contents += /obj/item/rogueweapon/huntingknife/idagger/steel/corroded
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				var/additional_weapons = list("弓术", "魔法")
				var/additional_weapon_choice = input(H, "够致命，但也冒险。你用什么来拉开距离？", "你的行当工具") as anything in additional_weapons
				switch(additional_weapon_choice)
					if("弓术")
						H.adjust_skillrank_up_to(/datum/skill/combat/bows, SKILL_LEVEL_EXPERT, TRUE)
						backr = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve
						beltl = /obj/item/quiver/poisonarrows
					if("魔法")
						H.adjust_skillrank_up_to(/datum/skill/magic/arcane, SKILL_LEVEL_EXPERT, TRUE)
						ADD_TRAIT(H, TRAIT_ARCYNE, TRAIT_GENERIC)
						H.mind.setup_mage_aspects(list("mastery" = FALSE, "major" = 0, "minor" = 1, "utilities" = 2))
						backr = /obj/item/rogueweapon/woodstaff/implement
			if("刺剑与敏捷")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC)
				beltl = /obj/item/rogueweapon/scabbard/sword/royal/courtphysician
				l_hand = /obj/item/rogueweapon/sword/rapier/courtphysician
		wretch_select_bounty(H)

/obj/item/clothing/mask/rogue/physician/plaguebearer
	desc = "还有什么实验室比浸透鲜血的战场更好？"
	armor = ARMOR_PLATE
	// Less than an actual steel mask.
	max_integrity = ARMOR_INT_MASK_STEEL
	resistance_flags = FIRE_PROOF
	// Consistency with other masks.
	body_parts_covered = FACE
	blocksound = PLATEHIT
