/datum/antagonist/bandit
	name = "强盗"
	roundend_category = "强盗"
	antagpanel_category = "强盗"
	job_rank = ROLE_BANDIT
	antag_hud_type = ANTAG_HUD_BANDIT
	antag_hud_name = "bandit_hud"
	confess_lines = list(
		"自由！！！",
		"我绝不会困死在你们的高墙里！",
		"我绝不会遵从你们的规矩！",
	)
	rogue_enabled = TRUE
	briefing_title = "你是自由民"
	briefing_flavour = "不知从哪天起，你从坐马车的人变成了劫马车的人。无论靠的是狠劲还是巧劲，如今你的画像已挂上当地旅店的墙，你的事迹也成了酒客们窃窃私语的谈资。你与自由民同住在隐秘的营地，王法鞭长莫及。你们敬奉交易之神马西奥斯，祂教导你们，少数人囤积的财富理应归众人所有。"
	briefing_explanation = "营地里的马西奥斯神像只收城里人的钱币，泽尼、兹利夸和泽纳。抢来的其他东西得先卖成玛门币。每笔献金都能让全伙人获得恩惠，凭此可向藏宝主宰换取武器、护甲和补给。神像吞下的钱币都计入共同宝藏，花掉恩惠也不会扣减。去抢劫、伏击、勒索、突袭，让整个领地都知道你们的厉害。"
	briefing_live_goals = TRUE
	/// Spendable at the Hoardmaster. Every offering by any bandit credits every connected bandit; a latejoiner starts with the hoard so far added.
	var/favor = 150
	/// Mammons' worth this bandit offered to the idol with their own hands
	var/personal_offered = 0
	/// Triumphs this bandit's player was paid for the hoard at round end. 0 on the lesser datum of a player who respawned as a new bandit.
	var/hoard_triumphs_awarded = 0

/datum/antagonist/bandit/examine_friendorfoe(datum/antagonist/examined_datum,mob/examiner,mob/examined)
	if(istype(examined_datum, /datum/antagonist/bandit))
		return span_boldnotice("又一位自由民。我的盟友。")

/datum/antagonist/bandit/on_gain()
	owner.special_role = "Bandit"
	//owner.assigned_role = "Bandit"
	// Every offering credits every bandit, so a latecomer starts with what they would hold had they been here all round
	favor += SSmapping.retainer.bandit_contribute
	forge_objectives()
	. = ..()
	equip_bandit()
	finalize_bandit()
	add_antag_hud(antag_hud_type, antag_hud_name, owner.current)

/datum/antagonist/bandit/on_removal()
	remove_own_antag_hud()
	return ..()

/datum/antagonist/bandit/proc/finalize_bandit()
	owner.current.playsound_local(get_turf(owner.current), 'sound/music/traitor2.ogg', 60, FALSE, pressure_affected = FALSE)
	var/mob/living/carbon/human/H = owner.current
	if(!istype(H.patron, /datum/patron/inhumen))
		H.set_patron(/datum/patron/inhumen/matthios)//If you're not of the Inhumen, we force you to worship Matthios.
	add_verb(H, /mob/proc/haltyell_exhausting)
	ADD_TRAIT(H, TRAIT_BANDITCAMP, TRAIT_GENERIC)
	ADD_TRAIT(H, TRAIT_SEEPRICES, TRAIT_GENERIC)
	ADD_TRAIT(H, TRAIT_COMMIE, TRAIT_GENERIC)
	ADD_TRAIT(H, TRAIT_OUTLAW, TRAIT_GENERIC)
	to_chat(H, span_alertsyndie("我是自由民！"))
/*
	to_chat(H, span_boldwarning("Long ago I did a crime worthy of my bounty being hung on the wall outside of the local inn. \
	I live now with fellow free men in reverence to MATTHIOS whose idol grants us boons and wishes when fed the money, treasures, and metals of the civilized wretches. \
	As a member of the free men, I worship MATTHIOS first and foremost, though I may have allegiance to other deities."))
*/

/datum/antagonist/bandit/proc/forge_objectives()
	for(var/tier in GLOB.bandit_hoard_tiers)
		// Owner is set after creation: passing it to New() would list every bandit among the Gods' Champions
		var/datum/objective/bandit_hoard/objective = new tier
		objective.owner = owner
		objectives += objective

/datum/antagonist/bandit/proc/move_to_spawnpoint()
	owner.current.forceMove(pick(GLOB.bandit_starts))

/datum/antagonist/bandit/proc/equip_bandit()

	owner.unknow_all_people()
	for(var/datum/mind/MF in get_minds())
		owner.become_unknown_to(MF)
	for(var/datum/mind/MF in get_minds("Bandit"))
		owner.i_know_person(MF)
		owner.person_knows_me(MF)

	return TRUE

