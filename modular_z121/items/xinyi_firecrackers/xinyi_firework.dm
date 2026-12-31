#define XINYI_FIREWORK_RANGE 40
#define XINYI_ASCENT_TIME (1.5 SECONDS)
#define XINYI_BLOOM_TIME (3 SECONDS)

/obj/item/xinyi_firework
	name = "信义礼花"
	desc = "朱红筒身上，几朵金云托着一枚信义方印。风郡北部的信义人过节时，总要等到入夜才放礼花。家中有人远行的，便朝他离去的方向放上一筒，盼那人也能望见满天金雨，知道家里一切平安。"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firework.dmi'
	icon_state = "firework"
	item_state = "firework"
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = ITEM_SLOT_HIP
	grid_width = 32
	grid_height = 32
	dropshrink = 0.8
	throwforce = 0

/obj/item/xinyi_firework/getonmobprop(tag)
	. = ..()
	if(tag == "gen")
		.["shrink"] = 0.5

/obj/item/xinyi_firework/examine(mob/user)
	. = ..()
	. += span_notice("把礼花筒放在露天的平地上，用打火石或燃着的火把点燃。引线一着就不能再搬动，三秒后礼花升空。退开两步，免得震耳。")

/obj/item/xinyi_firework/spark_act()
	return fire_act()

// 天窗虽能透光，仍会挡住礼花。地面和筒口的条件在点火、出筒时各查一次。
/proc/xinyi_can_launch(atom/tube)
	if(!isfloorturf(tube.loc) || tube.ontable())
		return FALSE
	var/turf/ground = tube.loc
	return ground.get_ceiling_status() == CEILING_SKY_VISIBLE

/obj/item/xinyi_firework/fire_act(added, maxstacks)
	if(ismob(loc))
		to_chat(loc, span_warning("得先把礼花筒放在露天的平地上。"))
		return FALSE
	if(!isturf(loc) || throwing)
		return FALSE
	if(!xinyi_can_launch(src))
		visible_message(span_warning("礼花筒要放稳在地上，筒口上方也得空出来。"))
		return FALSE
	new /obj/effect/xinyi_firework(loc, src)
	return TRUE

// 点燃期间将原件收在固定筒内，避免通过拖拽、收纳或投掷移动引线。
/obj/effect/xinyi_firework
	name = "点燃的信义礼花"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firework.dmi'
	icon_state = "firework_lit"
	layer = OBJ_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	light_outer_range = 1.5
	light_power = 0.7
	light_color = LIGHT_COLOR_FIRE
	var/list/projections = list()

/obj/effect/xinyi_firework/Initialize(mapload, obj/item/xinyi_firework/tube)
	. = ..()
	if(!tube)
		return INITIALIZE_HINT_QDEL
	tube.forceMove(src)
	visible_message(span_notice("信义礼花的引线迸出几粒火星，嘶嘶地短了下去。"))
	playsound(src, 'modular_z121/sound/xinyi_firecrackers/fuse.ogg', 45, FALSE, -3, ignore_walls = FALSE)
	addtimer(CALLBACK(src, PROC_REF(launch), loc), 3 SECONDS)

/obj/effect/xinyi_firework/proc/launch(turf/site)
	var/obj/item/xinyi_firework/tube = locate() in contents
	if(!tube || !site)
		qdel(src)
		return
	if(loc != site || !xinyi_can_launch(src))
		visible_message(span_warning("礼花筒没能发射，引线熄灭了。"))
		tube.forceMove(site)
		qdel(src)
		return
	qdel(tube)
	name = "熏黑的礼花筒"
	icon_state = "firework_spent"
	flick("firework_launch", src)
	set_light(2.5, 0.6, 1, l_color = LIGHT_COLOR_FIRE)
	for(var/i in -1 to 1)
		var/obj/effect/temp_visual/small_smoke/puff = new(site)
		puff.pixel_y = 7
		puff.alpha = 165
		puff.color = "#D4CDCB"
		animate(puff, pixel_x = i * 12, pixel_y = rand(22, 34), alpha = 0, time = 1.5 SECONDS)
		QDEL_IN(puff, 1.5 SECONDS)
	xinyi_brief_ringing(site, "礼花出筒的一声闷响震得我耳朵嗡嗡作响。")
	show_phase("ascent", 'modular_z121/sound/xinyi_firecrackers/firework_launch.ogg', 70)
	addtimer(CALLBACK(src, PROC_REF(bloom)), XINYI_ASCENT_TIME)

/obj/effect/xinyi_firework/proc/bloom()
	// 筒口保留一点余光，避免夜间在升空与绽放之间突然失去发射点的视野。
	set_light(1.5, 0.3, 0.5)
	show_phase("bloom", 'modular_z121/sound/xinyi_firecrackers/firework_bloom.ogg', 85)
	animate(src, alpha = 0, time = 1 SECONDS, delay = XINYI_BLOOM_TIME - 1 SECONDS)
	QDEL_IN(src, XINYI_BLOOM_TIME)

