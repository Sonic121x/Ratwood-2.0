//The Arbiter. The Unassuming Chaplain. The Charming Reverend. The Secretly Jacked Minister.
//A full set of miracles, but not a fully-blown Absolver. You'll be able to hold your own if one is missing.
//Meant to appear as an honest bureaucrat, and not a zealous witch-hunter or a platebeast psychopath.
//Deceiving Meekness and Intellectual. Combat-Capable, although you truly shine when you "inspire" your orthodoxists. With money. Because you're obscenely rich.
/datum/advclass/puritan/arbiter
	name = "裁决官"
	tutorial = "你是位谦逊而受人敬重的战斗祭司。圣维克马尔修会训练你忍受最严酷的环境，让祂的圣言传到远方。\
	有的同袍结伴传教，有的独自云游。修会经费充裕，你们也善于交际，但多数裁决官习惯独行。\
	你选择进入奥塔万使馆担任文官。你要从内部找出腐败的根源，让这场动荡为奥塔万教廷所用。"
	outfit = /datum/outfit/job/roguetown/puritan/arbiter
	subclass_languages = list(/datum/language/otavan)
	cmode_music = 'sound/music/combat_arbiter.ogg'
	category_tags = list(CTAG_PURITAN)
	pure_heart = TRUE
	traits_applied = list(
		TRAIT_STEELHEARTED,
		TRAIT_CRITICAL_RESISTANCE, //Light armor exclusive, they need this.
		TRAIT_SILVER_BLESSED,
		TRAIT_ZOMBIE_IMMUNE,
		TRAIT_INQUISITION,
		TRAIT_PURITAN,
		TRAIT_OUTLANDER,
		TRAIT_RITUALIST, //Mostly fluff, but made to deconvert people.
		TRAIT_DECEIVING_MEEKNESS, //guarded virtue to prevent others from seeing through your friendly facade
		TRAIT_INTELLECTUAL, //To assess your foes
		TRAIT_IGNOREDAMAGESLOWDOWN,
		TRAIT_NOBLE,
		)//Their faith is their shield. They don't need "armor" or "dodging".
	subclass_stats = list(
		STATKEY_CON = 3,
		STATKEY_WIL = 3,
		STATKEY_STR = 1,
		STATKEY_INT = 3,
		STATKEY_PER = 1
	)
	subclass_skills = list(
		/datum/skill/magic/holy = SKILL_LEVEL_MASTER,
		/datum/skill/misc/tracking = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/climbing = SKILL_LEVEL_MASTER,
		/datum/skill/misc/athletics = SKILL_LEVEL_MASTER, //Sleeper build
		/datum/skill/misc/swimming = SKILL_LEVEL_MASTER, //The peak of athleticism
		/datum/skill/combat/knives = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/crossbows = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/wrestling = SKILL_LEVEL_MASTER, //The Prelate gets master wrestling, why can't you?
		/datum/skill/combat/unarmed = SKILL_LEVEL_EXPERT, //I KICK ASS FOR THE LORD
		/datum/skill/misc/reading = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/medicine = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/sewing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/craft/cooking = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/crafting = SKILL_LEVEL_JOURNEYMAN,
	)
	subclass_stashed_items = list(
		"沉甸甸的《普赛顿圣典》" = /obj/item/rogueweapon/mace/cudgel/psyble,
		"猎犬" = /obj/item/inqhound,
		"嗅探器" = /obj/item/inqscanner,
	)

/datum/advclass/puritan/arbiter/post_equip(mob/living/carbon/human/H)
	. = ..()
	var/prev_real_name = H.real_name
	var/prev_name = H.name
	var/title = "牧师"
	switch(H.pronouns)
		if(SHE_HER)
			title = "女士"
		if(SHE_HER_M)
			title = "女士"
		if(HE_HIM)
			title = "阁下"
		if(HE_HIM_F)
			title = "阁下"
	H.real_name = "[title] [prev_real_name]"
	H.name = "[title] [prev_name]"

