#define XINYI_FIREWORK_RANGE 40
#define XINYI_ASCENT_TIME (1.5 SECONDS)
#define XINYI_BLOOM_TIME (3 SECONDS)
#define XINYI_SHOT_INTERVAL (2 SECONDS)

// 原单筒礼花的物品、配装、商单和配方路径均保留给四发盒。
/obj/item/xinyi_firework
	name = "信义礼花·迎喜（4发）"
	desc = "朱红的方盒上，金云托着一枚信义方印。风郡北部的信义人过节时，总要等到入夜才放礼花。家中有人远行的，便在门前点上一盒，盼那人也能望见满天金雨，知道家里一切平安。"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firework.dmi'
	icon_state = "firework_4"
	item_state = "firework_4"
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = ITEM_SLOT_HIP
	grid_width = 32
	grid_height = 32
	dropshrink = 0.8
	throwforce = 0
	var/tubes_per_row = 2

/obj/item/xinyi_firework/nine
	name = "信义礼花·锦绣（9发）"
	icon_state = "firework_9"
	item_state = "firework_9"
	tubes_per_row = 3

/obj/item/xinyi_firework/sixteen
	name = "信义礼花·满堂彩（16发）"
	icon_state = "firework_16"
	item_state = "firework_16"
	tubes_per_row = 4

/obj/item/xinyi_firework/twentyfive
	name = "信义礼花·万家灯火（25发）"
	icon_state = "firework_25"
	item_state = "firework_25"
	tubes_per_row = 5

/obj/item/xinyi_firework/getonmobprop(tag)
	. = ..()
	if(tag == "gen")
		.["shrink"] = 0.5

/obj/item/xinyi_firework/examine(mob/user)
	. = ..()
	. += span_notice("盒里排着[tubes_per_row]行礼花，每行[tubes_per_row]筒。放在露天平地上，用打火石或燃着的火把点燃。三秒后第一发升空，此后每两秒一发。")
	. += span_warning("引线一着就不能再搬动，记得退开两步，免得震耳。开响后若有东西遮住筒口，剩下的礼花就都废了。")

/obj/item/xinyi_firework/spark_act()
	return fire_act()

// 天窗虽能透光，仍会挡住礼花。点火和每次出筒都要检查地面与上方遮挡。
/proc/xinyi_can_launch(atom/tube)
	if(!isfloorturf(tube.loc) || tube.ontable())
		return FALSE
	var/turf/ground = tube.loc
	return ground.get_ceiling_status() == CEILING_SKY_VISIBLE

/obj/item/xinyi_firework/fire_act(added, maxstacks)
	if(ismob(loc))
		to_chat(loc, span_warning("得先把礼花盒放在露天的平地上。"))
		return FALSE
	if(!isturf(loc) || throwing)
		return FALSE
	if(!xinyi_can_launch(src))
		visible_message(span_warning("礼花盒要放稳在地上，筒口上方也得空出来。"))
		return FALSE
	new /obj/effect/xinyi_firework(loc, src)
	return TRUE

// 原件只保留到首发，之后由固定的盒子逐次调度下一发。
/obj/effect/xinyi_firework
	name = "点燃的信义礼花"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firework.dmi'
	icon_state = "firework_4_lit"
	layer = OBJ_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	light_outer_range = 1.5
	light_power = 0.7
	light_color = LIGHT_COLOR_FIRE
	var/tubes_per_row
	var/fired = 0
	var/list/remaining_shapes
	var/last_shape

/obj/effect/xinyi_firework/Initialize(mapload, obj/item/xinyi_firework/box)
	. = ..()
	if(!box)
		return INITIALIZE_HINT_QDEL
	tubes_per_row = box.tubes_per_row
	icon_state = "[initial(box.icon_state)]_lit"
	box.forceMove(src)
	visible_message(span_notice("信义礼花的引线迸出几粒火星，嘶嘶地短了下去。"))
	playsound(src, 'modular_z121/sound/xinyi_firecrackers/fuse.ogg', 45, FALSE, -3, ignore_walls = FALSE)
	addtimer(CALLBACK(src, PROC_REF(launch), loc), 3 SECONDS)

