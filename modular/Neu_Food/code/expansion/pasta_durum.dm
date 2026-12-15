/obj/item/reagent_containers/food/snacks/rogue/lasagna
	name = "红酱千层面"
	desc = "食材有限，便在一层层面片间铺上新鲜番茄酱。有人管这叫纳瓦尔诺式千层面，可就连当地人也多半照蒙特卡里纳的做法来。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lasagna"
	faretype = FARE_NEUTRAL
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	tastes = list("浓滑咸香的番茄" = 1, "柔软的面片" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/buff/mealbuff
	rotprocess = SHELFLIFE_LONG
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/lasagna_white
	name = "白酱千层面"
	desc = "面片之间层层铺着奶油白酱和融化的奶酪。一位蒙特卡里纳宫廷厨师将千层面带到了瓦洛里亚，可番茄价格昂贵，当地人索性改用地道的奥塔瓦白酱。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lasagna_white"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER)
	tastes = list("丝滑的奶油白酱" = 1, "奶酪面片" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/buff/mealbuff
	rotprocess = SHELFLIFE_LONG
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/lasagna_redwhite
	name = "红白双酱千层面"
	desc = "面片间慷慨地铺满番茄酱和奶酪。做法如此简单，滋味却浓得出奇。蒙特卡里纳皇家海军的佣兵统领和舰长最恨离港，因为谁也说不准下次再大嚼这道裹满奶酪和酱汁的军中美食是何年何月。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lasagna_redwhite"
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	tastes = list("浓滑咸香的番茄" = 1, "面片间融化的奶酪" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/buff/greatmealbuff
	rotprocess = SHELFLIFE_LONG
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/lasagna_pesto
	name = "青酱千层面"
	desc = "面片叠得精巧，每一层都匀匀抹着青酱。滋味只能用“窜劲十足”来形容，青酱中的石果仿佛受热沸腾了。谷地贵族尤其偏爱这一味，倒是来访的蒙特卡里纳名门子弟偶尔会觉得这味道实在有辱门风。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lasagna_pesto"
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_QUARTER, /datum/reagent/consumable/acorn_powder = 4, /datum/reagent/drug/nicotine = 4)
	tastes = list("蒜香石果青酱" = 1, "柔软的面片" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/buff/greatmealbuff
	rotprocess = SHELFLIFE_LONG
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/markook
	name = "纳莱迪薄饼"
	desc = "在平底锅里烙成的薄饼，焦脆又有嚼劲。纳莱迪大家族聚餐时少不了这美味的圆饼，一烙就是一大摞。要是连一张都没剩，那就是日子不好过了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "markook"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	faretype = FARE_NEUTRAL
	tastes = list("焦脆的面饼" = 1)
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/durum_bulgur
	name = "碎麦饭卷饼"
	desc = "纳莱迪厨房里最朴素的主食之一，卷饼里裹着卷心菜和碎麦饭。吃素的瑜伽修士发誓，这就是普赛顿留在人间的爱。毕竟它确实既顶饱又合口……"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_bulgur"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	faretype = FARE_NEUTRAL
	tastes = list("咸香劲道的面饼，带着坚果香" = 1)
	rotprocess = SHELFLIFE_LONG
	eat_effect = /datum/status_effect/buff/snackbuff

/obj/item/reagent_containers/food/snacks/rogue/durum_poultry_bulgur
	name = "禽肉碎麦饭卷饼"
	desc = "无论是庆祝驱逐灯灵、农家办喜事，还是过普赛顿的圣日，席间都常能见到这种卷饼。昔日有位女皇下令，每个农民每周都该吃到一份。忠诚的哈里发们至今仍遵奉着这道谕令。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_poultry_bulgur"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_FINE
	tastes = list("焦脆劲道的饼皮裹着鲜嫩多汁的禽肉和坚果的甘甜" = 1)
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/buff/mealbuff

/obj/item/reagent_containers/food/snacks/rogue/durum_mince_cabbage
	name = "卷心菜肉末卷饼"
	desc = "卷饼中的沙阿，万饼之王。削碎的香料肉裹着卷心菜丝，烤得鲜嫩无比。干了漂亮活儿、身为贵族斩杀了灯灵，或只是想尽情享受人生，都值得用这道美食犒劳自己。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_mince_cabbage"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_FINE
	tastes = list("酥饼里裹着香得滴油的调味肉和鲜嫩清甜的蔬菜" = 1)
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/buff/mealbuff

/obj/item/reagent_containers/food/snacks/rogue/durum_beans_mince
	name = "红豆肉末卷饼"
	desc = "卷饼中的哈里发，在百饼中稳居次席。削碎的香料肉配上一勺熟豆，卷起来烤得鲜嫩无比。士兵吃了长肌肉，苦力和匠人吃了有力气干活。吃上这样一顿，身上准能长点肉。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_mince_beans"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_FINE
	tastes = list("香得滴油的调味肉，口感劲道又扎实" = 1)
	rotprocess = SHELFLIFE_EXTREME
	eat_effect = /datum/status_effect/buff/mealbuff

/obj/item/reagent_containers/food/snacks/rogue/durum_cheese_beans
	name = "奶酪红豆卷饼"
	desc = "卷饼家族的外来客。浓郁黏稠的奶酪片与豆子融为一体，塞满了整个饼卷。奥塔瓦圣战后，双方关系缓和，纳莱迪人便为来访的审判庭使节创出了这种新吃法。使节们对它的偏爱传遍两国，奶酪也成了维拉伦的主要进口货之一。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_cheese_beans"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	faretype = FARE_LAVISH
	tastes = list("酥脆面饼裹着浓郁劲道的奶酪馅" = 1)
	rotprocess = null
	eat_effect = /datum/status_effect/buff/greatmealbuff

/obj/item/reagent_containers/food/snacks/rogue/noodles
	name = "白水面条"
	desc = "湿漉漉的面条，淡而无味。饿急了倒也能这么吃，不过还是拌些酱吧。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "noodle"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_TINY
	tastes = list("寡淡的面条" = 1)
	bitesize = 2
	rotprocess = SHELFLIFE_EXTREME
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/sheetnoodles
	name = "白水面片"
	desc = "湿漉漉的面片，淡而无味。糟糕，现在没法往上铺奶酪或酱汁了……全毁了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "sheetnoodle"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	faretype = FARE_NEUTRAL
	w_class = WEIGHT_CLASS_TINY
	tastes = list("淡而无味的失望" = 1)
	bitesize = 2
	rotprocess = SHELFLIFE_EXTREME
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/spaghetti
	name = "番茄酱意面"
	desc = "面条拌上新鲜番茄酱，深受伊特鲁斯卡群岛居民喜爱。人说纳瓦尔诺菜滋味丰厚，用料却寒酸。在与蒙特卡里纳统一前，他们也只能用这几样食材。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "spaghetti"
	faretype = FARE_FINE
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("浓滑咸香的番茄" = 1, "弹牙的面条" = 1)
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = /datum/status_effect/buff/snackbuff
	rotprocess = SHELFLIFE_DECENT
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/spaghetti_pesto
	name = "青酱意面"
	desc = "用带着烟熏香的石果和大蒜精心调出香酱，再拌入面条。谷地人善于就地取材，纳瓦尔诺人巧思过人，一盘面里两者兼得。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "spaghetti_pesto"
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL, /datum/reagent/consumable/acorn_powder = 4, /datum/reagent/drug/nicotine = 1)
	faretype = FARE_LAVISH
	w_class = WEIGHT_CLASS_NORMAL
	tastes = list("揉合坚果、香草和蒜香的酱汁"=1, "弹牙的面条" = 1)
	eat_effect = /datum/status_effect/buff/greatsnackbuff
	rotprocess = SHELFLIFE_DECENT
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/eggdough
	name = "鸡蛋面团"
	desc = "少了传统，祖辈的遗泽便无所归依。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdough"
	color = "#feffc1"
	slices_num = 2
	slice_batch = TRUE
	slice_path = /obj/item/reagent_containers/food/snacks/rogue/eggdoughslice
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/challah
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL
	slice_sound = TRUE

/obj/item/reagent_containers/food/snacks/rogue/eggdoughslice
	name = "鸡蛋面团块"
	desc = "切下一小块童年，叫人记起自己的来处。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughslice"
	color = "#feffc1"
	slices_num = 0
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/eggdoughnoodles
	name = "生面条"
	desc = "一把柔软颤动的生面条，即将让美梦成真。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughnoodle"
	color = "#feffc1"
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL
	boiled_type = /obj/item/reagent_containers/food/snacks/rogue/noodles

/obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles
	name = "生面片"
	desc = "平展的面片，可以铺上酱汁、奶酪，或两样都加。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughsheetnoodle"
	color = "#feffc1"
	slices_num = 0
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL
	boiled_type = /obj/item/reagent_containers/food/snacks/rogue/sheetnoodles

/obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_red
	name = "未烤制的红酱千层面"
	desc = "面片上铺满了番茄酱，可以入炉烘烤，也可以再加些奶酪。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughsheetnoodle_red"
	color = "#feffc1"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/lasagna
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_white
	name = "未烤制的白酱千层面"
	desc = "按瓦洛里亚的做法在面片上铺满了奶酪，可以入炉烘烤，也可以再加些酱汁。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughsheetnoodle_white"
	color = "#feffc1"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/lasagna_white
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_redwhite
	name = "未烤制的红白双酱千层面"
	desc = "按蒙特卡里纳的做法在面片上铺满了奶酪和酱汁，可以入炉烘烤了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughsheetnoodle_redwhite"
	color = "#feffc1"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/lasagna_redwhite
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_pesto
	name = "未烤制的青酱千层面"
	desc = "按谷地的做法在面片上抹了青酱，可以入炉烘烤了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "eggdoughsheetnoodle_pesto"
	color = "#feffc1"
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/lasagna_pesto
	cooked_smell = /datum/pollutant/food/bread
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/reagent_containers/food/snacks/rogue/durumdough
	name = "卷饼面皮"
	desc = "面团擀得几乎像窗玻璃一样薄，拿起来得轻手轻脚，很快就能烙熟。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum"
	slices_num = null
	slice_batch = FALSE
	slice_path = null
	w_class = WEIGHT_CLASS_NORMAL
	slice_sound = TRUE
	tastes = list("未发酵的生面团" = 1)
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/markook

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_bulgur
	name = "碎麦饭卷饼坯"
	desc = "还没做完的农家卷饼。它见证了穷苦人的坚韧，也体现了某些严守素食戒律的瑜伽修士的生活方式。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_bulgur_2"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/bread
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/durum_bulgur

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry
	name = "禽肉卷饼坯"
	desc = "裹着鲜嫩炸禽肉的卷饼。朋友，今天咱们庆祝什么？馅还差一点……来点碎麦饭就好。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_poultry"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry_bulgur
	name = "禽肉碎麦饭卷饼坯"
	desc = "裹着鲜嫩炸禽肉的卷饼。朋友，今天咱们庆祝什么？"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_poultry_bulgur_2"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/durum_poultry_bulgur

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince
	name = "肉末卷饼坯"
	desc = "面皮裹着削碎的筋肉和香料。升华之时不能一拖再拖，这道厨房炼金术还缺些填料……卷心菜或红豆就够了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_mince"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cabbage
	name = "卷心菜卷饼坯"
	desc = "面皮裹着青翠的菜叶。升华之时不能一拖再拖，这道厨房炼金术还缺些填料……肉末就够了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_cabbage"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince_cabbage
	name = "卷心菜肉末卷饼坯"
	desc = "面皮裹着削碎的筋肉和香料。升华之时不能一拖再拖。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_mince_cabbage_2"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/durum_mince_cabbage

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans
	name = "红豆卷饼坯"
	desc = "面皮裹着几颗朴实的红豆。升华之时不能一拖再拖，这道厨房炼金术还缺些填料……奶酪或肉末就够了。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_beans"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/bread

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans_mince
	name = "红豆肉末卷饼坯"
	desc = "面皮裹着削碎的筋肉和香料。升华之时不能一拖再拖。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_mince_beans_2"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/fried_meat
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/durum_beans_mince

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese
	name = "奶酪卷饼坯"
	desc = "可控腐败的奇迹，遇上了淀粉的炼金术。只消用热力催化便大功告成。等等……好像还差点馅。加点红豆？"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_cheese"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/pastry

/obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese_beans
	name = "奶酪红豆卷饼坯"
	desc = "可控腐败的奇迹，遇上了淀粉的炼金术。只消用热力催化便大功告成。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "durum_cheese_beans_2"
	w_class = WEIGHT_CLASS_NORMAL
	eat_effect = null
	cooked_smell = /datum/pollutant/food/pastry
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/durum_cheese_beans
