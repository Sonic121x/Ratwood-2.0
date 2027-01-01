/datum/advclass/sfighter
	townie_contract_gate_exempt = TRUE
	name = "战阵大师"
	tutorial = "你是一名老练的兵器专家，身披锁甲，久经战阵与厮杀，早已把战场上的本事磨进了骨子里。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	outfit = /datum/outfit/job/roguetown/adventurer/sfighter
	cmode_music = 'sound/music/cmode/adventurer/combat_outlander2.ogg'
	subclass_social_rank = SOCIAL_RANK_PEASANT
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_MEDIUMARMOR, TRAIT_TRAINED_COMBATANT)
	class_select_category = CLASS_CAT_WARRIOR
	category_tags = list(CTAG_ADVENTURER, CTAG_COURTAGENT, CTAG_LICKER_WRETCH)
	subclass_stats = list(
		STATKEY_STR = 2,
		STATKEY_WIL = 1,
		STATKEY_CON = 2,
	)
	subclass_skills = list(
		/datum/skill/combat/polearms = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/axes = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
	)

/datum/outfit/job/roguetown/adventurer/sfighter/pre_equip(mob/living/carbon/human/H)
	..()
	to_chat(H, span_warning("你是一名老练的兵器专家，身披锁甲，久经战阵与厮杀，早已把战场上的本事磨进了骨子里。"))
	H.dna.species.soundpack_m = new /datum/voicepack/male/warrior()
	H.set_blindness(0)
	if(H.mind)
		var/weapons = list("Short Sword & Iron Shield","Arming Sword & Wood Shield","Longsword & +1 Wrestling","Broadsword & +1 Wrestling","Battle Axe & Wood Shield","Mace & Iron Shield","Flail & Iron Shield","Billhook","Greatflail")
		var/weapon_choice = input_warrior_weapon_display(H, weapons)
		switch(weapon_choice)
			if("Short Sword & Iron Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/iron
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/short
			if("Arming Sword & Wood Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/scabbard/sword
				backr = /obj/item/rogueweapon/shield/wood
				r_hand = /obj/item/rogueweapon/sword
			if("Longsword & +1 Wrestling")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/sword/long
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("Broadsword & +1 Wrestling")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/sword/long/broadsword/steel
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("Battle Axe & Wood Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/wood
				beltr = /obj/item/rogueweapon/stoneaxe/battle
			if("Mace & Iron Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/mace/steel //All the other weapons are steel too.
				backr = /obj/item/rogueweapon/shield/iron
			if("Flail & Iron Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/flail/sflail
				backr = /obj/item/rogueweapon/shield/iron
			if("Billhook")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/rogueweapon/spear/billhook
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("Greatflail")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail
				backr = /obj/item/rogueweapon/scabbard/gwstrap
		var/armors = list("铁制锁子短甲套装","铁胸甲","绗缝护甲衣与锅盔","加垫沙漠长衣套装")
		var/armor_choice = input(H, "选择你的护甲。", "整装备战") as anything in armors
		switch(armor_choice)
			if("铁制锁子短甲套装")
				armor = /obj/item/clothing/suit/roguetown/armor/chainmail/iron
				shirt = /obj/item/clothing/suit/roguetown/shirt/tunic/random//giving them something to wear under their armors
				pants = /obj/item/clothing/under/roguetown/chainlegs/iron
				neck = /obj/item/clothing/neck/roguetown/chaincoif/iron
				gloves = /obj/item/clothing/gloves/roguetown/chain/iron
				wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			if("铁胸甲")
				armor = /obj/item/clothing/suit/roguetown/armor/plate/half/iron
				neck = /obj/item/clothing/neck/roguetown/coif/heavypadding
				shirt = /obj/item/clothing/suit/roguetown/shirt/tunic/random
				pants = /obj/item/clothing/under/roguetown/splintlegs/iron
				gloves = /obj/item/clothing/gloves/roguetown/angle
				wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			if("绗缝护甲衣与锅盔")
				armor = /obj/item/clothing/suit/roguetown/armor/gambeson
				neck = /obj/item/clothing/neck/roguetown/coif/padded//neck cover
				shirt = /obj/item/clothing/suit/roguetown/shirt/tunic/random
				wrists = /obj/item/clothing/wrists/roguetown/splintarms/iron//adding it since this set feels far too weak compared to the other two, gets one helmet and arm cover at least
				pants = /obj/item/clothing/under/roguetown/trou/leather
				head = /obj/item/clothing/head/roguetown/helmet/kettle
				gloves = /obj/item/clothing/gloves/roguetown/angle
			if("加垫沙漠长衣套装")
				shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/zyb
				pants = /obj/item/clothing/under/roguetown/trou/leather/pontifex/zyb
				head = /obj/item/clothing/head/roguetown/roguehood/shalal/hijab
				gloves = /obj/item/clothing/gloves/roguetown/angle
				wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	belt = /obj/item/storage/belt/rogue/leather
	backl = /obj/item/storage/backpack/rogue/satchel
	beltl = /obj/item/storage/belt/rogue/pouch/coins/poor
	shoes = /obj/item/clothing/shoes/roguetown/boots/nobleboot
	cloak = /obj/item/clothing/cloak/raincloak/furcloak/brown
	backpack_contents = list(
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1
		)


/datum/advclass/sfighter/duelist
	name = "决斗家"
	tutorial = "你是一名受人尊敬的剑士，宁肯舍弃甲胄，也要换来更轻捷灵活的战斗方式。"
	outfit = /datum/outfit/job/roguetown/adventurer/duelist
	cmode_music = 'sound/music/cmode/adventurer/combat_outlander2.ogg'
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_DODGEEXPERT, TRAIT_TRAINED_COMBATANT)
	subclass_virtues = list(
		/datum/virtue/combat/guarded
	)
	subclass_stats = list(
		STATKEY_INT = 2,
		STATKEY_WIL = 1,
		STATKEY_SPD = 2,
	)
	subclass_skills = list(
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/adventurer/duelist/pre_equip(mob/living/carbon/human/H)
	..()
	to_chat(H, span_warning("你是一名受人尊敬的剑士，宁肯舍弃甲胄，也要换来更轻捷灵活的战斗方式。"))
	H.set_blindness(0)
	if(H.mind)
		var/weapons = list("Rapier & Parrying Dagger","Sabre & Buckler","Messer & Buckler","Dagger & Parrying Dagger","Dual Wield Shortswords","Heavy Dagger & +1 Unarmed")
		var/weapon_choice = input_warrior_weapon_display(H, weapons)
		switch(weapon_choice)
			if("Rapier & Parrying Dagger")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)//So it actually parries with said dagger.
				l_hand = /obj/item/rogueweapon/sword/rapier
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/steel/parrying
				backr = /obj/item/rogueweapon/scabbard/sword
			if("Sabre & Buckler")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				l_hand = /obj/item/rogueweapon/sword/sabre
				r_hand = /obj/item/rogueweapon/shield/buckler
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("Messer & Buckler")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				l_hand = /obj/item/rogueweapon/sword/short/messer/iron/virtue
				r_hand = /obj/item/rogueweapon/shield/buckler
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("Dagger & Parrying Dagger")
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				l_hand = /obj/item/rogueweapon/huntingknife/idagger/steel
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/steel/parrying
				beltr = /obj/item/rogueweapon/scabbard/sheath
			if("Heavy Dagger & +1 Unarmed")
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_JOURNEYMAN, TRUE)
				l_hand = /obj/item/rogueweapon/huntingknife/combat
				beltr = /obj/item/rogueweapon/scabbard/sheath
			if("Dual Wield Shortswords")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				l_hand = /obj/item/rogueweapon/sword/short
				r_hand = /obj/item/rogueweapon/sword/short
				beltr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword

	armor = /obj/item/clothing/armor/leather/jacket/leathercoat/duelcoat
	head = /obj/item/clothing/head/roguetown/duelisthat
	mask = /obj/item/clothing/mask/rogue/duelmask
	cloak = /obj/item/clothing/cloak/duelistcape
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/black
	pants = /obj/item/clothing/under/roguetown/trou/leather
	beltl = /obj/item/storage/belt/rogue/pouch/coins/poor
	shoes = /obj/item/clothing/shoes/roguetown/boots/nobleboot
	neck = /obj/item/clothing/neck/roguetown/gorget
	gloves = /obj/item/clothing/gloves/roguetown/fingerless_leather
	backl = /obj/item/storage/backpack/rogue/satchel
	backr = /obj/item/rogueweapon/shield/buckler
	belt = /obj/item/storage/belt/rogue/leather
	backpack_contents = list(
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/rogueweapon/huntingknife/idagger/steel/parrying = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/clothing/ring/duelist = 2,
		/obj/item/clothing/mask/rogue/spectacles/duelist = 1,
		)

/datum/advclass/sfighter/barbarian
	name = "蛮战士"
	tutorial = "你是一名残暴的战士，舍弃甲胄，只信奉最原始的力量。碾碎你的敌人，看着他们在你面前溃逃，听他们的女人放声哀嚎！哦，对了，你还可以专精徒手格斗与摔跤。"
	outfit = /datum/outfit/job/roguetown/adventurer/barbarian
	allowed_races = ALL_BUT_BLOODLESS
	cmode_music = 'sound/music/cmode/antag/combat_darkstar.ogg'
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_IGNOREDAMAGESLOWDOWN, TRAIT_BLOOD_RESISTANCE, TRAIT_NOPAINSTUN, TRAIT_RAGE)
	category_tags = list(CTAG_ADVENTURER, CTAG_COURTAGENT)
	subclass_stats = list(
		STATKEY_STR = 3,
		STATKEY_CON = 2,
		STATKEY_WIL = 1,
		STATKEY_INT = -2,
	)
	subclass_skills = list(
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/axes = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/polearms = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/labor/butchering = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/tanning = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/crafting = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/sewing = SKILL_LEVEL_NOVICE,
	)
	extra_context = "该子职业有三种修习路线可选：其一提供专家级拳斗能力、“专家拳师”特质以及天生护甲；\
						其二提供一条鞭子，并以 1 点速度换取 2 点感知；其三则授予你一把巨剑与更强的天生护甲。"
	virtue_restrictions = list(
		/datum/virtue/combat/tough_hide,
	)
/datum/outfit/job/roguetown/adventurer/barbarian/pre_equip(mob/living/carbon/human/H, visualsOnly)
	..()
	to_chat(H, span_warning("你是一名残暴的战士，舍弃甲胄，只信奉最原始的力量。碾碎你的敌人，看着他们在你面前溃逃，听他们的女人放声哀嚎！哦，对了，你还可以专精徒手格斗与摔跤。"))
	H.dna.species.soundpack_m = new /datum/voicepack/male/warrior()
	H.set_blindness(0)
	H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/rage)
	if(!H.mind)
		return
	var/weapons = list("青铜拳刃","青铜剑","青铜斧","青铜锤","青铜战棍","青铜矛","青铜连枷","戒律 - 猎鞭者（+2 感知 / -1 速度）","戒律 - 软剑","戒律 - 徒手","戒律 - 健美者")
	var/weapon_choice = input(H, "选择你的武器。", "执兵而起。") as anything in weapons
	switch(weapon_choice)
		if("青铜拳刃")
			ADD_TRAIT(H, TRAIT_TRAINED_COMBATANT, TRAIT_GENERIC)
			H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/katar/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜斧")
			H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/stoneaxe/woodcut/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜剑")
			H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			beltr = /obj/item/rogueweapon/scabbard/sword
			r_hand = /obj/item/rogueweapon/sword/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜锤")
			H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/mace/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜战棍")
			H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/mace/warhammer/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜矛")
			// Boar huntah
			H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/spear/bronze/winged/strapless
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("青铜连枷")
			H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			r_hand = /obj/item/rogueweapon/flail/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
		if("戒律 - 猎鞭者（+2 感知 / -1 速度）")
			H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/headband/monk/barbarian
			armor = /obj/item/clothing/suit/roguetown/armor/leather/hide
			r_hand = /obj/item/rogueweapon/whip/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
			H.change_stat(STATKEY_SPD, -1) //Little more protection, little less speed.
			H.change_stat(STATKEY_PER, 2) //Allows for more critical usage of the Whip's strengths.
		if("戒律 - 软剑")
			H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
			head = /obj/item/clothing/head/roguetown/headband/monk/barbarian
			armor = /obj/item/clothing/suit/roguetown/armor/leather/hide
			r_hand = /obj/item/rogueweapon/whip/urumi/bronze
			gloves = /obj/item/clothing/gloves/roguetown/bandages
			H.change_stat(STATKEY_SPD, -1) //Little more protection, little less speed.
			H.change_stat(STATKEY_PER, 1) //Allows for more critical usage of the Whip's strengths.
		if ("戒律 - 徒手")
			H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
			H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
			ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)
			ADD_TRAIT(H, TRAIT_TRAINED_COMBATANT, TRAIT_GENERIC)
			head = /obj/item/clothing/head/roguetown/helmet/leather/volfhelm
			gloves = /obj/item/clothing/gloves/roguetown/bandages/weighted
			armor = /obj/item/clothing/suit/roguetown/armor/manual/resting/chest/barbarian //a leather armor.
			shirt = /obj/item/clothing/suit/roguetown/armor/manual/resting/body/barbarian //a gambeson. The skin armor options start better protected, but cannot upgrade. A basic gamby + leather armor will match them, and heavy gamby + light brig will eclipse them significantly.
		if ("戒律 - 健美者") //Better starting protection than the bronze sword option, but cannot upgrade to brigandine.
			H.adjust_skillrank_up_to(/datum/skill.combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
			armor = /obj/item/clothing/suit/roguetown/armor/manual/resting/chest/barbarian //a leather armor.
			shirt = /obj/item/clothing/suit/roguetown/armor/manual/pushups/barbarian //a fullbody leather armor.
			r_hand = /obj/item/rogueweapon/greatsword/iron
			backr = /obj/item/rogueweapon/scabbard/gwstrap
	var/techniques = list("腾空飞踢 - 击退与额外伤害", "锁喉摔 - 体力伤害", "碎颚摔 - 眩晕减益", "头槌 - 易伤减益") // cool wrestling moves for non-magic guys.
	var/technique_choice = input(H,"选择你的技法。", "把他们摔出去。") as anything in techniques
	switch(technique_choice)
		if("腾空飞踢 - 击退与额外伤害")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/dropkick)
		if("锁喉摔 - 体力伤害")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/chokeslam)
		if("碎颚摔 - 眩晕减益")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/stunner)
		if("头槌 - 易伤减益")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/headbutt)
	belt = /obj/item/storage/belt/rogue/leather/battleskirt/barbarian
	shoes = /obj/item/clothing/shoes/roguetown/boots/furlinedboots
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
	if(should_wear_masc_clothes(H))
		H.dna.species.soundpack_m = new /datum/voicepack/male/warrior()
		pants = /obj/item/clothing/under/roguetown/chainlegs/skirt/bronze
	if(should_wear_femme_clothes(H))
		if(weapon_choice != "戒律 - 徒手" && weapon_choice != "戒律 - 健美者")//tits out
			armor = /obj/item/clothing/suit/roguetown/armor/leather/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini/bronze
		cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
		pants = /obj/item/clothing/under/roguetown/splintlegs/kneelpad
	backl = /obj/item/storage/backpack/rogue/satchel
	backpack_contents = list(
		/obj/item/flashlight/flare/torch = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/rogueweapon/huntingknife/bronze = 1,
		)

