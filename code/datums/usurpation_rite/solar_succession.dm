/**
# Rite of Solar Succession

The "legitimate" path to the throne, a noble council of peers under Astrata's authority.

Design intent: Enables insider threats within the ducal family or close advisors. The Prince
Heartfelt, Consort, Hand, Steward, Councillors, the Marshal and the Court Magician can all invoke this rite's easier version. Steward have an
overlap with Golden Accord but this is fine as they dip both end. I want to increase the threat
posed by the Steward, Hand and Councillor (Which is an off role for these two roles), especially
because of the prevalence of the greedy Steward / Hand character archetype. This should
encourage more plotting and backstabbing RP within the court.

Insideres can stage a palace coup with just 3 noble voices, e.g. convincing
3 of the 4 knights or hand or prince etc. is enough. Outsiders (any other noble) need a larger quorum of 5,
making it a harder but still viable path.

Non-resident nobles (foreign envoys, Heartfelt) count as half a vote each.
This serves as a backup mechanism if hyperwar thin the local nobility,
non-resident nobles can be brought in to fill the gap, but at reduced weight.

Outlaws and undead are shunned by Astrata outside of her order. They may not invoke or assent to this rite.
*/
/datum/usurpation_rite/solar_succession
	name = "烈日继位仪式"
	desc = "王座动摇之际，贵族有权挺身而出，重建秩序。不，贵族有此义务。"
	roundend_epilogue = "谷地贵族依照阿斯特拉塔赐予的古老权利，从同侪中推举了新领主。" + \
		"但谷地终究是费伦提亚的封地，谁能坐上王座，须看女王的意旨。" + \
		"王田宫中，正义女王阿莱克西亚正思量着这则消息。" + \
		"她信仰虔诚，这场仪式也确由阿斯特拉塔所立。可她深知，王冠既能被夺走一次，就能被夺走第二次。" + \
		"无论女王是承认新领主，还是下诏将其废黜，" + \
		"谷地的新主人最好记清自己该向谁屈膝。"

/datum/usurpation_rite/solar_succession/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!HAS_TRAIT(user, TRAIT_NOBLE))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_OUTLAW))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	return TRUE

/datum/usurpation_rite/solar_succession/on_gathering_started()
	var/required = get_required_assents()
	to_chat(invoker, span_notice("仪式开始。请贵族在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[required]票，外邦贵族每人计半票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/solar_succession/on_assent_accepted(mob/living/carbon/human/noble)
	var/weight = get_vote_weight(noble)
	var/voice_desc = weight >= SOLAR_VOTE_RESIDENT ? "一票" : "半票"
	noble.visible_message( \
		span_notice("[noble.real_name]在烈日继位仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。阿斯特拉塔认可了你的声音。"))
	to_chat(invoker, span_notice("[noble.real_name]愿意拥立你，计[voice_desc]。（[get_assent_total()]/[get_required_assents()]）"))

/datum/usurpation_rite/solar_succession/check_assent_threshold()
	if(get_assent_total() >= get_required_assents())
		start_contesting()

/datum/usurpation_rite/solar_succession/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了烈日继位仪式！\n\n" + \
		"奉秩序女神阿斯特拉塔之名，宣称应由自己执掌[SSticker.realm_name]的王座。\n\n" + \
		"领主议会已认可这一主张。\n\n" + \
		"若无人阻止，烈日将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后降下裁决。\n\n", \
		"烈日继位仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("议会已作出决断，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/solar_succession/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"唯有日落，黎明方能再临。\n\n" + \
		"在阿斯特拉塔的注视下，领主议会" + \
		"宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]，大权依序交接。\n\n" + \
		"[old_ruler_name]无力阻止继位，想必已失去太阳女神的眷顾，" + \
		"连同神授的统治之权！\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("阿斯特拉塔温暖的目光落在你身上。王座归你了。"))

/datum/usurpation_rite/solar_succession/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"烈日继位仪式失败。[reason]这场王位之争如落日般终结。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("烈日继位仪式失败。[reason]"))


/datum/usurpation_rite/solar_succession/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]借阿斯特拉塔的光辉谋求王位。诸位贵族，请表态拥立或出手阻止。（[get_assent_total()]/[get_required_assents()]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "领主议会已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/datum/usurpation_rite/solar_succession/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "烈日继位仪式正在进行。已获[get_assent_total()]/[get_required_assents()]票拥立。"
		if(RITE_STAGE_CONTESTING)
			return "领主议会已认可[invoker?.real_name]的继位主张。烈日的裁决即将降临。"
	return null

/// Returns the number of assent voices required based on the invoker's position.
/// Insiders need fewer (insider / diplomatic coup).
/datum/usurpation_rite/solar_succession/proc/get_required_assents()
	// Jobs that can stage the palace coup.
	var/static/list/insider_jobs = list("Consort", "Prince", "Hand", "Steward", "Councillor", "Marshal", "Court Magician")
	if((invoker.job in insider_jobs) || HAS_TRAIT(invoker, TRAIT_HEARTFELT))
		return SOLAR_REQUIRED_ASSENTS_INSIDER
	return SOLAR_REQUIRED_ASSENTS_OUTSIDER

/// Returns the vote weight for a noble: resident nobles count full, foreign nobles count half.
/datum/usurpation_rite/solar_succession/proc/get_vote_weight(mob/living/carbon/human/noble)
	if((noble.job in GLOB.foreign_positions) || HAS_TRAIT(noble, TRAIT_HEARTFELT))
		return SOLAR_VOTE_FOREIGNER
	return SOLAR_VOTE_RESIDENT

/// Returns the total assent vote weight accumulated so far.
/datum/usurpation_rite/solar_succession/proc/get_assent_total()
	var/total = 0
	for(var/mob/living/carbon/human/noble in assenters)
		total += get_vote_weight(noble)
	return total

/datum/usurpation_rite/solar_succession/get_explanation()
	return {"<p>贵族可在同侪拥立下继承王位。这一古老传统源自阿斯特拉塔所定的秩序。</p>\
<p><b>发起资格</b>　任何贵族。</p>\
<p><b>拥立方式</b>　贵族须齐聚王座附近，说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　大公家族成员（王配、王子）、宫廷要员（执政之手、宫廷总管、参议、执法官、宫廷法师）及与赤心有渊源者只需获得<b>[SOLAR_REQUIRED_ASSENTS_INSIDER]</b>票即可发动宫廷政变。其他贵族需获得<b>[SOLAR_REQUIRED_ASSENTS_OUTSIDER]</b>票。本地贵族每人计一票，外邦游历贵族每人只计半票。票数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　法外之徒和沾染不死气息者不得发起或拥立。</p>\
<p><b>成功后的政体</b>　大公国，由大公或大公夫人统治。</p>"}
