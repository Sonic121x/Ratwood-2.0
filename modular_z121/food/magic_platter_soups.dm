// 按试剂类型收录已核对的成品，避免同名毒汤混入。泔水和纯黄油也会在代谢时造成毒素伤害。
/obj/item/cooking/platter/magic/proc/soup_menu()
	return list(
		// 谷物粥、布丁粥与炒米粥
		/datum/reagent/consumable/soup/porridge,
		/datum/reagent/consumable/soup/porridge/oatmeal,
		/datum/reagent/consumable/soup/porridge/thick,
		/datum/reagent/consumable/soup/porridge/pudding,
		/datum/reagent/consumable/soup/porridge/thickpudding,
		/datum/reagent/consumable/soup/porridge/frostedpudding,
		/datum/reagent/consumable/soup/porridge/thickfrostedpudding,
		/datum/reagent/consumable/soup/porridge/fudgepudding,
		/datum/reagent/consumable/soup/porridge/thickfudgepudding,
		/datum/reagent/consumable/soup/porridge/congee,
		/datum/reagent/consumable/soup/porridge/frycongee,
		/datum/reagent/consumable/soup/porridge/corn,
		/datum/reagent/consumable/soup/stew/meatrice,
		/datum/reagent/consumable/soup/stew/eggrice,
		/datum/reagent/consumable/soup/stew/shrimprice,
		/datum/reagent/consumable/soup/stew/cheeserice,
		/datum/reagent/consumable/soup/stew/lavishfryrice,

		// 蔬果、豆类与菌菇汤
		/datum/reagent/consumable/soup/veggie,
		/datum/reagent/consumable/soup/veggie/potato,
		/datum/reagent/consumable/soup/veggie/thickpotato,
		/datum/reagent/consumable/soup/veggie/thickfrypotato,
		/datum/reagent/consumable/soup/veggie/onion,
		/datum/reagent/consumable/soup/veggie/thickonion,
		/datum/reagent/consumable/soup/veggie/thickfryonion,
		/datum/reagent/consumable/soup/veggie/cabbage,
		/datum/reagent/consumable/soup/veggie/thickcabbage,
		/datum/reagent/consumable/soup/veggie/thickfrycabbage,
		/datum/reagent/consumable/soup/veggie/turnip,
		/datum/reagent/consumable/soup/veggie/thickturnip,
		/datum/reagent/consumable/soup/stew/berry,
		/datum/reagent/consumable/soup/stew/garlick_soup,
		/datum/reagent/consumable/soup/stew/cucumber_soup,
		/datum/reagent/consumable/soup/stew/thickcucumber_soup,
		/datum/reagent/consumable/soup/stew/eggplant_soup,
		/datum/reagent/consumable/soup/stew/aubergine_soup,
		/datum/reagent/consumable/soup/stew/lavishaubergine_soup,
		/datum/reagent/consumable/soup/stew/carrot_stew,
		/datum/reagent/consumable/soup/stew/thickcarrot_stew,
		/datum/reagent/consumable/soup/stew/nutty_stew,
		/datum/reagent/consumable/soup/stew/tomato_soup,
		/datum/reagent/consumable/soup/stew/plum_soup,
		/datum/reagent/consumable/soup/stew/squash_soup,
		/datum/reagent/consumable/soup/stew/frysquash_soup,
		/datum/reagent/consumable/soup/stew/truffle,
		/datum/reagent/consumable/soup/stew/borowiki,
		/datum/reagent/consumable/soup/stew/bean,

		// 浓炖、硬饼、蛋与奶酪汤
		/datum/reagent/consumable/soup/stew,
		/datum/reagent/consumable/soup/stew/hardtack,
		/datum/reagent/consumable/soup/stew/hardtacksalo,
		/datum/reagent/consumable/soup/stew/thickhardtacksalo,
		/datum/reagent/consumable/soup/stew/egg,
		/datum/reagent/consumable/soup/stew/fryegg,
		/datum/reagent/consumable/soup/stew/thickfryegg,
		/datum/reagent/consumable/soup/stew/lavishfryegg,
		/datum/reagent/consumable/soup/stew/cheese,
		/datum/reagent/consumable/soup/stew/thickcheese,
		/datum/reagent/consumable/soup/stew/parmesan,
		/datum/reagent/consumable/soup/stew/thickparmesan,

		// 禽肉、野味与其他肉汤
		/datum/reagent/consumable/soup/bone_broth,
		/datum/reagent/consumable/soup/stew/chicken,
		/datum/reagent/consumable/soup/stew/thickchicken,
		/datum/reagent/consumable/soup/stew/bakedchicken,
		/datum/reagent/consumable/soup/stew/bakedthickchicken,
		/datum/reagent/consumable/soup/stew/veggiethickchicken,
		/datum/reagent/consumable/soup/stew/pepperchicken,
		/datum/reagent/consumable/soup/stew/lavishchicken,
		/datum/reagent/consumable/soup/stew/meat,
		/datum/reagent/consumable/soup/stew/frymeat,
		/datum/reagent/consumable/soup/stew/veggiefrymeat,
		/datum/reagent/consumable/soup/stew/pepperfrymeat,
		/datum/reagent/consumable/soup/stew/lavishfrymeat,
		/datum/reagent/consumable/soup/stew/pork,
		/datum/reagent/consumable/soup/stew/thickpork,
		/datum/reagent/consumable/soup/stew/frypork,
		/datum/reagent/consumable/soup/stew/thickfrypork,
		/datum/reagent/consumable/soup/stew/viscera_broth,
		/datum/reagent/consumable/soup/stew/rabbit,
		/datum/reagent/consumable/soup/stew/fryrabbit,
		/datum/reagent/consumable/soup/stew/veggiefryrabbit,
		/datum/reagent/consumable/soup/stew/volf,
		/datum/reagent/consumable/soup/stew/fryvolf,
		/datum/reagent/consumable/soup/stew/veggiefryvolf,
		/datum/reagent/consumable/soup/stew/kingvolf,
		/datum/reagent/consumable/soup/stew/yucky,
		/datum/reagent/consumable/soup/stew/fryyucky,
		/datum/reagent/consumable/soup/stew/survival_broth,
		/datum/reagent/consumable/soup/stew/thicksurvival_broth,
		/datum/reagent/consumable/soup/stew/saltmeat_stew,
		/datum/reagent/consumable/soup/stew/solyanka,

		// 鱼与海鲜汤
		/datum/reagent/consumable/soup/stew/fish,
		/datum/reagent/consumable/soup/stew/fryfish,
		/datum/reagent/consumable/soup/stew/veggiefryfish,
		/datum/reagent/consumable/soup/stew/pepperfryfish,
		/datum/reagent/consumable/soup/stew/lavishfryfish,
		/datum/reagent/consumable/soup/stew/evilfryfish,
		/datum/reagent/consumable/soup/stew/bisque,
		/datum/reagent/consumable/soup/stew/frybisque,
		/datum/reagent/consumable/soup/stew/lavishfrybisque,
		/datum/reagent/consumable/soup/stew/seafoodbroil,
		/datum/reagent/consumable/soup/stew/fryseafoodbroil,
		/datum/reagent/consumable/soup/stew/lavishfryseafoodbroil,
	)

/obj/item/cooking/platter/magic/proc/make_soup(soup_type)
	// 汤粥以试剂保存，不参与固体食物的自然腐烂计时。
	var/obj/item/reagent_containers/glass/bowl/magic_platter/bowl = new(src)
	if(!bowl.reagents?.add_reagent(soup_type, bowl.volume) || !bowl.reagents.has_reagent(soup_type, bowl.volume))
		qdel(bowl)
		return null
	bowl.served_soup_type = soup_type
	bowl.name = "一碗[bowl.reagents.get_master_reagent_name()]"
	return bowl

// 只标明餐盘盛出的那份汤。喝完后恢复木碗名称，不揭示玩家后来装入的液体。
/obj/item/reagent_containers/glass/bowl/magic_platter
	var/served_soup_type

/obj/item/reagent_containers/glass/bowl/magic_platter/on_reagent_change(changetype)
	. = ..()
	if(served_soup_type && !reagents?.has_reagent(served_soup_type))
		served_soup_type = null
		name = initial(name)
