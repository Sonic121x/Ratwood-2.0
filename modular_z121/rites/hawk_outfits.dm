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

/obj/item/clothing/head/roguetown/helmet/leather/armorhood/advanced/hawk_scout
	name = "灰绿色铆钉皮革兜帽"
	color = "#75816b"

// 硬化皮甲和普通煮革背心的受击音效相同，穿戴检查会拒绝叠穿。斥候的背心专作内衬。
/obj/item/clothing/suit/roguetown/armor/leather/studded/cuirbouilli/hawk_scout
	slot_flags = ITEM_SLOT_SHIRT
	blocksound = SOFTUNDERHIT

/obj/item/reagent_containers/glass/bottle/waterskin/hawk
	list_reagents = list(/datum/reagent/water = 75)

/datum/outfit/hawk
	name = "鹰之团佣兵"
	can_be_admin_equipped = FALSE
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
	pants = /obj/item/clothing/under/roguetown/platelegs
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor
	gloves = /obj/item/clothing/gloves/roguetown/plate
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	neck = /obj/item/clothing/neck/roguetown/gorget/steel
	head = /obj/item/clothing/head/roguetown/helmet/heavy/knight
	armor = /obj/item/clothing/suit/roguetown/armor/plate/full
	belt = /obj/item/storage/belt/rogue/leather/steel/tasset
	beltl = /obj/item/rogueweapon/huntingknife/idagger/steel
	beltr = /obj/item/reagent_containers/glass/bottle/waterskin/hawk
	backl = /obj/item/storage/backpack/rogue/satchel
	var/specialty
	var/core_member = TRUE
	var/repair_kit = /obj/item/repair_kit/metal
	var/list/personal_supplies
	var/list/issued_gear = list()
	var/list/packed_supplies = list()
	var/training_column
	// 每列为该兵职的等级下限。依次为团长、破阵、领队、飞刀、持槌、普通团员。零表示不授予。
	var/static/list/training = list(
		/datum/skill/combat/swords = list(6, 6, 5, 3, 4, 3),
		/datum/skill/combat/knives = list(4, 3, 4, 6, 3, 2),
		/datum/skill/combat/maces = list(3, 4, 3, 2, 6, 2),
		/datum/skill/combat/axes = list(3, 4, 3, 2, 4, 2),
		/datum/skill/combat/polearms = list(4, 4, 4, 2, 4, 2),
		/datum/skill/combat/shields = list(5, 3, 6, 2, 4, 3),
		/datum/skill/combat/bows = list(3, 2, 3, 4, 2, 2),
		/datum/skill/combat/crossbows = list(3, 2, 3, 4, 3, 2),
		/datum/skill/combat/wrestling = list(4, 5, 4, 4, 5, 3),
		/datum/skill/combat/unarmed = list(4, 5, 4, 4, 5, 3),
		/datum/skill/combat/whipsflails = list(2, 3, 2, 1, 4, 1),
		/datum/skill/combat/slings = list(2, 2, 2, 4, 2, 1),
		/datum/skill/misc/athletics = list(5, 5, 5, 5, 5, 3),
		/datum/skill/misc/riding = list(5, 3, 4, 3, 3, 2),
		/datum/skill/misc/climbing = list(4, 4, 3, 5, 3, 2),
		/datum/skill/misc/swimming = list(3, 3, 3, 4, 2, 2),
		/datum/skill/misc/reading = list(5, 3, 4, 3, 3, 2),
		/datum/skill/misc/medicine = list(4, 3, 5, 4, 2, 2),
		/datum/skill/misc/sneaking = list(3, 2, 3, 5, 1, 2),
		/datum/skill/misc/tracking = list(3, 3, 4, 5, 2, 2),
		/datum/skill/misc/hunting = list(3, 3, 3, 4, 2, 2),
		/datum/skill/misc/lockpicking = list(2, 1, 2, 4, 1, 0),
		/datum/skill/craft/crafting = list(2, 2, 3, 3, 3, 2),
		/datum/skill/craft/weaponsmithing = list(2, 3, 3, 2, 3, 1),
		/datum/skill/craft/armorsmithing = list(2, 2, 3, 1, 3, 1),
		/datum/skill/craft/blacksmithing = list(1, 2, 2, 1, 3, 0),
		/datum/skill/craft/cooking = list(2, 2, 3, 3, 2, 2),
		/datum/skill/craft/sewing = list(1, 1, 3, 3, 1, 1),
		/datum/skill/craft/tanning = list(1, 2, 2, 4, 2, 1),
		/datum/skill/craft/carpentry = list(1, 2, 2, 2, 3, 1),
		/datum/skill/labor/butchering = list(1, 3, 2, 3, 3, 1),
	)
	var/static/list/common_proficiencies = list(
		TRAIT_CRITICAL_RESISTANCE, TRAIT_HARDDISMEMBER, TRAIT_BLOOD_RESISTANCE, TRAIT_MARTIAL_PROWESS, TRAIT_COMBAT_AWARE,
		TRAIT_NOPAINSTUN, TRAIT_ZJUMP, TRAIT_NOFALLDAMAGE1, TRAIT_STEELHEARTED, TRAIT_DARKVISION,
	)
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
	if(core_member)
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
	for(var/trait in common_proficiencies + proficiencies)
		ADD_TRAIT(wearer, trait, "hawk_band")
	wearer.update_sight()
	var/datum/skill_holder/skills = wearer.ensure_skills()
	trained_skills = WEAKREF(skills)
	for(var/path in training)
		var/minimum = training[path][training_column]
		if(!minimum)
			continue
		var/datum/skill/skill = GetSkillRef(path)
		var/before = skills.skill_experience[skill]
		skills.adjust_skillrank_up_to(path, minimum, TRUE)
		var/granted = skills.skill_experience[skill] - before
		if(granted > 0)
			experience_granted[path] = granted

