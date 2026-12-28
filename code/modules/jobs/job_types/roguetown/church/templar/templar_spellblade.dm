/datum/advclass/templar/noc_spellblade
	name = "诺克派战法师"
	tutorial = "你是一名诺克派战法师——神圣教会的虔诚信徒。其他圣堂武士披上受祝的重甲、研习教士的教诲，而你选择了另一条道路：兼具受祝之刃与魔法的驾驭者，你是一名战法师，导师之神意志的化身。你立下了神圣誓约，要守护教会与其侍僧。你要提醒世人：夜空布满星辰，而恐惧不过是一柄被知识磨钝的刀刃。"
	outfit = /datum/outfit/job/roguetown/templar/noc_spellblade
	category_tags = list(CTAG_TEMPLAR)
	allowed_patrons = list(/datum/patron/divine/noc)
	maximum_possible_slots = 2
	subclass_languages = list(/datum/language/grenzelhoftian)
	traits_applied = list(TRAIT_MEDIUMARMOR, TRAIT_ARCYNE, TRAIT_UNCONVERTIBLE)
	subclass_stats = list(
		STATKEY_STR = 1,
		STATKEY_INT = 1,
		STATKEY_PER = 1,
		STATKEY_CON = 1,
		STATKEY_WIL = 2,
	)
	subclass_mage_aspects = list("mastery" = FALSE, "major" = 0, "minor" = 0, "utilities" = 8)
	subclass_skills = list(
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/shields = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/arcane = SKILL_LEVEL_APPRENTICE,
		/datum/skill/magic/holy = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
	)

/datum/outfit/job/roguetown/templar/noc_spellblade
	var/tmp/subclass_selected = null

/datum/outfit/job/roguetown/templar/noc_spellblade/Topic(href, href_list)
	if(href_list["subclass"])
		subclass_selected = href_list["subclass"]
		return TRUE
	return ..()

/datum/outfit/job/roguetown/templar/noc_spellblade/pre_equip(mob/living/carbon/human/H)
	..()
	cloak = /obj/item/clothing/cloak/tabard/crusader/noc
	armor = /obj/item/clothing/suit/roguetown/armor/plate/half/fluted/holysee
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy
	wrists = /obj/item/clothing/wrists/roguetown/bracers/jackchain
	gloves = /obj/item/clothing/gloves/roguetown/chain
	neck = /obj/item/clothing/neck/roguetown/chaincoif
	pants = /obj/item/clothing/under/roguetown/chainlegs
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/black
	backr = /obj/item/rogueweapon/shield/heater
	backl = /obj/item/storage/backpack/rogue/satchel
	beltl = /obj/item/clothing/neck/roguetown/psicross/noc
	beltr = /obj/item/rogueweapon/scabbard/sword
	id = /obj/item/clothing/ring/silver
	backpack_contents = list(
		/obj/item/storage/belt/rogue/pouch/coins/mid = 1,
		/obj/item/ritechalk = 1,
		/obj/item/rope/chain = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/storage/keyring/churchie = 1,
		/obj/item/rogueweapon/spellbook = 1
	)

	H.cmode_music = 'sound/music/cmode/church/combat_reckoning.ogg'

	to_chat(H, span_warning("你已掌握束缚武器。记得束缚你的武器，这样才能使用你的能力并积攒奥术动量。"))

	subclass_selected = null
	var/selection_html = get_spellblade_chant_html(src, H, "noccite", /obj/item/rogueweapon/sword/sabre/nockhopesh::name)
	H << browse(selection_html, "window=spellblade_chant;size=1100x900")
	onclose(H, "spellblade_chant", src)

	var/open_time = world.time
	while(!subclass_selected && world.time - open_time < 5 MINUTES)
		stoplag(1)
	H << browse(null, "window=spellblade_chant")

	if(!subclass_selected)
		subclass_selected = "blade"

	var/spellblade_chant_selected = subclass_selected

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

	var/helmets = list(
		"Noc Helmet"            = /obj/item/clothing/head/roguetown/helmet/heavy/nochelm,
		"Snouted Noc Helmet"    = /obj/item/clothing/head/roguetown/helmet/heavy/nochelm/snouted
	)
	var/helmchoice = input_armor_loadout_display(H, helmets, "选择你的头盔。", "苍白之光的映照")
	head = helmets[helmchoice]
	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_MINOR, devotion_limit = CLERIC_REQ_2)	//Capped to T2

