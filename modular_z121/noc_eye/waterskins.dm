/proc/noc_endless_holder(atom/container, volume, flags, reagent_type)
	var/datum/reagents/z121_endless_pot/holder = new(volume, flags)
	holder.my_atom = container
	holder.endless_reagent = reagent_type
	return holder

/datum/reagents/z121_endless_pot/proc/queue_refill()
	if(!refilling && !QDELETED(src) && !QDELETED(my_atom))
		addtimer(CALLBACK(src, PROC_REF(refill)), 0, TIMER_UNIQUE | TIMER_DELETE_ME)

/obj/item/reagent_containers/glass/bottle/waterskin/noc
	desc = "皮面上的月纹隐隐发亮。饮去或倒出的液体会自行补满。"
	fancy = TRUE
	var/endless_reagent = /datum/reagent/water

/obj/item/reagent_containers/glass/bottle/waterskin/noc/create_reagents(max_vol, flags)
	QDEL_NULL(reagents)
	reagents = noc_endless_holder(src, max_vol, (flags | DRAINABLE | NO_REACT) & ~(REFILLABLE | INJECTABLE), endless_reagent)

/obj/item/reagent_containers/glass/bottle/waterskin/noc/Initialize(mapload)
	. = ..()
	var/datum/reagents/z121_endless_pot/holder = reagents
	holder.refill()

/obj/item/reagent_containers/glass/bottle/waterskin/noc/on_reagent_change(changetype)
	. = ..()
	var/datum/reagents/z121_endless_pot/holder = reagents
	holder?.queue_refill()

/obj/item/reagent_containers/glass/bottle/waterskin/noc/do_open(mob/user, no_msg, no_snd)
	. = ..()
	reagent_flags = (reagent_flags | NO_REACT) & ~(REFILLABLE | INJECTABLE)
	reagents.flags = reagent_flags
	GLOB.weather_act_upon_list -= src

/obj/item/reagent_containers/glass/bottle/waterskin/noc/weather_act_on(weather_trait, severity)
	return

/obj/item/reagent_containers/glass/bottle/waterskin/noc/water
	name = "无尽水袋"

/obj/item/reagent_containers/glass/bottle/waterskin/noc/milk
	name = "无尽奶袋"
	endless_reagent = /datum/reagent/consumable/milk

/obj/item/reagent_containers/glass/bottle/waterskin/noc/tea
	name = "无尽茶袋"
	endless_reagent = /datum/reagent/consumable/caffeine/tea