/datum/advclass/sfighter/ironclad
	name = "铁甲战士"
	tutorial = "你是一名将信赖寄托于坚实甲胄之上的战士。最好的进攻，往往就是最好的防御。"
	outfit = /datum/outfit/job/roguetown/adventurer/ironclad
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_HEAVYARMOR, TRAIT_TRAINED_COMBATANT)
	subclass_stats = list(
		STATKEY_STR = 2,
		STATKEY_WIL = 2,
		STATKEY_CON = 1,
	)
	subclass_skills = list(
		/datum/skill/combat/polearms = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/axes = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/whipsflails = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_NOVICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
	)

/datum/outfit/job/roguetown/adventurer/ironclad/pre_equip(mob/living/carbon/human/H, visualsOnly)
	..()
	if(H.mind)
		to_chat(H, span_warning("你将信赖寄托于坚实甲胄之上。最好的进攻，往往就是最好的防御。"))
		var/helmets = list(
			"Sallet"			= /obj/item/clothing/head/roguetown/helmet/sallet/iron,
			"Visored Sallet"	= /obj/item/clothing/head/roguetown/helmet/sallet/visored/iron,
			"Snouted Visored Sallet"	= /obj/item/clothing/head/roguetown/helmet/sallet/visored/iron/snouted,
			"Kettle Helmet"		= /obj/item/clothing/head/roguetown/helmet/kettle/iron,
			"Slitted Kettle Helmet"		= /obj/item/clothing/head/roguetown/helmet/heavy/knight/skettle/iron,
			"Barbute"		= /obj/item/clothing/head/roguetown/helmet/heavy/barbute/iron,
			"Visored Barbute"		= /obj/item/clothing/head/roguetown/helmet/heavy/barbute/visor/iron,
			"Pigface Bascinet"		= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/iron,
			"Hounskull Bascinet"		= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull/iron,
			"Roundface Bascinet"		= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/iron,
			"Snouted Roundface Bascinet"		= /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/roundface/iron/snouted,
			"Etruscan Bascinet"		= /obj/item/clothing/head/roguetown/helmet/bascinet/etruscan/iron,
			"Aventailed Bascinet"		= /obj/item/clothing/head/roguetown/helmet/heavy/aventail/iron,
			"Bucket Helmet"		= /obj/item/clothing/head/roguetown/helmet/heavy/bucket/iron,
			"Bucket Helmet, Sugarloafed"		= /obj/item/clothing/head/roguetown/helmet/heavy/bucket/iron/classic,
			"Sayovard"		= /obj/item/clothing/head/roguetown/helmet/heavy/guard/iron,
			"Barred Helmet"		= /obj/item/clothing/head/roguetown/helmet/heavy/sheriff/iron,
			"Knight's Helmet"		= /obj/item/clothing/head/roguetown/helmet/heavy/knight,
			"Knight's Greatplumed Armet"		= /obj/item/clothing/head/roguetown/helmet/heavy/knight/iron/greatplume,
			"Banded Iron Helmet"			=	/obj/item/clothing/head/roguetown/helmet/sallet/iron/banded,
			"None"
			)
		var/helmchoice = input_armor_loadout_display(H, helmets, "选择你的头盔。", "整盔披甲")
		if(helmchoice && helmchoice != "None")
			head = helmets[helmchoice]

		var/armors = list(
			"铁胸甲加铁制锁子甲",
			"铁制半身板甲加轻型绗缝护甲衣",
			"Banded Iron + Light Gambeson"
			)
		var/armorchoice = input_translation_choice(H, "选择你的护甲。", "整装备战", armors, list("Banded Iron + Light Gambeson" = "箍铁甲与轻型绗缝护甲衣"), TRUE)
		switch(armorchoice)
			if("铁胸甲加铁制锁子甲")
				armor = /obj/item/clothing/suit/roguetown/armor/plate/half/iron
				shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/iron
			if("铁制半身板甲加轻型绗缝护甲衣")
				armor = /obj/item/clothing/suit/roguetown/armor/plate/iron
				shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/light
			if("Banded Iron + Light Gambeson")
				armor = /obj/item/clothing/suit/roguetown/armor/plate/iron/banded
				shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/light
				gloves = /obj/item/clothing/gloves/roguetown/plate/iron/banded
				neck = /obj/item/clothing/neck/roguetown/gorget

		var/legs = list(
			"铁制锁甲腿铠"	= /obj/item/clothing/under/roguetown/chainlegs/iron,
			"铁制锁甲裙铠"		= /obj/item/clothing/under/roguetown/chainlegs/iron/kilt
			)
		var/legschoice = input(H, "选择你的下装。", "整备护腿") as anything in legs
		pants = legs[legschoice]
	gloves = /obj/item/clothing/gloves/roguetown/chain/iron
	neck = /obj/item/clothing/neck/roguetown/bevor/iron
	wrists = /obj/item/clothing/wrists/roguetown/bracers/iron
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor/iron
	belt = /obj/item/storage/belt/rogue/leather/battleskirt/black
	backl = /obj/item/storage/backpack/rogue/satchel
	beltl = /obj/item/flashlight/flare/torch/lantern
	backpack_contents = list(
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/repair_kit/metal/bad,
		)
	H.dna.species.soundpack_m = new /datum/voicepack/male/warrior()
	H.set_blindness(0)
	if(H.mind)
		var/weapons = list("行刑剑","战锤与铁盾","铁连枷与铁盾","民兵长连枷","卢塞恩锤","巨斧","鸢盾 — 防御就是一切","Banded Sword + Shield")
		var/weapon_choice = input_translation_choice(H, "选择你的武器。", "披甲执兵", weapons, list("Banded Sword + Shield" = "箍铁剑与盾"), TRUE)
		switch(weapon_choice)
			if("行刑剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/sword/long/exe
			if("战锤与铁盾")
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/mace/warhammer
				backr = /obj/item/rogueweapon/shield/iron
			if("铁连枷与铁盾")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/flail
				backr = /obj/item/rogueweapon/shield/iron
			if("民兵长连枷")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("卢塞恩锤")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/eaglebeak/lucerne
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("巨斧")
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/greataxe
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("鸢盾 — 防御就是一切")
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_EXPERT, TRUE)
				l_hand = /obj/item/rogueweapon/shield/atgervi
			if("Banded Sword + Shield")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/sword/short/iron/banded
				backr = /obj/item/rogueweapon/shield/iron

