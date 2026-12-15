// 面板与生成操作共用同一份目录。客户端只提交路径字符串，由服务端查回原始类型。
/datum/z121_reagent_spawner
	var/static/list/container_paths = list()
	var/static/list/reagent_paths = list()

/datum/z121_reagent_spawner/ui_static_data(mob/user)
	if(!can_use(user))
		return list()
	var/static/list/catalog
	if(!catalog)
		catalog = list(
			"defaultContainer" = "[/obj/item/reagent_containers/glass/bottle]",
			"containers" = build_containers(),
			"reagents" = build_reagents(),
		)
	return catalog

/datum/z121_reagent_spawner/proc/build_reagents()
	build_chemical_reagent_list()
	var/list/rows = list()
	for(var/path in GLOB.chemical_reagents_list)
		var/datum/reagent/prototype = GLOB.chemical_reagents_list[path]
		var/id = "[path]"
		reagent_paths[id] = path
		// 兼容无井号的 RGB 和带透明度的 RGBA，让透明试剂在目录里也有可见色样。
		var/rgb_text = istext(prototype.color) ? copytext(replacetext(prototype.color, "#", ""), 1, 7) : ""
		rows += list(list(
			"id" = id,
			"name" = get_stat_display_name(prototype.name) || id,
			"alias" = z121_reagent_search_alias(path),
			"description" = prototype.description || "",
			"color" = sanitize_hexcolor(rgb_text, 6, TRUE, "#888888"),
		))
	return rows

/datum/z121_reagent_spawner/proc/build_containers()
	// 各酒瓶子类型的初始名称相同，装瓶时才会从酿造配方取得酒名。
	var/list/brews = list()
	for(var/datum/brewing_recipe/recipe as anything in subtypesof(/datum/brewing_recipe))
		var/bottle_type = initial(recipe.output_bottle_type)
		if(bottle_type && bottle_type != /obj/item/reagent_containers/glass/bottle/brewing_bottle)
			brews[bottle_type] ||= initial(recipe.bottle_name)

	var/list/rows = list()
	var/list/previews = list()
	var/list/paths = typesof(/obj/item/reagent_containers/glass/bottle, /obj/item/reagent_containers/glass/cup, /obj/item/reagent_containers/glass/bowl, /obj/item/reagent_containers/glass/bucket)
	for(var/obj/item/reagent_containers/glass/path as anything in paths)
		if(initial(path.abstract_type) == path || initial(path.volume) <= 0)
			continue
		// 无尽水袋会自动补液，灵膏瓶的复活效果独立于实际内容物。
		if(ispath(path, /obj/item/reagent_containers/glass/bottle/waterskin/noc) || ispath(path, /obj/item/reagent_containers/glass/bottle/revival))
			continue
		var/id = "[path]"
		container_paths[id] = path
		var/label = z121_game_catalog_display(path, initial(path.name), TRUE)
		if(brews[path])
			label = "[label]（[brews[path]]）"
		var/icon_file = initial(path.icon)
		var/icon_state = initial(path.icon_state_preview) || initial(path.icon_state)
		var/preview_key = "[icon_file]:[icon_state]"
		if(!previews[preview_key] && icon_exists(icon_file, icon_state))
			previews[preview_key] = icon2base64(icon(icon_file, icon_state, SOUTH, 1))
		rows += list(list(
			"id" = id,
			"name" = label,
			"capacity" = initial(path.volume),
			"image" = previews[preview_key],
		))
	return rows
