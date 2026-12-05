/// INTENT DATUMS	v
/datum/intent/katar/cut
	name = "切割"
	icon_state = "incut"
	attack_verb = list("切开", "挥砍")
	animname = "cut"
	blade_class = BCLASS_CUT
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_LIGHT
	chargetime = 0
	swingdelay = 0
	damfactor = 1.2
	clickcd = CLICK_CD_QUICK
	item_d_type = "slash"

/datum/intent/katar/thrust
	name = "突刺"
	icon_state = "instab"
	attack_verb = list("突刺")
	animname = "stab"
	blade_class = BCLASS_STAB
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_LIGHT
	chargetime = 0
	clickcd = CLICK_CD_QUICK
	item_d_type = "stab"

/datum/intent/axe/chop/arbelos
	damfactor = 1.3
	clickcd = CLICK_CD_QUICK //Quicker than a conventional axe, but slower than a katar.

/datum/intent/axe/cut/arbelos
	damfactor = 1.15
	clickcd = CLICK_CD_FAST //Same speed as a katar, but with reduced penetration and half-damage. Main appeal's the chopper.

/datum/intent/katar/thrust/arbelos
	penfactor = PEN_LIGHT
	damfactor = 0.8
	clickcd = CLICK_CD_QUICK //Slower than a regular thrust, with slightly less penetration and damage. Inverse to the katar.

//Weaponry.

/obj/item/rogueweapon/katar
	slot_flags = ITEM_SLOT_HIP
	force = 24
	possible_item_intents = list(/datum/intent/katar/cut, /datum/intent/katar/thrust)
	name = "拳刃"
	desc = "一柄架于持用者拳上的钢刃，常见于精通徒手搏斗之人手中。"
	icon_state = "katar"
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	gripsprite = FALSE
	wlength = WLENGTH_SHORT
	w_class = WEIGHT_CLASS_SMALL
	parrysound = list('sound/combat/parry/bladed/bladedsmall (1).ogg','sound/combat/parry/bladed/bladedsmall (2).ogg','sound/combat/parry/bladed/bladedsmall (3).ogg')
	max_blade_int = 200
	max_integrity = 80
	swingsound = list('sound/combat/wooshes/bladed/wooshsmall (1).ogg','sound/combat/wooshes/bladed/wooshsmall (2).ogg','sound/combat/wooshes/bladed/wooshsmall (3).ogg')
	associated_skill = /datum/skill/combat/unarmed
	pickup_sound = 'sound/foley/equip/swordsmall2.ogg'
	throwforce = 12
	wdefense = 0	//Meant to be used with bracers
	wbalance = WBALANCE_NORMAL
	thrown_bclass = BCLASS_CUT
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/steel
	grid_height = 64
	grid_width = 32
	sharpness_mod = 2	//Can't parry, so it decays quicker on-hit.

/obj/item/rogueweapon/katar/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.4,"sx" = -7,"sy" = -4,"nx" = 7,"ny" = -4,"wx" = -3,"wy" = -4,"ex" = 1,"ey" = -4,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 110,"sturn" = -110,"wturn" = -110,"eturn" = 110,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/katar/bronze/gladiator
	name = "阿尔贝洛斯"
	icon_state = "bronzescissor"
	item_state = "bronzescissor"
	desc = "一枚磨利的斧头，被装在一只青铜护手之上。它在千禧之交于幽暗地域的角斗竞技场中 \
	流行起来，  在格挡来袭打击与劈开头颅这两件事上，它都胜过拳刃。然而，连接斧头 \
	与护手的木柄十分脆弱；  只需一记精准的打击，就足以让这件武器彻底失去威胁。"
	wdefense = 5 //Much higher than usual for most unarmed weapons..
	max_integrity = 150 //..and tougher, too.
	max_blade_int = 150 // Reduced sharpness, however, as a result. Such a weapon is built for gladitorial combat, not the rigors of the wilderness. Keep it sharpened
	possible_item_intents = list(/datum/intent/axe/chop/arbelos, /datum/intent/axe/cut/arbelos, /datum/intent/katar/thrust/arbelos)
	thrown_bclass = BCLASS_CHOP

