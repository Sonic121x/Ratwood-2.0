/datum/outfit/job/roguetown/manorguard/specialist
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine/light/retinue
	head = /obj/item/clothing/head/roguetown/helmet/kettle
	neck = /obj/item/clothing/neck/roguetown/gorget
	wrists = /obj/item/clothing/wrists/roguetown/splintarms
	gloves = /obj/item/clothing/gloves/roguetown/plate/iron
	pants = /obj/item/clothing/under/roguetown/splintlegs
	backl = /obj/item/storage/backpack/rogue/satchel
	backr = null
	var/mail_training = TRUE
	var/desert_uniform = FALSE
	var/dagger_sheath = /obj/item/rogueweapon/scabbard/sheath/guard_dagger
	var/obj/item/shield_type = /obj/item/rogueweapon/shield/iron

/datum/outfit/job/roguetown/manorguard/specialist/pre_equip(mob/living/carbon/human/H)
	..()
	add_verb(H, /mob/proc/haltyell)
	backpack_contents = list(
		/obj/item/storage/keyring/guardcastle = 1,
		/obj/item/reagent_containers/glass/bottle/rogue/healthpot = 1,
	)
	H.set_blindness(0)
	if(desert_uniform)
		dagger_sheath = /obj/item/rogueweapon/scabbard/sheath/guard_dagger/kukri
	select_kit(H)
	// equipme applies subclass traits after outfit selection.
	if(mail_training && !(TRAIT_MEDIUMARMOR in H.dna.species.banned_traits))
		ADD_TRAIT(H, TRAIT_MEDIUMARMOR, ADVENTURER_TRAIT)
	var/trained = HAS_TRAIT(H, TRAIT_MEDIUMARMOR)
	if(desert_uniform)
		equip_desert_uniform(trained)
	if(armor)
		if(trained)
			choose_armor(H)
		choose_helmet(H)

/datum/outfit/job/roguetown/manorguard/specialist/proc/select_kit(mob/living/carbon/human/H)
	return

// The menu and the granted rank use the same weapon definition.
/datum/outfit/job/roguetown/manorguard/specialist/proc/choose_arms(mob/living/carbon/human/H, list/weapons, rank, allow_vow = FALSE)
	var/list/labels = list()
	for(var/obj/item/weapon as anything in weapons)
		var/datum/skill/skill = initial(weapon.associated_skill)
		var/kit = initial(weapon.name)
		if(weapons[weapon])
			kit += "与[weapons[weapon]]"
		labels[weapon] = "[kit]（[initial(skill.name)]·[SSskills.level_names_plain[rank]]）"
	if(allow_vow)
		weapons += "vow"
		labels["vow"] = "戒武誓约（摔跤与徒手·大师，拳斗专家、血稠、坚忍，力量+1、体质+1、速度-1）"
	var/obj/item/selected = input_translation_choice(H, "选择你的武器。", "整备武装", weapons, labels, TRUE) || weapons[1]
	if(selected == "vow")
		return null
	H.adjust_skillrank_up_to(initial(selected.associated_skill), rank, TRUE)
	return selected

/datum/outfit/job/roguetown/manorguard/specialist/proc/choose_armor(mob/living/carbon/human/H)
	var/list/armors = desert_uniform ? list("耶尼切里锁子甲", "巨颚兽鳞甲大衣") : list("轻型板甲衣套装", "鳞甲套装")
	var/armor_choice = input(H, "选择你的护甲。", "穿上护甲") as anything in armors
	if(armor_choice == "巨颚兽鳞甲大衣")
		armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/zyb
	else if(armor_choice == "鳞甲套装")
		armor = /obj/item/clothing/suit/roguetown/armor/plate/scale
		shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/iron

/datum/outfit/job/roguetown/manorguard/specialist/proc/choose_helmet(mob/living/carbon/human/H)
	var/list/helmets
	if(desert_uniform)
		helmets = list(
			"Janissary" = /obj/item/clothing/head/roguetown/helmet/janissaryhelm,
			"Zybantine" = /obj/item/clothing/head/roguetown/helmet/sallet/zyb,
			"None",
		)
	else
		helmets = list(
			"Kettle Helmet" = /obj/item/clothing/head/roguetown/helmet/kettle,
			"Simple Helmet" = /obj/item/clothing/head/roguetown/helmet,
			"Bascinet Helmet" = /obj/item/clothing/head/roguetown/helmet/bascinet,
			"Sallet Helmet" = /obj/item/clothing/head/roguetown/helmet/sallet,
			"Winged Helmet" = /obj/item/clothing/head/roguetown/helmet/winged,
			"Skull Cap" = /obj/item/clothing/head/roguetown/helmet/skullcap,
			"Iron Aventailed Bascinet" = /obj/item/clothing/head/roguetown/helmet/bascinet/iron/aventail,
			"None",
		)
	var/helmet = input_armor_loadout_display(H, helmets, "选择你的头盔。", "戴上头盔")
	if(helmet)
		head = helmets[helmet]

/datum/outfit/job/roguetown/manorguard/specialist/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	..()
	if(visualsOnly || !H.client || !H.hud_used)
		return
	H.hud_used.hidden_inventory_update()

// The Janissary job grants mail training before subclass selection.
/datum/outfit/job/roguetown/manorguard/specialist/proc/forgo_mail(mob/living/carbon/human/H)
	mail_training = FALSE
	REMOVE_TRAIT(H, TRAIT_MEDIUMARMOR, JOB_TRAIT)

/obj/item/rogueweapon/scabbard/sheath/guard_dagger
	var/blade_type = /obj/item/rogueweapon/huntingknife/idagger/steel

/obj/item/rogueweapon/scabbard/sheath/guard_dagger/Initialize(mapload)
	. = ..()
	if(!hol_comp.sheathed)
		hol_comp.sheathed = new blade_type(src)
		update_icon()
