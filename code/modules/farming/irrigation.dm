// Irrigation channels, dug with a shovel. Channels connected to open water keep adjacent soil watered.

/// Returns TRUE if the turf is open water that can feed an irrigation channel
/proc/is_irrigation_source(turf/candidate)
	if(!istype(candidate, /turf/open/water))
		return FALSE
	var/turf/open/water/water_turf = candidate
	return ispath(water_turf.water_reagent, /datum/reagent/water)

/// Returns TRUE if a channel can be dug on this turf
/proc/can_dig_irrigation(turf/target_turf, mob/user)
	if(!istype(target_turf, /turf/open/floor/rogue/dirt))
		to_chat(user, span_warning("我只能在裸露的泥地上开渠。"))
		return FALSE
	var/turf/open/floor/rogue/dirt/dirt_turf = target_turf
	if(dirt_turf.holie || (locate(/obj/structure/closet/dirthole) in target_turf))
		to_chat(user, span_warning("这里有个坑，没法开渠。"))
		return FALSE
	if(locate(/obj/structure/irrigation_channel) in target_turf)
		to_chat(user, span_warning("这里已经有一条灌溉渠了。"))
		return FALSE
	if(get_soil_on_turf(target_turf))
		to_chat(user, span_warning("这里已经开垦成了农田，没法开渠。"))
		return FALSE
	for(var/obj/structure/blocker in target_turf)
		if(blocker.density)
			to_chat(user, span_warning("[blocker]挡住了去路。"))
			return FALSE
	return TRUE

/// A group of connected channels and the water turfs feeding them
/datum/irrigation_network
	/// Every channel in this network
	var/list/channels = list()
	/// Water turfs touching the network, checked live for clean water
	var/list/sources = list()
	/// Whether the network had water at the last check
	var/wet = FALSE

/datum/irrigation_network/Destroy()
	channels = null
	sources = null
	return ..()

/// Checks the sources live, since water can be drained or turned to blood
/datum/irrigation_network/proc/check_wet()
	var/now_wet = FALSE
	for(var/turf/source as anything in sources)
		if(is_irrigation_source(source))
			now_wet = TRUE
			break
	if(now_wet != wet)
		wet = now_wet
		for(var/obj/structure/irrigation_channel/channel as anything in channels)
			channel.update_icon()
	return wet

/// Returns the color of the first valid source, used to tint the channel water
/datum/irrigation_network/proc/get_water_color()
	for(var/turf/source as anything in sources)
		if(is_irrigation_source(source))
			var/turf/open/water/water_turf = source
			return water_turf.water_color
	return null

/// Flood fills from a channel, assigns every connected channel to a fresh network
/proc/rebuild_irrigation_network(obj/structure/irrigation_channel/start)
	if(QDELETED(start))
		return null
	var/datum/irrigation_network/old_network = start.network
	var/datum/irrigation_network/new_network = new
	var/list/to_visit = list(start)
	while(length(to_visit))
		var/obj/structure/irrigation_channel/current = to_visit[length(to_visit)]
		to_visit.len--
		if(current.network == new_network)
			continue
		current.network = new_network
		new_network.channels += current
		var/turf/current_turf = get_turf(current)
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor_turf = get_step(current_turf, direction)
			if(!neighbor_turf)
				continue
			if(istype(neighbor_turf, /turf/open/water))
				new_network.sources |= neighbor_turf
				continue
			var/obj/structure/irrigation_channel/neighbor = locate() in neighbor_turf
			if(neighbor && !QDELETED(neighbor) && neighbor.network != new_network)
				to_visit += neighbor
	if(old_network && !QDELETED(old_network) && old_network != new_network)
		old_network.channels -= new_network.channels
		if(!length(old_network.channels))
			qdel(old_network)
	new_network.check_wet()
	for(var/obj/structure/irrigation_channel/channel as anything in new_network.channels)
		channel.update_icon()
	return new_network

/obj/structure/irrigation_channel
	name = "灌溉渠"
	desc = "泥地里挖出的一条浅沟。接通水源后，渠水会滋润两旁的土壤。"
	icon = 'icons/roguetown/misc/irrigation.dmi'
	icon_state = "trench_base"
	density = FALSE
	anchored = TRUE
	climbable = FALSE
	layer = ABOVE_OPEN_TURF_LAYER
	resistance_flags = INDESTRUCTIBLE
	/// Bitflag of cardinal directions this channel connects toward
	var/connected_dirs = NONE
	/// The network this channel belongs to
	var/datum/irrigation_network/network

/obj/structure/irrigation_channel/Initialize(mapload)
	. = ..()
	update_connections()
	for(var/direction in GLOB.cardinals)
		var/obj/structure/irrigation_channel/neighbor = locate() in get_step(src, direction)
		neighbor?.update_connections()
	rebuild_irrigation_network(src)

