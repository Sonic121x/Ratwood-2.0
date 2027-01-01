/datum/advclass/mercenary/crocs // formerly Anthrax.dm
	name = "蛛牙骑手"
	tutorial = "蛛牙（Crocs de l'araignée，直译即「蜘蛛之牙」）是一支赫赫有名的雇佣团体，擅使刀剑、\
	长鞭与坐骑，常受雇于庞大的卓尔地下城群，偶尔也会在地表活动。\
	蛛牙之人因嗜战、残虐，以及驾驭蛛形坐骑的本领而恶名昭彰；\
	在普赛多尼亚，他们称得上是最凶悍、也最残酷的一批战士。黑暗精灵说到底只真正忠于自己与自身利益；\
	这一特质反而使他们成了意外务实而直白的佣兵——\
	只要价钱合适，又能服务于他们更高的野心，卓尔便什么活都肯接。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = list(
		/datum/species/arachnid,
		/datum/species/elf/dark,
		/datum/species/human/halfelf, // Because half-drows are half-elves, guh.
	)
	outfit = /datum/outfit/job/roguetown/mercenary/crocs
	class_select_category = CLASS_CAT_RACIAL
	category_tags = list(CTAG_MERCENARY)

	cmode_music = 'sound/music/combat_delf.ogg'

	traits_applied = list(TRAIT_DARKVISION, TRAIT_MEDIUMARMOR, TRAIT_EQUESTRIAN)
	subclass_stats = list(
		STATKEY_STR = 2,
		STATKEY_CON = 2,
		STATKEY_WIL = 2,
		STATKEY_PER = 1,
	)

	subclass_skills = list(
		/datum/skill/combat/bows = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN, 
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/riding = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/sneaking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/crafting = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/shields = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,

	)
	extra_context = "该子职业可选种族为黑暗精灵、半精灵与蛛民。 \
	女性卓尔获得碎卵者与破床者特质。男性卓尔 \
	力量与幸运各降低 1，速度与意志各提高 1。"


