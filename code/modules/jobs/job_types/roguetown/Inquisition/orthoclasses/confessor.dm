//Combination miraclist-ranged-melee.
//Capable of torture and intended for espionage.
/datum/advclass/confessor
	name = "告解官"
	tutorial = "你是 普赛顿 的猎手，在潜行与侦缉之道上无人能及。\
	没有哪个嫌犯强大到无法调查，没有哪个房间戒备森严到无法潜入，也没有哪处弱点隐秘到无法利用。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	outfit = /datum/outfit/job/roguetown/confessor
	category_tags = list(CTAG_INQUISITION)
	subclass_languages = list(/datum/language/otavan)
	cmode_music = 'sound/music/cmode/antag/combat_deadlyshadows.ogg'
	pure_heart = TRUE
	traits_applied = list(
		TRAIT_DODGEEXPERT,
		TRAIT_BLACKBAGGER,
		TRAIT_PERFECT_TRACKER,
		TRAIT_SLEUTH,
		TRAIT_PURITAN_ADVENTURER,//For fluff.
		TRAIT_FUSILIER,
	)
	virtue_restrictions = list(/datum/virtue/thinblood)
	vice_restrictions = list(/datum/charflaw/hemophage, /datum/charflaw/silverweakness)
	subclass_stats = list(//+9
		STATKEY_SPD = 3,
		STATKEY_WIL = 3,
		STATKEY_PER = 2,
		STATKEY_STR = -1
	)
	subclass_skills = list(
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN, //Should rely on the seizing garrote to properly subdue foes.
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/climbing = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/medicine = SKILL_LEVEL_JOURNEYMAN, //Ensures that captured individuals are less likely to die, if subdued with harsher force.
		/datum/skill/misc/sneaking = SKILL_LEVEL_MASTER,
		/datum/skill/misc/stealing = SKILL_LEVEL_MASTER,
		/datum/skill/misc/lockpicking = SKILL_LEVEL_MASTER,
		/datum/skill/misc/tracking = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/crossbows = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/firearms = SKILL_LEVEL_EXPERT,
	)
	subclass_stashed_items = list(
		"《普赛顿圣典》" = /obj/item/book/rogue/bibble/psy
	)

/datum/outfit/job/roguetown/confessor
	job_bitflag = BITFLAG_HOLY_WARRIOR

/datum/outfit/job/roguetown/confessor/pre_equip(mob/living/carbon/human/H, visualsOnly)
	..()
	add_verb(H, /mob/living/carbon/human/proc/faith_test)
	add_verb(H, /mob/living/carbon/human/proc/torture_victim)
	if(H.mind)
		var/stats = list("我脚步迅捷（+1 速度 +1 意志）", "我比他人更强壮（+1 力量 +1 感知）") // Both add up to +9
		var/stat_choice = input(H, "普赛顿将你塑造成了什么？", "这便是普赛顿将我塑成的模样。") as anything in stats
		switch(stat_choice)
			if("我脚步迅捷（+1 速度 +1 意志）")
			//does nothing. these stats are already given by default
			if("我比他人更强壮（+1 力量 +1 感知）")
				H.change_stat(STATKEY_STR, 1)
				H.change_stat(STATKEY_PER, 1)
				H.change_stat(STATKEY_WIL, -1)
				H.change_stat(STATKEY_SPD, -1)
		var/weapons = list("Psydonic Rapier", "Psydonic Shortsword", "Psydonic Tomahawk", "Psydonic Cudgel", "Psydonic Flanged Mace", "Psydonic Dagger")
		var/weapon_choice = input_translation_choice(H, "选择你的武器。", "执起普赛顿的兵刃", weapons)
		switch(weapon_choice)
			if("Psydonic Rapier")
				l_hand = /obj/item/rogueweapon/sword/rapier/psy
				r_hand = /obj/item/rogueweapon/scabbard/sword
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
			if("Psydonic Shortsword")
				l_hand = /obj/item/rogueweapon/sword/short/psy
				r_hand = /obj/item/rogueweapon/scabbard/sword
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_EXPERT, TRUE)
			if("Psydonic Tomahawk")
				l_hand = /obj/item/rogueweapon/stoneaxe/handaxe/psy
				H.adjust_skillrank_up_to(/datum/skill/combat/axes, SKILL_LEVEL_EXPERT, TRUE)
			if("Psydonic Cudgel")
				l_hand = /obj/item/rogueweapon/mace/cudgel/psy
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_EXPERT, TRUE)
			if("Psydonic Flanged Mace")
				l_hand = /obj/item/rogueweapon/mace/cudgel/flanged/psy
				H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_EXPERT, TRUE)
			if("Psydonic Dagger")
				l_hand = /obj/item/rogueweapon/huntingknife/idagger/silver/psydagger
				r_hand = /obj/item/rogueweapon/scabbard/sheath
				H.adjust_skillrank_up_to(/datum/skill/combat/knives, SKILL_LEVEL_EXPERT, TRUE)
		var/quivers = list("Bolts - Steel-Tipped", "Sunderbolts - Silver-Tipped, Halved Damage", "Pyrobolts - Incendiary-Tipped, Minimal Damage")
		var/bolt_choice = input_translation_choice(H, "选择你的弩矢。", "领受普赛顿的箭矢", quivers)
		switch(bolt_choice)
			if("Bolts - Steel-Tipped")
				beltl = /obj/item/quiver/bolts
			if("Sunderbolts - Silver-Tipped, Halved Damage")
				beltl = /obj/item/quiver/holybolts
			if("Pyrobolts - Incendiary-Tipped, Minimal Damage")
				beltl = /obj/item/quiver/pyrobolts
	head = /obj/item/clothing/head/roguetown/roguehood/psydon/confessor
	armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/confessor
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/inq
	backl = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/slurbow
	cloak = /obj/item/storage/backpack/rogue/satchel/beltpack
	wrists = /obj/item/clothing/wrists/roguetown/bracers/sheathed
	gloves = /obj/item/clothing/gloves/roguetown/otavan/psygloves
	neck = /obj/item/clothing/neck/roguetown/gorget
	backr = /obj/item/storage/backpack/rogue/satchel/otavan
	belt = /obj/item/storage/belt/rogue/leather/knifebelt/black/psydon
	beltr = /obj/item/storage/belt/rogue/pouch/coins/mid
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan
	shoes = /obj/item/clothing/shoes/roguetown/boots/psydonboots
	mask = /obj/item/clothing/mask/rogue/facemask/steel/confessor
	id = /obj/item/clothing/ring/signet/silver/inqscomm
	backpack_contents = list(
		/obj/item/roguekey/inquisition = 1,
		/obj/item/rope/inqarticles/inquirycord = 1,
		/obj/item/lockpickring/mundane = 1,
		/obj/item/clothing/head/inqarticles/blackbag = 1,
		/obj/item/inqarticles/garrote = 1,
		/obj/item/grapplinghook = 1,
		/obj/item/paper/inqslip/arrival/ortho = 1,
		/obj/item/inqhound = 1,
		/obj/item/inqscanner = 1,
		/obj/item/clothing/neck/roguetown/psicross/silver = 1,
		/obj/item/rogueweapon/huntingknife/idagger/steel/parrying = 1, //Most of their weapon choices give them, admittedly, dogshit parry defense. I think they deserve this.
		)

	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_WEAK, devotion_limit = CLERIC_REQ_1)	//Capped to T2 miracles.
