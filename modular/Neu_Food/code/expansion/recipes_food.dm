/datum/food_recipe/corndough
	name = "玉米面团"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corndough_base
	ingredients = list(/obj/item/reagent_containers/powder/cornmeal)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corndough
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/corn_balls
	name = "玉米面团球"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corndough
	ingredients = list(/obj/item/reagent_containers/powder/cornmeal)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corn_ball
	result_amount = 3
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/corn_flatdough
	name = "玉米薄饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corndough
	ingredients = list(/obj/item/kitchen/rollingpin = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corn_flatdough
	result_amount = 2
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/corndough_honey
	name = "蜂蜜玉米面团"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corndough
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/honey)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corndough_honey
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/corncake
	name = "玉米蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corndough
	ingredients = list(/obj/item/reagent_containers/food/snacks/egg)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/corncake_lemon
	name = "柠檬玉米蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lemon)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked_lemon
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/corncake_lime
	name = "青柠玉米蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lime)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/corncake_uncooked_lime
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/cornfrybread_pesto
	name = "青酱炸玉米饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/pesto)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread_guac
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/cornfrybread_salsa
	name = "莎莎酱炸玉米饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato, /obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/cornfrybread_salsa
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/eggdough
	name = "鸡蛋面团"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/dough
	ingredients = list(/obj/item/reagent_containers/food/snacks/egg)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdough
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/griddle_dough
	name = "松饼面糊"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdough
	ingredients = list(/obj/item/kitchen/rollingpin = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/griddle_uncooked
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/noodles
	name = "生面条"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughslice
	ingredients = list(/obj/item/kitchen/rollingpin = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughnoodles
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/sheet_noodles
	name = "生面片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/eggdoughslice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/spaghetti
	name = "番茄酱意面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/noodles
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sauce)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/spaghetti
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/spaghetti_pesto
	name = "青酱意面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/noodles
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/pesto)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/spaghetti_pesto
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/lasagna_red
	name = "红酱千层面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sauce)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_red
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/lasagna_pesto
	name = "青酱千层面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/pesto)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_pesto
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/lasagna_white
	name = "白酱千层面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cheese)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_white
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/lasagna_redwhite_from_red
	name = "红白双酱千层面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_red
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cheese)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_redwhite
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/lasagna_redwhite_from_white
	name = "红白双酱千层面"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_white
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sauce)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/eggdoughsheetnoodles_redwhite
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durumdough
	name = "卷饼面皮"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/flatdough
	ingredients = list(/obj/item/reagent_containers/powder/flour)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	result_amount = 2
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/durum_beans
	name = "红豆卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/beans)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_bulgur
	name = "碎麦饭卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_bulgur
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_cabbage
	name = "卷心菜卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/cabbage/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cabbage
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_cheese
	name = "奶酪卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cheddarwedge)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_mince
	name = "肉末卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_poultry
	name = "禽肉卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/durumdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/poultry)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_beans_with_mince
	name = "红豆肉末卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans_mince
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_mince_with_beans
	name = "红豆肉末卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/beans)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans_mince
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_cabbage_with_mince
	name = "卷心菜肉末卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cabbage
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince_cabbage
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_mince_with_cabbage
	name = "卷心菜肉末卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/cabbage/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_mince_cabbage
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_bulgur_with_poultry
	name = "禽肉碎麦饭卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_bulgur
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/poultry)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry_bulgur
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_poultry_with_bulgur
	name = "禽肉碎麦饭卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_poultry_bulgur
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_beans_with_cheese
	name = "奶酪红豆卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_beans
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cheddarwedge)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese_beans
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/durum_cheese_with_beans
	name = "奶酪红豆卷饼坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/beans)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/durum_cheese_beans
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/bulgur_carrot
	name = "胡萝卜碎麦饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/bulgur
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/carrot)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bulgur/carrot
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/bulgur_onion
	name = "洋葱碎麦饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/bulgur
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/preserved/onion_fried)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bulgur/onion
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/bulgur_meal_from_carrot
	name = "什锦碎麦饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/bulgur/carrot
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/preserved/onion_fried)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bulgur/meal
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/bulgur_meal_from_onion
	name = "什锦碎麦饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/bulgur/onion
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/carrot)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bulgur/meal
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/griddle_apple
	name = "苹果松饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/griddle
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/apple_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/apple
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/griddle_berry
	name = "浆果松饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/griddle
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/grown/fruit/blackberry, /obj/item/reagent_containers/food/snacks/grown/fruit/raspberry, /obj/item/reagent_containers/food/snacks/grown/berries/rogue))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/berry
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/griddle_poisonberry
	name = "浆果松饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/griddle
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/berries/rogue/poison)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/poisonberry
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/griddle_lemon
	name = "柠檬松饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/griddle
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lemon)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/griddle/fruit/lemon
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/decabun
	name = "未烤制的教廷面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	ingredients = list(/obj/item/clothing/neck/roguetown/psicross/undivided = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/decabun_raw
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/zbun
	name = "未烤制的齐佐面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	ingredients = list(/obj/item/clothing/neck/roguetown/psicross/inhumen = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/zbun_raw
	book_category = FOOD_CAT_BAKED
	/// Crosses that bear Zizo's mark. The amulets of the other inhumen gods are subtypes of hers, so they have to be left out by exact type.
	var/static/list/zizo_crosses = list(
		/obj/item/clothing/neck/roguetown/psicross/inhumen,
		/obj/item/clothing/neck/roguetown/psicross/inhumen/ancient,
		/obj/item/clothing/neck/roguetown/psicross/inhumen/bronze,
		/obj/item/clothing/neck/roguetown/psicross/inhumen/g,
	)

