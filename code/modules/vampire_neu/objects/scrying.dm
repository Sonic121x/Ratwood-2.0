/obj/structure/vampire/scryingorb // Method of spying on the town
	name = "夜之眼"
	icon_state = "scrying"

/obj/structure/vampire/scryingorb/attack_hand(mob/living/carbon/human/user)
	if(user?.mind.has_antag_datum(/datum/antagonist/vampire/lord))
		user.visible_message("<font color='red'>[user]的双眼变成暗红色，正向[src]注入意识。</font>", "<font color='red'>我开始将意识注入捕食者之眼。</font>")
		if(do_after(user, 6 SECONDS, src))
			user.scry(can_reenter_corpse = 1, force_respawn = FALSE)
	else
		to_chat(user, span_warning("我没有使用它的力量！"))

/mob/dead/observer/rogue/arcaneeye
	sight = 0
	see_in_dark = 2
	invisibility = INVISIBILITY_OBSERVER
	see_invisible = SEE_INVISIBLE_OBSERVER

	misting = 0
	var/mob/living/carbon/human/vampirelord = null
	icon_state = "arcaneeye"
	draw_icon = FALSE
	hud_type = /datum/hud/eye

/mob/dead/observer/rogue/arcaneeye/proc/scry_tele()
	set category = "RoleUnique.Arcane Eye"
	set name = "传送"
	set desc= "传送至某处"
	set hidden = 0

	if(!isobserver(usr))
		to_chat(usr, span_warning("你并非奥术之眼！"))
		return
	var/list/filtered = list()
	for(var/V in GLOB.sortedAreas)
		var/area/A = V
		if(!A.hidden)
			filtered += A
	var/area/thearea  = input("选择要传送到的区域", "传送") as null|anything in filtered

	if(!thearea)
		return

	var/list/L = list()
	for(var/turf/T in get_area_turfs(thearea.type))
		L+=T

	if(!L || !L.len)
		to_chat(usr, span_warning("没有可用的区域。"))
		return

	usr.forceMove(pick(L))

/mob/dead/observer/rogue/arcaneeye/Initialize(mapload)
	. = ..()
	set_invisibility(GLOB.observer_default_invisibility)
	add_verb(src, list(
		/mob/dead/observer/rogue/arcaneeye/proc/scry_tele,
		/mob/dead/observer/rogue/arcaneeye/proc/cancel_scry,
		/mob/dead/observer/rogue/arcaneeye/proc/eye_down,
		/mob/dead/observer/rogue/arcaneeye/proc/eye_up,
		/mob/dead/observer/rogue/arcaneeye/proc/vampire_telepathy))
	name = "奥术之眼"
	grant_all_languages()

/mob/dead/observer/rogue/arcaneeye/proc/cancel_scry()
	set category = "RoleUnique.Arcane Eye"
	set name = "返回躯体"
	set desc= "返回躯体"

	if(vampirelord)
		vampirelord.ckey = ckey
		qdel(src)
	else
		to_chat(src, "我的躯体已被摧毁！我被困住了！")

/mob/dead/observer/rogue/arcaneeye/Crossed(mob/living/L)
	if(istype(L, /mob/living/carbon/human))
		var/mob/living/carbon/human/V = L
		var/holyskill = V.get_skill_level(/datum/skill/magic/holy)
		var/magicskill = V.get_skill_level(/datum/skill/magic/arcane)
		if(magicskill >= 2)
			to_chat(V, "<font color='red'>你周围的空气中隐隐笼罩着古老而异样的魔法。</font>")
			return
		if(holyskill >= 2)
			to_chat(V, "<font color='red'>你周围的空气中隐隐笼罩着古老而邪恶的魔法。</font>")
			return
		if(prob(20))
			to_chat(V, "<font color='red'>你感觉有人，或是什么东西，正在注视你。</font>")
			return

/mob/dead/observer/rogue/arcaneeye/proc/vampire_telepathy()
	set name = "心灵传讯"
	set category = "RoleUnique.Arcane Eye"

	var/msg = sanitize(input("发送一条消息。", "传讯") as text|null)
	if(!msg)
		return
	for(var/datum/mind/V in SSmapping.retainer.vampires)
		to_chat(V, span_boldnotice("来自[src.real_name]的消息：[msg]"))
	for(var/datum/mind/D in SSmapping.retainer.death_knights)
		to_chat(D, span_boldnotice("来自[src.real_name]的消息：[msg]"))
	for(var/mob/dead/observer/rogue/arcaneeye/A in GLOB.mob_list)
		to_chat(A, span_boldnotice("来自[src.real_name]的消息：[msg]"))

/mob/dead/observer/rogue/arcaneeye/proc/eye_up()
	set category = "RoleUnique.Arcane Eye"
	set name = "向上移动"

	if(zMove(UP, TRUE))
		to_chat(src, span_notice("我向上移动。"))

/mob/dead/observer/rogue/arcaneeye/proc/eye_down()
	set category = "RoleUnique.Arcane Eye"
	set name = "向下移动"

	if(zMove(DOWN, TRUE))
		to_chat(src, span_notice("我向下移动。"))