//Inconspicuous outfit - this is intentional.
/datum/outfit/job/roguetown/puritan/arbiter/pre_equip(mob/living/carbon/human/H)
	..()
	has_loadout = TRUE
	add_verb(H, /mob/living/carbon/human/proc/faith_test)
	add_verb(H, /mob/living/carbon/human/proc/torture_victim)
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
	armor = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/arbiter
	belt = /obj/item/storage/belt/rogue/leather/double
	neck = /obj/item/clothing/neck/roguetown/psicross/silver
	shoes = /obj/item/clothing/shoes/roguetown/boots/otavan/inqboots
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan
	backr = /obj/item/storage/backpack/rogue/satchel/otavan
	beltl = /obj/item/flashlight/flare/torch/lantern
	mask = /obj/item/clothing/mask/rogue/facemask/steel/maille/fluted
	head = /obj/item/clothing/head/roguetown/helmet/blacksteel/psythorns
	wrists = /obj/item/clothing/wrists/roguetown/bracers/arbiter
	gloves = /obj/item/clothing/gloves/roguetown/otavan/psygloves
	id = /obj/item/clothing/ring/signet/silver/inqscomm
	backpack_contents = list(
		/obj/item/storage/keyring/puritan = 1,
		/obj/item/rogueweapon/huntingknife/idagger/silver/psydagger,
		/obj/item/storage/belt/rogue/pouch/coins/veryrich = 1,
		/obj/item/paper/inqslip/arrival/inq = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/scomstone = 1,
		)

	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T4, passive_gain = CLERIC_REGEN_MINOR, start_maxed = TRUE)	//Minor regen, starts maxed out.
	if(H.mind)//The entire spread of greater miracles, barring the lux bolt. For obvious reasons.
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/psydonic_retribution)//Rebuke, but blood cost and worse.
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/psydonic_inspire)//CtA, but blood cost and... kind of worse.
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/psydonic_inviolability)//A shield against the undead.
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/psydonic_sacrosanctity)//To get your blood back, m'lord.
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/psydon/enduring_blast)

/datum/outfit/job/roguetown/puritan/arbiter/choose_loadout(mob/living/carbon/human/H)
	. = ..()//All of their weapon choices are easily-concealable.
	var/weapons = list("Blessed Psydonic Handmace", "Daybreak (Whip)", "Blessed Psydonic Shortsword", "Blessed Abboteer Gloves")
	var/weapon_choice = input_translation_choice(H, "选择承载你信念的武器。", "以祂之名挥舞兵刃", weapons)
	switch(weapon_choice)
		if("Blessed Psydonic Handmace")
			H.put_in_hands(new /obj/item/rogueweapon/mace/cudgel/psy/preblessed(H), TRUE)
			H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_MASTER, TRUE)
			H.change_stat(STATKEY_STR, 1)
			H.change_stat(STATKEY_PER, 1)
		if("Daybreak (Whip)")
			H.put_in_hands(new /obj/item/rogueweapon/whip/antique/psywhip(H), TRUE)
			H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_MASTER, TRUE)
			H.change_stat(STATKEY_STR, 1)
			H.change_stat(STATKEY_PER, 1)
		if("Blessed Psydonic Shortsword")
			H.put_in_hands(new /obj/item/rogueweapon/sword/short/psy/preblessed(H), TRUE)
			H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_MASTER, TRUE)
			H.change_stat(STATKEY_STR, -1)
			H.change_stat(STATKEY_SPD, 2)
		if("Blessed Abboteer Gloves")
			H.put_in_hands(new /obj/item/clothing/gloves/roguetown/bandages/abboteer(H), TRUE)
			H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_MASTER, TRUE)
			H.change_stat(STATKEY_STR, 1)
			H.change_stat(STATKEY_PER, 1)
			ADD_TRAIT(H, TRAIT_CIVILIZEDBARBARIAN, TRAIT_GENERIC)
	//The whole "Sect" shit was stupid and didn't work. Go pick between money or extra virtues.
	var/sect = list("MIND - Keen Ears & Cicerone", "MATTER - Extra Coinage & Financial Acumen")
	var/sect_choice = input_translation_choice(H, "你打算凭什么行事？", "心智或财富", sect)
	switch(sect_choice)
		if("MIND - Keen Ears & Cicerone")
			ADD_TRAIT(H, TRAIT_KEENEARS, TRAIT_GENERIC)
			ADD_TRAIT(H, TRAIT_CICERONE, TRAIT_GENERIC)
		if("MATTER - Extra Coinage & Financial Acumen")
			H.equip_to_slot_or_del(new /obj/item/storage/belt/rogue/pouch/coins/veryrich, SLOT_BELT_R, TRUE)
			ADD_TRAIT(H, TRAIT_SEEPRICES, TRAIT_GENERIC)
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/appraise/secular)

/*
Arbiter's old items.
The general community consensus were that they were ugly, unsprited, and generally just outdated compared to the rest of the Inquisition's items.
Commenting it out for now, just in case any inhand sprites get drawn.
*/

