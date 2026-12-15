/**
 * # Rite of Golden Accord

 * Republic-coded usurpation rite. Subtly Matthios coded.

 * Design intent: Makes the merchant class a political threat. Makes steward an insider threat, and gives the Merchant in particular a path to the throne. Guildmaster and Bathmatron can also invoke it. No god is invoked, originally I intended for Matthios to be invoked but that would immediately make them valid in the eyes of everyone. So instead, any reference or accusation of heresy is tangential and this is framed as a purely secular assertion of commercial power.

 * The assenter needs 200 mammons in their bank account at the time of invocation / assent. (Not the invoker, that was too inconvenient from my own testing). Steward should have the easiest time by just assigning paper money to would be plotter, and merchant can hand out money. This means a Steward could in theory, stop such a plot easily through fining.

 * Not accessible to outlaws and undead.
 */

/datum/usurpation_rite/golden_accord
	name = "黄金盟约仪式"
	desc = "贵族血统、君权神授那一套早已过时。终结血统统治，建立共和国，让凭智慧与毅力致富的人也能登上王座！"
	new_ruler_title = "大执政官"
	new_ruler_title_f = "大执政官"
	new_realm_type = "共和国"
	new_realm_type_short = "共和国"
	roundend_epilogue = "羽笔终究胜过了利剑。" + \
		"旧秩序被推翻，一个民主繁荣的共和国取而代之。" + \
		"唯有凭自身本领积攒财富、德才兼备的市民，" + \
		"才有资格由同侪组成的议会推举登上王座。" + \
		"无论大执政官走到哪里，异端与马西奥斯信徒密谋的传言都如影随形。" + \
		"市民们却深知一个道理，" + \
		"权力属于能为领地带来繁荣的人！" + \
		"\n\n" + \
		"但谷地是费伦提亚的封地，封地不能靠投票摆脱女王的统治。" + \
		"王田宫中，正义女王阿莱克西亚还未断定此举是否构成叛乱。" + \
		"在她的朝堂上，金钱说话格外响亮。只要谷地按时缴纳什一税，她便能容忍。" + \
		"至少眼下如此。"

/// Steward, Merchant, Guildmaster, or Bathmaster with 200+ mammon. No outlaws or undead.
/datum/usurpation_rite/golden_accord/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(!(user.job in list("Steward", "Merchant", "Guildmaster", "Bathmaster")))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_OUTLAW))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	return TRUE

/datum/usurpation_rite/golden_accord/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请财产达标的市民在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[GOLDEN_REQUIRED_ASSENTS]票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/golden_accord/on_gathering_timeout()
	fail("领地内拥立你的市民人数不足。")

/// Override: citizens with bank accounts assent, not nobles.
/datum/usurpation_rite/golden_accord/can_assent(mob/living/carbon/human/burgher)
	if(get_total_wealth(burgher) < GOLDEN_REQUIRED_WEALTH)
		to_chat(burgher, span_warning("穷光蛋，你名下至少得有[GOLDEN_REQUIRED_WEALTH]枚玛门币才有资格表态拥立。"))
		return FALSE
	if(HAS_TRAIT(burgher, TRAIT_OUTLAW))
		to_chat(burgher, span_warning("法外之徒无权过问商事。"))
		return FALSE
	if(HAS_TRAIT(burgher, TRAIT_ROTMAN) || (burgher.mob_biotypes & MOB_UNDEAD))
		to_chat(burgher, span_warning("亡者无权缔约。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/golden_accord/on_assent_accepted(mob/living/carbon/human/burgher)
	burgher.visible_message( \
		span_notice("[burgher.real_name]在黄金盟约仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。账簿上记下了你的名字。"))
	to_chat(invoker, span_notice("[burgher.real_name]愿意拥立你。（[length(assenters)]/[GOLDEN_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/golden_accord/check_assent_threshold()
	if(length(assenters) >= GOLDEN_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/golden_accord/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了黄金盟约仪式！\n\n" + \
		"[SSticker.realm_name]的人民已作出选择。他们将建立商业共和国，推举[invoker.real_name]为首任大执政官！\n\n" + \
		"市民议会已认可这一主张。\n\n" + \
		"若无人阻止，盟约将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后正式缔结。", \
		"黄金盟约仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("市民已作出选择，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/golden_accord/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"权力属于能为领地带来繁荣的人。\n\n" + \
		"市民议会宣布[invoker.real_name]为[SSticker.realm_name]的合法[SSticker.rulertype]。一个商贸自由、繁荣兴旺的共和国就此诞生。\n\n" + \
		"[old_ruler_name]无力阻止继位，足见其治理无方，" + \
		"权威就此宣告破产。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("沉甸甸的钱币落在你的掌心。王座归你了。"))

/datum/usurpation_rite/golden_accord/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"黄金盟约仪式失败。[reason]账簿已合上。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("黄金盟约仪式失败。[reason]"))


/datum/usurpation_rite/golden_accord/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "黄金盟约仪式正在进行。已有[length(assenters)]/[GOLDEN_REQUIRED_ASSENTS]名市民表态拥立。"
		if(RITE_STAGE_CONTESTING)
			return "市民议会已认可[invoker?.real_name]的继位主张。盟约即将缔结。"
	return null

/datum/usurpation_rite/golden_accord/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭财力谋求王位。市民们，请表态拥立或出手阻止。（[length(assenters)]/[GOLDEN_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "市民议会已有定论。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// Returns the total mammon value on the mob's person plus their bank account.
/datum/usurpation_rite/golden_accord/proc/get_total_wealth(mob/living/carbon/human/user)
	var/total = 0
	// Count coins on person
	for(var/obj/item/roguecoin/coin in user.GetAllContents())
		total += coin.get_real_price()
	// Count bank account
	if(user in SStreasury.bank_accounts)
		total += SStreasury.bank_accounts[user]
	return total

/datum/usurpation_rite/golden_accord/get_explanation()
	return {"<p>这里无须祈求神明（果真如此吗……？），只看钱币的分量和掌钱人的意愿。</p>\
<p><b>发起资格</b>　宫廷总管、商人、工匠行会长或浴场主。他们掌管钱财，理当引领市民。</p>\
<p><b>拥立方式</b>　存款和随身钱币合计至少有[GOLDEN_REQUIRED_WEALTH]枚玛门币的人，可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[GOLDEN_REQUIRED_ASSENTS]</b>名市民拥立。人数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　法外之徒与不死者不得发起或拥立。</p>\
<p><b>成功后的政体</b>　共和国，由大执政官统治。</p>"}
