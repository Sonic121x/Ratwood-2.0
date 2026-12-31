// 米团和八宝饭都从洗净的米起手，帮厨无需研读《风味美食录》就能捣制米团。
/datum/z121_cuisine_preparation_recipe/rice_dough
	dish_name = "米团"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/ricewet
	requires_knowledge = FALSE
	prep_name = "待捣的米"
	prep_icon = "rice_dough"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/rice_dough
	steps = list(
		list("item" = /obj/item/pestle, "kind" = "tool", "amount" = 0, "time" = 8 SECONDS, "text" = "用研杵把洗净的米捣成细腻的米团")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/rice_dough
	name = "米团"
	desc = "一团捣得细腻的生米，触手微黏。放上信义菜板，可以包花生汤圆或压制蜜汁年糕。"
	icon_state = "rice_dough"
	foodtype = GRAIN
	eat_effect = /datum/status_effect/debuff/uncookedfood

/datum/z121_cuisine_preparation_recipe/ingot_dumplings
	dish_name = "元宝水饺"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	prep_name = "擀薄的饺子皮"
	prep_icon = "pancake_sheet"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/ingot_dumplings
	steps = list(
		list("item" = /obj/item/kitchen/rollingpin, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用擀面杖擀出边薄心厚的圆皮"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/meat/mince/beef, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "在饺子皮中央放上一份碎肉糜", "icon" = "dumpling_filling", "name" = "铺了肉馅的饺子皮"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/scallion, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "撒上一份葱花"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拌入一份姜末"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "用酱油调馅，捏紧饺子皮，再把两角合拢")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/ingot_dumplings
	name = "生元宝水饺"
	desc = "饺子两角相扣，鼓鼓的肚子里裹着葱姜肉馅。下沸水煮，另一只手拿好空碗。"
	icon_state = "raw_ingot_dumplings"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/ingot_dumplings
	cuisine_verb = "煮制"
	cuisine_time = 30 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	needs_bowl = TRUE
	foodtype = GRAIN | MEAT

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/ingot_dumplings
	name = "元宝水饺"
	desc = "一碗白润饱满的水饺，薄皮透着肉馅的浅褐色。信义人把两角捏成元宝的模样，讨个富足的好彩头。"
	icon_state = "ingot_dumplings"
	foodtype = GRAIN | MEAT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("柔韧饺皮" = 1, "葱姜肉汁" = 2)

/datum/z121_cuisine_preparation_recipe/tangyuan
	dish_name = "花生汤圆"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/rice_dough
	prep_name = "配了花生的米团"
	prep_icon = "tangyuan_filling"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/tangyuan
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/peanut, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "在米团旁放一份花生"),
		list("item" = /obj/item/pestle, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用研杵将花生捣碎"),
		list("item" = /datum/reagent/consumable/sugar, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "把糖拌进花生碎，用米团包住馅心搓圆")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/tangyuan
	name = "生花生汤圆"
	desc = "圆滚滚的白团子，收口处还沾着几粒花生碎。下沸水煮，另一只手拿好空碗。"
	icon_state = "raw_tangyuan"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/tangyuan
	cuisine_verb = "煮制"
	cuisine_time = 25 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 20
	needs_bowl = TRUE
	foodtype = GRAIN | SUGAR

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/tangyuan
	name = "花生汤圆"
	desc = "雪白的汤圆浮在清汤里，一颗微微绽开，露出金褐色的花生糖馅。"
	icon_state = "tangyuan"
	foodtype = GRAIN | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("软糯米皮" = 1, "香甜花生馅" = 2)

/datum/z121_cuisine_preparation_recipe/honey_rice_cake
	dish_name = "蜜汁年糕"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/rice_dough
	prep_name = "待压的米团"
	prep_icon = "rice_dough"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/honey_rice_cake
	steps = list(
		list("item" = /obj/item/kitchen/rollingpin, "kind" = "tool", "amount" = 0, "time" = 5 SECONDS, "text" = "用擀面杖把米团压成厚薄均匀的长条")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/honey_rice_cake
	name = "生年糕"
	desc = "一条压实的白色米糕，表面还留着浅浅的擀痕。隔水蒸熟后，放回信义菜板淋蜜。"
	icon_state = "raw_rice_cake"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_rice_cake
	cuisine_verb = "蒸制"
	cuisine_time = 35 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	foodtype = GRAIN

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_rice_cake
	name = "蒸熟的年糕"
	desc = "刚出锅的年糕又白又软，米香扑鼻。放回信义菜板，趁热淋上蜂蜜。"
	icon_state = "steamed_rice_cake"
	foodtype = GRAIN
	eat_effect = null

/datum/z121_cuisine_preparation_recipe/honey_rice_cake_finish
	dish_name = "蜜汁年糕（淋蜜）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_rice_cake
	prep_name = "待淋蜜的年糕"
	prep_icon = "steamed_rice_cake"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/honey_rice_cake
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/honey, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "将一份蜂蜜均匀淋在热年糕上")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/honey_rice_cake
	name = "蜜汁年糕"
	desc = "琥珀色的蜂蜜沿着白糕的边角缓缓流下，在盘底积成一汪。趁热吃，绵软又黏牙。"
	icon_state = "honey_rice_cake"
	foodtype = GRAIN | SUGAR
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_THREE_QUARTER_MEAL)
	tastes = list("绵糯米糕" = 2, "清甜蜂蜜" = 1)

/datum/z121_cuisine_preparation_recipe/treasure_rice
	dish_name = "八宝饭"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/ricewet
	prep_name = "铺了花生的米"
	prep_icon = "rice_peanuts"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/treasure_rice
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/peanut, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "把一份花生铺在洗净的米上"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/raisins, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "撒上一份葡萄干"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/raisins/pear, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "铺上一份梨干块", "icon" = "rice_fruits", "name" = "铺了果干的米"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/raisins/plum, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "摆上一份李子干块"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/raisins/tangerine, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "沿边排上一份柑橘干块"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/raisins/strawberry, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "在中央点缀一份草莓干块"),
		list("item" = /datum/reagent/consumable/sugar, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "把糖均匀撒在果干和米粒上")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/treasure_rice
	name = "待蒸的八宝饭"
	desc = "花生与五色果干排成花样，缝隙间闪着细碎的糖粒。隔水蒸熟便能整盘上桌。"
	icon_state = "raw_treasure_rice"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/treasure_rice
	cuisine_verb = "蒸制"
	cuisine_time = 60 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 60
	foodtype = GRAIN | FRUIT | SUGAR

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/treasure_rice
	name = "八宝饭"
	desc = "一大盘扣成圆顶的甜米饭，花生和五色果干在饭面拼出一朵花。米粒吸饱了果香，晶莹透亮。"
	icon_state = "treasure_rice"
	foodtype = GRAIN | FRUIT | SUGAR
	faretype = FARE_LAVISH
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_TWO_MEALS)
	tastes = list("香甜米饭" = 2, "酸甜果干" = 2, "花生香" = 1)

