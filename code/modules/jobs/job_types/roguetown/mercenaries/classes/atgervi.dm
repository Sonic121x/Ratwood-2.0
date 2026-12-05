/datum/advclass/mercenary/atgervi
	name = "Atgervi Varangian"
	tutorial = "你是铁锤堡高地的一名瓦兰吉安战士。你们以行商兼习武闻名，强壮而耐得住艰苦。兹班图的苏丹们曾争相招募你们，正是看中了外乡士兵能置身宫廷纷争之外。"
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_HAMMERHOLD
	outfit = /datum/outfit/job/roguetown/mercenary/atgervi
	subclass_languages = list(/datum/language/hammerholdian)
	cmode_music = 'sound/music/combat_vagarian.ogg'
	class_select_category = CLASS_CAT_HAMMERHOLD
	category_tags = list(CTAG_MERCENARY)
	traits_applied = list(TRAIT_MEDIUMARMOR)
	subclass_stats = list(
		STATKEY_WIL = 3,
		STATKEY_CON = 3,
		STATKEY_STR = 2,
		STATKEY_PER = 1,
		STATKEY_SPD = -1
	)
	subclass_skills = list(
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/axes = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/bows = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_JOURNEYMAN,
		/datum/skill/combat/unarmed = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/swords = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/shields = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/polearms = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/maces = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/knives = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/reading = SKILL_LEVEL_NOVICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/magic/holy = SKILL_LEVEL_APPRENTICE,
	)

/datum/outfit/job/roguetown/mercenary/atgervi
	allowed_patrons = ALL_ATGERVI_PATRONS //Subvariant of the 'ALL_INHUMEN_PATRONS' tag, with Abyssor and Dendor as situational additions. Do not add any more to this, no matter what.


/datum/outfit/job/roguetown/mercenary/atgervi/pre_equip(mob/living/carbon/human/H)
	..()
	to_chat(H, span_warning("你是铁锤堡高地的一名瓦兰吉安战士。你们以行商兼习武闻名，强壮而耐得住艰苦。兹班图的苏丹们曾争相招募你们，正是看中了外乡士兵能置身宫廷纷争之外。"))
	if(H.mind?.current)
		H.mind.current.faction += "[H.name]_faction"
	head = /obj/item/clothing/head/roguetown/helmet/bascinet/atgervi
	gloves = /obj/item/clothing/gloves/roguetown/angle/atgervi
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/atgervi
	armor = /obj/item/clothing/suit/roguetown/armor/brigandine/hammerhold
	cloak = /obj/item/clothing/cloak/volfmantle/shoulderpad/leather
	pants = /obj/item/clothing/under/roguetown/trou/leather/atgervi
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi
	backr = /obj/item/rogueweapon/shield/atgervi
	backl = /obj/item/storage/backpack/rogue/satchel/black
	beltr = /obj/item/rogueweapon/stoneaxe/woodcut/steel/atgervi
	belt = /obj/item/storage/belt/rogue/leather/hammerhold_sash
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle //They didn't have neck protection before.
	beltl = /obj/item/storage/belt/rogue/pouch/coins/poor

	switch(H.patron?.type)
		if(/datum/patron/inhumen/zizo)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/pagan
		if(/datum/patron/inhumen/graggar)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/graggar/pagan
		if(/datum/patron/inhumen/matthios)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/pagan
		if(/datum/patron/inhumen/baotha)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/baotha/pagan
		if(/datum/patron/divine/abyssor)
			id = /obj/item/clothing/neck/roguetown/psicross/abyssor/pagan
		if(/datum/patron/divine/dendor)
			id = /obj/item/clothing/neck/roguetown/psicross/dendor/pagan
		else
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/pagan/special //Failsafe. Gives a specially-fluffed version of Zizo's talisman, which can be reinterpreted as needed.

	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_WEAK, devotion_limit = CLERIC_REQ_2, start_maxed = TRUE)

	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1
		)
	H.merctype = 1

