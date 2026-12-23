// 病娇的私人感知与心情。只在本人客户端显示幻影，不创建可交互的假人。
/datum/stressevent/yandere_longing
	timer = 2 MINUTES
	stressadd = 2
	desc = span_red("见不到心上人，连一分一秒都变得难熬。")

/datum/stressevent/yandere_guilt
	timer = 5 MINUTES
	stressadd = 14
	desc = span_red("一闭上眼，我就想起那双失望的眼睛。我该怎么面对心上人？")

/datum/charflaw/yandere
	var/last_effect_visibility
	var/next_private_thought = 0
	var/image/yandere_vision
	var/client/vision_viewer

// add_stress 每次调用都刷新时间；思念只续期同一份心情，由当前执念直接决定强度。
/datum/charflaw/yandere/proc/longing_pressure()
	if(obsession >= 100)
		return 12
	if(obsession >= 90)
		return 10
	if(obsession >= 72)
		return 8
	if(obsession >= 54)
		return 6
	if(obsession >= 27)
		return 4
	return 2

/datum/charflaw/yandere/proc/update_yandere_effects(mob/living/carbon/human/H, visible)
	if(!is_current_owner(H))
		return
	var/changed = !isnull(last_effect_visibility) && last_effect_visibility != visible
	last_effect_visibility = visible
	var/guilty = in_breakdown()
	if(guilty)
		// 重连或复活只补回剩余时长，正常检查不刷新负罪感。
		if(!H.has_stress_event(/datum/stressevent/yandere_guilt))
			var/datum/stressevent/guilt = H.add_stress(/datum/stressevent/yandere_guilt)
			if(guilt)
				guilt.timer = breakdown_until - world.time
	else
		H.remove_stress(/datum/stressevent/yandere_guilt)
		if(visible)
			H.remove_stress(/datum/stressevent/yandere_longing)
			H.add_stress(/datum/stressevent/yandere_bliss)
		else
			H.remove_stress(/datum/stressevent/yandere_bliss)
			var/datum/stressevent/yandere_longing/longing = H.add_stress(/datum/stressevent/yandere_longing)
			if(longing)
				longing.stressadd = longing_pressure()

	// 相遇、分别与幻觉共用冷却。哪怕进出视野非常频繁，也不补发旧提示。
	if(world.time < next_private_thought || !H.client || H.client.mob != H || H.stat != CONSCIOUS)
		return
	var/beloved = crush_name ? crush_name : "心上人"
	var/thought
	if(guilty)
		if(show_yandere_vision(H))
			thought = span_warning("那道身影只看了我一眼就转身离开了。那眼神里满是失望。")
		else
			thought = span_warning("一想到[beloved]，我就不敢抬头。")
	else if(visible)
		if(changed)
			thought = span_green("是[beloved]！我总算能松一口气了。")
	else if(changed)
		thought = span_warning("我一转眼就看不见[beloved]了。心里空落落的……")
	else if(obsession >= 72 && prob(50))
		thought = span_warning("身后仿佛有人在轻声唤我。那声音……是[beloved]吗？")
	else if(obsession >= 54 && show_yandere_vision(H))
		thought = span_warning("那身影好熟悉……我眨了眨眼，生怕又看错了。")
	else if(obsession >= 27)
		var/inner_voice = pick(
			"明明才分开不久，我怎么又想见[beloved]了？",
			"此刻陪在[beloved]身边的，又会是谁呢？",
			"我把[beloved]的名字在心里念了一遍，又念了一遍。")
		thought = span_warning(inner_voice)
	if(thought)
		next_private_thought = world.time + 90 SECONDS
		to_chat(H.client, thought)

// 只在一次崩溃开始时调用。持续互动不能续期，结束时由实际相见时间决定是否提前解除。
/datum/charflaw/yandere/proc/start_breakdown_effects(mob/living/carbon/human/H)
	if(!is_current_owner(H))
		return
	clear_yandere_vision()
	H.remove_stress(/datum/stressevent/yandere_bliss)
	H.remove_stress(/datum/stressevent/yandere_longing)
	H.add_stress(/datum/stressevent/yandere_guilt)
	if(H.stat != CONSCIOUS)
		return
	H.Immobilize(2 SECONDS)
	H.blur_eyes(2)
	H.visible_message(span_warning("[H]忽然僵住了，双肩止不住地颤抖。"), ignored_mobs = list(H))
	if(H.client && world.time >= next_private_thought)
		next_private_thought = world.time + 90 SECONDS
		to_chat(H.client, span_userdanger("我做了什么……我明明说过，这颗心只属于一个人。"))

/datum/charflaw/yandere/proc/show_yandere_vision(mob/living/carbon/human/H)
	if(!H.client || H.client.eye != H || !isturf(H.loc) || is_blind(H))
		return FALSE
	// 落点只取本人视野中的空地，与真实心上人的位置无关。
	var/list/spots = list()
	for(var/turf/open/T in view(H.client.view, H))
		if((get_dist(H, T) in 3 to 6) && !T.is_blocked_turf() && z121_in_view_cone(H, T))
			spots += T
	// 暗处可能没有合适的落点，限制视野复核次数，找不到就只显示内心独白。
	for(var/attempt in 1 to min(length(spots), 8))
		var/turf/open/spot = pick_n_take(spots)
		if(!z121_visible_in_view(H, spot, H.client.view))
			continue
		yandere_vision = image('icons/roguetown/maniac/dreamer_mobs.dmi', spot, "M3", ABOVE_MOB_LAYER)
		yandere_vision.plane = GAME_PLANE
		yandere_vision.alpha = 155
		yandere_vision.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		vision_viewer = H.client
		vision_viewer.images += yandere_vision
		addtimer(CALLBACK(src, PROC_REF(clear_yandere_vision)), 2 SECONDS)
		return TRUE
	return FALSE

/datum/charflaw/yandere/proc/clear_yandere_vision()
	if(vision_viewer && yandere_vision)
		vision_viewer.images -= yandere_vision
	vision_viewer = null
	QDEL_NULL(yandere_vision)

/datum/charflaw/yandere/proc/clear_yandere_effects(mob/living/carbon/human/H)
	clear_yandere_vision()
	last_effect_visibility = null
	next_private_thought = 0
	if(!QDELETED(H))
		H.remove_stress(/datum/stressevent/yandere_guilt)
		H.remove_stress(/datum/stressevent/yandere_longing)
		H.remove_stress(/datum/stressevent/yandere_bliss)
