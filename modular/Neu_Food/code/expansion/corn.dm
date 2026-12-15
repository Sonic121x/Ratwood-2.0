/obj/item/reagent_containers/powder/cornmeal
	name = "玉米粉"
	desc = "粗磨的玉米粉，色泽金黄，香气清甜。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corn_flour"

/obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked
	name = "未烤制的玉米蛋糕"
	desc = "甜玉米面糊，可以入炉了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedcorncake"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/corncake
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked_lemon
	name = "未烤制的柠檬玉米蛋糕"
	desc = "柠檬给玉米面糊添了一丝清香，可以入炉了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedlemoncake"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/corncake_lemon
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked_lime
	name = "未烤制的青柠玉米蛋糕"
	desc = "青柠给玉米面糊添了一丝清香，可以入炉了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedlimecake"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/corncake_lime
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/corncake
	name = "玉米蛋糕"
	desc = "用加了糖的玉米粉烤成的金黄蛋糕。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedcorncake"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/corncake_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("玉米蛋糕" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corncake_slice
	name = "玉米蛋糕切片"
	desc = "一片金黄的玉米蛋糕。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ccorncakeslice"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米蛋糕" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corncake_lemon
	name = "柠檬玉米蛋糕"
	desc = "拌入柠檬皮屑的玉米蛋糕，酸甜可口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedlemoncake"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/corncake_lemon_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("玉米蛋糕" = 1, "柠檬" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corncake_lemon_slice
	name = "柠檬玉米蛋糕切片"
	desc = "一片酸甜可口的柠檬玉米蛋糕。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lemoncakeslice"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米蛋糕" = 1, "柠檬" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corncake_lime
	name = "青柠玉米蛋糕"
	desc = "拌入青柠皮屑的玉米蛋糕，酸甜可口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedlimecake"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/corncake_lime_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("玉米蛋糕" = 1, "青柠" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corncake_lime_slice
	name = "青柠玉米蛋糕切片"
	desc = "一片酸甜可口的青柠玉米蛋糕。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "limecakeslice"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米蛋糕" = 1, "青柠" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornbread
	name = "玉米面包"
	desc = "玉米粉烤成的金黄面包，分量扎实，入口松散，略带咸香。穷人家的主食。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cornbread"
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 5
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cornbread_slice
	slice_sound = TRUE
	tastes = list("玉米面包" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornbread_slice
	name = "玉米面包片"
	desc = "一片轻轻一碰就掉渣的玉米面包。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cornbreadslice"
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米面包" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornbread_honey
	name = "蜂蜜玉米面包"
	desc = "掺了蜂蜜烤成的玉米面包，比原味甜得多。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cornbread_honey"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 3
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cornbread_honey_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("玉米面包" = 1, "蜂蜜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornbread_honey_slice
	name = "蜂蜜玉米面包片"
	desc = "一片甜丝丝、黏糊糊的蜂蜜玉米面包。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cornbreadhoneyslice"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米面包" = 1, "蜂蜜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread
	name = "炸玉米饼"
	desc = "炸得金黄酥脆的玉米薄饼。单吃就很美味，抹上莎莎酱或青酱也不错。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread_slice
	slice_sound = TRUE
	tastes = list("炸面饼" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread_slice
	name = "炸玉米饼切片"
	desc = "一片酥脆的炸玉米饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread_slice"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("炸面饼" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread_salsa
	name = "莎莎酱炸玉米饼"
	desc = "炸饼上堆满了现切的番茄，清新酸爽。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread_salsa"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	rotprocess = SHELFLIFE_SHORT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread_salsa_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("炸面饼" = 1, "番茄" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread_salsa_slice
	name = "莎莎酱炸玉米饼切片"
	desc = "一片铺着番茄的炸玉米饼，酸爽开胃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread_salsa_slice"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	rotprocess = SHELFLIFE_SHORT
	tastes = list("炸面饼" = 1, "番茄" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread_guac
	name = "青酱炸玉米饼"
	desc = "炸饼上厚厚地抹了一层碧绿的香草酱。虽不算地道，却也浓郁可口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread_guac"
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	rotprocess = SHELFLIFE_SHORT
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread_guac_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/mealbuff
	tastes = list("炸面饼" = 1, "香草" = 1)

/obj/item/reagent_containers/food/snacks/rogue/cornfrybread_guac_slice
	name = "青酱炸玉米饼切片"
	desc = "一片抹满浓郁香草酱的炸玉米饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybread_guac_slice"
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	rotprocess = SHELFLIFE_SHORT
	tastes = list("炸面饼" = 1, "香草" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corn_ball_cooked
	name = "炸玉米球"
	desc = "玉米面团炸成的金黄小球，外酥里软。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corn_ball_cooked"
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("炸玉米" = 1)

/obj/item/reagent_containers/food/snacks/rogue/grilledcorn
	name = "烤玉米"
	desc = "一整根玉米棒，烤得恰到好处。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "grilledcorn"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("玉米" = 1)

/obj/item/reagent_containers/food/snacks/rogue/corndough_base
	name = "半成品玉米面团"
	desc = "一团刚沾水的玉米粉。再加一点玉米粉就能揉成团。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corndough_1"
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/corndough
	name = "玉米面团"
	desc = "金黄的玉米面团。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corndough_2"
	w_class = WEIGHT_CLASS_NORMAL
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/cornbread

/obj/item/reagent_containers/food/snacks/rogue/corndough_honey
	name = "蜂蜜玉米面团"
	desc = "揉入蜂蜜的玉米面团，可以入炉了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corndoughhoney"
	w_class = WEIGHT_CLASS_NORMAL
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/cornbread_honey

/obj/item/reagent_containers/food/snacks/rogue/corn_flatdough
	name = "玉米薄饼"
	desc = "压扁的玉米面团，可以下锅炸成饼了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corn_flat"
	w_class = WEIGHT_CLASS_NORMAL
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tostada

/obj/item/reagent_containers/food/snacks/rogue/corn_ball
	name = "玉米面团球"
	desc = "捏成小球的玉米面团，可以下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "corn_ball"
	w_class = WEIGHT_CLASS_NORMAL
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/corn_ball_cooked
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/estrella
