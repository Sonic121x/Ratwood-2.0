/obj/item/rogueweapon/pick
	force = 17
	force_wielded = 21
	possible_item_intents = list(/datum/intent/pick/bad)
	gripped_intents = list(/datum/intent/pick)
	name = "铁镐"
	desc = "这件工具是在幽暗深处采矿的必需品。"
	icon_state = "pick"
	icon = 'icons/roguetown/weapons/tools.dmi'
	sharpness = IS_BLUNT
	//dropshrink = 0.8
	wlength = WLENGTH_NORMAL
	max_integrity = 400
	slot_flags = ITEM_SLOT_HIP
	toolspeed = 1
	associated_skill = /datum/skill/labor/mining
	smeltresult = /obj/item/ingot/iron
	grid_width = 64
	grid_height = 64
	is_tool = TRUE

/obj/item/rogueweapon/pick/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -11,"sy" = -8,"nx" = 12,"ny" = -8,"wx" = -5,"wy" = -8,"ex" = 6,"ey" = -8,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 90,"sturn" = -90,"wturn" = -90,"eturn" = 90,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.7,"sx" = 5,"sy" = -4,"nx" = -5,"ny" = -4,"wx" = -5,"wy" = -3,"ex" = 7,"ey" = -4,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -45,"sturn" = 45,"wturn" = -45,"eturn" = 45,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.5,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/pick/steel
	name = "钢镐"
	desc = "它有加固的握柄和坚固的镐柄，是深入黑暗矿脉时更为上乘的工具。"
	force = 21
	force_wielded = 28
	icon_state = "steelpick"
	possible_item_intents = list(/datum/intent/pick/bad)
	gripped_intents = list(/datum/intent/pick)
	max_integrity = 600
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/pick/bronze
	name = "军团斧镐"
	desc = "所谓的“军团士兵工具”；虽已过时，却仍因用途广泛而备受喜爱。青铜斧刃与镐尖相结合，让它既能应付地表劳作，也能胜任地下作业。"
	force = 20
	force_wielded = 25
	icon_state = "bronzepick"
	possible_item_intents = list(/datum/intent/pick/bad, /datum/intent/axe/chop, /datum/intent/axe/cut, MACE_STRIKE)
	gripped_intents = list(/datum/intent/pick, /datum/intent/axe/chop, /datum/intent/till, /datum/intent/flailthresh)
	max_integrity = 500
	max_blade_int = 225
	sharpness = IS_SHARP
	smeltresult = /obj/item/ingot/bronze

/obj/item/rogueweapon/pick/woodcutter/dolabra
	name = "调试用长柄军团斧镐"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "copperdolabra"
	gripsprite = TRUE
	force = 28
	force_wielded = 32
	desc = "你不该看到这个东西，去喊程序员吧！"
	dropshrink = 0.7
	possible_item_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/bash/dolabra, /datum/intent/pick)
	gripped_intents = list(/datum/intent/axe/cut/long/dolabra, /datum/intent/axe/chop/long/woodcutter, /datum/intent/axe/bash/dolabra, /datum/intent/pick/ranged/dolabra)
	max_integrity = 750
	max_blade_int = 550
	associated_skill = /datum/skill/combat/axes
	wlength = WLENGTH_LONG
	w_class = WEIGHT_CLASS_BULKY
	slot_flags = ITEM_SLOT_BACK		//Needs to go on back.
	sharpness = IS_SHARP
	resistance_flags = FIRE_PROOF
	inhand_x_dimension = 64
	inhand_y_dimension = 64
	bigboy = TRUE
	special = /datum/special_intent/greatsword_swing

/obj/item/rogueweapon/pick/woodcutter/dolabra/copper
	name = "铜制军团斧镐"
	force = 15
	force_wielded = 18
	desc = "一柄长柄军团斧镐，长握柄由硬化橡木雕成。这一柄的斧刃由纯铜制成，看上去相当单薄，其后是一根长镐尖。"
	max_integrity = 250
	max_blade_int = 250
	possible_item_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/bash/dolabra, /datum/intent/pick)
	gripped_intents = list(/datum/intent/axe/cut/long/dolabra/copper, /datum/intent/axe/chop/long/woodcutter, /datum/intent/axe/bash/dolabra/copper, /datum/intent/pick/ranged/dolabra/copper)
	wdefense = 3
	wdefense_wbonus = 2
	smeltresult = /obj/item/ingot/copper

/obj/item/rogueweapon/pick/woodcutter/dolabra/iron
	name = "铁制军团斧镐"
	icon_state = "irondolabra"
	force = 22
	force_wielded = 28
	desc = "一柄长柄军团斧镐，长握柄由硬化橡木雕成。这一柄的斧刃由纯铁精工打造，臻于完美。\
	其后的镐尖修长锋利，针尖般锐利地立在斧刃之后。"
	max_integrity = 400
	max_blade_int = 350
	wdefense = 4
	wdefense_wbonus = 2
	smeltresult = /obj/item/ingot/iron

