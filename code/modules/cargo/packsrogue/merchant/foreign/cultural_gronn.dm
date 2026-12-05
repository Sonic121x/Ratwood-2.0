/datum/supply_pack/rogue/gronn
	group = "文化货物" // English: Cultural Stock
	crate_name = "格隆恩货箱"
	crate_type = /obj/structure/closet/crate/chest/merchant
	not_in_public = TRUE

/datum/supply_pack/rogue/gronn/gronnarmor
	name = "格隆恩硬皮甲"
	cost = 60
	contains = list (/obj/item/clothing/suit/roguetown/armor/leather/Huus_quyaq)

/datum/supply_pack/rogue/gronn/gronnpants
	name = "游牧硬皮裤"
	cost = 50
	contains = list (/obj/item/clothing/under/roguetown/heavy_leather_pants/nomadpants)

/datum/supply_pack/rogue/gronn/farhat
	name = "正宗熊皮帽"
	cost = 150
	contains = list(/obj/item/clothing/head/roguetown/hatfur)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/gronn/nomadhelmet
	name = "那兀惕头盔"
	cost = 90
	contains = list(/obj/item/clothing/head/roguetown/helmet/nomadhelmet)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/gronn/nomadscalemail
	name = "那兀惕鳞甲"
	cost = 180
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/scale/steppe)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/gronn/kurche
	name = "那兀惕库尔切"
	cost = 180
	contains = list(/obj/item/clothing/suit/roguetown/armor/kurche)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/gronn/kite_shield
	name = "那兀惕圆盾"
	cost = 90
	contains = list(/obj/item/rogueweapon/shield/iron/nomad)
	ship_qty_min = 1
	ship_qty_max = 3

/datum/supply_pack/rogue/gronn/warrior_kit
	name = "巴阿图尔那兀惕装具"
	no_name_quantity = TRUE
	cost = 540
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/gambeson/heavy/chargah,
		/obj/item/clothing/suit/roguetown/armor/kurche,
		/obj/item/clothing/head/roguetown/helmet/nomadhelmet,
		/obj/item/clothing/gloves/roguetown/angle,
		/obj/item/clothing/under/roguetown/heavy_leather_pants/nomadpants,
		/obj/item/clothing/shoes/roguetown/boots/armor/iron,
		/obj/item/rogueweapon/stoneaxe/woodcut/pick,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/gronn/spider_honey
	name = "梦者之蜜"
	cost = 60
	contains = list(
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider,
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider,
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider,
	)
	ship_qty_min = 3
	ship_qty_max = 6

/datum/supply_pack/rogue/gronn/cured_megafauna
	name = "腌制暮角兽肉"
	cost = 50
	contains = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette,
		/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette,
		/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette,
	)
	ship_qty_min = 2
	ship_qty_max = 5

/datum/supply_pack/rogue/gronn/gronnic_heavy_plate
	name = "格隆恩怯薛铁板甲"
	cost = 360
	contains = list(/obj/item/clothing/suit/roguetown/armor/plate/full/iron)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/gronn/gronnic_heavy_helm
	name = "格隆恩怯薛桶盔"
	cost = 90
	contains = list(/obj/item/clothing/head/roguetown/helmet/heavy/bucket/iron)
	ship_qty_min = 1
	ship_qty_max = 2

/datum/supply_pack/rogue/gronn/heavy_kit
	name = "怯薛重型装具"
	no_name_quantity = TRUE
	cost = 620
	contains = list(
		/obj/item/clothing/suit/roguetown/armor/gambeson,
		/obj/item/clothing/suit/roguetown/armor/plate/full/iron,
		/obj/item/clothing/head/roguetown/helmet/heavy/bucket/iron,
		/obj/item/clothing/neck/roguetown/chaincoif/iron,
		/obj/item/clothing/gloves/roguetown/plate/iron,
		/obj/item/clothing/wrists/roguetown/splintarms/iron,
		/obj/item/clothing/under/roguetown/platelegs/iron,
		/obj/item/clothing/shoes/roguetown/boots/armor/iron,
	)
	ship_qty_min = 1
	ship_qty_max = 1

/datum/supply_pack/rogue/gronn/ring_courage
	name = "勇气之戒"
	cost = 450
	contains = list(/obj/item/clothing/ring/statrontz)
	ship_qty_min = 1
	ship_qty_max = 1
	ship_chance = 25
