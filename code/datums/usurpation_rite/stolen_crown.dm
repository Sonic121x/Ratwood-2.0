/**
 * # Rite of the Stolen Crown

 * Matthios-themed usurpation rite. Ratwood specific made for bandits.

 * Design intent: Bandits already have a route through Popular Acclaim from AP, but that one needs the town behind them.
 * This is the free men's own path. A heist, not an election. A bandit must first STEAL the crown and keep it on
 * their person, then rally the free men (anyone bearing Matthios' blessing, TRAIT_COMMIE) at the throne.

 * Bands are(normally) small, so only a few voices are needed. The real cost is the heist itself, and holding the crown
 * through the contest. If the crown is taken from or dropped by the claimant at any point before the rite completes, it fails.
 * That gives the court clear counterplay, take back the crown, or kill the thief.

 * The undead have no place among the free men. Matthios' blessing is for the living.
 */

/datum/usurpation_rite/stolen_crown
	name = "窃冠仪式"
	desc = "凭出身得来的，也能靠双手夺走。千面者眼中，没有哪座王座神圣不可侵犯。唯有敢偷王冠的人，才配戴上它。"
	new_ruler_title = "自由民之王"
	new_ruler_title_f = "自由民女王"
	new_realm_type = "自由领"
	new_realm_type_short = "自由领"
	roundend_epilogue = "这顶王冠，未经继承，未经授予，也未经祝圣。它是偷来的。" + \
		"自由民坐上了贵族从前的席位，城堡金库里的钱财都成了马西奥斯神像前的供奉。" + \
		"有人说，千面者看见窃贼登上王座，放声大笑。" + \
		"可亲手夺来的王冠，也能被别人夺走，" + \
		"何况盗贼之间哪有什么信义可言。" + \
		"\n\n" + \
		"对窃贼而言，更糟的是谷地乃费伦提亚的封地，真正的王冠还戴在阿莱克西亚女王头上。" + \
		"正义女王绞死过的拦路强盗，有人犯下的罪比窃取她封臣的王位轻得多。" + \
		"如今，带着绞索的大军已经从王田出发。"
	/// The crown being watched; the rite fails the instant it leaves the invoker.
	var/obj/item/watched_crown
	/// Guards against failing more than once from a burst of crown movements.
	var/crown_lost = FALSE

/datum/usurpation_rite/stolen_crown/on_begin()
	watched_crown = SSroguemachine.crown
	if(watched_crown)
		RegisterSignal(watched_crown, COMSIG_MOVABLE_MOVED, PROC_REF(on_crown_moved))
		RegisterSignal(watched_crown, COMSIG_QDELETING, PROC_REF(on_crown_deleted))

/// Stops watching the crown for movement and deletion.
/datum/usurpation_rite/stolen_crown/proc/stop_watching_crown()
	if(watched_crown)
		UnregisterSignal(watched_crown, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
		watched_crown = null

/// Moving between hands, head and bags is fine, only fail once it is no longer on the invoker.
/datum/usurpation_rite/stolen_crown/proc/on_crown_moved(datum/source)
	SIGNAL_HANDLER
	if(crown_lost || stage < RITE_STAGE_GATHERING || stage >= RITE_STAGE_COMPLETE)
		return
	if(invoker && get_containing_mob(watched_crown) == invoker)
		return
	crown_lost = TRUE
	INVOKE_ASYNC(src, PROC_REF(fail), "[invoker?.real_name || "窃贼"]失去了偷来的王冠。")

/// Fails the rite if the watched crown is deleted, such as by being summoned away.
/datum/usurpation_rite/stolen_crown/proc/on_crown_deleted(datum/source)
	SIGNAL_HANDLER
	watched_crown = null
	if(crown_lost || stage >= RITE_STAGE_COMPLETE)
		return
	crown_lost = TRUE
	INVOKE_ASYNC(src, PROC_REF(fail), "有人从[invoker?.real_name || "窃贼"]身上召回了被盗的王冠。")

/datum/usurpation_rite/stolen_crown/cleanup()
	stop_watching_crown()
	return ..()

/// Only bandits who are carrying the crown. No undead.
/datum/usurpation_rite/stolen_crown/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!is_bandit(user))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	if(!has_crown(user))
		return FALSE
	return TRUE

/datum/usurpation_rite/stolen_crown/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请自由民在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[STOLEN_CROWN_REQUIRED_ASSENTS]票。务必随身携带王冠，一旦失去王冠，仪式就会失败。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/stolen_crown/on_gathering_timeout()
	fail("响应号召的自由民人数不足。")

/// Override: only those bearing Matthios' blessing may assent.
/datum/usurpation_rite/stolen_crown/can_assent(mob/living/carbon/human/supporter)
	if(HAS_TRAIT(supporter, TRAIT_ROTMAN) || (supporter.mob_biotypes & MOB_UNDEAD))
		to_chat(supporter, span_warning("马西奥斯只赐福生者。死者已经无物可偷了。"))
		return FALSE
	if(!HAS_TRAIT(supporter, TRAIT_COMMIE))
		to_chat(supporter, span_warning("只有蒙马西奥斯赐福的自由民才能在这场仪式上表态拥立。"))
		return FALSE
	return TRUE

