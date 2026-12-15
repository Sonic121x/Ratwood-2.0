/obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	name = "挞皮"
	desc = "酥挞精巧的底托。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartcrust"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	dropshrink = 0.9
	foodtype = GRAIN | DAIRY | FRUIT | RAW
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart
	name = "未烤制的酥挞"
	desc = "一只准备入炉的酥挞。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/tart
	name = "酥挞"
	desc = "香甜精致的酥点。"
	faretype = FARE_NEUTRAL

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked
	faretype = FARE_LAVISH
	portable = FALSE
	slices_num = 4
	slice_batch = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	foodtype = GRAIN | DAIRY | FRUIT
	chopping_sound = TRUE
	dropshrink = 0.9
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/tartslice
	name = "酥挞切片"
	desc = "一小片酥挞。"
	dropshrink = 0.9
	foodtype = GRAIN | DAIRY | FRUIT
	rotprocess = SHELFLIFE_LONG
	faretype = FARE_FINE
	portable = FALSE
	eat_effect = /datum/status_effect/buff/snackbuff
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/avocado
	name = "未烤制的牛油果挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#7dbb7d"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/avocado

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/avocado
	name = "牛油果挞"
	desc = "填满牛油果泥的酥挞，口感细腻绵滑。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "avocadotart"
	tastes = list("牛油果和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/avocado

/obj/item/reagent_containers/food/snacks/rogue/tartslice/avocado
	name = "牛油果挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "avocadotart_slice"
	tastes = list("牛油果和黄油面皮" = 1)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/chocolate
	name = "未烤制的巧克力挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#612D08"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/chocolate

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/chocolate
	name = "巧克力挞"
	desc = "填满香甜浓郁的巧克力的酥挞。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "choctart"
	tastes = list("巧克力和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/chocolate

/obj/item/reagent_containers/food/snacks/rogue/tartslice/chocolate
	name = "巧克力挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "choctart_slice"
	tastes = list("巧克力和黄油面皮" = 1)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/dragonfruit
	name = "未烤制的火龙果挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#f0a1c2"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/dragonfruit

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/dragonfruit
	name = "火龙果挞"
	desc = "酥挞上铺着清淡爽口的火龙果。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "dragonfruittart"
	tastes = list("火龙果和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/dragonfruit

/obj/item/reagent_containers/food/snacks/rogue/tartslice/dragonfruit
	name = "火龙果挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "dragonfruittart_slice"
	tastes = list("火龙果和黄油面皮" = 1)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/mango
	name = "未烤制的芒果挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#f9c23c"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/mango

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/mango
	name = "芒果挞"
	desc = "填满热带芒果果肉的酥挞。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangotart"
	tastes = list("芒果和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/mango

/obj/item/reagent_containers/food/snacks/rogue/tartslice/mango
	name = "芒果挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangotart_slice"
	tastes = list("芒果和黄油面皮" = 1)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/mangosteen
	name = "未烤制的山竹挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#b566c7"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/mangosteen

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/mangosteen
	name = "山竹挞"
	desc = "酥挞中透出山竹的酸甜滋味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangosteentart"
	tastes = list("山竹和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/mangosteen

/obj/item/reagent_containers/food/snacks/rogue/tartslice/mangosteen
	name = "山竹挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangosteentart_slice"
	tastes = list("山竹和黄油面皮" = 1)

/obj/item/reagent_containers/food/snacks/rogue/raw_tart/pineapple
	name = "未烤制的菠萝挞"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tartuncooked"
	overlay_state = "fill_tart"
	glaze_color = "#f8dc4b"
	foodtype = GRAIN | DAIRY | FRUIT | PINEAPPLE | RAW
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/tart/cooked/pineapple

/obj/item/reagent_containers/food/snacks/rogue/tart/cooked/pineapple
	name = "菠萝挞"
	desc = "一口下去，满是菠萝清新酸甜的滋味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pineappletart"
	foodtype = GRAIN | DAIRY | FRUIT | PINEAPPLE
	tastes = list("菠萝和黄油面皮" = 1)
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/tartslice/pineapple

/obj/item/reagent_containers/food/snacks/rogue/tartslice/pineapple
	name = "菠萝挞切片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pineappletart_slice"
	tastes = list("菠萝和黄油面皮" = 1)
	foodtype = GRAIN | DAIRY | FRUIT | PINEAPPLE

/obj/item/reagent_containers/food/snacks/rogue/pie/cooked/borowiki
	name = "牛肝菌派"
	desc = "填满肥厚牛肝菌的咸香馅派。"
	tastes = list("牛肝菌和黄油面皮" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/raw_pie/borowiki
	name = "未烤制的牛肝菌派"
	filling_color = "#7c6b75"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/pie/cooked/borowiki
