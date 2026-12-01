#define COOKABLE_EGGS_CKEY "uomnal"

/mob/living/carbon/human/proc/z121_drop_cookable_eggs(obj/item/organ/eggs/source, amount)
	if(client?.ckey != COOKABLE_EGGS_CKEY)
		return FALSE
	var/turf/drop_location = get_turf(src)
	for(var/index in 1 to amount)
		var/obj/item/reagent_containers/food/snacks/egg/z121_cookable/egg = new(drop_location)
		egg.color = source.color
		egg.name = source.name
	return TRUE

/obj/item/reagent_containers/food/snacks/egg/z121_cookable
	icon = 'icons/obj/surgery.dmi'
	icon_state = "ovieggs"
	desc = "一枚可以放进煎锅的蛋。"

#undef COOKABLE_EGGS_CKEY
