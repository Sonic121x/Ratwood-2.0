/datum/food_recipe
	abstract_type = /datum/food_recipe
	var/name = "通用配方"
	/// What item is used to start a recipe, e.g a piece of raw steak. Can be a list if several items work
	var/base_item = null
	/// Ingredients in order of completion. A nested list means any one of its items works. Give reagents an amount, and tools COOKSTEP_TOOL
	var/list/ingredients = list()
	/// Resulting item
	var/result_type = null
	/// How many of the resulting item are made. Only used when needs_cooking is FALSE
	var/result_amount = 1
	/// Whether or not this needs to be cooked
	var/needs_cooking = FALSE
	/// How long it takes to add items
	var/time_per_step = 2 SECONDS
	/// Experience per step per int
	var/experience_per_step = 0.5
	/// Economy bucket used by the pricing engine.
	var/display_category = ITEM_CAT_FOODSTUFF_FRESH
	/// Encyclopedia sidebar bucket. One of the FOOD_CAT_* defines.
	var/book_category = FOOD_CAT_COMBINATION

/// Returns how closely an item fits the given step, or 0 if it does not fit. Higher means a closer type.
/datum/food_recipe/proc/step_match(step, obj/item/ingredient)
	if(step > length(ingredients))
		return 0
	var/requirement = ingredients[step]
	if(ispath(requirement, /datum/reagent))
		return ingredient.reagents?.has_reagent(requirement, ingredients[requirement]) ? 1 : 0
	var/best_score = 0
	for(var/option in (islist(requirement) ? requirement : list(requirement)))
		if(istype(ingredient, option))
			best_score = max(best_score, length("[option]"))
	return best_score

/// Returns TRUE if the given step uses a tool, which is not used up.
/datum/food_recipe/proc/step_is_tool(step)
	var/requirement = ingredients[step]
	return ispath(requirement, /obj/item) && ingredients[requirement] == COOKSTEP_TOOL

/// Returns a readable name for what the given step needs.
/datum/food_recipe/proc/step_label(step)
	var/requirement = ingredients[step]
	if(ispath(requirement, /datum/reagent))
		var/datum/reagent/needed_reagent = requirement
		var/amount = ingredients[requirement]
		return "[amount] [UNIT_FORM_STRING(amount)]的[initial(needed_reagent.name)]"
	var/list/option_names = list()
	for(var/atom/option as anything in (islist(requirement) ? requirement : list(requirement)))
		option_names |= initial(option.name)
	return option_names.Join("或")

/datum/food_recipe/proc/generate_html(mob/user)
	var/html = "<h2>[name]</h2>"

	if(base_item)
		var/list/base_labels = list()
		for(var/atom/base as anything in (islist(base_item) ? base_item : list(base_item)))
			base_labels += "[icon2html(new base, user)] [initial(base.name)]"
		html += "<p><b>起始材料：</b> [base_labels.Join("或")]</p>"

	if(length(ingredients))
		html += "<h3>然后依次使用：</h3><ul>"
		for(var/step in 1 to length(ingredients))
			var/requirement = ingredients[step]
			if(ispath(requirement, /datum/reagent))
				html += "<li>[step_label(step)]</li>"
				continue
			var/atom/shown_item = islist(requirement) ? requirement[1] : requirement
			html += "<li>[icon2html(new shown_item, user)] [step_label(step)][step_is_tool(step) ? "（不会消耗）" : ""]</li>"
		html += "</ul>"

	var/atom/result = result_type
	if(result)
		html += "<p><b>产物：</b> [icon2html(new result, user)] [result_amount > 1 ? "[result_amount] × " : ""][initial(result.name)]</p>"
		var/result_details = describe_food_result(result)
		if(result_details)
			html += result_details

	if(needs_cooking)
		html += "<p>组装完成后仍需加热：放入炉灶上的煎锅，或放进烤炉烘烤。</p>"

	html += "<p>未计入烹饪技能加成时，每步约需 [time_per_step / 10] 秒。</p>"

	if(SScooking?.recipe_index && result_type)
		var/list/follow_ups = SScooking.recipe_index[result_type]
		if(length(follow_ups))
			html += "<h3>可继续加工为：</h3><ul>"
			for(var/datum/food_recipe/follow_up in follow_ups)
				html += "<li>[follow_up.name]</li>"
			html += "</ul>"

	return html

