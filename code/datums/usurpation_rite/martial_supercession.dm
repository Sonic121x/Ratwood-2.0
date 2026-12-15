/**
 * # Rite of Martial Supercession

 * Ravox-themed usurpation rite.

 * Design intent: A military junta in all but name to makes a disloyal garrison a threat. The retinue (Marshal, Knight, Squire) and garrison (Sergeant, Man at Arms) can invoke this to seize the throne by rallying anyone with Expert weapon skill, guards, veterans, mercenaries, adventurers. Requires 7 assents due to the relative abundance of combat-skilled characters, making it a broad coalition play.

 * Outlaws and the undead are explicitly excluded from this path, there's alternative paths for true antagonists.
 */
/datum/usurpation_rite/martial_supercession
	name = "尚武夺位仪式"
	desc = "守不住的王冠一文不值。统治者无力保卫领土之时，真正的勇士就该挺身而出，接过重任。"
	new_ruler_title = "大团长"
	new_ruler_title_f = "大团长"
	new_realm_type = "独立骑士团国"
	new_realm_type_short = "骑士团国"
	roundend_epilogue = "强者夺取了这片领土，" + \
		"自称秉持正义，奉拉沃克斯之名统治。" + \
		"相传世上最初的国王与王后皆是伟大的战士，" + \
		"他们靠征服赢得王位，又为守住王位而流血。" + \
		"可这位新任大团长能否守住领土，" + \
		"抵御内忧外患？" + \
		"这段统治将荣耀加身、暴虐成性，还是默默无闻，唯有时间能给出答案。" + \
		"\n\n" + \
		"谷地是费伦提亚的封地。早在宣誓效忠大团长之前，驻军便已向女王立下誓言。" + \
		"正义女王阿莱克西亚自己就是靠叛乱掌权的，她闻得出那股气味。" + \
		"在王田，她麾下的骑士已开始磨剑。"

/// Retinue and senior garrison can invoke. No outlaws or undead.
/datum/usurpation_rite/martial_supercession/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!(user.job in GLOB.retinue_positions) && !(user.job in list("Sergeant", "Man at Arms")))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_OUTLAW))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	return TRUE

/datum/usurpation_rite/martial_supercession/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请战斗技能达到专家级的战士在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[MARTIAL_REQUIRED_ASSENTS]票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/martial_supercession/on_gathering_timeout()
	fail("领地内拥立你的战士人数不足。")

/// Override: warriors assent, not nobles. Check Expert+ combat skill instead of TRAIT_NOBLE.
/datum/usurpation_rite/martial_supercession/can_assent(mob/living/carbon/human/warrior)
	if(!has_expert_combat_skill(warrior))
		to_chat(warrior, span_warning("只有战斗技能达到专家级的战士才能在此仪式上表态拥立。"))
		return FALSE
	if(HAS_TRAIT(warrior, TRAIT_OUTLAW))
		to_chat(warrior, span_warning("法外之徒不受律法约束，无权谈论正义。"))
		return FALSE
	if(HAS_TRAIT(warrior, TRAIT_ROTMAN) || (warrior.mob_biotypes & MOB_UNDEAD))
		to_chat(warrior, span_warning("亡者无法伸张正义。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/martial_supercession/on_assent_accepted(mob/living/carbon/human/warrior)
	warrior.visible_message( \
		span_notice("[warrior.real_name]在尚武夺位仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。拉沃克斯认可了你的声音。"))
	to_chat(invoker, span_notice("[warrior.real_name]愿意拥立你。（[length(assenters)]/[MARTIAL_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/martial_supercession/check_assent_threshold()
	if(length(assenters) >= MARTIAL_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/martial_supercession/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了尚武夺位仪式！\n\n" + \
		"奉战争与正义之神拉沃克斯之名，宣称应由自己执掌[SSticker.realm_name]的王座。\n\n" + \
		"战士议会已认可这一主张。\n\n" + \
		"若无人阻止，拉沃克斯将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后降下裁决。", \
		"尚武夺位仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("战士们已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/martial_supercession/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"守不住王座的人，不配坐在上面。\n\n" + \
		"战士议会奉拉沃克斯之名，" + \
		"宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，确立公正的法治。\n\n" + \
		"[old_ruler_name]无力阻止继位，已被判定不堪领袖之任，" + \
		"即刻褫夺其权柄。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("拉沃克斯钢铁般的目光落在你身上。王座归你了。"))

/datum/usurpation_rite/martial_supercession/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"尚武夺位仪式失败。[reason]利剑已归鞘。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("尚武夺位仪式失败。[reason]"))


/datum/usurpation_rite/martial_supercession/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "尚武夺位仪式正在进行。已有[length(assenters)]/[MARTIAL_REQUIRED_ASSENTS]名战士表态拥立。"
		if(RITE_STAGE_CONTESTING)
			return "战士议会已认可[invoker?.real_name]的继位主张。拉沃克斯的裁决即将降临。"
	return null

/datum/usurpation_rite/martial_supercession/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭武力谋求王位。战士们，请表态拥立或出手阻止。（[length(assenters)]/[MARTIAL_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "战士议会已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// Returns TRUE if the mob has Expert (4+) in any combat skill.
/datum/usurpation_rite/martial_supercession/proc/has_expert_combat_skill(mob/living/carbon/human/user)
	// Built once from the skill subsystem, so new combat skills are picked up automatically.
	var/static/list/combat_skills
	if(!combat_skills)
		combat_skills = list()
		for(var/skill_type in SSskills.all_skills)
			if(istype(SSskills.all_skills[skill_type], /datum/skill/combat))
				combat_skills += skill_type
	for(var/skill_type in combat_skills)
		if(user.get_skill_level(skill_type) >= SKILL_LEVEL_EXPERT)
			return TRUE
	return FALSE

/datum/usurpation_rite/martial_supercession/get_explanation()
	return {"<p>扈从或驻军成员可召集久经沙场的战士，争夺王位。</p>\
<p><b>发起资格</b>　扈从（骑士队长、执法官、骑士、侍从）或驻军中的军士长、府卫。</p>\
<p><b>拥立方式</b>　任一战斗技能达到专家级或更高的战士，可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[MARTIAL_REQUIRED_ASSENTS]</b>名战士拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　法外之徒与不死者不得发起或拥立。</p>\
<p><b>成功后的政体</b>　独立骑士团国，由大团长统治。</p>"}
