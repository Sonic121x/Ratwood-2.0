// 材料只在 Initialize 时才缓存气味。百科读取对应配方，不生成实物，也不依赖研磨产物清单。
/datum/z121_guide_index/proc/add_alchemy()
	var/list/by_recipe = list()
	var/list/table_rows = list()
	var/list/material_names = list()
	for(var/obj/item/alch/material as anything in subtypesof(/obj/item/alch))
		if(is_abstract(material))
			continue
		var/material_name = path_display_name(material)
		material_names += material_name
		var/list/affinities = list(initial(material.major_pot), initial(material.med_pot), initial(material.minor_pot))
		var/list/cells = list()
		for(var/tier in 1 to 3)
			var/datum/alch_cauldron_recipe/target = affinities[tier]
			if(!target)
				cells += "—"
				continue
			if(!by_recipe[target])
				by_recipe[target] = list(list(), list(), list())
			var/list/names = by_recipe[target][tier]
			names += material_name
			cells += html_encode(initial(target.smells_like))
		table_rows += "<tr><th scope='row'>[html_encode(material_name)]</th><td>[cells.Join("</td><td>")]</td></tr>"

	var/obj/machinery/light/rogue/cauldron/standard = /obj/machinery/light/rogue/cauldron
	var/obj/machinery/light/rogue/cauldron/folding = /obj/machinery/light/rogue/cauldron/folding
	var/obj/machinery/light/rogue/cauldron/refining/refiner = /obj/machinery/light/rogue/cauldron/refining
	var/html = "<p>选中「炼金气息」分类，搜索材料名、气味或想炼的药剂。点开气息条目可查所有来源和对应配方。下表中的横线表示该档没有气息。</p>"
	html += z121_guide_section("辨别气息", "在游戏中检视材料时，炼金达到新手、学徒、专家可分别辨出浓烈、淡淡、微弱的气息。感知与智力的平均值达到 6、10、16 也能辨出对应档位。拥有「[get_rogue_trait_display(TRAIT_LEGENDARY_ALCHEMIST)]」可直接看出材料与药剂的亲和度。查阅下表没有这些要求。")
	html += z121_guide_section("选料与投料", "一份材料会同时贡献各档分数。同种材料只能放一份。放错时先熄火，空手取回最后投入的材料。")
	html += z121_guide_section("普通炼制", "炼药锅至少需要 [drams_text(initial(standard.waterneed))] 水，最多放 [initial(standard.maxingredients)] 份材料。折叠炼药锅至少需要 [drams_text(initial(folding.waterneed))] 水，最多放 [initial(folding.maxingredients)] 份。点火后投入不同材料，等锅中液体煮沸。各配方分别计分，得分最高且达到 5 点的配方生效。想炼指定药剂时，尽量让它的分数高于其他配方。")
	html += z121_guide_section("精炼", "精炼炼药锅最多放 [initial(refiner.maxingredients)] 份材料，液体至少要有 [drams_text(initial(refiner.waterneed))] 才能起沸。请按配方加足每种底料。锅会优先选取首个气息和底料均符合的精炼配方。若没有匹配项，水量足够时可按普通配方炼制。两种炼制都要看最后投料者的炼金等级，技艺不足会毁掉这一锅。")
	html += "<table style='width:100%;text-align:left' cellpadding='4'><thead><tr><th>材料</th><th>浓烈 · 3 点</th><th>淡淡 · 2 点</th><th>微弱 · 1 点</th></tr></thead><tbody>[table_rows.Join()]</tbody></table>"
	add_guide(/obj/item/recipe_book/alchemy, "alchemy/materials", "炼金材料与气息对照表", "炼金气息", html, "炼金气息|气味|炼药锅|积分|精炼|[get_rogue_trait_display(TRAIT_LEGENDARY_ALCHEMIST)]|[material_names.Join("|")]")

	for(var/datum/alch_cauldron_recipe/recipe in GLOB.alch_cauldron_recipes)
		if(recipe.smells_like)
			add_alchemy_scent(recipe, by_recipe[recipe.type] || list(list(), list(), list()))

