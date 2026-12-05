/datum/advclass/knight/irregularknight
	name = "王廷冠军"
	tutorial = "你的技艺对一名骑士而言颇为异类。 \
	你迅捷的身法与精湛的技巧令诸位贵胄都印象深刻，而你也偏爱更轻快、更优雅的刀剑。 \
	即使穿着中甲你依旧是可靠的战力，但唯有换上更轻的防护，你那闪避本领才会真正大放异彩。"
	outfit = /datum/outfit/job/roguetown/knight/irregularknight

	traits_applied = list(TRAIT_MEDIUMARMOR, TRAIT_DODGEEXPERT)
	category_tags = list(CTAG_ROYALGUARD)
	subclass_stats = list(
		STATKEY_STR = 1,
		STATKEY_INT = 3,
		STATKEY_WIL = 2,
		STATKEY_SPD = 2,
	)
	subclass_skills = list(
		/datum/skill/combat/swords = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/riding = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/crossbows = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/bows = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/tracking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/hunting = SKILL_LEVEL_APPRENTICE,
	)

	extra_context = "该职业不能选择“骑术娴熟”美德。"

	virtue_restrictions = list(
		/datum/virtue/utility/riding
	)
	subclass_stashed_items = list("赛加羚鞍饰毯" = /obj/item/caparison, "雾兽鞍饰毯" = /obj/item/caparison/fogbeast)
	extra_context = "该子职业的藏匿物品中有一条鞍饰毯。请根据坐骑选择赛加羚羊或雾兽款式。"

/datum/outfit/job/roguetown/knight/irregularknight/pre_equip(mob/living/carbon/human/H)
	..()
	H.dna.species.soundpack_m = new /datum/voicepack/male/knight()
	add_verb(H, /mob/proc/haltyell)

	H.adjust_blindness(-3)
	if(H.mind)
		var/weapons = list("刺剑 + 紫杉长弓","穿甲刺剑 + 反曲弓","军刀 + 小圆盾","皮鞭 + 十字弩","软剑 + 小圆盾")
		var/armor_options = list("硬化皮大衣", "轻型板甲衣", "沟槽胸甲")
		var/weapon_choice = input(H, "选择你的武器。", "执兵而起") as anything in weapons
		var/armor_choice = input(H, "选择你的护甲。", "执兵而起") as anything in armor_options
		H.set_blindness(0)
		switch(weapon_choice)
			if("刺剑 + 紫杉长弓")
				r_hand = /obj/item/rogueweapon/sword/rapier
				beltl = /obj/item/rogueweapon/scabbard/sword/royal
				backl = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow
				beltr = /obj/item/quiver/arrows
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)

			if("穿甲刺剑 + 反曲弓")
				r_hand = /obj/item/rogueweapon/estoc
				backl = /obj/item/rogueweapon/scabbard/gwstrap
				beltr = /obj/item/quiver/arrows
				beltl = /obj/item/gun/ballistic/revolver/grenadelauncher/bow/recurve
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)

			if("军刀 + 小圆盾")
				beltl = /obj/item/rogueweapon/scabbard/sword/royal
				r_hand = /obj/item/rogueweapon/sword/sabre
				backl = /obj/item/rogueweapon/shield/buckler
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)

			if("皮鞭 + 十字弩")
				beltl = /obj/item/rogueweapon/whip
				backl = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow
				beltr = /obj/item/quiver/bolts
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_MASTER, TRUE)

			if("软剑 + 小圆盾")
				r_hand = /obj/item/rogueweapon/whip/urumi
				backl = /obj/item/rogueweapon/shield/buckler
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_MASTER, TRUE)

		switch(armor_choice)
			if("硬化皮大衣")
				shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
				pants = /obj/item/clothing/under/roguetown/heavy_leather_pants
				armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat
			if("轻型板甲衣")
				shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
				pants = /obj/item/clothing/under/roguetown/splintlegs
				armor = /obj/item/clothing/suit/roguetown/armor/brigandine/light/retinue
			if("沟槽胸甲")
				shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
				pants = /obj/item/clothing/under/roguetown/chainlegs
				armor = /obj/item/clothing/suit/roguetown/armor/plate/half/fluted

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
	backpack_contents = list(
		/obj/item/rogueweapon/huntingknife/idagger/steel/special = 1,
		/obj/item/rope/chain = 1,
		/obj/item/rogueweapon/scabbard/sheath/royal = 1
	)
	
	if (H.mind)
		H.AddSpell(new /obj/effect/proc_holder/spell/self/choose_riding_virtue_mount)
