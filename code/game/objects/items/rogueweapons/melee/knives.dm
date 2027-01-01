//intent datums :3

/datum/intent/dagger
	clickcd = 8

/datum/intent/dagger/cut
	name = "切割"
	icon_state = "incut"
	attack_verb = list("切开", "挥砍")
	animname = "cut"
	blade_class = BCLASS_CUT
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_NONE
	chargetime = 0
	swingdelay = 0
	clickcd = CLICK_CD_QUICK
	item_d_type = "slash"

/// For unusually heavy daggers with a strong cutting edge.
/datum/intent/dagger/cut/heavy
	name = "重切"
	damfactor = 1.2
	penfactor = PEN_LIGHT
	clickcd = 11

/datum/intent/dagger/cut/light
	name = "轻切"
	damfactor = 0.8
	clickcd = 5

/datum/intent/dagger/thrust
	name = "突刺"
	icon_state = "instab"
	attack_verb = list("突刺")
	animname = "stab"
	blade_class = BCLASS_STAB
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_MEDIUM
	chargetime = 0
	clickcd = CLICK_CD_QUICK
	item_d_type = "stab"

// A slightly weaker thrust for daggers with a curved blade, or which otherwise aren't very good at stabbing.
/datum/intent/dagger/thrust/weak
	name = "偏锋刺"
	damfactor = 0.8
	swingdelay = 0.5 SECONDS
	penfactor = PEN_MEDIUM // Slightly more pen, to compensate in penetration for the lower damage.
	clickcd = CLICK_CD_QUICK

/datum/intent/dagger/thrust/pick
	name = "冰镐刺"
	icon_state = "inpick"
	attack_verb = list("刺击", "贯穿")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_BSTEEL
	clickcd = 1.4 SECONDS
	swingdelay = 1.2 SECONDS
	damfactor = 1.1
	blade_class = BCLASS_PICK

/datum/intent/dagger/sucker_punch
	name = "必中一拳"
	icon_state = "inpunch"
	attack_verb = list("拳击", "刺拳击打", "重击", "挥击掠过")
	animname = "strike"
	blade_class = BCLASS_BLUNT
	hitsound = list('sound/combat/hits/blunt/bluntsmall (1).ogg', 'sound/combat/hits/blunt/bluntsmall (2).ogg', 'sound/combat/hits/kick/kick.ogg')
	damfactor = 0.6 // Less damage than a normal attack I don't want this to be better than stabbing
	penfactor = PEN_NONE
	clickcd = 14
	recovery = 10
	item_d_type = "blunt"
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR
	parriable_intent = FALSE
	dodgeable_intent = FALSE

/datum/intent/dagger/chop
	name = "劈砍"
	icon_state = "inchop"
	attack_verb = list("砍击")
	animname = "chop"
	blade_class = BCLASS_CHOP
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_LIGHT
	damfactor = 1.5
	swingdelay = 5
	clickcd = 10
	item_d_type = "slash"

/datum/intent/dagger/chop/cleaver
	hitsound = list('sound/combat/hits/bladed/genchop (1).ogg', 'sound/combat/hits/bladed/genchop (2).ogg', 'sound/combat/hits/bladed/genchop (3).ogg')
	penfactor = PEN_MEDIUM

//knife and dagger objs ฅ^•ﻌ•^ฅ

/obj/item/rogueweapon/huntingknife
	force = 12
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/thrust, /datum/intent/dagger/chop)
	slot_flags = ITEM_SLOT_HIP|ITEM_SLOT_MOUTH
	name = "猎刀"
	desc = "猎人珍爱的随身之物。只要磨得够锋利，它就能陪你熬过荒野。"
	icon_state = "huntingknife"
	sheathe_icon = "huntingknife"
	icon = 'icons/roguetown/weapons/daggers32.dmi'
	item_state = "bone_dagger"
	lefthand_file = 'icons/mob/inhands/weapons/swords_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/weapons/swords_righthand.dmi'
	gripsprite = FALSE
	dropshrink = 0.8
	wlength = WLENGTH_SHORT
	w_class = WEIGHT_CLASS_SMALL
	parrysound = list('sound/combat/parry/bladed/bladedsmall (1).ogg','sound/combat/parry/bladed/bladedsmall (2).ogg','sound/combat/parry/bladed/bladedsmall (3).ogg')
	max_blade_int = 200
	max_integrity = 175
	swingsound = list('sound/combat/wooshes/bladed/wooshsmall (1).ogg','sound/combat/wooshes/bladed/wooshsmall (2).ogg','sound/combat/wooshes/bladed/wooshsmall (3).ogg')
	associated_skill = /datum/skill/combat/knives
	pickup_sound = 'sound/foley/equip/swordsmall2.ogg'
	throwforce = 12
	wdefense = 3
	wbalance = WBALANCE_SWIFT
	thrown_bclass = BCLASS_CUT
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	picklvl = 1

	grid_height = 64
	grid_width = 32
	equip_delay_self = 1 SECONDS
	unequip_delay_self = 1 SECONDS
	inv_storage_delay = 1 SECONDS
	edelay_type = 1
	is_tool = TRUE

	//flipping knives has a cooldown on to_chat to reduce chatspam
	COOLDOWN_DECLARE(flip_cooldown)

/obj/item/rogueweapon/huntingknife/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.4,"sx" = -10,"sy" = 0,"nx" = 11,"ny" = 0,"wx" = -4,"wy" = 0,"ex" = 2,"ey" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/huntingknife/rmb_self(mob/user)
	. = ..()
	if(.)
		return

	SpinAnimation(4, 2) // The spin happens regardless of the cooldown

	if(!COOLDOWN_FINISHED(src, flip_cooldown))
		return

	COOLDOWN_START(src, flip_cooldown, 3 SECONDS)
	if((user.get_skill_level(/datum/skill/combat/knives) < 3) && prob(40))
		user.visible_message(
			span_danger("[user]想耍转[src]时，反倒把它甩掉了！"),
			span_userdanger("我想耍转[src]时，反倒把它甩掉了！"),
		)
		var/mob/living/carbon/human/unfortunate_idiot = user
		var/dropped_knife_target = pick(
			BODY_ZONE_PRECISE_L_FOOT,
			BODY_ZONE_PRECISE_R_FOOT,
			)
		unfortunate_idiot.apply_damage(src.force, BRUTE, dropped_knife_target)
		user.dropItemToGround(src, TRUE)
	else
		user.visible_message(
			span_notice("[user]让[src]在[user.p_their()]指间打转"),
			span_notice("我让[src]在指间打转"),
		)
		playsound(src, 'sound/foley/equip/swordsmall1.ogg', 20, FALSE)

	return



/obj/item/rogueweapon/huntingknife/copper
	name = "铜刀"
	desc = "一把铜制小刀。耐久略差。"
	icon_state = "cdagger"
	max_integrity = 75
	smeltresult = null // TODO: We don't have partial melt so coping time
	picklvl = 0.5

/obj/item/rogueweapon/huntingknife/bronze
	name = "青铜匕首"
	desc = "一柄宽阔的青铜刃，装在木制握柄上。古时的劳工与祭司都将这件工具视若珍宝：既可用来应对日常劳作，也可用于沉溺祭祀仪式。"
	icon_state = "bronzeknife"
	sheathe_icon = "genknife"
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/chop/bronze, /datum/intent/dagger/sucker_punch, /datum/intent/dagger/thrust/bronze)
	force = 18
	throwforce = 18
	max_blade_int = 200
	max_integrity = 175
	smeltresult = /obj/item/ingot/bronze

/datum/intent/dagger/thrust/bronze
	name = "穿刺突刺"
	icon_state = "inpick"
	attack_verb = list("刺击", "贯穿")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_MEDIUM
	clickcd = 12
	swingdelay = 6 //Halfway point between a 'stab' and 'pick'.
	damfactor = 1.05
	blade_class = BCLASS_PICK

/datum/intent/dagger/chop/bronze
	name = "楔锋劈砍"
	icon_state = "inchop"
	attack_verb = list("砍击")
	animname = "chop"
	blade_class = BCLASS_CHOP
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_LIGHT
	damfactor = 1.3
	swingdelay = 5
	clickcd = 10
	item_d_type = "slash"

