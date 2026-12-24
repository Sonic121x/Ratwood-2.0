/datum/advclass/manorguard/vanguard_elite
	name = "破阵卫"
	tutorial = "军旗向前，你便得第一个踏进缺口。你武艺精湛，却是个拙师。从双手剑、长柄斧、戟斧和巨型钉头锤中选一门练至大师，或立下戒武誓约，以大师级摔跤和徒手应敌。"
	category_tags = list(CTAG_MENATARMS)
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/manorguard/specialist/vanguard_elite
	traits_applied = list(TRAIT_MEDIUMARMOR, TRAIT_BADTRAINER)
	subclass_stats = list(STATKEY_STR = 2, STATKEY_CON = 1, STATKEY_WIL = 1, STATKEY_SPD = 1)
	subclass_skills = list(
		/datum/skill/combat/swords = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/axes = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/polearms = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/maces = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/manorguard/specialist/vanguard_elite/select_kit(mob/living/carbon/human/H)
	backpack_contents[/obj/item/rope/chain] = 1
	var/polearm_type = desert_uniform ? /obj/item/rogueweapon/halberd/bardiche : /obj/item/rogueweapon/halberd
	r_hand = choose_arms(H, list(
		/obj/item/rogueweapon/greatsword/grenz = "巨型武器背带",
		/obj/item/rogueweapon/greataxe/poleaxe = "巨型武器背带",
		(polearm_type) = "巨型武器背带",
		/obj/item/rogueweapon/mace/goden/steel = "巨型武器背带",
	), SKILL_LEVEL_MASTER, TRUE)
	if(r_hand)
		beltl = dagger_sheath
		backr = /obj/item/rogueweapon/scabbard/gwstrap
		return

	var/handwear = input(H, "选择你的拳具。", "戒武誓约") as anything in list("钢制指虎", "搏击缠手")
	gloves = handwear == "搏击缠手" ? /obj/item/clothing/gloves/roguetown/bandages/pugilist : /obj/item/clothing/gloves/roguetown/knuckles
	H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_MASTER, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_MASTER, TRUE)
	ADD_TRAIT(H, TRAIT_WEAPONLESS, ADVENTURER_TRAIT)
	ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, ADVENTURER_TRAIT)
	ADD_TRAIT(H, TRAIT_BLOOD_RESISTANCE, ADVENTURER_TRAIT)
	ADD_TRAIT(H, TRAIT_NOPAINSTUN, ADVENTURER_TRAIT)
	H.change_stat(STATKEY_STR, 1)
	H.change_stat(STATKEY_CON, 1)
	H.change_stat(STATKEY_SPD, -1)