/datum/z121_guide_index/proc/add_alchemy_scent(datum/alch_cauldron_recipe/recipe, list/sources)
	var/list/terms = list("炼金气息", "气味", recipe.smells_like)
	var/list/labels = list("浓烈 · 3 点", "淡淡 · 2 点", "微弱 · 1 点")
	var/list/rows = list()
	var/list/example = list()
	var/points = 0
	for(var/tier in 1 to 3)
		var/list/names = sources[tier]
		terms += names
		var/materials = length(names) ? html_encode(names.Join("、")) : "无"
		rows += "<b>[labels[tier]]</b>　[materials]"
		for(var/material_name in names)
			if(points >= 5)
				break
			example += "[html_encode(material_name)]（[4 - tier] 点）"
			points += 4 - tier
	var/html = z121_guide_section("气息来源", rows.Join("<br>"))
	if(points >= 5)
		html += "<p>配料示例　[example.Join(" + ")]，合计 [points] 点。</p>"
	else if(!points)
		html += "<p>目前没有能提供这种气息的材料。</p>"
	html += "<p>每种材料只能用一份。其他气息也会累加，完整列表见「炼金材料与气息对照表」。</p>"
	var/ordinary = z121_alchemy_result(recipe.name, recipe.skill_required, recipe.output_reagents, recipe.output_items, terms)
	html += z121_guide_section("普通炼药锅与折叠炼药锅", "[ordinary]<br>以水为底料。此配方需累计至少 5 点，且得分最高。")

	// 精炼配方的 smells_like 描述成品气味。原料条件用 required_scent 或占优势的普通配方判断。
	var/list/refined = list()
	for(var/datum/alch_refining_formula/formula in get_alch_refining_formulas())
		if(formula.required_scent ? formula.required_scent != recipe.smells_like : formula.base_recipe != recipe.type)
			continue
		var/condition = formula.required_scent ? "此气息至少 [formula.required_scent_points] 点" : "「[html_encode(recipe.name)]」配方得分最高"
		var/list/base = list()
		for(var/reagent in formula.required_base)
			var/base_name = path_display_name(reagent)
			terms |= base_name
			base += "[html_encode(base_name)] [drams_text(formula.required_base[reagent])]"
		var/result = z121_alchemy_result(formula.name, formula.skill_required, formula.output_reagents, formula.output_items, terms)
		terms |= formula.smells_like
		refined += "<p>[result]<br>[condition]。底料需备齐 [base.Join("、")]。成品散发「[html_encode(formula.smells_like)]」的气味。</p>"
	if(length(refined))
		html += z121_guide_section("精炼炼药锅", refined.Join())
	add_guide(/obj/item/recipe_book/alchemy, "alchemy/scent[recipe.type]", "气息 · [recipe.smells_like]", "炼金气息", html, terms.Join("|"))

// 试剂名、配方名及实体产物名都可作为检索词，例如「感知」和「锐眼药水」。
/proc/z121_alchemy_result(label, level, list/reagents, list/items, list/terms)
	terms += label
	var/list/products = list()
	for(var/reagent in reagents)
		var/product_name = path_display_name(reagent)
		terms += product_name
		var/alias = z121_reagent_search_alias(reagent)
		if(alias)
			terms += alias
		if(ispath(reagent, /datum/reagent/buff))
			terms += "[product_name]药水"
			terms += "[product_name]药剂"
		products += "[html_encode(product_name)] [drams_text(reagents[reagent])]"
	for(var/item in items)
		var/item_name = path_display_name(item)
		terms += item_name
		products += html_encode(item_name)
	return "<b>[html_encode(label)]</b>　需[SSskills.level_names_plain[level]]级炼金。<br>产出 [products.Join("、")]。"
