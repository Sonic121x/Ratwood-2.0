/mob/proc/lord_marriage_choice()
	if(istype(SSmapping.map_adjustment, /datum/map_adjustment/template/voyager)) // 自定义修改：避免船长的婚配选项重新开放远航禁用的王配和求婚贵胄
		return
	
	var/datum/job/suitor_job = SSjob.GetJob("Suitor")
	var/datum/job/consort_job = SSjob.GetJob("Consort")

	if (consort_job.total_positions > 0 || suitor_job.total_positions > 0) //Safety for if the duke far travels and another duke replaces them.
		return

	if(!client)
		addtimer(CALLBACK(src, PROC_REF(lord_marriage_choice)), 50)
		return
	var/marriage_choice = list("已婚（王配）" = "Married (Consort)","单身（求婚贵胄）" = "Single (Suitors)")
	var/choice = marriage_choice[input(src, "我的婚姻状况是……", "婚姻选项") as anything in marriage_choice]
	switch(choice)
		if("Married (Consort)")
			consort_job.total_positions = 1
			consort_job.spawn_positions = 1
		if("Single (Suitors)")
			suitor_job.total_positions = 3
			suitor_job.spawn_positions = 3
