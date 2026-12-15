/obj/item/reagent_containers/food/snacks/grown/fruit/avocado
	name = "牛油果"
	desc = "青绿的热带水果，果肉细腻柔滑，像奶油一样。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "avocado"
	seed = /obj/item/seeds/avocado
	bitesize = 2
	dropshrink = 0.9
	slices_num = 2
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/fruit/avocado_half
	chopping_sound = TRUE
	tastes = list("牛油果味" = 1)
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/fruit/dragonfruit
	name = "火龙果"
	desc = "粉皮白瓤，外皮翘着尖鳞。滋味清淡爽口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "dragonfruit"
	seed = /obj/item/seeds/dragonfruit
	bitesize = 2
	dropshrink = 0.7
	slices_num = 2
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/fruit/dragonfruit_half
	chopping_sound = TRUE
	tastes = list("火龙果味" = 1)
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/fruit/mango
	name = "芒果"
	desc = "金黄的热带水果，果肉饱满，香甜多汁。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mango"
	seed = /obj/item/seeds/mango
	bitesize = 2
	dropshrink = 0.8
	slices_num = 2
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/fruit/mango_half
	chopping_sound = TRUE
	tastes = list("芒果味" = 1)
	rotprocess = SHELFLIFE_SHORT

/obj/item/reagent_containers/food/snacks/grown/fruit/mangosteen
	name = "山竹"
	desc = "热带水果，厚实的紫色果皮下包着一瓣瓣雪白的果肉。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangosteen"
	seed = /obj/item/seeds/mangosteen
	bitesize = 2
	dropshrink = 0.8
	slices_num = 1
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/fruit/mangosteen_opened
	chopping_sound = TRUE
	tastes = list("山竹味" = 1)
	rotprocess = SHELFLIFE_SHORT

