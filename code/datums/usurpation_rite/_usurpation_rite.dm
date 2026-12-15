/**
 * # Usurpation Rite
 *
 * Base datum for rites of succession.
 *
 * Flow:
 * 1. Invoked at the titan/throat via "I ascend"
 * 2. GATHERING: Invoker is seated; supporters fulfill the rite condition
 * 3. CONTESTING: Conditions met; opponents can stop the rite by force
 * 4. COMPLETE: Power transfers to the invoker
 */
/datum/usurpation_rite
	var/name = "篡位仪式"
	var/desc = "一场争夺王位的仪式。"
	/// Fallback rite menu text. Rites override get_explanation() instead.
	var/explanation = "一场继位仪式。"
	/// Current RITE_STAGE_* of this rite.
	var/stage = RITE_STAGE_INACTIVE
	/// The claimant who started the rite.
	var/mob/living/carbon/human/invoker
	/// The throne this rite is held at.
	var/obj/structure/roguethrone/throne
	/// Assoc list of everyone who has assented, supporter = TRUE.
	var/list/assenters
	/// Timer for the current phase: the gathering timeout, or the contest's completion.
	var/phase_timer_id
	/// Ruler title if the rite succeeds.
	var/new_ruler_title = "大公"
	/// Feminine ruler title if the rite succeeds.
	var/new_ruler_title_f = "大公夫人"
	/// Formal realm type if the rite succeeds, such as "Grand Duchy".
	var/new_realm_type = "大公国"
	/// Short realm type for casual references, such as "Duchy".
	var/new_realm_type_short = "公国"
	/// Whoever is seated on the throne contesting the rite with 'stop ascent'.
	var/mob/living/carbon/human/contester
	/// Timer for the current counter-claim.
	var/contester_timer_id
	/// Contest time left. Saved while a counter-claim pauses the contest.
	var/contest_time_remaining = 0
	/// Counts down the contest. Restarted with the saved time when a counter-claim ends.
	COOLDOWN_DECLARE(contest_cooldown)
	/// Optional epilogue text shown at round end if this rite completed successfully.
	var/roundend_epilogue
	/// Sound played when the contest begins.
	var/sound_contesting = 'sound/misc/usurpation/rite_contesting.ogg'
	/// Sound played when the rite succeeds.
	var/sound_victory = 'sound/misc/usurpation/rite_victory.ogg'
	/// Sound played when the rite fails during the contest.
	var/sound_failure = 'sound/misc/usurpation/rite_failure.ogg'

/datum/usurpation_rite/New()
	. = ..()
	assenters = list()

/datum/usurpation_rite/Destroy()
	cleanup()
	return ..()

/// Whether the user may start this rite. Decides eligibility in the titan's menu, so it must not change rite state.
/datum/usurpation_rite/proc/can_invoke(mob/living/carbon/human/user)
	if(!istype(user))
		return FALSE
	if(user.stat != CONSCIOUS)
		return FALSE
	if(SSticker.rulermob == user)
		return FALSE
	return TRUE

/// Starts the rite for the invoker. Called by the titan once a rite is chosen.
/datum/usurpation_rite/proc/begin(mob/living/carbon/human/user)
	invoker = user
	throne = GLOB.king_throne
	stage = RITE_STAGE_GATHERING
	RegisterSignal(invoker, list(COMSIG_QDELETING, COMSIG_MOB_DEATH), PROC_REF(on_invoker_death))
	on_begin()
	start_gathering()

/// Hook for setup when the rite begins, before gathering starts.
/datum/usurpation_rite/proc/on_begin()
	return

/// Enters the gathering stage, where supporters speak their assent.
/datum/usurpation_rite/proc/start_gathering()
	stage = RITE_STAGE_GATHERING
	on_gathering_started()

/// Hook for the gathering stage. By default, starts the gathering timeout.
/datum/usurpation_rite/proc/on_gathering_started()
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/// Called if not enough assent is gathered in time.
/datum/usurpation_rite/proc/on_gathering_timeout()
	fail("领地内拥立你的贵族人数不足。")