// The crown must still be on the thief when each assent lands.
/datum/usurpation_rite/stolen_crown/accept_assent(mob/living/carbon/human/supporter)
	if(!has_crown(invoker))
		fail("有人从[invoker.real_name]手中夺回了被盗的王冠。")
		return FALSE
	return ..()

/datum/usurpation_rite/stolen_crown/on_assent_accepted(mob/living/carbon/human/supporter)
	supporter.visible_message( \
		span_notice("[supporter.real_name]在窃冠仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。自由万岁！"))
	to_chat(invoker, span_notice("[supporter.real_name]愿意拥立你。（[length(assenters)]/[STOLEN_CROWN_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/stolen_crown/check_assent_threshold()
	if(length(assenters) >= STOLEN_CROWN_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/stolen_crown/start_contesting()
	if(invoker && !has_crown(invoker))
		fail("有人从[invoker.real_name]手中夺回了被盗的王冠。")
		return
	return ..()

/datum/usurpation_rite/stolen_crown/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了窃冠仪式！\n\n" + \
		"[SSticker.realm_name]的王冠失窃了！窃贼正以千面者马西奥斯之名索取王位。\n\n" + \
		"自由民已表态拥立。\n\n" + \
		"若无人夺回王冠或击倒窃贼，领地的命运将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后尘埃落定。\n\n", \
		"窃冠仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("自由民已作出选择，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟，千万别丢了王冠。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/stolen_crown/complete()
	if(invoker && invoker.stat != DEAD && !has_crown(invoker))
		fail("有人从[invoker.real_name]手中夺回了被盗的王冠。")
		return
	return ..()

/datum/usurpation_rite/stolen_crown/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	// The base transfer_power() moves the crown to the floor; stop watching it first.
	stop_watching_crown()
	..()
	// Pardon the new ruler. Bandits get TRAIT_OUTLAW from their antag datum with TRAIT_GENERIC as the source.
	REMOVE_TRAIT(invoker, TRAIT_OUTLAW, TRAIT_GENERIC)
	GLOB.outlawed_players -= invoker.real_name
	// Crown the thief.
	var/obj/item/clothing/head/roguetown/crown/serpcrown/crown = SSroguemachine.crown
	if(crown)
		if(invoker.head && invoker.head != crown)
			invoker.dropItemToGround(invoker.head, TRUE)
		if(!invoker.equip_to_slot_if_possible(crown, SLOT_HEAD))
			invoker.put_in_hands(crown)
	priority_announce( \
		"凭出身得来的，如今已被人亲手夺走。\n\n" + \
		"自由民以千面者马西奥斯之名，" + \
		"宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]。谁有胆量偷走王冠，王冠就归谁！\n\n" + \
		"[old_ruler_name]连自己的王冠都保不住，足见其不配戴上王冠，" + \
		"其不义的统治就此终结。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("你凭本事偷来了王冠。王座也归你了。"))

/datum/usurpation_rite/stolen_crown/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"窃冠仪式失败。[reason]窃贼们的图谋暂时落空了。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("窃冠仪式失败。[reason]"))

/datum/usurpation_rite/stolen_crown/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "窃冠仪式正在进行。已有[length(assenters)]/[STOLEN_CROWN_REQUIRED_ASSENTS]名自由民表态拥立。"
		if(RITE_STAGE_CONTESTING)
			return "自由民已拥立[invoker?.real_name]。快夺回王冠，否则窃贼就要登基了。"
	return null

/datum/usurpation_rite/stolen_crown/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭偷来的王冠谋求王位。请表态拥立或出手阻止。（[length(assenters)]/[STOLEN_CROWN_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "自由民已作出选择。[invoker?.real_name]将在[remaining]后登基。快夺回王冠或阻止继位！"
	return null

/// TRUE if the user is a bandit, by job or antagonist datum.
/datum/usurpation_rite/stolen_crown/proc/is_bandit(mob/living/carbon/human/user)
	if(user.job == "Bandit")
		return TRUE
	if(user.mind?.has_antag_datum(/datum/antagonist/bandit))
		return TRUE
	return FALSE

/// TRUE if the crown is anywhere on the mob (worn, held, or in their bags).
/datum/usurpation_rite/stolen_crown/proc/has_crown(mob/living/carbon/human/user)
	if(!user)
		return FALSE
	var/obj/item/crown = SSroguemachine.crown
	if(!crown)
		return FALSE
	return get_containing_mob(crown) == user

/datum/usurpation_rite/stolen_crown/get_explanation()
	return {"<p>偷得王冠的自由民，可在同伴的拥立下，以马西奥斯之名争夺王位。</p>\
<p><b>发起资格</b>　随身携带或戴着失窃王冠的自由民。</p>\
<p><b>拥立方式</b>　蒙马西奥斯赐福的自由民及其信徒须聚集在王座附近，说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[STOLEN_CROWN_REQUIRED_ASSENTS]</b>名自由民拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒，<b>始终随身携带王冠</b>，直至争夺结束。你将获加冕，并获赦免，不再是法外之徒。</p>\
<p><b>限制</b>　不死者不得发起或拥立。王冠一旦离身，仪式立即失败。</p>\
<p><b>成功后的政体</b>　自由领，由自由民之王或自由民女王统治。</p>"}