// 技能随心智转移，属性和血统属于原身体。撤销时只扣回入团时实际发放的经验。
/datum/outfit/hawk/proc/withdraw_training()
	var/datum/skill_holder/skills = trained_skills?.resolve()
	if(skills)
		for(var/path in experience_granted)
			skills.adjust_experience(path, -experience_granted[path], TRUE)
	trained_skills = null
	var/mob/living/carbon/human/wearer = trainee?.resolve()
	trainee = null
	if(!wearer)
		return
	for(var/stat in stat_bonuses)
		wearer.change_stat(stat, 0, "hawk_band_[stat]")
	for(var/trait in common_proficiencies + proficiencies)
		REMOVE_TRAIT(wearer, trait, "hawk_band")
	wearer.update_sight()
	if(!core_member)
		return
	if(wearer.social_rank == SOCIAL_RANK_NOBLE)
		wearer.social_rank = previous_rank
	if(!previously_noble)
		REMOVE_TRAIT(wearer, TRAIT_NOBLE, TRAIT_GENERIC)
	for(var/trait in previous_lineage)
		for(var/source in previous_lineage[trait])
			ADD_TRAIT(wearer, trait, source)
	if(previous_patron && istype(wearer.patron, /datum/patron/inhumen/zizo))
		wearer.set_patron(previous_patron)

// 不走通用的背包溢出流程。先放两格的药瓶、修理套件和备用飞刀，核对每件物品的实际去向。
/datum/outfit/hawk/post_equip(mob/living/carbon/human/wearer, visualsOnly = FALSE)
	. = ..()
	if(visualsOnly || !core_member)
		return
	var/turf/site = get_turf(wearer)
	var/list/on_ground = list()
	// 原生配装会删除不适合该种族的装备。按配置补回缺件，不强制突破身体部位的穿戴限制。
	var/static/list/slots = list(
		"head" = SLOT_HEAD, "mask" = SLOT_WEAR_MASK, "neck" = SLOT_NECK, "armor" = SLOT_ARMOR,
		"shirt" = SLOT_SHIRT, "pants" = SLOT_PANTS, "wrists" = SLOT_WRISTS, "gloves" = SLOT_GLOVES,
		"shoes" = SLOT_SHOES, "cloak" = SLOT_CLOAK, "belt" = SLOT_BELT, "beltl" = SLOT_BELT_L,
		"beltr" = SLOT_BELT_R, "backr" = SLOT_BACK_R, "backl" = SLOT_BACK_L,
	)
	var/obj/item/storage/backpack/rogue/satchel/bag
	for(var/obj/item/weapon as anything in list(r_hand, l_hand))
		if(weapon)
			issued_gear += initial(weapon.name)
	for(var/field in slots)
		var/path = vars[field]
		if(!path)
			continue
		var/slot = slots[field]
		var/obj/item/gear = wearer.get_item_by_slot(slot)
		if(!istype(gear, path))
			gear = new path(site)
			on_ground += gear.name
		if(slot == SLOT_BACK_L)
			bag = gear
		if(slot == SLOT_BELT_R)
			issued_gear += "[gear.name]（清水 [gear.reagents.total_volume] 单位）"
		else
			issued_gear += gear.name
	if(istype(wearer.wear_ring, /obj/item/clothing/neck/roguetown/behelit))
		issued_gear += wearer.wear_ring.name
	var/list/supplies = list(/obj/item/reagent_containers/glass/bottle/rogue/healthpot, repair_kit)
	supplies += personal_supplies
	supplies += list(/obj/item/natural/cloth/bandage, /obj/item/natural/cloth/bandage, /obj/item/reagent_containers/food/snacks/rogue/smoked_ham, /obj/item/flint)
	for(var/path in supplies)
		var/obj/item/supply = new path(site)
		var/label = supply.name
		switch(path)
			if(/obj/item/reagent_containers/glass/bottle/rogue/healthpot)
				label = "治疗药水（每瓶 50 单位）"
			if(/obj/item/repair_kit/metal)
				label = "金属修理套件（护甲板）"
			if(/obj/item/natural/feather)
				label = "羽毛笔"
		if(istype(bag) && SEND_SIGNAL(bag, COMSIG_TRY_STORAGE_INSERT, supply, null, TRUE) && supply.loc == bag)
			packed_supplies[label] += 1
		else
			if(supply.loc != site)
				supply.forceMove(site)
			on_ground += label
	if(length(on_ground))
		to_chat(wearer, span_warning("以下物品无法穿戴或装入挎包，已放在脚边：[on_ground.Join("、")]。"))

