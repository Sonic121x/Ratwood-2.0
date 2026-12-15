/datum/plant_def/beans
	name = "红豆丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "beans"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/beans
	produce_amount_min = 2
	produce_amount_max = 4
	uproot_loot = list(/obj/item/natural/fibers = 2)
	maturation_time = 5 MINUTES

/obj/item/seeds/beans
	seed_identity = "红豆种子"
	plant_def_type = /datum/plant_def/beans

/datum/plant_def/lentils
	name = "小扁豆丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "lentils"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/lentils
	produce_amount_min = 1
	produce_amount_max = 5
	uproot_loot = list(/obj/item/natural/fibers = 2)
	maturation_time = 5 MINUTES
	produce_time = 3.5 MINUTES

/obj/item/seeds/lentils
	seed_identity = "小扁豆种子"
	plant_def_type = /datum/plant_def/lentils

/datum/plant_def/maize
	name = "玉米秆"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "maize"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/maize
	produce_amount_min = 4
	produce_amount_max = 6
	uproot_loot = list(/obj/item/natural/fibers = 2)

/obj/item/seeds/maize
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corn_seed"
	seed_identity = "玉米种子"
	plant_def_type = /datum/plant_def/maize

/datum/plant_def/avocado
	name = "牛油果树"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "avocadotree"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/avocado
	produce_amount_min = 2
	produce_amount_max = 4
	uproot_loot = list(/obj/item/grown/log/tree/small)
	perennial = TRUE
	produce_time = 4 MINUTES
	maturation_nutrition = 60

/obj/item/seeds/avocado
	seed_identity = "牛油果种子"
	plant_def_type = /datum/plant_def/avocado

/datum/plant_def/mango
	name = "芒果树"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "mangotree"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/mango
	produce_amount_min = 2
	produce_amount_max = 4
	uproot_loot = list(/obj/item/grown/log/tree/small)
	perennial = TRUE
	produce_time = 4 MINUTES
	maturation_nutrition = 60

/obj/item/seeds/mango
	seed_identity = "芒果种子"
	plant_def_type = /datum/plant_def/mango

/datum/plant_def/mangosteen
	name = "山竹树"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "mangosteentree"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/mangosteen
	produce_amount_min = 2
	produce_amount_max = 3
	uproot_loot = list(/obj/item/grown/log/tree/small)
	perennial = TRUE
	produce_time = 4 MINUTES
	maturation_nutrition = 60

/obj/item/seeds/mangosteen
	seed_identity = "山竹种子"
	plant_def_type = /datum/plant_def/mangosteen

/datum/plant_def/ollie
	name = "橄榄树"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "ollietree"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/ollie
	produce_amount_min = 2
	produce_amount_max = 3
	uproot_loot = list(/obj/item/grown/log/tree/small)
	perennial = TRUE
	produce_time = 4 MINUTES
	maturation_nutrition = 60

/obj/item/seeds/ollie
	seed_identity = "橄榄种子"
	plant_def_type = /datum/plant_def/ollie

/datum/plant_def/dragonfruit
	name = "火龙果仙人掌"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "dragonfruit"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/dragonfruit
	produce_amount_min = 2
	produce_amount_max = 3
	uproot_loot = list(/obj/item/grown/log/tree/stick)
	perennial = TRUE
	produce_time = 4 MINUTES
	water_drain_rate = 1 / (1 MINUTES)
	can_grow_underground = TRUE

/obj/item/seeds/dragonfruit
	seed_identity = "火龙果种子"
	plant_def_type = /datum/plant_def/dragonfruit

/datum/plant_def/pineapple
	name = "菠萝植株"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "pineapple"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/fruit/pineapple
	produce_amount_min = 1
	produce_amount_max = 2
	uproot_loot = list(/obj/item/grown/log/tree/stick)
	produce_time = 4 MINUTES

/obj/item/seeds/pineapple
	seed_identity = "菠萝种子"
	plant_def_type = /datum/plant_def/pineapple

/datum/plant_def/cocaudo
	name = "椰果丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "cocaudo"
	produce_type = /obj/item/natural/cocaudo
	produce_amount_min = 3
	produce_amount_max = 5
	maturation_time = 5 MINUTES
	water_drain_rate = 1 / (1 MINUTES)

/obj/item/seeds/cocaudo
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaudo_seeds"
	seed_identity = "椰果种子"
	plant_def_type = /datum/plant_def/cocaudo

/datum/plant_def/mushroom
	abstract_type = /datum/plant_def/mushroom
	can_grow_underground = TRUE
	maturation_nutrition = 15
	water_drain_rate = 1 / (1 MINUTES)

/obj/item/seeds/spore
	name = "孢子"
	desc = "一撮蘑菇孢子，没有阳光也能生长。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "spores"
	cooked_type = null
	juice_results = null

/datum/plant_def/mushroom/borowiki
	name = "牛肝菌丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "borowiki"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/borowiki
	produce_amount_min = 2
	produce_amount_max = 5

/obj/item/seeds/spore/borowiki
	seed_identity = "牛肝菌孢子"
	plant_def_type = /datum/plant_def/mushroom/borowiki

/datum/plant_def/mushroom/capillus
	name = "尸帽菇丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "capillus"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/capillus
	produce_amount_min = 2
	produce_amount_max = 5

/obj/item/seeds/spore/capillus
	seed_identity = "尸帽菇孢子"
	plant_def_type = /datum/plant_def/mushroom/capillus

/datum/plant_def/mushroom/caveweep
	name = "洞泪菌丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "caveweep"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/caveweep
	produce_amount_min = 1
	produce_amount_max = 4

/obj/item/seeds/spore/caveweep
	seed_identity = "洞泪菌孢子"
	plant_def_type = /datum/plant_def/mushroom/caveweep

/datum/plant_def/mushroom/drowsbane
	name = "卓尔克星菇丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "drowsbane"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/drowsbane
	produce_amount_min = 3
	produce_amount_max = 5

/obj/item/seeds/spore/drowsbane
	seed_identity = "卓尔克星菇孢子"
	plant_def_type = /datum/plant_def/mushroom/drowsbane

/datum/plant_def/mushroom/merkel
	name = "羊肚菌丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "merkel"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/merkel
	produce_amount_min = 1
	produce_amount_max = 4

/obj/item/seeds/spore/merkel
	seed_identity = "羊肚菌孢子"
	plant_def_type = /datum/plant_def/mushroom/merkel

/datum/plant_def/mushroom/waddle
	name = "摇步菇丛"
	icon = 'modular/Neu_Food/icons/expansion/expansion_crops.dmi'
	icon_state = "waddle"
	produce_type = /obj/item/reagent_containers/food/snacks/grown/mushroom/waddle
	produce_amount_min = 2
	produce_amount_max = 5

/obj/item/seeds/spore/waddle
	seed_identity = "摇步菇孢子"
	plant_def_type = /datum/plant_def/mushroom/waddle
