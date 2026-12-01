/**
 * Failsafe
 *
 * Pretty much pokes the MC to make sure it's still alive.
 **/

GLOBAL_REAL(Failsafe, /datum/controller/failsafe)

/datum/controller/failsafe // This thing pretty much just keeps poking the master controller
	name = "Failsafe"

	// The length of time to check on the MC (in deciseconds).
	// Set to 0 to disable.
	var/processing_interval = 20
	// The alert level. For every failed poke, we drop a DEFCON level. Once we hit DEFCON 1, restart the MC.
	var/defcon = 5
	//the world.time of the last check, so the mc can restart US if we hang.
	// (Real friends look out for *each other*)
	var/lasttick = 0

	// Track the MC iteration to make sure its still on track.
	var/master_iteration = 0
	var/running = TRUE

/datum/controller/failsafe/New()
	// Ensure usr is null, to prevent any potential weirdness resulting from the failsafe having a usr if it's manually restarted.
	usr = null

	// Highlander-style: there can only be one! Kill off the old and replace it with the new.
	if(Failsafe != src)
		if(istype(Failsafe))
			qdel(Failsafe)
	Failsafe = src
	Initialize()

/datum/controller/failsafe/Initialize()
	set waitfor = FALSE
	Failsafe.Loop()
	if (!Master || defcon == 0) //Master is gone/not responding and Failsafe just exited its loop
		defcon = 3 //Reset defcon level as its used inside the emergency loop
		while (defcon > 0)
			var/recovery_result = emergency_loop()
			if (recovery_result == 1) //Exit emergency loop and delete self if it was able to recover MC
				break
			else if (defcon == 1) //Exit Failsafe if we weren't able to recover the MC in the last stage
				log_game("FailSafe: Failed to recover MC while in emergency state. Failsafe exiting.")
				message_admins(span_boldannounce("故障保护程序未能重建主控制器，即将退出。请手动修复主控制器或重启服务器。"))
				message_admins(span_boldannounce("可以尝试手动调用以下两个过程："))
				message_admins(span_boldannounce("/proc/recover_all_SS_and_recreate_master：恢复所有子系统后重建主控制器。多数功能应能继续运行，但可能不稳定或出现运行时错误。"))
				message_admins(span_boldannounce("/proc/delete_all_SS_and_recreate_master：删除并重建所有子系统。多数功能会失效，移动和聊天等基本功能应能继续使用。"))
			else if (recovery_result == -1) //Failed to recreate MC
				defcon--
			sleep(initial(processing_interval)) //Wait a bit until the next try

	if(!QDELETED(src))
		qdel(src) //when Loop() returns, we delete ourselves and let the mc recreate us

/datum/controller/failsafe/Destroy()
	running = FALSE
	..()
	return QDEL_HINT_HARDDEL_NOW

/datum/controller/failsafe/proc/Loop()
	while(running)
		lasttick = world.time
		if(!Master)
			// Break out of the main loop so we go into emergency state
			break
		// Only poke it if overrides are not in effect.
		if(processing_interval > 0)
			if(Master.processing && Master.iteration)
				if (defcon > 1 && (!Master.stack_end_detector || !Master.stack_end_detector.check()))

					to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_boldannounce("错误：主控制器调用栈意外退出，正在重启……"))
					defcon = 0
					var/rtn = Recreate_MC()
					if(rtn > 0)
						master_iteration = 0
						to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("主控制器已重启。"))
					else if(rtn < 0)
						log_game("FailSafe: Could not restart MC, runtime encountered. Entering defcon 0")
						to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_boldannounce("错误：警戒等级 [defcon_pretty()]。主控制器因运行时错误未能重启，将在后台继续重试。"))
				// Check if processing is done yet.
				if(Master.iteration == master_iteration)
					switch(defcon)
						if(4,5)
							--defcon

						if(3)
							message_admins(span_adminnotice("提醒：警戒等级 [defcon_pretty()]。主控制器已有 [(5-defcon) * processing_interval] 个 tick 未运行。"))
							--defcon

						if(2)
							to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_boldannounce("警告：警戒等级 [defcon_pretty()]。主控制器已有 [(5-defcon) * processing_interval] 个 tick 未运行，将在 [processing_interval] 个 tick 后自动重启。"))
							--defcon

						if(1)
							to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_boldannounce("警告：警戒等级 [defcon_pretty()]。主控制器连续 [(5-defcon) * processing_interval] 个 tick 未运行，正在终止并重启……"))
							--defcon
							var/rtn = Recreate_MC()
							if(rtn > 0)
								defcon = 4
								master_iteration = 0
								to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("主控制器已重启。"))
							else if(rtn < 0)
								log_game("FailSafe: Could not restart MC, runtime encountered. Entering defcon 0")
								to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_boldannounce("错误：警戒等级 [defcon_pretty()]。主控制器因运行时错误未能重启，将在后台继续重试。"))
							//if the return number was 0, it just means the mc was restarted too recently, and it just needs some time before we try again
							//no need to handle that specially when defcon 0 can handle it

						if(0) //DEFCON 0! (mc failed to restart)
							var/rtn = Recreate_MC()
							if(rtn > 0)
								defcon = 4
								master_iteration = 0
								to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("主控制器已重启。"))
				else
					defcon = min(defcon + 1,5)
					master_iteration = Master.iteration
			if (defcon <= 1)
				sleep(processing_interval*2)
			else
				sleep(processing_interval)
		else
			defcon = 5
			sleep(initial(processing_interval))