/datum/advclass/mercenary/atgervi/shaman
	name = "Atgervi Shaman"
	tutorial = "你是北境空原菲亚尔的萨满。你们作战凶悍，借仪式中的搏杀与兽神沟通，空口祈祷可没有这般效力。"
	outfit = /datum/outfit/job/roguetown/mercenary/atgervishaman
	subclass_languages = list(/datum/language/hammerholdian)
	cmode_music = 'sound/music/combat_shaman2.ogg'
	allowed_races = ALL_BUT_BLOODLESS
	traits_applied = list(TRAIT_STRONGBITE, TRAIT_CIVILIZEDBARBARIAN, TRAIT_BLOOD_RESISTANCE, TRAIT_NOPAINSTUN)
	subclass_stats = list(
		STATKEY_STR = 3,
		STATKEY_CON = 2,
		STATKEY_WIL = 1,
		STATKEY_SPD = 1,
		STATKEY_INT = -1,
		STATKEY_PER = -1
	)
	subclass_skills = list(
		/datum/skill/misc/swimming = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/climbing = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/sneaking = SKILL_LEVEL_APPRENTICE,
		/datum/skill/combat/wrestling = SKILL_LEVEL_EXPERT,
		/datum/skill/combat/unarmed = SKILL_LEVEL_EXPERT,
		/datum/skill/misc/reading = SKILL_LEVEL_APPRENTICE,
		/datum/skill/misc/athletics = SKILL_LEVEL_EXPERT,
		/datum/skill/craft/tanning = SKILL_LEVEL_APPRENTICE,
		/datum/skill/magic/holy = SKILL_LEVEL_JOURNEYMAN,
	)

/datum/outfit/job/roguetown/mercenary/atgervi_shaman
	allowed_patrons = ALL_ATGERVI_PATRONS //Variant of the 'ALL_INHUMEN_PATRONS' tag, with Abyssor and Dendor as situational additions. Do not add any more to this, no matter what.

/datum/outfit/job/roguetown/mercenary/atgervishaman/pre_equip(mob/living/carbon/human/H)
	..()
	H.set_blindness(0)
	to_chat(H, span_warning("你是北境空原菲亚尔的萨满。你们作战凶悍，借仪式中的搏杀与兽神沟通，空口祈祷可没有这般效力。"))
	if(H.mind?.current)
		H.mind.current.faction += "[H.name]_faction"
	H.dna.species.soundpack_m = new /datum/voicepack/male/warrior()

	head = /obj/item/clothing/head/roguetown/helmet/leather/shaman_hood
	armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/atgervi
	shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt
	pants = /obj/item/clothing/under/roguetown/trou/leather/atgervi
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi
	backr = /obj/item/storage/backpack/rogue/satchel/black
	belt = /obj/item/storage/belt/rogue/leather/hammerhold_sash
	neck = /obj/item/storage/belt/rogue/pouch/coins/poor
	beltl = /obj/item/flashlight/flare/torch
	
	var/unarmed = list("利爪", "纯粹徒手")
	var/unarmed_choice = input(H,"选择你的仪式武器。", "敬奉先祖。") as anything in unarmed
	switch(unarmed_choice)
		if("利爪")//dual claws
			ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
			gloves = /obj/item/clothing/gloves/roguetown/angle/hammerholdfur
			r_hand = /obj/item/rogueweapon/handclaw/hammerhold
			l_hand = /obj/item/rogueweapon/handclaw/hammerhold
		if("纯粹徒手")//very good but unlike other pure unarmed subclasses, they dont get rage nor master unarmed since they're miraclists
			H.change_stat(STATKEY_INT, 1)//no malus for pure unarmed
			H.change_stat(STATKEY_PER, 1)
			ADD_TRAIT(H, TRAIT_IGNOREDAMAGESLOWDOWN, TRAIT_GENERIC)
			ADD_TRAIT(H, TRAIT_WEAPONLESS, TRAIT_GENERIC)
			gloves = /obj/item/clothing/gloves/roguetown/plate/atgervi

	var/techniques = list("腾空飞踢 - 击退与额外伤害", "锁喉摔 - 体力伤害", "碎颚摔 - 眩晕减益", "头槌 - 易伤减益") // cool wrestling moves
	var/technique_choice = input(H,"选择你的技法。", "将敌人摔出去") as anything in techniques
	switch(technique_choice)
		if("腾空飞踢 - 击退与额外伤害")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/dropkick)
		if("锁喉摔 - 体力伤害")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/chokeslam)
		if("碎颚摔 - 眩晕减益")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/stunner)
		if("头槌 - 易伤减益")
			H.mind.AddSpell(new /obj/effect/proc_holder/spell/invoked/headbutt)

	switch(H.patron?.type)
		if(/datum/patron/inhumen/zizo)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/pagan
		if(/datum/patron/inhumen/graggar)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/graggar/pagan
		if(/datum/patron/inhumen/matthios)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/pagan
		if(/datum/patron/inhumen/baotha)
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/baotha/pagan
		if(/datum/patron/divine/abyssor)
			id = /obj/item/clothing/neck/roguetown/psicross/abyssor/pagan
		if(/datum/patron/divine/dendor)
			id = /obj/item/clothing/neck/roguetown/psicross/dendor/pagan
		else
			id = /obj/item/clothing/neck/roguetown/psicross/inhumen/pagan/special //Failsafe. Gives a specially-fluffed version of Zizo's talisman, which can be reinterpreted as needed.

	var/datum/devotion/C = new /datum/devotion(H, H.patron)
	C.grant_miracles(H, cleric_tier = CLERIC_T2, passive_gain = CLERIC_REGEN_WEAK, devotion_limit = CLERIC_REQ_1, start_maxed = TRUE)	//Capped to T2 miracles.
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/rogueweapon/huntingknife = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/rogueweapon/stoneaxe/hurlbat = 1
		)
	H.merctype = 1

