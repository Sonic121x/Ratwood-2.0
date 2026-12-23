// Councillor offices. Each one is a narrow court post that no other job already fills.
// Every office can still petition a ministry, like the base Councillor. I am not sure why huntmaster was excluded?

/// Keeper of the Duke's private chambers(in flavor) and audiences. The Seneschal runs the servants; the Chamberlain decides who gets through the door.
/datum/advclass/councillor/chamberlain
	name = "宫务官"
	tutorial = "你掌管大公的寝宫、衣装和日程。请愿者、使节乃至刺客，想接近你的主君都得先过你这关，每张来过的脸你都记得。百姓得设法打动你，毕竟谁值得主君拨冗接见，全凭你定夺。"
	outfit = /datum/outfit/job/roguetown/councillor/office/chamberlain
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list(TRAIT_KEENEARS, TRAIT_EMPATH, TRAIT_ROYALSERVANT)
	subclass_stats = list(
		STATKEY_PER = 2,
		STATKEY_INT = 1,
		STATKEY_WIL = 1,
		STATKEY_SPD = 1,
		STATKEY_STR = -1,
	)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/sewing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// The court's judge. The Marshal enforces the law; the Magistrate rules on it.
/datum/advclass/councillor/magistrate
	name = "裁判官"
	tutorial = "你代王室审案。元帅可以把被告拖到你面前，至于该上绞架、缴纳罚金，还是当庭释放，得由你依《正义法典》裁定。费伦提亚的法律冗长乏味，漏洞百出，而你对每一处漏洞都了如指掌。"
	outfit = /datum/outfit/job/roguetown/councillor/office/magistrate
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list(TRAIT_INTELLECTUAL, TRAIT_GOODWRITER, TRAIT_EMPATH)
	subclass_stats = list(
		STATKEY_INT = 3,
		STATKEY_PER = 1,
		STATKEY_WIL = 1,
		STATKEY_STR = -1,
	)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_MASTER,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/riding = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// The court's diplomat. Speaks for the realm to foreign courts, migrant nobles and visiting envoys.
/datum/advclass/councillor/envoy
	name = "使节"
	tutorial = "你曾在矮人的大厅里赴宴，在格伦泽尔霍夫特讨价还价，在奥塔瓦的宫廷里鞠躬。如今你代表王室，接待途经领地的外国贵族、富商巨贾和游历各地的随从。在晚餐桌上消弭一场战事，胜过在沙场上赢得百战。"
	outfit = /datum/outfit/job/roguetown/councillor/office/envoy
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list(TRAIT_EMPATH, TRAIT_CICERONE)
	subclass_languages = list(
		/datum/language/dwarvish,
		/datum/language/elvish,
		/datum/language/grenzelhoftian,
		/datum/language/otavan,
	)
	subclass_stats = list(
		STATKEY_PER = 2,
		STATKEY_INT = 2,
		STATKEY_SPD = 1,
		STATKEY_CON = -1,
	)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/riding = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/music = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// Eats first so the Duke doesn't die. Discerning Palate warns them of poison, but they still take the dose, so they carry antidotes.
/datum/advclass/councillor/taster
	name = "御前试膳官"
	tutorial = "大公面前的每杯酒、每道菜，都要先经你的口。多年在主桌试膳，让你的舌头辨得出毒物的苦味，可尝得出来也照样会中毒。把解药带在身边。哪天用不着你了，那便是有人终于死心了。"
	outfit = /datum/outfit/job/roguetown/councillor/office/taster
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list(TRAIT_DISCERNING_PALATE, TRAIT_CICERONE)
	subclass_stats = list(
		STATKEY_CON = 2,
		STATKEY_PER = 2,
		STATKEY_INT = 1,
		STATKEY_SPD = -1,
	)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/cooking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// Keeps the keep standing. Repairs walls, gates and halls after a siege, or before one.
/datum/advclass/councillor/works
	name = "营造总管"
	tutorial = "城堡的每一道墙、每一扇门、每一座漏风的大厅都归你管。你绘图、雇石匠，国库空虚时还得亲自抄起凿子。等围城战结束，城墙化作瓦砾，朝廷总算会想起还有你这么个人。"
	outfit = /datum/outfit/job/roguetown/councillor/office/works
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list()
	subclass_stats = list(
		STATKEY_INT = 2,
		STATKEY_STR = 1,
		STATKEY_CON = 1,
		STATKEY_PER = 1,
		STATKEY_SPD = -1,
	)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/masonry = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/carpentry = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/engineering = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/labor/mining = SKILL_LEVEL_APPRENTICE,
		/datum/skill/labor/lumberjacking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// Utility mage. No majors and one minor, but more utility points than any other class. The Court Magician still owns the battle magic.
