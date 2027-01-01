//The Martyr is a WEAPON of the Church.
//There is no hopium to be had.
//You subsist off faith.
//You LYVE for the faith.
//You'll die for it, too.
/datum/job/roguetown/martyr
	title = "Martyr"
	department_flag = CHURCHMEN
	faction = "Station"
	tutorial = "教廷从最虔诚的信徒中亲自挑选殉道者，命他们在主教麾下效力。教廷将珍藏的圣物赐予他们，用以守护教会。他们须以身作则，以仁慈与恩德点燃人们的希望，对不信十神者则绝不留情。谁若一时莽撞，偏离正道，庇佑你们的诸神便会亲自降罚。切莫轻看你的职责。殉道者在诸神面前立下誓言，纵然结局惨烈，也要践誓到底。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_NO_CONSTRUCT
	allowed_patrons = ALL_DIVINE_PATRONS
	outfit = /datum/outfit/job/roguetown/martyr
	min_pq = 7 //10 Cus it's a Martyr of the Ten. Get it.
	max_pq = null
	round_contrib_points = 4
	total_positions = 1
	spawn_positions = 1
	display_order = JDO_MARTYR
	social_rank = SOCIAL_RANK_NOBLE
	give_bank_account = TRUE

	cmode_music = 'sound/music/combat_martyrsafe.ogg'
	job_traits = list(
		TRAIT_HEAVYARMOR,
		TRAIT_STEELHEARTED,
		TRAIT_SILVER_BLESSED,
		TRAIT_EMPATH,
		TRAIT_MEDICINE_EXPERT,
		TRAIT_DUALWIELDER,
		TRAIT_VOTARY,
		TRAIT_CONVICTION,
	)

	//No undeath-adjacent virtues for a role that can sacrifice itself. The Ten like their sacrifices 'pure'.
	//They get those traits during sword activation, anyway.
	//Dual wielder is there to stand-in for ambidextrous in case they activate their sword in their off-hand.
	virtue_restrictions = list(/datum/virtue/combat/rotcured, /datum/virtue/utility/deadened,
	/datum/virtue/utility/deathless, /datum/virtue/combat/dualwielder, /datum/virtue/heretic/zchurch_keyholder)
	quirk_restrictions = list(/datum/quirk/noble, /datum/quirk/hunted)

	advclass_cat_rolls = list(CTAG_MARTYR = 2)
	job_subclasses = list(
		/datum/advclass/martyr
	)

/datum/advclass/martyr
	name = "殉道者"
	tutorial = "祈祷。信念。意志。 \
	从入教的那一刻起，直到你被指派为主教的侍卫，这些词始终被人一遍遍灌进你的脑海。 \
	你的灵魂上烙着洗不掉的猩红印记。你是教廷的兵刃，仅此而已。 \
	守护主教。圣地寸土不让。为十神而死。"
	outfit = /datum/outfit/job/roguetown/martyr/basic
	subclass_languages = list(/datum/language/grenzelhoftian)
	category_tags = list(CTAG_MARTYR)
	subclass_stats = list(
		STATKEY_CON = 3,
		STATKEY_WIL = 3,
		STATKEY_STR = 2,
		STATKEY_PER = 1,
		STATKEY_INT = 1
	)
	subclass_skills = list(
	//No, they don't get any miracles. Their miracle is being able to use their weapon at all.
		/datum/skill/combat/swords = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/axes = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/polearms = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/maces = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/tracking = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/medicine = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/shields = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/cooking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_NOVICE,
	)
	pure_heart = TRUE
	subclass_stashed_items = list(
		"The Verses and Acts of the Ten" = /obj/item/book/rogue/bibble,
	)
	extra_context = "该职业允许玩家在出生时选择一项独特恩赐，以获取稀有特质。"

/datum/outfit/job/roguetown/martyr
	job_bitflag = BITFLAG_HOLY_WARRIOR
	has_loadout = TRUE//For their boons.

/datum/outfit/job/roguetown/martyr/basic/pre_equip(mob/living/carbon/human/H)
	..()
	H.adjust_blindness(-3)
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor/holysee
	belt = /obj/item/storage/belt/rogue/leather/plaquegold
	beltr = /obj/item/storage/keyring/priest
	beltl = /obj/item/storage/belt/rogue/pouch/coins/rich
	r_hand = /obj/item/rogueweapon/scabbard/gwstrap
	backr = /obj/item/storage/backpack/rogue/satchel
	backl = /obj/item/rogueweapon/shield/tower/holysee
	gloves = /obj/item/clothing/gloves/roguetown/plate/holysee
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	neck = /obj/item/clothing/neck/roguetown/bevor
	armor = /obj/item/clothing/suit/roguetown/armor/plate/full/holysee
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
	pants = /obj/item/clothing/under/roguetown/platelegs/holysee
	cloak = /obj/item/clothing/cloak/holysee
	id = /obj/item/clothing/neck/roguetown/psicross/silver/undivided
	head = /obj/item/clothing/head/roguetown/helmet/heavy/holysee
	backpack_contents = list(
		/obj/item/rogueweapon/huntingknife/idagger/silver = 1,
		/obj/item/mini_flagpole/church,
		)
	H.dna.species.soundpack_m = new /datum/voicepack/male/knight()
	if(H.mind)
		var/helmets = list("Holy Silver Bascinet","Holy Silver Armet", "Holy Silver Barbute")
		var/helmets_choice = input_church_loadout_display(H, helmets, "选择你的头盔。", "拿起武器")
		H.set_blindness(0)
		switch(helmets_choice)
			if("Holy Silver Bascinet")
				head = /obj/item/clothing/head/roguetown/helmet/heavy/holysee
			if("Holy Silver Armet")
				head = /obj/item/clothing/head/roguetown/helmet/heavy/holysee/alt
			if("Holy Silver Barbute")
				head = /obj/item/clothing/head/roguetown/helmet/heavy/holyseebarbute
				
	if(H.mind)
		var/obj/effect/proc_holder/spell/targeted/martyr_select_weapon/sel = new
		var/obj/effect/proc_holder/spell/invoked/martyr_summon_weapon/sum = new

		sel.summon_weapon = sum
		sum.weapon_select = sel

		H.AddSpell(sel)
		H.AddSpell(sum)

/datum/outfit/job/roguetown/martyr/basic/choose_loadout(mob/living/carbon/human/H)
	. = ..()
	var/boons = list("坚忍", "不屈", "空壳")
	var/boon_choice = input(H,"选择你的恩赐。", "领受圣座赐礼") as anything in boons
	switch(boon_choice)
//Generic boons.
		if("坚忍")//Hard dismemberment. Pair with ult for funny results.
			ADD_TRAIT(H, TRAIT_HARDDISMEMBER, TRAIT_GENERIC)
		if("不屈")//Battle ready, which provides energy over time and you can remain in combat mode.
			ADD_TRAIT(H, TRAIT_BREADY, TRAIT_GENERIC)
		if("空壳")//Magic isn't real.
			ADD_TRAIT(H, TRAIT_ANTIMAGIC, TRAIT_GENERIC)//While you're immune to it...
			ADD_TRAIT(H, TRAIT_COUNTERCOUNTERSPELL, TRAIT_GENERIC)//Because it's funny.
//Patron boons. LATER.