/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/atgervi
	name = "瓦兰吉安锁甲袍"
	desc = "高地佣兵引以为傲的护具，精巧地把锁链与皮革织成一件厚实的防护外袍。"
	icon_state = "atgervi_raider_mail"
	item_state = "atgervi_raider_mail"
	max_integrity = 400
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/atgervi
	name = "萨满外袍"
	desc = "一件覆着毛皮的防护外袍，常由佩戴者亲手缝制。它象征着伊斯卡恩萨满的第二道试炼：敬奉花豹，便是渴求更多。"
	icon_state = "atgervi_shaman_coat"
	item_state = "atgervi_shaman_coat"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/under/roguetown/trou/leather/atgervi
	name = "毛皮裤"
	desc = "厚实的毛皮长裤，专为抵御最刺骨的寒风而制，也能在野兽与人类的牙爪之下提供一层像样的防护。"
	icon_state = "atgervi_pants"
	item_state = "atgervi_pants"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/angle/atgervi
	name = "毛衬皮手套"
	desc = "厚实的衬垫手套，为抵御荒僻高地最严酷的气候与最凶猛的野兽而制。"
	icon_state = "atgervi_raider_gloves"
	item_state = "atgervi_raider_gloves"
	color = "#ffffff"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/gloves/roguetown/plate/atgervi
	name = "兽爪拳甲"
	desc = "一对骇人的覆甲利爪，锻造之法是萨满严守的秘密。四根爪刃象征四大圣兽，饰有他们敬奉与拒斥的神祇符号。"
	icon_state = "atgervi_shaman_gloves"
	item_state = "atergvi_shaman_gloves"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi
	name = "鸮形盔"
	desc = "一顶精心锻造、形如猫头鹰面容的钢盔，并加缀锁链以遮护面部与颈项，抵御连番打击。"
	icon_state = "atgervi_raider"
	item_state = "atgervi_raider"
	flags_inv = HIDEEARS|HIDEFACE|HIDEHAIR|HIDESNOUT
	body_parts_covered = FULL_HEAD|NECK
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/32x48/atgervi.dmi'
	bloody_icon = 'icons/effects/blood64.dmi'
	block2add = null
	worn_x_dimension = 32
	worn_y_dimension = 48
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/head/roguetown/helmet/leather/saiga/atgervi
	name = "驼鹿兜帽"
	desc = "一顶看似朴拙却异常结实的驼鹿皮兜帽，上面带着一对沉重的鹿角。这是伊斯卡恩萨满第四重试炼的奖赏：独自在最终狩猎中杀死狞笑驼鹿，用它的头颅制成兜帽。"
	icon_state = "atgervi_shaman"
	item_state = "atgervi_shaman"
	flags_inv = HIDEEARS|HIDEFACE
	mob_overlay_icon = 'icons/roguetown/clothing/onmob/32x48/atgervi.dmi'
	flags_inv = HIDEEARS
	bloody_icon = 'icons/effects/blood64.dmi'
	worn_x_dimension = 32
	worn_y_dimension = 48
	experimental_inhand = FALSE
	experimental_onhip = FALSE
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi
	name = "阿特格维皮靴"
	desc = "一双结实耐穿的皮靴，既能撑过战斗，也扛得住北地冰寒。"
	icon_state = "atgervi_boots"
	item_state = "atgervi_boots"
	min_cold_protection_temperature = 100
	max_heat_protection_temperature = 800

