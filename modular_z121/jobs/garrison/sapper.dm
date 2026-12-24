/datum/advclass/manorguard/sapper
	name = "营造兵"
	tutorial = "出城时你用斧锤开路，退守时你砌石补墙。备好铁锤、手锯和捕兽夹，趁敌人折返前修好同袍的甲胄。"
	category_tags = list(CTAG_MENATARMS)
	maximum_possible_slots = 1
	outfit = /datum/outfit/job/roguetown/manorguard/specialist/sapper
	traits_applied = list(TRAIT_MEDIUMARMOR, TRAIT_SQUIRE_REPAIR, TRAIT_MASTER_CARPENTER, TRAIT_MASTER_MASON, TRAIT_HOMESTEAD_EXPERT)
	subclass_stats = list(STATKEY_STR = 2, STATKEY_INT = 2, STATKEY_CON = 1)
	subclass_skills = list(
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/masonry = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/carpentry = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/crafting = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/engineering = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/maces = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/axes = SKILL_LEVEL_EXPERT,
		/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/labor/lumberjacking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/blacksmithing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/weaponsmithing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/armorsmithing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/manorguard/specialist/sapper
	backl = /obj/item/storage/backpack/rogue/backpack
	backr = /obj/item/rogueweapon/shovel/saperka
	beltl = /obj/item/rogueweapon/hammer/iron

/datum/outfit/job/roguetown/manorguard/specialist/sapper/select_kit(mob/living/carbon/human/H)
	if(H.mind)
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/architect_plan)
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/targeted/architect_conjure)
	backpack_contents[dagger_sheath] = 1
	backpack_contents[/obj/item/rogueweapon/handsaw] = 1
	backpack_contents[/obj/item/needle] = 1
	backpack_contents[/obj/item/restraints/legcuffs/beartrap] = 2
	backpack_contents[/obj/item/flashlight/flare/torch] = 1
	beltr = choose_arms(H, list(
		/obj/item/rogueweapon/mace/warhammer,
		/obj/item/rogueweapon/stoneaxe/woodcut/steel,
	), SKILL_LEVEL_EXPERT)
