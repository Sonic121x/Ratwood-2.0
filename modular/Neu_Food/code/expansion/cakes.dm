/obj/item/reagent_containers/food/snacks/rogue/crimsoncake
	name = "绯松蛋糕坯"
	desc = "有了这份甜点，保管他们高兴得唱起歌来。还差些巧克力碎。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cake_filled"
	dropshrink = 0.8
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | FRUIT | RAW
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/crimsoncake_ready
	name = "未烤制的绯松蛋糕"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "crimsonpinecakeraw"
	slices_num = 0
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | FRUIT | RAW | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/crimsoncake_cooked

/obj/item/reagent_containers/food/snacks/rogue/crimsoncake_cooked
	name = "绯松蛋糕"
	desc = "这种蛋糕源自瓦洛里亚诸共和国，融合了绯红精灵和格伦泽尔霍夫特人的烹饪传统。相传诸共和国开战的诸多理由中，就有一次是因为各方对这蛋糕的正宗配方争执不下。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "crimsonpinecake"
	slices_num = 6
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/crimsoncake_slice
	list_reagents = list(/datum/reagent/consumable/ethanol/plum_wine = 10, /datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)
	tastes = list("蛋糕"=1, "巧克力" = 1, "李子"=1)
	slice_batch = TRUE
	slice_sound = TRUE
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_LAVISH
	foodtype = GRAIN | DAIRY | FRUIT | SUGAR | JUNKFOOD

/obj/item/reagent_containers/food/snacks/rogue/crimsoncake_slice
	name = "绯松蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "crimsonpinecakeslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("蛋糕"=1, "巧克力" = 1, "李子"=1)
	w_class = WEIGHT_CLASS_NORMAL
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_LAVISH
	foodtype = GRAIN | DAIRY | FRUIT | SUGAR | JUNKFOOD
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/tamtocake
	name = "番茄丝绒蛋糕坯"
	desc = "有了这份甜点，保管他们高兴得唱起歌来。还差一层鲜奶酪淋面。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cake_filled"
	dropshrink = 0.8
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | FRUIT | RAW
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/tamtocake_ready
	name = "未烤制的番茄丝绒蛋糕"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tomatosilk_raw"
	dropshrink = 0.9
	slices_num = 0
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | FRUIT | RAW
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tamtocake_cooked

/obj/item/reagent_containers/food/snacks/rogue/tamtocake_cooked
	name = "番茄丝绒蛋糕"
	desc = "源自谷地沼泽的蛋糕，口感如丝绸般顺滑，里面裹着香甜可口的番茄馅。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tomatosilk"
	dropshrink = 0.9
	slices_num = 6
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tamtocake_slice
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("蛋糕"=1, "甜番茄" = 1, "绵滑奶酪"=1)
	slice_batch = TRUE
	slice_sound = TRUE
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_LAVISH
	foodtype = GRAIN | DAIRY | FRUIT | JUNKFOOD
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/tamtocake_slice
	name = "番茄丝绒蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tomatosilk_slice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("蛋糕"=1, "甜番茄" = 1, "绵滑奶酪"=1)
	w_class = WEIGHT_CLASS_NORMAL
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_FINE
	foodtype = GRAIN | DAIRY | FRUIT | JUNKFOOD
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	name = "原味果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。传统做法不加调味，好在厨师们常常大发慈悲，加些水果提味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "basegelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_base
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("寡淡的明胶" = 1)
	foodtype = MEAT | SUGAR | GROSS
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = null
	bitesize = 4
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_base
	name = "原味果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "basegelatinslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("寡淡的明胶" = 1)
	eat_effect = /datum/status_effect/debuff/uncookedfood
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | GROSS
	rotprocess = null
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/jellycake_apple
	name = "苹果果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。这份红得像鲜血……哦，是苹果。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "applegelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_apple
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("甜果冻" = 1, "甜苹果"  = 1)
	foodtype = MEAT | SUGAR | FRUIT
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = null
	bitesize = 4
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_apple
	name = "苹果果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "applegelatineslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("甜果冻" = 1, "甜苹果" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | FRUIT
	rotprocess = null
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/jellycake_lime
	name = "青柠果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。这份自然是绿色的。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "limegelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_lime
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("甜果冻" = 1, "甜青柠" = 1)
	foodtype = MEAT | SUGAR | FRUIT
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = null
	bitesize = 4
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_lime
	name = "青柠果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "limegelatineslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("甜果冻" = 1, "甜青柠")
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | FRUIT
	rotprocess = null
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/jellycake_pear
	name = "梨子果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。这一味奇妙地融合了扎拉德和兽人的烹饪传统。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "peargelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_pear
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("甜果冻" = 1, "甜梨" = 1)
	foodtype = MEAT | SUGAR | FRUIT
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = null
	bitesize = 4
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_pear
	name = "梨子果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "peargelatineslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("甜果冻" = 1, "甜梨")
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | FRUIT
	rotprocess = null
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/jellycake_plum
	name = "李子果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。兽人就像做这道甜点用的李子，无论境遇多恶劣都能挺过来。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "plumgelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_plum
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("甜果冻" = 1, "甜李子" = 1)
	foodtype = MEAT | SUGAR | FRUIT
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = null
	bitesize = 4
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_plum
	name = "李子果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "plumgelatineslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("甜果冻" = 1, "甜李子")
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | FRUIT
	rotprocess = null
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/jellycake_tangerine
	name = "蜜橘果冻蛋糕"
	desc = "不大招人食欲的甜点，难怪兽人会把它奉为珍馐。这一份苦甜交织，恰如战场上的胜利。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tangerinegelatinecake"
	dropshrink = 0.8
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/jellyslice_tangerine
	slices_num = 4
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("甜果冻" = 1, "甜蜜橘" = 1)
	foodtype = MEAT | SUGAR | FRUIT
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = null
	bitesize = 4
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/jellyslice_tangerine
	name = "蜜橘果冻蛋糕切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tangerinegelatineslice"
	dropshrink = 0.8
	slices_num = 0
	bitesize = 2
	tastes = list("甜果冻" = 1, "甜蜜橘")
	w_class = WEIGHT_CLASS_NORMAL
	foodtype = MEAT | SUGAR | FRUIT
	rotprocess = null
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff
