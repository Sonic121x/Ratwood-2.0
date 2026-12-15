/obj/item/reagent_containers/food/snacks/rogue/mett
	name = "格伦泽尔生肉酱"
	desc = "格伦泽尔霍夫特人很喜欢把它抹在面包上，谷地人却只觉得古怪。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mett_minced"
	bitesize = 3
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/mett/slice
	slices_num = 3
	slice_batch = TRUE
	slice_sound = TRUE
	eat_effect = null
	rotprocess = SHELFLIFE_TINY
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/mett/slice
	name = "格伦泽尔生肉酱"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mett_slice"
	bitesize = 1
	slices_num = null
	slice_path = null
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/ribs_raw
	name = "生肋排"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "raw_ribs"
	slices_num = 1
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/meat/mince/beef
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/ribrack
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/ribrack

/obj/item/reagent_containers/food/snacks/rogue/ribrack
	name = "熟肋排"
	desc = "肉还连在骨头上。既能像野兽一样大口啃肉，又不必弄脏手指。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ribs"
	dropshrink = 1
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/rib
	drop_sound = 'sound/foley/dropsound/food_drop.ogg'
	w_class = WEIGHT_CLASS_NORMAL
	slice_batch = FALSE
	slice_sound = TRUE
	faretype = FARE_NEUTRAL
	rotprocess = SHELFLIFE_DECENT
	foodtype = MEAT
	tastes = list("软嫩的熟肉" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	slices_num = 4

/obj/item/reagent_containers/food/snacks/rogue/ribrack/honey
	name = "蜜汁肋排"
	desc = "就连格拉加尔的信徒，偶尔也想奢侈一回。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "honey_ribs"
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/rib/honey
	faretype = FARE_FINE
	foodtype = MEAT | SUGAR
	tastes = list("软嫩的熟肉" = 1, "蜜汁" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	eat_effect = /datum/status_effect/buff/snackbuff
	slices_num = 4

/obj/item/reagent_containers/food/snacks/rogue/rib
	name = "肋骨肉"
	desc = "一根肋骨，肉一碰就脱骨。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ribs_slice"
	eat_effect = null
	dropshrink = 0.8
	tastes = list("软嫩的熟肉" = 1)
	slices_num = 0
	foodtype = MEAT
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/rib/honey
	name = "蜜汁肋骨肉"
	desc = "一根淋上蜜汁的肋骨，肉一碰就脱骨。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "honey_ribs_slice"
	tastes = list("软嫩的熟肉" = 1)
	foodtype = MEAT | SUGAR
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/frysteak_drowsbane
	name = "卓尔克星菇煎肉排"
	desc = "一块煎得恰好三分熟的兽肉排，用辣劲十足的卓尔克星菇调味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "steak_salsa"
	eat_effect = null
	tastes = list("热肉排" = 1, "地狱般的辛辣" = 1)
	slices_num = 0
	foodtype = MEAT | VEGETABLES
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/poison/drowsbane = 10, /datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/herbsteak
	name = "香草肉排"
	desc = "一块煎得恰好三分熟的兽肉排，用香草调味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frysteak"
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("热肉排" = 1, "香草" = 1)
	slices_num = 0
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/herbbird
	name = "香草炸禽肉"
	desc = "禽肉表皮焦香酥脆，火候恰好，撒了香草调味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "frybird"
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("炸禽肉" = 1, "香草" = 1)
	foodtype = MEAT|VEGETABLES
	slices_num = 0
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/sausage_cocaumole
	name = "椰果酱香肠"
	desc = "饱满又咸香。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "wiener_cocaumole"
	tastes = list("咸香的香肠" = 1, "鲜香的糊酱" = 1)
	foodtype = VEGETABLES | MEAT
	faretype = FARE_NEUTRAL
	rotprocess = SHELFLIFE_DECENT
	bitesize = 5
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/bun_grenz_cocaumole
	name = "椰果酱格伦泽尔面包肠"
	desc = "格伦泽尔霍夫特的日常主食，经来自温暖异乡的旅人之手，有了新吃法。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "grenzbun_cocaumole"
	bitesize = 5
	w_class = WEIGHT_CLASS_NORMAL
	rotprocess = SHELFLIFE_EXTREME
	foodtype = GRAIN | MEAT | VEGETABLES
	faretype = FARE_FINE
	tastes = list("咸香的香肠" = 1, "面包" = 1, "鲜香的糊酱" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/royal_truffle
	name = "皇家松露宴"
	desc = "奢靡到了极致。把珍贵的松露猪做成一道趣味佳肴，再用它生前最爱的金松露垫在身下。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "royaltruffles"
	tastes = list("咸火腿" = 1, "美妙绝伦的松露" = 1)
	filling_color = "#8a0000"
	faretype = FARE_FINE
	rotprocess = SHELFLIFE_DECENT
	bitesize = 5
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/chocolate_carp
	name = "巧克力鲤鱼"
	desc = "把劫来的格伦泽尔霍夫特巧克力淋在鱼上。黑暗精灵竟视这道怪菜为珍馐。这一份用鲤鱼代替了无眼洞鱼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "chocolatecarp"
	bitesize = 4
	tastes = list("咸鱼和甜巧克力在嘴里打架的可怕滋味" = 1)
	faretype = FARE_IMPOVERISHED
	rotprocess = null
	eat_effect = /datum/status_effect/buff/snackbuff
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
