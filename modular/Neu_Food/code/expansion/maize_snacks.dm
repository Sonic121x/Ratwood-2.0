/obj/item/reagent_containers/food/snacks/rogue/foodbase/saigaita
	name = "生赛迦卷饼"
	desc = "为长途跋涉准备的卷饼，随身携带十分方便。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lilsaiga_uncooked"
	w_class = WEIGHT_CLASS_NORMAL
	faretype = FARE_POOR
	dropshrink = 0.8
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/saigaita_cooked

/obj/item/reagent_containers/food/snacks/rogue/saigaita_cooked
	name = "烤赛迦卷饼"
	desc = "这份赛迦卷饼烤得恰到好处。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lilsaiga"
	bitesize = 4
	tastes = list("微甜的面包" = 1)
	dropshrink = 0.8
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/huskbunbase
	name = "玉米叶包坯"
	desc = "玉米面团又躺回了原先的苞叶里，只差放馅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "huskbun_husk"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	w_class = WEIGHT_CLASS_NORMAL
	faretype = FARE_IMPOVERISHED
	dropshrink = 0.8
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/huskbunraw
	name = "生玉米叶包"
	desc = "外层的苞叶既能帮助面团熟透，又能增添清香。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "huskbun_raw"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	w_class = WEIGHT_CLASS_NORMAL
	faretype = FARE_IMPOVERISHED
	dropshrink = 0.8
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/huskbun

/obj/item/reagent_containers/food/snacks/rogue/huskbun
	name = "玉米叶包"
	desc = "玉米裹在自己的苞叶里煮熟了。这命运既讽刺又美味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "huskbun"
	bitesize = 4
	tastes = list("酥松的玉米面" = 1)
	dropshrink = 0.8
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/estrella
	name = "星形玉米酥"
	desc = "捏成星星形状的玉米点心，走到哪儿都讨孩子们喜欢。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "estrella"
	dropshrink = 0.8
	faretype = FARE_POOR
	rotprocess = SHELFLIFE_LONG
	foodtype = GRAIN
	tastes = list("微甜的面包" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/tostada
	name = "玉米脆饼盘"
	desc = "玉米面炸成的美味盘子。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tostada"
	bitesize = 5
	tastes = list("香脆玉米面" = 1)
	dropshrink = 0.8
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/tostada_meat
	name = "肉排玉米脆饼盘"
	desc = "鲜嫩多汁的煎肉排，连盘子都能吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tostada_steak"
	bitesize = 5
	tastes = list("香脆玉米面" = 1, "热肉排" = 1)
	dropshrink = 0.8
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/tostada_meat/chicken
	name = "炸禽肉玉米脆饼盘"
	desc = "炸禽肉，连盘子都能吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tostada_steak"
	tastes = list("香脆玉米面" = 1, "炸禽肉" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/tostada_meat/egg
	name = "煎蛋玉米脆饼盘"
	desc = "单面煎蛋，连盘子都能吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tostada_egg"
	tastes = list("香脆玉米面" = 1, "煎蛋" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/tostada_meat/fish
	name = "酥鱼玉米脆饼盘"
	desc = "香酥鱼，连盘子都能吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tostada_fish"
	tastes = list("香脆玉米面" = 1, "香酥鱼" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/chip
	name = "太阳脆片"
	desc = "一片太阳脆片，很适合蘸酱吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chip"
	bitesize = 1
	tastes = list("香脆玉米面" = 1)
	dropshrink = 0.8
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = 1)

/obj/item/reagent_containers/food/snacks/rogue/chip_cocaumole
	name = "蘸椰果酱的太阳脆片"
	desc = "一片蘸了鲜香椰果酱的太阳脆片。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chip_cocaumole"
	bitesize = 1
	tastes = list("香脆玉米面" = 1, "鲜香的糊酱" = 1)
	dropshrink = 0.8
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/chip_drowsbane
	name = "蘸卓尔克星菇酱的太阳脆片"
	desc = "一片蘸了辛辣卓尔克星菇酱的太阳脆片。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chip_salsa"
	bitesize = 1
	tastes = list("香脆玉米面" = 1, "地狱般的辛辣" = 1)
	dropshrink = 0.8
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/poison/drowsbane = 2, /datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/chippile
	name = "一堆太阳脆片"
	desc = "一堆嘎嘣脆的太阳脆片。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chippile"
	bitesize = 4
	tastes = list("香脆玉米面" = 1)
	dropshrink = 0.8
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/chippile/cocaumole
	name = "椰果酱太阳脆片"
	desc = "一堆嘎嘣脆的太阳脆片，浇满了鲜香的椰果酱。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chippile_cocaumole"
	tastes = list("香脆玉米面" = 1, "鲜香的糊酱" = 1)
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)

/obj/item/reagent_containers/food/snacks/rogue/chippile/drowsbane
	name = "卓尔克星菇酱太阳脆片"
	desc = "一堆嘎嘣脆的太阳脆片，浇满了辛辣的卓尔克星菇酱。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chippile_salsa"
	tastes = list("香脆玉米面" = 1, "地狱般的辛辣" = 1)
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/poison/drowsbane = 10, /datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)

/obj/item/reagent_containers/food/snacks/rogue/saltseeds
	name = "盐烤籽仁"
	desc = "老鼠嫌咸，人类却吃得津津有味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "roastseeds"
	tastes = list("盐烤籽仁" = 1)
	dropshrink = 0.8
	color = "#e5b175"
	foodtype = VEGETABLES
	rotprocess = null
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/saltfish
	name = "咸鱼干"
	desc = "晒干的鱼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "clownfishdried"
	eat_effect = null
	bitesize = 4
	slice_path = null
	tastes = list("咸肉" = 1)
	rotprocess = null
	dropshrink = 0.6
	faretype = FARE_POOR
	foodtype = MEAT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/pestranstick
	name = "佩斯特拉黄油棒"
	desc = "虔诚的佩斯特拉信徒钟爱的小吃。看着没胃口，吃起来居然还不赖。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pestranstick"
	tastes = list("串在棍子上的无盐生黄油" = 1)
	trash = /obj/item/grown/log/tree/stick
	foodtype = DAIRY
	bitesize = 3
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