/obj/structure/irrigation_channel/Destroy()
	var/turf/old_turf = get_turf(src)
	set_channel_banks(FALSE) // 自定义修改：填渠前只撤掉这条沟在相邻农田上的渗水痕迹
	var/datum/irrigation_network/old_network = network
	old_network?.channels -= src
	network = null
	. = ..()
	if(!old_turf)
		return
	var/list/rebuilt_networks = list()
	for(var/direction in GLOB.cardinals)
		var/obj/structure/irrigation_channel/neighbor = locate() in get_step(old_turf, direction)
		if(!neighbor || QDELETED(neighbor))
			continue
		neighbor.update_connections()
		if(neighbor.network in rebuilt_networks)
			continue
		rebuilt_networks += rebuild_irrigation_network(neighbor)
	if(old_network && !QDELETED(old_network) && !length(old_network.channels))
		qdel(old_network)

/// Recalculates which directions connect to channels or water, then updates the sprite
/obj/structure/irrigation_channel/proc/update_connections()
	connected_dirs = NONE
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor_turf = get_step(src, direction)
		if(!neighbor_turf)
			continue
		if(istype(neighbor_turf, /turf/open/water))
			connected_dirs |= direction
			continue
		var/obj/structure/irrigation_channel/neighbor = locate() in neighbor_turf
		if(neighbor && !QDELETED(neighbor))
			connected_dirs |= direction
	update_icon()

/obj/structure/irrigation_channel/update_icon()
	var/new_state = ""
	for(var/direction in GLOB.cardinals)
		if(connected_dirs & direction)
			new_state += num2text(direction)
	icon_state = new_state ? new_state : "trench_base"
	cut_overlays()
	if(!network?.wet)
		set_channel_banks(FALSE) // 自定义修改：断水时同步清除农田边缘的湿痕
		return
	var/mutable_appearance/water_overlay = mutable_appearance('modular_z121/inland/fixtures_channel.dmi', "channel-[icon_state]-[inland_tile_index(src)]") // 自定义修改：沟渠单独加载水纹，保留原有走向、染色与遮罩
	water_overlay.blend_mode = BLEND_INSET_OVERLAY
	var/water_color = network.get_water_color()
	if(water_color)
		water_overlay.color = water_color
	add_overlay(water_overlay)
	set_channel_banks(TRUE) // 自定义修改：在水纹遮罩之外绘制湿土，通水时更新直邻农田

/// Returns TRUE if this channel's network currently has water
/obj/structure/irrigation_channel/proc/is_wet()
	return network?.check_wet()

/obj/structure/irrigation_channel/examine(mob/user)
	. = ..()
	if(is_wet())
		. += span_info("渠中有水流过。")
	else
		. += span_warning("渠里没水，得把它挖到水源边。")
	. += span_notice("一锹土就能把这段渠填平。")

/obj/structure/irrigation_channel/attackby(obj/item/attacking_item, mob/user, params)
	if(!istype(attacking_item, /obj/item/rogueweapon/shovel))
		return ..()
	var/obj/item/rogueweapon/shovel/shovel = attacking_item
	if(!shovel.heldclod)
		if(user.used_intent.type == /datum/intent/irrigate)
			to_chat(user, span_warning("这里已经有一条灌溉渠了。"))
		else
			to_chat(user, span_warning("我得先铲些土，才能把这里填平。"))
		return TRUE
	user.visible_message(span_notice("[user]开始回填[src]。"), span_notice("我开始回填[src]。"))
	if(!do_after(user, 2 SECONDS, target = src))
		return TRUE
	if(QDELETED(src) || !shovel.heldclod)
		return TRUE
	QDEL_NULL(shovel.heldclod)
	shovel.update_icon()
	playsound(get_turf(src), 'sound/items/empty_shovel.ogg', 100, TRUE)
	qdel(src)
	return TRUE

/datum/intent/irrigate
	name = "开渠"
	desc = "在裸露的泥地上挖一条灌溉渠。接通水源后，渠水会滋润附近的土壤。"
	icon_state = "inhoe"
	chargetime = 0
	noaa = TRUE
	dodgeable_intent = FALSE
	misscost = 0
	no_attack = TRUE

/// Digs an irrigation channel on the target turf after a short delay
/obj/item/rogueweapon/shovel/proc/dig_irrigation_channel(turf/target_turf, mob/living/user)
	if(heldclod)
		to_chat(user, span_warning("我得先把锹上的土倒掉。"))
		return
	if(!can_dig_irrigation(target_turf, user))
		return
	user.visible_message(span_notice("[user]开始挖灌溉渠。"), span_notice("我开始挖灌溉渠。"))
	playsound(target_turf, 'sound/items/dig_shovel.ogg', 100, TRUE)
	if(!do_after(user, get_farming_do_time(user, 3 SECONDS), target = target_turf))
		return
	if(!can_dig_irrigation(target_turf, user))
		return
	apply_farming_fatigue(user, 10)
	playsound(target_turf, 'sound/items/dig_shovel.ogg', 100, TRUE)
	new /obj/structure/irrigation_channel(target_turf)
