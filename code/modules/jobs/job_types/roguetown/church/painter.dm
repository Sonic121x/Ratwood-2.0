/datum/job/roguetown/painter
	title = "Painter"; display_title = "绘梦师"
	tutorial = "你以梦为画，是能窥见异象的先知。凝视阿比索尔的梦泉，领受过去、现在与未来的宏大异象。望入深海之父幽秘的梦境，再拿你的预言去烦扰旁人吧。"
	flag = PAINTER
	department_flag = DREAMERS
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	allowed_ages = ALL_AGES_LIST
	allowed_patrons = list(/datum/patron/divine/abyssor)
	quirk_restrictions = list(/datum/quirk/noble)
	allowed_races = ACCEPTED_RACES
	outfit = /datum/outfit/job/roguetown/monk
	display_order = JDO_PAINTER
	give_bank_account = TRUE
	min_pq = 1
	max_pq = null
	round_contrib_points = 3
	quest_claim_barred = TRUE

	job_traits = list(TRAIT_WATERBREATHING, TRAIT_RITUALIST, TRAIT_VOTARY)

	advclass_cat_rolls = list(CTAG_PAINTER = 2)
	job_subclasses = list(
		/datum/advclass/voice,
	)

// Compared to acolyte, trades utility skills for ever so slightly more stats, combat skills and equipment. T3.
// Basically the world's worst leader just to not pump church's combat capabilities too much.
/datum/advclass/voice
	name = "沧海之声"
	tutorial = "你以梦为画，是阿比索尔擢升的先知，统领着梦者教团。你的权柄自成一系，梦者无须听命于任何教会。也许你能在此地招揽几位虔诚的阿比索尔信徒。"
	outfit = /datum/outfit/job/roguetown/voice
	category_tags = list(CTAG_PAINTER)
	// Not sold on them having civ barb, but parrying without is hell.
	traits_applied = list(TRAIT_CIVILIZEDBARBARIAN, TRAIT_STEELHEARTED, TRAIT_BLEED_PAINT)
	maximum_possible_slots = 1
	subclass_stats = list(
		STATKEY_STR = -1,
		STATKEY_CON = 2,
		STATKEY_WIL = 3,
		STATKEY_PER = 2,
		STATKEY_SPD = 1
	)
	subclass_skills = list(
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/staves = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/labor/fishing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/holy = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/carpentry = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_APPRENTICE // fish fillet drying
	)
	subclass_languages = list(/datum/language/abyssal)

/datum/outfit/job/roguetown/voice/pre_equip(mob/living/carbon/human/H)
	..()
	id = /obj/item/clothing/ring/gold
	gloves = /obj/item/clothing/gloves/roguetown/bandages/weighted
	neck = /obj/item/clothing/neck/roguetown/psicross/abyssor/g
	cloak = /obj/item/clothing/suit/roguetown/shirt/robe/abyssor_leader
	head = /obj/item/clothing/head/roguetown/helmet/heavy/abyssor_painter
	wrists = /obj/item/clothing/wrists/roguetown/bracers/cloth/monk
	shirt = /obj/item/clothing/suit/roguetown/shirt/tunic/black
	armor = /obj/item/clothing/suit/roguetown/shirt/robe/monk/holy
	pants = /obj/item/clothing/under/roguetown/trou/leather
	belt = /obj/item/storage/belt/rogue/leather/rope/upgraded
	beltl = /obj/item/storage/belt/rogue/pouch/coins/mid
	beltr = /obj/item/storage/backpack/rogue/satchel/short
	shoes = /obj/item/clothing/shoes/roguetown/boots/footwraps/padded
	backpack_contents = list(
		/obj/item/ritechalk = 1,
		/obj/item/storage/keyring/painterleader
		)
	H.cmode_music = 'sound/music/combat_holy.ogg' //on-par w/ monks
	ADD_TRAIT(H, TRAIT_INK_AFFINITY, ROUNDSTART_TRAIT)
	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T4, passive_gain = CLERIC_REGEN_MINOR, devotion_limit = CLERIC_REQ_4)
	var/weapons = list("Discipline - Unarmed","Knuckledusters","Sylveric Trident")
	var/weapon_choice = input_translation_choice(H, "选择你的武器。", "执兵而起", weapons)
	switch(weapon_choice)
		if("Discipline - Unarmed")
			r_hand = /obj/item/clothing/gloves/roguetown/bandages/pugilist
		if("Knuckledusters")
			r_hand = /obj/item/clothing/gloves/roguetown/knuckles
		if("Sylveric Trident")
			r_hand = /obj/item/rogueweapon/spear/dreamscape_trident
			backr = /obj/item/rogueweapon/scabbard/gwstrap
			H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_EXPERT, TRUE)
			if(H.mind)
				// Basically bind weapon for dream items. Works on the trident.
				H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/dream_bind)
	var/brushes = list("Offensive Brush", "Healing Brush")
	var/brush_choice = input_translation_choice(H, "选择你的仪式画笔。", "奉持信仰", brushes)
	switch(brush_choice)
		if("Offensive Brush")
			l_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint
		if("Healing Brush")
			l_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal

/datum/job/roguetown/dreamer_herald
	title = "Inkbearer"; display_title = "执墨者"
	tutorial = "你是潜心修习绘梦之道的阿比索尔侍僧。你在梦者中最为勤学，能施展威力最强的奇迹。详录你的异象，传达重大的启示，筹备最隆重的仪式。"
	flag = DREAMHERALD
	department_flag = DREAMERS
	faction = "Station"
	total_positions = 4
	spawn_positions = 4
	allowed_races = ACCEPTED_RACES
	allowed_patrons = list(/datum/patron/divine/abyssor)
	allowed_sexes = list(MALE, FEMALE)
	outfit = /datum/outfit/job/roguetown/monk
	display_order = JDO_DREAMHERALD
	give_bank_account = TRUE
	min_pq = 1
	max_pq = null
	round_contrib_points = 5
	quirk_restrictions = list(/datum/quirk/noble)
	job_traits = list(TRAIT_RITUALIST, TRAIT_HOMESTEAD_EXPERT)
	advclass_cat_rolls = list(CTAG_DREAMHERALD = 2)
	job_subclasses = list(/datum/advclass/herald)

/datum/advclass/herald
	name = "执墨者"
	tutorial = "你是潜心修习绘梦之道的阿比索尔侍僧。你在教团中最为勤学，能施展威力最强的奇迹。详录异象，传达重大的启示……还有，为最隆重的仪式干尽杂活。"
	outfit = /datum/outfit/job/roguetown/herald
	category_tags = list(CTAG_DREAMHERALD)
	allowed_patrons = list(/datum/patron/divine/abyssor)
	traits_applied = list(TRAIT_WATERBREATHING, TRAIT_BLEED_PAINT)
	maximum_possible_slots = 4
	subclass_stats = list(
		STATKEY_INT = 2,
		STATKEY_WIL = 2,
		STATKEY_SPD = 1,
		STATKEY_PER = 2,
		// Nice day to go fishing, eh?
		STATKEY_LCK = 1,
		STATKEY_STR = -1,
	)
	subclass_skills = list(
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/staves = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/cooking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/labor/fishing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/labor/farming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/magic/holy = SKILL_LEVEL_MASTER,
		/datum/skill/misc/athletics = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/carpentry = SKILL_LEVEL_NOVICE
	)
	subclass_languages = list(/datum/language/abyssal)

/datum/outfit/job/roguetown/herald/pre_equip(mob/living/carbon/human/H)
	..()
	H.adjust_blindness(-3)
	id = /obj/item/clothing/ring/gold
	belt = /obj/item/storage/belt/rogue/leather/rope/upgraded
	beltr = /obj/item/storage/belt/rogue/pouch/coins/mid
	backl = /obj/item/storage/backpack/rogue/satchel
	shirt = /obj/item/clothing/suit/roguetown/shirt/robe/monk/holy
	shoes = /obj/item/clothing/shoes/roguetown/sandals
	pants = /obj/item/clothing/under/roguetown/trou/leather
	neck = /obj/item/clothing/neck/roguetown/psicross/abyssor
	armor = /obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter_sea
	head = /obj/item/clothing/head/roguetown/roguehood/abyssor_painter
	r_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint_heal
	backpack_contents = list(
		/obj/item/ritechalk = 1,
		/obj/item/storage/keyring/painter
		)
	H.cmode_music = 'sound/music/cmode/church/combat_acolyte.ogg'
	if(H.mind)
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/projectile/divineblast)
	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	ADD_TRAIT(H, TRAIT_INK_AFFINITY, ROUNDSTART_TRAIT)
	C.grant_miracles(H, cleric_tier = CLERIC_T4, passive_gain = CLERIC_REGEN_MAJOR, start_maxed = TRUE)

/datum/job/roguetown/dreamer_maris
	title = "Maris"; display_title = "海卫"
	tutorial = "你是潜心修习绘梦之道的阿比索尔哨卫。身为梦者的守护者，你要保护同伴免遭梦魇魔侵害。"
	flag = DREAMMARIS
	department_flag = DREAMERS
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	allowed_races = ACCEPTED_RACES
	allowed_patrons = list(/datum/patron/divine/abyssor)
	allowed_sexes = list(MALE, FEMALE)
	outfit = /datum/outfit/job/roguetown/templar
	display_order = JDO_DREAMMARIS
	give_bank_account = TRUE
	min_pq = 1
	max_pq = null
	round_contrib_points = 2
	quirk_restrictions = list(/datum/quirk/noble)
	job_traits = list(TRAIT_RITUALIST, TRAIT_STEELHEARTED)
	advclass_cat_rolls = list(CTAG_DREAMMARIS = 2)
	job_subclasses = list(/datum/advclass/templar/maris)