/datum/advclass/sfighter/mhunter
	name = "驱魔人"
	tutorial = "你是专门猎杀可怖怪物的行家：夜兽、吸血鬼、活尸，以及更多污秽之物。凡人的血肉或许有所极限，但只要手持银兵、身披钢甲，你依旧能把天平稍稍拨向自己这一边。"
	outfit = /datum/outfit/job/roguetown/adventurer/mhunter
	cmode_music = 'sound/music/cmode/adventurer/combat_outlander2.ogg'
	category_tags = list(CTAG_ADVENTURER, CTAG_COURTAGENT)
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_PURITAN_ADVENTURER, TRAIT_ALCHEMY_EXPERT, TRAIT_EXPERT_HUNTER, TRAIT_TRAINED_COMBATANT)
	maximum_possible_slots = 5 //Not a Wretch or Towner, but still conditionally lethal for an Adventurer - especially with steel coverage and round-start access to silver weapons. Adjust the amount of available slots as needed.
	subclass_stats = list(
		STATKEY_STR = 2,
		STATKEY_PER = 2,
		STATKEY_WIL = 1,
	) //Follows the Adventurer's seven-point statblock rule. Adds an eighth point to an unoccupied statkey, when a discipline is selected.
	subclass_skills = list(
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/tracking = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/alchemy = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/hunting = SKILL_LEVEL_APPRENTICE,
		)
	vice_restrictions = list(/datum/charflaw/silverweakness) //oversight lmao
	extra_context = "该子职业可在开局时选择一把银制武器，并从三种修习路线中择一：每条路线都会提供不同等级的护甲训练、独特特质，以及对若干属性的小幅 1 点加成。年老角色在该子职业上会更为娴熟。"

