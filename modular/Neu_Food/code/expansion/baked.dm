/obj/item/reagent_containers/food/snacks/rogue/foodbase/decabun_raw
	name = "未烤制的教廷面包"
	desc = "一块生面团，上面压出了圣座护符的印记。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "decabun_raw"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/decabun

/obj/item/reagent_containers/food/snacks/rogue/foodbase/zbun_raw
	name = "未烤制的齐佐面包"
	desc = "一块生面团，上面压出了齐佐的印记。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "zbun_raw"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/zbun

/obj/item/reagent_containers/food/snacks/rogue/decabun
	name = "教廷面包"
	desc = "一只印着十神圣徽的小面包。十神永为一体，绝不分离。若说有什么能把祂们分开，\
		恐怕只有一勺黑莓果酱或橘子酱了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "decabun"
	list_reagents = list(/datum/reagent/consumable/nutriment = SMALLDOUGH_NUTRITION)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("面包" = 1)
	bitesize = 3
	rotprocess = SHELFLIFE_EXTREME

/obj/item/reagent_containers/food/snacks/rogue/decabun_jamtallowed
	name = "黑莓果酱教廷面包"
	desc = "教廷面包被狠心掰开，厚厚抹了一层黑莓果酱。虽分作两半，却又在甜蜜中合而为一。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "decabun_jamtallow"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	faretype = FARE_LAVISH
	w_class = WEIGHT_CLASS_NORMAL
	bitesize = 4
	rotprocess = SHELFLIFE_EXTREME
	tastes = list("酸甜的果酱" = 1, "奢靡的甜味" = 1)
	eat_effect = /datum/status_effect/buff/greatsnackbuff

/obj/item/reagent_containers/food/snacks/rogue/decabun_marmaladed
	name = "橘子酱教廷面包"
	desc = "教廷面包裹上了一层酸香扑鼻的橘子酱。头一口往往酸得叫人一愣，\
		细尝起来却很顺口。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "decabun_marmalade"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	faretype = FARE_LAVISH
	w_class = WEIGHT_CLASS_NORMAL
	bitesize = 4
	rotprocess = SHELFLIFE_EXTREME
	tastes = list("甜中带酸的果酱" = 1, "浓烈诱人的酸味" = 1)
	eat_effect = /datum/status_effect/buff/greatsnackbuff

/obj/item/reagent_containers/food/snacks/rogue/zbun
	name = "齐佐面包"
	desc = "一只印着遗忘女士齐佐那可怕印记的小面包。抹点黑莓果酱、橘子酱，或夹上一片西池干烟叶，还能让它更进一步。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "zbun"
	list_reagents = list(/datum/reagent/consumable/nutriment = SMALLDOUGH_NUTRITION)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("面包" = 1)
	bitesize = 3
	rotprocess = SHELFLIFE_EXTREME

/obj/item/reagent_containers/food/snacks/rogue/zbun_jamtallow
	name = "黑莓果酱齐佐面包"
	desc = "齐佐面包被狠心剖开，厚厚抹上黑莓果酱。它甘愿开膛破肚，任人往肚里塞满果酱，\
		换来了比从前美妙得多的滋味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "zbun_jamtallow"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	faretype = FARE_LAVISH
	w_class = WEIGHT_CLASS_NORMAL
	bitesize = 4
	rotprocess = SHELFLIFE_EXTREME
	tastes = list("酸甜的果酱" = 1, "奢靡的甜味" = 1)
	eat_effect = /datum/status_effect/buff/greatsnackbuff

/obj/item/reagent_containers/food/snacks/rogue/zbun_marmalade
	name = "橘子酱齐佐面包"
	desc = "齐佐面包被狠心剖开，厚厚抹上橘子酱。它甘愿开膛破肚，任人往肚里塞满橘子酱，\
		换来了比从前美妙得多的滋味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "zbun_marmalade"
	list_reagents = list(/datum/reagent/consumable/nutriment = SMALLDOUGH_NUTRITION)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("面包" = 1)
	bitesize = 3
	rotprocess = SHELFLIFE_EXTREME

/obj/item/reagent_containers/food/snacks/rogue/zbun_zyn
	name = "烟叶齐佐面包"
	desc = "教士们用完羊皮纸后想出的怪点子。把齐佐面包切成两半，往中间夹一片西池干烟叶。\
		卖相惨不忍睹，吃起来应该还行……吧？"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "zbun_zyn"
	list_reagents = list(/datum/reagent/consumable/nutriment = SMALLDOUGH_NUTRITION,
		/datum/reagent/drug/nicotine = 5)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("面包" = 1, "烟叶" = 1)
	bitesize = 3
	rotprocess = SHELFLIFE_EXTREME