/datum/food_recipe/zbun/step_match(step, obj/item/ingredient)
	if(!(ingredient.type in zizo_crosses))
		return 0
	return ..()

/datum/food_recipe/decabun_jamtallow
	name = "黑莓果酱教廷面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/decabun
	ingredients = list(/obj/item/reagent_containers/food/snacks/jamtallowslice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/decabun_jamtallowed
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/decabun_marmalade
	name = "橘子酱教廷面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/decabun
	ingredients = list(/obj/item/reagent_containers/food/snacks/marmaladeslice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/decabun_marmaladed
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/zbun_jamtallow
	name = "黑莓果酱齐佐面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/zbun
	ingredients = list(/obj/item/reagent_containers/food/snacks/jamtallowslice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/zbun_jamtallow
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/zbun_marmalade
	name = "橘子酱齐佐面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/zbun
	ingredients = list(/obj/item/reagent_containers/food/snacks/marmaladeslice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/zbun_marmalade
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/zbun_zyn
	name = "烟叶齐佐面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/zbun
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/rogue/pipeweeddry)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/zbun_zyn
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/ham_smoked_sandwich
	name = "烤火腿面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/breadslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/smoked_ham_slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sandwich/ham_smoked
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/pesto
	name = "青酱"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/veg/garlick_clove
	ingredients = list(/obj/item/reagent_containers/powder/rocknut)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/pesto
	result_amount = 2
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/etruscalad
	name = "伊特鲁斯卡沙拉"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/veg/cabbage_sliced
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/etruscalad
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/dressed_etruscalad
	name = "油醋伊特鲁斯卡沙拉"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/etruscalad
	ingredients = list(/datum/reagent/consumable/vinaigrette = 5)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/dressed_etruscalad
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/royal_etruscalad
	name = "皇家伊特鲁斯卡沙拉"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/dressed_etruscalad
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/breadslice/toast)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/royal_etruscalad
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/salad
	name = "蔬菜沙拉"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/veg/cabbage_sliced
	ingredients = list(/obj/item/reagent_containers/glass/bowl)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/salad
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/mujadara
	name = "小扁豆饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/preserved/rice_cooked
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/lentils)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/mujadara
	book_category = FOOD_CAT_RICE

/datum/food_recipe/mujadara_meal
	name = "洋葱小扁豆饭"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/mujadara
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/preserved/onion_fried)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/mujadara_meal
	book_category = FOOD_CAT_RICE

/datum/food_recipe/omelette_meat
	name = "生肉末蛋饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw_meat
	book_category = FOOD_CAT_EGGS

/datum/food_recipe/omelette_onion
	name = "生洋葱蛋饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw_onion
	book_category = FOOD_CAT_EGGS

/datum/food_recipe/omelette_veggie
	name = "生蔬菜蛋饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw_onion
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/veg/cucumber_sliced, /obj/item/reagent_containers/food/snacks/rogue/veg/cabbage_sliced))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/omelette_raw_veggie
	book_category = FOOD_CAT_EGGS

