// 天外天的计时和回程记录属于这一次开辟的空间。星盘易手、旅客断线均不改变归途。
/datum/star_sanctuary
	var/obj/item/celestial_orrery/orrery
	var/datum/turf_reservation/reservation
	var/area/rogue/star_sanctuary/chamber
	var/obj/effect/star_return_monument/monument
	var/list/gates = list() // 只存现实一端，另一端由 hardlinked 维护
	var/list/anchors = list() // 已开过的三个位置。撤门不会抹去旅客来时的坐标。
	var/list/entries = list()
	var/expires_at = 0
	var/closing = FALSE
	var/allocating = FALSE
	var/warned = FALSE

/datum/star_sanctuary/proc/valid_holder(mob/living/carbon/human/user, obj/item/celestial_orrery/relic)
	return !closing && !QDELETED(user) && !QDELETED(relic) && relic.sanctuary == src && relic.can_invoke(user)

/datum/star_sanctuary/proc/clear_ground(turf/tile)
	return isfloorturf(tile) && !islava(tile) && !tile.is_transition_turf() && !is_blocked_turf(tile, TRUE)

/datum/star_sanctuary/proc/real_ground(turf/tile)
	if(!clear_ground(tile) || is_reserved_level(tile.z) || !is_station_level(tile.z))
		return FALSE
	var/area/rogue/place = tile.loc
	if(!istype(place) || place.noteleport || place.hoardmaster_protected || istype(place, /area/rogue/underworld))
		return FALSE
	// 回程时不能落在其他会自动转移旅客的出口上。
	for(var/obj/effect/portal/portal in tile)
		if(portal.creator != src)
			return FALSE
	return !(locate(/obj/structure/fluff/traveltile) in tile)

/datum/star_sanctuary/proc/can_place(mob/living/carbon/human/user, turf/destination, obj/item/celestial_orrery/relic)
	if(!valid_holder(user, relic) || !isturf(user.loc) || !real_ground(destination) || user.z != destination.z)
		return FALSE
	var/area/place = get_area(user)
	return !place.noteleport && !(destination in anchors) && !(locate(/obj/effect/portal) in destination) && (destination in view(7, user))

/datum/star_sanctuary/proc/open_gate(mob/living/carbon/human/user, turf/destination, obj/item/celestial_orrery/relic)
	if(allocating || closing || (expires_at && world.time >= expires_at))
		return FALSE
	if(length(anchors) >= 3)
		to_chat(user, span_warning("三条星轨都已落定。须待这座圣所消散，才能重新布设星门。"))
		return FALSE
	if(!can_place(user, destination, relic))
		to_chat(user, span_warning("星门需要七格内看得见、没有阻碍且允许传送的现实地面。"))
		if(!reservation)
			if(relic?.sanctuary == src)
				relic.sanctuary = null
			qdel(src)
		return FALSE
	if(!reservation)
		orrery = relic
		var/epoch = relic.menu_epoch
		var/datum/mind/owner_mind = user.mind
		allocating = TRUE
		// 预留过程中映射子系统可能让出执行权，回到这里时重新核对星盘、施术者和落点。
		reservation = SSmapping.RequestBlockReservation(13, 13, turf_type_override = /turf/open/floor/rogue/astral)
		allocating = FALSE
		if(!reservation || !can_place(user, destination, relic) || relic.menu_epoch != epoch || user.mind != owner_mind)
			if(!QDELETED(user))
				to_chat(user, span_warning("星海中的石台未能稳固，门扉散去了。"))
			close()
			return FALSE
		build_chamber()

	var/slot = length(anchors) + 1
	var/list/corner = reservation.bottom_left_coords
	var/turf/inside = locate(corner[1] + (slot == 1 ? 6 : (slot == 2 ? 2 : 10)), corner[2] + (slot == 1 ? 10 : 4), corner[3])
	if(!clear_ground(inside) || inside.loc != chamber || (locate(/obj/effect/portal) in inside))
		to_chat(user, span_warning("圣所中对应的星轨被挡住了。"))
		if(!length(gates))
			close()
		return FALSE
	var/list/pair = create_portal_pair(destination, inside, src, 0, 0, /obj/effect/portal/z121_arcane/star_gate, FALSE)
	if(length(pair) != 2)
		if(!length(gates))
			close()
		return FALSE
	for(var/obj/effect/portal/z121_arcane/star_gate/gate as anything in pair)
		gate.anchor = get_turf(gate)
		gate.name = "第[slot]星门 · [get_building_area_display(gate.linked)]"
		playsound(gate, STAR_GATE_SOUND, 60, FALSE)
	gates += pair[1]
	anchors += destination
	if(slot == 1)
		expires_at = world.time + 10 MINUTES
		addtimer(CALLBACK(src, PROC_REF(warn_departure)), 9 MINUTES + 30 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(close)), 10 MINUTES)
	to_chat(user, span_notice("第[slot]星门已将[get_building_area_display(destination)]与星界圣所相连。圣所还可维持[DisplayTimeText(expires_at - world.time, chinese = TRUE)]。"))
	return TRUE