/datum/z121_cuisine_preparation_recipe/sweet_sour_bass
	dish_name = "糖醋鲈鱼"
	base_type = /obj/item/reagent_containers/food/snacks/fish/bass
	prep_name = "划花的海鲈鱼"
	prep_icon = "bass_scored"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/sweet_sour_bass
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用切肉刀在鱼身两侧划出交错的花刀"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "把一份姜抹在刀口上"),
		list("item" = /datum/reagent/consumable/ethanol/ricewine, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米酒去腥"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "用食盐抹匀鱼身")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/sweet_sour_bass
	name = "待炸的海鲈鱼"
	desc = "整条鱼已用姜、米酒和盐腌好。先入热油炸酥，再放回信义菜板调糖醋汁。"
	icon_state = "raw_sweet_sour_bass"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_bass
	cuisine_verb = "炸制"
	cuisine_time = 35 SECONDS
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = MEAT

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_bass
	name = "炸酥的整鲈鱼"
	desc = "刀花在热油里绽开，鱼尾微翘。放回信义菜板，依次用糖、米醋和酱油调味。"
	icon_state = "fried_bass"
	foodtype = MEAT
	eat_effect = null

/datum/z121_cuisine_preparation_recipe/sweet_sour_bass_finish
	dish_name = "糖醋鲈鱼（调汁）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/fried_bass
	prep_name = "待调糖醋汁的炸鲈鱼"
	prep_icon = "bass_saucing"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/sweet_sour_bass
	steps = list(
		list("item" = /datum/reagent/consumable/sugar, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "一次撒足糖，让糖粒贴在热鱼上"),
		list("item" = /datum/reagent/consumable/z121_rice_vinegar, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米醋化开糖粒"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 2, "time" = 3 SECONDS, "text" = "添酱油调色，将糖醋汁浇匀")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/sweet_sour_bass
	name = "糖醋鲈鱼"
	desc = "一尾炸得金黄的鲈鱼从头到尾裹满了红亮的糖醋汁。酥脆的刀花下是雪白细嫩的鱼肉。"
	icon_state = "sweet_sour_bass"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("外酥里嫩的鲈鱼" = 2, "酸甜酱汁" = 2, "姜香" = 1)

/datum/z121_cuisine_preparation_recipe/ruyi_roll
	dish_name = "如意肉卷"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/omelette
	prep_name = "铺了肉馅的蛋饼"
	prep_icon = "roll_filling"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/ruyi_roll
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/meat/mince/beef, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "将一份碎肉糜薄薄铺在整张蛋饼上"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/scallion, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "撒上一份葱花"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拌入一份姜末"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "用酱油调味，从蛋饼两侧向中间卷紧")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/ruyi_roll
	name = "生如意肉卷"
	desc = "蛋饼从两头卷到一处，紧紧裹着生肉馅。隔水蒸透后，放回信义菜板切片。"
	icon_state = "raw_ruyi_roll"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_ruyi_roll
	cuisine_verb = "蒸制"
	cuisine_time = 40 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	foodtype = MEAT | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_ruyi_roll
	name = "蒸熟的如意肉卷"
	desc = "蒸透的肉馅把蛋皮撑得饱满紧实。放回信义菜板，用切肉刀横切成片。"
	icon_state = "steamed_ruyi_roll"
	foodtype = MEAT | VEGETABLES
	eat_effect = null

/datum/z121_cuisine_preparation_recipe/ruyi_roll_finish
	dish_name = "如意肉卷（切片）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_ruyi_roll
	prep_name = "待切的熟肉卷"
	prep_icon = "steamed_ruyi_roll"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/ruyi_roll
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用切肉刀横切肉卷，将切片排入盘中")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/ruyi_roll
	name = "如意肉卷"
	desc = "一片片肉卷整齐地码在盘中。金黄的蛋皮裹着肉馅，卷出两道相对的云纹，恰似如意头。"
	icon_state = "ruyi_roll"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_MEAL_AND_HALF)
	tastes = list("嫩滑蛋皮" = 1, "葱姜肉馅" = 2)
