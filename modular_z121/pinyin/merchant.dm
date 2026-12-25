// Keep a single name-sorted view. Prices and tariffs never participate in search.
/datum/controller/subsystem/merchant
	var/tmp/list/z121_sorted_packs
	var/tmp/list/z121_pack_source
	var/tmp/z121_catalog_revision = 0

// Call after changing a pack's name, category or public availability in place.
/datum/controller/subsystem/merchant/proc/z121_invalidate_catalog()
	z121_sorted_packs = null
	z121_pack_source = null

/datum/controller/subsystem/merchant/proc/z121_search_catalog()
	if(!z121_sorted_packs || z121_pack_source != supply_packs || length(z121_sorted_packs) != length(supply_packs))
		var/list/packs = list()
		for(var/pack_type in supply_packs)
			packs += supply_packs[pack_type]
		z121_sorted_packs = sortNames(packs)
		z121_pack_source = supply_packs
		z121_catalog_revision++
	return z121_sorted_packs

/datum/controller/subsystem/merchant/vv_edit_var(var_name, var_value)
	. = ..()
	if(. && var_name == NAMEOF(src, supply_packs))
		z121_invalidate_catalog()

/datum/supply_pack/vv_edit_var(var_name, var_value)
	. = ..()
	if(. && (var_name == NAMEOF(src, name) || var_name == NAMEOF(src, group) || var_name == NAMEOF(src, not_in_public)))
		SSmerchant?.z121_invalidate_catalog()

/obj/structure/roguemachine/goldface
	var/tmp/datum/z121_merchant_search/z121_search

/obj/structure/roguemachine/bathvend
	var/tmp/datum/z121_merchant_search/z121_search

// Each machine already owns its query. Keep only its latest page, never ui_data.
/datum/z121_merchant_search
	var/last_query
	var/list/last_categories
	var/last_public
	var/last_limit
	var/last_revision
	var/list/results
	var/total = 0

/datum/z121_merchant_search/proc/update(query, list/categories, public_only, limit)
	var/list/catalog = SSmerchant.z121_search_catalog()
	if(last_revision == SSmerchant.z121_catalog_revision && last_query == query && last_public == public_only && last_limit == limit && compare_list(last_categories, categories))
		return

	var/list/needle = z121_pinyin_query(query)
	var/list/category_matches = list()
	for(var/category in categories)
		category_matches[category] = findtext(category, query) || z121_pinyin_find(category, needle)

	results = list()
	total = 0
	for(var/datum/supply_pack/pack as anything in catalog)
		if((public_only && pack.not_in_public) || !(pack.group in category_matches))
			continue
		if(!category_matches[pack.group] && !findtext(pack.name, query) && !z121_pinyin_find(pack.name, needle))
			continue
		total++
		if(total <= limit)
			results += pack

	last_revision = SSmerchant.z121_catalog_revision
	last_query = query
	last_categories = categories.Copy()
	last_public = public_only
	last_limit = limit