/obj/item/reagent_containers/food/snacks/rogue/challah
	name = "辫子面包"
	desc = "恩什科姆人用发酵面团和鸡蛋烤成的面包。太阳王朝曾以它“拒斥阿斯特拉塔的黄油之香”为由，明令禁止烘烤这种面包，当地的普赛顿信徒却一直照吃不误。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "challah4"
	slices_num = 4
	bitesize = 5
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/challah_slice
	list_reagents = list(/datum/reagent/consumable/nutriment = DOUGH_NUTRITION)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("松软绵密的鸡蛋面团" = 1)
	slice_batch = FALSE
	slice_sound = TRUE
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/challah_slice
	name = "辫子面包片"
	desc = "有些人觉得面包切好后还得蘸点盐才算圆满。眼下就这么吃吧。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "challah_slice"
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("松软绵密的鸡蛋面团" = 1)
	list_reagents = list(/datum/reagent/consumable/nutriment = SMALLDOUGH_NUTRITION)
	bitesize = 3
	rotprocess = SHELFLIFE_LONG
	dropshrink = 0.8
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/bulgur
	name = "碎麦饭"
	desc = "千百年来，这碗用碎麦粒熬成的粗饭养活了纳莱迪人。要是添些烤胡萝卜或洋葱，吃起来想必更香。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur_2"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	faretype = FARE_NEUTRAL
	tastes = list("带着坚果香的朴实麦粒" = 1)
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/bulgur/onion
	name = "洋葱碎麦饭"
	desc = "洋葱给碎麦饭添了几分咸香甘甜，吃起来越发顺口。碎麦和洋葱都耐放，纳莱迪的士兵常以此为军粮，当地人便叫它“拉林迪碎麦饭”。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur_onion"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	tastes = list("麦粒淡淡的坚果香和洋葱的焦甜咸香" = 1)

/obj/item/reagent_containers/food/snacks/rogue/bulgur/carrot
	name = "胡萝卜碎麦饭"
	desc = "把烤好的胡萝卜切丁，拌进煮熟的碎麦里，就是沙漠农家的家常饭。比洛马里河一带尤其适合种胡萝卜，这道饭在那里最为常见，因而又叫“河畔碎麦饭”。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur_carrot"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	tastes = list("麦粒淡淡的坚果香和蔬菜的清甜" = 1)

/obj/item/reagent_containers/food/snacks/rogue/bulgur/meal
	name = "什锦碎麦饭"
	desc = "这碗碎麦饭奢侈得近乎挥霍，既有炒到焦甜咸香的洋葱，又有文火烤软后切丁的胡萝卜。除了女皇本人的御膳，沙漠田地里再也凑不出更好的饭菜了！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur_meal"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("蔬菜绵润的甘甜和麦粒饱满的坚果香" = 1)
	eat_effect = /datum/status_effect/buff/mealbuff
	faretype = FARE_FINE

/obj/item/reagent_containers/food/snacks/rogue/griddle_uncooked
	name = "松饼面糊"
	desc = "一摊满是蛋香的面糊，早就等不及要下锅了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddle_uncooked"
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/griddle
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/griddle
	name = "松饼"
	desc = "蓬松的松饼煎得恰到好处，朴素却美味。铺片黄油、淋点蜂蜜，或是放片巧克力让它慢慢融化，都很合适。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddle"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	w_class = WEIGHT_CLASS_NORMAL
	bitesize = 4
	eat_effect = /datum/status_effect/buff/snackbuff
	tastes = list("蓬松柔软的面饼" = 1)
	rotprocess = SHELFLIFE_LONG

/obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/apple
	name = "苹果松饼"
	desc = "蓬松的松饼煎得恰到好处，上面盖着一层爽脆的苹果片，像是给它掖好了被子。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddleapple"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	tastes = list("蓬松柔软的面饼" = 1, "焦糖苹果片" = 1)

/obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/berry
	name = "浆果松饼"
	desc = "蓬松的松饼煎得恰到好处，每颗浆果周围都晕开一圈果汁，像一双双圆溜溜的小眼睛正盯着你。妙极了！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddleberry"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	tastes = list("蓬松柔软的面饼" = 1, "甜浆果泥" = 1)

/obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/lemon
	name = "柠檬松饼"
	desc = "蓬松的松饼煎得恰到好处，酸得连主教都得皱起脸来！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddlelemon"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	tastes = list("蓬松柔软的面饼" = 1, "酸溜溜的柠檬果肉" = 1)

/obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/poisonberry
	name = "浆果松饼"
	desc = "蓬松的松饼煎得恰到好处，每颗浆果周围都晕开一圈果汁，像一双双圆溜溜的小眼睛正盯着你。妙极了！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "griddleberry"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF, /datum/reagent/berrypoison = 5)
	tastes = list("蓬松柔软的面饼" = 1, "苦浆果泥" = 1)

/obj/item/reagent_containers/food/snacks/rogue/sandwich/ham_smoked
	name = "烤火腿面包"
	desc = "一片面包上铺着厚厚一片烟熏火腿。相传这两种滋味合在一起，光凭那股鲜香就能撼动山岳。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bread_ham"
	tastes = list("烟熏火腿" = 1,"面包" = 1)
	rotprocess = null
