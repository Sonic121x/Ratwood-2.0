// 角色栏位保存 DM 类型值，预设则以 JSON 字符串保存相同路径。
// 显式变更以下旧路径的父类型，使 BYOND 仍可读回它们，但配装菜单不会枚举到它们。
/datum/z121_legacy_loadout
	var/replacement

/datum/loadout_item/psicross/gronngraggar
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/pagangraggar

/datum/loadout_item/psicross/gronnmatthios
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/paganmatthios

/datum/loadout_item/psicross/gronnzizo
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/paganzizo

/datum/loadout_item/psicross/gronnmbaotha
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/paganmbaotha

/datum/loadout_item/psicross/gronnabyssor
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/paganabyssor

/datum/loadout_item/psicross/gronndendor
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/psicross/pagandendor

/datum/loadout_item/tri_gronn_byrine_chausses
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_byrine_chausses

/datum/loadout_item/tri_gronn_byrine_gloves
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_byrine_gloves

/datum/loadout_item/tri_gronn_byrine_hauberk
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_byrine_hauberk

/datum/loadout_item/tri_gronn_fur_pants
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_fur_pants

/datum/loadout_item/tri_gronn_bone_gloves
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_bone_gloves

/datum/loadout_item/tri_gronn_ravager_mantle
	parent_type = /datum/z121_legacy_loadout
	replacement = /datum/loadout_item/tri_hammerhold_ravager_mantle

/proc/z121_saved_loadout_type(value)
	var/item_type = string_to_typepath(value)
	if(ispath(item_type, /datum/z121_legacy_loadout))
		var/datum/z121_legacy_loadout/legacy = item_type
		item_type = initial(legacy.replacement)
	if(ispath(item_type, /datum/loadout_item))
		return item_type

/proc/z121_load_saved_loadout(value)
	var/item_type = z121_saved_loadout_type(value)
	if(item_type)
		return new item_type()
