// Decorative parts of the shore boat in Monkestation/Vanderlin's island_boat.dmm.
// 临时接驳艇只借用本地贴图，不生成可拆卸的栏杆、可用的酒桶或会产蛋的巢。
/obj/structure/voyager_boat_trim
	name = "小艇饰件"
	icon = 'icons/obj/railing.dmi'
	anchored = TRUE
	move_resist = INFINITY
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	interaction_flags_atom = NONE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/structure/voyager_boat_trim/border
	name = "船沿"
	icon_state = "border"

/obj/structure/voyager_boat_trim/wood
	name = "木船舷"
	icon_state = "woodrailing"
	layer = ABOVE_MOB_LAYER

/obj/structure/voyager_boat_trim/edge
	name = "船板边缘"
	icon = 'modular_z121/maps/voyager/icons/misc.dmi'
	icon_state = "borderfall"
	layer = ABOVE_OPEN_TURF_LAYER

/obj/structure/voyager_boat_trim/keg
	name = "绑紧的木桶"
	icon = 'icons/obj/brewing.dmi'
	icon_state = "barrel_tapless"

/obj/structure/voyager_boat_trim/nest
	name = "草垫"
	icon = 'icons/roguetown/misc/structure.dmi'
	icon_state = "nest"
