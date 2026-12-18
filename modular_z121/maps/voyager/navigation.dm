// Adapted from Monkestation/Vanderlin e10440c, code/modules/mapping/voyage/objects/ship_helm.dm.
// 船体和船员留在原图上。主船仅有一座舵轮，所有操舵者共享航向、位置及本次停靠。
/obj/structure/ship_wheel
	name = "船舵"
	desc = "转动黄铜包边的木舵，查看海图或驶向其他岛屿。"
	icon = 'modular_z121/maps/voyager/helm.dmi'
	icon_state = "wheel"
	dir = EAST
	density = TRUE
	anchored = TRUE
	move_resist = INFINITY
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	interaction_flags_atom = INTERACT_ATOM_ATTACK_HAND
	var/obj/effect/landmark/ship_marker/ship
	var/obj/effect/landmark/boat_transfer/ship_side/boat_point
	var/datum/voyager_berth/berth
	var/datum/voyager_island/target_island
	var/datum/voyager_island/last_island
	var/departure_time = 0
	var/cleared_island = FALSE
	var/nav_x = 0
	var/nav_y = 0
	var/sailing_direction = 0
	var/sailing_speed = 0
	var/const/max_speed = 20
	var/const/nav_limit = 1500
	var/const/dock_range = 30
	var/const/redock_distance = 100
	var/const/redock_delay = 30 SECONDS
	var/changing_berth = FALSE
	/// 限制旧界面的指令和已过期的离港确认，仅在操舵及停靠状态改变时递增。
	var/nav_revision = 1
	var/list/helmsmen = list()
	var/list/confirming = list()

/obj/structure/ship_wheel/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/obj/structure/ship_wheel/LateInitialize()
	. = ..()
	for(var/obj/effect/landmark/ship_marker/marker in GLOB.landmarks_list)
		if(marker.on_board(src))
			ship = marker
			break
	if(ship)
		for(var/obj/effect/landmark/boat_transfer/ship_side/point in GLOB.landmarks_list)
			if(ship.on_board(point))
				boat_point = point
				break
	if(!ship || !boat_point)
		log_world("船舵 [AREACOORD(src)] 缺少主船标记或登岛接驳点。")
		return
	nav_x = rand(-nav_limit, nav_limit)
	nav_y = rand(-nav_limit, nav_limit)

/obj/structure/ship_wheel/Destroy()
	STOP_PROCESSING(SSobj, src)
	for(var/mob/user as anything in helmsmen.Copy())
		if(user?.machine == src)
			user.unset_machine()
		else
			on_unset_machine(user)
	helmsmen.Cut()
	confirming.Cut()
	QDEL_NULL(berth)
	ship = null
	boat_point = null
	target_island = null
	last_island = null
	return ..()

/obj/structure/ship_wheel/proc/announce_aboard(message)
	if(QDELETED(ship))
		return
	for(var/mob/living/crew in GLOB.player_list)
		if(ship.on_board(crew))
			to_chat(crew, span_notice("<b>【航海通告】</b>[message]"))

/obj/structure/ship_wheel/proc/distance_to(datum/voyager_island/island)
	return sqrt((nav_x - island.nav_x)**2 + (nav_y - island.nav_y)**2)

/obj/structure/ship_wheel/proc/can_return(datum/voyager_island/island)
	return island != last_island || (cleared_island && world.time >= departure_time + redock_delay)

/obj/structure/ship_wheel/proc/return_warning(datum/voyager_island/island)
	if(can_return(island))
		return ""
	var/seconds = CEILING((departure_time + redock_delay - world.time) / (1 SECONDS), 1)
	var/list/reasons = list()
	if(seconds > 0)
		reasons += "还需等 [seconds] 秒"
	if(!cleared_island)
		reasons += "须先驶离原岛 [redock_distance] 海图单位"
	return reasons.Join("，")