/datum/star_sanctuary/proc/manage(mob/living/carbon/human/user, obj/item/celestial_orrery/relic)
	if(!valid_holder(user, relic) || !expires_at || world.time >= expires_at)
		return FALSE
	var/list/choices = list()
	for(var/obj/effect/portal/z121_arcane/star_gate/gate as anything in gates)
		choices["关闭[gate.linked.name]"] = gate
	var/end_all = "关闭整座圣所"
	choices[end_all] = TRUE
	var/epoch = relic.menu_epoch
	var/datum/mind/owner_mind = user.mind
	var/selection = tgui_input_list(user, "尚余[DisplayTimeText(expires_at - world.time, chinese = TRUE)]。关闭最后一座星门时，圣所中的人和物也会归返现实。", "天外天", choices)
	if(!selection || QDELETED(src) || !valid_holder(user, relic) || epoch != relic.menu_epoch || user.mind != owner_mind || world.time >= expires_at)
		return FALSE
	if(selection == end_all)
		close()
		return TRUE
	var/obj/effect/portal/chosen = choices[selection]
	if(QDELETED(chosen) || !(chosen in gates))
		return FALSE
	to_chat(user, span_notice("[chosen.linked.name]的光芒熄灭了。"))
	qdel(chosen)
	return TRUE

/datum/star_sanctuary/proc/on_portal_destroy(obj/effect/portal/portal, atom/old_location)
	gates -= portal
	if(!closing && !length(gates))
		// 等两端完成联动删除，再检查是否还有需要撤离的旅客。
		closing = TRUE
		addtimer(CALLBACK(src, PROC_REF(close)), 1, TIMER_UNIQUE)

/datum/star_sanctuary/proc/warn_departure()
	if(closing)
		return
	for(var/mob/living/guest in chamber)
		to_chat(guest, span_warning("星轨开始暗淡。三十秒后，圣所将把你送回尘世。"))
	for(var/obj/effect/portal/gate as anything in gates)
		gate.visible_message(span_notice("星门边缘泛起涟漪。通道将在三十秒后合拢。"))

// 保留普通传送门的主动接触、六秒定时引导和双向联动删除。圣所内外端都须仍在原处。
/obj/effect/portal/z121_arcane/star_gate
	name = "星门"
	desc = "青金色的星轨在门中交错。伸手触碰并静候六秒，即可穿行。"
	icon = STAR_ICON
	icon_state = "gate"
	light_outer_range = 3
	light_color = "#88cfff"
	var/turf/anchor

/obj/effect/portal/z121_arcane/star_gate/examine(mob/user)
	. = ..()
	var/datum/star_sanctuary/sanctuary = creator
	if(!QDELETED(sanctuary) && !QDELETED(linked))
		. += span_notice("另一端通往[get_building_area_display(linked)]。")
		if(sanctuary.closing)
			. += span_warning("星门正在关闭，只能离开圣所。")
		else
			. += span_notice("通道还可维持[DisplayTimeText(max(0, sanctuary.expires_at - world.time), chinese = TRUE)]。")

