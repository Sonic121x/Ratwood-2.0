/**
 * # Rite of Sacred Supercession.

 * Church / Astrata themed usurpation rite.

 * Design intent: This is meant to give the Church an internal path to taking over power, and is only accessible to them as a result. It requires membership of in the town Church faction to invoke. Anyone who is a clergy (I.e. miracles access) can assent, and like the noble counterpart, wanderers / adventurers can also serve as a backup (In fact, given Church's lack of number you probably want adventurers on your side not just to reach the assent threshold but to fight the retinue if needed). Bishop, Duke conflict is probably the most common internal conflict (alongside Inquisition and Everyone) especially when the Grand Duke runs a gimmick or tyrannical law. This should encourage some follow through on conflicts and start shifting AP players mindset to "Can I coup?"

 * The epilogue implies an impending war with Otava, for breaking the status quo and the balance of power. But we don't want admins or events to actually diminish the impact within the round, so it is implied to be a threat from the outside after the week is over (and the round reset).

 * Not accessible to outlaws and undead, of course.
 */
/datum/usurpation_rite/sacred_supercession
	name = "神授夺位仪式"
	desc = "当君王无力维护神圣秩序，信徒就必须行动。纵使心有不愿，教会也须接掌世俗大权，引领信众重归正途。"
	new_ruler_title = "采邑主教"
	new_ruler_title_f = "采邑女主教"
	new_realm_type = "主教领"
	new_realm_type_short = "主教领"
	roundend_epilogue = "阿斯特拉塔的神圣秩序得以恢复，却有了些许变化。" + \
		"在大多数信徒的记忆里，格里莫里亚各国向来由贵胄统治。" + \
		"他们的权威源于阿斯特拉塔的神性，却从不直接行使祂的神力。" + \
		"如今，教会亲自坐上了王座。" + \
		"让一人兼掌世俗与信仰大权，果真是阿斯特拉塔的旨意吗？" + \
		"太阳女神沉默不语，或许祂已默许了这新的秩序。" + \
		"\n\n" + \
		"然而谷地是费伦提亚的封地，女王对阿斯特拉塔的虔诚不逊于任何神父。" + \
		"王田宫中，正义女王阿莱克西亚左右为难。" + \
		"信仰告诉她，封臣未能恢复的秩序，阿斯特拉塔的仆人做到了。" + \
		"王冠提醒她，有位神父夺走了本该由她授予的王位。" + \
		"格伦泽尔霍夫特教廷将敦促她赐福新政权，" + \
		"奥塔瓦则将注视着十神教会每夺下一张王座，胆子就更大一分。" + \
		"新统治者或许自认只须向阿斯特拉塔负责。" + \
		"同样跪拜这位女神的女王，将裁定这究竟是虔诚还是傲慢。"

/// Any member of the Church of the Ten with a divine patron. No outlaws or undead.
/datum/usurpation_rite/sacred_supercession/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!(user.job in GLOB.church_positions))
		return FALSE
	if(!istype(user.patron, /datum/patron/divine))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_OUTLAW))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	return TRUE

