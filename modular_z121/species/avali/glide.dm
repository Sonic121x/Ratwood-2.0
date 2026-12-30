/datum/species/avali
	var/datum/action/avali_stasis/rest_action
	var/datum/action/avali_resonance/resonance_action
	var/glide_timer

/datum/species/avali/proc/grant_avali_abilities(mob/living/carbon/human/H)
	if(QDELETED(rest_action))
		rest_action = new(H)
		rest_action.Grant(H)
	if(QDELETED(resonance_action))
		resonance_action = new(H)
		resonance_action.Grant(H)
	grant_avali_claws(H)

/datum/species/avali/proc/remove_avali_abilities(mob/living/carbon/human/H)
	if(glide_timer)
		deltimer(glide_timer)
		glide_timer = null
	QDEL_NULL(rest_action)
	QDEL_NULL(resonance_action)
	remove_avali_claws(H)

/mob/living/carbon/human/onZImpact(turf/T, levels)
	// zImpact increments levels before calling us. The inherited handler alone applies fall physics.
	var/datum/species/avali/species = dna?.species
	if(istype(species))
		avali_stasis?.finish(src)
		if(levels == 2 && stat == CONSCIOUS && HAS_TRAIT(src, TRAIT_NOFALLDAMAGE1) && !HAS_TRAIT(src, TRAIT_NOFALLDAMAGE2))
			species.start_avali_glide(src, T)
	return ..()

/datum/species/avali/proc/start_avali_glide(mob/living/carbon/human/H, turf/T)
	if(glide_timer)
		deltimer(glide_timer)
	set_avali_pose(H, "glide")
	new /obj/effect/temp_visual/avali/land(T)
	glide_timer = addtimer(CALLBACK(src, PROC_REF(end_avali_glide), H), 1 SECONDS, TIMER_STOPPABLE)

/datum/species/avali/proc/end_avali_glide(mob/living/carbon/human/H)
	glide_timer = null
	if(!QDELETED(H) && H.dna?.species == src && !H.avali_stasis)
		set_avali_pose(H, null)

/obj/effect/temp_visual/avali/land
	icon_state = "glide_land"