/obj/effect/xinyi_firework/proc/next_shape()
	var/static/list/shapes = list("bloom", "willow", "rings", "meteor", "plum", "butterfly", "star", "heart")
	if(!length(remaining_shapes))
		remaining_shapes = shuffle(shapes)
		var/end = length(remaining_shapes)
		if(remaining_shapes[end] == last_shape)
			remaining_shapes.Swap(end, rand(1, end - 1))
	last_shape = pop(remaining_shapes)
	return last_shape

/obj/effect/xinyi_firework/proc/launch(turf/site)
	if(!site)
		qdel(src)
		return
	var/obj/item/xinyi_firework/box = locate() in contents
	if(!fired && !box)
		qdel(src)
		return
	if(loc != site || !xinyi_can_launch(src))
		if(!fired)
			visible_message(span_warning("礼花没能升空，引线熄灭了。"))
			box.forceMove(site)
			qdel(src)
		else
			visible_message(span_warning("礼花的筒口被挡住了，盒里剩下的礼花全都哑了。"))
			finish(1 SECONDS)
		return
	if(!fired)
		qdel(box)
		xinyi_brief_ringing(site, "礼花出筒的一声闷响震得我耳朵嗡嗡作响。", merge_fireworks = TRUE)
		set_light(1.5, 0.3, 0.5)

	// 与贴图逐筒熏黑的次序一致，从左上向右下。各行依次为首列横坐标、列距、行距。
	var/static/list/muzzles = list(list(-4, 7, 5), list(-6, 6, 4), list(-8, 5, 3), list(-10, 5, 3))
	var/list/layout = muzzles[tubes_per_row - 1]
	var/muzzle_x = layout[1] + (fired % tubes_per_row) * layout[2]
	var/muzzle_y = (tubes_per_row - 1 - round(fired / tubes_per_row)) * layout[3]
	fired++
	var/total = tubes_per_row * tubes_per_row
	icon_state = "firework_[total]_[fired]"
	new /obj/effect/temp_visual/xinyi_firework_flash(site, muzzle_x, muzzle_y)
	new /datum/xinyi_firework_shot(site, next_shape(), muzzle_x, muzzle_y)
	if(fired < total)
		addtimer(CALLBACK(src, PROC_REF(launch), site), XINYI_SHOT_INTERVAL)
	else
		finish(XINYI_ASCENT_TIME + XINYI_BLOOM_TIME)

/obj/effect/xinyi_firework/proc/finish(lifetime)
	var/total = tubes_per_row * tubes_per_row
	name = "熏黑的礼花盒"
	icon_state = "firework_[total]_[total]"
	animate(src, alpha = 0, time = 1 SECONDS, delay = lifetime - 1 SECONDS)
	QDEL_IN(src, lifetime)

/obj/effect/temp_visual/xinyi_firework_flash
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firework.dmi'
	icon_state = "firework_launch"
	duration = 0.5 SECONDS
	randomdir = FALSE
	light_outer_range = 2.5
	light_power = 1
	light_color = LIGHT_COLOR_FIRE

/obj/effect/temp_visual/xinyi_firework_flash/Initialize(mapload, muzzle_x, muzzle_y)
	. = ..()
	pixel_x = muzzle_x
	pixel_y = muzzle_y
	flick("firework_launch", src)
	for(var/i in -1 to 1)
		var/obj/effect/temp_visual/small_smoke/puff = new(loc)
		puff.pixel_x = muzzle_x
		puff.pixel_y = muzzle_y
		puff.alpha = 165
		puff.color = "#D4CDCB"
		animate(puff, pixel_x = muzzle_x + i * 12, pixel_y = muzzle_y + rand(15, 27), alpha = 0, time = XINYI_ASCENT_TIME)
		QDEL_IN(puff, XINYI_ASCENT_TIME)

// 空中的每发独立计时。礼花盒中途熄灭或下一发出筒都不影响已有的拖尾与余辉。
/datum/xinyi_firework_shot
	var/turf/site
	var/shape
	var/list/projections = list()