/obj/item/rogueweapon/shield/atgervi
	name = "鸢盾"
	desc = "一面硕大却轻便的木盾，中央包着钢制凸钉，更便于拨偏来袭的打击。"
	icon_state = "atgervi_shield"
	item_state = "atgervi_shield"
	lefthand_file = 'icons/mob/inhands/weapons/rogue_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/rogue_righthand.dmi'
	force = 15
	throwforce = 10
	dropshrink = 0.8
	coverage = 80
	attacked_sound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	parrysound = list('sound/combat/parry/shield/towershield (1).ogg','sound/combat/parry/shield/towershield (2).ogg','sound/combat/parry/shield/towershield (3).ogg')
	max_integrity = 300
	experimental_inhand = FALSE

/obj/item/rogueweapon/shield/atgervi/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("onback")
				return list("shrink" = 0.6,"sx" = -16,"sy" = -16,"nx" = -16,"ny" = -16,"wx" = -16,"wy" = -16,"ex" = -16,"ey" = -16,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 1,"southabove" = 0,"eastabove" = 0,"westabove" = 0)

/obj/item/rogueweapon/stoneaxe/woodcut/steel/atgervi
	name = "胡须战斧"
	desc = "一柄既可单手也可双手挥使的大斧，斧刃下缘带着夸张的勾形突出，既能撕开血肉，也能残暴地扯裂护甲。"
	icon_state = "atgervi_axe"
	item_state = "atgervi_axe"
	gripped_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/chop/heavy, /datum/intent/axe/bash/battle)
	lefthand_file = 'icons/mob/inhands/weapons/rogue_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/rogue_righthand.dmi'
	wlength = WLENGTH_LONG
	experimental_onhip = TRUE
	wdefense = 5
	max_blade_int = 250
	force = 26
	force_wielded = 33

/obj/item/rogueweapon/stoneaxe/woodcut/steel/atgervi/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -9,"sy" = -8,"nx" = 9,"ny" = -7,"wx" = -7,"wy" = -8,"ex" = 3,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.8,"sx" = 2,"sy" = -8,"nx" = -6,"ny" = -3,"wx" = 3,"wy" = -4,"ex" = 4,"ey" = -3,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -44,"sturn" = 45,"wturn" = 47,"eturn" = 33,"nflip" = 8,"sflip" = 0,"wflip" = 0,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.6,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 180,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 1,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)


///////////////////////////////
// PAGAN-SPECIFIC PSICROSSES //
///////////////////////////////
/// THIS IS BECAUSE GRONN AND HAMMERHOLD SHARE THE SAME TALISMANS - WE WILL KEEP THIS LABELED AS 'PAGAN' TO AVIOD REGIONAL CONFUSION.
/obj/item/clothing/neck/roguetown/psicross/inhumen/pagan
	name = "雕刻护符" //plotting talisman
	desc = "'狩猎，钻研猎物，摸清它的行踪，传承先祖的智慧，让族人与自己变得强大。认识世界，否则便归于消亡。'	</br>	</br>谋略之狼象征进取与求知的美德，使故土面临的阻碍与威胁皆可克服。洞悉野兽与青铜的真理，便能减轻未来的艰辛。但切莫沾染魔法，玩火总会有人被灼伤。"
	icon_state = "paganzizo"

