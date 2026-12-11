/obj/item/rogueweapon/sword/sabre/white_hawk
	name = "白鹰军刀"
	desc = "狭长的弧刃在鹰翼形的护手前收尖。白鹰以这柄佩刀接受决斗，也以它接受降服。"

/obj/item/clothing/head/roguetown/helmet/heavy/ravoxhelm/white_hawk
	name = "白鹰首盔"
	desc = "护面沿鼻梁折出尖锐的鹰喙，银白的侧翼护住双颊。"

/obj/item/clothing/suit/roguetown/armor/brigandine/white_hawk
	name = "白鹰板甲衣"
	color = "#e2e2ed"

/obj/item/clothing/cloak/cape/white_hawk
	name = "白鹰披风"
	color = "#ffffff"

/obj/item/clothing/cloak/half/hawk_vanguard
	name = "鹰之团灰短披风"
	color = "#58575b"

/obj/item/clothing/head/roguetown/roguehood/hawk_scout
	name = "灰绿斥候兜帽"
	color = "#75816b"

/datum/outfit/hawk
	name = "鹰之团佣兵"
	can_be_admin_equipped = FALSE
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
	pants = /obj/item/clothing/under/roguetown/tights/black
	shoes = /obj/item/clothing/shoes/roguetown/boots
	belt = /obj/item/storage/belt/rogue/leather/black
	backl = /obj/item/storage/backpack/rogue/satchel
	var/list/training
	var/list/proficiencies
	var/list/stat_bonuses

/datum/outfit/hawk/proc/train_recruit(mob/living/carbon/human/wearer)
	// 正式到任时，以鹰之团的贵族身份覆盖自建角色可能带来的失势或枯竭血脉。
	REMOVE_TRAIT(wearer, TRAIT_DISGRACED_NOBLE, null)
	REMOVE_TRAIT(wearer, TRAIT_DEFILED_NOBLE, null)
	wearer.social_rank = SOCIAL_RANK_NOBLE
	ADD_TRAIT(wearer, TRAIT_NOBLE, TRAIT_GENERIC)
	for(var/stat in stat_bonuses)
		wearer.change_stat(stat, stat_bonuses[stat])
	for(var/skill in training)
		wearer.adjust_skillrank_up_to(skill, training[skill], TRUE)
	for(var/trait in proficiencies)
		ADD_TRAIT(wearer, trait, "hawk_band")

/datum/outfit/hawk/griffith
	name = "白鹰团长·格里菲斯"
	id = /obj/item/clothing/neck/roguetown/behelit
	r_hand = /obj/item/rogueweapon/sword/sabre/white_hawk
	beltl = /obj/item/rogueweapon/scabbard/sword/noble
	head = /obj/item/clothing/head/roguetown/helmet/heavy/ravoxhelm/white_hawk
	neck = /obj/item/clothing/neck/roguetown/gorget/steel
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine/white_hawk
	cloak = /obj/item/clothing/cloak/cape/white_hawk
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor
	stat_bonuses = list(STATKEY_STR = 3, STATKEY_PER = 2, STATKEY_INT = 3, STATKEY_CON = 2, STATKEY_WIL = 4, STATKEY_SPD = 3, STATKEY_LCK = 1)
	training = list(
		/datum/skill/combat/swords = SKILL_LEVEL_LEGENDARY,
		/datum/skill/misc/riding = SKILL_LEVEL_MASTER,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
	)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_STEELHEARTED, TRAIT_GOODTRAINER, TRAIT_EQUESTRIAN)

/datum/outfit/hawk/vanguard
	name = "突击手·破阵剑士"
	r_hand = /obj/item/rogueweapon/greatsword
	head = /obj/item/clothing/head/roguetown/helmet/kettle
	armor = /obj/item/clothing/suit/roguetown/armor/plate/half
	cloak = /obj/item/clothing/cloak/half/hawk_vanguard
	stat_bonuses = list(STATKEY_STR = 4, STATKEY_PER = 1, STATKEY_CON = 3, STATKEY_WIL = 2, STATKEY_SPD = 1)
	training = list(
		/datum/skill/combat/swords = SKILL_LEVEL_MASTER,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
	)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_STEELHEARTED, TRAIT_STRONGKICK, TRAIT_NOPAINSTUN)

/datum/outfit/hawk/deputy
	name = "副官·领队剑士"
	r_hand = /obj/item/rogueweapon/sword
	l_hand = /obj/item/rogueweapon/shield/buckler
	beltl = /obj/item/rogueweapon/scabbard/sword
	head = /obj/item/clothing/head/roguetown/helmet
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine
	cloak = /obj/item/clothing/cloak/half/red
	backpack_contents = list(/obj/item/natural/cloth/bandage = 2)
	stat_bonuses = list(STATKEY_STR = 2, STATKEY_PER = 2, STATKEY_INT = 2, STATKEY_CON = 2, STATKEY_WIL = 3, STATKEY_SPD = 1)
	training = list(
		/datum/skill/combat/shields = SKILL_LEVEL_MASTER,
		/datum/skill/combat/swords = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/riding = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_JOURNEYMAN,
	)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_GOODTRAINER, TRAIT_SQUIRE_REPAIR, TRAIT_EMPATH)

/datum/outfit/hawk/scout
	name = "斥候·飞刀手"
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	belt = /obj/item/storage/belt/rogue/leather/knifebelt/iron
	beltl = /obj/item/rogueweapon/huntingknife
	head = /obj/item/clothing/head/roguetown/roguehood/hawk_scout
	armor = /obj/item/clothing/suit/roguetown/armor/leather
	// 腰带预装五柄，第六柄留在挎包。
	backpack_contents = list(/obj/item/rogueweapon/huntingknife/throwingknife = 1, /obj/item/natural/cloth/bandage = 2)
	stat_bonuses = list(STATKEY_STR = 1, STATKEY_PER = 4, STATKEY_INT = 1, STATKEY_WIL = 1, STATKEY_SPD = 4, STATKEY_LCK = 1)
	training = list(
		/datum/skill/combat/knives = SKILL_LEVEL_MASTER,
		/datum/skill/misc/sneaking = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/tracking = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_JOURNEYMAN,
	)
	proficiencies = list(TRAIT_THROWINGARM, TRAIT_KEENEARS, TRAIT_WILDERNESSGUIDE, TRAIT_LIGHT_STEP)

/datum/outfit/hawk/guard
	name = "重装兵·持槌卫士"
	r_hand = /obj/item/rogueweapon/mace/maul
	head = /obj/item/clothing/head/roguetown/helmet
	armor = /obj/item/clothing/suit/roguetown/armor/plate
	gloves = /obj/item/clothing/gloves/roguetown/plate
	stat_bonuses = list(STATKEY_STR = 4, STATKEY_PER = 1, STATKEY_CON = 4, STATKEY_WIL = 2, STATKEY_SPD = -1)
	training = list(
		/datum/skill/combat/maces = SKILL_LEVEL_MASTER,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
	)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_STEELHEARTED, TRAIT_CRITICAL_RESISTANCE, TRAIT_BIGGUY)

/datum/outfit/hawk/guard/train_recruit(mob/living/carbon/human/wearer)
	. = ..()
	if(wearer.get_stat(STATKEY_STR) < 14)
		wearer.change_stat(STATKEY_STR, 14 - wearer.get_stat(STATKEY_STR))
