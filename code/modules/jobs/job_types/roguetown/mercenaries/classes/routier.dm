/datum/advclass/mercenary/routier
	name = "奥塔瓦 巡战骑士"
	tutorial = "巡战骑士 是一支令人生畏的 奥塔瓦 佣兵团，由出身贵族家门的骑士兄弟组成，为那些想在太平年月里也谋取利益的领主效命。整个 奥塔瓦 贵族阶层，乃至部分神职者，都热切盼着听闻你的功绩；他们期待你坚忍不屈，成为其信仰的斗士，彰显贵族真正的价值。你做得到吗？"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = NON_DWARVEN_RACE_TYPES
	outfit = /datum/outfit/job/roguetown/mercenary/routier
	subclass_languages = list(/datum/language/otavan)
	class_select_category = CLASS_CAT_OTAVA
	category_tags = list(CTAG_MERCENARY)
	traits_applied = list(TRAIT_NOBLE, TRAIT_EQUESTRIAN)
	cmode_music = 'sound/music/combat_routier.ogg'
	subclass_stats = list(
		STATKEY_CON = 4,
		STATKEY_WIL = 2,
		STATKEY_STR = 2,
		STATKEY_PER = 1,
		STATKEY_SPD = -1
	)
	subclass_skills = list(
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/crossbows = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/polearms = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/riding = SKILL_LEVEL_JOURNEYMAN,
	)
	subclass_stashed_items = list("Caparison (Saiga)" = /obj/item/caparison, "Caparison (Fogbeast)" = /obj/item/caparison/fogbeast)
	extra_context = "除重弩手外，各流派均受过板甲训练。储藏处备有鞍饰毯，请按坐骑选取赛加款或雾兽款。"

/datum/outfit/job/roguetown/mercenary/routier/pre_equip(mob/living/carbon/human/H)
	..()

	// CLASS ARCHETYPES
	H.adjust_blindness(-3)
	backl = /obj/item/rogueweapon/shield/tower/metal
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	belt = /obj/item/storage/belt/rogue/leather
	neck = /obj/item/clothing/neck/roguetown/fencerguard
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/otavan
	head = /obj/item/clothing/head/roguetown/helmet/otavan
	armor = /obj/item/clothing/suit/roguetown/armor/plate/otavan
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan
	shoes = /obj/item/clothing/shoes/roguetown/boots/otavan
	gloves = /obj/item/clothing/gloves/roguetown/otavan
	backr = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath/noble = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1
	)
	var/classes = list("Swordsman","Macebearer","Flailman", "Lancer", "Arbalester", "Fencer")
	if(H.mind)
		var/classchoice = input_translation_choice(H, "选择你的战斗流派。", "可选流派", classes, list("Swordsman" = "剑士", "Macebearer" = "持钉锤者", "Flailman" = "链枷手", "Lancer" = "徒步枪骑兵", "Arbalester" = "重弩手", "Fencer" = "击剑士"), TRUE)
		H.set_blindness(0)
		to_chat(H, span_warning("你是一名 奥塔瓦 骑士，对自己选定的兵器早已驾轻就熟。"))
		switch(classchoice)
			if("Fencer")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, 4, TRUE)
				backl = /obj/item/rogueweapon/scabbard/gwstrap
				l_hand = /obj/item/rogueweapon/estoc
			if("Swordsman")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, 4, TRUE)
				beltl = /obj/item/rogueweapon/scabbard/sword/noble
				l_hand = /obj/item/rogueweapon/sword/short/falchion
			if("Macebearer")
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, 4, TRUE)
				beltl = /obj/item/rogueweapon/mace/steel/morningstar
			if("Flailman")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, 4, TRUE)
				beltl = /obj/item/rogueweapon/flail/sflail
			if("Lancer")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, 4, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, 3, TRUE)
				l_hand = /obj/item/rogueweapon/sword/short
				beltl = /obj/item/rogueweapon/scabbard/sword/noble
				r_hand = /obj/item/rogueweapon/spear/lance
			if("Arbalester")
				H.adjust_skillrank_up_to(/datum/skill/combat/crossbows, 4, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, 4, TRUE)
				H.change_stat(STATKEY_STR, -1)
				H.change_stat(STATKEY_PER, 2)
				backl = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow
				beltr = /obj/item/quiver/bolts
				beltl = /obj/item/rogueweapon/scabbard/sword/noble
				l_hand = /obj/item/rogueweapon/sword/short/falchion
				var/armor_options = list("Light Brigandine", "Studded Leather Vest")
				var/armor_choice = input_translation_choice(H, "选择你的护甲。", "整装备战", armor_options, list("Light Brigandine" = "轻型布面甲", "Studded Leather Vest" = "铆钉皮背心"), TRUE)
				switch(armor_choice)
					if("Light Brigandine")
						armor = /obj/item/clothing/suit/roguetown/armor/brigandine/light
					if("Studded Leather Vest")
						armor = /obj/item/clothing/suit/roguetown/armor/leather/studded
		if(classchoice != "Arbalester" && !(TRAIT_HEAVYARMOR in H.dna.species.banned_traits))
			ADD_TRAIT(H, TRAIT_HEAVYARMOR, ADVENTURER_TRAIT)
		H.AddSpell(new /obj/effect/proc_holder/spell/self/choose_riding_virtue_mount)
	H.merctype = 10
