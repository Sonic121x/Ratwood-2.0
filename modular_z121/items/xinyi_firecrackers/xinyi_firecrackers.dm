/obj/item/xinyi_firecrackers
	name = "信义鞭炮"
	desc = "一挂朱红纸筒，筒口描金，绳头系着一枚方印。在风郡北部的信义，迎亲的队伍一到门前，便要放上一挂。当地人说，响声能赶走邪祟，满地的红纸能留住喜气。"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firecrackers.dmi'
	icon_state = "firecrackers"
	item_state = "firecrackers"
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = ITEM_SLOT_HIP
	grid_width = 32
	grid_height = 32
	dropshrink = 0.8
	throwforce = 0
	throw_range = 6
	throw_speed = 1
	var/fuse_lit = FALSE

/obj/item/xinyi_firecrackers/getonmobprop(tag)
	. = ..()
	if(tag == "gen")
		.["shrink"] = 0.5
		.["sy"] = -6
		.["ny"] = -6
		.["wy"] = -6
		.["ey"] = -6

/obj/item/xinyi_firecrackers/examine(mob/user)
	. = ..()
	if(fuse_lit)
		. += span_danger("引线已经点着了，快撒手！")
	else
		. += span_notice("用打火石或燃着的火把点燃引线。三秒后就会炸响，记得及时放下或扔出去。")

/obj/item/xinyi_firecrackers/pickup(mob/user)
	. = ..()
	if(fuse_lit)
		to_chat(user, span_danger("我手里的鞭炮已经点着了！"))

/obj/item/xinyi_firecrackers/spark_act()
	return fire_act()

// 只点引线，不让普通物品着火逻辑在拾取时扑灭引线或额外烫伤角色。
/obj/item/xinyi_firecrackers/fire_act(added, maxstacks)
	if(fuse_lit)
		return
	fuse_lit = TRUE
	addtimer(CALLBACK(src, PROC_REF(first_pop)), 3 SECONDS)
	icon_state = "firecrackers_lit"
	item_state = icon_state
	update_icon()
	set_light(1.5, 0.3, 0.7, l_color = LIGHT_COLOR_FIRE)
	playsound(src, 'modular_z121/sound/xinyi_firecrackers/fuse.ogg', 45, FALSE, -3, ignore_walls = FALSE)
	visible_message(span_warning("[src]的引线嘶嘶作响，迸出一簇火星！"))
	return TRUE

// 保留空手接取，绕开普通投掷命中的特质伤害和格挡火花。
/obj/item/xinyi_firecrackers/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	if(!isliving(hit_atom))
		return ..()
	if(!iscarbon(hit_atom) || !isturf(loc))
		return
	var/mob/living/carbon/catcher = hit_atom
	if(!catcher.can_catch_item())
		return
	attack_hand(catcher)
	if(catcher.get_active_held_item() == src)
		catcher.visible_message(span_notice("[catcher]接住了[src]！"), span_notice("我接住了[src]！"))
		catcher.throw_mode_off()
		return TRUE

/obj/item/xinyi_firecrackers/proc/first_pop()
	var/turf/center = get_turf(src)
	if(!center)
		qdel(src)
		return
	// 换手、投出和装进背包都不重置引线。只烫到首响时真正握着它的那只手。
	if(iscarbon(loc))
		var/mob/living/carbon/carrier = loc
		var/obj/item/bodypart/arm = carrier.get_holding_bodypart_of_item(src)
		if(arm)
			carrier.apply_damage(2, BURN, arm)
			to_chat(carrier, span_danger("啪！鞭炮在我手里炸开，烫得我一松手！"))
	if(ismob(loc))
		var/mob/holder = loc
		if(holder.is_holding(src))
			holder.dropItemToGround(src, force = TRUE)
	xinyi_brief_ringing(center, "一声脆响震得我耳朵嗡嗡作响。")
	new /obj/effect/temp_visual/xinyi_firecrackers(center)
	qdel(src)

// 鞭炮首响与礼花出筒各触发一次，只播放耳鸣音效，不改变听力状态。
/proc/xinyi_brief_ringing(turf/center, message, merge_fireworks = FALSE)
	for(var/mob/living/listener in get_hearers_in_view(1, center, RECURSIVE_CONTENTS_CLIENT_MOBS))
		if(listener.stat == DEAD || listener.get_ear_protection() > 0 || !listener.can_hear())
			continue
		if(merge_fireworks)
			if(TIMER_COOLDOWN_RUNNING(listener, "z121_xinyi_firework_ringing"))
				continue
			TIMER_COOLDOWN_START(listener, "z121_xinyi_firework_ringing", 1 SECONDS)
		listener.playsound_local(null, 'modular_z121/sound/xinyi_firecrackers/ring.ogg', 30, FALSE)
		to_chat(listener, span_warning(message))