/datum/advclass/councillor/thaumaturge
	name = "奇术师"
	tutorial = "你对火球术既无兴致也无天分，于是把其他本事学了个遍。你修补公爵损坏的传家宝，转瞬便把宫廷口信送到城的另一头，挥手抄好敕令，蜡烛不够时还要照亮大厅。宫廷法师负责打赢战争，你负责让城堡照常运转。"
	outfit = /datum/outfit/job/roguetown/councillor/office/thaumaturge
	category_tags = list(CTAG_COUNCILLOR)
	traits_applied = list(TRAIT_ARCYNE, TRAIT_GOODWRITER)
	subclass_stats = list(
		STATKEY_INT = 3,
		STATKEY_PER = 1,
		STATKEY_WIL = 1,
		STATKEY_STR = -1,
	)
	subclass_mage_aspects = list("mastery" = FALSE, "major" = 0, "minor" = 1, "utilities" = 12)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/magic/arcane = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/alchemy = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/staves = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
	)

/// Shared outfit for the councillor offices: the base Councillor's clothes and map variants, plus the ministry petition.
/datum/outfit/job/roguetown/councillor/office/pre_equip(mob/living/carbon/human/councillor)
	..()
	neck = /obj/item/storage/belt/rogue/pouch/coins/rich
	armor = /obj/item/clothing/suit/roguetown/armor/gambeson/lord/councillor
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/random
	pants = /obj/item/clothing/under/roguetown/tights/random
	shoes = /obj/item/clothing/shoes/roguetown/boots
	backl = /obj/item/storage/backpack/rogue/satchel
	belt = /obj/item/storage/belt/rogue/leather/plaquesilver
	beltl = /obj/item/storage/keyring/steward
	beltr = /obj/item/rogueweapon/huntingknife/idagger/steel
	cloak = /obj/item/clothing/cloak/stabard/surcoat/councillor
	if(SSmapping.current_map.map_name == "Rockhill")
		armor = /obj/item/clothing/suit/roguetown/armor/leather/newkeep/councillor
		cloak = null
	if(SSmapping.current_map.map_name == "Desert Town")
		armor = /obj/item/clothing/suit/roguetown/shirt/robe/hierophant
		shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/lord/councillor
		shoes = /obj/item/clothing/shoes/roguetown/shalal
		cloak = null
	if(SSroguemachine.ministry_bureau) // No bureau mapped in, no ministries to be had.
		councillor.mind?.AddSpell(new /obj/effect/proc_holder/spell/self/petition_ministry, councillor)

/datum/outfit/job/roguetown/councillor/office/chamberlain/pre_equip(mob/living/carbon/human/councillor)
	..()
	backpack_contents = list(
		/obj/item/needle = 1,
		/obj/item/natural/feather = 1,
		/obj/item/paper/scroll = 2,
	)

/datum/outfit/job/roguetown/councillor/office/magistrate/pre_equip(mob/living/carbon/human/councillor)
	..()
	backpack_contents = list(
		/obj/item/book/rogue/law = 1,
		/obj/item/natural/feather = 1,
		/obj/item/paper/scroll = 3,
	)

/datum/outfit/job/roguetown/councillor/office/envoy/pre_equip(mob/living/carbon/human/councillor)
	..()
	id = /obj/item/clothing/ring/signet
	backpack_contents = list(
		/obj/item/natural/feather = 1,
		/obj/item/paper/scroll = 2,
	)

/datum/outfit/job/roguetown/councillor/office/taster/pre_equip(mob/living/carbon/human/councillor)
	..()
	backpack_contents = list(
		/obj/item/reagent_containers/glass/bottle/rogue/antidote = 2,
	)

/datum/outfit/job/roguetown/councillor/office/thaumaturge/pre_equip(mob/living/carbon/human/councillor)
	..()
	backr = /obj/item/rogueweapon/woodstaff/implement
	backpack_contents = list(
		/obj/item/rogueweapon/spellbook = 1,
		/obj/item/chalk = 1,
		/obj/item/natural/feather = 1,
		/obj/item/paper/scroll = 2,
	)

/datum/outfit/job/roguetown/councillor/office/works/pre_equip(mob/living/carbon/human/councillor)
	..()
	beltr = /obj/item/rogueweapon/hammer/iron
	backpack_contents = list(
		/obj/item/rogueweapon/huntingknife/idagger/steel = 1,
		/obj/item/rogueweapon/chisel = 1,
		/obj/item/rogueweapon/handsaw = 1,
		/obj/item/roguekey/walls = 1,
	)
