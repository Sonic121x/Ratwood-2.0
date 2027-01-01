// 剑身图取自用户提供的《Minecraft》钻石剑（Mojang Studios），入鞘图沿用本项目的三种剑鞘。
/obj/item/rogueweapon/sword/diamond
	name = "钻石剑"
	desc = "青绿色的剑刃从深色护手一路延伸到剑尖。凑近看，连刃口都是一格一格的。"
	icon = 'modular_z121/weapons/diamond_sword.dmi'
	icon_state = "diamond_sword"
	item_state = "diamond_sword"
	sheathe_icon = "diamond_sword"
	force = 27
	force_wielded = 32
	wdefense = 6
	max_integrity = 450
	max_blade_int = 450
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