/datum/food_recipe/filet_cucumber
	name = "黄瓜鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/veg/cucumber_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/cucumber
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_honey
	name = "蜜汁鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/honey)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/honey
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_jacksberry
	name = "杰克莓鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/berries/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/jacksberry
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_onion
	name = "洋葱鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/onion
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_potato
	name = "土豆鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/preserved/potato_baked, /obj/item/reagent_containers/food/snacks/rogue/preserved/potato_fried))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/potato
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_tomato
	name = "番茄鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/tomato
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/filet_ducal
	name = "公爵式鱼柳"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/pepperfish
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/garlick/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/filetmeal/ducal
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/plaice_pepper
	name = "胡椒鲽鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fryfish/plaice
	ingredients = list(/datum/reagent/consumable/blackpepper = 1)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/plaicepepper
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/plaice_ducal
	name = "公爵式鲽鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/plaicepepper
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/garlick/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/plaicepepper/ducal
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/sunny_pepper
	name = "胡椒太阳鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fryfish/sunny
	ingredients = list(/datum/reagent/consumable/blackpepper = 1)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sunnypepper
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/sunny_ducal
	name = "公爵式太阳鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/sunnypepper
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/garlick/rogue)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sunnypepper/ducal
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/sunny_onion
	name = "洋葱太阳鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fryfish/sunny
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sunnyonion
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/sunny_potato
	name = "土豆太阳鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fryfish/sunny
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/preserved/potato_baked, /obj/item/reagent_containers/food/snacks/rogue/preserved/potato_fried))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sunnypotato
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/chocolate_carp
	name = "巧克力鲤鱼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fryfish/carp
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chocolate_carp
	book_category = FOOD_CAT_SEAFOOD

/datum/food_recipe/wienerstick
	name = "香肠串"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked
	ingredients = list(/obj/item/grown/log/tree/stake)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/wienerstick
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/griddlewiener
	name = "生松饼香肠串"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/wienerstick
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/griddle_uncooked)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/griddlewiener_raw
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/drowsbanejam
	name = "卓尔克星菇酱"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/veg/garlick_clove
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced, /obj/item/reagent_containers/food/snacks/grown/mushroom/drowsbane)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/drowsbanejam
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/saigaita
	name = "生赛迦卷饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corn_flatdough
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince, /obj/item/reagent_containers/food/snacks/rogue/veg/potato_sliced, /obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced, /obj/item/reagent_containers/food/snacks/rogue/cheddarwedge, /obj/item/reagent_containers/food/snacks/egg))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/saigaita
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/huskbunbase
	name = "玉米叶包坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/corn_ball
	ingredients = list(/obj/item/natural/fibers)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/huskbunbase
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/huskbunraw
	name = "生玉米叶包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/huskbunbase
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/meat/mince, /obj/item/reagent_containers/food/snacks/rogue/veg/potato_sliced, /obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced, /obj/item/reagent_containers/food/snacks/rogue/cheddarwedge))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/huskbunraw
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/plato_steak
	name = "肉排玉米脆饼盘"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tostada
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/steak/fried)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tostada_meat
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/plato_frybird
	name = "炸禽肉玉米脆饼盘"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tostada
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/meat/poultry/cutlet/fried)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tostada_meat/chicken
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/plato_fish
	name = "酥鱼玉米脆饼盘"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tostada
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/rogue/fryfish, /obj/item/reagent_containers/food/snacks/rogue/meat/fish/fried))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tostada_meat/fish
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/plato_egg
	name = "煎蛋玉米脆饼盘"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tostada
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/friedegg)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tostada_meat/egg
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/chippile
	name = "太阳脆片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tostada
	ingredients = list(/obj/item/kitchen/rollingpin = COOKSTEP_TOOL)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chippile
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/chippile_cocaumole
	name = "椰果酱太阳脆片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/chippile
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cocaumole)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chippile/cocaumole
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/chip_cocaumole
	name = "蘸椰果酱的太阳脆片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/chip
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cocaumole/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chip_cocaumole
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/chippile_drowsbane
	name = "卓尔克星菇酱太阳脆片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/chippile
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/drowsbanejam)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chippile/drowsbane
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/chip_drowsbane
	name = "蘸卓尔克星菇酱的太阳脆片"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/chip
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/drowsbanejam/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/chip_drowsbane
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/mett
	name = "格伦泽尔生肉酱"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/mince/beef
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/veg/onion_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/mett
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/ribrack_honey
	name = "蜜汁肋排"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/ribrack
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/honey)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/ribrack/honey
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/herbsteak
	name = "香草肉排"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/steak/fried
	ingredients = list(/obj/item/reagent_containers/powder/herbs)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/herbsteak
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/herbbird
	name = "香草炸禽肉"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/poultry/cutlet/fried
	ingredients = list(/obj/item/reagent_containers/powder/herbs)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/herbbird
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/frysteak_drowsbane
	name = "卓尔克星菇煎肉排"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/steak/fried
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/drowsbanejam)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/frysteak_drowsbane
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/sausage_cocaumole
	name = "椰果酱香肠"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/sausage/cooked
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cocaumole)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/sausage_cocaumole
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/bun_grenz_cocaumole
	name = "椰果酱格伦泽尔面包肠"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/bun_grenz
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cocaumole)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bun_grenz_cocaumole
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/bun_grenz_cocaumole_alt
	name = "椰果酱格伦泽尔面包肠"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/sausage_cocaumole
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/bun)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/bun_grenz_cocaumole
	book_category = FOOD_CAT_SANDWICH

