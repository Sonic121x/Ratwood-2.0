#define COOKABLE_EGGS_CKEY "uomnal"
#define CAVIAR_EGGS_CKEY "firefish_cn"

/mob/living/carbon/human/proc/z121_drop_cookable_eggs(obj/item/organ/eggs/source, amount)
	var/egg_type
	if(client?.ckey == COOKABLE_EGGS_CKEY)
		egg_type = /obj/item/reagent_containers/food/snacks/egg/z121_cookable
	else if(client?.ckey == ckey(CAVIAR_EGGS_CKEY))
		egg_type = /obj/item/reagent_containers/food/snacks/egg/z121_cookable/roe
	else
		return FALSE
	var/turf/drop_location = get_turf(src)
	for(var/index in 1 to amount)
		var/obj/item/reagent_containers/food/snacks/egg/egg = new egg_type(drop_location)
		egg.color = source.color
		egg.name = source.name
	return TRUE

/obj/item/reagent_containers/food/snacks/egg/z121_cookable
	icon = 'icons/obj/surgery.dmi'
	icon_state = "ovieggs"
	desc = "一枚可以放进煎锅的蛋。"

/obj/item/reagent_containers/food/snacks/egg/z121_cookable/roe
	fried_type = /obj/item/reagent_containers/food/snacks/rogue/friedegg/z121_roe

/obj/item/reagent_containers/food/snacks/rogue/friedegg/z121_roe
	name = "鱼子酱"
	desc = "一份鱼子酱。"
	icon = 'modular_z121/account_perks/caviar.dmi'
	icon_state = "caviar"
	tastes = list("鱼子酱" = 1)

#undef COOKABLE_EGGS_CKEY
#undef CAVIAR_EGGS_CKEY