/obj/item/rogueweapon/huntingknife/cleaver
	force = 15
	name = "切肉刀"
	desc = "剁！剁！剁！"
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/chop/cleaver)
	icon_state = "cleaver"
	icon = 'icons/roguetown/weapons/daggers32.dmi'
	parrysound = list('sound/combat/parry/bladed/bladedmedium (1).ogg','sound/combat/parry/bladed/bladedmedium (2).ogg','sound/combat/parry/bladed/bladedmedium (3).ogg')
	swingsound = list('sound/combat/wooshes/bladed/wooshmed (1).ogg','sound/combat/wooshes/bladed/wooshmed (2).ogg','sound/combat/wooshes/bladed/wooshmed (3).ogg')
	throwforce = 15
	slot_flags = ITEM_SLOT_HIP
	thrown_bclass = BCLASS_CHOP
	w_class = WEIGHT_CLASS_NORMAL
	smeltresult = /obj/item/ingot/steel
	picklvl = 0.8
	is_tool = TRUE

/obj/item/rogueweapon/huntingknife/cleaver/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,
"sx" = -10,
"sy" = 0,
"nx" = 13,
"ny" = 2,
"wx" = -8,
"wy" = 2,
"ex" = 5,
"ey" = 2,
"northabove" = 0,
"southabove" = 1,
"eastabove" = 1,
"westabove" = 0,
"nturn" = 21,
"sturn" = -18,
"wturn" = -18,
"eturn" = 21,
"nflip" = 0,
"sflip" = 8,
"wflip" = 8,
"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/huntingknife/chefknife
	force = 15
	name = "厨刀"
	desc = "把它留在厨房里！"
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/thrust)
	icon_state = "chefsknife"
	icon = 'icons/roguetown/weapons/daggers32.dmi'
	parrysound = list('sound/combat/parry/bladed/bladedmedium (1).ogg','sound/combat/parry/bladed/bladedmedium (2).ogg','sound/combat/parry/bladed/bladedmedium (3).ogg')
	swingsound = list('sound/combat/wooshes/bladed/wooshmed (1).ogg','sound/combat/wooshes/bladed/wooshmed (2).ogg','sound/combat/wooshes/bladed/wooshmed (3).ogg')
	throwforce = 15
	slot_flags = ITEM_SLOT_HIP
	thrown_bclass = BCLASS_CUT
	w_class = WEIGHT_CLASS_SMALL
	smeltresult = /obj/item/ingot/steel
	picklvl = 0.9
	is_tool = TRUE

/obj/item/rogueweapon/huntingknife/combat //>Combat knife //>Literally never seen it used in combat
	force = 22 //Hunting knife's bigger, meaner older brother. No pick intent, so it deserves a slight damage bump.
	name = "赛克斯短刀"
	desc = "一把大得吓人的匕首，既适合徒手搏斗，也适合日常劳作。这种历经数百年传承的设计，其血脉中同样流淌着格隆恩人与格伦泽尔霍夫特人的鲜血。"
	possible_item_intents = list(/datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch, /datum/intent/dagger/thrust/combat)
	icon_state = "combatknife"
	sheathe_icon = "combatknife"
	icon = 'icons/roguetown/weapons/daggers32.dmi'
	parrysound = list('sound/combat/parry/bladed/bladedmedium (1).ogg','sound/combat/parry/bladed/bladedmedium (2).ogg','sound/combat/parry/bladed/bladedmedium (3).ogg')
	swingsound = list('sound/combat/wooshes/bladed/wooshmed (1).ogg','sound/combat/wooshes/bladed/wooshmed (2).ogg','sound/combat/wooshes/bladed/wooshmed (3).ogg')
	throwforce = 16
	minstr = 9
	wdefense = 4
	slot_flags = ITEM_SLOT_HIP|ITEM_SLOT_MOUTH
	thrown_bclass = BCLASS_CHOP
	w_class = WEIGHT_CLASS_SMALL
	smeltresult = /obj/item/ingot/steel
	picklvl = 1.1
	is_tool = FALSE

/obj/item/rogueweapon/huntingknife/combat/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -10,"sy" = -8,"nx" = 13,"ny" = -8,"wx" = -8,"wy" = -7,"ex" = 7,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -80,"eturn" = 81,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/huntingknife/combat/bronze
	name = "西德阿姆"
	desc = "楔入的青铜与削制的岩木，手工拼装成这柄匕首最古老的先祖。刀身中段留有打制石器的痕迹；按传统说法，这一习俗能让它的锋刃与自然之力相合。"
	icon_state = "bronzedagger"
	sheathe_icon = "bronzedagger"
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/chop/bronze, /datum/intent/dagger/sucker_punch, /datum/intent/dagger/thrust/bronze)
	force = 20 //Sidegrade of the combat knife. Less damage and lower multipliers, but more blade integrity and a reduced pick variable.
	wdefense = 3
	throwforce = 20
	max_blade_int = 250
	max_integrity = 130 //Less integrity as well.
	smeltresult = /obj/item/ingot/bronze

/obj/item/rogueweapon/huntingknife/combat/bronze/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -10,"sy" = -8,"nx" = 13,"ny" = -8,"wx" = -8,"wy" = -7,"ex" = 7,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -80,"eturn" = 81,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/datum/intent/dagger/thrust/combat
	name = "楔锋突刺"
	icon_state = "instab"
	attack_verb = list("剜凿")
	animname = "stab"
	blade_class = BCLASS_STAB
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_LIGHT
	damfactor = 0.9
	chargetime = 0
	clickcd = 8
	item_d_type = "stab"

/datum/intent/dagger/cut/rend
	name = "凶戾削斩"
	icon_state = "inrend"
	attack_verb = list("切割", "碎切")
	animname = "cut"
	blade_class = BCLASS_CHOP
	reach = 1
	swingdelay = 10
	penfactor = PEN_NONE
	damfactor = 2
	clickcd = CLICK_CD_CHARGED
	no_early_release = TRUE
	hitsound = list('sound/combat/hits/bladed/genslash (1).ogg', 'sound/combat/hits/bladed/genslash (2).ogg', 'sound/combat/hits/bladed/genslash (3).ogg')
	item_d_type = "slash"
	misscost = 5 
	intent_intdamage_factor = 0.05

/obj/item/rogueweapon/huntingknife/combat/messer //Just as Grenzelhoft intended
	name = "战斗短刀"
	desc = "一柄尺寸偏小的钢制短刀，勉强能塞进常规匕首鞘里，却是任何猎人的救命稻草。它没有可供突刺的刀尖——但仅凭刃口就足够锋利 \
	，能立刻劈开大多数麻烦。  它虽由格伦泽尔霍夫特移民带来，如今却被视作费伦提亚的常备之物——用对的工具，办对的事。"
	possible_item_intents = list(/datum/intent/dagger/cut/rend, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch)
	icon_state = "minimesser"
	sheathe_icon = "minimesser"
	max_blade_int = 200
	max_integrity = 150
	special = /datum/special_intent/shin_swipe

/obj/item/rogueweapon/huntingknife/idagger/steel/rondel
	name = "圆盘匕首"
	desc = "这是骑士传统的随身副兵器：一把实心钢打造的轻量匕首，配重匀称，能快速连续突刺，把扑上来的缠斗者像开牡蛎一样剖开。"
	icon_state = "rondel"
	sheathe_icon = "dagger_trainer"
	possible_item_intents = list(/datum/intent/dagger/thrust/quick, /datum/intent/dagger/thrust/rondel, /datum/intent/dagger/thrust/pick/rondel, /datum/intent/dagger/sucker_punch)
	wdefense = 4 //Slightly more defense than a regular dagger. Intended to function as a tool for countering grapplers or finishing off armored opponents with broken pieces.
	smeltresult = /obj/item/ingot/steel

/datum/intent/dagger/thrust/quick
	name = "迅捷突刺"
	desc = "不顾一切地捅进对手的血肉之躯；出手极快，但因缺乏技巧，对护甲造成的伤害很低。"
	attack_verb = list("突刺", "捅刺")
	penfactor = PEN_LIGHT
	intent_intdamage_factor = 0.1
	clickcd = 4 //Less penetration, doubled attack speed. This is either going to be extremely funny, or extremely evil.
	misscost = 10