/datum/xinyi_firework_shot/New(turf/origin, pattern, muzzle_x, muzzle_y)
	. = ..()
	site = origin
	shape = pattern
	show_phase(TRUE, 'modular_z121/sound/xinyi_firecrackers/firework_launch.ogg', 70, muzzle_x, muzzle_y)
	addtimer(CALLBACK(src, PROC_REF(bloom)), XINYI_ASCENT_TIME)

/datum/xinyi_firework_shot/proc/bloom()
	// 此时盒子可能已消失。让计时器持有本发，保证余辉结束时仍能逐一移除观众的画面。
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), XINYI_BLOOM_TIME)
	show_phase(FALSE, 'modular_z121/sound/xinyi_firecrackers/firework_bloom.ogg', 85)

/datum/xinyi_firework_shot/Destroy()
	QDEL_LIST_ASSOC_VAL(projections)
	site = null
	return ..()

// playsound 返回同层范围内的客户端角色，含听不见声音的角色。绽放时重新选取观众，复用近景已定好的花心。
/datum/xinyi_firework_shot/proc/show_phase(ascending, clip, volume, muzzle_x, muzzle_y)
	var/list/nearby = playsound(site, clip, volume, FALSE, XINYI_FIREWORK_RANGE - SOUND_RANGE, travel = SOUND_TRAVEL_CARRYING, floor_volume = SOUND_FLOOR_NEVER)
	for(var/mob/viewer in nearby)
		if(!xinyi_can_watch(viewer, site))
			continue
		var/nearby_view = xinyi_can_frame_launch(viewer, site)
		if(ascending && !nearby_view)
			continue
		var/atom/movable/screen/xinyi_firework/display = projections[viewer]
		if(!QDELETED(display) && display.recipient != viewer.client)
			qdel(display)
		if(QDELETED(display))
			display = new
			projections[viewer] = display
			display.attach(viewer, site, shape, muzzle_x, muzzle_y)
		display.ascending = ascending
		display.ends_at = world.time + XINYI_BLOOM_TIME + (ascending ? XINYI_ASCENT_TIME : 0)
		display.position_for(viewer, nearby_view)
		viewer.client.screen |= display
		flick(ascending ? "ascent" : shape, display)

/proc/xinyi_can_watch(mob/viewer, turf/site)
	if(!site || !viewer?.client || viewer.client.eye != viewer || !isturf(viewer.loc))
		return FALSE
	if(viewer.z != site.z || get_dist(viewer, site) > XINYI_FIREWORK_RANGE || is_blind(viewer))
		return FALSE
	if(!isobserver(viewer) && (!isliving(viewer) || viewer.stat != CONSCIOUS))
		return FALSE
	var/turf/ground = viewer.loc
	return ground.get_ceiling_status() == CEILING_SKY_VISIBLE

// 近景需要同时容纳发射格、拖尾和至少一朵完整的花。
/proc/xinyi_can_frame_launch(mob/viewer, turf/site)
	var/list/bounds = view_to_pixels(viewer.client.view)
	var/px = (site.x - viewer.x) * ICON_SIZE_X - viewer.client.pixel_x
	var/py = (site.y - viewer.y) * ICON_SIZE_Y - viewer.client.pixel_y
	if(abs(px) + 80 > bounds[1] / 2 || py + 176 > bounds[2] / 2 || py - 16 < -bounds[2] / 2)
		return FALSE
	return isobserver(viewer) || z121_visible_in_view(viewer, site, viewer.client.view)

// 每发为每名观众保留一个独立画面。位于照明之上、失明遮罩与界面之下，不拦截鼠标。
/atom/movable/screen/xinyi_firework
	name = "信义礼花"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_sky.dmi'
	icon_state = "blank"
	screen_loc = "CENTER-2,CENTER"
	plane = ABOVE_LIGHTING_PLANE
	layer = ABOVE_LIGHTING_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = RESET_COLOR | RESET_TRANSFORM | RESET_ALPHA
	var/turf/site
	var/client/recipient
	var/muzzle_x
	var/muzzle_y
	var/ascending
	var/ends_at
	var/near_view
	var/offset_x
	var/offset_y
	var/center_x
	var/center_y
	var/radius
	var/shape_radius = 70
	var/tail_length = 0