/mob/dead/observer/rogue/arcaneeye/Move(NewLoc, direct)
	if(world.time < next_gmove)
		return
	next_gmove = world.time + 3

	if(updatedir)
		setDir(direct)//only update dir if we actually need it, so overlays won't spin on base sprites that don't have directions of their own
	var/oldloc = loc

	if(NewLoc)
		forceMove(NewLoc)
	else
		forceMove(get_turf(src))  //Get out of closets and such as a ghost
		if((direct & NORTH) && y < world.maxy)
			y++
		else if((direct & SOUTH) && y > 1)
			y--
		if((direct & EAST) && x < world.maxx)
			x++
		else if((direct & WEST) && x > 1)
			x--

	Moved(oldloc, direct)

/mob/proc/scry(can_reenter_corpse = 1, force_respawn = FALSE, drawskip)
	stop_sound_channel(CHANNEL_HEARTBEAT) //Stop heartbeat sounds because You Are A Ghost Now
	var/mob/dead/observer/rogue/arcaneeye/eye = new(src)	// Transfer safety to observer spawning proc.
	SStgui.on_transfer(src, eye) // Transfer NanoUIs.
	eye.can_reenter_corpse = can_reenter_corpse
	eye.vampirelord = src
	eye.ghostize_time = world.time
	eye.key = key
	return eye

/mob/dead/observer/eye/arcane
	icon_state = "arcaneeye"
	see_in_dark = 2
	hud_type = /datum/hud/eye
	var/limited_scry = FALSE
	var/turf/scry_center_turf
	var/scry_range = 2
	var/list/scry_verbs = list(/mob/dead/observer/eye/arcane/proc/cancel_scry)

/mob/dead/observer/eye/arcane/Initialize(mapload)
	. = ..()
	if(length(scry_verbs))
		add_verb(src, scry_verbs)
	name = "奥术之眼"

/mob/dead/observer/eye/arcane/Move(NewLoc, direct)
	if(scry_center_turf && limited_scry)
		var/turf/destination = NewLoc ? get_turf(NewLoc) : get_step(src, direct)
		if(destination && get_dist(destination, scry_center_turf) > scry_range)
			to_chat(src, span_warning("异象的力量将你束缚在这片区域！"))
			return FALSE
	return ..()

/mob/dead/observer/eye/arcane/proc/cancel_scry()
	set category = "RoleUnique.Arcane Eye"
	set name = "结束窥视"
	set desc = "返回躯体"

	if(reenter_corpse())
		qdel(src)

/mob/dead/observer/eye/arcane/abyssor
	limited_scry = TRUE

/mob/dead/observer/eye/arcane/beach
	name = "深渊洪潮之眼"
	var/obj/structure/roguemachine/dream_pool/source_pool
	scry_verbs = list(/mob/dead/observer/eye/arcane/proc/cancel_scry)

/mob/dead/observer/eye/arcane/beach/Initialize(mapload)
	. = ..()
	add_verb(src, list(/mob/dead/observer/eye/arcane/beach/proc/unleash_inundation))

/mob/dead/observer/eye/arcane/beach/Move(NewLoc, direct)
	var/turf/destination = NewLoc ? get_turf(NewLoc) : get_step(src, direct)
	if(destination)
		var/area/current_area = get_area(destination)
		if(!istype(destination, /turf/open/water/ocean) && (!current_area || !istype(current_area, /area/rogue/outdoors/beach)))
			to_chat(src, span_warning("深渊梦泉将你的视野限制在海滩一带！"))
			return FALSE
	return ..()

/mob/dead/observer/eye/arcane/beach/proc/unleash_inundation()
	set category = "RoleUnique.Arcane Eye"
	set name = "掀起巨浪"
	set desc = "让巨浪拍向你当前注视的水域地格。"
	set hidden = 0

	if(!isobserver(usr))
		to_chat(usr, span_warning("你并非奥术之眼！"))
		return

	var/turf/target_turf = get_turf(src)
	if(!istype(target_turf, /turf/open/water/ocean))
		to_chat(src, span_warning("你必须在水面上掀起巨浪！"))
		return

	var/non_water_count = 0
	var/list/landing_spots = list()
	for(var/turf/T in range(5, target_turf))
		if(!istype(T, /turf/open/water/ocean))
			non_water_count++
			if(!T.density)
				landing_spots += T

	if(non_water_count < 5)
		to_chat(src, span_warning("这附近没有足够的海岸陆地！"))
		return

	if(!length(landing_spots))
		landing_spots += target_turf

	if(!source_pool || QDELETED(source_pool))
		cancel_scry()
		return

	var/list/mob/living/travelers = list()
	for(var/mob/living/M in range(2, source_pool))
		if(M.stat != DEAD)
			travelers += M

	for(var/mob/living/M in travelers)
		var/turf/landing_turf = pick(landing_spots)
		if(do_teleport(M, landing_turf))
			M.setDir(pick(NORTH, SOUTH, EAST, WEST, NORTHEAST, NORTHWEST, SOUTHEAST, SOUTHWEST))
			M.Knockdown(40)
			if(ishuman(M))
				M.apply_status_effect(/datum/status_effect/debuff/waterlogged)
			to_chat(M, span_purple("一股骇人的黑色巨浪将你卷入泉中的漩涡，又狠狠地把你摔到岸上！"))

	var/wave_count = 3
	var/spawns_per_wave = 6 + round(length(travelers) * 1)
	for(var/wave in 0 to (wave_count - 1))
		addtimer(CALLBACK(source_pool, TYPE_PROC_REF(/obj/structure/roguemachine/dream_pool, spawn_deep_one_wave), spawns_per_wave, landing_spots), 4 SECONDS + (wave * 2 MINUTES))
	cancel_scry()
