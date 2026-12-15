/datum/crafting_recipe/roguetown/cooking/blend
	abstract_type = /datum/crafting_recipe/roguetown/cooking/blend
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	verbage_simple = "调配"
	verbage = "调配"
	req_table = TRUE
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/blend/raneshenbitters
	name = "拉涅申苦茶茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/tealeaves_ground = 1,
		/obj/item/alch/artemisia = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/raneshenbitters
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/eoragrace
	name = "伊欧拉之恩茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/berries/rogue = 1,
		/obj/item/alch/calendula = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoragrace
	craftdiff = 2

/datum/crafting_recipe/roguetown/cooking/blend/eoralovefake
	name = "伊欧拉之爱茶料（仿制）"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoragrace = 1,
		/obj/item/reagent_containers/food/snacks/sugar = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoralovefake
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/eoralove
	name = "伊欧拉之爱茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoragrace = 1,
		/obj/item/reagent_containers/food/snacks/rogue/honey/spider = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoralove
	craftdiff = 4

/datum/crafting_recipe/roguetown/cooking/blend/ravoxcalm
	name = "拉沃克斯之静茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/coffeebeansroasted = 1,
		/obj/item/alch/taraxacum = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/ravoxcalm
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/mocha
	name = "维兰达咖啡粉"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/coffeebeansroasted = 1,
		/obj/item/reagent_containers/food/snacks/chocolate/slice = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/mocha
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/gerevine
	name = "归乡茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 1,
		/obj/item/alch/benedictus = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/gerevine
	craftdiff = 2

/datum/crafting_recipe/roguetown/cooking/blend/schorle
	name = "气泡苹果汁原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/fruit/apple_sliced = 1,
		/obj/item/reagent_containers/food/snacks/grown/manabloom = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/schorle
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/baothablend
	name = "虚空茶料"
	reqs = list(
		/obj/item/reagent_containers/lux_impure = 1,
		/obj/item/alch/atropa = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/baothablend
	craftdiff = 4

/datum/crafting_recipe/roguetown/cooking/blend/forgottenlove
	name = "姐妹茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/blend/baothablend = 1,
		/obj/item/reagent_containers/food/snacks/grown/rogue/blend/eoralove = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/forgottenlove
	craftdiff = 6

/datum/crafting_recipe/roguetown/cooking/blend/chai
	name = "香料奶茶茶料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/tealeaves_ground = 1,
		/obj/item/reagent_containers/powder/rocknut = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/chai
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/volfmilk
	name = "狼乳糖浆"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 1,
		/obj/item/reagent_containers/food/snacks/rogue/raisins/raspberry = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/volfmilk
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/frukkte
	name = "冰莓茶原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 1,
		/obj/item/reagent_containers/food/snacks/rogue/raisins/blackberry = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/frukkte
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/barleytea
	name = "大麦茶原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/wheat = 1,
		/obj/item/alch/artemisia = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/barleytea
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/kvass
	name = "格瓦斯原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/toastcrumbs = 1,
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/kvass
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/avantare
	name = "远航饮原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/fruit/lemon = 1,
		/obj/item/alch/mentha = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/avantare
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/blend/fyrebloom
	name = "焰花茶原料"
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/rogue/fyritius = 1,
		/obj/item/alch/manabloompowder = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/rogue/blend/fyrebloom
	craftdiff = 3

/datum/crafting_recipe/roguetown/cooking/mix_taraxamint
	name = "蒲公英薄荷茶料"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/alch/taraxacum = 1,
		/obj/item/alch/mentha = 1)
	result = /obj/item/reagent_containers/food/snacks/mix_taraxamint
	craftdiff = 1
	structurecraft = /obj/structure/table
	req_table = TRUE

/datum/crafting_recipe/roguetown/cooking/mix_utricasalvia
	name = "荨麻鼠尾草茶料"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/alch/urtica = 1,
		/obj/item/alch/salvia = 1)
	result = /obj/item/reagent_containers/food/snacks/mix_utricasalvia
	craftdiff = 1
	structurecraft = /obj/structure/table
	req_table = TRUE

/datum/crafting_recipe/roguetown/cooking/mix_sbiten
	name = "香蜜饮蜜砖"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/rogue/honey = 1,
		/obj/item/reagent_containers/food/snacks/pumpkinspice = 1)
	result = /obj/item/reagent_containers/food/snacks/mix_sbiten
	craftdiff = 2
	structurecraft = /obj/structure/table
	req_table = TRUE

/datum/crafting_recipe/roguetown/cooking/tar_brick
	name = "西池烟膏砖"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/datum/reagent/consumable/tea/badidea = 120,
		/obj/item/alch/salvia = 1)
	result = /obj/item/reagent_containers/food/snacks/grown/tar_brick
	craftdiff = 3
	structurecraft = /obj/structure/table
	req_table = TRUE

/datum/crafting_recipe/roguetown/cooking/waddle_dried
	name = "干摇步菇"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/mushroom/waddle = 1)
	result = /obj/item/reagent_containers/food/snacks/rogue/waddle_dried
	craftdiff = 1
	structurecraft = /obj/machinery/tanningrack

/datum/crafting_recipe/roguetown/cooking/saltfish
	name = "咸鱼干"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/fish = 1,
		/obj/item/reagent_containers/powder/salt = 1)
	result = /obj/item/reagent_containers/food/snacks/rogue/saltfish
	craftdiff = 1
	structurecraft = /obj/machinery/tanningrack

/datum/crafting_recipe/roguetown/cooking/cured_ollie
	name = "盐渍橄榄"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/fruit/ollie = 3,
		/obj/item/reagent_containers/powder/salt = 1)
	result = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/cured_ollie, /obj/item/reagent_containers/food/snacks/rogue/fruit/cured_ollie, /obj/item/reagent_containers/food/snacks/rogue/fruit/cured_ollie)
	craftdiff = 1
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/saltseeds
	name = "盐烤籽仁"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/roastseeds = 3,
		/obj/item/reagent_containers/powder/salt = 1)
	result = list(/obj/item/reagent_containers/food/snacks/rogue/saltseeds, /obj/item/reagent_containers/food/snacks/rogue/saltseeds, /obj/item/reagent_containers/food/snacks/rogue/saltseeds)
	craftdiff = 1
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/jellycake_base
	name = "原味果冻蛋糕"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/fat = 1,
		/obj/item/reagent_containers/food/snacks/sugar = 2)
	result = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	craftdiff = 2
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/pestranstick
	name = "佩斯特拉黄油棒"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/butterslice = 1,
		/obj/item/grown/log/tree/stick = 1)
	result = /obj/item/reagent_containers/food/snacks/rogue/pestranstick
	craftdiff = 1
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/herbs_and_spices
	name = "混合香料"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/alch/mentha = 1,
		/obj/item/alch/salvia = 1,
		/obj/item/alch/urtica = 1)
	result = list(/obj/item/reagent_containers/powder/herbs, /obj/item/reagent_containers/powder/herbs, /obj/item/reagent_containers/powder/herbs)
	craftdiff = 1
	structurecraft = /obj/structure/table

/datum/crafting_recipe/roguetown/cooking/capillus_fibers
	name = "干尸帽菇纤维"
	display_category = ITEM_CAT_FOODSTUFF_PRESERVED
	reqs = list(
		/obj/item/reagent_containers/food/snacks/grown/mushroom/capillus = 1)
	result = /obj/item/natural/fibers
	craftdiff = 1
	structurecraft = /obj/machinery/tanningrack
