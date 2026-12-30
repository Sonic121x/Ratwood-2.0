/datum/qingyun_covenant
	// 按突破顺序登记，同一属性的两次提升也有各自独立的来源。
	var/static/list/cultivation_steps = list(
		list(STATKEY_STR),
		list(STATKEY_WIL),
		list(STATKEY_SPD),
		list(STATKEY_PER, STATKEY_SPD),
		list(STATKEY_STR, STATKEY_CON),
		list(STATKEY_CON, STATKEY_WIL),
	)
	var/datum/weakref/cultivator
	var/cultivation_suspended = FALSE
	var/awaiting_revival = FALSE
	var/gravely_hurt = FALSE
	var/wear_warned = FALSE
	var/missing_since

/datum/qingyun_covenant/proc/cultivation_labels(rank)
	var/list/labels = list()
	for(var/stat_key in cultivation_steps[rank])
		labels += "[get_stat_display_name(stat_key)] +1"
	return labels

/datum/qingyun_covenant/proc/cultivation_data()
	var/list/totals = list()
	var/points = 0
	for(var/rank in 1 to stage)
		for(var/stat_key in cultivation_steps[rank])
			totals[stat_key]++
			points++
	var/list/bonuses = list()
	for(var/stat_key in totals)
		bonuses += "[get_stat_display_name(stat_key)] +[totals[stat_key]]"
	return list("points" = points, "bonuses" = bonuses, "next" = stage < length(cultivation_steps) ? cultivation_labels(stage + 1) : list())

/datum/qingyun_covenant/proc/sync_cultivation(mob/living/body, remove = FALSE)
	if(QDELETED(body))
		return
	sync_inheritance(body, remove)
	for(var/rank in 1 to stage)
		for(var/stat_key in cultivation_steps[rank])
			var/index = "qingyun_[REF(src)]_[rank]_[stat_key]"
			// change_stat 处理已登记来源的撤销，并经 stat_helpers 结算已有溢出。
			if(remove)
				body.change_stat(stat_key, 0, index)
			else if(!body.statindex[index])
				body.change_stat(stat_key, 1, index)

/datum/qingyun_covenant/proc/bind_cultivator(mob/body)
	var/mob/living/previous = cultivator?.resolve()
	if(previous)
		UnregisterSignal(previous, list(COMSIG_LIVING_HEALTH_UPDATE, COMSIG_LIVING_DEATH, COMSIG_LIVING_LIFE, COMSIG_MOB_MIND_TRANSFERRED_INTO))
		sync_cultivation(previous, TRUE)
	cultivator = null
	cultivation_suspended = FALSE
	gravely_hurt = FALSE
	if(!isliving(body) || body.mind != master)
		return
	cultivator = WEAKREF(body)
	sync_cultivation(body)
	RegisterSignal(body, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_master_health))
	RegisterSignal(body, COMSIG_LIVING_DEATH, PROC_REF(on_master_death))
	RegisterSignal(body, COMSIG_LIVING_LIFE, PROC_REF(on_master_life))
	RegisterSignal(body, COMSIG_MOB_MIND_TRANSFERRED_INTO, PROC_REF(check_cultivator))

/datum/qingyun_covenant/proc/check_cultivator(mob/living/body)
	SIGNAL_HANDLER
	// 双重人格会直接替换 mind，不发转移信号。保留身体监听，待原主归来。
	var/suspend = body.mind != master || master.current != body
	if(cultivation_suspended == suspend)
		return
	cultivation_suspended = suspend
	sync_cultivation(body, suspend)
	if(suspend)
		SStgui.close_uis(src)
		if(communion?.owner == body)
			communion.Remove(body)
	else
		communion.Grant(body)
	blade?.sync_power()
	grant_arts()

/datum/qingyun_covenant/proc/on_master_death()
	SIGNAL_HANDLER
	if(cultivation_suspended)
		return
	awaiting_revival = TRUE
	gravely_hurt = FALSE

/datum/qingyun_covenant/proc/on_master_health(mob/living/body)
	SIGNAL_HANDLER
	if(body.stat == DEAD || awaiting_revival || cultivation_suspended || body.maxHealth <= 0 || body.mind != master)
		return
	if(!gravely_hurt && body.health < body.maxHealth * 0.3)
		gravely_hurt = TRUE
		whisper("wounded")
	else if(gravely_hurt && body.health >= body.maxHealth * 0.5)
		gravely_hurt = FALSE
		whisper("recovered")

