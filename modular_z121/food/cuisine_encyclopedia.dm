// 从成菜倒推菜板工序。下锅后的产物决定是否需要回板，泡发和制豆腐也沿用同一组配方。
/datum/z121_cuisine_dish
	var/result
	var/list/stages = list()
	var/list/terms = list("信义菜", "信义料理", "信义菜板", "风味美食录", "美食知识")
	var/datum/encyclopedia_io/io

/datum/z121_cuisine_dish/New(result_path, list/producers)
	. = ..()
	result = result_path
	io = new
	io.add_outputs(list(result))
	add_stage(producers[result], producers, list())

/datum/z121_cuisine_dish/proc/add_stage(datum/z121_cuisine_preparation_recipe/recipe, list/producers, list/seen)
	if(!recipe || seen[recipe.type])
		return
	seen[recipe.type] = TRUE
	var/list/inputs = list(recipe.base_type)
	for(var/list/step as anything in recipe.steps)
		inputs |= step["item"]
		if(step["name"])
			terms |= step["name"]
	var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/raw = recipe.result_type
	if(ispath(raw, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw))
		inputs |= initial(raw.liquid_type)
		if(initial(raw.needs_bowl))
			inputs |= /obj/item/reagent_containers/glass/bowl
	for(var/ingredient in inputs)
		terms |= path_display_name(ingredient)
		if(producers[ingredient])
			add_stage(producers[ingredient], producers, seen)
		// 页内半成品与商购的信义食材参与搜索，无需链接到独立的制作页。
		else if(!ispath(ingredient, /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient))
			io.add_inputs(list(ingredient), FALSE)
	terms |= recipe.dish_name
	terms |= recipe.prep_name
	terms |= path_display_name(recipe.result_type)
	stages += recipe

/datum/encyclopedia_kind/z121_cuisine
	label = "信义料理"
	generated = TRUE
	structured = TRUE
	var/list/dishes = list()

/datum/encyclopedia_kind/z121_cuisine/New()
	. = ..()
	var/list/producers = list()
	for(var/path in GLOB.z121_cuisine_recipes)
		var/datum/z121_cuisine_preparation_recipe/recipe = GLOB.z121_cuisine_recipes[path]
		var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/raw = recipe.result_type
		var/product = ispath(raw, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw) ? initial(raw.result_type) : recipe.result_type
		if(product)
			producers[product] = recipe
	for(var/product in producers)
		if(ispath(product, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine))
			dishes["z121:dish:[product]"] = new /datum/z121_cuisine_dish(product, producers)

/datum/encyclopedia_kind/z121_cuisine/generated_entries()
	return dishes

/datum/encyclopedia_kind/z121_cuisine/generated_name(datum/z121_cuisine_dish/dish)
	return path_display_name(dish.result)

/datum/encyclopedia_kind/z121_cuisine/generated_categories(datum/z121_cuisine_dish/dish)
	return list(label)

/datum/encyclopedia_kind/z121_cuisine/z121_search_terms(datum/z121_cuisine_dish/dish)
	return LOWER_TEXT(dish.terms.Join("|"))

/datum/encyclopedia_kind/z121_cuisine/read_io(datum/z121_cuisine_dish/dish)
	return dish.io

/datum/encyclopedia_kind/z121_cuisine/build_page(datum/z121_cuisine_dish/dish, datum/encyclopedia_page_builder/page)
	var/list/sections = list()
	var/list/notes = list()
	var/has_preparation = FALSE
	for(var/datum/z121_cuisine_preparation_recipe/recipe as anything in dish.stages)
		var/board_title = recipe.dish_name
		if(!recipe.requires_knowledge)
			has_preparation = TRUE
			board_title = "提前备料 · [board_title]"
		else if(ispath(recipe.base_type, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_stage) && !ispath(recipe.base_type, /obj/item/reagent_containers/food/snacks/rogue/z121_ingredient))
			board_title = "回到菜板 · [board_title]"
		else
			board_title = "菜板备料 · [board_title]"
		var/list/rows = page.row(list(page.item(recipe.base_type)), "放上信义菜板")
		for(var/list/step as anything in recipe.steps)
			var/ingredient = step["item"]
			var/note = "约[DisplayTimeText(step["time"], chinese = TRUE)]"
			var/action = "加入"
			var/amount
			switch(step["kind"])
				if("reagent")
					amount = "[step["amount"]] 单位"
				if("tool")
					action = "使用"
				if("bowl")
					action = "用空的"
			var/hint = step["text"]
			// 普通加料行已列明品名和用量，另保留切配、浸泡、点浆等操作说明。
			if(hint && ((!findtext(hint, "加入") && !findtext(hint, "拌入")) || findtext(hint, "，") || findtext(hint, "点浆")))
				note = "[hint]，[note]"
			rows += page.row(list(page.item(ingredient, amount)), action, note)
		rows += page.row(list(page.item(recipe.result_type, link = FALSE)), "空手点菜板取出")
		sections += page.section(board_title, rows, TRUE)

		var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw/raw = recipe.result_type
		if(!ispath(raw, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine_raw))
			continue
		var/liquid = initial(raw.liquid_type)
		var/heat = liquid == /datum/reagent/water ? "等水烧开" : "等油烧热"
		var/list/pot_rows = page.row(list(page.item(liquid, "[initial(raw.liquid_amount)] 单位")), "锅内只加", heat)
		if(initial(raw.needs_bowl))
			pot_rows += page.row(list(page.item(/obj/item/reagent_containers/glass/bowl)), "另一只手拿好", "碗中须为空")
		pot_rows += page.row(list(page.item(raw, link = FALSE)), "下锅", "在炉边照看约[DisplayTimeText(initial(raw.cuisine_time), chinese = TRUE)]")
		pot_rows += page.row(list(page.item(initial(raw.result_type), link = FALSE)), "出锅得到")
		sections += page.section("炉灶 · [initial(raw.cuisine_verb)]", pot_rows, TRUE)

	if(has_preparation)
		notes += "提前备料不需要美食知识。已有相应食材时，可跳过它的备料步骤。"
	var/food_path = dish.result
	if(ispath(dish.result, /obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/hotpot))
		var/obj/item/reagent_containers/food/snacks/rogue/z121_cuisine/hotpot/pot = dish.result
		food_path = initial(pot.serving_type)
		notes += "连锅端出后，用空碗点击成品分装，一锅可盛 [initial(pot.servings)] 碗。食用信息按每碗计算。"
	notes += "用一根小圆木在家居栏制作信义菜板，放在桌上。退出战斗模式，用新鲜完整的主料点击菜板，再按顺序用配料或工具点击。"
	notes += "检视菜板可查看下一步和所缺用量。空手点击可取回半成品，放回菜板就能续做。"
	notes += "在点燃的炉灶上架锅，调味料加在菜板上的食材里。锅内不能混入别的液体。水沸或油热后，用待烹食材点击锅或炉灶。"
	notes += "金脸出售酱油、米醋、豆瓣酱、鲍鱼干、海参干和信义作物种子。黄豆、辣椒、花生、姜、葱和花椒也可在呕食厅选购。"
	return list(
		"description" = "做这道菜需要「美食知识」。可花 [/datum/loadout_item/z121_cuisine_book::triumph_cost] 点配装点数选取《风味美食录》，手持研读 10 秒即可学会，书随之消失。下列用时为基础值，实际耗时受烹饪技能影响。",
		"sections" = sections,
		"notes" = notes,
		"results" = list(page.result(dish.result)),
		"food_info" = food_info_lines(food_path),
		"used_in" = page.used_in(dish.io.outputs),
	)