/obj/structure/ship_wheel/proc/players_ashore(datum/voyager_island/island)
	var/list/ashore = list()
	for(var/mob/living/player in GLOB.player_list)
		if(island.contains(player))
			ashore += player
	return ashore

/obj/structure/ship_wheel/proc/at_helm(mob/user)
	return !QDELETED(user) && user.client && isliving(user) && isturf(user.loc) && user.Adjacent(src) && !user.incapacitated() && user.machine == src && (user in helmsmen)

/obj/structure/ship_wheel/proc/confirm_departure(mob/user)
	var/datum/voyager_berth/current = berth
	var/datum/browser/session = helmsmen[user]
	var/list/ashore = players_ashore(current.island)
	while(length(ashore))
		var/answer = tgui_alert(user, "[current.island.island_name]及其地下洞穴中还有 [length(ashore)] 名在线玩家。离港后，他们要等主船再次靠岸才能回来。仍要离港吗？", "确认离港", list("取消", "确认离港"), timeout = 30 SECONDS)
		if(answer != "确认离港" || QDELETED(src) || !at_helm(user) || session != helmsmen[user])
			return FALSE
		if(QDELETED(current) || current != berth || changing_berth)
			return FALSE
		var/list/latest = players_ashore(current.island)
		if(length(latest) == length(ashore) && !length(latest - ashore))
			break
		to_chat(user, span_notice("岸上的人员发生了变化，已重新清点。"))
		ashore = latest
	return TRUE

/obj/structure/ship_wheel/proc/depart(mob/user)
	if(!berth || changing_berth || (user in confirming))
		return
	confirming += user
	var/confirmed = confirm_departure(user)
	confirming -= user
	if(!confirmed || !berth || changing_berth || !at_helm(user))
		return
	changing_berth = TRUE
	nav_revision++
	last_island = berth.island
	cleared_island = FALSE
	QDEL_NULL(berth)
	departure_time = world.time
	changing_berth = FALSE
	log_game("[key_name(user)] 操舵驶离[last_island.island_name]。")
	announce_aboard("已驶离[last_island.island_name]，小艇已收回。")
	for(var/mob/living/stranded as anything in players_ashore(last_island))
		to_chat(stranded, span_warning("主船已驶离[last_island.island_name]。只能等它再次靠岸后再乘艇回船了。"))

/obj/structure/ship_wheel/proc/stop_sailing()
	target_island = null
	sailing_speed = 0
	sailing_direction = 0

/obj/structure/ship_wheel/proc/dock_at(datum/voyager_island/island)
	if(berth || changing_berth || !can_return(island) || distance_to(island) > dock_range)
		return
	changing_berth = TRUE
	nav_revision++
	stop_sailing()
	var/datum/voyager_berth/arrival = new
	if(arrival.connect(ship, boat_point, island) && !QDELETED(src))
		berth = arrival
		nav_x = island.nav_x
		nav_y = island.nav_y
		announce_aboard("已在[island.island_name]靠岸。可从船上的接驳点乘小艇登岛。")
	else
		qdel(arrival)
		if(QDELETED(src))
			return
		log_world("无法在 [island.island_id] 放下接驳艇。")
		announce_aboard("无法在[island.island_name]安全放艇，船已停下。可重新选择该岛或驶往别处。")
	changing_berth = FALSE

/obj/structure/ship_wheel/proc/course_to(datum/voyager_island/island)
	var/direction = 0
	if(island.nav_x != nav_x)
		direction |= island.nav_x > nav_x ? EAST : WEST
	if(island.nav_y != nav_y)
		direction |= island.nav_y > nav_y ? NORTH : SOUTH
	return direction