/obj/effect/portal/z121_arcane/star_gate/channel_travel(mob/user)
	if(isliving(user) && !can_channel_travel(user, linked, user.client))
		to_chat(user, span_warning("星门未能回应。请确认两端畅通，自己未被束缚或禁止传送。"))
		return TRUE
	return ..()

/obj/effect/portal/z121_arcane/star_gate/can_channel_travel(mob/living/traveler, obj/effect/portal/exit_portal, client/travel_client)
	var/datum/star_sanctuary/sanctuary = creator
	var/obj/effect/portal/z121_arcane/star_gate/other = exit_portal
	if(QDELETED(src) || QDELETED(other) || QDELETED(sanctuary) || linked != other || other.linked != src || other.creator != sanctuary)
		return FALSE
	if(loc != anchor || other.loc != other.anchor || !travel_client || QDELETED(traveler) || traveler.client != travel_client)
		return FALSE
	if(!sanctuary.can_travel(traveler) || !Adjacent(traveler) || !sanctuary.clear_ground(anchor) || !sanctuary.clear_ground(other.anchor))
		return FALSE
	if(anchor.loc == sanctuary.chamber)
		return get_area(traveler) == sanctuary.chamber && sanctuary.real_ground(other.anchor)
	var/area/place = get_area(traveler)
	return !sanctuary.closing && world.time < sanctuary.expires_at && !place.noteleport && other.anchor.loc == sanctuary.chamber && sanctuary.real_ground(anchor)

/obj/effect/portal/z121_arcane/star_gate/teleport(atom/movable/mover, force = FALSE)
	if(!isliving(mover))
		return FALSE
	var/mob/living/traveler = mover
	if(!can_channel_travel(traveler, linked, traveler.client))
		return FALSE
	var/datum/star_sanctuary/sanctuary = creator
	return sanctuary.cross_threshold(traveler, get_turf(linked), anchor)

/datum/star_sanctuary/proc/can_travel(mob/living/traveler)
	return !QDELETED(traveler) && traveler.client && traveler.stat == CONSCIOUS && !traveler.incapacitated() && isturf(traveler.loc) && !traveler.anchored && !traveler.buckled && !traveler.has_buckled_mobs() && !HAS_TRAIT(traveler, TRAIT_NO_TELEPORT)

/datum/star_sanctuary/proc/cross_threshold(mob/living/traveler, turf/target, turf/origin)
	// 圣所本身禁传。仅本次预留的内侧端点豁免，外侧和旅客仍受禁传限制。
	var/entering = target.loc == chamber
	if(!can_travel(traveler) || !real_ground(entering ? origin : target))
		return FALSE
	if(!do_teleport(traveler, target, channel = TELEPORT_CHANNEL_MAGIC, forced = TRUE) || traveler.loc != target)
		return FALSE
	if(entering)
		entries[WEAKREF(traveler)] = origin
		to_chat(traveler, span_notice("脚下的石台漂浮在星海之中。南面的回程碑记得你来时的路。"))
	else
		entries -= WEAKREF(traveler)
	return TRUE

/obj/effect/star_return_monument
	name = "回程碑"
	desc = "碑上流淌着每一位旅人的来路。触碰六秒即可返回，即使来时的星门已经关闭。"
	icon = STAR_ICON
	icon_state = "monument"
	anchored = TRUE
	density = FALSE
	light_outer_range = 4
	light_color = "#ffd58a"
	var/datum/star_sanctuary/sanctuary

/obj/effect/star_return_monument/ex_act(severity, target)
	return

/obj/effect/star_return_monument/Destroy()
	sanctuary = null
	return ..()

/obj/effect/star_return_monument/attackby(obj/item/tool, mob/user, params)
	return attack_hand(user)