/datum/intent/dagger/thrust/rondel
	name = "破甲突刺"
	desc = "将匕首楔入护甲环环相扣的接缝处，再用力撬开；楔入锁子甲环扣与板甲之间时效果尤佳。"
	icon_state = "incarve"
	attack_verb = list("用力刺入")
	animname = "stab"
	clickcd = CLICK_CD_FAST
	misscost = 10
	blade_class = BCLASS_STAB
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_NONE
	intent_intdamage_factor = BLUNT_DEFAULT_INT_DAMAGEFACTOR
	chargetime = 0
	item_d_type = "stab"

/datum/intent/dagger/thrust/pick/rondel
	name = "窄锥突刺"
	desc = "以非凡的灵巧操控匕首的窄长刃身，将一击楔入护甲之中；但收势之后，你会短暂露出破绽。"
	icon_state = "inpick"
	attack_verb = list("迅捷刺穿", "巧妙贯穿")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_BSTEEL
	clickcd = CLICK_CD_MELEE
	swingdelay = 0.6 SECONDS
	damfactor = 1
	blade_class = BCLASS_PICK
	swingdelay_type = SWINGDELAY_PENALTY

/obj/item/rogueweapon/huntingknife/idagger/steel/kris
	name = "波刃匕首"
	desc = "一把刀身呈独特火焰状的钢制大匕首。阿斯特拉塔的祭司与神职者珍视它 \
	，用作仪式器具，尤其是在献祭典礼上；  当然，只是象征意义上的。"
	icon_state = "kris"
	sheathe_icon = "dagger_trainer"
	possible_item_intents = list(/datum/intent/dagger/cut/light, /datum/intent/dagger/thrust, /datum/intent/dagger/thrust/pick, /datum/intent/dagger/sucker_punch)
	wdefense = 4
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/huntingknife/idagger/steel/kukri
	name = "库克里匕首"
	desc = "兹班图铁匠在传统钢匕首基础上演化出的形制。其弧度专为贴合受害者的咽喉而设计。"
	icon_state = "kukri"
	sheathe_icon = "dagger_trainer"
	possible_item_intents = list(/datum/intent/dagger/cut/rend, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch)
	wdefense = 5
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/huntingknife/idagger
	possible_item_intents = list(/datum/intent/dagger/thrust,/datum/intent/dagger/cut, /datum/intent/dagger/thrust/pick, /datum/intent/dagger/sucker_punch)
	force = 15
	max_integrity = 100
	name = "铁匕首"
	desc = "这是一把常见的铁匕首。"
	icon_state = "idagger"
	sheathe_icon = "idagger"
	smeltresult = /obj/item/ingot/iron
	picklvl = 1.0
	is_tool = FALSE
	special = /datum/special_intent/dagger_dash

/obj/item/rogueweapon/huntingknife/idagger/virtue
	possible_item_intents = list(/datum/intent/dagger/thrust,/datum/intent/dagger/cut, /datum/intent/dagger/thrust/pick, /datum/intent/dagger/sucker_punch)
	force = 12
	throwforce = 12
	max_integrity = 100
	name = "格挡匕首"
	desc = "一把带延长护手的匕首，护手两端上翘，可用于架住来袭的武器。"
	icon_state = "ddagger"
	sheathe_icon = "idagger"
	smeltresult = /obj/item/ingot/iron
	wdefense = 7
	picklvl = 1.0

// Heretical Knives

/obj/item/rogueweapon/huntingknife/idagger/steel/kris/zizo
	name = "阿凡廷匕首"
	desc = "是时候让你终于觐见你的主了。 </br> 献祭的那一刻；匕首锋刃与心腔之间那难以察觉的毫 \
	厘之差，凝结成  一把淌血的黑钢手术刀。在祂所信赖的门徒手中，它是对秩序与理智的渎神抗命。"
	icon_state = "zizodagger"
	sheathe_icon = "zizodagger"
	force = 25
	max_integrity = 250
	max_blade_int = 300
	embedding = list("embed_chance" = 20, "embedded_pain_multiplier" = 1.2, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)

/obj/item/rogueweapon/huntingknife/idagger/steel/kris/zizo/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_CABAL, "匕首")

/obj/item/rogueweapon/huntingknife/combat/messer/graggar
	name = "凶暴赛克斯"
	desc = "务求一击命中，因为刀刃便是你的神。"
	icon_state = "graggarseax"
	sheathe_icon = "graggarseax"
	force = 25
	max_integrity = 250
	max_blade_int = 300
	embedding = list("embed_chance" = 20, "embedded_pain_multiplier" = 1.2, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)

/obj/item/rogueweapon/huntingknife/combat/messer/graggar/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_HORDE, "匕首")

/obj/item/rogueweapon/huntingknife/idagger/steel/matthios //Master-of-none weapon. Heavier cut, higher WDEF, and a serviceable throwforce. 
	name = "鎏金匕首"
	desc = "哎呀呀；你好啊，老伙计！"
	possible_item_intents = list(/datum/intent/dagger/thrust,/datum/intent/dagger/cut/heavy, /datum/intent/dagger/thrust/pick, /datum/intent/dagger/sucker_punch)
	icon_state = "matthiosknife"
	sheathe_icon = "matthiosknife"
	force = 25
	wdefense = 8
	max_integrity = 250
	max_blade_int = 300
	sellprice = 100
	throwforce = 30 //Aim for something exposed. You don't get AP.
	embedding = list("embed_chance" = 99, "embedded_pain_multiplier" = 5, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)
	smeltresult = null

/obj/item/rogueweapon/huntingknife/idagger/steel/matthios/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_COMMIE, "匕首")

/obj/item/rogueweapon/huntingknife/idagger/steel/rondel/baotha
	name = "蜜糖穿甲匕首"
	desc = "难道你不愿活得甜美惬意吗？"
	icon_state = "baothamisericorde"
	sheathe_icon = "baothamisericorde"
	force = 25
	max_integrity = 250
	max_blade_int = 300
	embedding = list("embed_chance" = 20, "embedded_pain_multiplier" = 1.2, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)

/obj/item/rogueweapon/huntingknife/idagger/steel/rondel/baotha/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/cursed_item, TRAIT_DEPRAVED, "匕首")

//

/* Wooden Daggers.
*  Intents, followed by the weapon itself.
*
*/
/datum/intent/dagger/thrust/wood
	penfactor = PEN_NONE
	blade_class = BCLASS_BLUNT
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')

/datum/intent/dagger/thrust/pick/wood
	penfactor = PEN_NONE
	blade_class = BCLASS_BLUNT
	hitsound = list('sound/combat/hits/blunt/metalblunt (1).ogg', 'sound/combat/hits/blunt/metalblunt (2).ogg', 'sound/combat/hits/blunt/metalblunt (3).ogg')

/obj/item/rogueweapon/huntingknife/idagger/wood
	name = "木匕首"
	desc = "一把木制匕首。很适合训练。"
	icon_state = "wdagger"
	possible_item_intents = list(/datum/intent/dagger/thrust/wood, /datum/intent/dagger/sucker_punch, /datum/intent/dagger/thrust/pick/wood)
	force = 4 //half of a wielded wood sword's.
	thrown_bclass = BCLASS_BLUNT
	max_integrity = 90
	smeltresult = /obj/item/ash //It's a wooden dagger. What did you expect to happen?
	associated_skill = /datum/skill/combat/knives
	anvilrepair = /datum/skill/craft/carpentry //Wood swords get this, too.
	resistance_flags = FLAMMABLE //...It's made of wood.
	picklvl = 0.7

/obj/item/rogueweapon/huntingknife/idagger/steel
	name = "钢匕首"
	desc = "这是一把实心钢制匕首，更加耐用。"
	icon_state = "sdagger"
	sheathe_icon = "sdagger"
	force = 20
	max_integrity = 150
	smeltresult = /obj/item/ingot/steel
	picklvl = 1.1

