/obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw
	name = "未烤制的司康饼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedsconebase"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | RAW | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/scone

/obj/item/reagent_containers/food/snacks/rogue/scone
	name = "原味司康饼"
	desc = "费伦提亚贵族钟爱的精致点心。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedscone"
	tastes = list("酥松的黄油面皮" = 1, "甜味" = 1)
	rotprocess = SHELFLIFE_LONG
	faretype = FARE_NEUTRAL
	foodtype = GRAIN | DAIRY | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_plum
	name = "未烤制的李子司康饼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedplumscone"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | RAW | SUGAR | FRUIT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/scone_plum

/obj/item/reagent_containers/food/snacks/rogue/scone_plum
	name = "李子司康饼"
	desc = "费伦提亚贵族钟爱的精致点心，里面裹着李子馅。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedplumscone"
	tastes = list("酥松的黄油面皮" = 1, "甜味" = 1, "李子" = 1)
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_FINE
	foodtype = GRAIN | DAIRY | SUGAR | FRUIT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_tangerine
	name = "未烤制的蜜橘司康饼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedtangerinescone"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | RAW | SUGAR | FRUIT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/scone_tangerine

/obj/item/reagent_containers/food/snacks/rogue/scone_tangerine
	name = "蜜橘司康饼"
	desc = "费伦提亚贵族钟爱的精致点心，表面覆着一层蜜橘糖霜。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedtangerinescone"
	tastes = list("酥松的黄油面皮" = 1, "甜味" = 1, "蜜橘" = 1)
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_FINE
	foodtype = GRAIN | DAIRY | SUGAR | FRUIT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_choco
	name = "未烤制的巧克力司康饼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "uncookedchocscone"
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	faretype = FARE_IMPOVERISHED
	foodtype = GRAIN | DAIRY | RAW | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/scone_choco

/obj/item/reagent_containers/food/snacks/rogue/scone_choco
	name = "巧克力司康饼"
	desc = "用异域巧克力制成的奢华点心。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cookedsconechoc"
	tastes = list("酥松的黄油面皮" = 1, "甜味" = 1, "浓郁的巧克力" = 1)
	eat_effect = /datum/status_effect/buff/snackbuff
	faretype = FARE_FINE
	foodtype = GRAIN | DAIRY | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_AND_HALF_MEALS)

/obj/item/reagent_containers/food/snacks/rogue/choco_butterdough_slice
	name = "未烤制的巧克力酥点"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "butterdoughslicechoc"
	slices_num = 0
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	faretype = FARE_IMPOVERISHED
	rotprocess = SHELFLIFE_DECENT
	foodtype = GRAIN | RAW | DAIRY
	tastes = list("黄油面团" = 1, "浓郁的巧克力" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/choco_pastry

/obj/item/reagent_containers/food/snacks/rogue/choco_pastry
	name = "巧克力酥点"
	desc = "层层酥皮裹着浓郁的巧克力馅。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pastrychoc"
	faretype = FARE_LAVISH
	foodtype = GRAIN | DAIRY | SUGAR
	tastes = list("黄油酥皮" = 1, "浓郁的巧克力" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/choco_bun_raw
	name = "未烤制的巧克力小面包"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "butterdoughslicechoc"
	slices_num = 0
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	faretype = FARE_IMPOVERISHED
	rotprocess = SHELFLIFE_DECENT
	foodtype = GRAIN | RAW | DAIRY
	tastes = list("黄油面团" = 1, "浓郁的巧克力" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/choco_bun

/obj/item/reagent_containers/food/snacks/rogue/choco_bun
	name = "巧克力小面包"
	desc = "巧克力味浓郁的小面包，香甜可口，黄油香气扑鼻。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bunchoc"
	faretype = FARE_LAVISH
	foodtype = GRAIN | DAIRY | SUGAR
	tastes = list("有嚼劲的黄油面包" = 1, "浓郁的巧克力" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/foodbase/fritter_raw
	name = "未炸制的苹果饼"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "applefritterraw"
	dropshrink = 0.8
	foodtype = GRAIN | DAIRY | RAW | FRUIT
	faretype = FARE_IMPOVERISHED
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/fritter

/obj/item/reagent_containers/food/snacks/rogue/fritter
	name = "炸苹果饼"
	desc = "小小一块炸苹果饼，在谷地文化中根深蒂固。论爱国情怀，恐怕没有哪种点心能比得过它。愿它长盛不衰！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "applefritter"
	dropshrink = 0.8
	tastes = list("酥脆黄油面皮" = 1, "香甜的苹果丁" = 1)
	faretype = FARE_FINE
	foodtype = GRAIN | DAIRY | FRUIT | JUNKFOOD
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/foodbase/xylixbun_raw
	name = "神秘面团"
	desc = "这面团看着再普通不过，烤出来肯定也只是个普通的小面包。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "xylixdough"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/debuff/uncookedfood
	rotprocess = SHELFLIFE_DECENT
	foodtype = GRAIN | DAIRY | RAW
	faretype = FARE_IMPOVERISHED
	list_reagents = list(/datum/reagent/poison/drowsbane = 5, /datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/xylixbun

/obj/item/reagent_containers/food/snacks/rogue/xylixbun
	name = "赛利克斯面包"
	desc = "一脸得意的小面包，还比着神圣的手势。吃了它总不至于出什么坏事吧？"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "xylixbun"
	tastes = list("辣得要命的面包" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	rotprocess = SHELFLIFE_DECENT
	foodtype = GRAIN | DAIRY
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/poison/drowsbane = 20, /datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/tartdough_lemon
	name = "未烤制的柠檬凹窝挞"
	desc = "黄油面团捏成的小碗里填满了清香的柠檬。只差在炉中烤上片刻，便能尽显美味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lemon_dottart_base"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fruity_dottart
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/dot_tart/lemon
	foodtype = GRAIN | FRUIT

/obj/item/reagent_containers/food/snacks/rogue/dot_tart/lemon
	name = "柠檬凹窝挞"
	desc = "一口大小的柠檬酱酥点。端上整个派当餐前小点不太合适时，这个就正好。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lemon_dottart"
	tastes = list("酥脆的面皮" = 1, "略带明快酸味的柠檬酱" = 1)

/obj/item/reagent_containers/food/snacks/rogue/foodbase/tartdough_lime
	name = "未烤制的青柠凹窝挞"
	desc = "黄油面团捏成的小碗里填满了清香的青柠。只差在炉中烤上片刻，便能尽显美味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lime_dottart_base"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fruity_dottart
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/dot_tart/lime
	foodtype = GRAIN | FRUIT

/obj/item/reagent_containers/food/snacks/rogue/dot_tart/lime
	name = "青柠凹窝挞"
	desc = "一口大小的青柠酱酥点。端上整个派当餐前小点不太合适时，这个就正好。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lime_dottart"
	tastes = list("酥脆的面皮" = 1, "略带清冽甜味的青柠酱" = 1)