/obj/effect/star_return_monument/attack_hand(mob/living/user)
	if(!isliving(user) || QDELETED(sanctuary) || !sanctuary.can_travel(user) || !Adjacent(user))
		return FALSE
	var/client/traveler = user.client
	var/coefficient = user.do_after_coefficent()
	if(coefficient <= 0)
		return FALSE
	to_chat(user, span_notice("碑上的星光顺着我的指尖，勾勒出归途……"))
	if(!do_after(user, (6 SECONDS) / coefficient, target = src) || QDELETED(src) || QDELETED(sanctuary) || user.client != traveler || !Adjacent(user) || get_area(user) != sanctuary.chamber)
		return TRUE
	var/turf/target = sanctuary.return_tile(user)
	if(!target || !sanctuary.cross_threshold(user, target, get_turf(src)))
		to_chat(user, span_warning("归途受阻。请稍候再试。"))
	return TRUE

/datum/star_sanctuary/proc/return_tile(atom/movable/guest)
	var/list/candidates = list()
	if(isliving(guest) && entries[WEAKREF(guest)])
		candidates += entries[WEAKREF(guest)]
	candidates |= anchors
	for(var/turf/anchor as anything in candidates)
		if(real_ground(anchor))
			return anchor
		for(var/radius in 1 to 3)
			for(var/turf/nearby in range(radius, anchor))
				if(nearby.loc == anchor.loc && get_dist(nearby, anchor) == radius && real_ground(nearby))
					return nearby

/datum/star_sanctuary/proc/close()
	closing = TRUE
	if(QDELETED(orrery))
		orrery = null
	if(allocating)
		return
	evacuate()

// Release 会递归删除地块中的内容。搬运最外层容器，避免拆掉背包、棺木或随身装备。
/datum/star_sanctuary/proc/evacuees()
	var/list/pending = list()
	for(var/turf/tile as anything in reservation.reserved_turfs)
		for(var/atom/movable/root in tile)
			if(QDELETED(root))
				continue
			if(ismob(root) || isitem(root) || istype(root, /obj/structure))
				pending += root
			else if(length(root.contents) && (length(root.GetAllContents(/mob)) || length(root.GetAllContents(/obj/item))))
				pending += root
	return pending

/datum/star_sanctuary/proc/evacuate()
	if(reservation)
		for(var/atom/movable/guest as anything in evacuees())
			if(QDELETED(guest) || !(get_turf(guest) in reservation.reserved_turfs))
				continue
			var/turf/target = return_tile(guest)
			if(!target)
				continue
			// 空间退还属于清场，即使断线、死亡或受禁传影响也不能把角色留给地图回收。
			if(isliving(guest))
				var/mob/living/person = guest
				if(person.buckled)
					person.buckled.unbuckle_mob(person, TRUE)
				to_chat(person, span_notice("群星在我脚下折叠，熟悉的大地重新托住了我。"))
			guest.forceMove(target)
		if(length(evacuees()))
			if(!warned)
				warned = TRUE
				message_admins("天外天仍有人员或物品未能返回，已保留圣所和回程碑，每十秒重试。[ADMIN_JMP(monument)]")
			addtimer(CALLBACK(src, PROC_REF(evacuate)), 10 SECONDS, TIMER_UNIQUE)
			return
	qdel(src)

/datum/star_sanctuary/Destroy()
	closing = TRUE
	if(orrery?.sanctuary == src)
		orrery.sanctuary = null
	orrery = null
	for(var/obj/effect/portal/gate as anything in gates.Copy())
		qdel(gate)
	entries.Cut()
	anchors.Cut()
	QDEL_NULL(monument)
	if(chamber)
		// 分区回收是异步的。先把所有地块交还默认区域，再删除本次动态创建的区域。
		var/list/z_areas = SSmapping.areas_in_z["[chamber.z]"]
		z_areas -= chamber
		GLOB.sortedAreas -= chamber
		var/area/original = GLOB.areas_by_type[world.area]
		for(var/turf/tile as anything in reservation.reserved_turfs)
			original.contents += tile
			tile.change_area(chamber, original)
		QDEL_NULL(chamber)
	QDEL_NULL(reservation)
	return ..()

