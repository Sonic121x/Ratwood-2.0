/**
 * # Rite of Eternal Dominion

 * Zizo-themed usurpation rite. (Ported from Azure Peak's "Rite of Progressive Dominion", re-flavored for Ratwood's Zizo.)

 * Design intent: A mirror of the Lunar Ascension. Zizo is the Lady of Ambition and the Necromantress, she who built an empire,
 * sacrificed its people to ascend, and bound the weak to eternal servitude. Those with arcyne power may lend their voice,
 * as may her Cabal and the undying who are bound to her. With the dead able to speak, it is technically one of the easiest
 * rites to gather assent for. But by invoking the most heretical and hated path, you are sure to draw everyone's ire -
 * good luck contesting the throne after that.

 * This is meant as the path for a lich, but they also have a path through Lunar Ascension. This one is easier if they
 * cannot gather enough mages, in exchange for making their claim to power far less palatable. It gives them a "win"
 * condition instead of just hyperwar, now they can rebuild Zizo's regime and roleplay a realm under the lich's rule.

 * Accessible to outlaws and undead, technically.
 */

/datum/usurpation_rite/progressive_dominion
	name = "永恒统御仪式"
	desc = "软弱谦卑之辈当权太久了！唯有怀着夺权的野心，死后仍决意紧握权柄的人，才配统治！"
	new_ruler_title = "总督"
	new_ruler_title_f = "总督"
	new_realm_type = "统御领"
	new_realm_type_short = "统御领"

/// Any trained mage (TRAIT_ARCYNE), any Zizite follower, or any undead, can invoke.
/datum/usurpation_rite/progressive_dominion/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	// Undead can invoke without arcyne training, they are bound to Zizo's will
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return TRUE
	// Zizite followers can invoke, Zizo is their goddess
	if(istype(user.patron, /datum/patron/inhumen/zizo))
		return TRUE
	// Living need T2+ arcyne training
	if(get_user_spell_tier(user) >= 2)
		return TRUE
	return FALSE

/datum/usurpation_rite/progressive_dominion/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请法师、齐佐信徒和不死者在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[DOMINION_REQUIRED_ASSENTS]票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/progressive_dominion/on_gathering_timeout()
	fail("响应缔造者召唤的人太少了。")

/// Override: mages, Zizite followers, and undead assent. Any arcyne skill, Zizo patron, OR undead status qualifies.
/datum/usurpation_rite/progressive_dominion/can_assent(mob/living/carbon/human/supporter)
	if(!is_qualified_voice(supporter))
		to_chat(supporter, span_warning("只有通晓奥术者、齐佐信徒或受不死之缚者，才能在此仪式上表态拥立。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/progressive_dominion/on_assent_accepted(mob/living/carbon/human/supporter)
	supporter.visible_message( \
		span_notice("[supporter.real_name]在永恒统御仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。野心驱使你如此。"))
	to_chat(invoker, span_notice("[supporter.real_name]愿意拥立你。（[length(assenters)]/[DOMINION_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/progressive_dominion/check_assent_threshold()
	if(length(assenters) >= DOMINION_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/progressive_dominion/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了永恒统御仪式！\n\n" + \
		"奉野心女神齐佐之名，宣称应由自己执掌[SSticker.realm_name]的王座。\n\n" + \
		"密教已认可这一主张。\n\n" + \
		"若无人阻止，领地的命运将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后成为定局。\n\n", \
		"永恒统御仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("密教已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/progressive_dominion/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	if(HAS_TRAIT(invoker, TRAIT_ROTMAN) || (invoker.mob_biotypes & MOB_UNDEAD))
		roundend_epilogue = \
			"驾驭骸骨之潮，足以征服一国。" + \
			"但亡者不能生育子嗣，他们的誓言也受制于他人的意志。" + \
			"活人，哪怕是那些低声念诵祂名讳的人，又能容忍不死者统治多久？" + \
			"\n\n" + \
			"谷地是费伦提亚的封地，女王曾以异端之罪烧死亲生父亲。" + \
			"正义女王阿莱克西亚绝不会容忍一具死尸坐上本应向她效忠的王座。" + \
			"王田已传出圣战的号召。"
	else
		roundend_epilogue = \
			"很久以前，一介凡人建立了帝国，又献祭臣民，升格为神。" + \
			"如今，祂的王朝在[SSticker.realm_name]重新奠基。" + \
			"齐佐啊！野心女神！永恒女王！" + \
			"每多一个灵魂投身您的大业，束缚您的锁链便脆弱一分！" + \
			"让谦卑者下跪！让无知者服役！" + \
			"让停滞不前者在我们脚下腐烂！" + \
			"[SSticker.realm_name]的[new_ruler_title][invoker.real_name]万岁！" + \
			"\n\n" + \
			"但[SSticker.realm_name]是费伦提亚的封地，女王曾以异端之罪烧死亲生父亲。" + \
			"正义女王阿莱克西亚绝不会容忍密教占据本应向她效忠的王座。" + \
			"王田已传出圣战的号召。"
	..()
	priority_announce( \
		"谦卑者屈膝，野心家崛起。\n\n" + \
		"密教奉野心女神齐佐之名，" + \
		"宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，以祂之名建立永恒的统治。\n\n" + \
		"[old_ruler_name]无力阻止继位，尽显软弱，" + \
		"统治权在缔造者的意志面前土崩瓦解。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("整个领地都屈服于你的野心。王座归你了。"))

/datum/usurpation_rite/progressive_dominion/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"永恒统御仪式失败。[reason]野心女神暂且仍受锁链束缚。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("永恒统御仪式失败。[reason]"))


/datum/usurpation_rite/progressive_dominion/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "永恒统御仪式正在进行。已获[length(assenters)]/[DOMINION_REQUIRED_ASSENTS]票拥立。"
		if(RITE_STAGE_CONTESTING)
			return "密教已认可[invoker?.real_name]的继位主张。永恒女王蠢蠢欲动。"
	return null

/datum/usurpation_rite/progressive_dominion/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]奉齐佐之名谋求王位。请表态拥立或出手阻止。（[length(assenters)]/[DOMINION_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "密教已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// Returns TRUE if the mob has any arcyne skill, is a Zizite follower, or is undead.
/datum/usurpation_rite/progressive_dominion/proc/is_qualified_voice(mob/living/carbon/human/user)
	if(get_user_spell_tier(user) >= 1)
		return TRUE
	if(istype(user.patron, /datum/patron/inhumen/zizo))
		return TRUE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return TRUE
	return FALSE

/datum/usurpation_rite/progressive_dominion/get_explanation()
	return {"<p>受过训练的法师、齐佐信徒或不死者，可奉野心女神之名，在渴望重建祂王朝的人拥立下谋取王位。</p>\
<p><b>发起资格</b>　施法阶位达到二阶的法师、齐佐信徒或不死者。</p>\
<p><b>拥立方式</b>　通晓奥术者、齐佐信徒或受不死之缚者，可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[DOMINION_REQUIRED_ASSENTS]</b>人拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　无。野心不分生者、不死者或法外之徒。</p>\
<p><b>成功后的政体</b>　统御领，由总督统治。</p>"}
