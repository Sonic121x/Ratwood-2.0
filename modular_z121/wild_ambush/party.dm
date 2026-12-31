// 原生伏击在生成每名人形后同步调用 retaliate()。null 表示当前没有伏击。
/mob/living/carbon/human
	var/tmp/z121_ambush_position

/mob/living/carbon/human/consider_ambush(always = FALSE, ignore_cooldown = FALSE, min_dist = 1, max_dist = 7, silent = FALSE)
	var/outer_position = z121_ambush_position
	var/area/rogue/region = get_area(src)
	var/list/previous_table = istype(region) ? region.ambush_mobs : null
	z121_ambush_position = 0
	. = ..()
	if(previous_table && region.z121_ambush_tables)
		region.ambush_mobs = previous_table
	z121_ambush_position = outer_position

/mob/living/carbon/human/species/human/northern/z121_cultist/retaliate(mob/living/L)
	if(!cultist_role)
		cultist_role = Z121_CULTIST_MELEE
		if(("ambush" in faction) && ishuman(L))
			var/mob/living/carbon/human/trigger = L
			if(!isnull(trigger.z121_ambush_position))
				trigger.z121_ambush_position++
				if(trigger.z121_ambush_position == 2)
					cultist_role = pick(Z121_CULTIST_ARCHER, Z121_CULTIST_CASTER)
	return ..()
