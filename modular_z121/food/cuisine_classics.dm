/datum/z121_cuisine_preparation_recipe/steamed_bass
	dish_name = "清蒸鲈鱼"
	base_type = /obj/item/reagent_containers/food/snacks/fish/bass
	prep_name = "划花的海鲈鱼"
	prep_icon = "bass_scored"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/steamed_bass
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀在鱼身两侧划花"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "铺上一份姜"),
		list("item" = /datum/reagent/consumable/ethanol/ricewine, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "淋入米酒腌鱼")
	)

/datum/z121_cuisine_preparation_recipe/steamed_bass_finish
	dish_name = "清蒸鲈鱼（铺葱淋汁）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_bass
	prep_name = "铺好葱丝的熟鲈鱼"
	prep_icon = "bass_scallion"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/steamed_bass
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/scallion, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "把一份葱撕成细丝，铺在蒸熟的鱼身上"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "沿盘边淋入酱油")
	)

/datum/z121_cuisine_preparation_recipe/yuxiang_eggplant
	dish_name = "鱼香茄子"
	base_type = /obj/item/reagent_containers/food/snacks/grown/eggplant
	prep_name = "切条的生茄子"
	prep_icon = "eggplant_cut"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/yuxiang_eggplant
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀将整茄切成长条"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "撒盐腌茄条")
	)

/datum/z121_cuisine_preparation_recipe/yuxiang_eggplant_stir
	dish_name = "鱼香茄子（调汁复炒）"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/soft_eggplant
	prep_name = "待调鱼香汁的软茄条"
	prep_icon = "eggplant_aromatics"
	prep_cooked = TRUE
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/yuxiang_eggplant_stir
	steps = list(
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/veg/garlick_clove, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拍碎一瓣蒜，拌入软茄条"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/ginger, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "加入一份姜"),
		list("item" = /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient/doubanjiang, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "拌入一份豆瓣酱"),
		list("item" = /datum/reagent/consumable/sugar, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "加入糖"),
		list("item" = /datum/reagent/consumable/z121_rice_vinegar, "kind" = "reagent", "amount" = 3, "time" = 3 SECONDS, "text" = "淋入米醋"),
		list("item" = /datum/reagent/consumable/z121_soy_sauce, "kind" = "reagent", "amount" = 2, "time" = 3 SECONDS, "text" = "以酱油调足鱼香汁")
	)

