// 百科会展开抽象基类下的具体配方。仅给《炼金秘要》追加精炼配方。
/obj/item/recipe_book/alchemy/New()
	types = types + list(/datum/alch_refining_formula)
	. = ..()

/datum/encyclopedia_kind/z121_refining
	root_type = /datum/alch_refining_formula
	label = "精炼药剂"
	structured = TRUE

/datum/encyclopedia_kind/z121_refining/category(path)
	return label

/datum/encyclopedia_kind/z121_refining/read_io(datum/alch_refining_formula/formula)
	var/datum/encyclopedia_io/io = new
	io.add_inputs(formula.required_base, FALSE)
	io.add_outputs(formula.output_reagents)
	io.add_outputs(formula.output_items)
	return io

/datum/encyclopedia_kind/z121_refining/build_page(datum/alch_refining_formula/formula, datum/encyclopedia_page_builder/page)
	var/list/rows = list()
	for(var/base in formula.required_base)
		rows += page.row(list(page.item(base, drams_text(formula.required_base[base]))))
	var/list/sections = page.section("液体底料", rows)
	sections += page.section("制作场所", page.row(list(page.item(/obj/machinery/light/rogue/cauldron/refining, link = FALSE))))

	var/list/notes = list(page.skill_note(/datum/skill/craft/alchemy, formula.skill_required))
	if(formula.required_scent)
		notes += "加入带有「[formula.required_scent]」气味的炼金材料，累计达到 [formula.required_scent_points] 点。主气味计 3 点，次气味计 2 点，微弱气味计 1 点。"
	else if(formula.base_recipe)
		var/datum/alch_cauldron_recipe/base_recipe = formula.base_recipe
		notes += "材料气味须以「[initial(base_recipe.name)]」为主，积分达到 5 点。"
	if(formula.is_alcoholic())
		notes += "这是酒基药剂，饮用后会使人醉酒，酒劲约为 [formula.get_boozepwr()]。"

	var/list/results = list()
	for(var/output in formula.output_reagents)
		results += list(page.result(output, formula.output_reagents[output]))
	for(var/output in formula.output_items)
		results += list(page.result(output))

	// 沿用原指南的功效说明。优先展示首种药液的说明，只有实物时改用首件物品。
	var/effect_text
	if(length(formula.output_reagents))
		var/datum/reagent/product = formula.output_reagents[1]
		effect_text = initial(product.description)
	else if(length(formula.output_items))
		var/obj/item/product = formula.output_items[1]
		effect_text = initial(product.desc)
	return list(
		"description" = page.description(effect_text),
		"sections" = sections,
		"notes" = notes,
		"results" = results,
	)
