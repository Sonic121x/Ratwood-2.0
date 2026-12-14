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
	var/datum/weakref/trainee
	var/datum/weakref/trained_skills
	var/list/experience_granted = list()
	var/previous_rank
	var/previously_noble
	var/list/previous_lineage = list()
	var/datum/patron/previous_patron

/datum/outfit/hawk/proc/train_recruit(mob/living/carbon/human/wearer)
	trainee = WEAKREF(wearer)
	previous_rank = wearer.social_rank
	previously_noble = HAS_TRAIT_FROM(wearer, TRAIT_NOBLE, TRAIT_GENERIC)
	for(var/trait in list(TRAIT_DISGRACED_NOBLE, TRAIT_DEFILED_NOBLE))
		var/list/sources = wearer.status_traits?[trait]
		if(length(sources))
			previous_lineage[trait] = sources.Copy()
			REMOVE_TRAIT(wearer, trait, previous_lineage[trait])
	wearer.social_rank = max(wearer.social_rank, SOCIAL_RANK_NOBLE)
	ADD_TRAIT(wearer, TRAIT_NOBLE, TRAIT_GENERIC)
	for(var/stat in stat_bonuses)
		wearer.change_stat(stat, stat_bonuses[stat], "hawk_band_[stat]")
	var/datum/skill_holder/skills = wearer.ensure_skills()
	trained_skills = WEAKREF(skills)
	for(var/skill in training)
		var/before = skills.skill_experience[GetSkillRef(skill)]
		wearer.adjust_skillrank_up_to(skill, training[skill], TRUE)
		experience_granted[skill] = skills.skill_experience[GetSkillRef(skill)] - before
	for(var/trait in proficiencies)
		ADD_TRAIT(wearer, trait, "hawk_band")

// 技能随心智转移，属性和血统属于原身体。撤销时只扣回入团时实际发放的经验。
/datum/outfit/hawk/proc/withdraw_training()
	var/datum/skill_holder/skills = trained_skills?.resolve()
	if(skills)
		for(var/skill in experience_granted)
			if(experience_granted[skill])
				skills.adjust_experience(skill, -experience_granted[skill], TRUE)
	var/mob/living/carbon/human/wearer = trainee?.resolve()
	if(!wearer)
		return
	for(var/stat in stat_bonuses)
		wearer.change_stat(stat, 0, "hawk_band_[stat]")
	for(var/trait in proficiencies)
		REMOVE_TRAIT(wearer, trait, "hawk_band")
	if(wearer.social_rank == SOCIAL_RANK_NOBLE)
		wearer.social_rank = previous_rank
	if(!previously_noble)
		REMOVE_TRAIT(wearer, TRAIT_NOBLE, TRAIT_GENERIC)
	for(var/trait in previous_lineage)
		for(var/source in previous_lineage[trait])
			ADD_TRAIT(wearer, trait, source)
	if(previous_patron && istype(wearer.patron, /datum/patron/inhumen/zizo))
		wearer.set_patron(previous_patron)

// 面板授予时角色已有装备。新配装优先用空槽，随身物资装进新挎包。
/datum/outfit/hawk/proc/deliver_to_player(mob/living/carbon/human/wearer)
	var/turf/site = get_turf(wearer)
	var/list/on_ground = list()
	handle_silver_weakness(wearer)
	for(var/obj/item/weapon_type as anything in list(r_hand, l_hand))
		if(weapon_type && !wearer.put_in_hands(new weapon_type(site)))
			on_ground += initial(weapon_type.name)
	for(var/item_type in list(belt, pants, shirt, armor, gloves, shoes, head, neck, cloak, beltl, backl))
		if(!item_type)
			continue
		var/obj/item/item = new item_type(site)
		if(item_type == backl)
			for(var/supply_type in backpack_contents)
				for(var/i in 1 to backpack_contents[supply_type])
					var/obj/item/supply = new supply_type(site)
					if(!SEND_SIGNAL(item, COMSIG_TRY_STORAGE_INSERT, supply, null, TRUE, TRUE))
						on_ground += supply.name
		if(!z121_role_equip(wearer, item))
			on_ground += item.name
	if(length(on_ground))
		to_chat(wearer, span_notice("以下装备已放在脚边：[on_ground.Join("、")]。"))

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
	stat_bonuses[STATKEY_STR] = max(stat_bonuses[STATKEY_STR], 14 - z121_stat_total(wearer, STATKEY_STR))
	return ..()
