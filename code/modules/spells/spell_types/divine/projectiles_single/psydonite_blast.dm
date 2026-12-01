/////////////////////////////////
// PSYDON... BLASssss-- huh?  //
////////////////////////////////

//A joke spell for missionaries, there's a 99% chance you get a rock, a 1% you get a boulder from your shoe
//Hilarious

/obj/effect/proc_holder/spell/invoked/psydon/enduring_blast //Hilarious
	name = "坚忍轰击"
	desc = "「咦，我把那东西放哪儿了……？」</br>先翻翻靴子，找不到就看看四周，总能找到配得上承载祂神怒的东西。"
	action_icon = 'icons/mob/actions/psydonmiracles.dmi'
	overlay_icon = 'icons/mob/actions/psydonmiracles.dmi'
	overlay_state = "ENDURINGBLAST"
	releasedrain = 10
	chargedrain = 0
	chargetime = 0
	chargedloop = null
	range = 1
	sound = null
	invocation_type = "none"
	associated_skill = /datum/skill/magic/holy
	antimagic_allowed = TRUE
	recharge_time = 15 SECONDS
	miracle = TRUE
	devotion_cost = 10

/obj/effect/proc_holder/spell/invoked/psydon/enduring_blast/cast(list/targets, mob/living/user)
	. = ..()
	if(!ishuman(user))
		return FALSE

	var/mob/living/carbon/human/H = user
	var/turf/T = get_turf(user)
	if(!T)
		return FALSE

	var/obj/item/found_thing
	if(prob(99))
		found_thing = new /obj/item/natural/stone/enduring(T)
		to_chat(H, span_info("我从靴子里摸出[found_thing]，要让祂的敌人尝尝祂的怒火！"))
	else
		found_thing = new /obj/item/natural/rock(T) //HILARIOUS
		to_chat(H, span_info("我从靴子里摸出[found_thing]……等等，这东西是怎么塞进去的？！"))

	if(!H.put_in_hands(found_thing, FALSE))
		found_thing.forceMove(T)

	return TRUE