/datum/antagonist/bandit/roundend_report()
	if(!owner)
		return
	var/the_name = owner.name
	if(ishuman(owner.current))
		var/mob/living/carbon/human/H = owner.current
		the_name = H.real_name
	to_chat(world, gold_if_top_offerer("<b>[the_name]</b> 是自由民，[offering_result_text()]"))

/// The gang's shared result, printed once above the bandits
/datum/antagonist/bandit/roundend_report_header()
	to_chat(world, "<span class='reallybig'><b>自由民</b></span>")
	to_chat(world, SSmapping.retainer.bandit_hoard_summary())

/// The top offerer is listed last
/datum/antagonist/bandit/roundend_sort_order()
	return paid_as_top_offerer() ? 1 : 0

/datum/antagonist/bandit/roundend_panel_category_line()
	return SSmapping.retainer.bandit_hoard_summary()

/datum/antagonist/bandit/roundend_panel_result_line()
	return gold_if_top_offerer(capitalize(offering_result_text()))

/// "personally offered N mammons", then the triumphs this bandit was paid at round end
/datum/antagonist/bandit/proc/offering_result_text()
	. = "亲手献上了 [personal_offered] 枚玛门币"
	if(!hoard_triumphs_awarded)
		return "[.]。"
	var/tier_triumphs = SSmapping.retainer.bandit_hoard_tier_triumphs()
	if(paid_as_top_offerer())
		return "[.]，获得 [tier_triumphs] 点凯旋，并赢得马西奥斯的青睐！另获 [BANDIT_TOP_OFFERER_TRIUMPHS] 点凯旋。"
	return "[.]，获得 [tier_triumphs] 点凯旋。"

/datum/antagonist/bandit/proc/gold_if_top_offerer(text)
	return paid_as_top_offerer() ? "<font color='#e6b422'>[text]</font>" : text

/// Top offerer and actually paid for it: FALSE on the lesser datum of a player who respawned as a new bandit
/datum/antagonist/bandit/proc/paid_as_top_offerer()
	return hoard_triumphs_awarded && is_top_offerer()

/// TRUE if the gang reached a tier, this bandit offered something, and no bandit offered more. Ties all count.
/datum/antagonist/bandit/proc/is_top_offerer()
	if(personal_offered <= 0 || !SSmapping.retainer.bandit_hoard_tier())
		return FALSE
	for(var/datum/antagonist/bandit/other in GLOB.antagonists)
		if(other.owner && other.personal_offered > personal_offered)
			return FALSE
	return TRUE

/// Triumphs this bandit earned from the hoard: the tier's, plus the top offerer's bonus
/datum/antagonist/bandit/proc/hoard_triumphs_owed()
	. = SSmapping.retainer.bandit_hoard_tier_triumphs()
	if(is_top_offerer())
		. += BANDIT_TOP_OFFERER_TRIUMPHS

/datum/antagonist/bandit/get_briefing_progress()
	return SSmapping.retainer.bandit_hoard_progress(list("你的献金：[personal_offered] 枚玛门币"))

//THE HOARD: one band-wide total, kept on the antag retainer

/// The hoard's progress bar for the briefing window (shape in /datum/antagonist/proc/get_briefing_progress), with lines under it
/datum/antag_retainer/proc/bandit_hoard_progress(list/lines)
	var/list/marks = list()
	for(var/datum/objective/bandit_hoard/tier as anything in GLOB.bandit_hoard_tiers)
		marks += list(list("at" = initial(tier.target_amount), "label" = initial(tier.tier_name)))
	var/datum/objective/bandit_hoard/top_tier = GLOB.bandit_hoard_tiers[length(GLOB.bandit_hoard_tiers)]
	return list(
		"label" = "自由民的共同宝藏",
		"value" = bandit_contribute,
		"max" = initial(top_tier.target_amount),
		"unit" = "枚玛门币",
		"marks" = marks,
		"lines" = lines,
	)

/// The highest hoard tier the band has reached, as its objective type, or null for none
/datum/antag_retainer/proc/bandit_hoard_tier()
	for(var/datum/objective/bandit_hoard/tier as anything in GLOB.bandit_hoard_tiers)
		if(bandit_contribute >= initial(tier.target_amount))
			. = tier

/// Triumphs for the highest tier reached (tiers are not additive), or 0
/datum/antag_retainer/proc/bandit_hoard_tier_triumphs()
	var/datum/objective/bandit_hoard/tier = bandit_hoard_tier()
	return tier ? initial(tier.triumph_count) : 0

/// One line with the gang's highest tier and total, green if any tier was reached
/datum/antag_retainer/proc/bandit_hoard_summary()
	var/datum/objective/bandit_hoard/tier = bandit_hoard_tier()
	if(tier)
		return "[span_greentext("自由民的宝藏已达「[initial(tier.tier_name)]」！")]（共掠得 [bandit_contribute] 枚玛门币）"
	return "[span_redtext("自由民未能攒够宝藏。")]（共掠得 [bandit_contribute] 枚玛门币）"