/obj/item/rogueweapon/katar/abyssor
	name = "“气压创伤”"
	desc = "来自海中异兽的赠礼。这只利爪被磨出了阴毒锋锐的刃口。"
	icon_state = "abyssorclaw"
	force = 27
	max_integrity = 80

// swapped from katar to pata cause it's cool. Otherwise indentical
/obj/item/rogueweapon/katar/bronze
	name = "青铜拳刃"
	desc = "护手与匕首融为一体的青铜兵器，架于持用者拳上。常见于精通徒手搏斗之人手中。"
	icon_state = "pata_bronze"
	force = 21 //-3 damage malus, same as the knuckles.
	max_integrity = 80
	smeltresult = /obj/item/ingot/bronze

/obj/item/rogueweapon/katar/punchdagger
	name = "冲拳匕首"
	desc = "一种结合了兹班图拳刃握持结构与西境普赛顿“骑士杀手”杀伤能力的武器。它可以系在手腕上。"
	slot_flags = ITEM_SLOT_WRISTS
	max_integrity = 120		//Steel dagger -30
	force = 15		//Steel dagger -5
	throwforce = 8
	wdefense = 0	//Hell no!
	thrown_bclass = BCLASS_STAB
	possible_item_intents = list(/datum/intent/dagger/thrust, /datum/intent/dagger/thrust/pick)
	icon_state = "plug"

/obj/item/rogueweapon/katar/punchdagger/frei
	name = "维夫特卡"
	desc = "一种兹瓦尔特基式的冲拳匕首，最初是为在徒手斗殴中与兽人抗衡而设计。它的锯齿边缘与更长、更细的尖锋，都是为了将痛楚最大化，因而得名「开瓶钻」；这一把还带着瑟伦迪尼日纳的旗色。可佩戴在戒指栏位。"
	force = 18
	icon_state = "freiplug"
	slot_flags = ITEM_SLOT_RING
	icon = 'icons/roguetown/weapons/special/freifechter32.dmi'
	possible_item_intents = list(/datum/intent/dagger/thrust, /datum/intent/dagger/thrust/pick, /datum/intent/mace/smash)

/obj/item/rogueweapon/katar/punchdagger/aav
	name = "阿夫尼克冲拳匕首"
	desc = "一种阿夫尼克式的冲拳匕首，最初是为在徒手斗殴中与兽人抗衡而设计。它的锯齿边缘与更长、更细的尖锋，都是为了将痛楚最大化，因而得名「开瓶钻」；这一把则采用了草原人的旗帜配色。可佩戴在戒指栏位。"
	icon_state = "avplug"
	slot_flags = ITEM_SLOT_RING

/obj/item/rogueweapon/katar/psydon
	name = "普赛顿拳刃"
	desc = "这是一种自云游僧侣手中传出的异域武器，其设计对奥塔瓦正教会而言颇为玄秘。它特别照顾了使用者的拳部防护：自尖端至刃缘皆为镶银钢材，中央又由祂的圣十字加固，弯曲护肩还能让持用者以刃身引导来袭打击。"
	icon_state = "psykatar"
	force = 19
	wdefense = 3
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silverblessed

/obj/item/rogueweapon/katar/psydon/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_PSYDONIAN,\
		added_force = 0,\
		added_blade_int = 0,\
		added_int = 50,\
		added_def = 2,\
	)