//Emergency loop used when Master got deleted or the main loop exited while Defcon == 0
//Loop is driven externally so runtimes only cancel the current recovery attempt
/datum/controller/failsafe/proc/emergency_loop()
	//The code in this proc should be kept as simple as possible, anything complicated like to_chat might rely on master existing and runtime
	//The goal should always be to get a new Master up and running before anything else
	. = -1
	switch (defcon) //The lower defcon goes the harder we try to fix the MC
		if (2 to 3) //Try to normally recreate the MC two times
			. = Recreate_MC()
		if (1) //Delete the old MC first so we don't transfer any info, in case that caused any issues
			del(Master)
			. = Recreate_MC()

	if (. == 1) //We were able to create a new master
		master_iteration = 0
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, FALSE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("故障保护程序在警戒等级 [defcon_pretty()] 下恢复了主控制器。"))
	else
		log_game("FailSafe: Failsafe in emergency state and was unable to recreate MC while in defcon state [defcon_pretty()].")
		message_admins(span_boldannounce("主控制器已停止。故障保护程序在警戒等级 [defcon_pretty()] 下重建失败。"))

///Recreate all SSs which will still cause data survive due to Recover(), the new Master will then find and take them from global.vars
/proc/recover_all_SS_and_recreate_master()
	del(Master)
	var/list/subsytem_types = subtypesof(/datum/controller/subsystem)
	sortTim(subsytem_types, GLOBAL_PROC_REF(cmp_subsystem_init_stage))
	for(var/I in subsytem_types)
		new I
	. = Recreate_MC()
	if (. == 1) //We were able to create a new master
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, FALSE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("所有子系统已恢复，主控制器重建成功！"))
	else
		message_admins(span_boldannounce("无法创建新的主控制器！"))

///Delete all existing SS to basically start over
/proc/delete_all_SS_and_recreate_master()
	del(Master)
	for(var/global_var in global.vars)
		if (istype(global.vars[global_var], /datum/controller/subsystem))
			del(global.vars[global_var])
	. = Recreate_MC()
	if (. == 1) //We were able to create a new master
		SSticker.Recover(); //Recover the ticket system so the Masters runlevel gets set
		Master.Initialize(10, FALSE, FALSE) //Need to manually start the MC, normally world.new would do this
		to_chat(GLOB.admins, type = MESSAGE_TYPE_DEBUG, html = span_adminnotice("所有子系统已删除并重新创建，主控制器重建成功！"))
	else
		message_admins(span_boldannounce("无法创建新的主控制器！"))

/datum/controller/failsafe/proc/defcon_pretty()
	return defcon

/datum/controller/failsafe/stat_entry()
	if(!statclick)
		statclick = new/obj/effect/statclick/debug(null, "Initializing...", src)

	stat("故障保护控制器：", statclick.update("警戒等级：[defcon_pretty()]（间隔：[Failsafe.processing_interval]，迭代：[Failsafe.master_iteration]）"))