/datum/outfit/job/roguetown/mercenary/crocs/pre_equip(mob/living/carbon/human/H)
	..()
	if(H.mind)
		var/weapons = list("潜猎者军刀","卓尔绍特尔弯刀","卓尔阿鲁瓦尔刀","卓尔钩镰刀","潜猎者镰刃","卓尔大军刀","卓尔长剑","卓尔战刀","鞭吻","卓尔软剑","卓尔长柄战斧","卓尔尖刺巨型连枷 - 最低力量 12","卓尔巨型连枷 - 最低力量 13")
		var/weapon_choice = input(H, "选择你的武器。", "你如何取人性命？") as anything in weapons
		switch(weapon_choice)
			if("潜猎者军刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/sabre/stalker
			if("卓尔绍特尔弯刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/shotel/stalker
			if("卓尔阿鲁瓦尔刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/rhomphaia/stalker
			if("卓尔钩镰刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/sabre/hook/stalker
			if("潜猎者镰刃")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/falx/stalker
			if("卓尔大军刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/elf/stalker
			if("卓尔长剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/stalker
			if("卓尔战刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/kriegmesser/stalker
			if("鞭吻")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				r_hand = /obj/item/rogueweapon/whip/spiderwhip
			if("卓尔软剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				r_hand = /obj/item/rogueweapon/whip/urumi/spider
			if("卓尔长柄战斧")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield//intentionally not the gwstrap, the bardiche pairs well with shield, much the same as nomad spear
				r_hand = /obj/item/rogueweapon/halberd/bardiche/stalker
			if("卓尔尖刺巨型连枷 - 最低力量 12")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/gwstrap
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail/stalker
			if("卓尔巨型连枷 - 最低力量 13")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/gwstrap
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail/stalker/alt
		var/riding = list("我是蜘蛛骑手", "我是步兵")
		var/ridingchoice = input(H, "选择骑乘作战或徒步作战。", "作战方式") as anything in riding
		switch(ridingchoice)
			if("我是蜘蛛骑手")
				ADD_TRAIT(H, TRAIT_SPIDERBORN, TRAIT_GENERIC)
				H.AddSpell(new /obj/effect/proc_holder/spell/self/call_spider_mount)
			if("我是步兵")
				H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_EXPERT, TRUE)
		var/helmets = list("全覆式锁链护头巾", "笑面盆盔", "卓尔骑兵头盔")
		var/helmet_choice = input(H, "你要佩戴哪种头盔？", "穿戴装备") as anything in helmets
		switch(helmet_choice)
			if("全覆式锁链护头巾")
				head = /obj/item/clothing/neck/roguetown/chaincoif/full/black
			if("笑面盆盔")
				head = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/shadowplate
			if("卓尔骑兵头盔")
				head = /obj/item/clothing/head/roguetown/helmet/heavy/knight/shadowplate

	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/black
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/shadowpants/maille
	backl = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1, 
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1, 
		/obj/item/rogueweapon/huntingknife/idagger/steel/dirk = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1
		)
	armor = /obj/item/clothing/suit/roguetown/armor/plate/fluted/shadowplate
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/shadowrobe
	gloves = /obj/item/clothing/gloves/roguetown/plate/shadowgauntlets
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	mask = /obj/item/clothing/mask/rogue/facemask/shadowfacemask
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	beltl = /obj/item/rope/chain
	
	
	if(H.gender == FEMALE)
		ADD_TRAIT(H, TRAIT_DEATHBYSNUSNU, TRAIT_GENERIC)
		ADD_TRAIT(H, TRAIT_NUTCRACKER, TRAIT_GENERIC) // female drow have a certain stereotype
	
	if(H.gender == MALE)
		H.change_stat(STATKEY_STR, -1)
		H.change_stat(STATKEY_LCK, -1)//you dont want to be a male underdwelling drow
		H.change_stat(STATKEY_WIL, 1)//more likely to have been beaten = more pain tolerance
		H.change_stat(STATKEY_SPD, 1)

	if(H.age == AGE_OLD)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience
		H.adjust_skillrank_up_to(/datum/skill/misc/riding, SKILL_LEVEL_MASTER, TRUE)//sex joke
	

	H.merctype = 15

/datum/advclass/mercenary/crocsass
	name = "蛛牙刺客"
	tutorial = "蛛牙，字面意思即为“蜘蛛之牙”，是一支赫赫有名的雇佣团体，擅使刀剑、长鞭与坐骑，常受雇于庞大的卓尔地下城群，偶尔也会在地表活动。蛛牙之人因嗜战、残虐，以及驾驭蛛形坐骑的本领而恶名昭彰；在普赛多尼亚，他们称得上是最凶悍、也最残酷的一批战士。黑暗精灵说到底只真正忠于自己与自身利益，这也使他们意外地成了务实而直白的佣兵，只要价钱合适，又能服务于他们更高的野心，卓尔便什么活都肯接。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = list(
		/datum/species/arachnid,
		/datum/species/elf/dark,
		/datum/species/human/halfelf, // Because half-drows are half-elves, guh.
	)
	outfit = /datum/outfit/job/roguetown/mercenary/crocs
	class_select_category = CLASS_CAT_RACIAL
	category_tags = list(CTAG_MERCENARY)

	cmode_music = 'sound/music/combat_delf.ogg'
	outfit = /datum/outfit/job/roguetown/mercenary/crocsass
	traits_applied = list(TRAIT_DARKVISION, TRAIT_DODGEEXPERT, TRAIT_EQUESTRIAN, TRAIT_ALCHEMY_EXPERT)
	subclass_stats = list(
		STATKEY_WIL = 2,
		STATKEY_PER = 2,
		STATKEY_INT = 1,
		STATKEY_SPD = 3,
		STATKEY_STR = -1
	)
	subclass_skills = list(
		/datum/skill/misc/tracking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN, 
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN, 
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/riding = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/crafting = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_MASTER,
		/datum/skill/misc/lockpicking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/bows = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/crossbows = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/swords = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/sewing = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_NOVICE,
	)
	
/datum/outfit/job/roguetown/mercenary/crocsass/pre_equip(mob/living/carbon/human/H)
	..()
	if(H.mind)
		var/weapons = list("Slurbow","Shortbow","Dual Daggers","Dual Hookswords","Dual Falx","Dual Sabers","Dual Shotel","Dual Whips - 10 STR Min", "Dual Urumi - 10 STR Min")
		var/weapon_choice = input_crocs_assassin_weapon(H, weapons)
		switch(weapon_choice)
			if("Slurbow")
				H.adjust_skillrank_up_to(/datum/skill/combat/crossbows, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/slurbow/stalker
				beltl = /obj/item/rogueweapon/sword/falx/stalker//backup
				beltr =  /obj/item/quiver/bolts/
			if("Shortbow")
				H.adjust_skillrank_up_to(/datum/skill/combat/bows, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/rogueweapon/sword/falx/stalker//backup
				backr = /obj/item/gun/ballistic/revolver/grenadelauncher/bow
				beltr = /obj/item/quiver/poisonarrows/
			if("Dual Daggers")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				beltl = /obj/item/rogueweapon/scabbard/sheath
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/steel/dirk
			if("Dual Hookswords")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/sabre/hook/stalker
				r_hand = /obj/item/rogueweapon/sword/sabre/hook/stalker
			if("Dual Falx")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/falx/stalker
				r_hand = /obj/item/rogueweapon/sword/falx/stalker
			if("Dual Sabers")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/sabre/stalker
				r_hand = /obj/item/rogueweapon/sword/sabre/stalker
			if("Dual Shotel")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/long/shotel/stalker
				r_hand = /obj/item/rogueweapon/sword/long/shotel/stalker
			if("Dual Whips - 10 STR Min")//hilarious
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				beltr = /obj/item/rogueweapon/whip/spiderwhip
				beltl = /obj/item/rogueweapon/whip/spiderwhip
			if("Dual Urumi - 10 STR Min")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				beltr = /obj/item/rogueweapon/whip/urumi/spider
				beltl = /obj/item/rogueweapon/whip/urumi/spider
		var/riding = list("我是蜘蛛骑手", "我是步兵")
		var/ridingchoice = input(H, "选择骑乘作战或徒步作战。", "作战方式") as anything in riding
		switch(ridingchoice)
			if("我是蜘蛛骑手")
				ADD_TRAIT(H, TRAIT_SPIDERBORN, TRAIT_GENERIC)
				H.AddSpell(new /obj/effect/proc_holder/spell/self/call_spider_mount)
			if("我是步兵")
				H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_EXPERT, TRUE)
		var/helmets = list("全覆式锁链护头巾", "笑面盆盔")
		var/helmet_choice = input(H, "你要佩戴哪种头盔？", "穿戴装备") as anything in helmets
		switch(helmet_choice)
			if("全覆式锁链护头巾")
				head = /obj/item/clothing/neck/roguetown/chaincoif/full/black
			if("笑面盆盔")
				head = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/shadowplate

	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/shadowrobe
	armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/shadowvest
	cloak = /obj/item/clothing/cloak/shadowcloak
	gloves = /obj/item/clothing/gloves/roguetown/fingerless/shadowgloves/elflock
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	mask = /obj/item/clothing/mask/rogue/shepherd/shadowmask/delf
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	backl = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1, 
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1, 
		/obj/item/rogueweapon/huntingknife/idagger/steel/dirk = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/lockpick = 1
		)
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/black
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/shadowpants
	
	if(H.gender == FEMALE)
		ADD_TRAIT(H, TRAIT_DEATHBYSNUSNU, TRAIT_GENERIC)
		ADD_TRAIT(H, TRAIT_NUTCRACKER, TRAIT_GENERIC) // female drow have a certain stereotype
	
	if(H.gender == MALE)
		H.change_stat(STATKEY_STR, -1)
		H.change_stat(STATKEY_LCK, -1)//you dont want to be a male underdwelling drow
		H.change_stat(STATKEY_WIL, 1)//more likely to have been beaten = more pain tolerance
		H.change_stat(STATKEY_SPD, 1)

	if(H.age == AGE_MIDDLEAGED)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience

	if(H.age == AGE_OLD)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience
		ADD_TRAIT(H, TRAIT_BEAUTIFUL, TRAIT_GENERIC) // no comment
		H.adjust_skillrank_up_to(/datum/skill/misc/riding, SKILL_LEVEL_MASTER, TRUE)//sex joke
	
	H.merctype = 15