/obj/item/rogueweapon/pick/woodcutter/dolabra/albranze
	name = "阿尔青铜军团斧镐"
	icon_state = "bronzedolabra"
	desc = "一柄长柄军团斧镐，长握柄由硬化橡木雕成。这一柄的斧刃由珍贵的阿尔布朗兹制成——那是明矾与青铜的昂贵合金，据传比钢更坚固。\
	其后的镐尖同样锋利，硬度胜过普赛多尼亚最强的各种钢合金。"
	wdefense = 6
	wdefense_wbonus = 2
	smeltresult = /obj/item/ingot/bronze

/obj/item/rogueweapon/pick/woodcutter/dolabra/steel
	name = "钢制军团斧镐"
	icon_state = "steeldolabra"
	force = 24
	force_wielded = 30
	desc = "军团斧镐近来的新产物，这一柄以钢而非惯用的阿尔布朗兹制成，配有一面现代钢打磨出的斧刃，刃口锋利得邪乎，强度似乎不输旧款。\
	然而它背后的镐尖已不复当年之勇；看来到头来，阿尔布朗兹仍自有其用处，深受普赛多尼亚各地工程师的青睐。"
	max_integrity = 490
	max_blade_int = 450
	wdefense = 5
	wdefense_wbonus = 2
	smeltresult = /obj/item/ingot/steel

/obj/item/rogueweapon/pick/woodcutter/dolabra/silver
	name = "银制军团斧镐"
	icon_state = "silverdolabra"
	force = 24 // same as steel should be lowered if this becomes a problem
	force_wielded = 30
	desc = "为满足工程师与矿工在危机时刻以银制武器武装自身的需求而开发。这柄以纯圣银锻造的军团斧镐，是所有遭遇它的异民的克星。\
	一面锋利得邪乎的银斧刃，配上一根同样锋利的镐尖；见到这件武器的人都会在它面前退缩。"
	max_integrity = 500
	max_blade_int = 450
	wdefense = 6
	wdefense_wbonus = 2
	is_silver = TRUE
	smeltresult = /obj/item/ingot/silver

/obj/item/rogueweapon/pick/woodcutter/dolabra/silver/ComponentInitialize()
	AddComponent(\
		/datum/component/silverbless,\
		pre_blessed = BLESSING_NONE,\
		silver_type = SILVER_TENNITE,\
		added_force = 0,\
		added_blade_int = 50,\
		added_int = 50,\
		added_def = 2,\
	)

/obj/item/rogueweapon/pick/woodcutter/dolabra/gold
	name = "金制军团斧镐"
	icon_state = "golddolabra"
	force = 34
	force_wielded = 42 // OUCH
	desc = "一柄以纯金打造的军团斧镐，更多是为了炫耀；若你还能称它为武器或工具的话，它在战场内外都毫无实用价值。\
	配有斧刃与一根纯金长镐尖，柄身则是纯银——这东西真该留在你发现它的展示架上。"
	max_integrity = 50 //you won't be using this in combat ever
	max_blade_int = 75 // will retain its blade however
	possible_item_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/bash/dolabra, /datum/intent/pick)
	gripped_intents = list(/datum/intent/axe/cut/long/dolabra/gold, /datum/intent/axe/chop/long/woodcutter, /datum/intent/axe/bash/dolabra/gold, /datum/intent/pick/ranged/dolabra/gold)
	smeltresult = /obj/item/ingot/gold

/obj/item/rogueweapon/pick/woodcutter/dolabra/blacksteel
	name = "黑钢军团斧镐"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "blacksteeldolabra"
	desc = "一柄以黑钢打造的军团斧镐，这是你能产出的材料所能达到的巅峰；它是阿尔布朗兹军团斧镐的精炼版本，更为精致，也更为坚固。\
	配有一面锋利如剃刀的斧刃与一根针尖般细的纯黑钢镐尖，无论你拿它去对付什么，这件工具都撑得住。"
	force = 30
	force_wielded = 34
	max_integrity = 1000 // more than a blacksteel pickaxe
	wdefense = 6
	wdefense_wbonus = 3
	possible_item_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/bash/dolabra/pioneer, /datum/intent/pick)
	gripped_intents = list(/datum/intent/axe/cut/long/dolabra/pioneer, /datum/intent/axe/chop/long/woodcutter/pioneer, /datum/intent/axe/bash/dolabra/pioneer, /datum/intent/pick/ranged/dolabra/pioneer)
	smeltresult = /obj/item/ingot/blacksteel