//Claws. God, I hate these.
/obj/item/rogueweapon/handclaw
	slot_flags = ITEM_SLOT_HIP
	name = "铁猎犬爪"
	desc = "一对大幅弯曲的利爪，仿照荒野猛兽的爪形打造，专为撕开裸露血肉 \
			而生。它也见证着铁锤堡人世代敬奉强兽的传统。"
	icon_state = "ironclaws"
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	wdefense = 5
	force = 30
	possible_item_intents = list(/datum/intent/claw/cut/iron, /datum/intent/claw/lunge/iron, /datum/intent/claw/rend)
	wbalance = WBALANCE_NORMAL
	max_blade_int = 300
	max_integrity = 200
	gripsprite = FALSE
	parrysound = list('sound/combat/parry/bladed/bladedthin (1).ogg', 'sound/combat/parry/bladed/bladedthin (2).ogg', 'sound/combat/parry/bladed/bladedthin (3).ogg')
	swingsound = list('sound/combat/wooshes/bladed/wooshmed (1).ogg','sound/combat/wooshes/bladed/wooshmed (2).ogg','sound/combat/wooshes/bladed/wooshmed (3).ogg')
	swingsound = BLADEWOOSH_SMALL
	wlength = WLENGTH_NORMAL
	w_class = WEIGHT_CLASS_NORMAL
	associated_skill = /datum/skill/combat/unarmed
	pickup_sound = 'sound/foley/equip/swordsmall2.ogg'
	throwforce = 12
	thrown_bclass = BCLASS_CUT
	anvilrepair = /datum/skill/craft/weaponsmithing
	smeltresult = /obj/item/ingot/iron
	grid_height = 96
	grid_width = 32

/obj/item/rogueweapon/handclaw/steel
	name = "钢螳螂爪"
	desc = "一对钢制利爪。铁锤堡人不自行锻钢，这样的爪刃在当地相当少见。\
			 更长的刃部带来了更优秀的防御能力，但额外重量也拖慢了它们。"
	icon_state = "steelclaws"
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	wdefense = 6
	force = 35
	possible_item_intents = list(/datum/intent/claw/cut/steel, /datum/intent/claw/lunge/steel, /datum/intent/claw/rend/steel)
	wbalance = WBALANCE_HEAVY
	max_blade_int = 180
	max_integrity = 200
	smeltresult = /obj/item/ingot/steel
	sharpness_mod = 2

/obj/item/rogueweapon/handclaw/hammerhold
	name = "劫掠者兽爪"
	desc = "一对由北境空原的扎伊兰萨满以骨材加固锻成的独特铁爪。它们的特殊设计有助于 \
			滑入甲片缝隙之间，而轻巧重量也支持迅猛凶狠的连斩。  '见到那四爪之形，便算见 \
			到了北境真正的危险。不是人，也不是土地，而是野兽。在它们眼里，我们皆是猎物。'"
	icon_state = "hammerholdclaws"
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	wdefense = 3
	force = 25
	possible_item_intents = list(/datum/intent/claw/cut/hammerhold, /datum/intent/claw/lunge/hammerhold, /datum/intent/claw/rend)
	wbalance = WBALANCE_SWIFT
	max_blade_int = 200
	max_integrity = 200

/obj/item/rogueweapon/handclaw/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.4,"sx" = -7,"sy" = -4,"nx" = 7,"ny" = -4,"wx" = -3,"wy" = -4,"ex" = 1,"ey" = -4,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 110,"sturn" = -110,"wturn" = -110,"eturn" = 110,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/handclaw/blacksteel
	name = "黑钢鹰爪"
	desc = "一对华丽的黑钢鹰爪。尽管北境之土对黑钢并不熟悉，但他们却熟知一种声誉惊人相似 \
			的合金；黑过漆黑，不可思议地坚固，据传是神圣物质的残余。 这种武器曾被一位菲亚 \
			尔的传奇冠军所挥舞——其英勇，虽已被时光遗忘，却仍在他们所拯救的世界中回响。  \
			</br>'在此余波中，我知罗网何时布下，但事实是，我悔恨我所遗弃的一切！'"
	icon_state = "bskatarclaw"
	icon = 'icons/roguetown/weapons/unarmed32.dmi'
	wdefense = 8
	force = 35
	possible_item_intents = list(/datum/intent/claw/cut/hammerhold, /datum/intent/claw/lunge/hammerhold, /datum/intent/claw/rend)
	wbalance = WBALANCE_HEAVY
	max_blade_int = 350
	smeltresult = /obj/item/ingot/blacksteel
	sharpness_mod = 2