/datum/qingyun_covenant/proc/on_master_life(mob/living/body)
	SIGNAL_HANDLER
	check_cultivator(body)
	if(body.stat == DEAD || cultivation_suspended || !body.client)
		return
	// revive 信号发在复活检查之前。等存活的剑主真正归来，也覆盖直接复生。
	if(awaiting_revival)
		awaiting_revival = FALSE
		gravely_hurt = body.health < body.maxHealth * 0.3
		sync_cultivation(body)
		grant_arts()
		whisper("revive", TRUE)
	if(QDELETED(blade) || (!istype(blade.loc, /obj/effect/qingyun_flight) && get(blade, /mob) != body))
		if(isnull(missing_since))
			missing_since = world.time
		return
	if(!isnull(missing_since))
		if(world.time >= missing_since + 3 SECONDS)
			whisper("reunited")
		missing_since = null
	if(!wear_warned && (blade.obj_broken || blade.blade_int <= blade.max_blade_int * 0.2 || blade.obj_integrity <= blade.max_integrity * 0.2))
		wear_warned = TRUE
		whisper("worn")
	else if(wear_warned && !blade.obj_broken && blade.blade_int > blade.max_blade_int * 0.3 && blade.obj_integrity > blade.max_integrity * 0.3)
		wear_warned = FALSE

/datum/qingyun_covenant/proc/reward_cultivation()
	var/static/list/feedback = list(
		"剑刃上的缺口合拢了。你握紧剑柄，试着提腕，先前压得虎口发酸的分量如今刚好趁手。",
		"一声剑鸣，四下忽然安静了。你听见自己的心跳，一下、一下，和掌中的轻颤渐渐合上了拍子。",
		"青云剑轻颤，一缕清凉的剑气顺着掌心游遍四肢。你试着迈出一步，竟比预想中远了些。",
		"剑光一分为三。身后有片叶子落下，你没回头，反手便用剑背接住了它。",
		"一股热气从握剑的手臂直贯胸口。你一口气把剑举过头顶，旧伤处那点隐痛也散了。",
		"最后一道裂纹消失了。九道剑影绕身一周，逐一没入你的胸口。你深吸一口气，听见了山门前的晚钟。",
	)
	var/mob/living/body = cultivator?.resolve()
	if(!body || cultivation_suspended)
		return
	sync_cultivation(body)
	var/final_stage = stage == length(cultivation_steps)
	playsound(body, final_stage ? 'sound/magic/blade_burst.ogg' : 'sound/foley/equip/swordlarge1.ogg', 55, FALSE)
	var/count = final_stage ? 9 : 3
	for(var/i in 1 to count)
		new /obj/effect/temp_visual/qingyun_aura(body, (i - 1) * 360 / count, final_stage)
	to_chat(body, span_notice("青云剑突破至「[stage_names[stage + 1]]」。[feedback[stage]]"))
	breakthrough_whisper(stage)
	to_chat(body, span_nicegreen("修为提升　[jointext(cultivation_labels(stage), "、")]　·　剑心旧事《[chapter_title(stage)]》已解锁。"))
	announce_inheritance(body)

// 纯视觉剑气随剑主移动，独立于万剑归宗的攻击与调度。
/obj/effect/temp_visual/qingyun_aura
	name = "归元剑气"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	color = "#79fff1"
	randomdir = FALSE
	alpha = 0
	plane = GAME_PLANE_UPPER
	duration = 15

/obj/effect/temp_visual/qingyun_aura/Initialize(mapload, phase, final_stage)
	if(final_stage)
		duration = 25
	. = ..()
	var/mob/living/body = loc
	body.vis_contents += src
	var/radius = final_stage ? 32 : 21
	var/beat = final_stage ? 2 : 1
	transform = matrix().Scale(final_stage ? 1 : 0.65)
	pixel_x = round(radius * sin(phase))
	pixel_y = 8 + round(radius * 0.65 * cos(phase))
	animate(src, alpha = 215, time = 1)
	for(var/i in 1 to 10)
		var/angle = phase + i * 36
		animate(pixel_x = round(radius * sin(angle)), pixel_y = 8 + round(radius * 0.65 * cos(angle)), time = beat)
	animate(pixel_x = 0, pixel_y = 6, alpha = 0, transform = matrix().Scale(0.2), time = 4)

/obj/effect/temp_visual/qingyun_aura/Destroy()
	var/mob/body = loc
	if(istype(body))
		body.vis_contents -= src
	return ..()

/obj/effect/temp_visual/qingyun_return
	name = "回剑残影"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	randomdir = FALSE
	color = "#90fbed"
	alpha = 190
	duration = 4

/obj/effect/temp_visual/qingyun_return/Initialize(mapload, direction)
	. = ..()
	pixel_x = direction & EAST ? 36 : (direction & WEST ? -36 : 0)
	pixel_y = direction & SOUTH ? -36 : 36
	if(direction && !(direction & (NORTH | SOUTH)))
		pixel_y = 0
	animate(src, pixel_x = 0, pixel_y = 0, alpha = 0, time = duration)