/obj/item/rogueweapon/pick/woodcutter/dolabra/pioneer
	name = "镀金军团斧镐"
	icon = 'icons/roguetown/weapons/64.dmi'
	icon_state = "eleonora"
	desc = "一柄长柄军团斧镐，握柄由硬化枫木雕成。磨损的黑钢斧刃早已失去漆光，刃后伸出一根长镐尖。柄身饰有金色加固箍，顶端装着沉重的金制锤头。"
	force = 30
	force_wielded = 34
	max_integrity = 1000
	wdefense = 8
	wdefense_wbonus = 3
	possible_item_intents = list(/datum/intent/axe/cut, /datum/intent/axe/chop, /datum/intent/axe/bash/dolabra/pioneer, /datum/intent/pick)
	gripped_intents = list(/datum/intent/axe/cut/long/dolabra/pioneer, /datum/intent/axe/chop/long/woodcutter/pioneer, /datum/intent/axe/bash/dolabra/pioneer, /datum/intent/pick/ranged/dolabra/pioneer)
	special = /datum/special_intent/greatsword_swing
	smeltresult = /obj/item/ingot/gold


/datum/intent/axe/cut/long/dolabra/copper //its copper so it gets even less demolition modifiers
	demolition_mod = 2

/datum/intent/axe/bash/dolabra/copper
	demolition_mod = 2

/datum/intent/pick/ranged/dolabra/copper
	demolition_mod = 2

/datum/intent/axe/cut/long/dolabra
	demolition_mod = 4

/datum/intent/axe/bash/dolabra
	demolition_mod = 4

/datum/intent/pick/ranged/dolabra
	demolition_mod = 4

/datum/intent/axe/cut/long/dolabra/pioneer
	demolition_mod = 7

/datum/intent/axe/bash/dolabra/pioneer
	demolition_mod = 7

/datum/intent/pick/ranged/dolabra/pioneer
	demolition_mod = 7

/datum/intent/axe/cut/long/dolabra/gold
	demolition_mod = 10

/datum/intent/axe/bash/dolabra/gold
	demolition_mod = 10

/datum/intent/pick/ranged/dolabra/gold
	demolition_mod = 10

/obj/item/rogueweapon/pick/woodcutter/dolabra/getonmobprop(tag)
	. = ..()
	if(tag)
		switch(tag)
			if("gen")
				return list("shrink" = 0.6,"sx" = -7,"sy" = 2,"nx" = 7,"ny" = 3,"wx" = -2,"wy" = 1,"ex" = 1,"ey" = 1,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = -38,"sturn" = 37,"wturn" = 30,"eturn" = -30,"nflip" = 0,"sflip" = 8,"wflip" = 8,"eflip" = 0)
			if("wielded")
				return list("shrink" = 0.6,"sx" = 5,"sy" = -3,"nx" = -5,"ny" = -2,"wx" = -5,"wy" = -1,"ex" = 5,"ey" = -2,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0,"nturn" = 7,"sturn" = -7,"wturn" = 16,"eturn" = -22,"nflip" = 8,"sflip" = 0,"wflip" = 8,"eflip" = 0)
			if("onbelt")
				return list("shrink" = 0.3,"sx" = -2,"sy" = -5,"nx" = 4,"ny" = -5,"wx" = 0,"wy" = -5,"ex" = 2,"ey" = -5,"nturn" = 0,"sturn" = 0,"wturn" = 0,"eturn" = 0,"nflip" = 0,"sflip" = 0,"wflip" = 0,"eflip" = 0,"northabove" = 0,"southabove" = 1,"eastabove" = 1,"westabove" = 0)

/obj/item/rogueweapon/pick/blacksteel
	name = "黑钢镐"
	desc = "它泛着银黑色的微光，是矿工深入黑暗时所用的名贵工具。"
	possible_item_intents = list(/datum/intent/pick/bad)
	gripped_intents = list(/datum/intent/pick)
	force = 25
	force_wielded = 32
	icon_state = "blacksteelpick1"
	item_state = "blacksteelpick1"
	max_integrity = 800
	smeltresult = /obj/item/ingot/blacksteel

/obj/item/rogueweapon/pick/stone
	name = "石镐"
	desc = "石头对上尖石，究竟谁更胜一筹？"
	force = 12
	force_wielded = 17
	icon_state = "stonepick"
	possible_item_intents = list(/datum/intent/pick/bad)
	gripped_intents = list(/datum/intent/pick)
	max_integrity = 250
	smeltresult = null

/obj/item/rogueweapon/pick/decrepit
	name = "衰朽镐"
	desc = "一把锻造青铜制成的凿镐，曾被用来采集铸造某种古老合金所需的矿石；而那一切都在她升格之后湮没了。"
	force = 12
	force_wielded = 17
	icon_state = "apick"
	possible_item_intents = list(/datum/intent/pick/bad)
	gripped_intents = list(/datum/intent/pick)
	max_integrity = 150
	smeltresult = /obj/item/ingot/aaslag
	color = "#bb9696"
	sellprice = 15

/obj/item/rogueweapon/pick/copper
	name = "铜镐"
	desc = "一把铜镐，性能比石镐稍好一些。"
	force = 15
	force_wielded = 19
	icon_state = "cpick"
	max_integrity = 325
	smeltresult = /obj/item/ingot/copper
