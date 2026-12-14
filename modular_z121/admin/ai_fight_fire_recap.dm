// 连续经过多格、重叠火源和多次移动冷却都属于同一次脱困。只记录本体实际遇到的火。
/datum/z121_fire_episode
	var/entered_at
	var/ended_at
	var/turf/last_tile
	var/kinds = 0
	var/crossings = 0
	var/list/actions = list()
	var/list/difficulties = list()
	var/outcome

/datum/z121_ai_fight
	var/datum/z121_fire_episode/current_fire_episode
	var/list/fire_history = list()
	var/list/fire_difficulties = list()
	var/recap_curtain_fires = 0
	var/recap_ground_fires = 0
	var/recap_special_fires = 0
	var/recap_fire_avoids = 0
	var/recap_fire_detours = 0
	var/recap_fire_waits = 0
	var/recap_fire_resumptions = 0
	var/recap_fire_entries = 0
	var/recap_fire_escapes = 0
	var/recap_fire_time = 0
	var/recap_fire_crossings = 0

// 识别由火格观察记录去重。绕行和等待只从实际选定的路线回报，不在寻路候选中计数。
/datum/z121_ai_fight/proc/recap_fire_seen(mask)
	if(mask & Z121_FIRE_CURTAIN)
		recap_curtain_fires++
	if(mask & Z121_FIRE_GROUND)
		recap_ground_fires++
	if(mask & Z121_FIRE_SPECIAL)
		recap_special_fires++

/datum/z121_ai_fight/proc/recap_fire_avoid()
	recap_fire_avoids++

/datum/z121_ai_fight/proc/recap_fire_detour()
	recap_fire_detours++

/datum/z121_ai_fight/proc/recap_fire_blocked()
	recap_fire_waits++

/datum/z121_ai_fight/proc/recap_fire_resumed()
	recap_fire_resumptions++

/datum/z121_ai_fight/proc/recap_fire_action(action)
	if(current_fire_episode && action)
		current_fire_episode.actions |= action

/datum/z121_ai_fight/proc/recap_fire_difficulty(reason)
	if(!current_fire_episode || !reason || (reason in current_fire_episode.difficulties))
		return
	current_fire_episode.difficulties += reason
	fire_difficulties[reason]++
	if(reason == "移动冷却")
		recap_fire_action("等待移动就绪")
	else if(reason == "出口堵塞")
		recap_fire_action("等待出口")

// 扫描只更新脚下状态。主动撤离和必要过火只认移动成功后的实际落点。
/datum/z121_ai_fight/proc/recap_fire_position(mask, moved = FALSE, crossing = FALSE)
	var/datum/z121_fire_episode/episode = current_fire_episode
	if(!mask)
		if(!episode)
			return
		episode.ended_at = world.time
		recap_fire_time += world.time - episode.entered_at
		if(moved)
			recap_fire_escapes++
			dummy_record?.event("撤出火场")
			episode.actions |= "移出火区"
			episode.outcome = warned_turfs[fighter.loc] ? "已脱火，仍在预警内" : "成功撤离"
		else
			episode.outcome = fighter.loc == episode.last_tile ? "原格火险解除" : "移位后脱离火区"
		episode.last_tile = null
		current_fire_episode = null
		return
	if(!episode)
		episode = new
		episode.entered_at = world.time
		current_fire_episode = episode
		recap_fire_entries++
		dummy_record?.event("进入火场")
		fire_history += episode
		if(length(fire_history) > 5)
			fire_history.Cut(1, 2)
	episode.kinds |= mask
	episode.last_tile = fighter.loc
	if(moved && crossing)
		episode.crossings++
		recap_fire_crossings++
		episode.actions |= "经火格脱困"

/datum/z121_ai_fight/proc/fire_recap_lines()
	var/elapsed = recap_fire_time
	if(current_fire_episode)
		elapsed += world.time - current_fire_episode.entered_at
	var/list/lines = list(
		"火焰识别（同格同类持续燃烧只计一次）　法术残火 [recap_curtain_fires] 次，普通地火 [recap_ground_fires] 次，特殊地火 [recap_special_fires] 次。",
		"主动避火　放弃危险落点 [recap_fire_avoids] 次，成功绕行 [recap_fire_detours] 次。火墙阻隔　安全等待 [recap_fire_waits] 次，火灭后恢复追击 [recap_fire_resumptions] 次。",
		"紧急脱火　陷入火区 [recap_fire_entries] 次，成功撤离 [recap_fire_escapes] 次，累计滞留 [round(elapsed / (1 SECONDS), 0.01)] 秒。必要过火 [recap_fire_crossings] 格，无可行出口 [fire_difficulties["出口堵塞"] || 0] 次。"
	)
	if(!length(fire_history))
		return lines
	lines += "脱火受阻（同一次脱困中每种原因只计一次）　[format_recap_counts(fire_difficulties)]"
	lines += "<b>最近 [length(fire_history)] 次火区脱困</b>"
	for(var/datum/z121_fire_episode/episode as anything in fire_history)
		var/list/kinds = list()
		if(episode.kinds & Z121_FIRE_CURTAIN)
			kinds += "法术残火"
		if(episode.kinds & Z121_FIRE_GROUND)
			kinds += "普通地火"
		if(episode.kinds & Z121_FIRE_SPECIAL)
			kinds += "特殊地火"
		var/actions = length(episode.actions) ? html_encode(jointext(episode.actions, " → ")) : "未记录到撤离动作"
		if(episode.crossings)
			actions += "（过火 [episode.crossings] 格）"
		var/reasons = length(episode.difficulties) ? html_encode(jointext(episode.difficulties, "、")) : "无"
		var/end_at = isnull(episode.ended_at) ? world.time : episode.ended_at
		lines += "[wave_recap_time(episode.entered_at)] 发现[jointext(kinds, "、")]　[actions]　[episode.outcome || "结束时仍在火区"]，滞留 [round((end_at - episode.entered_at) / (1 SECONDS), 0.01)] 秒。受阻原因　[reasons]"
	return lines
