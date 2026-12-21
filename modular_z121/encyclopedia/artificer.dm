// 工程菜单的邻近工作台配方由原百科收录。这里只读取工作台锤击菜单所用的原型，不操作玩家的工作件。
/datum/z121_guide_index/proc/add_artificer()
	var/intro = z121_guide_section("两种制作方式", "在工匠工作台旁打开制作菜单，可以制作部分工程物品。要使用本分类中的锤制配方，请把基底直接放上工作台，再用锤子敲击。即使产物相同，两种做法的用料和技艺要求也可能不同。")
	intro += z121_guide_section("选择工作件", "先用一件基底物品点击空工作台。木板、金属锭、矿石和挎包各有不同的可选配方。传奇级工程师还可用青铜齿轮起手制作虚空魔方。用锤子点击工作台，依次选择分类和物品。找不到配方时，请核对基底和技艺要求。")
	intro += z121_guide_section("锤打与加料", "反复用锤子敲击。看到加料提示后，拿起指定材料点击工作台，每次加一件，再继续敲击，直到成品落在台旁。若要暂停，可空手点击取回工作件，重新放上台后继续加工。")
	intro += z121_guide_section("技艺与风险", "工程技艺越高，通常每轮所需的锤击次数越少。普通配方允许技艺不足时尝试，但可能损坏工作件。虚空魔方和腔内蒸馏装置有最低技艺要求。")
	add_guide(/obj/item/recipe_book/engineering, "artificer/instructions", "工匠工作台的使用方法", "工匠工作台", intro, "工匠台|锤制|锤子|基底|工作件|加料")
	for(var/datum/artificer_recipe/recipe in GLOB.artificer_recipes)
		if(!recipe.required_item || !recipe.created_item || !recipe.name || !recipe.i_type)
			continue
		add_artificer_recipe(recipe)

/datum/z121_guide_index/proc/add_artificer_recipe(datum/artificer_recipe/recipe)
	var/category = get_recipe_category_display_name(recipe.i_type)
	var/list/terms = list("锤制", "工匠工作台", "工匠台", "锤子", category, recipe.i_type, recipe.name)
	var/is_cube = istype(recipe, /datum/artificer_recipe/z121_void_cube)
	var/is_distiller = istype(recipe, /datum/artificer_recipe/z121_internal_distiller)
	var/ordered = is_cube || is_distiller
	var/base = z121_artificer_items(list(recipe.required_item), terms)
	var/list/outputs = islist(recipe.created_item) ? recipe.created_item : list(recipe.created_item)
	var/products = z121_artificer_items(outputs, terms)
	var/additions = z121_artificer_items(recipe.additional_items, terms, ordered ? " → " : "、")
	var/html = z121_guide_section("锤制产物", html_encode(products))
	var/menu = html_encode(category)
	if(category != recipe.i_type)
		menu += "（[html_encode(recipe.i_type)]）"
	html += z121_guide_section("起手", "把 <b>[html_encode(base)]</b> 放到空的工匠工作台上。用锤子敲击工作台，在「[menu]」中选择「[html_encode(recipe.name)]」。")
	if(length(additions))
		var/instruction = ordered ? "按箭头顺序依次投入，相同材料也要逐件添加。" : "按表中数量备料，加料顺序以工作台的提示为准。"
		html += z121_guide_section("追加材料", "[html_encode(additions)]<br>[instruction]敲到出现提示时，用指定材料点击工作台，再继续敲击，直至做出成品。")
	else
		html += z121_guide_section("加工", "无需追加材料，继续用锤子敲击工作台直至完成。")

	var/datum/skill/skill = recipe.appro_skill
	var/skill_name = html_encode(initial(skill.name))
	var/level = SSskills.level_names_plain[recipe.skill_level]
	var/requirement
	if(ordered)
		requirement = "至少需要[level]级[skill_name]技艺。"
		if(is_distiller)
			requirement += "炼金小瓶必须先倒空，煤尘分两次放入。"
		if(is_cube)
			requirement += "除起手的青铜齿轮外，还要另外准备追加材料中的齿轮。"
	else if(recipe.skill_level > SKILL_LEVEL_NONE)
		requirement = "建议达到[level]级[skill_name]技艺。等级较低时仍可尝试，但锤击可能损坏工作件。"
	else
		requirement = "无需[skill_name]经验。"
	html += z121_guide_section("技艺要求", requirement)
	add_guide(/obj/item/recipe_book/engineering, "artificer[recipe.type]", "[products]（锤制）", "工匠工作台", html, terms.Join("|"))

// 一部分配方重复列出同种材料，另一部分用路径关联数量。按首次出现顺序汇总，保留批量产出。
/proc/z121_artificer_items(list/paths, list/terms, separator = "、")
	var/list/counts = list()
	for(var/path in paths)
		counts[path] += isnum(paths[path]) ? paths[path] : 1
	var/list/labels = list()
	for(var/path in counts)
		var/item_name = path_display_name(path)
		terms |= item_name
		if(path == /obj/item/roguegear/bronze)
			item_name = "青铜齿轮"
		else if(path == /obj/item/roguegear)
			item_name = "任意齿轮"
		terms |= item_name
		labels += "[item_name] × [counts[path]]"
	return labels.Join(separator)