/datum/food_recipe/royal_truffle
	name = "皇家松露宴"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/meat/ham/steamed
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/truffles/cooked)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/royal_truffle
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/scone
	name = "原味司康饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/butterdoughslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/scone_plum
	name = "李子司康饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/plum)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_plum
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/scone_tangerine
	name = "蜜橘司康饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tangerine)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_tangerine
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/scone_chocolate
	name = "巧克力司康饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/scone_raw_choco
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/choco_pastry
	name = "巧克力酥点"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/piedough
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/choco_butterdough_slice
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/choco_bun
	name = "巧克力小面包"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate/slice)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/choco_bun_raw
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/apple_fritter
	name = "炸苹果饼"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/butterdoughslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/apple)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/fritter_raw
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/xylixbun
	name = "神秘面团"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/mushroom/drowsbane)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/xylixbun_raw
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/tartdough_lemon
	name = "柠檬凹窝挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tartdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lemon)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartdough_lemon
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/tartdough_lime
	name = "青柠凹窝挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tartdough
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lime)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartdough_lime
	book_category = FOOD_CAT_BAKED

/datum/food_recipe/crimsoncake_base
	name = "绯松蛋糕坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/cake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/plum)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/crimsoncake
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/crimsoncake
	name = "未烤制的绯松蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/crimsoncake
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/crimsoncake_ready
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tomatocake_base
	name = "番茄丝绒蛋糕坯"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/cake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tamtocake
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tomatocake
	name = "未烤制的番茄丝绒蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/tamtocake
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/cheese)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/tamtocake_ready
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/jellycake_apple
	name = "苹果果冻蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	ingredients = list(list(/obj/item/reagent_containers/food/snacks/grown/apple, /obj/item/reagent_containers/food/snacks/rogue/fruit/apple_sliced))
	result_type = /obj/item/reagent_containers/food/snacks/rogue/jellycake_apple
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/jellycake_lime
	name = "青柠果冻蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/lime)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/jellycake_lime
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/jellycake_pear
	name = "梨子果冻蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/pear)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/jellycake_pear
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/jellycake_plum
	name = "李子果冻蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/plum)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/jellycake_plum
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/jellycake_tangerine
	name = "蜜橘果冻蛋糕"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/jellycake_base
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tangerine)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/jellycake_tangerine
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_avocado
	name = "牛油果挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/avocado_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/avocado_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/avocado_half, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/avocado
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_chocolate
	name = "巧克力挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/chocolate/slice, /obj/item/reagent_containers/food/snacks/chocolate/slice, /obj/item/reagent_containers/food/snacks/chocolate/slice, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/chocolate
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_dragonfruit
	name = "火龙果挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/dragonfruit_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/dragonfruit_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/dragonfruit_half, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/dragonfruit
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_mango
	name = "芒果挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/mango_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/mango_half, /obj/item/reagent_containers/food/snacks/rogue/fruit/mango_half, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/mango
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_mangosteen
	name = "山竹挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/mangosteen_opened, /obj/item/reagent_containers/food/snacks/rogue/fruit/mangosteen_opened, /obj/item/reagent_containers/food/snacks/rogue/fruit/mangosteen_opened, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/mangosteen
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/tart_pineapple
	name = "菠萝挞"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/tartcrust
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/fruit/pineapple_slice, /obj/item/reagent_containers/food/snacks/rogue/fruit/pineapple_slice, /obj/item/reagent_containers/food/snacks/rogue/fruit/pineapple_slice, /obj/item/reagent_containers/food/snacks/sugar)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_tart/pineapple
	book_category = FOOD_CAT_CAKES

/datum/food_recipe/borowiki_pie_filling
	name = "未封口的牛肝菌派"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/piebottom
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/mushroom/borowiki, /obj/item/reagent_containers/food/snacks/grown/mushroom/borowiki, /obj/item/reagent_containers/food/snacks/grown/mushroom/borowiki)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/foodbase/borowiki_pie_open
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/borowiki_pie
	name = "未烤制的牛肝菌派"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/foodbase/borowiki_pie_open
	ingredients = list(/obj/item/reagent_containers/food/snacks/rogue/piedough)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/raw_pie/borowiki
	book_category = FOOD_CAT_COMBINATION

/datum/food_recipe/solyanka
	name = "酸杂拌汤配料"
	base_item = /obj/item/reagent_containers/food/snacks/rogue/fruit/cured_ollie
	ingredients = list(/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sliced, /obj/item/reagent_containers/food/snacks/rogue/meat/coppiette, /obj/item/reagent_containers/food/snacks/grown/fruit/lemon)
	result_type = /obj/item/reagent_containers/food/snacks/rogue/solyanka_fixings
	book_category = FOOD_CAT_COMBINATION
