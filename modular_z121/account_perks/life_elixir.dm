/datum/reagent/erpjuice/cum/z121_life_elixir_base

/mob/living/carbon/human/proc/z121_container_semen_type()
	if(client?.ckey == ckey("amelia_lancaster"))
		return /datum/reagent/erpjuice/cum/z121_life_elixir_base
	return /datum/reagent/erpjuice/cum

#define Z121_LIFE_ELIXIR_AMOUNT 40

/obj/machinery/light/rogue/cauldron/refining/proc/z121_has_life_elixir_ingredients()
	return ingredients.len == 1 && istype(ingredients[1], /obj/item/alch/symphitum) && reagents.has_reagent(/datum/reagent/erpjuice/cum/z121_life_elixir_base, Z121_LIFE_ELIXIR_AMOUNT)

/obj/machinery/light/rogue/cauldron/refining/proc/z121_finish_life_elixir()
	if(!lastuser)
		brewing = 0
		return
	var/has_required_skill = lastuser.get_skill_level(/datum/skill/craft/alchemy) >= SKILL_LEVEL_APPRENTICE
	var/obj/item/alch/symphitum/herb = ingredients[1]
	ingredients.Cut()
	qdel(herb)
	reagents.remove_reagent(/datum/reagent/erpjuice/cum/z121_life_elixir_base, Z121_LIFE_ELIXIR_AMOUNT)
	brewing = 21
	lastuser.adjust_experience(/datum/skill/craft/alchemy, lastuser.STAINT * 2, FALSE)
	if(!has_required_skill)
		reagents.add_reagent(/datum/reagent/yuck, Z121_LIFE_ELIXIR_AMOUNT)
		visible_message(span_warning("锅中的材料混成了烂泥。需要学徒级炼金技能。"))
		return
	reagents.add_reagent(/datum/reagent/medicine/healthpot, Z121_LIFE_ELIXIR_AMOUNT)
	visible_message(span_info("[src]沸腾完毕，散发着一股甜浆果的气味。"))
	record_featured_stat(FEATURED_STATS_ALCHEMISTS, lastuser)
	record_round_statistic(STATS_POTIONS_BREWED)
	playsound(src, 'sound/misc/smelter_fin.ogg', 30, FALSE)

#undef Z121_LIFE_ELIXIR_AMOUNT