/obj/effect/xinyi_firework/Destroy()
	QDEL_LIST(projections)
	return ..()

// playsound 返回同层范围内的全部客户端角色，含听不见声音的角色。每次换阶段重新选取露天观众。
/obj/effect/xinyi_firework/proc/show_phase(state, clip, volume)
	QDEL_LIST(projections)
	var/list/nearby = playsound(src, clip, volume, FALSE, XINYI_FIREWORK_RANGE - SOUND_RANGE, travel = SOUND_TRAVEL_CARRYING, floor_volume = SOUND_FLOOR_NEVER)
	for(var/mob/viewer in nearby)
		if(!xinyi_can_watch(viewer, loc))
			continue
		// 远处只见空中绽放，避免拖尾从画面半空起飞。
		var/nearby_view = xinyi_can_frame_launch(viewer, loc)
		if(state == "ascent" && !nearby_view)
			continue
		var/atom/movable/screen/xinyi_firework/display = new
		projections += display
		display.show(viewer, loc, state, nearby_view)

/proc/xinyi_can_watch(mob/viewer, turf/site)
	if(!site || !viewer?.client || viewer.client.eye != viewer || !isturf(viewer.loc))
		return FALSE
	if(viewer.z != site.z || get_dist(viewer, site) > XINYI_FIREWORK_RANGE || is_blind(viewer))
		return FALSE
	if(!isobserver(viewer) && (!isliving(viewer) || viewer.stat != CONSCIOUS))
		return FALSE
	var/turf/ground = viewer.loc
	return ground.get_ceiling_status() == CEILING_SKY_VISIBLE

// 动画为 160×192，发射格在底排正中，花心在其上三格。
/proc/xinyi_can_frame_launch(mob/viewer, turf/site)
	var/list/bounds = view_to_pixels(viewer.client.view)
	var/px = (site.x - viewer.x) * ICON_SIZE_X - viewer.client.pixel_x
	var/py = (site.y - viewer.y) * ICON_SIZE_Y - viewer.client.pixel_y
	if(abs(px) + 80 > bounds[1] / 2 || py + 176 > bounds[2] / 2 || py - 16 < -bounds[2] / 2)
		return FALSE
	return isobserver(viewer) || z121_visible_in_view(viewer, site, viewer.client.view)

// 一名观众只持有一个动画。画在照明之上、失明遮罩与界面之下，不拦截鼠标。
/atom/movable/screen/xinyi_firework
	name = "信义礼花"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_sky.dmi'
	icon_state = "blank"
	plane = ABOVE_LIGHTING_PLANE
	layer = ABOVE_LIGHTING_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = RESET_COLOR | RESET_TRANSFORM | RESET_ALPHA
	var/turf/site
	var/client/recipient
	var/ascending

/atom/movable/screen/xinyi_firework/proc/show(mob/viewer, turf/origin, state, nearby_view)
	site = origin
	recipient = viewer.client
	ascending = state == "ascent"
	position_for(viewer, nearby_view)
	recipient.screen += src
	flick(state, src)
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

/atom/movable/screen/xinyi_firework/proc/position_for(mob/viewer, nearby_view)
	var/dx = site.x - viewer.x
	var/dy = site.y - viewer.y
	if(nearby_view)
		screen_loc = "CENTER-2,CENTER"
		pixel_x = dx * ICON_SIZE_X - recipient.pixel_x
		pixel_y = dy * ICON_SIZE_Y - recipient.pixel_y
		transform = null
		return
	// 远景朝发射点一侧偏移，缩放围绕图像中心进行，补偿北边缘空白。
	var/list/bounds = view_to_pixels(recipient.view)
	var/distance = max(1, get_dist(viewer, site))
	var/scale = 0.75 - 0.4 * distance / XINYI_FIREWORK_RANGE
	screen_loc = "CENTER-2,NORTH-5"
	transform = matrix().Scale(scale)
	pixel_x = round(dx / distance * max(0, bounds[1] / 2 - 80 * scale - 32))
	pixel_y = round(96 * (1 - scale) - 32 + dy / distance * 16)

/atom/movable/screen/xinyi_firework/Destroy()
	if(recipient)
		recipient.screen -= src
	recipient = null
	site = null
	return ..()

/datum/loadout_item/z121_xinyi_firework
	name = "信义礼花"
	path = /obj/item/xinyi_firework

/datum/supply_pack/rogue/games/z121_xinyi_firework
	name = "信义礼花"
	cost = 20
	contains = list(/obj/item/xinyi_firework)

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firework
	name = "信义礼花"
	result = /obj/item/xinyi_firework
	reqs = list(/obj/item/alch/firedust = 2, /obj/item/natural/cloth = 1)
	craftdiff = 0

#undef XINYI_FIREWORK_RANGE
#undef XINYI_ASCENT_TIME
#undef XINYI_BLOOM_TIME