/// Shared assent checks. Rites override can_assent() for who qualifies, and accept_assent() for the final step.
/datum/usurpation_rite/proc/try_assent(mob/living/carbon/human/supporter)
	if(stage != RITE_STAGE_GATHERING)
		return FALSE
	if(!istype(supporter))
		return FALSE
	if(supporter.stat != CONSCIOUS)
		return FALSE
	if(supporter == invoker)
		to_chat(supporter, span_warning("你不能拥立自己。"))
		return FALSE
	if(!can_assent(supporter))
		return FALSE
	if(assenters[supporter])
		to_chat(supporter, span_warning("你已经表态拥立了。"))
		return FALSE
	if(!throne || supporter.z != throne.z || get_dist(supporter, throne) > RITE_ASSENT_RANGE) // 自定义修改：仅允许王座所在楼层的支持者表态
		return FALSE
	return accept_assent(supporter)

/// Whether the supporter may assent. Tells them why not if they can't. By default, only nobles who aren't outlaws or undead.
/datum/usurpation_rite/proc/can_assent(mob/living/carbon/human/supporter)
	if(!HAS_TRAIT(supporter, TRAIT_NOBLE))
		to_chat(supporter, span_warning("只有身具贵族血统的人才能表态拥立。"))
		return FALSE
	if(HAS_TRAIT(supporter, TRAIT_OUTLAW))
		to_chat(supporter, span_warning("阿斯特拉塔唾弃秩序之外的人。"))
		return FALSE
	if(HAS_TRAIT(supporter, TRAIT_ROTMAN) || (supporter.mob_biotypes & MOB_UNDEAD))
		to_chat(supporter, span_warning("日光之下没有活死人的容身之处。"))
		return FALSE
	return TRUE

/// Records a valid assent and checks whether the threshold is met.
/datum/usurpation_rite/proc/accept_assent(mob/living/carbon/human/supporter)
	assenters[supporter] = TRUE
	on_assent_accepted(supporter)
	check_assent_threshold()
	return TRUE

/// Rite menu text. Rites override this so the numbers in it come from the defines.
/datum/usurpation_rite/proc/get_explanation()
	return explanation

/// Contest time left in deciseconds. Frozen while a counter-claim pauses the contest.
/datum/usurpation_rite/proc/get_contest_time_left()
	if(contester)
		return contest_time_remaining
	return COOLDOWN_TIMELEFT(src, contest_cooldown)

/// Contest time left as "N seconds", or "moments" once it runs out.
/datum/usurpation_rite/proc/get_contest_time_left_text()
	var/time_left = get_contest_time_left()
	if(time_left <= 0)
		return "片刻"
	return "[round(time_left / (1 SECONDS))]秒"

/// Hook for messages once an assent is recorded.
/datum/usurpation_rite/proc/on_assent_accepted(mob/living/carbon/human/noble)
	return

/// Uses tgui_alert as anti-vampire force-say protection. Accepts both the ruler and regent.
/datum/usurpation_rite/proc/try_abdication(mob/living/carbon/human/ruler)
	if(stage >= RITE_STAGE_CONTESTING)
		return FALSE
	if(ruler == invoker)
		to_chat(ruler, span_warning("你不能退位让给自己。"))
		return FALSE
	var/is_ruler = (SSticker.rulermob == ruler)
	var/is_regent = (SSticker.regentmob == ruler)
	if(!is_ruler && !is_regent)
		return FALSE
	if(!throne || ruler.z != throne.z || get_dist(ruler, throne) > RITE_ASSENT_RANGE) // 自定义修改：仅允许在王座所在楼层申请退位
		return FALSE
	var/confirm = tgui_alert(ruler, "确定要退位吗？仪式将直接进入争夺阶段。", "退位", list("退位", "取消")) == "退位" ? "Abdicate" : "Cancel"
	if(confirm != "Abdicate")
		return FALSE
	if(QDELETED(ruler) || ruler.stat != CONSCIOUS)
		return FALSE
	if(SSticker.rulermob != ruler && SSticker.regentmob != ruler)
		return FALSE
	if(stage >= RITE_STAGE_CONTESTING || !throne || throne.active_rite != src || ruler.z != throne.z || get_dist(ruler, throne) > RITE_ASSENT_RANGE) // 自定义修改：退位确认后复核原仪式仍在进行且角色仍在王座附近
		return FALSE
	start_contesting()
	return TRUE