/datum/outfit/job/roguetown/adventurer/mhunter/pre_equip(mob/living/carbon/human/H, visualsOnly)
	..()
	H.dna.species.soundpack_m = new /datum/voicepack/male/knight()
	to_chat(H, span_warning("你是专门猎杀可怖怪物的行家：夜兽、吸血鬼、活尸，以及更多污秽之物。凡人的血肉或许有所极限，但只要手持银兵、身披钢甲，你依旧能把天平稍稍拨向自己这一边。"))
	add_verb(H, /mob/living/carbon/human/proc/faith_test) //Allows the Exorcist to interrogate others for their faith. Trait's agnostically worded, to allow more flexiable usage by Pantheoneers and Ascendants in this role.
	add_verb(H, /mob/living/carbon/human/proc/torture_victim) //Not as scary as it sounds. Mostly. Okay, just a little bit.
	if(H.mind)
		var/silver = list("银匕首","白银短刀","白银短剑","白银单手剑","白银小太刀","白银环刀","白银刺剑","白银长剑","白银阔剑","银制行刑剑","白银双手刀","白银钉头锤","白银战锤","白银晨星连枷","白银巨型连枷，最低13力量","银鞭","银软剑","白银战斧","白银长柄斧","银矛","银头长杖")
		var/silver_choice = input(H, "选择你的武器。", "整备兵刃。") as anything in silver //Trim down to five or six choices, later? See what's the most popular, first. Gives people a chance to experiment with all of the new silver weapons.
		switch(silver_choice)
			if("银匕首")
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/silver
				beltr = /obj/item/rogueweapon/scabbard/sheath
			if("白银短刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/silver/kazengun
				beltr = /obj/item/rogueweapon/scabbard/sheath/kazengun
			if("白银短剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/short/silver
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("白银单手剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/silver
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("白银小太刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/short/silver/kazengun
				beltr = /obj/item/rogueweapon/scabbard/sword/kazengun/kodachi
			if("白银环刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/sabre/mulyeog/silver
				beltr = /obj/item/rogueweapon/scabbard/sword/kazengun
			if("白银刺剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/rapier/silver
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("白银长剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/long/silver
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("白银阔剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/long/kriegmesser/silver
				beltr = /obj/item/rogueweapon/scabbard/sword
			if("银制行刑剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/long/exe/silver
			if("白银双手刀")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/sword/long/kriegmesser/silver/ssangsudo
				beltr = /obj/item/rogueweapon/scabbard/sword/kazengun/noparry
			if("白银钉头锤")
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/mace/steel/silver
			if("白银战锤")
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/mace/warhammer/steel/silver
			if("白银晨星连枷")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/flail/sflail/silver
			if("白银巨型连枷，最低13力量")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail/silver
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("银鞭")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/whip/silver
			if("银软剑")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/whip/urumi/silver
			if("白银战斧")
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/stoneaxe/woodcut/silver
			if("白银长柄斧")
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/greataxe/poleaxe/silver
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("银矛")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/spear/silver
				backr = /obj/item/rogueweapon/scabbard/gwstrap
			if("银头长杖")
				H.adjust_skillrank_up_to(/datum/skill/combat/staves, SKILL_LEVEL_JOURNEYMAN, TRUE)
				r_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/silver
				backr = /obj/item/rogueweapon/scabbard/gwstrap

		var/sidearm = list("钢匕首", "钢制格挡匕首", "赛克斯短刀", "祝圣银尖木桩", "祝圣银铲", "鸢盾")
		var/sidearm_choice = input(H, "选择你的副武器。", "先祈祷，再出手。") as anything in sidearm
		switch(sidearm_choice)
			if("钢匕首")
				l_hand = /obj/item/rogueweapon/huntingknife/idagger/steel
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
			if("钢制格挡匕首")
				l_hand = /obj/item/rogueweapon/huntingknife/idagger/steel/parrying
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
			if("赛克斯短刀")
				l_hand = /obj/item/rogueweapon/huntingknife/combat
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
			if("祝圣银尖木桩")
				l_hand = /obj/item/rogueweapon/huntingknife/idagger/silver/stake/preblessed
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_JOURNEYMAN, TRUE)
			if("祝圣银铲")
				l_hand = /obj/item/rogueweapon/shovel/silver/preblessed //Unlocks the secret 'Shovel Knight' subclass. No dagger skills if you take this. Doesn't scale off anything, I think. Raw style.
			if("鸢盾")
				l_hand = /obj/item/rogueweapon/shield/tower/metal
				H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)

		var/discipline = list("守旧派 - 邪魅炼金与锁子甲", "改革派 - 闪避专家与锁子短甲", "正统派 - 板甲训练与沟槽胸甲")
		var/discipline_choice = input(H, "选择你的修习路线。", "直面你的梦魇。") as anything in discipline
		switch(discipline_choice)
			if("守旧派 - 邪魅炼金与锁子甲")
				ADD_TRAIT(H, TRAIT_MEDIUMARMOR, TRAIT_GENERIC)
				ADD_TRAIT(H, TRAIT_SILVER_BLESSED, TRAIT_GENERIC) //'Witcher' archetype. Weaponized alchemy gifts both immunity to nitebeastly curses and a self-suppliable +3 statboost. Well-rounded in almost every facet, but leaves less to chance.
				H.change_stat(STATKEY_INT, 1)
				H.change_stat(STATKEY_LCK, -1)
				head = /obj/item/clothing/head/roguetown/puritan/armored
				armor = /obj/item/clothing/suit/roguetown/shirt/undershirt/puritan
				shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
				belt = /obj/item/storage/belt/rogue/leather/black
				beltl = pick(
					/obj/item/reagent_containers/glass/bottle/alchemical/strpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/conpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/endpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/spdpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/perpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/intpot,
					/obj/item/reagent_containers/glass/bottle/alchemical/lucpot,
					)
			if("改革派 - 闪避专家与锁子短甲")
				ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC) //'Puritan' archetype. Closer to the Roguetown-era Inquisitor in portrayal. No armor training, but overprepared with silver throwing daggers and excellent evasive maneuvers.
				H.change_stat(STATKEY_SPD, 1)
				H.adjust_skillrank_up_to(/datum/skill/misc/sneaking, SKILL_LEVEL_JOURNEYMAN, TRUE)
				head = /obj/item/clothing/head/roguetown/puritan
				armor = /obj/item/clothing/suit/roguetown/shirt/undershirt/puritan
				shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
				belt = /obj/item/storage/belt/rogue/leather/knifebelt/black/silver
			if("正统派 - 板甲训练与沟槽胸甲")
				ADD_TRAIT(H, TRAIT_HEAVYARMOR, TRAIT_GENERIC)
				ADD_TRAIT(H, TRAIT_ZOMBIE_IMMUNE, TRAIT_GENERIC) //'Templar' archetype. Blessings protect from the Rot, while opening the opportunity for heavy armor usage. Well-protected and resilient, but slower and visibly identifiable as a prioritable threat.
				H.change_stat(STATKEY_CON, 1)
				H.change_stat(STATKEY_SPD, -1)
				armor = /obj/item/clothing/suit/roguetown/armor/plate/half/fluted
				shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/puritan
				belt = /obj/item/storage/belt/rogue/leather/black
				var/helmets = list("清修者帽子", "带面罩萨勒盔", "带吻部面罩萨雷特盔", "沃尔夫头骨盆盔", "褶纹阿米特盔")
				var/helmet_choice = input(H, "选择你的面貌。", "鼓起精神。") as anything in helmets
				switch(helmet_choice)
					if("清修者帽子")
						head = /obj/item/clothing/head/roguetown/puritan/armored
					if("带面罩萨勒盔")
						head = /obj/item/clothing/head/roguetown/helmet/sallet/visored
					if("带吻部面罩萨雷特盔")
						head = /obj/item/clothing/head/roguetown/helmet/sallet/visored/snouted
					if("沃尔夫头骨盆盔")
						head = /obj/item/clothing/head/roguetown/helmet/heavy/volfplate/puritan
					if("褶纹阿米特盔")
						head = /obj/item/clothing/head/roguetown/helmet/heavy/knight/fluted

	backl = /obj/item/storage/backpack/rogue/satchel
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	pants = /obj/item/clothing/under/roguetown/tights/puritan
	cloak = /obj/item/clothing/cloak/cape/puritan
	neck = /obj/item/clothing/neck/roguetown/chaincoif
	gloves = /obj/item/clothing/gloves/roguetown/angle
	backpack_contents = list(
		/obj/item/flashlight/flare/torch/metal = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/rogueweapon/huntingknife = 1, //Ensures that Exorcists who take the Shovel can still butcher wildlife. Minor oversight on my part.
		)
	var/cross = list("众神升临", "旧神哀悼")
	var/cross_choice = input(H, "你佩戴的是谁的圣徽？", "选择你的圣器。") as anything in cross
	switch(cross_choice)
		if("众神升临")
			wrists = /obj/item/clothing/neck/roguetown/psicross/silver/undivided
		if("旧神哀悼")
			wrists = /obj/item/clothing/neck/roguetown/psicross/silver

	if(H.age == AGE_OLD)
		H.change_stat(STATKEY_INT, 1)
		H.adjust_skillrank(/datum/skill/combat/swords, 1, TRUE)
		H.adjust_skillrank(/datum/skill/combat/maces, 1, TRUE)
		H.adjust_skillrank(/datum/skill/combat/whipsflails, 1, TRUE)
		H.adjust_skillrank(/datum/skill/combat/axes, 1, TRUE)
		H.adjust_skillrank(/datum/skill/combat/polearms, 1, TRUE)
		H.adjust_skillrank(/datum/skill/combat/knives, 1, TRUE)
	//Old people get the option to become glass cannons. Expert Knives + Expert in their chosen weapon, but a permenant -I STR, -I PER, -2 SPD and -2 CON debuff.
/datum/advclass/sfighter/amazon
	name = "亚马逊战士"
	tutorial = "来自远方异土的凶悍女战士。亚马逊人会依照自己偏好的战斗方式选择护甲，从轻捷灵动到重甲护身，各有其道。"
	outfit = /datum/outfit/job/adventurer/amazon
	traits_applied = list(TRAIT_STEELHEARTED, TRAIT_DEATHBYSNUSNU, TRAIT_TRAINED_COMBATANT)
	category_tags = list(CTAG_ADVENTURER, CTAG_COURTAGENT)
	subclass_stats = list()
	subclass_social_rank = SOCIAL_RANK_DIRT

/datum/outfit/job/adventurer/amazon/pre_equip(mob/living/carbon/human/H, visualsOnly)

	var/armor_styles = list("皮甲式样","兽皮甲式样","铆钉皮甲式样","半身板甲式样","全身板甲式样")
	var/armor_choice = input(H, "选择你的护甲风格。", "可用护甲风格") as anything in armor_styles

	switch(armor_choice)

		if("皮甲式样")
			to_chat(H, span_warning("你是一名迅捷灵活的战士，仰仗速度与闪避周旋。轻便皮甲让你的机动性发挥到极致。"))
			H.adjust_skillrank(/datum/skill/combat/wrestling, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/unarmed, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/whipsflails, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/axes, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/swords, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/polearms, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/athletics, 4, TRUE)
			H.adjust_skillrank(/datum/skill/misc/swimming, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/climbing, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/reading, 1, TRUE)
			H.adjust_skillrank(/datum/skill/craft/sewing, 2, TRUE)
			H.adjust_skillrank(/datum/skill/craft/tanning, 2, TRUE)
			ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC)
			H.set_blindness(0)
			H.change_stat("speed", 3)
			H.change_stat("willpower", 1)
			H.change_stat("strength", 1)
			pants = /obj/item/clothing/under/roguetown/trou/leathertights/kneelpads
			cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
			armor = /obj/item/clothing/suit/roguetown/armor/leather/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini
			wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			shoes = /obj/item/clothing/shoes/roguetown/boots/furlinedboots
			gloves = /obj/item/clothing/gloves/roguetown/fingerless_leather
			backl = /obj/item/storage/backpack/rogue/satchel
			belt = /obj/item/storage/belt/rogue/leather
			neck = /obj/item/storage/belt/rogue/pouch/coins/poor
			backpack_contents = list(/obj/item/flashlight/flare/torch = 1, /obj/item/rogueweapon/huntingknife = 1)
			var/weapons = list("钢指虎","斧","剑","鞭","软剑","矛","老娘赤手空拳就够了！！！")
			var/weapon_choice = input(H, "选择你的武器。", "执兵而起") as anything in weapons
			switch(weapon_choice)
				if ("钢指虎")
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/clothing/gloves/roguetown/knuckles
				if("斧")
					H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/stoneaxe/boneaxe
				if("剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/sword/short
					beltr = /obj/item/rogueweapon/scabbard/sword
				if("鞭")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip
				if("软剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip/urumi/iron
				if("矛")
					H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/spear/bonespear
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if ("老娘赤手空拳就够了！！！")
					H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
					ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)

		if("兽皮甲式样")
			to_chat(H, span_warning("你是一名迅捷灵活的战士，仰仗速度与闪避周旋。轻便皮甲让你的机动性发挥到极致。"))
			H.adjust_skillrank(/datum/skill/combat/wrestling, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/unarmed, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/whipsflails, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/axes, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/swords, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/polearms, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/athletics, 4, TRUE)
			H.adjust_skillrank(/datum/skill/misc/swimming, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/climbing, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/reading, 1, TRUE)
			H.adjust_skillrank(/datum/skill/craft/sewing, 2, TRUE)
			H.adjust_skillrank(/datum/skill/craft/tanning, 2, TRUE)
			ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC)
			H.set_blindness(0)
			H.change_stat(STATKEY_SPD, 3)
			H.change_stat(STATKEY_WIL, 1)
			H.change_stat(STATKEY_STR, 1)
			armor = /obj/item/clothing/suit/roguetown/armor/leather/hide/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini
			pants = /obj/item/clothing/under/roguetown/splintlegs/kneelpad
			cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
			wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			shoes = /obj/item/clothing/shoes/roguetown/boots/furlinedboots
			gloves = /obj/item/clothing/gloves/roguetown/fingerless_leather
			backl = /obj/item/storage/backpack/rogue/satchel
			belt = /obj/item/storage/belt/rogue/leather
			neck = /obj/item/storage/belt/rogue/pouch/coins/poor
			backpack_contents = list(/obj/item/flashlight/flare/torch = 1, /obj/item/rogueweapon/huntingknife = 1)
			var/weapons = list("钢指虎","斧","剑","鞭","软剑","矛","老娘赤手空拳就够了！！！")
			var/weapon_choice = input(H, "选择你的武器。", "执兵而起") as anything in weapons
			switch(weapon_choice)
				if ("钢指虎")
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/clothing/gloves/roguetown/knuckles
				if("斧")
					H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/stoneaxe/boneaxe
				if("剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/sword/short
					beltr = /obj/item/rogueweapon/scabbard/sword
				if("鞭")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip
				if("软剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip/urumi/iron
				if("矛")
					H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/spear/bonespear
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if ("老娘赤手空拳就够了！！！")
					H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
					ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)


		if("铆钉皮甲式样")
			to_chat(H, span_warning("你是一名讲究章法的战士，将轻便防护与精准兵器巧妙结合。"))
			H.adjust_skillrank(/datum/skill/combat/knives, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/whipsflails, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/polearms, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/wrestling, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/unarmed, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/athletics, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/swimming, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/swords, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/climbing, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/reading, 2, TRUE)
			ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC)
			H.set_blindness(0)
			H.change_stat(STATKEY_SPD, 2)
			H.change_stat(STATKEY_WIL, 1)
			H.change_stat(STATKEY_STR, 2)
			armor = /obj/item/clothing/suit/roguetown/armor/leather/studded/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini
			pants = /obj/item/clothing/under/roguetown/splintlegs/kneelpad
			cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
			wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			shoes = /obj/item/clothing/shoes/roguetown/boots
			gloves = /obj/item/clothing/gloves/roguetown/fingerless_leather
			backl = /obj/item/storage/backpack/rogue/satchel
			belt = /obj/item/storage/belt/rogue/leather
			neck = /obj/item/storage/belt/rogue/pouch/coins/poor
			backpack_contents = list(/obj/item/flashlight/flare/torch = 1, /obj/item/rogueweapon/huntingknife/idagger/steel = 1)
			var/weapons = list("拳刃","刺剑","鞭","软剑","钩镰枪","老娘赤手空拳就够了！！！")
			var/weapon_choice = input(H, "选择你的武器。", "整装备战") as anything in weapons
			switch(weapon_choice)
				if ("拳刃")
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/katar
				if("刺剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/sword/rapier
				if("鞭")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip
				if("软剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/whip/urumi/iron
				if("钩镰枪")
					H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/spear/billhook
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if ("老娘赤手空拳就够了！！！")
					H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
					ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)

		if("半身板甲式样")
			to_chat(H, span_warning("你是一名路数均衡的战士，身着中甲，挥舞重兵，专为打出毁灭性的猛击。"))
			H.adjust_skillrank(/datum/skill/combat/polearms, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/maces, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/axes, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/swords, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/shields, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/wrestling, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/unarmed, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/swimming, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/athletics, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/climbing, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/reading, 1, TRUE)
			ADD_TRAIT(H, TRAIT_MEDIUMARMOR, TRAIT_GENERIC)
			ADD_TRAIT(H, TRAIT_NOPAIN, TRAIT_GENERIC)
			H.set_blindness(0)
			H.change_stat(STATKEY_STR, 2)
			H.change_stat(STATKEY_WIL, 2)
			H.change_stat(STATKEY_CON, 1)
			armor = /obj/item/clothing/suit/roguetown/armor/plate/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini/bronze
			pants = /obj/item/clothing/under/roguetown/splintlegs/kneelpad
			cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
			wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			shoes = /obj/item/clothing/shoes/roguetown/boots
			gloves = /obj/item/clothing/gloves/roguetown/angle
			backl = /obj/item/storage/backpack/rogue/satchel
			belt = /obj/item/storage/belt/rogue/leather
			neck = /obj/item/storage/belt/rogue/pouch/coins/poor
			var/weapons = list("大剑","卢塞恩锤","战斧","老娘赤手空拳就够了！！！")
			var/weapon_choice = input(H, "选择你的武器。", "执兵而起") as anything in weapons
			switch(weapon_choice)
				if("大剑")
					H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/greatsword
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if("卢塞恩锤")
					H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/eaglebeak
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if("战斧")
					H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/stoneaxe/battle
				if ("老娘赤手空拳就够了！！！")
					H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
					ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)
			backpack_contents = list(/obj/item/flashlight/flare/torch = 1, /obj/item/rogueweapon/huntingknife = 1, /obj/item/recipe_book/survival = 1)

		if("全身板甲式样")
			to_chat(H, span_warning("你是一头披甲重装的攻城槌，躲在大盾之后也能硬吃惊人的打击而不倒。"))
			H.adjust_skillrank(/datum/skill/combat/polearms, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/maces, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/axes, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/swords, 2, TRUE)
			H.adjust_skillrank(/datum/skill/combat/shields, 3, TRUE)	//Funny nerf because I can in fact stop you. No double shield meta for you.
			H.adjust_skillrank(/datum/skill/combat/wrestling, 3, TRUE)
			H.adjust_skillrank(/datum/skill/combat/unarmed, 3, TRUE)
			H.adjust_skillrank(/datum/skill/misc/swimming, 1, TRUE)
			H.adjust_skillrank(/datum/skill/misc/athletics, 2, TRUE)
			H.adjust_skillrank(/datum/skill/misc/climbing, 1, TRUE)
			H.adjust_skillrank(/datum/skill/misc/reading, 1, TRUE)
			ADD_TRAIT(H, TRAIT_HEAVYARMOR, TRAIT_GENERIC)
			H.set_blindness(0)
			H.change_stat(STATKEY_STR, 3)
			H.change_stat(STATKEY_CON, 3)
			H.change_stat(STATKEY_SPD, -1)
			armor = /obj/item/clothing/suit/roguetown/armor/plate/full/bikini
			shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/bikini
			pants = /obj/item/clothing/under/roguetown/splintlegs/kneelpad
			cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/lightleather
			wrists = /obj/item/clothing/wrists/roguetown/bracers/leather
			shoes = /obj/item/clothing/shoes/roguetown/boots
			gloves = /obj/item/clothing/gloves/roguetown/angle
			backl = /obj/item/storage/backpack/rogue/satchel
			belt = /obj/item/storage/belt/rogue/leather
			neck = /obj/item/storage/belt/rogue/pouch/coins/poor
			backpack_contents = list(/obj/item/flashlight/flare/torch = 1, /obj/item/rogueweapon/huntingknife = 1, /obj/item/recipe_book/survival = 1)
			var/weapons = list("剑与塔盾","钉锤与塔盾","两面塔盾！！！")
			var/weapon_choice = input(H, "选择你的武器。", "执兵而起") as anything in weapons
			switch(weapon_choice)
				if("剑与塔盾")
					H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
					r_hand = /obj/item/rogueweapon/sword/long/exe
					backr = /obj/item/rogueweapon/shield/tower
				if("钉锤与塔盾")
					H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
					beltr = /obj/item/rogueweapon/mace
					backr = /obj/item/rogueweapon/shield/tower
				if ("两面塔盾！！！")
					H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_EXPERT, TRUE)
					H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_EXPERT, TRUE)
					r_hand = /obj/item/rogueweapon/shield/tower
					l_hand = /obj/item/rogueweapon/shield/tower
					ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)