/atom/movable/screen/xinyi_firework/proc/attach(mob/viewer, turf/origin, shape, source_x, source_y)
	site = origin
	recipient = viewer.client
	muzzle_x = source_x
	muzzle_y = source_y
	// 按动画外缘估算占位。金雨、垂柳和流星的余辉还会从花心下垂。
	switch(shape)
		if("bloom", "willow", "meteor")
			tail_length = 32
		if("butterfly", "plum")
			shape_radius = 60
	RegisterSignal(viewer, list(COMSIG_MOVABLE_MOVED, COMSIG_MOB_UPDATE_SIGHT), PROC_REF(on_view_change))
	RegisterSignal(viewer, COMSIG_MOB_LOGOUT, PROC_REF(on_leave))

/atom/movable/screen/xinyi_firework/proc/on_view_change(mob/viewer)
	SIGNAL_HANDLER
	if(!xinyi_can_watch(viewer, site) || viewer.client != recipient)
		qdel(src)
		return
	var/nearby_view = xinyi_can_frame_launch(viewer, site)
	if(ascending && !nearby_view)
		qdel(src)
		return
	position_for(viewer, nearby_view)

/atom/movable/screen/xinyi_firework/proc/on_leave()
	SIGNAL_HANDLER
	qdel(src)

// 升空和绽放共用花心。观众移动时保持相对偏移，只有远近景切换或拖尾将越出视野时重新选位。
/atom/movable/screen/xinyi_firework/proc/position_for(mob/viewer, nearby_view)
	var/dx = site.x - viewer.x
	var/dy = site.y - viewer.y
	var/list/bounds = view_to_pixels(recipient.view)
	var/distance = max(1, get_dist(viewer, site))
	var/scale = nearby_view ? 1 : 0.75 - 0.4 * distance / XINYI_FIREWORK_RANGE
	var/limit_x = max(0, round(bounds[1] / 2 - 76 * scale))
	var/limit_y = max(0, round(bounds[2] / 2 - 76 * scale))
	radius = round(shape_radius * scale)
	var/base_x
	var/base_y
	var/min_y
	var/max_y
	if(nearby_view)
		base_x = dx * ICON_SIZE_X - recipient.pixel_x + muzzle_x
		base_y = dy * ICON_SIZE_Y - recipient.pixel_y + muzzle_y
		min_y = min(limit_y, max(base_y + 75, -limit_y + tail_length))
		max_y = min(limit_y, base_y + 165)
	else
		// 远景围绕发射方向在上方展开，只按距离缩放。
		base_x = round(dx / distance * max(0, limit_x - 48))
		base_y = max(-limit_y, limit_y - 48 + round(dy / distance * 16))
		min_y = max(-limit_y, base_y - 48)
		max_y = min(limit_y, base_y + 48)
	var/min_x = max(-limit_x, base_x - 120)
	var/max_x = min(limit_x, base_x + 120)
	var/target_x = base_x + offset_x
	var/target_y = base_y + offset_y
	var/outside = target_x < min_x || target_x > max_x || target_y < min_y || target_y > max_y
	if(isnull(offset_x) || near_view != nearby_view || (ascending && outside))
		near_view = nearby_view
		choose_position(min_x, max_x, min_y, max_y)
		offset_x = center_x - base_x
		offset_y = center_y - base_y
	else
		center_x = clamp(target_x, min_x, max_x)
		center_y = clamp(target_y, min_y, max_y)
	if(ascending)
		// 160×192 贴图以中心为原点，筒口与花心的纵坐标为 -73 和 16。
		// 仅剪切和拉伸拖尾，使两端同时对准实际筒口和预选花心。
		var/skew = (center_x - base_x) / 89
		var/stretch = (center_y - base_y) / 89
		transform = matrix(1, skew, 0, 0, stretch, 0)
		pixel_x = round(base_x + 73 * skew, 1)
		pixel_y = round(base_y - 80 + 73 * stretch, 1)
	else
		transform = nearby_view ? null : matrix().Scale(scale)
		pixel_x = center_x
		pixel_y = round(center_y - 80 - 16 * scale, 1)