/proc/describe_food_result(atom/result_path)
	if(!ispath(result_path, /obj/item/reagent_containers/food/snacks))
		return ""
	var/obj/item/reagent_containers/food/snacks/proto = new result_path()
	var/list/lines = list()

	switch(proto.faretype)
		if(FARE_IMPOVERISHED)
			lines += "品质：粗劣（饥不择食时才会吃）。"
		if(FARE_POOR)
			lines += "品质：简陋（穷人的饭食）。"
		if(FARE_NEUTRAL)
			lines += "品质：普通（尚可的饭食）。"
		if(FARE_FINE)
			lines += "品质：精致。"
		if(FARE_LAVISH)
			lines += "品质：奢华。"

	var/nutriment_total = 0
	var/list/declared_reagents = proto.list_reagents
	if(islist(declared_reagents))
		nutriment_total += declared_reagents[/datum/reagent/consumable/nutriment] || 0
	var/list/declared_bonus = proto.bonus_reagents
	if(islist(declared_bonus))
		nutriment_total += declared_bonus[/datum/reagent/consumable/nutriment] || 0
	if(nutriment_total > 0)
		lines += "营养：[nutrition_unit_label(nutriment_total)]（[nutriment_total] 单位）。"

	var/list/other_reagents = list()
	if(islist(declared_reagents))
		for(var/r_path in declared_reagents)
			if(r_path == /datum/reagent/consumable/nutriment)
				continue
			var/datum/reagent/R = r_path
			other_reagents += "[initial(R.name)] ([declared_reagents[r_path]]u)"
	if(length(other_reagents))
		lines += "还含有：[other_reagents.Join(", ")]。"

	var/buff_desc = describe_food_effect(proto.eat_effect)
	if(buff_desc)
		lines += "食用效果：[buff_desc]。"
	var/extra_desc = describe_food_effect(proto.extra_eat_effect)
	if(extra_desc)
		lines += "额外效果：[extra_desc]。"

	var/atom/slice_target = proto.slice_path
	if(slice_target)
		var/count = proto.slices_num || 1
		lines += "可切成 [count] 份[initial(slice_target.name)]。"

	qdel(proto)

	if(!length(lines))
		return ""
	return "<p>[lines.Join("<br>")]</p>"

/proc/describe_food_effect(effect_path)
	if(!ispath(effect_path, /datum/status_effect))
		return null
	var/datum/status_effect/S = effect_path
	var/label
	var/alert_path = initial(S.alert_type)
	if(ispath(alert_path, /atom))
		var/atom/A = alert_path
		label = initial(A.name)
	if(!label)
		label = initial(S.id) || "[effect_path]"

	var/list/parts = list("<b>[label]</b>")
	var/duration = initial(S.duration)
	if(duration && duration > 0)
		parts += "持续[duration_label(duration)]"
	return parts.Join(" ")

/proc/duration_label(deciseconds)
	var/seconds = deciseconds / 10
	if(seconds >= 60)
		var/minutes = round(seconds / 60)
		return "[minutes] minute[minutes == 1 ? "" : "s"]"
	return "[seconds] 秒"

/proc/nutrition_unit_label(amount)
	if(amount >= NUTRITION_FIVE_MEALS)
		return "五餐或更多"
	if(amount >= NUTRITION_THREE_AND_HALF_MEALS)
		return "三餐半"
	if(amount >= NUTRITION_TWO_AND_HALF_MEALS)
		return "两餐半"
	if(amount >= NUTRITION_TWO_MEALS)
		return "两餐"
	if(amount >= NUTRITION_MEAL_AND_HALF)
		return "一餐半"
	if(amount >= NUTRITION_MEAL_AND_QUARTER)
		return "一又四分之一餐"
	if(amount >= NUTRITION_FULL_MEAL)
		return "一整餐"
	if(amount >= NUTRITION_THREE_QUARTER_MEAL)
		return "四分之三餐"
	if(amount >= NUTRITION_HALF_MEAL)
		return "半餐"
	if(amount >= NUTRITION_QUARTER_MEAL)
		return "四分之一餐"
	return "一小口"

