/datum/reagent/erpjuice/cum/z121_life_elixir_base

/mob/living/carbon/human/proc/z121_container_semen_type()
	if(client?.ckey == ckey("amelia_lancaster"))
		return /datum/reagent/erpjuice/cum/z121_life_elixir_base
	return /datum/reagent/erpjuice/cum


/datum/alch_refining_formula/z121_life_elixir
	name = "生命灵药"
	hides_from_books = TRUE
	base_recipe = /datum/alch_cauldron_recipe/health_potion
	required_base = list(/datum/reagent/erpjuice/cum/z121_life_elixir_base = 60)
	output_reagents = list(/datum/reagent/medicine/healthpot = 60)
	smells_like = "甜浆果"
