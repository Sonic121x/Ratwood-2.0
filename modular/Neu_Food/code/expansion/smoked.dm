/obj/item/reagent_containers/food/snacks/rogue/smoked_ham
	name = "烟熏火腿"
	desc = "好大一块烟熏火腿。看着那层酥脆的外皮，真想一刀切下去，露出里面粉嫩诱人的肉。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ham_s6"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	bitesize = 7
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/smoked_ham_slice
	faretype = FARE_NEUTRAL
	slices_num = 6
	slice_batch = FALSE
	rotprocess = null
	slice_sound = TRUE
	eat_effect = null
	tastes = list("烟熏猪肉" = 1)
	cooked_type = null
	fried_type = null
	smoked_type = null
	possible_item_intents = list(/datum/intent/food)
	force = 15
	associated_skill = /datum/skill/craft/cooking
	max_integrity = 75
	obj_integrity = 75

/obj/item/reagent_containers/food/snacks/rogue/smoked_ham_slice
	name = "烟熏火腿片"
	desc = "一片烟熏火腿。猪长得太过膘肥体壮，火腿切出来总会多出那么一片，任谁也吃不下了。人们管这多出来的一片叫“亚斯玛尔的那份”。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ham_s_slice"
	bitesize = 2
	slices_num = null
	slice_path = null
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	eat_effect = null
	rotprocess = null
	tastes = list("烟熏猪肉" = 1)
	cooked_type = null
	fried_type = null
	smoked_type = null

/obj/item/reagent_containers/food/snacks/rogue/smoked_jerky
	name = "一捆肉干"
	desc = "寻常肉食经烟火一熏，便有了质朴的乡野风味，最适合长途旅行时带上。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "meat_smoked"
	eat_effect = null
	slices_num = 0
	bonus_reagents = list(/datum/reagent/consumable/nutriment = MEATSLAB_NUTRITION)
	faretype = FARE_NEUTRAL
	rotprocess = null
	tastes = list("烟熏肉" = 1)
	fried_type = null
	cooked_type = null
	smoked_type = null

/obj/item/reagent_containers/food/snacks/rogue/smoked_bear
	name = "烟熏熊肉块"
	desc = "一大块扎实的烟熏熊肉。真正的勇士有这个就够了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bear_smoked"
	eat_effect = null
	slices_num = 0
	bitesize = 4
	bonus_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	faretype = FARE_NEUTRAL
	rotprocess = null
	fried_type = null
	cooked_type = null
	smoked_type = null

/obj/item/reagent_containers/food/snacks/rogue/smokefish
	name = "熏鱼"
	desc = "天与海相会，才有了这道烟熏水产珍馐。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "fish_smoked"
	trash = null
	list_reagents = list(/datum/reagent/consumable/nutriment = 10)
	tastes = list("烟熏鱼肉" = 1)
	faretype = FARE_NEUTRAL
	warming = 5 MINUTES
	dropshrink = 0.8

/obj/item/reagent_containers/food/snacks/rogue/fryfish/swordfish
	name = "熟剑鱼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "swordfishcooked"
	faretype = FARE_FINE

/obj/item/reagent_containers/food/snacks/fish/swordfish
	name = "剑鱼"
	desc = "相传阿比索尔照着拉沃克斯的模样造出了剑鱼，赐它鼻尖一柄长剑，好在海中比武、猎食群鱼。剑鱼在外海也不常见。若是成群现身，据说便是大难临头的凶兆，因为阿比索尔的怒火必将紧随而至。它的肉有时略带橙色，十分紧实，个头也够大，可以切成鱼排来烤。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "swordfish"
	dropshrink = 0.8
	faretype = FARE_FINE
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/fryfish/swordfish
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/fryfish/swordfish
	smoked_type = /obj/item/reagent_containers/food/snacks/rogue/smokefish
	slices_num = 4
	sellprice = 25