/obj/item/rogueweapon/huntingknife/idagger/steel/ancient
	name = "远古匕首"
	desc = "一柄由抛光吉尔青铜锻成的短刃。暴力引导野心，而野心将使这世界挣脱死亡的锁链。齐佐，齐佐，齐佐——我呼唤你；唤来不死者，好让你的伟业得以成就！"
	icon_state = "adagger"
	sheathe_icon = "adagger"
	smeltresult = /obj/item/ingot/aaslag
	picklvl = 0.7

/obj/item/rogueweapon/huntingknife/idagger/steel/ancient/decrepit
	name = "破旧匕首"
	desc = "一柄短刃，以磨损青铜打造并嵌入朽木握柄之中。昔日军团士兵的鞘片仍粘在这暗淡无光的合金上。"
	force = 12
	max_integrity = 75
	blade_dulling = DULLING_SHAFT_CONJURED
	color = "#bb9696"
	anvilrepair = null
	randomize_blade_int_on_init = TRUE

/obj/item/rogueweapon/huntingknife/idagger/steel/corroded
	name = "腐蚀匕首"
	desc = "一柄阴毒凶险的施毒匕首，刃上满是锯齿与缺口。弯曲的钢护手托住指节，确保持用者不会把那致命剂量误施在自己身上。 </br>我可以把大多数毒药涂在这把匕首上，确保下一击留下一个溃烂惊喜。"
	icon_state = "pdagger"
	sheathe_icon = "combatknife"

/obj/item/rogueweapon/huntingknife/idagger/warden_machete
	possible_item_intents = list(/datum/intent/dagger/thrust/weak, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/sucker_punch) // Stronger cut and chop, but no pick.
	force = 22 // Slightly more damage than a steel dagger.
	max_integrity = 130 // Slightly less integrity than a steel dagger.
	name = "守望者赛克斯"
	desc = "一把磨损明显的赛克斯短刀，由守望者兄弟会同时当作工具与武器使用。它砍倒人的效率几 \
	乎  和劈开灌木一样高，只是没有更现代的钢制工具那么耐用。相比突刺，它更适合挥砍。"
	icon_state = "warden_machete"
	sheathe_icon = "warden_machete"

/obj/item/rogueweapon/huntingknife/idagger/steel/corroded/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/tipped_item)	//Lets you tip your weapon in poison

/obj/item/rogueweapon/huntingknife/idagger/steel/dirk
	name = "獠牙匕首"
	desc = "一柄由卓尔打造的凶险匕首，装着残忍弯曲、形似利齿的刀刃。"
	icon_state = "spiderdagger"
	sheathe_icon = "spiderdagger"
	force = 22 // Same as elvish dagger
	smeltresult = null

/obj/item/rogueweapon/huntingknife/idagger/steel/holysee
	name = "蚀辉匕首"
	desc = "一缕天光，被塑成了这柄优雅匕首。合金本身放射着辉耀，提醒人们无论长夜多么深沉，终将仍有黎明随后而至。这样的匕首只配属于圣座的主教与司祭，既象征他们神授的权柄，也用于仪式性的放血。 </br>“……来吧，吾之子嗣，再次受膏于万神殿的光辉之中……”"
	force = 30 //The only instance of this dagger existing, outside of special admin-ran events, is when the Priest joins. They spawn with this on their person. Should be safe from Judgement-tier thefts.
	throwforce = 33
	throw_speed = 3
	armor_penetration = 50 //Only accounted for when thrown. Plays into the idea of 'divine intervention' - a literal 'hail mary' when facing down a terrible beast.
	embedding = list("embed_chance" = 99, "embedded_pain_multiplier" = 1, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE) //The 'last resort' for a Bishop. Ensures penetration and embedding, at the cost of the dagger itself.
	max_integrity = 222
	max_blade_int = 333
	icon_state = "gsdagger"
	sheathe_icon = "gsdagger"
	smeltresult = /obj/item/ingot/silver
	is_silver = TRUE
	picklvl = 1.1

/obj/item/rogueweapon/huntingknife/idagger/steel/holysee/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/huntingknife/idagger/steel/pestrasickle
	name ="瘟灾之镰"
	desc = "邪恶的锋刃只会带来污秽的欢愉。"
	icon_state = "pestrasickle"
	force = 22 // 10% - This is a 8 clickCD weapon
	max_integrity = 200

/obj/item/rogueweapon/huntingknife/idagger/steel/pestrasickle/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/tipped_item)	//Lets you tip your weapon in poison

/obj/item/rogueweapon/huntingknife/combat/messer/lesserpestrasickle
	name ="瘟灾之镰"
	desc = "邪恶的锋刃只会带来污秽的欢愉。这一柄不能淬毒。"
	icon_state = "pestrasickle"
	force = 22 // 10% - This is a 8 clickCD weapon
	max_integrity = 200

/obj/item/rogueweapon/huntingknife/idagger/dtace
	name = "“缄默”"
	desc = "正是右手之人的右手，这截狭长钢刃专为迅速解决种种小麻烦而备。"
	possible_item_intents = list(/datum/intent/dagger/thrust/quick, /datum/intent/dagger/cut, /datum/intent/dagger/thrust/pick/rondel, /datum/intent/dagger/sucker_punch)
	icon_state = "stiletto"
	sheathe_icon = "stiletto"
	force = 25
	max_integrity = 200
	smeltresult = /obj/item/ingot/steel
	picklvl = 1.3

/obj/item/rogueweapon/huntingknife/idagger/dtace/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/tipped_item)	//Lets you tip your weapon in poison

/obj/item/rogueweapon/huntingknife/idagger/blacksteel
	name = "黑钢匕首"
	desc = "一柄华丽的黑钢匕首。它是优雅的化身，却避开了此类武器通常附带的种种弊端。"
	icon_state = "bs_dagger"
	sheathe_icon = "bs_dagger"
	force = 22
	wdefense = 7
	max_integrity = 180
	max_blade_int = 250
	smeltresult = /obj/item/ingot/blacksteel

/obj/item/rogueweapon/huntingknife/idagger/blacksteel/heavy
	name = "黑钢穿甲匕首"
	desc = "一柄华丽的黑钢穿甲匕首。弯曲的握柄据说能在与板甲 \
	对手的生死搏斗中， 自然而然地提升瞄准的精准度。"
	possible_item_intents = list(/datum/intent/dagger/thrust/quick, /datum/intent/dagger/thrust/rondel, /datum/intent/dagger/thrust/pick/rondel, /datum/intent/dagger/sucker_punch)
	icon_state = "bs_misericorde"
	sheathe_icon = "bs_misericorde"
	force = 25
	wdefense = 5
	max_integrity = 180
	max_blade_int = 300
	picklvl = 1.3

/obj/item/rogueweapon/huntingknife/idagger/steel/parrying
	name = "钢制格挡匕首"
	force = 12
	throwforce = 12
	desc = "这是一把由实心钢打造的格挡匕首，可用护手卡住对手的兵器。不过，它的锋利度也因此稍差一些。"
	sheathe_icon = "spdagger"
	max_integrity = 175
	wdefense = 8		//This way with expert dagger skill you'd have ~12 defense. 1 higher than a kiteshield, but no arrow protection.
	picklvl = 1.1

/obj/item/rogueweapon/huntingknife/idagger/steel/parrying/vaquero
	name = "船帆匕首"
	force = 15
	throwforce = 15
	desc = "这是一种在伊特鲁斯卡群岛颇受欢迎、防护性极强的格挡匕首，装有一片造型朴素、形如船帆的金属护手。"
	max_integrity = 200
	wdefense = 9		//This way with expert dagger skill you'd have ~13 defense. 2 higher than a kiteshield, but no arrow protection.
	icon_state = "sail_dagger"
	picklvl = 1.1

/obj/item/rogueweapon/huntingknife/idagger/steel/special
	icon_state = "sdaggeralt"
	sheathe_icon = "sdaggeralt"

/obj/item/rogueweapon/huntingknife/idagger/steel/kazengun
	name = "钢短刀"
	desc = "一把自风郡群岛进口的钢制短刀。坚实的刀身带着微微弧度，嵌入 \
	装饰华美的圆形护手之中。打蜡的  绞绳缠柄让握持更加稳固。"
	icon_state = "eastdagger"
	sheathe_icon = "tanto"
	picklvl = 1.2

