/**
 * # Rite of the Velvet Revel

 * Baotha-themed usurpation rite. Made for Ratwood.

 * Design intent: Baotha's virtues are Lust, Gluttony and Thrill-Seeking. Her sins are Chastity, Temperance and Gloom.
 * This rite takes the throne by SEDUCTION of the realm, not by force. The claimant throws a revel in the throne room,
 * and anyone who has given in to indulgence (drunk or high) may lend their voice. The sober have no say.
 * Temperance is a sin, after all.

 * The mechanic is intoxication, so it is a party, not a scene. Sex is present only as flavor. Nothing here
 * requires or checks for any ERP interaction.

 * Twist: if the ruler (or regent) joins the revel while intoxicated and assents, they have fallen to temptation,
 * and the rite skips straight to contestation. Their assent is confirmed with a prompt, to guard against force-say.
 */

/datum/usurpation_rite/velvet_revel
	name = "丝绒狂欢仪式"
	desc = "何必忍受滴酒不沾的宫廷里那股阴郁气？敞开酒窖，点燃火盆，让全境重温欲望的滋味。"
	new_ruler_title = "狂欢领主"
	new_ruler_title_f = "狂欢女领主"
	new_realm_type = "狂欢宫廷"
	new_realm_type_short = "宫廷"
	roundend_epilogue = "酒窖敞开，火盆点燃，全境的人都忘了当初为何要拒绝。" + \
		"狂欢宫廷里，美酒从不断流，粉尘像面包一样传来传去，" + \
		"城堡里的寝室也鲜少关门。" + \
		"但巴奥莎比谁都清楚盛宴过后有什么在等着众人。" + \
		"狂欢终会散场，情人终会离去，痛楚总会卷土重来。" + \
		"永远都不够。从一开始就注定如此。" + \
		"\n\n" + \
		"而这场狂欢会比寻常宴会散得更早。谷地乃费伦提亚的封地。" + \
		"二十年前，正义女王阿莱克西亚亲手把父亲绑在十字架上烧死，" + \
		"只因他受了巴奥莎的魅魔引诱。" + \
		"对封臣的宫廷，她更不会手软。" + \
		"王田的人们已经在搭火刑架了。"

/// Any follower of Baotha may invoke.
/datum/usurpation_rite/velvet_revel/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!istype(user.patron, /datum/patron/inhumen/baotha))
		return FALSE
	return TRUE

