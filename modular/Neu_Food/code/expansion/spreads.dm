/obj/item/reagent_containers/food/snacks/rogue/cocaumole
	name = "椰果酱"
	desc = "椰果里美味黏稠的果肉，抹在食物上再好不过。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaumole"
	bitesize = 3
	slices_num = 3
	slice_batch = TRUE
	slice_sound = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cocaumole/slice
	foodtype = VEGETABLES
	tastes = list("鲜香的糊酱" = 1)
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	portable = FALSE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/cocaumole/slice
	name = "一份椰果酱"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaumole_slice"
	bitesize = 1
	slices_num = null
	slice_batch = FALSE
	slice_path = null
	list_reagents = list(/datum/reagent/consumable/nutriment = 1)

/obj/item/reagent_containers/food/snacks/rogue/drowsbanejam
	name = "卓尔克星菇酱"
	desc = "一份辛辣诱人的蘑菇酱，对黑暗精灵有剧毒。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "salsa"
	bitesize = 3
	slices_num = 3
	slice_batch = TRUE
	slice_sound = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/drowsbanejam/slice
	foodtype = VEGETABLES
	tastes = list("地狱般的辛辣" = 1)
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	portable = FALSE
	list_reagents = list(/datum/reagent/poison/drowsbane = 10, /datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/drowsbanejam/slice
	name = "一份卓尔克星菇酱"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "salsa_slice"
	bitesize = 1
	slices_num = 0
	slice_batch = FALSE
	list_reagents = list(/datum/reagent/consumable/nutriment = 1)
	slice_path = null