/obj/item/rogueweapon/huntingknife/idagger/silver/kazengun
	name = "白银短刀"
	desc = "从风郡群岛进口的银制短刀。坚固的刀身微微弯曲，装配着精雕的圆形护手。\
	缠绕在刀柄上的上蜡绞绳让握持更加稳固。"
	icon_state = "silvereastdagger"
	sheathe_icon = "silver_tanto"
	picklvl = 1.2

/obj/item/rogueweapon/huntingknife/idagger/steel/elvish
	name = "精灵短剑"
	desc = "一柄精灵设计的波浪刃匕首，其优雅的钢制工艺唯有那暗藏杀机的致命性堪与之匹敌。"
	icon_state = "elfsdagger"
	sheathe_icon = "elfdagger"

/obj/item/rogueweapon/huntingknife/idagger/silver
	name = "银匕首"
	desc = "一把纯银匕首；它是吸血鬼、狼人、死徒以及其他一切不洁夜行怪物的克星。掠过刃锋的微光都会化作刺目的炫芒。"
	icon_state = "sildagger"
	sheathe_icon = "sildagger"
	force = 20
	wdefense = 6
	smeltresult = /obj/item/ingot/silver
	last_used = 0
	is_silver = TRUE
	picklvl = 1.1

/obj/item/rogueweapon/huntingknife/idagger/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/huntingknife/idagger/stake
	name = "削尖的木桩"
	desc = "一截从暮磨树上折下的枝条，前端削得尖锐。要用它令某些邪物长眠，必须刺穿心脏。"
	icon_state = "heavystake"
	possible_item_intents = list(/datum/intent/dagger/thrust/pick, /datum/intent/dagger/thrust/quick, /datum/intent/dagger/cut, /datum/intent/dagger/sucker_punch)
	force = 12
	throwforce = 12
	wdefense = 0
	max_integrity = 25
	sellprice = 5
	slot_flags = ITEM_SLOT_HIP
	smeltresult = /obj/item/rogueore/coal
	last_used = 0
	equip_delay_self = 0 //No delay when stowing away, without a scabbard.
	unequip_delay_self = 0 //No delay when drawing.
	inv_storage_delay = 0 //No delay when retrieving from a storage slot.
	anvilrepair = /datum/skill/craft/crafting

/obj/item/rogueweapon/huntingknife/idagger/silver/stake
	name = "银尖木桩"
	desc = "一截自乳香木上折下的树枝，被削成尖锐细长的木桩，末端还包着受祝圣的白银。它足以让大多数不洁怪物永远安息，但前提是必须刺穿它们的心脏。"
	icon_state = "stake_silver"
	force = 20
	throwforce = 20
	wdefense = 0
	max_integrity = 50
	slot_flags = ITEM_SLOT_HIP
	smeltresult = /obj/item/rogueore/coal
	last_used = 0
	is_silver = TRUE
	equip_delay_self = 0 //No delay when stowing away, without a scabbard.
	unequip_delay_self = 0 //No delay when drawing.
	inv_storage_delay = 0 //No delay when retrieving from a storage slot.

/obj/item/rogueweapon/huntingknife/idagger/silver/stake/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/heart_stake)

/obj/item/rogueweapon/huntingknife/idagger/silver/stake/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 0,\
		added_def = 0,\
	)

/obj/item/rogueweapon/huntingknife/idagger/silver/stake/preblessed/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_TENNITE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 0,\
		added_def = 0,\
	)

/obj/item/rogueweapon/huntingknife/idagger/silver/stake/preblessed/psy/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 100,\
		added_int = 0,\
		added_def = 0,\
	)

/obj/item/rogueweapon/huntingknife/idagger/silver/psydagger
	name = "普赛顿匕首"
	desc = "一柄装饰华美的匕首，覆有礼仪性的银层薄镀。若落在虔诚信徒猎手手中，它便是吸血鬼与狼人之灾。"
	icon_state = "psydagger"
	sheathe_icon = "psydagger"
	smeltresult = /obj/item/ingot/silverblessed
	picklvl = 1.1
	is_tool = TRUE//let disciples use this for utility, TRAIT_WEAPONLESS prevents combat use of "tools" regardless.

/obj/item/rogueweapon/huntingknife/idagger/silver/psydagger/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_PSYDONIAN,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 100,\
		added_def = 2,\
	)
	sellprice += 200

/obj/item/rogueweapon/huntingknife/stoneknife
	possible_item_intents = list(/datum/intent/dagger/cut,/datum/intent/dagger/chop)
	name = "石刀"
	desc = "一把粗糙打制的石刀。"
	icon_state = "stone_knife"
	smeltresult = null
	max_integrity = 50
	max_blade_int = 100
	wdefense = 1
	resistance_flags = FLAMMABLE
	picklvl = 0.3

/obj/item/rogueweapon/huntingknife/stoneknife/kukri
	name = "玉库克里刀"
	desc = "一把玉制库克里刀。与其说是兵器，不如说更偏向仪式用品；它略显脆弱，得轻拿轻放。"
	icon = 'icons/roguetown/gems/gem_jade.dmi'
	icon_state = "kukri_jade"
	max_integrity = 75
	max_blade_int = 50
	wdefense = 3
	resistance_flags = FIRE_PROOF | ACID_PROOF

/obj/item/rogueweapon/huntingknife/stoneknife/opalknife
	name = "欧泊小刀"
	desc = "一把以欧泊雕成的美丽小刀。它并非为战斗打造，却在某些赤精灵仪式中不可或缺。"
	icon = 'icons/roguetown/gems/gem_opal.dmi'
	icon_state = "knife_opal"
	max_integrity = 75
	max_blade_int = 50
	wdefense = 3
	resistance_flags = FIRE_PROOF | ACID_PROOF

/obj/item/rogueweapon/huntingknife/idagger/silver/elvish
	name = "精灵匕首"
	desc = "这把美丽匕首采用精巧的精灵风设计，也更加锋利。"
	force = 22
	icon_state = "elfdagger"
	sheathe_icon = "elfdagger"
	item_state = "elfdag"
	last_used = 0
	is_silver = FALSE
	picklvl = 1.2

/obj/item/rogueweapon/huntingknife/idagger/silver/elvish/drow
	name = "黑暗精灵匕首"
	desc = "一把来自地下黑域、刃形如波的凶恶匕首。"
	force = 18
	last_used = 0
	is_silver = TRUE
	picklvl = 1.2

/obj/item/rogueweapon/huntingknife/idagger/navaja
	possible_item_intents = list(/datum/intent/dagger/thrust,/datum/intent/dagger/cut,  /datum/intent/dagger/thrust/pick)
	name = "纳瓦哈折刀"
	desc = "一把可折叠的伊特鲁里亚刀，因便于携带而深受商人、佣兵与农夫喜爱。它的刀柄较长，能容下尺寸可观、攻击距离不错的刀刃。"
	force = 5
	icon_state = "navaja_c"
	item_state = "elfdag"
	var/extended = 0
	wdefense = 2
	sellprice = 30 //shiny :o
	picklvl = 1.0

/obj/item/rogueweapon/huntingknife/idagger/navaja/attack_self(mob/user)
	extended = !extended
	playsound(src.loc, 'sound/blank.ogg', 50, TRUE)
	if(extended)
		force = 20
		force_dynamic = 20
		wdefense = 6
		update_force_dynamic()
		update_wdefense_dynamic()
		w_class = WEIGHT_CLASS_NORMAL
		throwforce = 23
		icon_state = "navaja_o"
		attack_verb = list("挥砍", "刺击", "切割", "撕裂", "扯裂", "碎切", "切开")
		sharpness = IS_SHARP
		playsound(user, 'sound/items/knife_open.ogg', 100, TRUE)
		equip_delay_self = initial(equip_delay_self)
		unequip_delay_self = initial(unequip_delay_self)
		inv_storage_delay = initial(inv_storage_delay)
	else
		force = 5
		force_dynamic = 5
		w_class = WEIGHT_CLASS_SMALL
		throwforce = 5
		icon_state = "navaja_c"
		attack_verb = list("顶撞", "戳击")
		sharpness = IS_BLUNT
		wdefense = 2
		update_wdefense_dynamic()
		equip_delay_self = 0 SECONDS
		unequip_delay_self = 0 SECONDS
		inv_storage_delay = 0 SECONDS

