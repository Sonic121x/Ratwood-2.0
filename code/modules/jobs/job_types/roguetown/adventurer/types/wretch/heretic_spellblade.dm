// Heretic Spellblade — wretch spellblade variant open to Noc and Zizo.
// Medium armor + T1 caster (healing/profane) instead of dodge expert.
// Your miracle is MEANT to suck - your main ability is having
// Medium armor + better stats than regular Slade + Spellblade abilities
// And lesser heal is a bonus on top
// Keep it thematically consistent - Only Patron lock Noc / Zizo
// Don't let any other patrons have it
/datum/advclass/wretch/heretic_spellblade
	name = "异端战法师"
	tutorial = "你因非正统的信仰被打上异端烙印，转而钻研一门战斗法师固有的古老技艺。你将守护神的恩赐与武艺修行融为一体，把自己锻造成前所未有的战士兼法师。与其他战法师不同，你懂得如何将这股可怖的力量与护甲并用。教会称你为异端，死灵法师骂你蠢货，黑橡只看见离经叛道。随他们去。一刀又一刀，你终将在这个世界上刻下自己的印记。"
	allowed_sexes = list(MALE, FEMALE)
	outfit = /datum/outfit/job/roguetown/wretch/heretic_spellblade
	maximum_possible_slots = 2 // Team rocket!!!
	class_select_category = CLASS_CAT_MAGE
	category_tags = list(CTAG_WRETCH)
	traits_applied = list(TRAIT_MEDIUMARMOR, TRAIT_ARCYNE)
	subclass_stats = list(
		STATKEY_STR = 1,
		STATKEY_INT = 1, // Weighted 7. But a very nice statblock
		STATKEY_PER = 1,
		STATKEY_CON = 1,
		STATKEY_WIL = 2, // With 2 Wil they should not be struggling
	)
	subclass_mage_aspects = list("mastery" = FALSE, "major" = 0, "minor" = 0, "utilities" = 8) // Mama Zizo said you get 2 more points on Utility!!!
	subclass_skills = list(
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/arcane = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
		/datum/skill/magic/holy = SKILL_LEVEL_NOVICE, // Welcome to bad holy skills scaling
	)
	subclass_stashed_items = list(
		"Armor Plates" = /obj/item/repair_kit/metal,
	)

/datum/outfit/job/roguetown/wretch/heretic_spellblade
	var/tmp/eastern = FALSE // alt outfit for naginata + discretion
	var/tmp/subclass_selected = null

// Catch the UI button click to set the chosen stance
/datum/outfit/job/roguetown/wretch/heretic_spellblade/Topic(href, href_list)
	if(href_list["subclass"])
		subclass_selected = href_list["subclass"]
		return TRUE
	return ..()

