/datum/z121_cuisine_preparation_recipe/twice_pork
	dish_name = "回锅肉"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/meat/pork_belly
	prep_name = "姜片五花肉"
	prep_icon = "prep_twice_pork"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/twice_pork
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份姜"),
		list("item" = /datum/reagent/consumable/ethanol/ricewine, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米酒")
	)

/datum/z121_cuisine_preparation_recipe/twice_pork_stir
	dish_name = "回锅肉（切片复炒）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/poached_twice_pork
	prep_name = "切好的熟五花肉片"
	prep_icon = "sliced_twice_pork"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/twice_pork_stir
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀将熟五花肉切成薄片"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/doubanjiang, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拌入一份豆瓣酱"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/scallion, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份葱"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "淋入酱油")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/twice_pork
	name = "待煮五花肉"
	desc = "一整块带皮五花肉配了姜片和米酒，等着入水煮熟。"
	icon_state = "raw_twice_pork"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/poached_twice_pork
	cuisine_time = 40 SECONDS
	cuisine_verb = "煮制"
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/twice_pork_stir
	name = "待煸回锅肉"
	desc = "五花肉片拌了豆瓣酱、葱和酱油，须下热油煸至肉片卷边。"
	icon_state = "raw_twice_pork_stir"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/twice_pork
	cuisine_time = 25 SECONDS
	cuisine_verb = "煸炒"
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/poached_twice_pork
	name = "煮熟的五花肉"
	desc = "姜酒煮熟的整块五花肉，肉皮还带着热气。放回信义菜板，用菜刀切薄片，再调味复炒。"
	icon_state = "poached_twice_pork"
	foodtype = MEAT
	eat_effect = null

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/twice_pork
	name = "回锅肉"
	desc = "红褐色的肉片煸得微卷，脂边透亮，青葱沾上了豆瓣酱汁。"
	icon_state = "twice_pork"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("煸香的五花肉" = 2, "葱香豆瓣" = 1)

/datum/z121_cuisine_preparation_recipe/chili_chicken
	dish_name = "辣子鸡"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/meat/poultry/cutlet
	prep_name = "切好的生鸡丁"
	prep_icon = "prep_chili_chicken"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/chili_chicken
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀把禽肉切成小丁"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "加盐调味"),
		list("item" = /datum/reagent/consumable/ethanol/ricewine, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米酒")
	)

/datum/z121_cuisine_preparation_recipe/chili_chicken_stir
	dish_name = "辣子鸡（配椒复炒）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_chili_chicken
	prep_name = "配上辣椒的炸鸡丁"
	prep_icon = "prep_chili_chicken_stir"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/chili_chicken_stir
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/chili, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份辣椒"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/chili, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "再加入一份辣椒"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/sichuan_pepper, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份花椒"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/veg/garlick_clove, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一瓣蒜")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/chili_chicken
	name = "待炸鸡丁"
	desc = "切成大小相仿的鸡丁，以盐和米酒腌过，等着下热油炸酥。"
	icon_state = "raw_chili_chicken"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_chili_chicken
	cuisine_time = 30 SECONDS
	cuisine_verb = "炸制"
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/chili_chicken_stir
	name = "待复炒辣子鸡"
	desc = "两份辣椒裹住金黄的鸡丁，花椒和蒜瓣已配齐，等着下锅炒香。"
	icon_state = "raw_chili_chicken_stir"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/chili_chicken
	cuisine_time = 20 SECONDS
	cuisine_verb = "复炒"
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_chili_chicken
	name = "炸酥的鸡丁"
	desc = "鸡丁外壳已炸得金黄。放回信义菜板，依次配入两份辣椒、花椒和蒜瓣，备好后再下锅。"
	icon_state = "fried_chili_chicken"
	foodtype = MEAT
	eat_effect = null

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/chili_chicken
	name = "辣子鸡"
	desc = "金黄酥脆的鸡丁藏在一堆殷红椒段里，翻开便闻得到花椒和焦蒜的香气。"
	icon_state = "chili_chicken"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("香酥鸡丁" = 2, "椒麻蒜香" = 1)

/datum/z121_cuisine_preparation_recipe/boiled_fish
	dish_name = "水煮鱼片"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/meat/fish
	prep_name = "片好的生鱼片"
	prep_icon = "prep_boiled_fish"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/boiled_fish
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀将生鱼柳斜片成薄片"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "加盐调味"),
		list("item" = /datum/reagent/consumable/ethanol/ricewine, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "淋入米酒"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/veg/cabbage_sliced, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "铺上一份卷心菜丝"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/doubanjiang, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拌入一份豆瓣酱"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/chili, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份辣椒"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/sichuan_pepper, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份花椒"),
		list("item" = /datum/reagent/consumable/oil/tallow, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "拌入炼制油脂")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/boiled_fish
	name = "待汆鱼片"
	desc = "生鱼片配着卷心菜丝、豆瓣和椒油，等着下沸水汆熟。另一只手须持空碗盛鱼汤。"
	icon_state = "raw_boiled_fish"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/boiled_fish
	cuisine_time = 30 SECONDS
	cuisine_verb = "汆煮"
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	needs_bowl = TRUE
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/boiled_fish
	name = "水煮鱼片"
	desc = "雪白的鱼片在红汤中微微打卷，底下垫着嫩菜叶，花椒浮在油星之间。"
	icon_state = "boiled_fish"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("鲜嫩鱼片" = 2, "麻辣红汤" = 1)

/datum/z121_cuisine_preparation_recipe/sour_potato
	dish_name = "酸辣土豆丝"
	base_type = /obj/item/reagent_containers/food/snacks/grown/potato/rogue
	prep_name = "切好的生土豆丝"
	prep_icon = "prep_sour_potato"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/sour_potato
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀将整颗土豆切成细丝"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/chili, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份辣椒"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/veg/garlick_clove, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一瓣蒜"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "加盐调味"),
		list("item" = /datum/reagent/consumable/z121_rice_vinegar, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米醋")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/sour_potato
	name = "待炒酸辣土豆丝"
	desc = "细土豆丝与红椒、蒜瓣拌在一处，带着米醋的清酸，等着入热油快炒。"
	icon_state = "raw_sour_potato"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/sour_potato
	cuisine_time = 20 SECONDS
	cuisine_verb = "快炒"
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/sour_potato
	name = "酸辣土豆丝"
	desc = "浅金色的土豆丝炒得刚断生，细红椒穿插其间，入口爽脆，酸辣开胃。"
	icon_state = "sour_potato"
	foodtype = VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("爽脆土豆丝" = 2, "米醋椒香" = 1)