/// Starts the contest once enough assent has been gathered.
/datum/usurpation_rite/proc/check_assent_threshold()
	return

/// Enters the contest stage. Fails the rite if the claimant is down or the throne is gone.
/datum/usurpation_rite/proc/start_contesting()
	if(!invoker || invoker.stat != CONSCIOUS)
		fail("争夺尚未开始，争位者就已倒下。")
		return
	if(!throne)
		fail("王座已被摧毁。")
		return
	stage = RITE_STAGE_CONTESTING
	deltimer(phase_timer_id)
	contest_time_remaining = RITE_CONTEST_DURATION
	COOLDOWN_START(src, contest_cooldown, RITE_CONTEST_DURATION)
	on_contesting_started()

/// Hook for the contest stage. By default, starts the completion timer.
/datum/usurpation_rite/proc/on_contesting_started()
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/// Called when the contest ends. Succeeds if the claimant is alive, conscious and near the throne.
/datum/usurpation_rite/proc/complete()
	if(!invoker?.mind) // 自定义修改：争位者失去心智时终止仪式，避免移交权力时访问空职业记录
		fail("争位者不知所踪。")
		return
	if(invoker.stat == DEAD)
		fail("[invoker.real_name]已死，无法继位。")
		return
	if(invoker.stat != CONSCIOUS)
		fail("[invoker.real_name]在继位前失去了意识。")
		return
	if(!throne || invoker.z != throne.z || get_dist(invoker, throne) > RITE_CONTEST_PROXIMITY) // 自定义修改：争位者离开王座所在楼层时不得完成登基
		fail("胆怯的[invoker.real_name]放弃了王位。")
		return
	stage = RITE_STAGE_COMPLETE
	on_complete()
	cleanup()

/// Sets the round end epilogue and hands over power. Rites add their victory announcement.
/datum/usurpation_rite/proc/on_complete()
	if(roundend_epilogue)
		SSticker.roundend_epilogue = roundend_epilogue
	transfer_power()

/// Follows the same pattern as coronate_lord() in priest.dm.
/datum/usurpation_rite/proc/transfer_power()
	var/old_rulertype = SSticker.rulertype || "公爵"

	var/emeritus_title = "前任[old_rulertype]"
	for(var/mob/living/carbon/human/HL in GLOB.human_list)
		if(HL.mind?.assigned_role == "Grand Duke")
			HL.mind.assigned_role = "Towner"
		if(HL.job == "Grand Duke")
			HL.job = "Towner"
			HL.advjob = emeritus_title
			GLOB.lord_titles[HL.real_name] = emeritus_title

	// Must update display titles before set_ruler_mob() reads them
	var/datum/job/roguetown/lord_job = SSjob.GetJob("Grand Duke")
	if(lord_job)
		lord_job.display_title = new_ruler_title
		lord_job.f_title = new_ruler_title_f
		lord_job.total_positions = -1000 // Lock out the slot so no new one spawns

	SSticker.realm_type = new_realm_type
	SSticker.realm_type_short = new_realm_type_short

	invoker.mind.assigned_role = "Grand Duke"
	invoker.job = "Grand Duke"
	SSticker.set_ruler_mob(invoker)
	SSticker.regentmob = null
	removeomen(OMEN_NOLORD)

	// Yank the crown from whoever has it and drop it at the new ruler's feet
	var/obj/item/clothing/head/roguetown/crown/serpcrown/crown = SSroguemachine.crown
	if(crown)
		var/mob/holder = get_containing_mob(crown)
		if(holder && holder != invoker)
			if(ishuman(holder))
				var/mob/living/carbon/human/HH = holder
				HH.dropItemToGround(crown, TRUE)
				to_chat(HH, span_warning("一股无形的力量从你身上夺走了王冠！"))
			to_chat(invoker, span_notice("王冠凭空出现在你脚边。"))
		crown.forceMove(get_turf(invoker))

	var/realm = SSticker.realm_name || SSmapping.map_adjustment.realm_name
	// Imitate the text whenever a new Duke joins the game
	to_chat(world, "<b><span class='notice'><span class='big'>[invoker.real_name]现为[realm]的[SSticker.rulertype]。</span></span></b>")