/datum/outfit/hawk/proc/announce_training(mob/living/carbon/human/wearer)
	var/list/attributes = list()
	for(var/stat in MOBSTATS)
		attributes += "[get_stat_display_name(stat)] [wearer.get_stat(stat)]（+[stat_bonuses[stat] || 0]）"
	var/list/combat = list()
	var/list/field = list()
	var/list/craft = list()
	for(var/path in training)
		var/datum/skill/skill = GetSkillRef(path)
		var/entry = "[skill.name] [skill_to_string(wearer.get_skill_level(path))]"
		if(ispath(path, /datum/skill/combat))
			combat += entry
		else if(ispath(path, /datum/skill/misc))
			field += entry
		else
			craft += entry
	var/list/common_traits = list()
	var/list/role_traits = list()
	for(var/trait in common_proficiencies)
		common_traits += get_rogue_trait_display(trait)
	for(var/trait in proficiencies)
		role_traits += get_rogue_trait_display(trait)
	to_chat(wearer, span_notice("<b>[name]</b>　[specialty]<br>\
		<b>当前属性（括号内为入团加成）</b>　[attributes.Join("、")]<br>\
		<b>战斗</b>　[combat.Join("、")]<br>\
		<b>行军</b>　[field.Join("、")]<br>\
		<b>制造与劳作</b>　[craft.Join("、")]<br>\
		<b>全团特性</b>　[common_traits.Join("、")]<br>\
		<b>兵职特性</b>　[role_traits.Join("、")]"))
	if(!core_member)
		to_chat(wearer, span_notice("你保留原有的职业、身份、信仰和装备，入团不另发装备或补给。"))
		return
	var/list/contents_summary = list()
	for(var/label in packed_supplies)
		contents_summary += "[label] ×[packed_supplies[label]]"
	to_chat(wearer, span_notice("<b>配发装备</b>　[issued_gear.Join("、")]。<br>\
		<b>挎包补给</b>　[length(contents_summary) ? contents_summary.Join("、") : "无"]。"))

/datum/outfit/hawk/griffith
	name = "白鹰团长·格里菲斯"
	specialty = "身披白鹰板甲衣，持白鹰军刀与钢制小圆盾。凭传奇剑术和大师级骑术领军作战。你可领取军费、召唤坐骑、招募团员，并以献祭唤醒霸王之卵。"
	r_hand = /obj/item/rogueweapon/sword/sabre/white_hawk
	l_hand = /obj/item/rogueweapon/shield/buckler
	beltl = /obj/item/rogueweapon/scabbard/sword/noble
	head = /obj/item/clothing/head/roguetown/helmet/heavy/ravoxhelm/white_hawk
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine/white_hawk
	cloak = /obj/item/clothing/cloak/cape/white_hawk
	personal_supplies = list(/obj/item/paper, /obj/item/natural/feather)
	training_column = 1
	stat_bonuses = list(STATKEY_STR = 5, STATKEY_PER = 4, STATKEY_INT = 5, STATKEY_CON = 4, STATKEY_WIL = 5, STATKEY_SPD = 4, STATKEY_LCK = 2)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_GOODTRAINER, TRAIT_EQUESTRIAN)

/datum/outfit/hawk/vanguard
	name = "突击手·破阵剑士"
	specialty = "身穿全身钢板甲，以钢制大剑冲开敌阵。剑术已臻传奇，力量无拘，近身时可用强力飞踢与摔跤压制对手。"
	r_hand = /obj/item/rogueweapon/greatsword
	backr = /obj/item/rogueweapon/scabbard/gwstrap
	cloak = /obj/item/clothing/cloak/half/hawk_vanguard
	personal_supplies = list(/obj/item/natural/whetstone, /obj/item/natural/cloth/bandage)
	training_column = 2
	stat_bonuses = list(STATKEY_STR = 6, STATKEY_PER = 2, STATKEY_INT = 1, STATKEY_CON = 5, STATKEY_WIL = 4, STATKEY_SPD = 3, STATKEY_LCK = 1)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_STRONGKICK, TRAIT_STRENGTH_UNCAPPED)

