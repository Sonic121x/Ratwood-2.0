/datum/reagent/erpjuice/cum/z121_life_elixir_base

/mob/living/carbon/human/proc/z121_container_semen_type()
	if(client?.ckey == ckey("amelia_lancaster"))
		return /datum/reagent/erpjuice/cum/z121_life_elixir_base
	return /datum/reagent/erpjuice/cum

/datum/alch_cauldron_recipe/z121_life_elixir
	name = "生命灵药（炼金情欲液）"
	hides_from_books = TRUE
	smells_like = "甜浆果"
	output_reagents = list(/datum/reagent/medicine/healthpot = 40)

/obj/machinery/light/rogue/cauldron/proc/z121_has_life_elixir_ingredients()
	return ingredients.len == 1 && istype(ingredients[1], /obj/item/alch/symphitum) && reagents.has_reagent(/datum/reagent/erpjuice/cum/z121_life_elixir_base, 40)
