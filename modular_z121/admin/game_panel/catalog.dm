// Adapted from Bubberstation's SpawnPanel (1dc8656aebf, code/modules/admin/spawn_panel/assets.dm).
// Only initial type data belongs in the shared asset. Never construct a live atom for a preview.
/datum/asset/json/z121_game_catalog
	name = "z121_game_catalog"

// 物品目录和实际生成请求共用限制，避免通过旧表单或已保存的类型路径直接发放披风。
/proc/z121_admin_can_spawn_path(path, user = null)
	if(!ispath(path, /obj/item/clothing/cloak/cape/z121_arcane))
		return TRUE
	if(user)
		to_chat(user, span_warning("这类披风只能在织机上制作。"))
	return FALSE

/datum/asset/json/z121_game_catalog/generate()
	var/list/catalog = list()
	var/list/map_helpers = typecacheof(list(
		/obj/effect/landmark, /obj/effect/mapping_helpers, /obj/effect/mob_spawn, /obj/effect/spawner,
	))
	for(var/atom/path as anything in typesof(/obj, /mob, /turf))
		if(!z121_admin_can_spawn_path(path))
			continue
		var/preview_state = initial(path.icon_state)
		if(ispath(path, /obj))
			var/obj/object_path = path
			preview_state = initial(object_path.icon_state_preview) || preview_state
		var/icon_file = initial(path.icon)
		catalog["[path]"] = list(
			"name" = z121_game_catalog_display(path, initial(path.name), TRUE),
			"desc" = z121_game_catalog_display(path, initial(path.desc), FALSE),
			"icon" = isfile(icon_file) ? "[icon_file]" : null,
			"state" = preview_state,
			"mapping" = !!map_helpers[path],
		)
	return catalog