/datum/outfit/hawk/deputy
	name = "副官·领队剑士"
	specialty = "身披钢制板甲衣，持钢制长剑与小圆盾掩护同伴。凭传奇盾术和大师级医术守护前线，还能训练团员、修理装备。"
	r_hand = /obj/item/rogueweapon/sword/long
	l_hand = /obj/item/rogueweapon/shield/buckler
	beltl = /obj/item/rogueweapon/scabbard/sword/noble
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine
	pants = /obj/item/clothing/under/roguetown/chainlegs
	cloak = /obj/item/clothing/cloak/half/red
	personal_supplies = list(/obj/item/needle, /obj/item/natural/cloth/bandage)
	training_column = 3
	stat_bonuses = list(STATKEY_STR = 4, STATKEY_PER = 3, STATKEY_INT = 4, STATKEY_CON = 4, STATKEY_WIL = 4, STATKEY_SPD = 3, STATKEY_LCK = 1)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_GOODTRAINER, TRAIT_SQUIRE_REPAIR, TRAIT_EMPATH, TRAIT_MEDICINE_EXPERT)

/datum/outfit/hawk/scout
	name = "斥候·飞刀手"
	specialty = "身穿全套皮甲，凭轻步与大师级追踪接近猎物，再以传奇匕首战斗技巧近身制敌。黑色飞刃腰带内备有五柄钢飞刀，挎包内另有一柄。"
	head = /obj/item/clothing/head/roguetown/helmet/leather/armorhood/advanced/hawk_scout
	mask = /obj/item/clothing/mask/rogue/facemask/leather
	neck = /obj/item/clothing/neck/roguetown/leather
	armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy
	shirt = /obj/item/clothing/suit/roguetown/armor/leather/studded/cuirbouilli/hawk_scout
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	gloves = /obj/item/clothing/gloves/roguetown/leather/black
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/knifebelt/black/steel
	repair_kit = /obj/item/repair_kit
	personal_supplies = list(/obj/item/rogueweapon/huntingknife/throwingknife/steel)
	training_column = 4
	stat_bonuses = list(STATKEY_STR = 3, STATKEY_PER = 6, STATKEY_INT = 2, STATKEY_CON = 2, STATKEY_WIL = 3, STATKEY_SPD = 6, STATKEY_LCK = 2)
	proficiencies = list(TRAIT_THROWINGARM, TRAIT_KEENEARS, TRAIT_WILDERNESSGUIDE, TRAIT_LIGHT_STEP, TRAIT_DODGEEXPERT, TRAIT_PERFECT_TRACKER)

/datum/outfit/hawk/guard
	name = "重装兵·持槌卫士"
	specialty = "身穿全身钢板甲，用钢制巨槌守住前线。你的钝器技艺已臻传奇，力量无拘，擅长踢开敌人、撞破木门。"
	r_hand = /obj/item/rogueweapon/mace/maul/grand
	backr = /obj/item/rogueweapon/scabbard/gwstrap
	personal_supplies = list(/obj/item/reagent_containers/glass/bottle/rogue/healthpot)
	training_column = 5
	stat_bonuses = list(STATKEY_STR = 6, STATKEY_PER = 2, STATKEY_INT = 1, STATKEY_CON = 6, STATKEY_WIL = 4, STATKEY_SPD = 1, STATKEY_LCK = 1)
	proficiencies = list(TRAIT_MEDIUMARMOR, TRAIT_HEAVYARMOR, TRAIT_BIGGUY, TRAIT_STRONGKICK, TRAIT_STRENGTH_UNCAPPED)

/datum/outfit/hawk/guard/train_recruit(mob/living/carbon/human/wearer)
	stat_bonuses[STATKEY_STR] = max(stat_bonuses[STATKEY_STR], 15 - z121_stat_total(wearer, STATKEY_STR))
	return ..()

/datum/outfit/hawk/recruit
	name = "鹰之团团员"
	specialty = "你已宣誓追随白鹰，受过剑盾、摔跤与徒手格斗训练，可以穿着锁甲随团作战。"
	core_member = FALSE
	training_column = 6
	stat_bonuses = list(STATKEY_STR = 2, STATKEY_CON = 2, STATKEY_WIL = 2, STATKEY_SPD = 1)
	proficiencies = list(TRAIT_MEDIUMARMOR)

/datum/outfit/hawk/recruit/equip(mob/living/carbon/human/wearer, visualsOnly = FALSE)
	return FALSE
