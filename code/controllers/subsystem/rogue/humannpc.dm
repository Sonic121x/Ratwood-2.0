
SUBSYSTEM_DEF(humannpc)
	name = "humannpc"
	wait = 1 SECONDS
	ss_flags = SS_KEEP_TIMING|SS_NO_INIT
	priority = FIRE_PRIORITY_NPC_ACTIONS
	var/list/processing = list()
	var/list/currentrun = list()
	processing_flag = PROCESSING_HUMANNPC

/datum/controller/subsystem/humannpc/fire(resumed = 0)
	if (!currentrun.len)
		currentrun = processing.Copy()

	//cache for sanic speed (lists are references anyways)
	var/list/current = src.currentrun
	while(current.len)
		var/mob/living/carbon/human/thing = current[current.len]
		current.len--
		if (!thing || QDELETED(thing))
			STOP_PROCESSING(src, thing)
			if (MC_TICK_CHECK)
				return
			continue
		try_process_ai(thing)
		if (MC_TICK_CHECK)
			return

/datum/controller/subsystem/humannpc/proc/try_process_ai(mob/living/carbon/human/thing)
	set waitfor = FALSE
	if(thing.ai_currently_active)
		return // Already running from another tick, don't do another action!
	thing.ai_currently_active = TRUE
	if(thing.rts_order) // 自定义修改：指挥期间沿人形 NPC 原生路径移动，复用本子系统的并发保护。
		thing.rts_order.advance_human(thing) // 自定义修改：每个 NPC 每次只执行一轮移动。
	else // 自定义修改：空闲时交还自主行为。
		. = thing.process_ai() // 自定义修改：保持常规 AI 的休眠返回值。
	thing.ai_currently_active = FALSE
	if(.)
		STOP_PROCESSING(src, thing)