/obj/item/reagent_containers/food/snacks/grown/fruit/ollie
	name = "橄榄"
	desc = "小巧的青果，最适合榨油。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ollie"
	seed = /obj/item/seeds/ollie
	bitesize = 2
	dropshrink = 0.6
	tastes = list("苦味" = 1)
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/fruit/pineapple
	name = "菠萝"
	desc = "金黄的果皮上长满了刺，果肉酸甜爽口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pineapple"
	seed = /obj/item/seeds/pineapple
	bitesize = 2
	dropshrink = 0.9
	foodtype = FRUIT | PINEAPPLE
	slices_num = 4
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/fruit/pineapple_slice
	chopping_sound = TRUE
	tastes = list("菠萝味" = 1)
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/mushroom
	name = "蘑菇"
	foodtype = VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/grown/mushroom/borowiki
	name = "牛肝菌"
	desc = "卓尔称它为“塞佩菇”。山隘间的矮人一代代培育，才有了如今这样厚实的菌肉。究竟是哪一族先发现它的，已无从考证。近几百年来，格里莫里亚的地表各族倒是越来越爱吃它了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "borowiki"
	seed = /obj/item/seeds/spore/borowiki
	throwforce = 0
	tastes = list("泥土气息" = 1,"坚果香" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	dropshrink = 0.8
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/mushroom/capillus
	name = "尸帽菇"
	desc = "又叫“死者帽”或“内克拉的睡帽”。最先发现这种毒菇的是侍奉内克拉的守墓人，当时它就长在坟茔之间。人们采下它晒干，用菌褶中的纤维织裹尸布，这习俗已流传多年。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "capillus"
	seed = /obj/item/seeds/spore/capillus
	throwforce = 0
	tastes = list("苦味" = 1,"粗韧的纤维" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	list_reagents = list(/datum/reagent/berrypoison = 5)
	dropshrink = 0.8
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/debuff/badmeal

/obj/item/reagent_containers/food/snacks/grown/mushroom/caveweep
	name = "洞泪菌"
	desc = "人们一度以为它是格里莫里亚流下的眼泪。这种菌子藏在费伦提亚沿岸潮湿的洞窟深处，只有胆敢深入洞底的人才尝过它独特的海盐滋味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "caveweep"
	seed = /obj/item/seeds/spore/caveweep
	throwforce = 0
	tastes = list("甜味" = 1,"海盐味" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	dropshrink = 0.8
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/mushroom/drowsbane
	name = "卓尔克星菇"
	desc = "任谁咬上一口，嘴里都像着了火。这种地衣靠这招让地底居民对它敬而远之。偏偏造化弄人，提夫林就爱这一口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "drowsbane"
	seed = /obj/item/seeds/spore/drowsbane
	throwforce = 0
	tastes = list("火辣的灼烧感" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	dropshrink = 0.8
	rotprocess = SHELFLIFE_DECENT
	list_reagents = list(/datum/reagent/poison/drowsbane = 5)
	grind_results = list(/datum/reagent/poison/drowsbane = 5)

/obj/item/reagent_containers/food/snacks/grown/mushroom/merkel
	name = "羊肚菌"
	desc = "格伦泽尔霍夫特的权贵带起了吃这种珍稀菌子的风潮。听说只要火候得当，香气能把死人都勾活过来。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "merkel"
	seed = /obj/item/seeds/spore/merkel
	throwforce = 0
	tastes = list("甜味" = 1,"坚果香" = 1,"浓郁的鲜味" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	dropshrink = 0.8
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/grown/mushroom/waddle
	name = "摇步菇"
	desc = "穿行费伦提亚森林的人常靠它填饱肚子。鲜艳的颜色和古怪的形状给它挣来了这个名字。还有人说它吃起来像烤禽肉。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "waddle"
	seed = /obj/item/seeds/spore/waddle
	throwforce = 0
	tastes = list("肉香" = 1)
	w_class = WEIGHT_CLASS_TINY
	throw_speed = 1
	throw_range = 3
	dropshrink = 0.8
	rotprocess = SHELFLIFE_DECENT

/obj/item/reagent_containers/food/snacks/rogue/fruit/avocado_half
	name = "半个牛油果"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "avocado_half"
	dropshrink = 0.9
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	tastes = list("牛油果味" = 1)
	faretype = FARE_POOR

/obj/item/reagent_containers/food/snacks/rogue/fruit/dragonfruit_half
	name = "半个火龙果"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "dragonfruit_half"
	dropshrink = 0.7
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	tastes = list("火龙果味" = 1)
	faretype = FARE_POOR

/obj/item/reagent_containers/food/snacks/rogue/fruit/mango_half
	name = "半个芒果"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mango_half"
	dropshrink = 0.8
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	tastes = list("芒果味" = 1)
	faretype = FARE_POOR

/obj/item/reagent_containers/food/snacks/rogue/fruit/mangosteen_opened
	name = "剥开的山竹"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mangosteen_open"
	trash = /obj/item/trash/mangosteenshell
	bitesize = 5
	dropshrink = 0.8
	tastes = list("山竹味" = 1)
	faretype = FARE_POOR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/fruit/pineapple_slice
	name = "菠萝片"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pineapple_slice"
	bitesize = 1
	dropshrink = 0.7
	foodtype = FRUIT | PINEAPPLE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	tastes = list("菠萝味" = 1)
	faretype = FARE_POOR

/obj/item/reagent_containers/food/snacks/rogue/veg/cocaudo_half
	name = "半个椰果"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "cocaudo_split"
	tastes = list("鲜美的果泥" = 1)
	trash = /obj/item/reagent_containers/glass/cup/cocaudo_husk

/obj/item/reagent_containers/food/snacks/rogue/waddle_dried
	name = "干摇步菇"
	desc = "晒干后拿来泡茶的摇步菇。这样干嚼可不好吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "driedwaddle"
	dropshrink = 1
	bitesize = 3
	w_class = WEIGHT_CLASS_TINY
	tastes = list("木头味" = 1,"苦味" = 1)
	foodtype = VEGETABLES
	faretype = FARE_POOR
	eat_effect = /datum/status_effect/debuff/uncookedfood
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)

/obj/item/reagent_containers/food/snacks/rogue/fruit/cured_ollie
	name = "盐渍橄榄"
	desc = "腌过的小青果，比生吃可口多了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "ollie_black"
	bitesize = 1
	dropshrink = 0.6
	foodtype = FRUIT
	tastes = list("酸咸鲜美的卤汁味" = 1)
	rotprocess = SHELFLIFE_EXTREME
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
