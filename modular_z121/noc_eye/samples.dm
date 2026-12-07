/// A container exposes the inventory the holder can actually open, including linked storage.
/obj/item/proc/noc_sample_storage(mob/user)
	var/datum/component/storage/storage = GetComponent(/datum/component/storage)
	if(!storage || storage.locked || !storage.allow_look_inside)
		return null
	var/datum/component/storage/concrete/master = storage.master()
	if(!master || master.locked || !master.allow_look_inside || storage.should_block_user_take(null, user, TRUE, TRUE))
		return null
	return storage

/obj/item/proc/noc_sample_counts(mob/user)
	var/list/counts = list()
	if(noc_sample_value(type))
		counts[type] = 1
		return counts
	var/datum/component/storage/storage = noc_sample_storage(user)
	var/atom/stock = storage?.real_location()
	for(var/obj/item/magic/sample in stock)
		if(!QDELETED(sample) && noc_sample_value(sample.type))
			counts[sample.type]++
	return counts

/// Called only for a currently held source and a whitelisted material type.
/obj/item/proc/noc_consume_sample(material, mob/user)
	var/obj/item/sample
	if(type == material)
		if(!user.dropItemToGround(src))
			return null
		sample = src
	else
		var/datum/component/storage/storage = noc_sample_storage(user)
		var/atom/stock = storage?.real_location()
		for(var/obj/item/magic/candidate in stock)
			if(candidate.type == material && !QDELETED(candidate))
				sample = candidate
				break
		if(!sample || !storage.remove_from_storage(sample, null))
			return null
	var/sample_name = sample.name || initial(sample.name)
	qdel(sample)
	return sample_name

/// The void cube stores counted resources as records rather than child atoms.
/obj/item/void_cube/proc/noc_record_material(list/record)
	if("item" in record)
		var/obj/item/item = record["item"]
		if(!QDELETED(item) && !QDELETED(vault) && item.loc == vault)
			return item.type
		return null
	if(record["mode"] == "counted" && (!isnum(record["count"]) || record["count"] < 1))
		return null
	return record["type"]

/obj/item/void_cube/noc_sample_counts(mob/user)
	var/list/counts = list()
	if(!busy)
		for(var/list/record in stored_data)
			var/material = noc_record_material(record)
			if(noc_sample_value(material))
				counts[material] += (record["mode"] == "counted" ? record["count"] : 1)
	return counts

/obj/item/void_cube/noc_consume_sample(material, mob/user)
	if(busy || !can_operate(user))
		return null
	for(var/list/record in stored_data)
		if(noc_record_material(record) != material)
			continue
		var/obj/item/item = record["item"]
		var/sample_name = record_name(record)
		if(record["mode"] == "counted")
			if(--record["count"] <= 0)
				stored_data -= list(record)
		else
			if(!item)
				item = z121_void_cube_restore_legacy(record)
				if(QDELETED(item))
					return null
			stored_data -= list(record)
			unseal_record(record)
			qdel(item)
		SStgui.update_uis(src)
		return sample_name || initial(material:name)
	return null

/proc/noc_held_samples(mob/user)
	var/list/options = list()
	for(var/obj/item/source in user.held_items)
		if(QDELETED(source) || source.loc != user)
			continue
		var/list/counts = source.noc_sample_counts(user)
		var/hand = user.get_held_index_name(user.is_holding(source))
		for(var/obj/item/material as anything in counts)
			options += list(list(
				"source" = REF(source),
				"label" = source.type == material ? hand : "[hand] · [source.name]",
				"material" = "[material]",
				"name" = source.type == material ? source.name : initial(material.name),
				"count" = counts[material],
				"gain" = noc_sample_value(material),
			))
	return options
