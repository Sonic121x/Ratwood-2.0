/mob/living/carbon/human/proc/zombie_seek()
	set name = "追寻脑髓"
	set category = "RoleUnique.Zombie"

	if(!mind?.has_antag_datum(/datum/antagonist/zombie))
		return FALSE
	if(stat >= UNCONSCIOUS)
		return FALSE
	var/closest_dist
	var/the_dir
	for(var/mob/living/carbon/human/humie as anything in GLOB.human_list)
		if(humie == src)
			continue
		if(humie.mob_biotypes & MOB_UNDEAD)
			continue
		if(humie.stat >= DEAD)
			continue
		var/total_distance = get_dist(src, humie)
		if(isnull(closest_dist) || total_distance < closest_dist) // isnull, or someone sharing our tile reads as nothing found
			closest_dist = total_distance
			the_dir = get_dir(src, humie)
	if(isnull(closest_dist))
		to_chat(src, span_warning("我什么气味也没闻到……"))
		return FALSE
	to_chat(src, span_warning("[closest_dist] 米外[the_dir ? "，在[get_direction_display(the_dir)]" : ""]……"))
	return TRUE