// Templar monk equivalent
// Identical stats/traitswise, but no access to templar unarmed gear and an unambiguously worse miracleset for combat. One slot. Their role is to guard the squishy painters and they can't do that if they have arms like wet noodles.
/datum/advclass/templar/maris
	name = "海卫"
	tutorial = "你是潜心修习绘梦之道的阿比索尔哨卫。身为教团的守护者，你要保护同伴免遭梦魇魔侵害。"
	extra_context = "可以选择潮汐之誓（速度 +2，闪避专家）或深海之誓（力量 +2，血稠）。"
	outfit = /datum/outfit/job/roguetown/templar/maris
	allowed_patrons = list(/datum/patron/divine/abyssor)
	traits_applied = list(TRAIT_WATERBREATHING, TRAIT_CIVILIZEDBARBARIAN)
	category_tags = list(CTAG_DREAMMARIS)
	maximum_possible_slots = 2
	subclass_stats = list(
		STATKEY_STR = 1,
		STATKEY_CON = 1,
		STATKEY_WIL = 2
	)
	subclass_skills = list(
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/staves = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/labor/fishing = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/swimming = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/holy = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/carpentry = SKILL_LEVEL_NOVICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_APPRENTICE, // fish fillet drying
	)
	subclass_languages = list(/datum/language/abyssal)

/datum/outfit/job/roguetown/templar/maris/pre_equip(mob/living/carbon/human/H)
	..()
	id = /obj/item/clothing/ring/silver
	gloves = /obj/item/clothing/gloves/roguetown/bandages/weighted
	backl = /obj/item/storage/backpack/rogue/satchel
	mask = /obj/item/clothing/head/roguetown/roguehood/abyssor_painter
	neck = /obj/item/clothing/neck/roguetown/psicross/abyssor
	cloak = /obj/item/clothing/suit/roguetown/shirt/robe/abyssor_painter_sea
	head = /obj/item/clothing/head/roguetown/headband/monk
	wrists = /obj/item/clothing/wrists/roguetown/bracers/cloth/monk
	shirt = /obj/item/clothing/suit/roguetown/shirt/robe/monk/holy
	armor = /obj/item/clothing/suit/roguetown/armor/leather/studded/cuirbouilli
	pants = /obj/item/clothing/under/roguetown/trou/leather
	belt = /obj/item/storage/belt/rogue/leather/rope/upgraded
	beltl = /obj/item/storage/belt/rogue/pouch/coins/mid
	beltr = /obj/item/storage/keyring/painter
	shoes = /obj/item/clothing/shoes/roguetown/boots/footwraps/padded
	backpack_contents = list(
		/obj/item/ritechalk = 1,
		/obj/item/rogueweapon/huntingknife/paint
		)
	H.cmode_music = 'sound/music/combat_holy.ogg' //on-par w/ monks
	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	ADD_TRAIT(H, TRAIT_INK_AFFINITY, ROUNDSTART_TRAIT)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_MINOR, devotion_limit = CLERIC_REQ_2)
	if(H.mind)
		var/maris_vows = list("Vow of the Tide | +2SPD, Dodge Expert","Vow of the Depths | +2STR, Blood Resistance")
		var/vow_choice = input_translation_choice(H, "选择你的誓言。", "聆听梦者", maris_vows, null, TRUE)
		switch(vow_choice)
			if("Vow of the Tide | +2SPD, Dodge Expert")
				H.change_stat(STATKEY_SPD, 2)
				ADD_TRAIT(H, TRAIT_DODGEEXPERT, TRAIT_GENERIC)
			if("Vow of the Depths | +2STR, Blood Resistance")
				H.change_stat(STATKEY_STR, 2)
				ADD_TRAIT(H, TRAIT_BLOOD_RESISTANCE, TRAIT_GENERIC)
	var/weapons = list("Discipline - Unarmed","Knuckledusters","Paintbrush")
	var/weapon_choice = input_translation_choice(H, "选择你的武器。", "执兵而起", weapons, null, TRUE)
	switch(weapon_choice)
		if("Discipline - Unarmed")
			H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_MASTER, TRUE)
			H.put_in_hands(new /obj/item/clothing/gloves/roguetown/bandages/pugilist(H))
		if("Knuckledusters")
			H.put_in_hands(new /obj/item/clothing/gloves/roguetown/knuckles(H))
		if("Paintbrush")
			r_hand = /obj/item/rogueweapon/woodstaff/quarterstaff/steel/paint