/*
/obj/item/storage/belt/rogue/leather/arbiter
	name = "织带腰具"
	desc = "一条皮带，搭配若干 奥塔万 风格的织带与小袋。<br>\
	这种样式由早年某位裁决官首创，历经一两百年后，仍被那些有相同需求的人沿用至今。"
	icon_state = "overseerbelt"
	item_state = "overseerbelt"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	w_class = WEIGHT_CLASS_BULKY
	dropshrink = null

/obj/item/clothing/suit/roguetown/armor/gambeson/heavy/inq/arbiter
	name = "裁决官棉甲"
	desc = "一件厚实的衬垫棉甲，足以抵御那些赤手空拳的“无辜者”。\
	它散发着火药与硫磺的刺鼻气味，那正是圣化仪式里常见的味道。"
	icon_state = "overseerjacket"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	sleeved = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	dropshrink = null

/obj/item/clothing/suit/roguetown/armor/plate/scale/inqcoat/arbiter
	name = "裁决官布面甲"
	desc = "一件厚重而加固的布面甲外袍，外覆得体的酒红色织料，内衬银质甲片。\
	没人会对它无动于衷，因为迟早，他们都会认得它。"
	icon_state = "viceseercoat"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	sleeved = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	boobed = TRUE
	is_silver = TRUE
	dropshrink = null

/obj/item/clothing/gloves/roguetown/otavan/psygloves/arbiter
	name = "裁决官手套"
	desc = "厚实沉重的皮革手套，上头缀着醒目的亮色饰带。"
	icon_state = "overseergloves"
	item_state = "overseergloves"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	dropshrink = null

/obj/item/clothing/gloves/roguetown/otavan/psygloves/arbiter/vice
	icon_state = "viceseergloves"
	item_state = "viceseergloves"
	dropshrink = null

/obj/item/clothing/head/roguetown/helmet/arbiter
	name = "裁决官面具"
	desc = "一副标志性的吉尔青铜面具，描绘着祂的面容，正如祂一般悲泣不止。"
	icon_state = "overseermask"
	item_state = "overseermask"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	flags_inv = HIDEFACE
	body_parts_covered = FACE|HEAD|HAIR|EARS|NOSE
	flags_cover = HEADCOVERSEYES|HEADCOVERSMOUTH
	block2add = FOV_BEHIND
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	sewrepair = TRUE
	anvilrepair = /datum/skill/craft/armorsmithing
	smeltresult = /obj/item/ingot/aaslag
	var/active_item = FALSE
	dropshrink = null

/obj/item/clothing/head/roguetown/helmet/arbiter/vice
	desc = "一副极具辨识度的银面具，描绘着祂的面容，正如祂自己那般垂泪。"
	icon_state = "viceseermask"
	item_state = "viceseermask"
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silver
	dropshrink = null

//The intent of the trait was to frighten heretics, if they saw the user with it present.
//Alas...
/obj/item/clothing/head/roguetown/helmet/arbiter/equipped(mob/living/user, slot)
	. = ..()
	if(slot == SLOT_HEAD)
		active_item = TRUE
//		ADD_TRAIT(user, TRAIT_ARBITER, TRAIT_GENERIC)
		to_chat(user, span_red("当这副面具覆上你的脸，一切迟疑的审判都会被豁免。除了异端，又有谁敢质疑你的意志？"))
	return

/obj/item/clothing/head/roguetown/helmet/arbiter/dropped(mob/living/user)
	..()
	if(!active_item)
		return
	active_item = FALSE
//	REMOVE_TRAIT(user, TRAIT_ARBITER, TRAIT_GENERIC)
	to_chat(user, span_red("仿佛骤然清醒过来一般，你开始意识到，自己的举止或许还是该稳当些……"))

/obj/item/clothing/mask/rogue/sack/psy/arbiter
	name = "裁决官兜帽"
	desc = "若还有别的路可走，你本不会遮住自己的脸。你这么做并非毫无缘由。\
	可他们真的会懂吗？当真会吗？"
	icon_state = "overseerhood"
	item_state = "overseerhood"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	flags_inv = HIDEFACE|HIDEHAIR|HIDEFACIALHAIR|HIDEEARS
	body_parts_covered = FACE|EARS|MOUTH|NECK
	slot_flags = ITEM_SLOT_MASK
	sewrepair = TRUE
	dropshrink = null

/obj/item/clothing/under/roguetown/heavy_leather_pants/arbiter
	name = "厚长裤"
	desc = "一条厚实、颜色洗得发灰的长裤。"
	icon_state = "overseerpants"
	item_state = "overseerpants"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	sleeved = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	dropshrink = null

/obj/item/clothing/suit/roguetown/shirt/undershirt/arbiter
	icon_state = "overseershirt"
	icon = 'icons/roguetown/clothing/special/overseer/overseer.dmi'
	mob_overlay_icon = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	sleeved = 'icons/roguetown/clothing/special/overseer/onmob/overseer.dmi'
	color = null
	dropshrink = null
*/