/area/rogue/star_sanctuary
	name = "星界圣所"
	first_time_text = "天外天"
	unique = FALSE
	hidden = TRUE
	noteleport = TRUE
	ceiling_protected = TRUE
	soundproof = TRUE
	ambientsounds = list(STAR_AMBIENCE)
	ambientnight = list(STAR_AMBIENCE)
	river_ambience = FALSE

/area/rogue/star_sanctuary/can_craft_here()
	return FALSE

/turf/open/floor/rogue/astral
	name = "浮星石台"
	desc = "石板之间没有灰浆，只有细如发丝的星光将它们相连。"
	icon = STAR_ICON
	icon_state = "floor"
	baseturfs = /turf/open/floor/rogue/astral
	footstep = FOOTSTEP_STONE

/turf/closed/indestructible/star_horizon
	name = "星海"
	desc = "再迈一步，便是漫无边际的夜空。"
	icon = STAR_ICON
	icon_state = "sky"
	baseturfs = /turf/closed/indestructible/star_horizon
	wallpress = FALSE
	dynamic_lighting = FALSE

/turf/closed/indestructible/star_horizon/CanPass(atom/movable/mover, turf/target)
	return isobserver(mover)

/obj/effect/astral_sun
	name = "无昼之星"
	icon = STAR_ICON
	icon_state = "star"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	light_color = "#afddff"
	light_outer_range = 7
	light_power = 2

/obj/effect/astral_sun/orbit
	name = "星轨"
	layer = SIGIL_LAYER
	light_outer_range = 0
	blend_mode = BLEND_ADD

/datum/star_sanctuary/proc/build_chamber()
	chamber = new
	var/list/corner = reservation.bottom_left_coords
	var/turf/center = locate(corner[1] + 6, corner[2] + 6, corner[3])
	for(var/turf/tile as anything in reservation.reserved_turfs)
		var/dx = abs(tile.x - center.x)
		var/dy = abs(tile.y - center.y)
		if(dx == 6 || dy == 6 || dx + dy > 8)
			tile.ChangeTurf(/turf/closed/indestructible/star_horizon, /turf/closed/indestructible/star_horizon)
		var/area/old = tile.loc
		chamber.contents += tile
		tile.change_area(old, chamber)
	chamber.reg_in_areas_in_z()
	chamber.update_areasize()
	monument = new(get_offset_target_turf(center, 0, -2))
	monument.sanctuary = src
	var/obj/effect/astral_sun/sun = new(center)
	animate(sun, pixel_y = 8, transform = matrix() * 1.4, time = 2 SECONDS, loop = -1, easing = SINE_EASING)
	animate(pixel_y = 0, transform = matrix(), time = 2 SECONDS, easing = SINE_EASING)
	// 两条反向倾斜的星轨只使用客户端动画，圣所存续期间不逐帧处理。
	for(var/sign in list(-1, 1))
		for(var/phase in list(0, 90, 180, 270))
			var/obj/effect/astral_sun/orbit/spark = new(center)
			spark.transform = matrix() * 0.4
			spark.color = sign > 0 ? "#ffdd97" : "#a4dfff"
			spark.pixel_x = round(84 * cos(phase))
			spark.pixel_y = round(36 * sin(phase) + sign * 42 * cos(phase))
			for(var/step in 1 to 24)
				var/angle = phase + 15 * step * sign
				var/px = round(84 * cos(angle))
				var/py = round(36 * sin(angle) + sign * 42 * cos(angle))
				if(step == 1)
					animate(spark, pixel_x = px, pixel_y = py, time = 4, loop = -1)
				else
					animate(pixel_x = px, pixel_y = py, time = 4)
