GLOBAL_VAR(king_throne)

/obj/structure/roguethrone
	name = "谷地王座"
	desc = "一张宽大的王座，足以盛下领主那庞大的威仪。若你一头雾水，就戴上王冠后说出“咽喉的秘密”。"
	icon = 'icons/roguetown/misc/96x96.dmi'
	icon_state = "throne"
	density = FALSE
	can_buckle = 1
	pixel_x = -32
	max_integrity = 999999
	buckle_lying = FALSE
	obj_flags = NONE
	var/rebel_leader_sit_time = 0
	var/notified_rebel_able = FALSE
	/// The currently active usurpation rite, if any
	var/datum/usurpation_rite/active_rite
	/// Time between periodic rite announcements.
	COOLDOWN_DECLARE(rite_announcement_cooldown)

/obj/structure/roguethrone/post_buckle_mob(mob/living/M)
	..()
	density = TRUE
	M.set_mob_offsets("bed_buckle", _x = 0, _y = 8)

/obj/structure/roguethrone/post_unbuckle_mob(mob/living/M)
	..()
	density = FALSE
	M.reset_offsets("bed_buckle")
	if(!active_rite)
		return
	if(active_rite.invoker == M && active_rite.stage == RITE_STAGE_GATHERING)
		active_rite.on_invoker_unseated()
	if(active_rite?.contester == M)
		active_rite.cancel_counter_claim()

/obj/structure/roguethrone/Initialize(mapload)
	. = ..()
	become_hearing_sensitive()
	if(GLOB.king_throne == null)
		GLOB.king_throne = src
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary,GLOB.lordsecondary)
	GLOB.lordcolor += src
	START_PROCESSING(SSprocessing, src) // 自定义修改：将王座注册到每秒处理的子系统，使继位播报和在座计时生效
/obj/structure/roguethrone/Destroy()
	if(active_rite)
		active_rite.fail("王座已被摧毁。")
	lose_hearing_sensitivity()
	if(GLOB.king_throne == src)
		GLOB.king_throne = null
	GLOB.lordcolor -= src; STOP_PROCESSING(SSprocessing, src) // 自定义修改：销毁王座时解除周期处理
	return ..()

/obj/structure/roguethrone/process()
	var/dt = 1 SECONDS
	process_rebel_leader_sit(dt)
	process_rite_announcements()
	return // 自定义修改：避免默认 process 返回 PROCESS_KILL 使王座只处理一次

/obj/structure/roguethrone/proc/process_rebel_leader_sit(dt)
	if(!length(buckled_mobs))
		return
	var/mob/living/user = buckled_mobs[1]
	if(user.stat != CONSCIOUS)
		return
	var/datum/antagonist/prebel/P = user.mind?.has_antag_datum(/datum/antagonist/prebel)
	if(!P)
		return
	if(rebel_leader_sit_time == 0)
		to_chat(user, span_notice("终于，我坐上王座了。等我在这里坐得更稳些，就能宣告胜利。周围的其他叛军会帮我更快站稳脚跟。"))
	var/time_modifier = 1.0
	/// Increase modifier for every other conscious rebel in view
	for(var/mob/living/living_mob in view(7, loc))
		if(living_mob == user)
			continue
		if(living_mob.stat != CONSCIOUS)
			continue
		var/datum/antagonist/prebel/rebel_antag = living_mob.mind?.has_antag_datum(/datum/antagonist/prebel)
		if(!rebel_antag)
			continue
		time_modifier += REBEL_THRONE_SPEEDUP_PER_PERSON
	rebel_leader_sit_time += (dt * time_modifier)
	if(rebel_leader_sit_time >= REBEL_THRONE_TIME && !notified_rebel_able)
		notified_rebel_able = TRUE
		to_chat(user, span_notice("就是现在，该宣告我们的胜利了！"))

/// Speaks the active rite's periodic announcement, at most every RITE_ANNOUNCEMENT_INTERVAL.
/obj/structure/roguethrone/proc/process_rite_announcements()
	if(!active_rite || active_rite.stage < RITE_STAGE_GATHERING)
		return
	if(!COOLDOWN_FINISHED(src, rite_announcement_cooldown))
		return
	var/announcement = active_rite.get_periodic_announcement()
	if(!announcement)
		return
	COOLDOWN_START(src, rite_announcement_cooldown, RITE_ANNOUNCEMENT_INTERVAL)
	say(announcement)