/obj/item/rogueweapon/huntingknife/idagger/navaja/freifechter
	possible_item_intents = list(/datum/intent/dagger/thrust,/datum/intent/dagger/cut, /datum/intent/dagger/chop, /datum/intent/dagger/thrust/pick)
	name = "山民纳瓦哈折刀"
	icon = 'icons/roguetown/weapons/special/freifechter32.dmi'
	desc = "一把伊特鲁斯卡折刀，因携带方便而深受商人、佣兵和农民喜爱。这种华丽的纳瓦哈折刀是瑟伦迪尼日纳的特产。"
	force = 5
	icon_state = "mtnavaja_c"
	item_state = "elfdag"
	wdefense = 2
	sellprice = 50

/obj/item/rogueweapon/huntingknife/idagger/navaja/freifechter/attack_self(mob/user)
	extended = !extended
	playsound(src.loc, 'sound/blank.ogg', 50, TRUE)
	if(extended)
		force = 20
		update_force_dynamic()
		wdefense = 7
		wdefense_dynamic = 7
		w_class = WEIGHT_CLASS_NORMAL
		throwforce = 23
		icon_state = "mtnavaja_o"
		attack_verb = list("挥砍", "刺击", "切割", "撕裂", "扯裂", "碎切", "切开")
		sharpness = IS_SHARP
		playsound(user, 'sound/items/knife_open.ogg', 100, TRUE)
		equip_delay_self = initial(equip_delay_self)
		unequip_delay_self = initial(unequip_delay_self)
		inv_storage_delay = initial(inv_storage_delay)
	else
		force = 5
		update_force_dynamic()
		w_class = WEIGHT_CLASS_SMALL
		throwforce = 5
		icon_state = "mtnavaja_c"
		attack_verb = list("顶撞", "戳击")
		sharpness = IS_BLUNT
		wdefense = 2
		update_wdefense_dynamic()
		equip_delay_self = 0 SECONDS
		unequip_delay_self = 0 SECONDS
		inv_storage_delay = 0 SECONDS


/obj/item/rogueweapon/huntingknife/throwingknife
	name = "铁制投刃"
	desc = "颇为矛盾；既然它本是拿来投掷的，为何还叫作刀刃？还是说，掷出后能割伤人的那一刻，才让它成了刀刃？……那箭矢也算投刃吗？</br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	item_state = "bone_dagger"
	force = 10
	throwforce = 22
	throw_speed = 4
	max_integrity = 50
	armor_penetration = 30
	wdefense = 1
	icon_state = "throw_knifei"
	embedding = list("embed_chance" = 25, "embedded_pain_multiplier" = 4, "embedded_fall_chance" = 10, "embedded_ignore_throwspeed_threshold" = TRUE)
	possible_item_intents = list(/datum/intent/dagger/thrust, /datum/intent/dagger/chop)
	smeltresult = null
	thrown_damage_flag = "piercing"		//Checks piercing type like an arrow.
	picklvl = 0.8
	is_tool = FALSE

/obj/item/rogueweapon/huntingknife/throwingknife/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.5,"sx" = -10,"sy" = -3,"nx" = 11,"ny" = -3,"wx" = -4,"wy" = -3,"ex" = 5,"ey" = -3,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/huntingknife/throwingknife/kazengun
	name = "东方投刃"
	desc = "一把由整块金属磨制并开锋而成的四尖投刀。它的设计正是为了解决基础投刃的一项弱点；  更多 \
	尖端意味着它更容易尖端先着地。 </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	icon_state = "easttossblade"
	picklvl = 0.8

/obj/item/rogueweapon/huntingknife/throwingknife/steel
	name = "钢制投刃"
	desc = "有传闻说某些海上劫掠者会把这玩意塞进金属管里，用爆炸粉末将其发射得又快又远。大概是流行不起来的。 </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	item_state = "bone_dagger"
	throwforce = 28
	max_integrity = 100
	armor_penetration = 40
	icon_state = "throw_knifes"
	embedding = list("embed_chance" = 30, "embedded_pain_multiplier" = 4, "embedded_fall_chance" = 5, "embedded_ignore_throwspeed_threshold" = TRUE)
	picklvl = 0.9

/obj/item/rogueweapon/huntingknife/throwingknife/steel/ancient
	name = "远古投刃"
	desc = "一片抛光过的吉尔青铜，被精细雕琢成投掷匕首。它是齐佐不死密教的心头好，尤其受她的刺客偏爱；还有什么工具比它更适合抹过别人的喉咙？ </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	icon_state = "throw_knifea"
	picklvl = 0.6

/obj/item/rogueweapon/huntingknife/throwingknife/steel/ancient/decrepit
	name = "残破投刃"
	desc = "几块磨损严重的青铜碎片，被粗糙地磨成投掷匕首。照这成色，你还不如直接把餐具砸过去。 </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	color = "#bb9696"
	force = 7
	throwforce = 16
	randomize_blade_int_on_init = TRUE
	picklvl = 0.6

/obj/item/rogueweapon/huntingknife/throwingknife/silver
	name = "银制投刃"
	desc = "算是银匕首的近亲；更薄、更脆弱，但投掷精度异常出色。老练的邪祟猎手常会在身上暗藏一把，以备不时之需。 </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	item_state = "bone_dagger"
	force = 10
	throwforce = 20
	armor_penetration = 50
	max_integrity = 150
	wdefense = 3
	icon_state = "throw_knifesil"
	embedding = list("embed_chance" = 50, "embedded_pain_multiplier" = 4, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)
	is_silver = TRUE
	picklvl = 0.9

/obj/item/rogueweapon/huntingknife/throwingknife/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 100,\
		added_def = 3,\
	)

/obj/item/rogueweapon/huntingknife/throwingknife/psydon
	name = "普赛顿投刃"
	desc = "一种把白银送进异端体内的非常规手段；不过普赛顿显然对此颇为欣赏。真要逼急了，它也能当匕首用，虽然显然没那么好使。 </br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	item_state = "bone_dagger"
	force = 10
	throwforce = 20
	armor_penetration = 50
	max_integrity = 150
	wdefense = 3
	icon_state = "throw_knifep"
	embedding = list("embed_chance" = 50, "embedded_pain_multiplier" = 4, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)
	is_silver = TRUE
	picklvl = 0.9

/obj/item/rogueweapon/huntingknife/throwingknife/psydon/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 100,\
		added_def = 3,\
	)

/obj/item/rogueweapon/huntingknife/throwingknife/blacksteel
	name = "黑钢投刃"
	desc = "一柄华丽的黑钢投刃。虽非传统兵器，却深受那些付得起价钱、且不容许任何差错的刺客们所钟爱。<br>这把匕首可以藏在靴子里，需要时便能迅速抽出。"
	item_state = "throw_knifebs"
	max_integrity = 50
	max_blade_int = 200
	force = 16
	throwforce = 28
	armor_penetration = 50
	icon_state = "throw_knifebs"
	embedding = list("embed_chance" = 60, "embedded_pain_multiplier" = 5, "embedded_fall_chance" = 0, "embedded_ignore_throwspeed_threshold" = TRUE)
	smeltresult = null

/obj/item/rogueweapon/huntingknife/throwingknife/bauernwehr
	name = "鲍恩维尔刀"
	desc = "朝圣者最亲近的伙伴，一截短小却锋利的刀刃，装在木制握柄上。在格伦泽尔霍夫特，这类刀被称作“鲍恩维尔刀”，能让任何辛劳都有所回应。这把刀可以藏在靴子里。"
	icon_state = "throw_knifei"
	wdefense = 1
	max_blade_int = 250
	max_integrity = 250
	force = 10
	throwforce = 10
	throw_speed = 2
	armor_penetration = 20
	embedding = list("embed_chance" = 75, "embedded_pain_multiplier" = 5, "embedded_fall_chance" = 10, "embedded_ignore_throwspeed_threshold" = TRUE)
	possible_item_intents = list(/datum/intent/dagger/cut, /datum/intent/dagger/chop/cleaver, /datum/intent/snip, /datum/intent/dagger/thrust/quick)
	picklvl = 0.8
	is_tool = TRUE//has snip for whatever reason so lets let them use it.

