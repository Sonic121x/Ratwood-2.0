/datum/supply_pack/rogue/hammerhold
	group = "文化货物" // English: Cultural Stock
	crate_name = "铁锤堡货箱"
	crate_type = /obj/structure/closet/crate/chest/merchant
	not_in_public = TRUE

/datum/supply_pack/rogue/hammerhold/dwarven_maul
	name = "矮人大槌"
	cost = 240
	contains = list(/obj/item/rogueweapon/mace/maul/steel)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/spiked_maul
	name = "带刺大槌"
	cost = 260
	contains = list(/obj/item/rogueweapon/mace/maul/spiked)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/battleaxe
	name = "瓦兰吉安战斧"
	cost = 130
	contains = list(/obj/item/rogueweapon/stoneaxe/woodcut/steel/atgervi)
	ship_qty_min = 1
	ship_qty_max = 3

/datum/supply_pack/rogue/hammerhold/hammerholdarmor
	name = "铁锤堡硬皮甲"
	cost = 60
	contains = list (/obj/item/clothing/suit/roguetown/armor/leather/heavy/hammerhold)

/datum/supply_pack/rogue/hammerhold/hammerholdpants
	name = "游牧硬皮裤"
	cost = 50
	contains = list (/obj/item/clothing/under/roguetown/heavy_leather_pants/nomadpants)

/datum/supply_pack/rogue/hammerhold/hammerholdpantsalt
	name = "铁锤堡皮裤"
	cost = 40
	contains = list (/obj/item/clothing/under/roguetown/trou/leather/hammerhold)

/datum/supply_pack/rogue/hammerhold/hammerholdglovesleather
	name = "铁锤堡毛衬重皮手套"
	cost = 40
	contains = list (/obj/item/clothing/gloves/roguetown/angle/hammerhold)

/datum/supply_pack/rogue/hammerhold/owl_helmet
	name = "鸮形盔"
	cost = 150
	contains = list(/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/moose_hood
	name = "驼鹿兜帽"
	cost = 90
	contains = list(/obj/item/clothing/head/roguetown/helmet/leather/saiga/atgervi)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/varangian_hauberk
	name = "瓦兰吉安锁甲袍"
	cost = 180
	contains = list(/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/atgervi)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/shamanic_coat
	name = "萨满外袍"
	cost = 110
	contains = list(/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/atgervi)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/kite_shield
	name = "瓦兰吉安鸢盾"
	cost = 90
	contains = list(/obj/item/rogueweapon/shield/atgervi)
	ship_qty_min = 1
	ship_qty_max = 3

/datum/supply_pack/rogue/hammerhold/fur_gloves
	name = "毛衬皮手套"
	cost = 40
	contains = list(/obj/item/clothing/gloves/roguetown/angle/atgervi)
	ship_qty_min = 2
	ship_qty_max = 4

/datum/supply_pack/rogue/hammerhold/bone_gloves
	name = "毛衬骨手套"
	cost = 50
	contains = list(/obj/item/clothing/gloves/roguetown/angle/hammerholdfur)
	ship_qty_min = 2
	ship_qty_max = 4

/datum/supply_pack/rogue/hammerhold/beast_claws
	name = "兽爪拳甲"
	cost = 140
	contains = list(/obj/item/clothing/gloves/roguetown/plate/atgervi)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/fur_pants
	name = "铁锤堡毛皮裤"
	cost = 50
	contains = list(/obj/item/clothing/under/roguetown/trou/leather/atgervi)
	ship_qty_min = 2
	ship_qty_max = 4

/datum/supply_pack/rogue/hammerhold/leather_boots
	name = "阿特格维皮靴"
	cost = 45
	contains = list(/obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi)
	ship_qty_min = 2
	ship_qty_max = 4

/datum/supply_pack/rogue/hammerhold/atgervi_kit
	name = "阿特格维瓦兰吉安装具"
	no_name_quantity = TRUE
	cost = 540
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk/atgervi,
		/obj/item/clothing/suit/roguetown/armor/brigandine/hammerhold,
		/obj/item/clothing/head/roguetown/helmet/bascinet/atgervi,
		/obj/item/clothing/gloves/roguetown/angle/atgervi,
		/obj/item/clothing/under/roguetown/trou/leather/atgervi,
		/obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi,
		/obj/item/rogueweapon/shield/atgervi,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/hammerhold/iskarn_kit
	name = "伊斯卡恩萨满套装"
	no_name_quantity = TRUE
	cost = 380
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/atgervi,
		/obj/item/clothing/head/roguetown/helmet/leather/saiga/atgervi,
		/obj/item/clothing/gloves/roguetown/angle/hammerholdfur,
		/obj/item/clothing/under/roguetown/trou/leather/atgervi,
		/obj/item/clothing/shoes/roguetown/boots/leather/reinforced/atgervi,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/hammerhold/smoked_sausage
	name = "铁锤堡香肠"
	cost = 40
	contains = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked,
		/obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked,
		/obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked,
	)
	ship_qty_min = 2
	ship_qty_max = 5

/datum/supply_pack/rogue/hammerhold/bacon
	name = "铁锤堡生培根"
	cost = 35
	contains = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/bacon,
		/obj/item/reagent_containers/food/snacks/rogue/meat/bacon,
		/obj/item/reagent_containers/food/snacks/rogue/meat/bacon,
	)
	ship_qty_min = 2
	ship_qty_max = 5

/datum/supply_pack/rogue/hammerhold/grudgebearer_smith_kit
	name = "记恨者铁匠甲胄"
	no_name_quantity = TRUE
	cost = 720
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/plate/full/dwarven/smith,
		/obj/item/clothing/head/roguetown/helmet/heavy/dwarven/smith,
		/obj/item/clothing/gloves/roguetown/plate/dwarven,
		/obj/item/clothing/shoes/roguetown/boots/armor/dwarven,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/hammerhold/grudgebearer_soldier_kit
	name = "记恨者士兵甲胄"
	no_name_quantity = TRUE
	cost = 1000
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/plate/full/dwarven,
		/obj/item/clothing/head/roguetown/helmet/heavy/dwarven,
		/obj/item/clothing/gloves/roguetown/plate/dwarven,
		/obj/item/clothing/shoes/roguetown/boots/armor/dwarven,
		/obj/item/rogueweapon/shield/tower/metal,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/hammerhold/hammerholdian_norsii_plate
	name = "诺尔西铁板甲"
	cost = 360
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/iron/hammerhold)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/hammerhold/hammerholdian_norsii_helm
	name = "诺尔西角盔"
	cost = 90
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/bucket/hammerhold)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/hammerholdian_brigandine
	name = "铁锤堡布面甲"
	cost = 200
	contains = list(/obj/item/clothing/suit/roguetown/armor/brigandine/hammerhold)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/hammerhold/norsii_kit
	name = "诺尔西重型装具"
	no_name_quantity = TRUE
	cost = 620
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/plate/iron/hammerhold,
		/obj/item/clothing/head/roguetown/helmet/heavy/bucket/hammerhold,
		/obj/item/clothing/gloves/roguetown/plate/iron/hammerhold,
		/obj/item/clothing/under/roguetown/platelegs/iron/hammerhold,
		/obj/item/clothing/shoes/roguetown/boots/armor/iron/hammerhold,
	)
	ship_qty_min = 1
	ship_qty_max = 1