/datum/z121_cuisine_preparation_recipe/scallion_pancake
	dish_name = "葱油饼"
	base_type = /obj/item/reagent_containers/food/snacks/rogue/doughslice
	prep_name = "擀薄的面皮"
	prep_icon = "pancake_sheet"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/scallion_pancake
	steps = list(
		list("item" = /obj/item/kitchen/rollingpin, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用擀面杖把小面团擀薄"),
		list("item" = /datum/reagent/consumable/oil/tallow, "kind" = "reagent", "amount" = 2, "time" = 3 SECONDS, "text" = "将炼制油脂抹匀"),
		list("item" = /datum/reagent/consumable/sodiumchloride, "kind" = "reagent", "amount" = 1, "time" = 3 SECONDS, "text" = "薄薄撒一层盐"),
		list("item" = /obj/item/reagent_containers/food/snacks/grown/z121/scallion, "kind" = "food", "amount" = 0, "time" = 3 SECONDS, "text" = "撒上一份葱花，将面皮卷起", "icon" = "pancake_coil", "name" = "葱油面卷"),
		list("item" = /obj/item/kitchen/rollingpin, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用擀面杖将面卷压成圆饼")
	)

/datum/z121_cuisine_preparation_recipe/stewed_pear
	dish_name = "冰糖炖梨"
	base_type = /obj/item/reagent_containers/food/snacks/grown/fruit/pear
	prep_name = "切盖去核的梨"
	prep_icon = "pear_cored"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/stewed_pear
	steps = list(
		list("item" = /obj/item/rogueweapon/huntingknife/cleaver, "kind" = "tool", "amount" = 0, "time" = 3 SECONDS, "text" = "用菜刀切下梨盖，挖去梨核"),
		list("item" = /datum/reagent/consumable/sugar, "kind" = "reagent", "amount" = 5, "time" = 3 SECONDS, "text" = "将糖填入梨心，盖上梨盖")
	)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/steamed_bass
	name = "姜酒腌鲈鱼"
	desc = "姜片贴着划开的鱼身，米酒已浸进刀口。入锅隔水蒸，出锅后放回信义菜板铺葱淋汁。"
	icon_state = "bass_marinated"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_bass
	cuisine_verb = "蒸制"
	cuisine_time = 35 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 30
	foodtype = MEAT

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/yuxiang_eggplant
	name = "待过油的盐渍茄条"
	desc = "紫皮茄条渗出细细的水珠，须入热油炸软再回菜板配汁。"
	icon_state = "eggplant_salted"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/soft_eggplant
	cuisine_verb = "过油"
	cuisine_time = 20 SECONDS
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/yuxiang_eggplant_stir
	name = "待炒的鱼香茄条"
	desc = "软茄条拌好了蒜姜、豆瓣与糖醋汁，等着下锅把汁炒亮。"
	icon_state = "eggplant_sauced"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/yuxiang_eggplant
	cuisine_verb = "炒制"
	cuisine_time = 20 SECONDS
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/scallion_pancake
	name = "待煎的葱油饼"
	desc = "压平的圆饼上还看得见盘卷的纹路，葱花藏在面层之间。"
	icon_state = "pancake_flat"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/scallion_pancake
	cuisine_verb = "煎制"
	cuisine_time = 25 SECONDS
	liquid_type = /datum/reagent/consumable/oil/tallow
	liquid_amount = 5
	foodtype = GRAIN | VEGETABLES

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/stewed_pear
	name = "填糖的生梨"
	desc = "糖已填进梨心，梨盖轻轻搭在上面。炖梨下锅时，另一只手要拿一只空碗。"
	icon_state = "pear_sugared"
	result_type = /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/stewed_pear
	cuisine_verb = "慢炖"
	cuisine_time = 40 SECONDS
	liquid_type = /datum/reagent/water
	liquid_amount = 20
	needs_bowl = TRUE
	foodtype = FRUIT

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/steamed_bass
	name = "蒸熟的整鲈鱼"
	desc = "鱼肉刚好离骨，刀口已透出雪白的肉瓣。放回信义菜板，铺葱丝，淋酱油。"
	icon_state = "bass_steamed"
	foodtype = MEAT
	eat_effect = null

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage/soft_eggplant
	name = "过油的软茄条"
	desc = "茄条炸得柔软，紫皮油润。放回信义菜板拌蒜姜与鱼香汁，再下油锅。"
	icon_state = "eggplant_fried"
	foodtype = VEGETABLES
	eat_effect = null

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/steamed_bass
	name = "清蒸鲈鱼"
	desc = "银灰色的整鲈鱼卧在浅盘里，刀口露出白嫩鱼肉，细葱丝搭在鱼背上。"
	icon_state = "steamed_bass"
	foodtype = MEAT | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_FULL_MEAL)
	tastes = list("清鲜鱼肉" = 2, "葱姜豉香" = 1)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/yuxiang_eggplant
	name = "鱼香茄子"
	desc = "紫皮茄条裹着红褐色亮汁，切面金软，咸甜酸辣里透出蒜香。"
	icon_state = "yuxiang_eggplant"
	foodtype = VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("软糯茄肉" = 2, "蒜香糖醋汁" = 1)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/scallion_pancake
	name = "葱油饼"
	desc = "金黄饼面带着深浅不一的焦斑，揭开酥层，还能看见青绿的葱花。"
	icon_state = "scallion_pancake"
	foodtype = GRAIN | VEGETABLES
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("酥脆面层" = 2, "葱油香" = 1)

/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/stewed_pear
	name = "冰糖炖梨"
	desc = "浅碗里盛着清甜的糖水，梨肉炖得金黄透亮，带柄的梨盖微微错开。"
	icon_state = "stewed_pear"
	foodtype = FRUIT
	list_reagents = list(/datum/reagent/consumable/nutriment = NUTRITION_HALF_MEAL)
	tastes = list("清甜梨汁" = 2, "冰糖甜香" = 1)
