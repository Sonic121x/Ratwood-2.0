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
/obj/effect/waterfall
	var/list/landing_effects

/obj/effect/waterfall/ComponentInitialize()
	. = ..()
	var/static/list/landing_signals = list(COMSIG_TURF_CHANGE = PROC_REF(on_landing_change))
	AddElement(/datum/element/connect_loc, landing_signals)
	refresh_landing()

/obj/effect/waterfall/proc/on_landing_change(datum/source, path, new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	post_change_callbacks += CALLBACK(src, PROC_REF(refresh_landing))

/obj/effect/waterfall/proc/refresh_landing()
	if(landing_effects)
		cut_overlay(landing_effects)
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
	if(!continues)
		// 水柱整体上移了一格，原有泡沫的底边恰好落在承接地格的北缘。
		// 将冲击中心下移半格，让涟漪或湿痕从接缝向下延伸，保留原有的喷雾。
		var/in_pool = istype(loc, /turf/open/water) || istype(loc, /turf/open/lava) || istype(loc, /turf/open/rebound)
		var/impact_style = in_pool ? "pool" : "stone"
		var/mutable_appearance/impact = mutable_appearance('modular_z121/inland/fall_impact.dmi', "[impact_style]-[x % 3]")
		impact.pixel_y = -16
		// 保持落点在水柱下方，俯视时不让独立水花越过空域的阴影。
		impact.plane = FLOAT_PLANE + (GAME_PLANE_LOWER - GAME_PLANE)
		impact.layer = ABOVE_OPEN_TURF_LAYER
		impact.appearance_flags = RESET_COLOR
		impact.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		impact.color = foam.color
		landing_effects = list(impact, foam)
	else
		landing_effects = list(foam)
	add_overlay(landing_effects)

// 沟边湿土贴合原有的槽形，渗水仅沿共用的直边延伸到耕地。保留原本的八向灌溉判定。
/obj/structure/irrigation_channel
	var/has_wet_banks = FALSE

/obj/structure/irrigation_channel/proc/set_channel_banks(wet)
	if(wet)
		var/static/list/banks = list()
		if(!banks[icon_state])
			var/image/bank = image(icon = 'modular_z121/inland/channel_banks.dmi', icon_state = "bank-[icon_state]")
			bank.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			banks[icon_state] = bank.appearance
		add_overlay(banks[icon_state])
	if(wet == has_wet_banks)
		return
	has_wet_banks = wet
	for(var/direction in GLOB.cardinals)
		var/obj/structure/soil/field = locate() in get_step(src, direction)
		if(field && !QDELETED(field))
			field.set_channel_seep(REVERSE_DIR(direction), wet)

// 先通水后开垦和地图加载时的两种初始化顺序都需要补齐田边。作物在湿痕上方显示。
/obj/structure/soil/ComponentInitialize()
	. = ..()
	for(var/direction in GLOB.cardinals)
		var/obj/structure/irrigation_channel/channel = locate() in get_step(src, direction)
		if(channel?.has_wet_banks)
			set_channel_seep(direction, TRUE)

/obj/structure/soil/proc/set_channel_seep(direction, wet)
	var/static/list/edges = list()
	var/key = "[direction]"
	if(!edges[key])
		var/image/seep = image(icon = 'modular_z121/inland/channel_banks.dmi', icon_state = "seep", dir = direction)
		seep.pixel_x = direction == EAST ? 10 : (direction == WEST ? -10 : 0)
		seep.pixel_y = direction == NORTH ? 10 : (direction == SOUTH ? -10 : 0)
		seep.layer = ABOVE_OPEN_TURF_LAYER
		seep.plane = FLOAT_PLANE
		seep.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		edges[key] = seep.appearance
	var/edge = edges[key]
	if(wet)
		if(!(edge in overlays))
			add_overlay(edge)
	else
		cut_overlay(edge)

// 圣所中央的暗流从泉眼向外推开。底水保留原有透明度和染色，波峰独立着色。
/turf/open/rebound
	smooth = SMOOTH_TRUE

/turf/open/rebound/cardinal_smooth(adjacencies)
	smooth_water_edges()

/turf/open/rebound/proc/compose_current(list/joins, list/banks)
	var/column = 1 + istype(get_step(src, WEST), /turf/open/rebound) - istype(get_step(src, EAST), /turf/open/rebound)
	var/row = 1 + istype(get_step(src, NORTH), /turf/open/rebound) - istype(get_step(src, SOUTH), /turf/open/rebound)
	var/mutable_appearance/current = mutable_appearance('modular_z121/inland/fixtures_current.dmi', "current-[row * 3 + column]")
	current.appearance_flags = RESET_COLOR | RESET_ALPHA
	if(joins)
		current.overlays += joins
	if(banks)
		current.overlays += banks
	if(neighborlay_list)
		cut_overlay(neighborlay_list)
	neighborlay_list = list(current)
	add_overlay(current)
