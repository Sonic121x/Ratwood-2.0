/obj/item/reagent_containers/food/snacks/rogue/etruscalad
	name = "伊特鲁斯卡沙拉"
	desc = "源自伊特鲁斯卡的沙拉，爽脆微苦。无论贫富，家家常吃。不过少了肉或奶酪，光吃它可没那么顶饱。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "etruscalad"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	tastes = list("泥土的清香" = 1, "番茄" = 1, "卷心菜" = 3)
	faretype = FARE_FINE
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/dressed_etruscalad
	name = "油醋伊特鲁斯卡沙拉"
	desc = "爽脆得出奇的美味蔬菜沙拉。浇上酸爽的油醋汁，卷心菜的滋味和色泽都焕然一新。一顿像样的伊特鲁斯卡午餐少不了这道主角。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "etruscalad_dressed"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("成熟的卷心菜" = 1, "番茄" = 1, "醋" = 1)
	faretype = FARE_LAVISH
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/greatsnackbuff

/obj/item/reagent_containers/food/snacks/rogue/royal_etruscalad
	name = "皇家伊特鲁斯卡沙拉"
	desc = "老疯公爵常拿这道混搭蔬菜当开胃菜。酸脆的伊特鲁斯卡沙拉上撒着酥松的烤面包丁，奢侈又美味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "etruscalad_royal"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	tastes = list("成熟的卷心菜" = 1, "番茄" = 1, "醋" = 1, "烤面包丁" = 1)
	faretype = FARE_LAVISH
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/pesto
	name = "青酱"
	desc = "纳瓦尔诺移民用本地石果、油和大蒜调出的奢华酱料，拌面吃最合适。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "pesto"
	tastes = list("清新鲜美的坚果香" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = 1, /datum/reagent/water/blessed = 1, /datum/reagent/drug/nicotine = 1, /datum/reagent/consumable/acorn_powder = 4)

/obj/item/reagent_containers/food/snacks/rogue/mujadara
	name = "小扁豆饭"
	desc = "小扁豆饭，啊，百味中的阿玛琳德！白米煮得粒粒弹牙！小扁豆的坚果浓香，正如普赛顿的爱！你实在当得起天下第二美味，贵族、战阵学者和一切良善之人都为你欢欣。小扁豆饭！千年如一日！既已近乎完美，又何必改动！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mujadara"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	faretype = FARE_FINE
	tastes = list("质朴的咸鲜甘甜，口感丰富又饱满" = 1)
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/mealbuff

/obj/item/reagent_containers/food/snacks/rogue/mujadara_meal
	name = "洋葱小扁豆饭"
	desc = "小扁豆饭女皇！万馔之尊！无人能与你媲美……你的扁豆颗颗完整，带着坚果香，米饭粒粒弹牙！你的洋葱赋予你神赐的甘甜！愿列王都为得你一碗而跪地喜泣。你果真尊贵，深受祂的赐福。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "mujadara_meal"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	faretype = FARE_LAVISH
	tastes = list("咸鲜温润的甘甜之下，透着醇厚的坚果香" = 1)
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/omelette_raw
	name = "生蛋饼"
	desc = "搅匀的蛋液，可以下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omeletteraw"
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/omelette
	rotprocess = SHELFLIFE_SHORT
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/omelette_raw_onion
	name = "生洋葱蛋饼"
	desc = "拌入洋葱碎的蛋液，可以下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omeletteraw_onion"
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_veggie
	rotprocess = SHELFLIFE_SHORT
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/omelette_raw_veggie
	name = "生蔬菜蛋饼"
	desc = "加了大把洋葱和青菜的蛋液，可以下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omeletteraw_veggie"
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_veggie
	rotprocess = SHELFLIFE_SHORT
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/omelette_raw_meat
	name = "生肉末蛋饼"
	desc = "拌入肉末的蛋液，可以下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omeletteraw_meat"
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_meat
	rotprocess = SHELFLIFE_SHORT
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/omelette
	name = "蛋饼"
	desc = "一块松软的蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 4
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/omelette_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("鸡蛋" = 1)

