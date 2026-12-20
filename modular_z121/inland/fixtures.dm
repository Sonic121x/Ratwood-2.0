// 部分地图用温泉对象放置花瓣或岩石，保留这些装饰的原图。蒸汽仍由温泉本身产生。
/obj/structure/hotspring/ComponentInitialize()
	. = ..()
	if(icon != 'icons/obj/structures/hotspring.dmi')
		return
	if(icon_state == "hotspring")
		if(istype(loc, /turf/open/water))
			icon_state = "bubbles"
	else if(findtext(icon_state, "hotspring_border_") != 1)
		return
	icon = 'modular_z121/inland/fixtures_spring.dmi'
	icon_state = "[icon_state]-[inland_tile_index(src)]"

// 水柱继承试剂颜色。跨层和纵向拼接处保持水流连续，只在最终落点绘制水花。
/obj/effect/waterfall/ComponentInitialize()
	. = ..()
	var/turf/below = get_step(src, SOUTH)
	var/continues = istransparentturf(loc) || (below && (locate(/obj/effect/waterfall) in below))
	var/stream = continues ? "fall" : "landing"
	icon = 'modular_z121/inland/fixtures.dmi'
	icon_state = "[stream]-[inland_tile_index(src)]"
	if(istransparentturf(loc))
		color = water_reagent::color
	var/mutable_appearance/foam = mutable_appearance(icon, "[icon_state]-foam")
	foam.appearance_flags = RESET_COLOR
	if(water_reagent == /datum/reagent/rogueacid)
		foam.color = "#b9ff77"
	add_overlay(foam)

// 圣所中央的暗流从泉眼向外推开。底水保留原有透明度和染色，波峰独立着色。
/turf/open/rebound/ComponentInitialize()
	. = ..()
	var/column = 1 + istype(get_step(src, WEST), /turf/open/rebound) - istype(get_step(src, EAST), /turf/open/rebound)
	var/row = 1 + istype(get_step(src, NORTH), /turf/open/rebound) - istype(get_step(src, SOUTH), /turf/open/rebound)
	var/mutable_appearance/current = mutable_appearance('modular_z121/inland/fixtures_current.dmi', "current-[row * 3 + column]")
	current.appearance_flags = RESET_COLOR | RESET_ALPHA
	add_overlay(current)
