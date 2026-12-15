/obj/structure/bearpelt
	name = "熊皮"
	desc = "被猎杀之熊的毛皮。曾是林间噩梦；如今只作地面装饰。"
	icon = 'icons/turf/floors/bear.dmi'
	icon_state = "bear"
	density = FALSE
	anchored = TRUE
	plane = -8

/obj/structure/foxpelt
	name = "维纳德毛皮"
	desc = "一张被猎杀的维纳德兽皮。"
	icon = 'icons/turf/floors/animal_rugs.dmi'
	icon_state = "fox"
	density = FALSE
	anchored = TRUE
	plane = -8

/obj/structure/bobcatpelt
	name = "猞猁毛皮"
	desc = "一张被猎杀的猞猁毛皮。"
	icon = 'icons/turf/floors/animal_rugs.dmi'
	icon_state = "bobcat"
	density = FALSE
	anchored = TRUE
	plane = -8

/////item carpets

/// A carpet laid over the floor that joins up with matching carpets next to it.
/obj/structure/carpet
	name = "地毯"
	desc = "铺在地上的一段柔软地毯。"
	icon = 'icons/obj/smooth_structures/carpet_navy.dmi'
	icon_state = "carpet_navy"
	density = FALSE
	anchored = TRUE
	plane = FLOOR_PLANE
	smooth = SMOOTH_TRUE
	resistance_flags = FLAMMABLE
	max_integrity = 100

/obj/structure/carpet/Destroy()
	var/turf/old_turf = get_turf(src)
	. = ..()
	if(old_turf)
		queue_smooth_neighbors(old_turf)

/obj/structure/carpet/navy
	name = "藏蓝色地毯"
	desc = "一段用浅色丝线镶边的藏蓝色地毯。"
	icon = 'icons/obj/smooth_structures/carpet_navy.dmi'
	icon_state = "carpet_navy"
	canSmoothWith = list(/obj/structure/carpet/navy)

