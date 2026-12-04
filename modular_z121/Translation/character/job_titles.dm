/datum/job/roguetown/magician
	display_title = "宫廷法师"

/datum/job/roguetown/zizocultist
	display_title = "齐佐教徒"

/datum/job/roguetown/wapprentice
	display_title = "魔法师助手"

/datum/job/roguetown/chaplain
	display_title = "宫廷司祭"

/datum/job/roguetown/druid
	display_title = "德鲁伊"

/datum/job/roguetown/keeper
	display_title = "守护人"

/datum/job/roguetown/councillor
	display_title = "参议"

/datum/job/roguetown/monk
	display_title = "侍僧"

/datum/job/roguetown/tribalshaman
	display_title = "部落萨满"

/datum/job/roguetown/lord
	display_title = "大公"

/datum/job/roguetown/prince
	display_title = "王子"

/datum/job/roguetown/hand
	display_title = "执政之手"

/datum/job/roguetown/exlady
	display_title = "寡居王配"

/datum/job/roguetown/archivist
	display_title = "档案官"

/datum/job/roguetown/crier
	display_title = "镇报官"

/datum/job/roguetown/guildsman
	display_title = "行会工匠"

/datum/job/roguetown/prisonerr
	display_title = "囚犯（城镇）"

/datum/job/roguetown/bandit
	display_title = "自由民"

/datum/job/roguetown/wretch
	display_title = "弃民"

/datum/job/roguetown/heartfelt/hand
	display_title = "赤心执政之手"

/datum/job/roguetown/heartfelt/lord
	display_title = "赤心领主"

/datum/job/roguetown/goblin
	display_title = "哥布林"

/datum/job/roguetown/greater_skeleton
	display_title = "高等骷髅"

/datum/job/roguetown/greater_skeleton/lich
	display_title = "强化骷髅"

/datum/job/roguetown/vampire_guard
	display_title = "吸血鬼卫兵"

/datum/job/roguetown/vampire_servant
	display_title = "吸血鬼仆从"

/datum/job/roguetown/vampire_spawn
	display_title = "吸血鬼衍体"

/datum/job/roguetown/tester
	display_title = "测试员"

/proc/get_job_title_display(job_title)
	var/datum/job/job = SSjob.GetJob(job_title)
	if(job?.display_title)
		return job.display_title
	switch(job_title)
		if("Mortician")
			return "殡葬师"
		if("Guild Handler")
			return "行会经办人"
	return job_title

/proc/format_eligible_jobs(list/job_titles)
	var/list/display_titles = list()
	for(var/job_title in job_titles)
		display_titles += get_job_title_display(job_title)
	return english_list(display_titles, nothing_text = "无", and_text = "或", comma_text = "、")