/datum/usurpation_rite/velvet_revel/on_gathering_started()
	to_chat(invoker, span_notice("狂欢开始。请醉酒或正受药物影响的人在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[REVEL_REQUIRED_ASSENTS]票。别吝惜你的美酒和粉尘。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/velvet_revel/on_gathering_timeout()
	fail("全境依然清醒。狂欢在阴郁中落幕。")

/// Override: only the intoxicated may assent. An intoxicated ruler or regent who assents falls to temptation.
/datum/usurpation_rite/velvet_revel/can_assent(mob/living/carbon/human/reveler)
	if(!is_intoxicated(reveler))
		to_chat(reveler, span_warning("你还太清醒，没法尽情狂欢。先喝上一杯吧。"))
		return FALSE
	return TRUE

// An intoxicated ruler or regent who assents falls to temptation instead.
/datum/usurpation_rite/velvet_revel/accept_assent(mob/living/carbon/human/reveler)
	if(SSticker.rulermob == reveler || SSticker.regentmob == reveler)
		return try_ruler_temptation(reveler)
	return ..()

/// The ruler has joined the party. Confirmed with a prompt, as with abdication, to guard against force-say.
/datum/usurpation_rite/velvet_revel/proc/try_ruler_temptation(mob/living/carbon/human/ruler)
	var/confirm = tgui_alert(ruler, "你就要投身狂欢了。仪式将直接进入争夺阶段。你确定吗？", "诱惑", list("纵情狂欢", "抵制诱惑")) == "纵情狂欢" ? "Indulge" : "Resist"
	if(confirm != "Indulge")
		return FALSE
	if(QDELETED(ruler) || ruler.stat != CONSCIOUS)
		return FALSE
	if(stage != RITE_STAGE_GATHERING || !throne || throne.active_rite != src || ruler.z != throne.z || get_dist(ruler, throne) > RITE_ASSENT_RANGE || !is_intoxicated(ruler)) // 自定义修改：确认后复核仪式、王座距离及醉酒或药物状态，避免过期响应触发争夺
		return FALSE
	if(SSticker.rulermob != ruler && SSticker.regentmob != ruler)
		return FALSE
	ruler.visible_message( \
		span_notice("[ruler.real_name]举杯加入了狂欢。"), \
		span_notice("你放纵了自己。当初何必抵抗呢？"))
	to_chat(invoker, span_notice("[ruler.real_name]没能抵住诱惑！"))
	start_contesting()
	return TRUE

/datum/usurpation_rite/velvet_revel/on_assent_accepted(mob/living/carbon/human/reveler)
	reveler.visible_message( \
		span_notice("[reveler.real_name]在丝绒狂欢仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。何乐而不为？这感觉真是妙不可言。"))
	to_chat(invoker, span_notice("[reveler.real_name]愿意拥立你。（[length(assenters)]/[REVEL_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/velvet_revel/check_assent_threshold()
	if(length(assenters) >= REVEL_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/velvet_revel/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了丝绒狂欢仪式！\n\n" + \
		"[SSticker.realm_name]的宫廷已沉醉于狂欢。有人正以放纵之女巴奥莎之名索取王位。\n\n" + \
		"狂欢者已表态拥立。\n\n" + \
		"若无人让众人清醒过来，[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后便将在狂欢中举行加冕礼。", \
		"丝绒狂欢仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("狂欢者已作出选择，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/velvet_revel/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"阴郁是罪，节制也是罪。今夜，全境一同忏悔。\n\n" + \
		"[SSticker.realm_name]的狂欢者以放纵之女巴奥莎之名，宣布[invoker.real_name]为合法的[SSticker.rulertype]，在美酒、烟雾与欢笑中为其加冕。\n\n" + \
		"[old_ruler_name]太过阴沉，留不住宫廷众人的心，已如一只空酒杯般被抛在身后。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("宫廷归你了，王座也是。愿狂欢永不散场。"))

/datum/usurpation_rite/velvet_revel/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"丝绒狂欢仪式失败。[reason]乐声停了，全境的人头痛欲裂地醒来。狂欢暂告一段落。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("丝绒狂欢仪式失败。[reason]"))

/datum/usurpation_rite/velvet_revel/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "丝绒狂欢正酣。已有[length(assenters)]/[REVEL_REQUIRED_ASSENTS]名狂欢者表态拥立。"
		if(RITE_STAGE_CONTESTING)
			return "狂欢者已拥立[invoker?.real_name]。加冕礼即将在狂欢中举行。"
	return null

/datum/usurpation_rite/velvet_revel/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]正在王座大厅举办狂欢宴。请纵情畅饮，表态拥立，或出手阻止。（[length(assenters)]/[REVEL_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "狂欢者已作出选择。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// TRUE if the mob is drunk or under the effect of any druqks.
/datum/usurpation_rite/velvet_revel/proc/is_intoxicated(mob/living/carbon/human/user)
	var/static/list/intoxicants = list(
		/datum/status_effect/buff/drunk,
		/datum/status_effect/buff/druqks,
		/datum/status_effect/buff/druqks/baotha,
		/datum/status_effect/buff/ozium,
		/datum/status_effect/buff/moondust,
		/datum/status_effect/buff/moondust_purest,
		/datum/status_effect/buff/herozium,
	)
	for(var/effect_type in intoxicants)
		if(user.has_status_effect(effect_type))
			return TRUE
	return FALSE

/datum/usurpation_rite/velvet_revel/get_explanation()
	return {"<p>巴奥莎的信徒可以引诱全境纵情享乐，借此夺取王位。办一场狂欢宴，让沉醉的人为你发声。</p>\
<p><b>发起资格</b>　巴奥莎的信徒。</p>\
<p><b>拥立方式</b>　任何醉酒或正受香料、粉尘等药物影响的人，都可在王座附近说出“我愿拥立”以示支持。清醒者无权表态。酒和药物由你提供。</p>\
<p><b>成功条件</b>　须获得<b>[REVEL_REQUIRED_ASSENTS]</b>名狂欢者拥立。若统治者或摄政在酒醉或药物作用下表态拥立，确认接受诱惑后，仪式将直接进入争夺阶段。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持意识直至争夺结束，即可登基。</p>\
<p><b>限制</b>　仅醉酒或正受上述药物影响的人可表态拥立。</p>\
<p><b>成功后的政体</b>　狂欢宫廷，由狂欢领主或狂欢女领主统治。</p>"}
