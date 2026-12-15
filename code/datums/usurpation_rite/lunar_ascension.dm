/**
 * # Rite of Lunar Ascension

 * Noc-themed usurpation rite.

 * Design intent: Makes the university a threat and give mage a unique path to usurp the throne without nobility. It requires six mages total (The invoker + 5 more to assent). So technically a full house university plus one can initiate a coup but good luck holding it. Its  existence and implicit threat may lend some weight to displeasing the university, and perhaps encourage in town conflict over magical law as couping to declare a magocracy is now a theoretical possibility in response to excessive restrictions on magic, especially with outsider / adventurer mage help.

 *(Witch Edit/Addition) Noc is also the god of Knowledge on RW, so scholars with Master-level Reading or higher may assent alongside mages.

 * Accessible to outlaws and undead, technically.

 */
/datum/usurpation_rite/lunar_ascension
	name = "皎月登基仪式"
	desc = "无知之辈的统治必须终结！唯有精通奥术、学识渊博的开明之士才配掌权！"
	new_ruler_title = "大魔导师"
	new_ruler_title_f = "大魔导师"
	new_realm_type = "法师国"
	new_realm_type_short = "法师国"
	roundend_epilogue = "数百年来，头一回有大魔导师" + \
		"无须阿斯特拉塔首肯，也不靠财富装点门面，便公然执政。" + \
		"法师们自诩开明，虔信者眼中却只有傲慢和异端。" + \
		"法师的统治会开创新的黄金时代，" + \
		"还是只在奥术烈焰吞噬领地前，绽放刹那光华？" + \
		"\n\n" + \
		"谷地是费伦提亚的封地。那里的女王曾烧死过异端，其中就有她的亲生父亲。" + \
		"正义女王阿莱克西亚自己也豢养法师，深知他们的能耐。" + \
		"大魔导师坐上了本应向她效忠的王座，她忍不了多久。"

/// Any mage with T2+ arcyne training can invoke, no noble blood required.
/datum/usurpation_rite/lunar_ascension/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(get_user_spell_tier(user) < 2)
		return FALSE
	return TRUE

/datum/usurpation_rite/lunar_ascension/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请受过奥术训练者或识字达到大师级的学者在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[LUNAR_REQUIRED_MAGES]票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/lunar_ascension/on_gathering_timeout()
	fail("领地内拥立你的法师和学者人数不足。")

/// Override: mages and scholars assent, not nobles. Any arcyne training, or Master-level Reading, qualifies.
/datum/usurpation_rite/lunar_ascension/can_assent(mob/living/carbon/human/mage)
	if(get_user_spell_tier(mage) < 1 && mage.get_skill_level(/datum/skill/misc/reading) < SKILL_LEVEL_MASTER)
		to_chat(mage, span_warning("只有受过奥术训练者或识字达到大师级的学者，才能在此仪式上表态拥立。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/lunar_ascension/on_assent_accepted(mob/living/carbon/human/mage)
	mage.visible_message( \
		span_notice("[mage.real_name]在皎月登基仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。诺克认可了你的声音。"))
	to_chat(invoker, span_notice("[mage.real_name]愿意拥立你。（[length(assenters)]/[LUNAR_REQUIRED_MAGES]）"))

/datum/usurpation_rite/lunar_ascension/check_assent_threshold()
	if(length(assenters) >= LUNAR_REQUIRED_MAGES)
		start_contesting()

/datum/usurpation_rite/lunar_ascension/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了皎月登基仪式！\n\n" + \
		"奉知识与魔法之神诺克之名，宣称应由自己执掌[SSticker.realm_name]的王座，为领地带来开明之治。\n\n" + \
		"魔导师与学者议会已认可这一主张。\n\n" + \
		"若无人阻止，皎月将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后降下裁决。",
		"皎月登基仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("博学之士已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/lunar_ascension/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"诺克赐予我们奥术，好让人类掌握自己的命运。\n\n" + \
		"在诺克的注视下，魔导师与学者议会宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，开启真正的开明之治。\n\n" + \
		"[old_ruler_name]无力阻止继位，足见其才智不足，" + \
		"统治之权亦如破晓时的星光般消散。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("诺克清冷的光辉洒在你身上。王座归你了。"))

/datum/usurpation_rite/lunar_ascension/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"皎月登基仪式失败。[reason]月亮移开了目光。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("皎月登基仪式失败。[reason]"))


/datum/usurpation_rite/lunar_ascension/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "皎月登基仪式正在进行。已有[length(assenters)]/[LUNAR_REQUIRED_MAGES]名法师或学者表态拥立。"
		if(RITE_STAGE_CONTESTING)
			return "魔导师与学者议会已认可[invoker?.real_name]的继位主张。皎月的裁决即将降临。"
	return null

/datum/usurpation_rite/lunar_ascension/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭诺克的智慧谋求王位。法师和学者们，请表态拥立或出手阻止。（[length(assenters)]/[LUNAR_REQUIRED_MAGES]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "魔导师与学者议会已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/datum/usurpation_rite/lunar_ascension/get_explanation()
	return {"<p>足够强大的法师可借奥术之力谋取王位，推翻君权神授的旧制。</p>\
<p><b>发起资格</b>　具备奥术训练特质、施法阶位达到二阶的法师。</p>\
<p><b>拥立方式</b>　受过任意等级奥术训练的法师或识字达到大师级的学者，可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[LUNAR_REQUIRED_MAGES]</b>名法师或学者拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>成功后的政体</b>　法师国，由大魔导师统治。</p>"}
