//These guys get miracles AND a set of pre-learned spells AND anti-magic.
//They don't need much else. They're stupid powerful.
//Do not numberfuck them if you can help it. I beg you.
/datum/advclass/sojourner
	name = "旅居者"
	tutorial = "失去故土的 纳莱迪 学者被送往 格里莫里亚 各地寻找意义。他们最终在 奥塔瓦 找到了答案， \
	在那片神圣殿堂之中，他们磨砺天赋，也淬炼自己原本掌握的学识。追随审判官的你如今只有一个目标。 \
	向世人证明，那场沦亡并非毫无意义。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_ALL_KINDS
	outfit = /datum/outfit/job/roguetown/sojourner
	subclass_languages = list(/datum/language/otavan, /datum/language/celestial)//You're still Naledi. A learned one, atop that.
	cmode_music = 'sound/music/psydonite.ogg'
	category_tags = list(CTAG_INQUISITION)
	pure_heart = TRUE
	subclass_social_rank = SOCIAL_RANK_MINOR_NOBLE
	traits_applied = list(
		TRAIT_ARCYNE,
		TRAIT_ALCHEMY_EXPERT,
		TRAIT_NALEDI,
		TRAIT_MAGEDEXTERITY, //THEY NEED THIS MORE THAN ANY OTHER MAGE IN THE GAME. 
	)
	subclass_stats = list(// This does not follow the typical 8 stat setup. Do not increase this.
		STATKEY_INT = 3,
		STATKEY_PER = 2,
		STATKEY_STR = -1,
		STATKEY_SPD = -1,
	)
	virtue_restrictions = list(/datum/virtue/thinblood)
	vice_restrictions = list(/datum/charflaw/hemophage, /datum/charflaw/silverweakness)
	subclass_skills = list(
		/datum/skill/misc/reading = SKILL_LEVEL_MASTER,
		/datum/skill/magic/holy = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/magic/arcane = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/craft/alchemy = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/climbing = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/misc/athletics = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/polearms = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/medicine = SKILL_LEVEL_NOVICE,
	)
	subclass_stashed_items = list(
		"《普赛顿圣典》" = /obj/item/book/rogue/bibble/psy
	)
	extra_context = "此分支拥有多种独特法术，包括一种奥术屏障。\
	只要屏障持续生效，使用者便能免疫魔法，同时仍可施法。"
	subclass_mage_aspects = list("mastery" = FALSE, "major" = 0, "minor" = 1, "utilities" = 4, "ward" = FALSE, "allowed_minors" = list(/datum/magic_aspect/lesser_augmentation),"post_aspect_spells" = list(/datum/action/cooldown/spell/projectile/frost_bolt, /datum/action/cooldown/spell/projectile/rimecast, /datum/action/cooldown/spell/arrow_ward, /datum/action/cooldown/spell/bestow_ward, /datum/action/cooldown/spell/verglas, /datum/action/cooldown/spell/silence_field,/datum/action/cooldown/spell/conjure_arcyne_ward/barrier))

/datum/outfit/job/roguetown/sojourner
	job_bitflag = BITFLAG_HOLY_WARRIOR

/datum/outfit/job/roguetown/sojourner/pre_equip(mob/living/carbon/human/H, visualsOnly)
	..()
//So it's first.
	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_WEAK, devotion_limit = CLERIC_REQ_1)	//Capped to T2 miracles.
//Now we do the spells. If this turns out to be absurd, we tone it back. Simple as. But with poor stats and skills...
//For context, Heirophant gets 25 total, with 6 of those being liquid free spellpoints.

	head = /obj/item/clothing/head/roguetown/roguehood/sojourner
	mask = /obj/item/clothing/mask/rogue/lordmask/naledi/sojourner
	wrists = /obj/item/clothing/wrists/roguetown/bracers/cloth/naledi
	neck = /obj/item/clothing/neck/roguetown/psicross/silver/sojourner
	id = /obj/item/clothing/ring/signet/silver/inqscomm/g
	r_hand = /obj/item/rogueweapon/woodstaff/implement/greater/sojourner//A very questionable spear. No pen. Middling CDR on cast.
	shoes = /obj/item/clothing/shoes/roguetown/boots/psydonboots
	gloves = /obj/item/clothing/gloves/roguetown/otavan/psygloves
	armor = /obj/item/clothing/armor/leather/jacket/leathercoat/duelcoat
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/inq
	backl = /obj/item/storage/backpack/rogue/satchel/otavan
	backr = /obj/item/rogueweapon/scabbard/gwstrap
	belt = /obj/item/storage/belt/rogue/leather/rope/dark
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/otavan
	beltl = /obj/item/storage/belt/rogue/pouch/coins/mid
	cloak = /obj/item/clothing/cloak/psydontabard/alt
	backpack_contents = list(/obj/item/roguekey/inquisition = 1,
	/obj/item/paper/inqslip/arrival/ortho = 1,
	/obj/item/rogueweapon/spellbook = 1)