/obj/item/reagent_containers/food/snacks/rogue/omelette_slice
	name = "蛋饼切片"
	desc = "一角松软的蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette_slice"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("鸡蛋" = 1)

/obj/item/reagent_containers/food/snacks/rogue/omelette_veggie
	name = "蔬菜蛋饼"
	desc = "加了大把洋葱和青菜的蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette_veggie"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 4
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/omelette_veggie_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/mealbuff
	tastes = list("鸡蛋" = 1, "蔬菜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/omelette_veggie_slice
	name = "蔬菜蛋饼切片"
	desc = "厚实的一角蔬菜蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette_veggie_slice"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("鸡蛋" = 1, "蔬菜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/omelette_meat
	name = "肉末蛋饼"
	desc = "一块满是肉末的蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette_meat"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	rotprocess = SHELFLIFE_DECENT
	slices_num = 4
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/omelette_meat_slice
	slice_sound = TRUE
	eat_effect = /datum/status_effect/buff/mealbuff
	tastes = list("鸡蛋" = 1, "肉末" = 1)

/obj/item/reagent_containers/food/snacks/rogue/omelette_meat_slice
	name = "肉末蛋饼切片"
	desc = "一角咸香的肉末蛋饼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "omelette_meat_slice"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_QUARTER_MEAL)
	rotprocess = SHELFLIFE_DECENT
	tastes = list("鸡蛋" = 1, "肉末" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal
	list_reagents = list(/datum/reagent/consumable/nutriment = MEATSLAB_NUTRITION)
	faretype = FARE_FINE
	portable = FALSE
	warming = 5 MINUTES
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/mealbuff
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/cucumber
	name = "黄瓜鱼柳"
	desc = "熟鱼柳配生黄瓜片，黄瓜清脆爽口。风郡人和凌月人喜欢佐以香草和醋，吃来格外清爽。谷地人则常在上面撒些本地的牛至和百里香。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_cucumber"
	tastes = list("细嫩的鱼肉" = 1, "黄瓜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/ducal
	name = "公爵式鱼柳"
	desc = "煎鱼裹满了胡椒和大蒜。蒜香提鲜去腥，胡椒添了一丝辛辣。自古以来，谷地王室就最爱这样吃鱼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_ducal"
	tastes = list("细嫩的鱼肉" = 1, "胡椒" = 1, "大蒜" = 1)
	faretype = FARE_LAVISH
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/honey
	name = "蜜汁鱼柳"
	desc = "鱼柳淋上甘甜的蜂蜜，常选肉质紧实的鲟鱼或鲑鱼，让蜜香衬出鱼味的醇厚。格隆恩人和格伦泽尔霍夫特人都很爱吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_honey"
	tastes = list("细嫩的鱼肉" = 1, "蜂蜜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/jacksberry
	name = "杰克莓鱼柳"
	desc = "酸甜的杰克莓配上鱼柳。有时用鲑鱼，正合熊的胃口，也有人选味道清淡些的鱼。相传此菜源自格隆恩，因象征谷地教会的首任主教，在谷地尤其是南方也很受欢迎。它将登多尔与阿比索尔的领域合而为一，许多人因此称它为一道“虔诚”的菜。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_jacksberry"
	tastes = list("细嫩的鱼肉" = 1, "杰克莓" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/onion
	name = "洋葱鱼柳"
	desc = "鱼柳配煎洋葱，简单又美味。洋葱既能压下鱼腥，又添了些许甘甜和香气。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_onion"
	tastes = list("细嫩的鱼肉" = 1, "洋葱" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/potato
	name = "土豆鱼柳"
	desc = "北方玫瑰林里罗萨精灵的家常菜。少脂的鱼柳配上一份烤土豆。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_potato"
	tastes = list("细嫩的鱼肉" = 1, "土豆" = 1)

/obj/item/reagent_containers/food/snacks/rogue/filetmeal/tomato
	name = "番茄鱼柳"
	desc = "番茄酸中带鲜，正适合搭配味道清淡的鱼。伊特鲁斯卡人尤其喜欢这么吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "filet_tomato"
	tastes = list("细嫩的鱼肉" = 1, "番茄" = 1)

/obj/item/reagent_containers/food/snacks/rogue/plaicepepper
	name = "胡椒鲽鱼"
	desc = "鲽鱼！虽说随处可见，肉质却鲜美细嫩。撒上胡椒便足以迎合贵族的口味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "plaice_pepper"
	tastes = list("热鱼肉" = 1, "胡椒" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_LAVISH
	portable = FALSE
	warming = 5 MINUTES
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/mealbuff
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'

/obj/item/reagent_containers/food/snacks/rogue/plaicepepper/ducal
	name = "公爵式鲽鱼"
	desc = "胡椒本就能给鲽鱼提味，再加些大蒜，才有挑剔的老饕所追求的层次。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "plaice_ducal"
	tastes = list("热鱼肉" = 1, "胡椒" = 1, "大蒜" = 1)
	faretype = FARE_LAVISH
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/sunnyonion
	name = "洋葱太阳鱼"
	desc = "煎洋葱给这种滑溜难缠、刺多肉少的小鱼添了几分鲜味和香气。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "sunny_onion"
	tastes = list("热鱼肉" = 1, "洋葱" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_NEUTRAL
	portable = FALSE
	warming = 5 MINUTES
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/mealbuff
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'

/obj/item/reagent_containers/food/snacks/rogue/sunnypepper
	name = "胡椒太阳鱼"
	desc = "太阳鱼滑溜又常见，爱追逐阿斯特拉塔的光芒，素有穷人鱼之称。胡椒加得恰到好处，滋味就大不相同。在胡椒便宜的拉涅申，这道简单的菜是家常便饭。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "sunny_pepper"
	tastes = list("热鱼肉" = 1, "胡椒" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_NEUTRAL
	portable = FALSE
	warming = 5 MINUTES
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/mealbuff
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'

/obj/item/reagent_containers/food/snacks/rogue/sunnypepper/ducal
	name = "公爵式太阳鱼"
	desc = "怎样才能让一条不起眼的小鱼登上公爵的餐桌？撒完胡椒再放大蒜。况且，还有什么鱼比太阳鱼更配得上阿斯特拉塔的蒙福者？据说贵族宁愿吃别的任何鱼，可为了讨个好彩头，多数宴席仍会端上这道蒜香胡椒太阳鱼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "sunny_ducal"
	tastes = list("热鱼肉" = 1, "胡椒" = 1, "大蒜" = 1)
	faretype = FARE_FINE
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/sunnypotato
	name = "土豆太阳鱼"
	desc = "廉价的饵鱼配上土豆，便是正经的一顿农家饭。谷地沿海居民常吃这道菜，不过就连农民也宁愿换条别的鱼。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "sunny_potato"
	tastes = list("热鱼肉" = 1, "土豆" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_NEUTRAL
	portable = FALSE
	warming = 5 MINUTES
	rotprocess = SHELFLIFE_DECENT
	eat_effect = /datum/status_effect/buff/mealbuff
	drop_sound = 'sound/foley/dropsound/gen_drop.ogg'

/obj/item/reagent_containers/food/snacks/rogue/wienerstick
	name = "香肠串"
	desc = "把美味的肉馅灌进肠衣，再串上木棍。格伦泽尔霍夫特士兵看马戏时爱吃，行军时也爱吃。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddlewiener_step1"
	faretype = FARE_NEUTRAL
	bonus_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("鲜嫩的香肠" = 1)
	cooked_smell = /datum/pollutant/food/fried_sausage
	rotprocess = SHELFLIFE_EXTREME

/obj/item/reagent_containers/food/snacks/rogue/griddlewiener
	name = "松饼香肠串"
	desc = "裹着松饼外衣的油炸香肠，人人都爱，丰收节时尤其抢手。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddleweiner"
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	bitesize = 4
	tastes = list("松软的松饼" = 1, "鲜嫩的香肠" = 1)
	cooked_type = null
	eat_effect = /datum/status_effect/buff/greatsnackbuff
	rotprocess = SHELFLIFE_LONG
