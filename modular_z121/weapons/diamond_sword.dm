// 剑身图取自用户提供的《Minecraft》钻石剑（Mojang Studios），入鞘图沿用本项目的三种剑鞘。
/obj/item/rogueweapon/sword/diamond
	name = "钻石剑"
	desc = "看起来和周围格格不入的武器，来自遥远的异乡，据说制造它的材料只需要一根木棍加两个多佩尔石？怎么可能"
	icon = 'modular_z121/weapons/diamond_sword.dmi'
	icon_state = "diamond_sword"
	item_state = "diamond_sword"
	sheathe_icon = "diamond_sword"
	force = 27
	force_wielded = 32
	wdefense = 6
	max_integrity = 1561
	max_blade_int = 1561
	possible_item_intents = list(/datum/intent/sword/cut/arming/diamond, /datum/intent/sword/thrust/arming/diamond, /datum/intent/sword/strike)
	gripped_intents = list(/datum/intent/sword/cut/arming/diamond, /datum/intent/sword/thrust/arming/diamond, /datum/intent/sword/strike)
	smeltresult = null
	// 仅由管理员生成。贤者之石按初始售价筛选可造物品。
	sellprice = 0
	static_price = TRUE

// 通用估价会给无配方的变种补上父类的售价。
/obj/item/rogueweapon/sword/diamond/get_real_price()
	return 0

/datum/intent/sword/cut/arming/diamond
	penfactor = PEN_MEDIUM

/datum/intent/sword/thrust/arming/diamond
	penfactor = PEN_HEAVY