/datum/intent/claw/lunge
	name = "突进"
	icon_state = "inimpale"
	attack_verb = list("突进刺击")
	animname = "stab"
	blade_class = BCLASS_STAB
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')

/datum/intent/claw/lunge/iron
	damfactor = 1.2
	swingdelay = 8
	clickcd = CLICK_CD_MELEE
	penfactor = PEN_MEDIUM

/datum/intent/claw/lunge/steel
	damfactor = 1.2
	swingdelay = 12
	clickcd = CLICK_CD_HEAVY
	penfactor = PEN_MEDIUM

/datum/intent/claw/lunge/hammerhold
	damfactor = 1.1
	swingdelay = 5
	clickcd = 10
	penfactor = PEN_MEDIUM

/datum/intent/claw/cut
	name = "切割"
	icon_state = "incut"
	attack_verb = list("切开", "挥砍")
	animname = "cut"
	blade_class = BCLASS_CUT
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	item_d_type = "slash"
	demolition_mod = 0.05

/datum/intent/claw/cut/iron
	penfactor = PEN_LIGHT
	swingdelay = 8
	damfactor = 1.4
	clickcd = CLICK_CD_HEAVY

/datum/intent/claw/cut/steel
	penfactor = PEN_LIGHT
	swingdelay = 4
	damfactor = 1.3
	clickcd = CLICK_CD_HEAVY

/datum/intent/claw/cut/hammerhold
	penfactor = PEN_LIGHT
	swingdelay = 0
	damfactor = 1.1
	clickcd = CLICK_CD_MELEE

/datum/intent/claw/rend
	name = "撕裂"
	icon_state = "inrend"
	attack_verb = list("撕裂")
	animname = "cut"
	blade_class = BCLASS_CHOP
	reach = 1
	penfactor = PEN_NONE
	damfactor = 2.5
	clickcd = CLICK_CD_HEAVY
	no_early_release = TRUE
	hitsound = list('sound/combat/hits/bladed/genslash (1).ogg', 'sound/combat/hits/bladed/genslash (2).ogg', 'sound/combat/hits/bladed/genslash (3).ogg')
	item_d_type = "slash"
	misscost = 10
	intent_intdamage_factor = 0.05
	sharpness_penalty = 2

/datum/intent/claw/rend/steel
	damfactor = 3

/obj/item/rogueweapon/katar/drakkyrmaw
	name = "金龙之口"
	desc = "黄金的巨口，无穷的牙齿。你知道这是什么。<br> <br>你还记得自己挣到的第一枚玛门吗？从那一刻起，你的脉搏就与世间的财富一同跳动。你成了这头活兽的一部分，可曾掂量过那枚钱的分量？你还记得它吗，还是它早已被淹没？若想继续做巨兽的一部分，免于沦为饲料，只有一条路。杀。用交易，用税，用刀——杀。"
	icon_state = "drakkyrfist"
	possible_item_intents = list(/datum/intent/katar/cut, /datum/intent/katar/thrust, /datum/intent/katar/lirvasbite)
	wdefense = 6 //lil boost
	special = /datum/special_intent/drakkyrmaw_bite
	max_blade_int = 300
	max_integrity = 300
	force = 27
	unenchantable = TRUE

/datum/intent/katar/lirvasbite //snowflake intent
	name = "剜咬"
	icon_state = "instrike"
	attack_verb = list("剜咬", "咬穿")
	animname = "bite"
	blade_class = BCLASS_BITE //i really hope this shit's going to work well
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = 25
	swingdelay = 1 SECONDS
	damfactor = 1.5 //bites you bites you bites yo
	clickcd = CLICK_CD_MASSIVE
	item_d_type = "stab"