/// Adds an idol offering to the band's hoard and tells every bandit, announcing any tier newly reached
/datum/antag_retainer/proc/add_bandit_offering(mob/offerer, amount)
	var/datum/antagonist/bandit/offerer_datum = offerer.mind?.has_antag_datum(/datum/antagonist/bandit)
	if(offerer_datum)
		offerer_datum.personal_offered += amount
	if(!bandit_hoard_payout_queued)
		bandit_hoard_payout_queued = TRUE
		SSticker.OnRoundend(CALLBACK(src, PROC_REF(pay_bandit_hoard_triumphs)))
	var/old_tier = bandit_hoard_tier()
	bandit_contribute += amount
	var/datum/objective/bandit_hoard/new_tier = bandit_hoard_tier()
	for(var/mob/player in GLOB.player_list)
		var/datum/antagonist/bandit/bandit_datum = player.mind?.has_antag_datum(/datum/antagonist/bandit)
		if(!bandit_datum)
			continue
		bandit_datum.favor += amount
		to_chat(player, "<font color='yellow'>[offerer.name] 向神龛献上了 [amount] 枚玛门币！你现有 [bandit_datum.favor] 点恩惠，大家的宝藏共有 [bandit_contribute] 枚玛门币。</font>")
		if(new_tier != old_tier)
			to_chat(player, span_greentext("马西奥斯甚是满意。自由民的宝藏已达「[initial(new_tier.tier_name)]」！"))
			player.playsound_local(get_turf(player), 'sound/misc/triumph.ogg', 60, FALSE, pressure_affected = FALSE)

/**
 * Pays each bandit's player for the hoard, once, before the round-end report.
 * A player who respawned as a new bandit holds several datums: only their best one is paid, and only it says so at round end.
 */
/datum/antag_retainer/proc/pay_bandit_hoard_triumphs()
	var/list/best_by_ckey = list()
	for(var/datum/antagonist/bandit/bandit in GLOB.antagonists)
		if(!bandit.owner?.key)
			continue
		var/player_ckey = ckey(bandit.owner.key)
		var/datum/antagonist/bandit/best = best_by_ckey[player_ckey]
		// >= so a tie goes to the later datum (GLOB.antagonists is in creation order): the character they ended the round as
		if(!best || bandit.hoard_triumphs_owed() >= best.hoard_triumphs_owed())
			best_by_ckey[player_ckey] = bandit
	for(var/player_ckey in best_by_ckey)
		var/datum/antagonist/bandit/best = best_by_ckey[player_ckey]
		best.hoard_triumphs_awarded = best.hoard_triumphs_owed()
		if(best.hoard_triumphs_awarded)
			best.owner.adjust_triumphs(best.hoard_triumphs_awarded)

//ADMIN VIEW: the brigand goal, opened from the F6 antagonist panel

GLOBAL_DATUM_INIT(bandit_goal_view, /datum/bandit_goal_view, new)

/// Read-only briefing window for admins: the band's hoard, each tier, and every bandit's offerings and favor
/datum/bandit_goal_view

/datum/bandit_goal_view/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/datum/bandit_goal_view/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AntagBriefing", "自由民献金目标")
		ui.open()

/datum/bandit_goal_view/ui_static_data(mob/user)
	return list(
		"title" = "自由民献金目标",
		"flavour" = null,
		"explanation" = null, // the window heads this "Your Purpose", which reads wrongly for an admin
	)

/datum/bandit_goal_view/ui_data(mob/user)
	var/list/goals = list()
	for(var/datum/objective/bandit_hoard/tier as anything in GLOB.bandit_hoard_tiers)
		goals += list(list(
			"text" = "[initial(tier.tier_name)]：[initial(tier.target_amount)] 枚玛门币（每人 [initial(tier.triumph_count)] 点凯旋）",
			"completed" = SSmapping.retainer.bandit_contribute >= initial(tier.target_amount),
		))
	var/list/bandits = list()
	for(var/datum/antagonist/bandit/bandit in GLOB.antagonists)
		if(bandit.owner)
			bandits += bandit
	sortTim(bandits, GLOBAL_PROC_REF(cmp_bandit_offered_dsc))
	var/list/lines = list()
	for(var/datum/antagonist/bandit/bandit as anything in bandits)
		var/name = bandit.owner.current?.real_name || bandit.owner.name
		lines += "[name]（[bandit.owner.key || "无账号"]）：献金 [bandit.personal_offered]，恩惠 [bandit.favor]"
	if(!length(lines))
		lines += "本回合没有自由民。"
	return list(
		"goals" = goals,
		"progress" = SSmapping.retainer.bandit_hoard_progress(lines),
	)

/datum/bandit_goal_view/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "close")
		ui.close()
		return TRUE

/proc/cmp_bandit_offered_dsc(datum/antagonist/bandit/A, datum/antagonist/bandit/B)
	return B.personal_offered - A.personal_offered