/obj/structure/ship_wheel/proc/advance_ship()
	var/step_size = sailing_speed * max_speed / 100
	var/old_x = nav_x
	var/old_y = nav_y
	if(target_island)
		// 两轴各自在到达目标坐标时停止，避免斜向接近时反复掉头。
		nav_x += clamp(target_island.nav_x - nav_x, -step_size, step_size)
		nav_y += clamp(target_island.nav_y - nav_y, -step_size, step_size)
		sailing_direction = course_to(target_island)
	else
		if(sailing_direction & NORTH)
			nav_y += step_size
		if(sailing_direction & SOUTH)
			nav_y -= step_size
		if(sailing_direction & EAST)
			nav_x += step_size
		if(sailing_direction & WEST)
			nav_x -= step_size
	nav_x = clamp(nav_x, -nav_limit, nav_limit)
	nav_y = clamp(nav_y, -nav_limit, nav_limit)
	if(last_island && !cleared_island && distance_to(last_island) >= redock_distance)
		cleared_island = TRUE
	if(target_island)
		dock_at(target_island)
		return
	if(old_x == nav_x && old_y == nav_y)
		stop_sailing()
		nav_revision++
		announce_aboard("已驶至海图边界，船已停下。")
		return
	var/datum/voyager_island/nearest
	var/nearest_distance = dock_range
	for(var/datum/voyager_island/island as anything in GLOB.voyager_islands)
		var/distance = distance_to(island)
		if(distance <= nearest_distance && can_return(island))
			nearest = island
			nearest_distance = distance
	if(nearest)
		dock_at(nearest)

/obj/structure/ship_wheel/process()
	if(changing_berth)
		return
	if(!berth && sailing_speed && (sailing_direction || target_island))
		advance_ship()
	update_charts()
	if(!length(helmsmen) && !(sailing_speed && (sailing_direction || target_island)))
		return PROCESS_KILL

/obj/structure/ship_wheel/proc/set_course(mob/user, command, value)
	switch(command)
		if("turn")
			if(!istext(value))
				return
			var/new_dir = text2num(value)
			if(!(new_dir in GLOB.alldirs))
				return
			target_island = null
			sailing_direction = new_dir
			if(!sailing_speed)
				sailing_speed = 50
			announce_aboard("船头转向[get_direction_display(sailing_direction)]。")
		if("stop")
			stop_sailing()
			announce_aboard("收帆停船。")
		if("speed")
			if(value != "10" && value != "-10")
				return
			sailing_speed = clamp(sailing_speed + text2num(value), 0, 100)
			if(!sailing_speed)
				stop_sailing()
		if("navigate")
			var/datum/voyager_island/destination
			for(var/datum/voyager_island/island as anything in GLOB.voyager_islands)
				if("[island.island_id]" == value)
					destination = island
					break
			if(!destination)
				return
			if(!can_return(destination))
				to_chat(user, span_warning("[return_warning(destination)]。"))
				return
			target_island = destination
			sailing_direction = course_to(destination)
			if(!sailing_speed)
				sailing_speed = 50
			announce_aboard("已设定航线，正驶向[destination.island_name]。")
		else
			return
	nav_revision++
	START_PROCESSING(SSobj, src)

/obj/structure/ship_wheel/Topic(href, list/href_list)
	if(..())
		return
	var/mob/user = usr
	if(href_list["close"])
		if(user?.machine == src)
			user.unset_machine()
		return
	if(!at_helm(user) || changing_berth || QDELETED(ship) || QDELETED(boat_point))
		return
	if(href_list["revision"] == "[nav_revision]")
		if(href_list["command"] == "depart")
			depart(user)
		else if(!berth)
			set_course(user, href_list["command"], href_list["value"])
	else
		to_chat(user, span_warning("舵令已有变化，请按新海图重新操作。"))
	if(!QDELETED(src))
		update_charts()

/obj/structure/ship_wheel/examine(mob/user)
	. = ..()
	if(!ship || !boat_point)
		. += span_warning("舵轮尚未连上主船。")
	else if(berth)
		. += span_info("主船停靠在[berth.island.island_name]。")
	else
		. += span_info("海图坐标（[round(nav_x)]，[round(nav_y)]）。[sailing_direction ? "正往[get_direction_display(sailing_direction)]航行，航速 [sailing_speed]%。" : "船已停下。"]")