/datum/outfit/job/roguetown/wretch/heretic_spellblade/pre_equip(mob/living/carbon/human/H)
	..()
	head = /obj/item/clothing/head/roguetown/roguehood
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	pants = /obj/item/clothing/under/roguetown/trou/leather
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	gloves = /obj/item/clothing/gloves/roguetown/chain
	belt = /obj/item/storage/belt/rogue/leather
	neck = /obj/item/clothing/neck/roguetown/chaincoif
	backl = /obj/item/storage/backpack/rogue/satchel
	beltl = /obj/item/storage/belt/rogue/pouch/coins/poor
	wrists = /obj/item/clothing/wrists/roguetown/bracers/iron
	backpack_contents = list(/obj/item/flashlight/flare/torch = 1,
		/obj/item/reagent_containers/glass/bottle/alchemical/healthpot = 1,
		/obj/item/chalk = 1,
		/obj/item/rogueweapon/spellbook = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
	)

	to_chat(H, span_warning("你已掌握束缚武器。记得束缚你的武器，这样才能使用你的能力并积攒奥术动量。"))

	// Determine faction and patron-specific weapon for chant display
	var/chant_faction = "zizite"
	var/extra_blade_weapon
	if(istype(H.patron, /datum/patron/inhumen/zizo))
		extra_blade_weapon = /obj/item/rogueweapon/sword/long/zizo/threaded::name
	else if(istype(H.patron, /datum/patron/divine/noc))
		chant_faction = "noccite"

	// Trigger the UI window and wait for the player to select a stance
	subclass_selected = null
	var/selection_html = get_spellblade_chant_html(src, H, chant_faction, extra_blade_weapon)
	H << browse(selection_html, "window=spellblade_chant;size=1100x900")
	onclose(H, "spellblade_chant", src)

	var/open_time = world.time
	while(!subclass_selected && world.time - open_time < 5 MINUTES)
		stoplag(1)
	H << browse(null, "window=spellblade_chant")

	if(!subclass_selected)
		subclass_selected = "blade" // Default if they go AFK

	var/spellblade_chant_selected = subclass_selected

	// Apply Arcyne Momentum buff and assign subclass abilities
	var/datum/status_effect/buff/arcyne_momentum/momentum = H.apply_status_effect(/datum/status_effect/buff/arcyne_momentum)
	if(momentum)
		momentum.chant = spellblade_chant_selected

	if(H.mind)
		switch(spellblade_chant_selected)
			if("blade")
				H.mind.AddSpell(new /datum/action/cooldown/spell/caedo)
				H.mind.AddSpell(new /datum/action/cooldown/spell/air_strike)
				H.mind.AddSpell(new /datum/action/cooldown/spell/leyline_anchor)
				H.mind.AddSpell(new /datum/action/cooldown/spell/blade_storm)
			if("phalangite")
				H.mind.AddSpell(new /datum/action/cooldown/spell/azurean_phalanx)
				H.mind.AddSpell(new /datum/action/cooldown/spell/projectile/azurean_pilum)
				H.mind.AddSpell(new /datum/action/cooldown/spell/advance)
				H.mind.AddSpell(new /datum/action/cooldown/spell/gate_of_reckoning)
			if("macebearer")
				H.mind.AddSpell(new /datum/action/cooldown/spell/telegraphed_strike/spellblade/shatter)
				H.mind.AddSpell(new /datum/action/cooldown/spell/telegraphed_strike/spellblade/tremor)
				H.mind.AddSpell(new /datum/action/cooldown/spell/charge)
				H.mind.AddSpell(new /datum/action/cooldown/spell/cataclysm)

		H.mind.AddSpell(new /datum/action/cooldown/spell/recall_weapon)
		H.mind.AddSpell(new /datum/action/cooldown/spell/empower_weapon)
		H.mind.AddSpell(new /datum/action/cooldown/spell/bind_weapon)
		H.mind.AddSpell(new /datum/action/cooldown/spell/mending)

	// used to handle skill assignment automatically
	var/obj/item/rogueweapon/granted_weapon = null
	backr = /obj/item/rogueweapon/shield/heater
	switch(spellblade_chant_selected)
		if("blade")
			var/list/weapons = list("Kriegmesser", "Longsword", "Rapier", "Sabre", "Steel Arming Sword", "Steel Greatsword", "Steel Dagger")
			// Inject patron-specific weapon
			if(istype(H.patron, /datum/patron/inhumen/zizo))
				weapons.Insert(1, "Avantyne-Threaded Longsword")
			var/weapon_choice = input_church_loadout_display(H, weapons, "选择你的武器。", "执兵而起", heretic = TRUE)
			beltr = /obj/item/rogueweapon/scabbard/sword
			switch(weapon_choice)
				if("Avantyne-Threaded Longsword")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword/long/zizo/threaded
				if("Kriegmesser")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword/long/kriegmesser
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if("Longsword")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword/long
				if("Rapier")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword/rapier
				if("Sabre")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword/sabre
				if("Steel Arming Sword")
					r_hand = granted_weapon = /obj/item/rogueweapon/sword
				if("Steel Greatsword")
					r_hand = granted_weapon = /obj/item/rogueweapon/greatsword
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if("Steel Dagger")
					beltr = granted_weapon = /obj/item/rogueweapon/huntingknife/idagger/steel
		if("phalangite")
			var/polearm_weapons = list("Halberd", "Bardiche", "Boar Spear", "Dory", "Naginata", "Avantyne Billhook")
			var/polearm_choice = input_church_loadout_display(H, polearm_weapons, "选择你的武器。", "执兵而起", heretic = TRUE)
			backr = /obj/item/rogueweapon/scabbard/gwstrap
			switch(polearm_choice)
				if("Halberd")
					r_hand = granted_weapon = /obj/item/rogueweapon/halberd
				if("Bardiche")
					r_hand = granted_weapon = /obj/item/rogueweapon/halberd/bardiche
				if("Boar Spear")
					r_hand = granted_weapon = /obj/item/rogueweapon/spear/boar
				if("Dory")
					r_hand = granted_weapon = /obj/item/rogueweapon/spear/spellblade
					backr = /obj/item/rogueweapon/shield/heater
				if("Naginata")
					r_hand = granted_weapon = /obj/item/rogueweapon/spear/naginata
					eastern = TRUE
				if("Avantyne Billhook")
					r_hand = granted_weapon = /obj/item/rogueweapon/spear/billhook/zizo
		if("macebearer")
			var/mace_weapons = list("Steel Mace", "Steel Warhammer", "Grand Mace", "Battle Axe", "Steel Greataxe")
			var/mace_choice = input_church_loadout_display(H, mace_weapons, "选择你的武器。", "执兵而起", heretic = TRUE)
			switch(mace_choice)
				if("Steel Mace")
					r_hand = granted_weapon = /obj/item/rogueweapon/mace/steel
				if("Steel Warhammer")
					r_hand = granted_weapon = /obj/item/rogueweapon/mace/warhammer/steel
				if("Grand Mace")
					r_hand = granted_weapon = /obj/item/rogueweapon/mace/goden/steel
					backr = /obj/item/rogueweapon/scabbard/gwstrap
				if("Battle Axe")
					r_hand = granted_weapon = /obj/item/rogueweapon/stoneaxe/battle
				if("Steel Greataxe")
					r_hand = granted_weapon = /obj/item/rogueweapon/greataxe/steel
					backr = /obj/item/rogueweapon/scabbard/gwstrap
	if(granted_weapon)
		H.adjust_skillrank_up_to(granted_weapon::associated_skill, SKILL_LEVEL_EXPERT, TRUE)

	// Armor choice: Discretion (light, like adventurer) vs Progress (medium armor set with helmet)
	var/armor_style = list("Discretion (Spellblade Disguise)", "Confrontation (Medium Armor)")
	var/armor_choice = input_church_loadout_display(H, armor_style, "选择你的军备理念。", "光明自会照透", heretic = TRUE)
	switch(armor_choice)
		if("Discretion (Spellblade Disguise)")
			head = /obj/item/clothing/head/roguetown/roguehood
			if(eastern)
				armor = /obj/item/clothing/suit/roguetown/armor/basiceast
			else
				armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat
		if("Confrontation (Medium Armor)")
			armor = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk
			shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
			pants = /obj/item/clothing/under/roguetown/chainlegs
			shoes = /obj/item/clothing/shoes/roguetown/boots/armor/iron

			var/helmets = list(
				"Pigface Bascinet"      = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface,
				"Guard Helmet"          = /obj/item/clothing/head/roguetown/helmet/heavy/guard,
				"Bucket Helmet"         = /obj/item/clothing/head/roguetown/helmet/heavy/bucket,
				"Knight Helmet"         = /obj/item/clothing/head/roguetown/helmet/heavy/knight,
				"Armet"                 = /obj/item/clothing/head/roguetown/helmet/heavy/knight/armet,
				"Snouted Armet"         = /obj/item/clothing/head/roguetown/helmet/heavy/knight/armet/snouted,
				"Visored Sallet"        = /obj/item/clothing/head/roguetown/helmet/sallet/visored,
				"Snouted Visored Sallet"= /obj/item/clothing/head/roguetown/helmet/sallet/visored/snouted,
				"Klappvisier Bascinet"  = /obj/item/clothing/head/roguetown/helmet/bascinet/etruscan,
				"Hounskull Bascinet"    = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/hounskull,
				"Slitted Kettle"        = /obj/item/clothing/head/roguetown/helmet/heavy/knight/skettle,
				"Volfskulle Bascinet"   = /obj/item/clothing/head/roguetown/helmet/heavy/volfplate,
				"None"
			)
			if(istype(H.patron, /datum/patron/inhumen/zizo))
				helmets["Avantyne-Threaded Barbute"] = /obj/item/clothing/head/roguetown/helmet/heavy/barbute/visor/avantyne
			var/helmchoice = input_armor_loadout_display(H, helmets, "选择你的头盔。", "光明自会照透")
			if(helmchoice != "None")
				head = helmets[helmchoice]

	// Patron-specific bonuses
	H.cmode_music = 'sound/music/combat_heretic.ogg'
	switch(H.patron?.type)
		if(/datum/patron/inhumen/zizo)
			H.grant_language(/datum/language/undead)
			ADD_TRAIT(H, TRAIT_GRAVEROBBER, TRAIT_GENERIC)
			H.equip_to_slot_or_del(new /obj/item/book/rogue/bibble/zizo,SLOT_IN_BACKPACK, TRUE)
			H.equip_to_slot_or_del(new /obj/item/clothing/neck/roguetown/psicross/inhumen, SLOT_RING, TRUE)
		if(/datum/patron/divine/noc)
			H.equip_to_slot_or_del(new /obj/item/clothing/neck/roguetown/psicross/noc(H), SLOT_RING, TRUE)

	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T1, passive_gain = CLERIC_REGEN_MINOR, devotion_limit = CLERIC_REQ_1, start_maxed = TRUE)
	//Minor regen, T1 only. Cannot progress beyond that (hah). Mostly for self healing.
	wretch_select_bounty(H)