/obj/structure/roguethrone/Hear(message, atom/movable/speaker, message_language, raw_message, radio_freq, list/spans, message_mode, original_message)
	if(speaker == src)
		return
	if(!ishuman(speaker))
		return
	if(!active_rite)
		return
	var/mob/living/carbon/human/speaker_human = speaker
	if(active_rite.stage == RITE_STAGE_GATHERING && (findtext(raw_message, "i assent") || findtext(raw_message, "我愿拥立"))) // 自定义修改：兼容中英文拥立口令
		active_rite.try_assent(speaker_human)
	else if(active_rite.stage <= RITE_STAGE_GATHERING && (findtext(raw_message, "i abdicate") || findtext(raw_message, "我愿退位"))) // 自定义修改：兼容中英文退位口令
		active_rite.try_abdication(speaker_human)
	else if(active_rite.stage == RITE_STAGE_CONTESTING && (findtext(raw_message, "stop ascent") || findtext(raw_message, "阻止登基"))) // 自定义修改：兼容中英文阻止登基口令
		if(!(speaker_human in buckled_mobs))
			to_chat(speaker_human, span_warning("你必须坐上王座才能阻止继位。"))
			return
		active_rite.start_counter_claim(speaker_human)

/obj/structure/roguethrone/examine(mob/user)
	. = ..()
	. += span_notice("这是[SSticker.realm_name][SSticker.realm_type]的王座。")
	if(active_rite)
		var/status = active_rite.get_status_text()
		if(status)
			. += span_notice(status)
		switch(active_rite.stage)
			if(RITE_STAGE_GATHERING)
				. += span_warning("[active_rite.invoker?.real_name]正在谋求王位。你可在王座附近说出“我愿拥立”以示支持，也可以出手阻止。")
			if(RITE_STAGE_CONTESTING)
				var/remaining = active_rite.get_contest_time_left()
				. += span_warning("[active_rite.invoker?.real_name]正在争夺王位！坐上王座并说出“阻止登基”即可暂停继位。你也可以在仪式结束前杀死对方，或让对方在仪式结束时处于昏迷状态或远离王座大厅。还剩[round(remaining / (1 SECONDS))]秒。")

/obj/structure/roguethrone/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("<b>咽喉指令</b>（在[SSticker.realm_name]的咽喉处说出）")
	. += span_info("“发布公告”——向全境广播消息（须佩戴王冠）")
	. += span_info("“颁布政令”——发布王室政令（须佩戴王冠，限统治者或摄政）")
	. += span_info("“清除政令”——废除所有政令（须佩戴王冠，限统治者或摄政）")
	. += span_info("“修订特许状”——修改领地的特许状（须佩戴王冠，限统治者或摄政）")
	. += span_info("“颁布法律”——制定一条新法律（须佩戴王冠，限统治者或摄政）")
	. += span_info("“设定法律”——设定领地的法律（须佩戴王冠，限统治者或摄政）")
	. += span_info("“清除法律”——废除所有法律（须佩戴王冠，限统治者或摄政）")
	. += span_info("“宣告法外之徒”——将某人列为法外之徒或撤销通缉（须佩戴王冠，限统治者）")
	. += span_info("“设定税率”——调整税率（须佩戴王冠，限统治者或摄政）")
	. += span_info("“更改配色”——更改领地配色（须佩戴王冠，限统治者或摄政）")
	. += span_info("“成为摄政”——统治者缺席时接掌摄政之位（须佩戴王冠、身具贵族血统且官职符合条件）")
	. += span_info("“召唤王冠”或“召唤钥匙”——取回王室物品")
	. += span_info("<b>继位仪式</b>（在咽喉处或王座附近说出）")
	. += span_info("“我要登基”——在咽喉处发起继位仪式")
	. += span_info("“我愿拥立”——在征集支持阶段，到王座附近表态支持")
	. += span_info("“我愿退位”——现任统治者或摄政在王座附近宣布让位，直接进入争夺阶段")
	. += span_info("“阻止登基”——争夺期间坐上王座并说出此口令，仪式便会暂停。持续在座[RITE_COUNTER_CLAIM_DURATION / (1 MINUTES)]分钟即可终止仪式。")

/obj/structure/roguethrone/lordcolor(primary,secondary)
	if(!primary || !secondary)
		return
	var/mutable_appearance/M = mutable_appearance(icon, "throne_primary", -(layer+0.1))
	M.color = primary
	add_overlay(M)
	M = mutable_appearance(icon, "throne_secondary", -(layer+0.1))
	M.color = secondary
	add_overlay(M)