/obj/item/rogueweapon/huntingknife/scissors
	possible_item_intents = list(/datum/intent/snip, /datum/intent/dagger/thrust, /datum/intent/dagger/cut)
	max_integrity = 100
	name = "铁剪刀"
	desc = "铁制剪刀，可用于从衣物上拆取还能用的材料。"
	icon = 'icons/roguetown/weapons/misc32.dmi'
	icon_state = "iscissors"
	inv_storage_delay = null
	is_tool = TRUE

/obj/item/rogueweapon/huntingknife/scissors/steel
	force = 14
	max_integrity = 150
	name = "钢剪刀"
	desc = "实心钢制剪刀，可用于从衣物上拆取还能用的材料；比铁剪刀更耐用，也稍微更危险一点。"
	icon_state = "sscissors"
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/huntingknife/pre_attack(atom/target, mob/living/user, params)
	if(user.used_intent?.type == /datum/intent/snip && isitem(target))
		var/obj/item/item = target
		var/skill = user.get_skill_level(/datum/skill/craft/sewing)
		if(item.try_salvage(user, skill, skill))
			return TRUE
	return ..()

/datum/intent/snip // The salvaging intent!
	name = "剪裁"
	icon_state = "insnip"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	parriable_intent = FALSE
	misscost = 0
	no_attack = TRUE
	releasedrain = 0
	blade_class = BCLASS_PUNCH

/obj/item/rogueweapon/huntingknife/scissors/attack(mob/living/M, mob/living/user)
	// Check if using snip intent and targeting a human's head or skull
	if(user.used_intent.type == /datum/intent/snip && ishuman(M))
		var/mob/living/carbon/human/H = M
		// Check if targeting the head or skull zone
		if(user.zone_selected == BODY_ZONE_HEAD || user.zone_selected == BODY_ZONE_PRECISE_SKULL)
			var/list/options = list("发型", "面部毛发", "修整发型")
			var/chosen = input(user, "你想修整什么？", "发型修整") as null|anything in options
			if(!chosen)
				return

			switch(chosen)
				if("发型")
					var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
					var/list/valid_hairstyles = list()
					for(var/hair_type in hair_choice.sprite_accessories)
						var/datum/sprite_accessory/hair/head/hair = new hair_type()
						valid_hairstyles[hair.name] = hair_type

					var/new_style = input(user, "选择对方发型", "发型修整") as null|anything in valid_hairstyles
					if(new_style)
						user.visible_message(span_notice("[user]开始修整[H]的发型……"), span_notice("我开始修整[H == user ? "自己的" : "[H]的"]发型……"))
						if(!do_after(user, 30 SECONDS, target = H))
							to_chat(user, span_warning("修整被打断了！"))
							return

						var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
						if(head && head.bodypart_features)
							var/datum/bodypart_feature/hair/head/current_hair = null
							for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
								current_hair = hair_feature
								break

							if(current_hair)
								var/datum/customizer_entry/hair/hair_entry = new()
								hair_entry.hair_color = current_hair.hair_color

								// Preserve gradients and their colors
								if(istype(current_hair, /datum/bodypart_feature/hair/head))
									hair_entry.natural_gradient = current_hair.natural_gradient
									hair_entry.natural_color = current_hair.natural_color
									if(hasvar(current_hair, "hair_dye_gradient"))
										hair_entry.dye_gradient = current_hair.hair_dye_gradient
									if(hasvar(current_hair, "hair_dye_color"))
										hair_entry.dye_color = current_hair.hair_dye_color

								var/datum/bodypart_feature/hair/head/new_hair = new()
								new_hair.set_accessory_type(valid_hairstyles[new_style], hair_entry.hair_color, H)
								hair_choice.customize_feature(new_hair, H, null, hair_entry)

								head.remove_bodypart_feature(current_hair)
								head.add_bodypart_feature(new_hair)
								playsound(src, 'sound/items/flint.ogg', 50, TRUE)
								user.visible_message(span_notice("[user]修整好了[H]的发型。"), span_notice("我修整好了[H == user ? "自己的" : "[H]的"]发型。"))
								H.add_stress(/datum/stressevent/fresh_haircut)

				if("面部毛发")
					var/datum/customizer_choice/bodypart_feature/hair/facial/humanoid/facial_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/facial/humanoid)
					var/list/valid_facial_hairstyles = list()
					for(var/facial_type in facial_choice.sprite_accessories)
						var/datum/sprite_accessory/hair/facial/facial = new facial_type()
						valid_facial_hairstyles[facial.name] = facial_type

					var/new_style = input(user, "选择对方面部毛发样式", "发型修整") as null|anything in valid_facial_hairstyles
					if(new_style)
						user.visible_message(span_notice("[user]开始修整[H]的面部毛发……"), span_notice("我开始修整[H == user ? "自己的" : "[H]的"]面部毛发……"))
						if(!do_after(user, 60 SECONDS, target = H))
							to_chat(user, span_warning("修整被打断了！"))
							return

						var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
						if(head && head.bodypart_features)
							var/datum/bodypart_feature/hair/facial/current_facial = null
							for(var/datum/bodypart_feature/hair/facial/facial_feature in head.bodypart_features)
								current_facial = facial_feature
								break

							if(current_facial)
								var/datum/customizer_entry/hair/facial/facial_entry = new()
								facial_entry.hair_color = current_facial.hair_color
								facial_entry.accessory_type = current_facial.accessory_type

								var/datum/bodypart_feature/hair/facial/new_facial = new()
								new_facial.set_accessory_type(valid_facial_hairstyles[new_style], facial_entry.hair_color, H)
								facial_choice.customize_feature(new_facial, H, null, facial_entry)

								head.remove_bodypart_feature(current_facial)
								head.add_bodypart_feature(new_facial)
								playsound(src, 'sound/items/flint.ogg', 50, TRUE)
								user.visible_message(span_notice("[user]修整好了[H]的面部毛发。"), span_notice("我修整好了[H == user ? "自己的" : "[H]的"]面部毛发。"))
								H.add_stress(/datum/stressevent/fresh_haircut)

				if("修整发型")
					user.visible_message(span_notice("[user]开始整理[H]的头发……"), span_notice("我开始整理[H == user ? "自己的" : "[H]的"]头发……"))
					if(!do_after(user, 15 SECONDS, target = H))
						to_chat(user, span_warning("整理被打断了！"))
						return
					playsound(src, 'sound/items/flint.ogg', 50, TRUE)
					user.visible_message(span_notice("[user]整理好了[H]的头发。"), span_notice("我整理好了[H == user ? "自己的" : "[H]的"]头发。"))
					H.add_stress(/datum/stressevent/fresh_haircut)
			return TRUE
	// If not using snip intent on head/skull or not a human, proceed with normal attack
	if(user.used_intent.type == /datum/intent/snip)
		if(ishuman(M))
			var/mob/living/carbon/human/H = M
			var/list/options = list("发型", "面部毛发", "修整发型")
			var/chosen = input(user, "你想修整什么？", "发型修整") as null|anything in options
			if(!chosen)
				return

			switch(chosen)
				if("发型")
					var/datum/customizer_choice/bodypart_feature/hair/head/humanoid/hair_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/head/humanoid)
					var/list/valid_hairstyles = list()
					for(var/hair_type in hair_choice.sprite_accessories)
						var/datum/sprite_accessory/hair/head/hair = new hair_type()
						valid_hairstyles[hair.name] = hair_type

					var/new_style = input(user, "选择对方发型", "发型修整") as null|anything in valid_hairstyles
					if(new_style)
						user.visible_message(span_notice("[user]开始修整[H]的发型……"), span_notice("我开始修整[H == user ? "自己的" : "[H]的"]发型……"))
						if(!do_after(user, 60 SECONDS, target = H))
							to_chat(user, span_warning("修整被打断了！"))
							return

						var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
						if(head && head.bodypart_features)
							var/datum/bodypart_feature/hair/head/current_hair = null
							for(var/datum/bodypart_feature/hair/head/hair_feature in head.bodypart_features)
								current_hair = hair_feature
								break

							if(current_hair)
								var/datum/customizer_entry/hair/hair_entry = new()
								hair_entry.hair_color = current_hair.hair_color

								// Preserve gradients and their colors
								if(istype(current_hair, /datum/bodypart_feature/hair/head))
									hair_entry.natural_gradient = current_hair.natural_gradient
									hair_entry.natural_color = current_hair.natural_color
									if(hasvar(current_hair, "hair_dye_gradient"))
										hair_entry.dye_gradient = current_hair.hair_dye_gradient
									if(hasvar(current_hair, "hair_dye_color"))
										hair_entry.dye_color = current_hair.hair_dye_color

								var/datum/bodypart_feature/hair/head/new_hair = new()
								new_hair.set_accessory_type(valid_hairstyles[new_style], hair_entry.hair_color, H)
								hair_choice.customize_feature(new_hair, H, null, hair_entry)

								head.remove_bodypart_feature(current_hair)
								head.add_bodypart_feature(new_hair)
								playsound(src, 'sound/items/flint.ogg', 50, TRUE)
								user.visible_message(span_notice("[user]修整好了[H]的发型。"), span_notice("我修整好了[H == user ? "自己的" : "[H]的"]发型。"))
								H.add_stress(/datum/stressevent/fresh_haircut)

				if("面部毛发")
					var/datum/customizer_choice/bodypart_feature/hair/facial/humanoid/facial_choice = CUSTOMIZER_CHOICE(/datum/customizer_choice/bodypart_feature/hair/facial/humanoid)
					var/list/valid_facial_hairstyles = list()
					for(var/facial_type in facial_choice.sprite_accessories)
						var/datum/sprite_accessory/hair/facial/facial = new facial_type()
						valid_facial_hairstyles[facial.name] = facial_type

					var/new_style = input(user, "选择对方面部毛发样式", "发型修整") as null|anything in valid_facial_hairstyles
					if(new_style)
						user.visible_message(span_notice("[user]开始修整[H]的面部毛发……"), span_notice("我开始修整[H == user ? "自己的" : "[H]的"]面部毛发……"))
						if(!do_after(user, 60 SECONDS, target = H))
							to_chat(user, span_warning("修整被打断了！"))
							return

						var/obj/item/bodypart/head/head = H.get_bodypart(BODY_ZONE_HEAD)
						if(head && head.bodypart_features)
							var/datum/bodypart_feature/hair/facial/current_facial = null
							for(var/datum/bodypart_feature/hair/facial/facial_feature in head.bodypart_features)
								current_facial = facial_feature
								break

							if(current_facial)
								var/datum/customizer_entry/hair/facial/facial_entry = new()
								facial_entry.hair_color = current_facial.hair_color
								facial_entry.accessory_type = current_facial.accessory_type

								var/datum/bodypart_feature/hair/facial/new_facial = new()
								new_facial.set_accessory_type(valid_facial_hairstyles[new_style], facial_entry.hair_color, H)
								facial_choice.customize_feature(new_facial, H, null, facial_entry)

								head.remove_bodypart_feature(current_facial)
								head.add_bodypart_feature(new_facial)
								playsound(src, 'sound/items/flint.ogg', 50, TRUE)
								user.visible_message(span_notice("[user]修整好了[H]的面部毛发。"), span_notice("我修整好了[H == user ? "自己的" : "[H]的"]面部毛发。"))
								H.add_stress(/datum/stressevent/fresh_haircut)

				if("修整发型")
					user.visible_message(span_notice("[user]开始整理[H]的头发……"), span_notice("我开始整理[H == user ? "自己的" : "[H]的"]头发……"))
					if(!do_after(user, 15 SECONDS, target = H))
						to_chat(user, span_warning("整理被打断了！"))
						return
					playsound(src, 'sound/items/flint.ogg', 50, TRUE)
					user.visible_message(span_notice("[user]整理好了[H]的头发。"), span_notice("我整理好了[H == user ? "自己的" : "[H]的"]头发。"))
					H.add_stress(/datum/stressevent/fresh_haircut)
			return
	return ..()

