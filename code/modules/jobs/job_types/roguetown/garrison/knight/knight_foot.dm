/datum/advclass/knight/footknight
	name = "步战骑士"
	tutorial = "你早已习惯传统的步战之道，对剑、连枷、钉锤与斧的运用都已炉火纯青。 \
	你的坚韧与盾兵武器并用的老练技巧，使你成为极难撂倒的可怕对手！"
	outfit = /datum/outfit/job/roguetown/knight/footknight

	category_tags = list(CTAG_ROYALGUARD)
	traits_applied = list(TRAIT_HEAVYARMOR)
	subclass_stats = list(
		STATKEY_STR = 1,//Tanky, less strength, but high con/end.
		STATKEY_INT = 1,
		STATKEY_CON = 3,
		STATKEY_WIL = 3,
	)
	subclass_skills = list(
		/datum/skill/combat/swords = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/maces = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/shields = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/riding = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/hunting = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/knight/footknight/pre_equip(mob/living/carbon/human/H)
	..()
	H.dna.species.soundpack_m = new /datum/voicepack/male/knight()
	add_verb(H, /mob/proc/haltyell)

	H.adjust_blindness(-3)
	if(H.mind)
		var/weapons = list("Longsword","Flail","Warhammer","Sabre","Poleaxe")
		var/weapon_choice = input_translation_choice(H, "选择你的武器。", "整备武装", weapons, null, TRUE)
		H.set_blindness(0)
		switch(weapon_choice)
			if("Longsword")
				beltl = /obj/item/rogueweapon/scabbard/sword/noble
				l_hand = /obj/item/rogueweapon/sword/long
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)
			if("Flail")
				l_hand = /obj/item/rogueweapon/flail/sflail
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_MASTER, TRUE)
			if("Warhammer")
				beltr = /obj/item/rogueweapon/mace/warhammer/steel
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_MASTER, TRUE)
			if("Sabre")
				beltl = /obj/item/rogueweapon/scabbard/sword/noble
				l_hand = /obj/item/rogueweapon/sword/sabre
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)
			if("Poleaxe")
				r_hand = /obj/item/rogueweapon/greataxe/poleaxe
				l_hand = /obj/item/rogueweapon/scabbard/gwstrap
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_MASTER, TRUE)

	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
	pants = /obj/item/clothing/under/roguetown/chainlegs
	backl = /obj/item/rogueweapon/shield/tower/metal
	if(H.mind)
		var/helmets = list(
			"猪面盆盔" 	= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface,
			"萨伏依盔"		= /obj/item/clothing/head/roguetown/helmet/heavy/guard,
			"栅条盔"		= /obj/item/clothing/head/roguetown/helmet/heavy/sheriff,
			"桶盔"		= /obj/item/clothing/head/roguetown/helmet/heavy/bucket,
			"骑士盔"		= /obj/item/clothing/head/roguetown/helmet/heavy/knight,
			"带面罩萨雷特盔"	= /obj/item/clothing/head/roguetown/helmet/sallet/visored,
			"带吻部面罩萨雷特盔"	= /obj/item/clothing/head/roguetown/helmet/sallet/visored/snouted,
			"阿梅特盔"		= /obj/item/clothing/head/roguetown/helmet/heavy/knight/armet,
			"带吻部阿梅特盔"	= /obj/item/clothing/head/roguetown/helmet/heavy/knight/armet/snouted,
			"骑士大羽饰阿梅特盔" = /obj/item/clothing/head/roguetown/helmet/heavy/knight/greatplume,
			"犬首盆盔"		= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull,
			"锁甲垂领犬首盆盔" = /obj/item/clothing/head/roguetown/helmet/heavy/aventail,
			"圆面盆盔"	= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface,
			"带吻部圆面盆盔"	= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/snouted,
			"伊特鲁里亚盆盔" = /obj/item/clothing/head/roguetown/helmet/bascinet/etruscan,
			"开缝锅盔"	= /obj/item/clothing/head/roguetown/helmet/heavy/knight/skettle,
			"蛙口盔"	= /obj/item/clothing/head/roguetown/helmet/heavy/frogmouth,
			"带大羽饰蛙口盔" = /obj/item/clothing/head/roguetown/helmet/heavy/frogmouth/greatplume,
			"带面罩巴布特盔" = /obj/item/clothing/head/roguetown/helmet/heavy/barbute/visor,
			"大巴布特盔" = /obj/item/clothing/head/roguetown/helmet/heavy/barbute/great,
			"无"
		)
		var/helmchoice = input(H, "选择你的头盔。", "整备头盔") as anything in helmets
		if(helmchoice != "无")
			head = helmets[helmchoice]

		var/armors = list(
			"板甲衣"		= /obj/item/clothing/suit/roguetown/armor/brigandine/retinue,
			"板片外衣"	= /obj/item/clothing/suit/roguetown/armor/brigandine/coatplates,
			"钢胸甲"		= /obj/item/clothing/suit/roguetown/armor/plate/half,
			"沟槽胸甲"	= /obj/item/clothing/suit/roguetown/armor/plate/half/fluted,
			"板甲"		= /obj/item/clothing/suit/roguetown/armor/plate/full,
			"沟槽板甲"	= /obj/item/clothing/suit/roguetown/armor/plate/full/fluted,
		)
		var/armorchoice = input(H, "选择你的护甲。", "整备护甲") as anything in armors
		armor = armors[armorchoice]

	backpack_contents = list(
		/obj/item/rogueweapon/huntingknife/idagger/steel/special = 1,
		/obj/item/rope/chain = 1,
		/obj/item/rogueweapon/scabbard/sheath/noble = 1
	)