/datum/outfit/job/roguetown/templar/noc_spellblade/choose_loadout(mob/living/carbon/human/H)
	. = ..()
	// this is jank but i don't want to save it on the job because i resent how this system is laid out already
	var/datum/status_effect/buff/arcyne_momentum/momentum = H.has_status_effect(/datum/status_effect/buff/arcyne_momentum)
	var/spellblade_chant_selected = momentum?.chant

	var/obj/item/rogueweapon/granted_weapon = null
	switch(spellblade_chant_selected)
		if("blade")
			var/list/weapons = list("Moonlight Khopesh", "Moonlight Kriegmesser", "Longsword", "Rapier", "Sabre", "Steel Arming Sword", "Steel Greatsword", "Steel Dagger", "Twilight Fang")
			var/weapon_choice = input_church_loadout_display(H, weapons, "选择你的武器。", "执兵而起")
			switch(weapon_choice)
				if("Moonlight Khopesh")
					granted_weapon = new /obj/item/rogueweapon/sword/sabre/nockhopesh(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Moonlight Kriegmesser")
					granted_weapon = new /obj/item/rogueweapon/sword/long/kriegmesser/noc(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Longsword")
					granted_weapon = new /obj/item/rogueweapon/sword/long/church(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Rapier")
					granted_weapon = new /obj/item/rogueweapon/sword/rapier(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Sabre")
					granted_weapon = new /obj/item/rogueweapon/sword/sabre(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Steel Arming Sword")
					granted_weapon = new /obj/item/rogueweapon/sword(H)
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/sword(H), SLOT_BELT_R, TRUE)
				if("Steel Greatsword")
					granted_weapon = new /obj/item/rogueweapon/greatsword(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
				if("Steel Dagger")
					granted_weapon = new /obj/item/rogueweapon/huntingknife/idagger/steel(H)
				if("Twilight Fang")
					granted_weapon = new /obj/item/rogueweapon/huntingknife/idagger/steel/noc_twilight(H)
		if("phalangite")
			var/polearm_weapons = list("Halberd", "Bardiche", "Moonlight Spear", "Dory", "Naginata")
			var/polearm_choice = input_church_loadout_display(H, polearm_weapons, "选择你的武器。", "执兵而起")
			switch(polearm_choice)
				if("Halberd")
					granted_weapon = new /obj/item/rogueweapon/halberd(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
				if("Bardiche")
					granted_weapon = new /obj/item/rogueweapon/halberd/bardiche(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
				if("Moonlight Spear")
					granted_weapon = new /obj/item/rogueweapon/spear/boar/noc(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
				if("Dory")
					granted_weapon = new /obj/item/rogueweapon/spear/spellblade(H)
				if("Naginata")
					granted_weapon = new /obj/item/rogueweapon/spear/naginata(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
			// 自定义修改：统一在下方发放长柄武器，避免同一件武器重复占用双手。
		if("macebearer")
			var/mace_weapons = list("Mace", "Steel Warhammer", "Grand Mace", "Battle Axe", "Steel Greataxe")
			var/mace_choice = input_church_loadout_display(H, mace_weapons, "选择你的武器。", "执兵而起")
			switch(mace_choice)
				if("Mace")
					granted_weapon = new /obj/item/rogueweapon/mace/steel/holyseemace(H)
				if("Steel Warhammer")
					granted_weapon = new /obj/item/rogueweapon/mace/warhammer/steel(H)
				if("Grand Mace")
					granted_weapon = new /obj/item/rogueweapon/mace/goden/steel(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
				if("Battle Axe")
					granted_weapon = new /obj/item/rogueweapon/stoneaxe/battle/holyseeaxe(H)
				if("Steel Greataxe")
					granted_weapon = new /obj/item/rogueweapon/greataxe/steel(H)
					qdel(H.get_item_by_slot(SLOT_BACK_R))
					H.equip_to_slot_or_del(new /obj/item/rogueweapon/scabbard/gwstrap(H), SLOT_BACK_R, TRUE)
	if(granted_weapon)
		H.put_in_hands(granted_weapon)
		H.adjust_skillrank_up_to(granted_weapon.associated_skill, SKILL_LEVEL_EXPERT, TRUE)