/obj/item/clothing/neck/roguetown/psicross/inhumen/baotha/pagan
	name = "雕刻护符" //relishing talisma
	desc = "'满溢的欲望，无尽的渴求，胜利的荣光，爱人的拥抱。拥抱花豹，否则便忘却你的力量。'	</br>	</br>享乐之豹象征爱与荣耀的美德，无论身在战场还是家园。享受肉欲、美酒与香料，但须警惕过度放纵，那会令人萎靡不振、懒散迟钝。过于安逸便会变得软弱，而这份软弱会让你沦为花豹的美餐。"
	icon_state = "paganbaotha"

/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/pagan
	name = "雕刻护符" //starving talisman
	desc = "'饥饿，毁灭，迫近的霜寒，吾敌之敌。喂饱巨熊，否则便被吞噬。'	</br>	</br>饥饿之熊象征的并非美德，而是不惜一切求得繁盛的必要。贪婪并非罪过，而是美德；唯有如此，才能使故土不再遭受贫穷与饥荒。劫掠、抢夺，夺取他人不愿与你分享的财富，但别忘了，每一个选择都会带来后果。"
	icon_state = "paganmatthios"

/obj/item/clothing/neck/roguetown/psicross/inhumen/graggar/pagan
	name = "雕刻护符" //grinning talisman
	desc = "'战争，搏杀，暴力，胜利的狂喜，受人敬仰的荣耀。击败敌人，否则便与之同赴黄泉。'	</br>	</br>狞笑驼鹿象征力量与支配的美德，使人能熬过故土的凛冽暴雪，也能抵御劫掠同胞的敌人。桀骜不驯，势不可挡，但切莫在狂乱中迷失自我；就连驼鹿也曾被锁链束缚。无故杀害同胞，锁链便会收紧，你的灵魂也将被鹿角贯穿。"
	icon_state = "pagangraggar"

/obj/item/clothing/neck/roguetown/psicross/dendor/pagan
	name = "雕刻护符" //volfskinned talisman
	desc = "'地上的世界，遍布利齿如刀的植物与腐败的尸骸。从丛林到荒漠，就连石头也属于自然。怀着应有的敬意聆听它的呼唤，否则便陷入疯狂。'	</br>	</br>披狼皮者象征自然与节制的美德，教人同世界及其中的灵体和谐共处。摘下一颗杰克莓，便种下一粒种子；猎杀一头野兽，便物尽其用。但务必有所节制：毫无敬意、不知回报地索取，只会为故土招来厄运。然而，若彻底投入原始野性，也会丧失人性——更甚者，会变成自己所猎杀的野兽。"
	icon_state = "pagandendor"

/obj/item/clothing/neck/roguetown/psicross/abyssor/pagan
	name = "雕刻护符" //hadal talisman
	desc = "'深处的混沌，冰冷漆黑的水压与碾碎一切的重负。化作洋流，驾驭波涛。掌好风帆，在风暴中坚守，否则便被卷入永无止境的漂泊。'	</br>	</br>盘旋海怪并不象征美德，而是一位真实的存在：故土海域的守护者，遍身触腕，如其统御的大海一般变幻莫测。接纳人生的无常，便能在最需要时得到好运与垂怜。但切莫因此自暴自弃，否则你也会与其他人一同被卷入深渊。"
	icon_state = "paganabyssor"

/obj/item/clothing/neck/roguetown/psicross/inhumen/pagan/special
	name = "雕刻护符" //familial talisman
	desc = "'过往的回忆，未来的梦想。一尊兽形神物，雕刻着故土之外无人能懂的力量。同胞，愿你航行顺遂。'"

/// Generic version of the matthios pagan necklace that has no examine highlights. Purely for loadout drip
/obj/item/clothing/neck/roguetown/psicross/inhumen/matthios/pagan/generic
	name = "兽牙项链" //starving talisman, (non-gronnic, generic)
	desc = "一条挂着巨大獠牙的项链。又或者，那其实是一枚硕大的爪子？"

//