// 首响后只留下固定在地面的声光效果，不再判定伤害，也不能重新捡起。
/obj/effect/temp_visual/xinyi_firecrackers
	name = "噼啪作响的鞭炮"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firecrackers.dmi'
	icon_state = "firecrackers_floor"
	layer = OBJ_LAYER
	randomdir = FALSE
	duration = 10 SECONDS
	fade_time = 1 SECONDS
	var/stage = 1

/obj/effect/temp_visual/xinyi_firecrackers/Initialize(mapload)
	. = ..()
	// 每两秒重新按距离和墙体计算听众，走近或离开的玩家只听到相应的片段。
	var/static/list/clips = list(
		'modular_z121/sound/xinyi_firecrackers/burst1.ogg',
		'modular_z121/sound/xinyi_firecrackers/burst2.ogg',
		'modular_z121/sound/xinyi_firecrackers/burst3.ogg',
		'modular_z121/sound/xinyi_firecrackers/burst4.ogg',
		'modular_z121/sound/xinyi_firecrackers/burst5.ogg',
	)
	play_clip(clips[1], 1)
	for(var/i in 2 to length(clips))
		addtimer(CALLBACK(src, PROC_REF(play_clip), clips[i], i), (i - 1) * 2 SECONDS)

	// 按录音中的重响安排火光和烟团，偏移量从第一响开始，以十分之一秒计。
	var/static/list/accents = list(6, 12, 17, 26, 29, 37, 46, 50, 59, 63, 65, 72, 79, 86, 90, 98)
	burst()
	for(var/offset in accents)
		addtimer(CALLBACK(src, PROC_REF(burst)), offset)

/obj/effect/temp_visual/xinyi_firecrackers/proc/play_clip(clip, next_stage)
	stage = next_stage
	icon_state = stage == 1 ? initial(icon_state) : "firecrackers_floor_[stage]"
	playsound(src, clip, 85, FALSE, 9 - SOUND_RANGE, travel = SOUND_TRAVEL_CARRYING)

/obj/effect/temp_visual/xinyi_firecrackers/timed_out()
	icon_state = "firecrackers_spent"
	return ..()

/obj/effect/temp_visual/xinyi_firecrackers/proc/burst()
	// 每段剩余纸筒的右端沿绳向左上方移动。
	var/static/list/tip_x = list(7, 3, -1, -5, -9)
	var/static/list/tip_y = list(1, 2, 2, 3, 3)
	var/obj/effect/temp_visual/xinyi_firecracker_flash/flash = new(loc)
	flash.pixel_x = tip_x[stage] + rand(-1, 1)
	flash.pixel_y = tip_y[stage]
	flick("firecrackers_burst", flash)
	var/obj/effect/temp_visual/small_smoke/halfsecond/smoke = new(loc)
	smoke.color = "#B2C1CF"
	smoke.alpha = 160
	smoke.pixel_x = flash.pixel_x
	smoke.pixel_y = flash.pixel_y
	animate(smoke, pixel_x = smoke.pixel_x + rand(-5, 5), pixel_y = smoke.pixel_y + 15, alpha = 0, time = smoke.duration)

/obj/effect/temp_visual/xinyi_firecracker_flash
	name = "鞭炮火花"
	icon = 'modular_z121/items/xinyi_firecrackers/xinyi_firecrackers.dmi'
	icon_state = "firecrackers_burst"
	randomdir = FALSE
	duration = 0.5 SECONDS
	light_outer_range = 1.5
	light_power = 0.8
	light_color = LIGHT_COLOR_FIRE

/datum/loadout_item/z121_xinyi_firecrackers
	name = "信义鞭炮"
	path = /obj/item/xinyi_firecrackers

/datum/supply_pack/rogue/games/z121_xinyi_firecrackers
	name = "信义鞭炮"
	cost = 10
	contains = list(/obj/item/xinyi_firecrackers)

/datum/crafting_recipe/roguetown/survival/z121_xinyi_firecrackers
	name = "信义鞭炮"
	result = /obj/item/xinyi_firecrackers
	reqs = list(/obj/item/alch/firedust = 1, /obj/item/natural/cloth = 1)
	craftdiff = 0