/// Ends the rite in failure with the given reason.
/datum/usurpation_rite/proc/fail(reason)
	on_fail(reason)
	cleanup()

/// Hook for failure messages and announcements.
/datum/usurpation_rite/proc/on_fail(reason)
	return

/// Clears timers, signals and references, and frees the throne for a new rite.
/datum/usurpation_rite/proc/cleanup()
	cancel_counter_claim()
	if(phase_timer_id)
		deltimer(phase_timer_id)
		phase_timer_id = null
	if(invoker)
		UnregisterSignal(invoker, list(COMSIG_QDELETING, COMSIG_MOB_DEATH))
	if(throne)
		throne.active_rite = null
		throne = null
	invoker = null
	assenters = null

/// Fails the rite if the claimant dies or is deleted.
/datum/usurpation_rite/proc/on_invoker_death(datum/source)
	SIGNAL_HANDLER
	fail("争位者已倒下。")

/// Hook for when the claimant leaves the throne during gathering. Does nothing by default.
/datum/usurpation_rite/proc/on_invoker_unseated()
	return

/// Pauses the main contest timer while the counter-claim is active.
/datum/usurpation_rite/proc/start_counter_claim(mob/living/carbon/human/claimant)
	if(stage != RITE_STAGE_CONTESTING)
		return FALSE
	if(!istype(claimant))
		return FALSE
	if(claimant == invoker)
		return FALSE
	if(contester)
		to_chat(claimant, span_warning("已有人坐上王座，试图阻止继位。"))
		return FALSE
	contest_time_remaining = COOLDOWN_TIMELEFT(src, contest_cooldown)
	if(contest_time_remaining <= 0)
		return FALSE
	deltimer(phase_timer_id)
	phase_timer_id = null
	contester = claimant
	contester_timer_id = addtimer(CALLBACK(src, PROC_REF(on_counter_claim_complete)), RITE_COUNTER_CLAIM_DURATION, TIMER_STOPPABLE)
	on_counter_claim_started(claimant)
	return TRUE

/// Hook for messages when someone starts a counter-claim.
/datum/usurpation_rite/proc/on_counter_claim_started(mob/living/carbon/human/claimant)
	claimant.visible_message( \
		span_warning("[claimant.real_name]坐上王座，高喊“阻止登基！”仪式受到了挑战！"), \
		span_notice("你已占据王座。保持在座[RITE_COUNTER_CLAIM_DURATION / (1 MINUTES)]分钟即可阻止继位。仪式计时已暂停。"))
	to_chat(invoker, span_danger("[claimant.real_name]已坐上王座，试图阻止仪式！快把对方赶下去！"))

/// Ends an active counter-claim and resumes the contest timer.
/datum/usurpation_rite/proc/cancel_counter_claim()
	if(!contester)
		return
	if(contester_timer_id)
		deltimer(contester_timer_id)
		contester_timer_id = null
	var/mob/living/carbon/human/old_contester = contester
	contester = null
	on_counter_claim_cancelled(old_contester)
	if(stage == RITE_STAGE_CONTESTING && contest_time_remaining > 0)
		COOLDOWN_START(src, contest_cooldown, contest_time_remaining)
		phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), contest_time_remaining, TIMER_STOPPABLE)

/// Hook for messages when a counter-claim ends early.
/datum/usurpation_rite/proc/on_counter_claim_cancelled(mob/living/carbon/human/claimant)
	to_chat(claimant, span_warning("你离开了王座，未能阻止这场仪式。"))
	to_chat(invoker, span_notice("阻止登基的人已离开王座。"))

/// Fails the rite once a counter-claim is held for its full duration.
/datum/usurpation_rite/proc/on_counter_claim_complete()
	var/contester_name = contester?.real_name || "他人"
	contester_timer_id = null
	contester = null
	fail("[contester_name]夺回了王座。")

/// Status line shown when examining the throne. Null for none.
/datum/usurpation_rite/proc/get_status_text()
	return null

/// Line the throne speaks every RITE_ANNOUNCEMENT_INTERVAL. Null for none.
/datum/usurpation_rite/proc/get_periodic_announcement()
	return null