// 同一客户端上尚在升空或届时仍有余辉的花朵都占位。随机探查后再看四角，挤不下就取净距最大处。
/atom/movable/screen/xinyi_firework/proc/choose_position(left, right, bottom, top)
	var/list/occupied = list()
	var/bloom_at = ends_at - XINYI_BLOOM_TIME
	for(var/atom/movable/screen/xinyi_firework/other in recipient.screen)
		if(other != src && other.ends_at > bloom_at)
			occupied += other
	var/best = -INFINITY
	for(var/i in 1 to 16)
		var/x_try = i <= 12 ? rand(left, right) : (i % 2 ? left : right)
		var/y_try = i <= 12 ? rand(bottom, top) : (i <= 14 ? bottom : top)
		var/clearance = INFINITY
		for(var/atom/movable/screen/xinyi_firework/other as anything in occupied)
			var/gap_x = x_try - other.center_x
			var/gap_y = y_try - other.center_y
			// 垂落方向才需加上尾迹长度，远景按原比例折算。
			var/tail = gap_y > 0 ? tail_length * radius / shape_radius : other.tail_length * other.radius / other.shape_radius
			gap_y = max(0, abs(gap_y) - tail)
			clearance = min(clearance, sqrt(gap_x * gap_x + gap_y * gap_y) - radius - other.radius)
		if(clearance > best)
			best = clearance
			center_x = x_try
			center_y = y_try
			if(best >= 0)
				break

/atom/movable/screen/xinyi_firework/Destroy()
	if(recipient)
		recipient.screen -= src
	recipient = null
	site = null
	return ..()

/datum/loadout_item/z121_xinyi_firework
	name = /obj/item/xinyi_firework::name
	path = /obj/item/xinyi_firework
	triumph_cost = 0

/datum/loadout_item/z121_xinyi_firework/nine
	name = /obj/item/xinyi_firework/nine::name
	path = /obj/item/xinyi_firework/nine
	triumph_cost = 1

/datum/loadout_item/z121_xinyi_firework/sixteen
	name = /obj/item/xinyi_firework/sixteen::name
	path = /obj/item/xinyi_firework/sixteen
	triumph_cost = 2

/datum/loadout_item/z121_xinyi_firework/twentyfive
	name = /obj/item/xinyi_firework/twentyfive::name
	path = /obj/item/xinyi_firework/twentyfive
	triumph_cost = 3

/datum/supply_pack/rogue/games/z121_xinyi_firework
	name = /obj/item/xinyi_firework::name
	cost = 20
	contains = list(/obj/item/xinyi_firework)

/datum/supply_pack/rogue/games/z121_xinyi_firework/nine
	name = /obj/item/xinyi_firework/nine::name
	cost = 40
	contains = list(/obj/item/xinyi_firework/nine)

/datum/supply_pack/rogue/games/z121_xinyi_firework/sixteen
	name = /obj/item/xinyi_firework/sixteen::name
	cost = 70
	contains = list(/obj/item/xinyi_firework/sixteen)

/datum/supply_pack/rogue/games/z121_xinyi_firework/twentyfive
	name = /obj/item/xinyi_firework/twentyfive::name
	cost = 100
	contains = list(/obj/item/xinyi_firework/twentyfive)

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firework
	name = /obj/item/xinyi_firework::name
	result = /obj/item/xinyi_firework
	reqs = list(/obj/item/alch/firedust = 2, /obj/item/natural/cloth = 1)
	craftdiff = 0

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firework/nine
	name = /obj/item/xinyi_firework/nine::name
	result = /obj/item/xinyi_firework/nine
	reqs = list(/obj/item/alch/firedust = 3, /obj/item/natural/cloth = 2)

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firework/sixteen
	name = /obj/item/xinyi_firework/sixteen::name
	result = /obj/item/xinyi_firework/sixteen
	reqs = list(/obj/item/alch/firedust = 5, /obj/item/natural/cloth = 3)

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firework/twentyfive
	name = /obj/item/xinyi_firework/twentyfive::name
	result = /obj/item/xinyi_firework/twentyfive
	reqs = list(/obj/item/alch/firedust = 7, /obj/item/natural/cloth = 4)

#undef XINYI_FIREWORK_RANGE
#undef XINYI_ASCENT_TIME
#undef XINYI_BLOOM_TIME
#undef XINYI_SHOT_INTERVAL
