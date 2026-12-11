/mob/living/carbon/human/proc/add_bite_animation()
	remove_overlay(SUNDER_LAYER)
	var/mutable_appearance/bite_overlay = mutable_appearance('icons/effects/clan.dmi', "bite", -SUNDER_LAYER)
	overlays_standing[SUNDER_LAYER] = bite_overlay
	apply_overlay(SUNDER_LAYER)
	addtimer(CALLBACK(src, PROC_REF(remove_bite)), 1.5 SECONDS)

/mob/living/carbon/human/proc/remove_bite()
	remove_overlay(SUNDER_LAYER)

/mob/living/proc/drinksomeblood(mob/living/carbon/victim, sublimb_grabbed)
	if(world.time <= next_move)
		return
	if(world.time < last_drinkblood_use + 2 SECONDS)
		return
	if(!istype(victim))
		to_chat(src, span_warning("我只能从有智慧的活物身上吸血！"))
		return
	if(victim.dna?.species && (NOBLOOD in victim.dna.species.species_traits))
		to_chat(src, span_warning("唉，没有血。"))
		return
	if(!victim.can_be_blood_drunk())
		to_chat(src, span_warning("唉，没有血。"))
		return

	if(SEND_SIGNAL(src, COMSIG_LIVING_PRE_DRINK_LIMB_BLOOD, victim) & COMPONENT_CANCEL_BLOOD_DRINK)
		return

	if(ishuman(victim))
		var/mob/living/carbon/human/human_victim = victim
		human_victim.add_bite_animation()

	last_drinkblood_use = world.time
	changeNext_move(CLICK_CD_MELEE)

	victim.set_blood_volume(max(victim.get_blood_volume() - 5, 0))
	victim.handle_blood()

	playsound(loc, 'sound/misc/drink_blood.ogg', 100, FALSE, -4)
	beast_feed_pulse()

	victim.visible_message(span_danger("[src]从[victim]的[parse_zone(sublimb_grabbed)]吸血！"), \
					span_userdanger("[src]从我的[parse_zone(sublimb_grabbed)]吸血！"), span_hear("..."), COMBAT_MESSAGE_RANGE, src)
	to_chat(src, span_warning("我从[victim]的[parse_zone(sublimb_grabbed)]吸血。"))
	log_combat(src, victim, "吸食了对方的血")

	// what the blood does for those it does anything for is theirs to answer, see /datum/component/vampirism
	if(SEND_SIGNAL(src, COMSIG_LIVING_DRINKED_LIMB_BLOOD, victim) & COMPONENT_BLOOD_DRINK_HANDLED)
		return
	if(HAS_TRAIT(src, TRAIT_HEMOPHAGE))
		if(ishuman(src))
			var/mob/living/carbon/human/H = src // bumped up nutri and hydration to encourage drink from carbon instead of still blood.
			H.adjust_nutrition(40)
			H.adjust_hydration(40)
			if(H.reagents)
				H.reagents.add_reagent(/datum/reagent/medicine/vital_essence, 22)
			if(H.get_blood_volume() < BLOOD_VOLUME_NORMAL)
				H.set_blood_volume(min(H.get_blood_volume() + 35, BLOOD_VOLUME_NORMAL))
		return
	if(!HAS_TRAIT(src, TRAIT_HORDE))
		retch_blood()

/// Throws up the blood they had no business drinking
/mob/living/proc/retch_blood()
	to_chat(src, span_warning("我要吐了……"))
	addtimer(CALLBACK(src, TYPE_PROC_REF(/mob/living/carbon, vomit), 0, TRUE), rand(8 SECONDS, 15 SECONDS))

/mob/living/carbon/human/proc/vampire_conversion_prompt(mob/living/carbon/sire)
	if(!mind)
		return

	var/datum/antagonist/vampire/VDrinker = sire?.mind?.has_antag_datum(/datum/antagonist/vampire)
	if(!istype(VDrinker))
		return

	var/datum/mind/original_mind = mind

	if(alert(src, "你愿意成为吸血鬼血裔吗？警告：拒绝可能导致致命伤害。", "该隐的诅咒", "就这么办", "我收回决定") != "就这么办")
		to_chat(sire, span_danger("你的猎物抽搐着，但诅咒未能生效，仿佛有某种超凡之力介入了……"))
		if(HAS_TRAIT_FROM(src, TRAIT_REFUSED_VAMP_CONVERT, REF(sire)))
			return

		to_chat(sire, span_danger("诅咒未能控制[src]，但你仍然从其体内榨出了最后一滴命髓。"))
		sire.adjust_bloodpool(VITAE_PER_UNIQUE_CONVERSION_REJECT)
		ADD_TRAIT(src, TRAIT_REFUSED_VAMP_CONVERT, REF(sire))
		return

	if(sire.stat == DEAD) // If you accept the prompt as a corpse, you get turned into a corpse vampire, which RR's you pretty much
		return FALSE

	if(HAS_TRAIT(src, TRAIT_UNLYCKERABLE)) // Cannot turn Gnolls to Sires
		return FALSE

	revive(full_heal = TRUE)
	visible_message(span_danger("某种黑暗能量开始从[sire]流入[src]体内……"))
	visible_message(span_red("[src]作为新的血裔站了起来！"))
	original_mind?.transfer_to(src, TRUE)
	var/datum/antagonist/vampire/new_antag = new /datum/antagonist/vampire(incoming_clan = sire.clan, forced_clan = TRUE, generation = sire.get_vampire_generation() - 1)
	mind?.add_antag_datum(new_antag)
	adjust_bloodpool(500)
	remove_sleep_depravation(TRUE)
