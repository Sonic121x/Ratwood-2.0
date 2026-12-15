/**
 * # Rite of Psydonian Tribunal

 * Psydon-themed Inquisition usurpation rite.

 * Design intent: This is probably one of the hardest to design properly. Psydon is probably dead or sleeping (left ambigious in lore), but definitely not quite present in the world. The Inquisition was designed to be a threat to the town and a form of soft antagonist, but our playerbase seldomly do so, and don't really emphasize the Grenzelhoftian, Otavan political rivalry enough.

 * This gives them a unique path to usurp the throne, with the lowest assent requirements (allowing a full house to assent and start it themselves). It has one of the most restrictive requirements for who can assent and invoke, but how "easy" it is to pull off will keep this as an option in the back of players' minds, that if worst come to worst, with other Psydonites support, the Inquisition can make a very risky gambit to seize power, hopefully driving in round conflicts.

 * Only the Inquisition (Inquisitor, Absolver, Orthodoxist) can invoke. Any Psydonites who is not an undead (sorry Psydonite skeleton) can assent, so Psydon Heretics can participate with Inquisition members.

The epilogue implies an impending war with Grenzelhoft's Holy See, an Otavan sect ruling a Tennite realm will not be tolerated. (Re-flavored for Ratwood: Azure's Celestial Empire / Comet Syon landing-site references removed.) But we don't want admins or events to actually diminish the impact within the round, so it is implied to be a threat from the outside after the week is over (and the round reset). Unlike the Sacred Supercession version, this one is framed as far less legitimate and troublesome as the Inquisition is not the established or majority religion of the land.

*/

/datum/usurpation_rite/psydonian_tribunal
	name = "普赛顿裁决仪式"
	desc = "秩序已然崩塌！宗教审判所必须挺身而出，奉普赛顿之名重建秩序，审判世人！"
	new_ruler_title = "大审判官"
	new_ruler_title_f = "大审判官"
	new_realm_type = "审判领"
	new_realm_type_short = "审判领"
	roundend_epilogue = \
		"宗教审判所奉普赛顿之名夺取了大权。" + \
		"这桩奇事谁也不曾料到。" + \
		"正教会如今奉祂之名统治。狂信徒、忏悔者、杀手，祂信徒中的翘楚与渣滓，" + \
		"如今都凌驾于一方十神信徒之上。这些人相信祂早已死去，" + \
		"许久以前便转而向祂留下的十神祈祷。" + \
		"这样的统治能维持多久？" + \
		"\n\n" + \
		"消息迅速传遍格里莫里亚。" + \
		"格伦泽尔霍夫特教廷不会坐视奥塔万教派统治十神信徒的领地，" + \
		"当地众多信奉十神的贵族也一样。他们早就急着把王座夺回自己手里。" + \
		"\n\n" + \
		"对大审判官而言，更糟的是谷地乃费伦提亚的封地，而女王是阿斯特拉塔虔诚的女儿。" + \
		"正义女王阿莱克西亚曾以异端之罪烧死亲生父亲。" + \
		"她绝不会容忍一个崇拜已死神明的外邦教派，霸占本应向她效忠的王座。" + \
		"王田宫中，女王和教廷难得地意见完全一致。" + \
		"\n\n" + \
		"然而，普赛顿仍活着，普赛顿仍在忍耐。" + \
		"正如祂将忍耐至苏醒之日，" + \
		"宗教审判所也将坚忍不屈，直至格里莫里亚重归至善。"

/// Only Inquisition members (Inquisitor, Absolver, Orthodoxist) who follow Psydon can invoke. No undead.
/datum/usurpation_rite/psydonian_tribunal/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	if(!(user.job in GLOB.inquisition_positions))
		return FALSE
	if(!istype(user.patron, /datum/patron/old_god))
		return FALSE
	return TRUE

/datum/usurpation_rite/psydonian_tribunal/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请普赛顿的信徒在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[TRIBUNAL_REQUIRED_ASSENTS]票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/psydonian_tribunal/on_gathering_timeout()
	fail("拥立你的普赛顿信徒人数不足。")

/// Override: Psydon followers or Heresiarchs can assent. No undead.
/datum/usurpation_rite/psydonian_tribunal/can_assent(mob/living/carbon/human/follower)
	if(HAS_TRAIT(follower, TRAIT_ROTMAN) || (follower.mob_biotypes & MOB_UNDEAD))
		to_chat(follower, span_warning("普赛顿不容不死者。"))
		return FALSE
	if(!istype(follower.patron, /datum/patron/old_god))
		to_chat(follower, span_warning("只有普赛顿的信徒才能在此裁决仪式上表态拥立。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/psydonian_tribunal/on_assent_accepted(mob/living/carbon/human/follower)
	follower.visible_message( \
		span_notice("[follower.real_name]在普赛顿裁决仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。普赛顿认可了你的判断。"))
	to_chat(invoker, span_notice("[follower.real_name]愿意拥立你。（[length(assenters)]/[TRIBUNAL_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/psydonian_tribunal/check_assent_threshold()
	if(length(assenters) >= TRIBUNAL_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/psydonian_tribunal/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了普赛顿裁决仪式！\n\n" + \
		"宗教审判所奉普赛顿之名，审判[SSticker.realm_name]的王座。\n\n" + \
		"信徒们已认可这一主张。\n\n" + \
		"若无人阻止，审判庭将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后宣判。", \
		"普赛顿裁决仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("信徒们已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/psydonian_tribunal/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"世间神明众多，唯有一位至善无瑕。普赛顿仍活着！\n\n" + \
		"奥塔瓦正教会的宗教审判所奉祂之名，宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，令这片土地重归秩序。\n\n" + \
		"[old_ruler_name]无力推翻裁决，注定被历史所遗弃，" + \
		"其权柄即刻废除。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("普赛顿已降下裁决。王座归你了。"))

/datum/usurpation_rite/psydonian_tribunal/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"普赛顿裁决仪式失败。[reason]生者的世界容不下死去的神。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("普赛顿裁决仪式失败。[reason]"))


/datum/usurpation_rite/psydonian_tribunal/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "普赛顿裁决仪式正在进行。已获[length(assenters)]/[TRIBUNAL_REQUIRED_ASSENTS]票拥立。"
		if(RITE_STAGE_CONTESTING)
			return "宗教审判所已认可[invoker?.real_name]的继位主张。审判庭即将宣判。"
	return null

/datum/usurpation_rite/psydonian_tribunal/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭普赛顿的裁决谋求王位。信徒们，请表态拥立或出手阻止。（[length(assenters)]/[TRIBUNAL_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "宗教审判所已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/datum/usurpation_rite/psydonian_tribunal/get_explanation()
	return {"<p>宗教审判所可以号召其他普赛顿信徒拥立自己，只要顶住各方反对，便能夺得王位。</p>\
<p><b>发起资格</b>　宗教审判所成员（审判官、赦罪师、正教徒）。</p>\
<p><b>拥立方式</b>　普赛顿信徒须齐聚王座附近，说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　只须获得<b>[TRIBUNAL_REQUIRED_ASSENTS]</b>名普赛顿信徒拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　只有普赛顿信徒可以发起或拥立。法外之徒可参与，不死者不得参与。</p>\
<p><b>成功后的政体</b>　审判领，由大审判官统治。</p>"}
