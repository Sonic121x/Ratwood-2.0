/// These project names also control which contributions are exempt from the reserve.
/datum/vampire_project/proc/get_project_display_name()
	switch(display_name)
		if("Wicked Plate")
			return "邪铸板甲"
		if("World Anchor")
			return "尘世之锚"
	return display_name

/// Keep raw zone names for the gate's lookup and give distinct zones unique button labels.
/proc/add_rift_zone_label(list/zones, list/labels, list/counts, area/rogue/zone)
	if(zone.name in zones)
		return
	zones += zone.name
	var/base_label = zone.building_label_display("name", zone.name) || zone.name
	var/label = avoid_assoc_duplicate_keys(base_label, counts)
	while(label in labels)
		label = avoid_assoc_duplicate_keys(base_label, counts)
	labels[label] = zone.name

/obj/structure/vampire/portalmaker/proc/get_open_rift_display()
	if(rift_zone_name)
		for(var/obj/structure/vampire/portal/homeward/portal in rift_portals)
			return get_building_area_display(portal) || rift_zone_name
	return rift_zone_name