/datum/usurpation_rite/sacred_supercession/on_gathering_started()
	var/required = BISHOPRIC_REQUIRED_ASSENTS
	to_chat(invoker, span_notice("仪式开始。请信徒在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[required]票，外邦神职人员每人计半票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/sacred_supercession/on_gathering_timeout()
	fail("领地内拥立你的信徒人数不足。")

/// Override: church faithful assent, not nobles. Must follow a divine patron. Church position OR T1+ Divine devotion.
/datum/usurpation_rite/sacred_supercession/can_assent(mob/living/carbon/human/faithful)
	if(!istype(faithful.patron, /datum/patron/divine))
		to_chat(faithful, span_warning("只有十神信徒才能在此仪式上表态拥立。"))
		return FALSE
	if(!is_qualified_faithful(faithful))
		to_chat(faithful, span_warning("只有受过圣职的教会成员或已证明自身虔诚的人才能表态拥立。"))
		return FALSE
	if(HAS_TRAIT(faithful, TRAIT_OUTLAW))
		to_chat(faithful, span_warning("阿斯特拉塔唾弃秩序之外的人。"))
		return FALSE
	if(HAS_TRAIT(faithful, TRAIT_ROTMAN) || (faithful.mob_biotypes & MOB_UNDEAD))
		to_chat(faithful, span_warning("日光之下没有活死人的容身之处。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/sacred_supercession/on_assent_accepted(mob/living/carbon/human/faithful)
	var/weight = get_vote_weight(faithful)
	var/voice_desc = weight >= BISHOPRIC_VOTE_RESIDENT ? "一票" : "半票"
	faithful.visible_message( \
		span_notice("[faithful.real_name]在神授夺位仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。阿斯特拉塔认可了你的虔诚。"))
	to_chat(invoker, span_notice("[faithful.real_name]愿意拥立你，计[voice_desc]。（[get_assent_total()]/[BISHOPRIC_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/sacred_supercession/check_assent_threshold()
	if(get_assent_total() >= BISHOPRIC_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/sacred_supercession/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了神授夺位仪式！\n\n" + \
		"为重建秩序与信仰，教会不得不奉秩序女神阿斯特拉塔之名，要求接掌[SSticker.realm_name]的王座！\n\n" + \
		"信徒们已认可这一主张。\n\n" + \
		"若无人阻止，烈日将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后降下裁决。", \
		"神授夺位仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("信徒们已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/sacred_supercession/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"旭日升起，照耀崭新的秩序。\n\n" + \
		"阿斯特拉塔的信徒宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，开启神圣的统治。\n\n" + \
		"[old_ruler_name]无力阻止继位，足见其信仰不坚，" + \
		"即刻收回神授的权柄。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("阿斯特拉塔的光辉为你加冕。王座归你了。"))

/datum/usurpation_rite/sacred_supercession/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"神授夺位仪式失败。[reason]这场王位之争如落日般终结。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("神授夺位仪式失败。[reason]"))


/datum/usurpation_rite/sacred_supercession/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "神授夺位仪式正在进行。已获[get_assent_total()]/[BISHOPRIC_REQUIRED_ASSENTS]票拥立。"
		if(RITE_STAGE_CONTESTING)
			return "信徒们已认可[invoker?.real_name]的继位主张。烈日的裁决即将降临。"
	return null

/datum/usurpation_rite/sacred_supercession/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]奉阿斯特拉塔的旨意谋求王位。信徒们，请表态拥立或出手阻止。（[get_assent_total()]/[BISHOPRIC_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "信徒们已作出决断。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// Returns TRUE if the mob qualifies: either a church position holder, or has T1+ Divine devotion.
/datum/usurpation_rite/sacred_supercession/proc/is_qualified_faithful(mob/living/carbon/human/user)
	if(user.job in GLOB.church_positions)
		return TRUE
	if(user.devotion?.level >= CLERIC_T1)
		return TRUE
	return FALSE

/// Returns the vote weight: resident faithful count full, foreign/wanderer count half.
/datum/usurpation_rite/sacred_supercession/proc/get_vote_weight(mob/living/carbon/human/faithful)
	if(faithful.job in GLOB.foreign_positions)
		return BISHOPRIC_VOTE_FOREIGNER
	return BISHOPRIC_VOTE_RESIDENT

/// Returns the total assent vote weight accumulated so far.
/datum/usurpation_rite/sacred_supercession/proc/get_assent_total()
	var/total = 0
	for(var/mob/living/carbon/human/faithful in assenters)
		total += get_vote_weight(faithful)
	return total

/datum/usurpation_rite/sacred_supercession/get_explanation()
	return {"<p>十神教会成员可奉神谕谋取王位。</p>\
<p><b>发起资格</b>　信奉十神之一的十神教会成员。</p>\
<p><b>拥立方式</b>　十神教会成员或虔诚等级达到一阶的十神信徒，可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[BISHOPRIC_REQUIRED_ASSENTS]</b>票拥立。外邦或游历的神职人员每人只计半票。票数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　只有十神信徒可发起或拥立。法外之徒与不死者不得参与。</p>\
<p><b>成功后的政体</b>　主教领，由采邑主教或采邑女主教统治。</p>"}