/obj/item/rogueweapon/huntingknife/attack_obj(obj/O, mob/living/user)
	if(user.used_intent.type == /datum/intent/snip && isitem(O))
		var/obj/item/item = O
		var/skill = user.get_skill_level(/datum/skill/craft/sewing)
		if(item.try_salvage(user, skill, skill))
			return
	return ..()

/// TEMPLAR KNIVES

/obj/item/rogueweapon/huntingknife/idagger/steel/astrata
	name = "曙光使者"
	desc = "一柄以太阳暴君之名锻造的利刃。锋芒耀眼，刃上流光闪烁。\
	只待女神一声令下。"
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "astrata_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/kris/ravox
	name = "凯旋余响"
	desc = "相传拉沃克斯斩杀格拉加尔之时，万千把剑应声而碎。\
	战神亲手将碎片重铸为短刃，赐予麾下最恪守荣誉的信徒。\
	这把匕首也循此法，以巨剑的断刃重铸，再辅以圣钢淬炼。\n\n\
	断裂，重铸，淬炼。"
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "ravox_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/kris/malum
	name = "烬舌"
	desc = "一把刃身起伏如波的匕首，弧度异乎寻常。要在短刃上锻出这样的弧线并使其不走形，\
	足见铁匠技艺之精湛。玛勒姆定会青睐这样的利刃。"
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "malum_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/dendor
	name = "荆棘之牙"
	desc = "一把用风精灵体内取出的心材和疯狂元素生物的残骸制成的匕首。\
	这两样材料照理都做不出一把像样的利刃，可它的握柄坚如乌木，刃口利如黑曜石，\
	刀身更是结实如钢。看来疯狂之中或许也有章法。"
	possible_item_intents = list(/datum/intent/dagger/cut/rend, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch)
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "dendor_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/abyssor
	name = "暗流之牙"
	desc = "一把凶悍的弯刃匕首，以深海怪物的鲜血淬火，再用钢包裹其骨，锻成刀柄。\
	弯刃锋利，宰杀剥皮都轻而易举。既是实用的工具，也是致命的武器。"
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "abyssor_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/necra_osteotome
	name = "凿骨刀"
	desc = "一把令人毛骨悚然的砍刀。刀柄取自一截人类脊椎，内有钢制刀茎加固。\
	它提醒你，凡人皆有一死。"
	possible_item_intents = list(/datum/intent/dagger/cut/rend, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch)
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "necra_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/noc_twilight
	name = "暮光之牙"
	desc = "一柄形似圆盘匕首的大刃。圆盘匕首很少用来投掷，这柄刀却在掷出时轻得出奇，握在手里又沉稳刚硬。\
	诺克的信徒用着很是顺手。"
	possible_item_intents = list(/datum/intent/dagger/thrust/quick, /datum/intent/dagger/cut, /datum/intent/dagger/thrust/pick/rondel, /datum/intent/dagger/sucker_punch)
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "noc_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/rondel/eora_misericorde
	name = "慈悲匕首"
	desc = "一把供副手持握的格挡匕首，也可用来赐予手下败将最后的慈悲。\
	伊欧拉以爱庇佑，以恩典赦罪。"
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "eora_dagger"

/obj/item/rogueweapon/huntingknife/idagger/steel/devilsknife
	name = "魔鬼之刀"
	desc = "形状更像一柄镰刀。相传赛利克斯曾在赌局中从一位大魔鬼手里赢来这种刀。\
	这些只是简陋的仿品，刀刃上还挂着叮当作响的小铃铛。"
	possible_item_intents = list(/datum/intent/dagger/cut/rend, /datum/intent/dagger/chop/cleaver, /datum/intent/dagger/cut/heavy, /datum/intent/dagger/sucker_punch)
	icon = 'icons/roguetown/weapons/templar_daggers32.dmi'
	icon_state = "devilsknife"

