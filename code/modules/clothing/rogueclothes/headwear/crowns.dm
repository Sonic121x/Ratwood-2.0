
/obj/item/clothing/head/roguetown/crown/
	sewrepair = FALSE
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/head/roguetown/crown/fakecrown
	no_loot_taint = TRUE
	name = "假王冠"
	desc = "你本不该看到这个。"
	icon_state = "serpcrown"

/obj/item/clothing/head/roguetown/crown/surplus
	no_loot_taint = TRUE
	name = "王冠"
	icon_state = "serpcrowno"
	sellprice = 100
	allowed_race = list(/datum/species/goblinp)
	dropshrink = null

/obj/item/clothing/head/roguetown/crown/byos
	no_loot_taint = TRUE
	name = "远古王冠"
	desc = "乌嘎 恰卡……"
	color = "#ffe6db"
	icon_state = "serpcrowno"
	sellprice = 100
	slot_flags = ITEM_SLOT_HEAD|ITEM_SLOT_MASK
	dropshrink = null

/obj/item/clothing/head/roguetown/crown/sparrowcrown
	no_loot_taint = TRUE
	name = "冠军头环"
	desc = ""
	icon_state = "sparrowcrown"
	//dropshrink = 0
	dynamic_hair_suffix = null
	resistance_flags = FIRE_PROOF | ACID_PROOF
	sellprice = 50

/obj/item/clothing/head/roguetown/nyle
	no_loot_taint = TRUE
	name = "奈尔宝珠"
	icon_state = "nile"
	body_parts_covered = null
	slot_flags = ITEM_SLOT_HEAD
	dynamic_hair_suffix = null
	sellprice = 100
	resistance_flags = FIRE_PROOF
	sewrepair = FALSE
	anvilrepair = /datum/skill/craft/armorsmithing

/obj/item/clothing/head/roguetown/nyle/consortcrown
	name = "镶宝王冠"
	icon_state = "consortcrown"
	item_state = "consortcrown"
	sellprice = 100

/obj/item/clothing/head/roguetown/circlet
	is_gold = TRUE
	no_loot_taint = TRUE
	name = "金色头环"
	icon_state = "circlet"
	item_state = "circlet"
	sewrepair = FALSE
	anvilrepair = /datum/skill/craft/armorsmithing
	nudist_approved = TRUE
	resistance_flags = FIRE_PROOF
	sellprice = 50

/obj/item/clothing/head/roguetown/circlet/diadem_gold
	name = "金冠冕"
	desc = "一顶用黄金打造的奢华冠冕，常让人想起格伦泽尔霍夫特帝国早期的贵族。"
	icon_state = "diadem_g"
	item_state = "diadem_g"
	sellprice = 120
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/head/roguetown/circlet/diadem_silver
	name = "银冠冕"
	desc = "一顶用白银打造的奢华冠冕，常让人想起格伦泽尔霍夫特帝国早期的贵族。"
	icon_state = "diadem_s"
	item_state = "diadem_s"
	sellprice = 90
	smeltresult = /obj/item/ingot/silver
	is_gold = FALSE
	is_silver = TRUE

/obj/item/clothing/head/roguetown/circlet/tiara
	name = "华丽金冠"
	desc = "一顶精巧的金冠，似乎象征着高贵与美貌。相传戴上它的人会得到阿斯特拉塔圣光的祝福。"
	icon_state = "tiara"
	item_state = "tiara"
	sellprice = 120
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/head/roguetown/circlet/headdress_gold
	name = "泽纳金币头饰"
	desc = "一件用泽纳金币串成的华美头饰，轻巧又时髦，深受兹班图贵妇的喜爱。"
	icon_state = "headdress_g"
	item_state = "headdress_g"
	sellprice = 120
	smeltresult = /obj/item/ingot/gold

/obj/item/clothing/head/roguetown/circlet/headdress_silver
	name = "兹利夸银币头饰"
	desc = "一件用兹利夸银币串成的华美头饰，轻巧又时髦，深受兹班图贵妇的喜爱。"
	icon_state = "headdress_s"
	item_state = "headdress_s"
	sellprice = 90
	smeltresult = /obj/item/ingot/silver
	is_gold = FALSE
	is_silver = TRUE

/obj/item/clothing/head/roguetown/circlet/carvedgem
	name = "通用雕刻宝石头环"
	desc = "你本不该看到这个。"
	smeltresult = null
	salvage_result = null

/obj/item/clothing/head/roguetown/circlet/carvedgem/jade
	name = "玉头环"
	desc = "一顶由玉雕成的华美头环。"
	icon_state = "circlet_jade"
	sellprice = 65

/obj/item/clothing/head/roguetown/circlet/carvedgem/amber
	name = "琥珀头环"
	desc = "一顶由琥珀雕成的华美头环。"
	icon_state = "circlet_amber"
	sellprice = 65

/obj/item/clothing/head/roguetown/circlet/carvedgem/shell
	name = "贝壳头环"
	desc = "一顶由贝壳雕成的华美头环。"
	icon_state = "circlet_shell"
	sellprice = 25

/obj/item/clothing/head/roguetown/circlet/carvedgem/rose
	name = "玫瑰石头环"
	desc = "一顶由玫瑰石雕成的华美头环。"
	icon_state = "circlet_rose"
	sellprice = 30

/obj/item/clothing/head/roguetown/circlet/carvedgem/turq
	name = "天青石头环"
	desc = "一顶由天青石雕成的华美头环。"
	icon_state = "circlet_turq"
	sellprice = 90

/obj/item/clothing/head/roguetown/circlet/carvedgem/onyxa
	name = "缟玛瑙头环"
	desc = "一顶由缟玛瑙雕成的华美头环。"
	icon_state = "circlet_onyxa"
	sellprice = 45

/obj/item/clothing/head/roguetown/circlet/carvedgem/coral
	name = "心石头环"
	desc = "一顶由心石雕成的华美头环。"
	icon_state = "circlet_coral"
	sellprice = 75

/obj/item/clothing/head/roguetown/circlet/carvedgem/opal
	name = "欧泊头环"
	desc = "一顶由欧泊雕成的华美头环。"
	icon_state = "circlet_opal"
	sellprice = 95

/obj/item/clothing/head/roguetown/circlet/carvedgem/chitin
	name = "甲壳头环"
	desc = "一顶由甲虫甲壳雕成的华美头环。"
	icon_state = "circlet_shell"
	color = "#7B8C5E"
	sellprice = 20
