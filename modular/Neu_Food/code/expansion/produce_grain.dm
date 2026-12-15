/obj/item/reagent_containers/food/snacks/grown/beans
	name = "红豆"
	desc = "远方诸国的主食。据说有些人吃完会胀气。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "beans"
	seed = /obj/item/seeds/beans
	filling_color = "#471b1b"
	bitesize_mod = 2
	list_reagents = list(/datum/reagent/consumable/nutriment = 4)
	tastes = list("红豆味" = 1)

/obj/item/reagent_containers/food/snacks/grown/lentils
	name = "小扁豆"
	desc = "明明长在同一株上，颜色却各不相同，味道也略有差别。来自远方的美味。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "lentils"
	seed = /obj/item/seeds/lentils
	filling_color = "#803f3f"
	bitesize_mod = 2
	list_reagents = list(/datum/reagent/consumable/nutriment = 4)
	tastes = list("小扁豆味" = 1)

/obj/item/reagent_containers/food/snacks/grown/fruit/tomato_sauce
	name = "番茄酱"
	desc = "番茄捣碎制成的细滑酱汁，酸甜多汁，拌面再合适不过，唯有青酱能胜它一筹。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "tomato_sauce"
	seed = null
	tastes = list("番茄的酸味" = 1, "番茄的甜味" = 1)

/obj/item/reagent_containers/food/snacks/grown/maize
	name = "玉米"
	desc = "一根玉米棒。可以磨成玉米粉，也可以整根烤。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "maize"
	seed = /obj/item/seeds/maize
	filling_color = "#F0E68C"
	bitesize_mod = 2
	list_reagents = list(/datum/reagent/consumable/nutriment = 4)
	tastes = list("玉米味" = 1)
	grind_results = list(/datum/reagent/floure = 10)
	mill_result = /obj/item/reagent_containers/powder/cornmeal
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/grilledcorn

/obj/item/reagent_containers/food/snacks/rogue/bulgur_raw
	name = "生碎麦粒"
	desc = "按异域做法切碎碾过的麦粒，等着在热气里蒸得开花……记得先加水。"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur"
	gender = PLURAL
	filling_color = "#a79d48"
	tastes = list("白垩味" = 1)

/obj/item/reagent_containers/food/snacks/rogue/bulgur_wet
	name = "淘洗过的碎麦粒"
	desc = "可以上锅蒸了！"
	icon = 'modular/Neu_Food/icons/expansion/expansion_food.dmi'
	icon_state = "bulgur_wet"
	gender = PLURAL
	cooked_type = /obj/item/reagent_containers/food/snacks/rogue/bulgur
