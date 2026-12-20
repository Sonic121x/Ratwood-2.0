#define MOLTEN_SURFACE_ICON 'modular_z121/molten/surface.dmi'
#define MOLTEN_RIM_ICON 'modular_z121/molten/rims.dmi'
#define ACID_SURFACE_ICON 'modular_z121/molten/surface_acid.dmi'
#define ACID_RIM_ICON 'modular_z121/molten/rims_acid.dmi'

/turf/open/lava/ComponentInitialize()
	. = ..()
	// 特殊拼接熔岩和地图自定图标沿用原资源。无岸线的岩浆仍参与液面拼接。
	if(type != /turf/open/lava && type != /turf/open/lava/nosmooth && type != /turf/open/lava/acid)
		return
	if(icon != initial(icon) || icon_state != initial(icon_state))
		return

	// 单方向的 5×5 液面不受熔岩初始化时随机朝向的影响。贴图行号与地图 Y 轴相反。
	var/tile = ((5 - (y % 5)) % 5) * 5 + (x % 5)
	icon = type == /turf/open/lava/acid ? ACID_SURFACE_ICON : MOLTEN_SURFACE_ICON
	icon_state = "[initial(icon_state)]-[tile]"
	if(type == /turf/open/lava/nosmooth)
		// 无岸线地格只检查临空和水体接触，仍然不画陆地边框。
		smooth = SMOOTH_TRUE
		queue_smooth(src)
	// 酸液瀑布落点已有独立雾气。低雾另用 3×3 周期，避免和气泡一起重复。
	if(type == /turf/open/lava/acid && !(locate(/obj/effect/waterfall) in src))
		add_overlay("mist-[inland_tile_index(src)]")

/turf/open/lava/proc/pool_rim_appearance(material, direction)
	var/state = "[initial(icon_state)]-[material]"
	if(!ISDIAGONALDIR(direction))
		state += "-[liquid_segment(direction, 4)]"
	var/is_acid = icon == ACID_SURFACE_ICON
	var/sheet = is_acid ? ACID_RIM_ICON : MOLTEN_RIM_ICON
	switch(material)
		if("brick")
			sheet = is_acid ? 'modular_z121/molten/rims_acid_brick.dmi' : 'modular_z121/molten/rims_brick.dmi'
		if("metal")
			sheet = is_acid ? 'modular_z121/molten/rims_acid_metal.dmi' : 'modular_z121/molten/rims_metal.dmi'
	return liquid_edge(sheet, state, direction)

/turf/open/lava/roguesmooth(adjacencies)
	if(icon != MOLTEN_SURFACE_ICON && icon != ACID_SURFACE_ICON)
		return ..()
	// 只替换本格的接缝，保留酸雾及其他来源的覆盖物。
	var/list/edges
	var/occupied = 0
	var/is_acid = icon == ACID_SURFACE_ICON
	for(var/direction in GLOB.alldirs)
		var/corner = ISDIAGONALDIR(direction)
		if(corner && (occupied & direction))
			continue
		var/turf/neighbor = get_step(src, direction)
		if(!neighbor)
			continue
		// 岩浆与酸池之间沿岩浆侧收成一道冷却带，保留酸池原来的气泡与雾气。
		if(istype(neighbor, /turf/open/lava) && (is_acid || neighbor.icon != ACID_SURFACE_ICON))
			continue
		if(istype(neighbor, /turf/open/transparent/openspace))
			LAZYADD(edges, liquid_spill(neighbor, direction, is_acid ? "acid" : "lava"))
		else if(istype(neighbor, /turf/open/water) || istype(neighbor, /turf/open/rebound) || istype(neighbor, /turf/open/lava/acid))
			var/state = is_acid ? "etch" : "quench"
			if(!corner)
				state += "-[liquid_segment(direction)]"
			LAZYADD(edges, liquid_edge('modular_z121/molten/contact.dmi', state, direction, 5))
		else
			if(type == /turf/open/lava/nosmooth)
				continue
			var/material = neighbor.liquid_bank_material()
			if(!material)
				continue
			var/rim = "rock"
			var/scar = "soil"
			switch(material)
				if("brick", "wood")
					rim = "brick"
					scar = material == "wood" ? "wood" : "paving"
				if("metal")
					rim = "metal"
					scar = "iron"
			LAZYADD(edges, pool_rim_appearance(rim, direction))
			// 陆地侧只留下焦痕或锈斑，熔岩和酸液本身仍停在危险格内。
			if(!corner && istype(neighbor, /turf/open/floor))
				LAZYADD(edges, liquid_edge('modular_z121/molten/scars.dmi', "[initial(icon_state)]-[scar]", direction, 5))
		if(!corner)
			occupied |= direction
	if(neighborlay_list)
		cut_overlay(neighborlay_list)
	neighborlay_list = edges
	if(edges)
		add_overlay(edges)

#undef ACID_RIM_ICON
#undef ACID_SURFACE_ICON
#undef MOLTEN_RIM_ICON
#undef MOLTEN_SURFACE_ICON
