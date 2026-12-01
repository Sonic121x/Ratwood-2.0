/datum/advclass/mercenary/grenzelhoft/z121_arcane_gunner
	name = "奥术枪械师"
	tutorial = "你是格伦泽尔霍夫特帝国最伟大的魔法革新，也是天穹魔法学院最昂贵的一次错误。手持精心雕琢的奥术魔导枪，腰间挂着价值不菲的魔法宝石，却只能发射出连见习法师都嫌弃的奥术射线。你不需要吟唱，也不需要汇聚魔力，只需要花上数年学习如何正确使用这根烧火棍。当然，真正的法师只需要念几句咒语就能做到你半天才能完成的事情。不过没关系，至少你不必担心施法时咬到自己的舌头。"
	outfit = /datum/outfit/job/roguetown/mercenary/z121_arcane_gunner
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_Z121_ARCANE_GUN_EXPERT)
	subclass_mage_aspects = list("mastery" = FALSE, "major" = 0, "minor" = 0, "utilities" = 4)
	subclass_stats = list(
		STATKEY_PER = 3,
		STATKEY_INT = 2,
		STATKEY_SPD = 2,
	)
	subclass_skills = list(
		/datum/skill/combat/arcyne = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_JOURNEYMAN,
	)

/datum/job/roguetown/mercenary/New()
	. = ..()
	job_subclasses = job_subclasses.Copy()
	job_subclasses |= /datum/advclass/mercenary/grenzelhoft/z121_arcane_gunner
	job_subclasses |= /datum/advclass/z121_arcane_archer

/datum/outfit/job/roguetown/mercenary/z121_arcane_gunner
	head = /obj/item/clothing/head/roguetown/grenzelhofthat
	neck = /obj/item/clothing/neck/roguetown/gorget
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/grenzelhoft
	armor = /obj/item/clothing/suit/roguetown/armor/plate/half/fencer
	gloves = /obj/item/clothing/gloves/roguetown/angle/grenzelgloves
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/grenzelpants
	shoes = /obj/item/clothing/shoes/roguetown/boots/grenzelhoft
	belt = /obj/item/storage/belt/rogue/leather
	backl = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/roguegem/amethyst = 1,
	)

/datum/outfit/job/roguetown/mercenary/z121_arcane_gunner/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(visualsOnly)
		return
	H.merctype = 7
	// 通用装备流程会把 r_hand 配发到当前活动手。此处优先放入右手。
	var/obj/item/gun/z121_alpha/rifle = new(get_turf(H))
	if(!H.put_in_r_hand(rifle))
		H.put_in_hands(rifle)
