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
	// 酸液瀑布落点已有独立雾气。低雾另用 3×3 周期，避免和气泡一起重复。
	if(type == /turf/open/lava/acid && !(locate(/obj/effect/waterfall) in src))
		add_overlay("mist-[inland_tile_index(src)]")

/turf/open/lava/proc/pool_rim_material(turf/neighbor)
	if(!istype(neighbor, /turf/open/floor) && !istype(neighbor, /turf/closed))
		return null
	if(istype(neighbor, /turf/open/floor/rogue/metal) || istype(neighbor, /turf/closed/wall/mineral/rogue/pipe))
		return "metal"
	var/static/list/natural_banks = typecacheof(list(
		/turf/closed/mineral,
		/turf/open/floor/rogue/naturalstone,
		/turf/open/floor/rogue/volcanic,
		/turf/open/floor/rogue/dirt,
		/turf/open/floor/rogue/sand,
	))
	if(is_type_in_typecache(neighbor, natural_banks))
		return "rock"
	return "brick"

/turf/open/lava/proc/pool_rim_appearance(material, direction)
	var/static/list/cache = list()
	var/state = "[initial(icon_state)]-[material]"
	if(ISDIAGONALDIR(direction))
		state += "-corner"
		direction = turn(direction, 45)
	else
		// 直边沿水平方向从左到右、竖直方向从上到下，每四格一段。
		var/segment = (direction & (NORTH | SOUTH)) ? (x % 4) : ((4 - (y % 4)) % 4)
		state += "-[segment]"
	var/key = "[state]-[direction]"
	if(!cache[key])
		var/rim_sheet = icon == ACID_SURFACE_ICON ? ACID_RIM_ICON : MOLTEN_RIM_ICON
		var/image/rim = image(icon = rim_sheet, icon_state = state, dir = direction, layer = HIGH_TURF_LAYER)
		rim.plane = FLOOR_PLANE
		cache[key] = rim.appearance
	return cache[key]

/turf/open/lava/roguesmooth(adjacencies)
	if(icon != MOLTEN_SURFACE_ICON && icon != ACID_SURFACE_ICON)
		return ..()
	// 只替换岸线，保留低雾和其他覆盖物。原掩码不包含石砖、金属等地形。
	if(neighborlay_list)
		cut_overlay(neighborlay_list)
		neighborlay_list = null
	var/occupied_edges = 0
	for(var/direction in GLOB.alldirs)
		var/corner = ISDIAGONALDIR(direction)
		if(corner && (occupied_edges & direction))
			continue
		var/material = pool_rim_material(get_step(src, direction))
		if(!material)
			continue
		LAZYADD(neighborlay_list, pool_rim_appearance(material, direction))
		if(!corner)
			occupied_edges |= direction
	if(neighborlay_list)
		add_overlay(neighborlay_list)

#undef ACID_RIM_ICON
#undef ACID_SURFACE_ICON
#undef MOLTEN_RIM_ICON
#undef MOLTEN_SURFACE_ICON
