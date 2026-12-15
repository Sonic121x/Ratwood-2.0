/**
# Rite of Popular Acclaim

Secular populist usurpation rite.

Design Intent: Originally, I wanted a Matthios themed rite accessible to bandits, but realized that just made them even more valid in the eyes of others. And I really wanted to move away from the anachronistic marxist framing of Matthios in old roguetown lore. So instead, inspired by it, I made a purely secular rite that just so happens to be accessible to bandits. Thematically, this is about as close to the "Peasant Rebel" antagonist as I can get with this system, adjusted for AP where this antagonist class is dead and for our own environment.

Outlaws and bandits count DOUBLE for this, for the risk they take.

However, of all of the usurpation rites, this one takes the most voices, a total of TEN (10!!) weighted voices, but bandits and outlaws count as two voices each, so it can be achieved with just 5 actual people if they're all outlaws.

The dead has no voice in this. The world is not progressive enough for that.
*/

/datum/usurpation_rite/popular_acclaim
	name = "万民拥戴仪式"
	desc = "凭民意夺取王位。无须神明，无须天命，只需足够多的人为你发声。"
	new_ruler_title = "护民官"
	new_ruler_title_f = "护民官"
	new_realm_type = "共和国"
	new_realm_type_short = "共和国"
	roundend_epilogue = "人民已发声，旧秩序土崩瓦解。" + \
		"这片领土由人民治理，为人民谋福！" + \
		"民声即神谕！" + \
		"贵族尽可以说这是马西奥斯信徒的阴谋，" + \
		"人民却深知一个道理，" + \
		"权力属于敢于夺取它、" + \
		"又能赢得人民拥护的人！" + \
		"\n\n" + \
		"但谷地是费伦提亚的封地，而女王并未征询民意。" + \
		"王田宫中，正义女王阿莱克西亚读到护民官已取代她的封臣，面上波澜不惊。" + \
		"费伦提亚的粮食、道路和骑士都要经过她的直属领地。" + \
		"人民已发声。王室很快就会作答。"

/// Bandits, outlaws (including outlawed nobles), peasants, or sidefolk can invoke. No undead.
/datum/usurpation_rite/popular_acclaim/can_invoke(mob/living/carbon/human/user)
	if(!..())
		return FALSE
	if(HAS_TRAIT(user, TRAIT_ROTMAN) || (user.mob_biotypes & MOB_UNDEAD))
		return FALSE
	// Bandits and outlaws can invoke, including outlawed nobles
	if(user.job == "Bandit" || HAS_TRAIT(user, TRAIT_OUTLAW))
		return TRUE
	// Peasants and sidefolk can invoke
	if(user.job in GLOB.peasant_positions)
		return TRUE
	if(user.job in GLOB.sidefolk_positions)
		return TRUE
	return FALSE

/datum/usurpation_rite/popular_acclaim/on_gathering_started()
	to_chat(invoker, span_notice("仪式开始。请民众在王座附近说出“我愿拥立”。你须在[RITE_GATHERING_DURATION / (1 MINUTES)]分钟内获得[ACCLAIM_REQUIRED_ASSENTS]票，自由民与法外之徒每人计两票。现任统治者也可在王座附近说出“我愿退位”以示让位。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(on_gathering_timeout)), RITE_GATHERING_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/popular_acclaim/on_gathering_timeout()
	fail("你未能赢得足够的民众拥立。")

/// Override: anyone living can assent. Wide pool, weighted by outlaw status.
/datum/usurpation_rite/popular_acclaim/can_assent(mob/living/carbon/human/person)
	if(HAS_TRAIT(person, TRAIT_ROTMAN) || (person.mob_biotypes & MOB_UNDEAD))
		to_chat(person, span_warning("亡者无权过问生者之事。"))
		return FALSE
	return TRUE

/datum/usurpation_rite/popular_acclaim/on_assent_accepted(mob/living/carbon/human/person)
	var/weight = get_vote_weight(person)
	var/voice_desc = weight >= ACCLAIM_VOTE_OUTLAW ? "两票" : "一票"
	person.visible_message( \
		span_notice("[person.real_name]在万民拥戴仪式上表态拥立。"), \
		span_notice("你表明了拥立之意。众人听到了你的声音。"))
	to_chat(invoker, span_notice("[person.real_name]愿意拥立你，计[voice_desc]。（[get_assent_total()]/[ACCLAIM_REQUIRED_ASSENTS]）"))

/datum/usurpation_rite/popular_acclaim/check_assent_threshold()
	if(get_assent_total() >= ACCLAIM_REQUIRED_ASSENTS)
		start_contesting()

/datum/usurpation_rite/popular_acclaim/on_contesting_started()
	priority_announce( \
		"[invoker.real_name]发起了万民拥戴仪式！\n\n" + \
		"[SSticker.realm_name]的人民已作出选择。[invoker.real_name]将出任[SSticker.realm_name]的护民官。由人民治理，为人民谋福！\n\n" + \
		"若无人阻止，民意将在[RITE_CONTEST_DURATION / (1 MINUTES)]分钟后成为定局。\n\n", \
		"万民拥戴仪式", \
		sound_contesting)
	to_chat(invoker, span_notice("人民已作出选择，消息已传遍全境。在王座附近坚持[RITE_CONTEST_DURATION / (1 MINUTES)]分钟即可继位。你可以自由走动，切勿走远。"))
	phase_timer_id = addtimer(CALLBACK(src, PROC_REF(complete)), RITE_CONTEST_DURATION, TIMER_STOPPABLE)

/datum/usurpation_rite/popular_acclaim/on_complete()
	var/mob/living/old_ruler = SSticker.rulermob
	var/old_ruler_name = old_ruler?.real_name || "前任统治者"
	..()
	priority_announce( \
		"统治者当为百姓谋福。还有谁比百姓亲自推举的人更适合担此重任？\n\n" + \
		"[SSticker.realm_name]的人民宣布，众望所归的[invoker.real_name]是合法的[SSticker.rulertype]。\n\n" + \
		"[old_ruler_name]无力阻止继位，已失去人民的信任，" + \
		"即刻褫夺其权柄。\n\n" + \
		"[SSticker.realm_name]的[SSticker.rulertype][invoker.real_name]万岁！", \
		"新任[SSticker.rulertype]登基", \
		sound_victory)
	to_chat(invoker, span_notice("万民拥戴着你。王座归你了。"))

/datum/usurpation_rite/popular_acclaim/on_fail(reason)
	if(stage >= RITE_STAGE_CONTESTING)
		priority_announce( \
			"万民拥戴仪式失败。[reason]旧秩序暂时得以维系。", \
			"仪式失败", \
			sound_failure)
	if(invoker)
		to_chat(invoker, span_warning("万民拥戴仪式失败。[reason]"))


/datum/usurpation_rite/popular_acclaim/get_status_text()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "万民拥戴仪式正在进行。已获[get_assent_total()]/[ACCLAIM_REQUIRED_ASSENTS]票拥立。"
		if(RITE_STAGE_CONTESTING)
			return "人民已认可[invoker?.real_name]的继位主张。民意即将实现。"
	return null

/datum/usurpation_rite/popular_acclaim/get_periodic_announcement()
	switch(stage)
		if(RITE_STAGE_GATHERING)
			return "[invoker?.real_name]凭民意谋求王位。请表态拥立或出手阻止。（[get_assent_total()]/[ACCLAIM_REQUIRED_ASSENTS]票）"
		if(RITE_STAGE_CONTESTING)
			var/remaining = get_contest_time_left_text()
			return "人民已作出选择。[invoker?.real_name]将在[remaining]后登基。快来护卫或阻止继位！"
	return null

/// Returns the vote weight: outlaws/bandits count double, everyone else single.
/datum/usurpation_rite/popular_acclaim/proc/get_vote_weight(mob/living/carbon/human/person)
	if(person.job == "Bandit" || HAS_TRAIT(person, TRAIT_OUTLAW))
		return ACCLAIM_VOTE_OUTLAW
	return ACCLAIM_VOTE_CITIZEN

/// Returns the total assent vote weight accumulated so far.
/datum/usurpation_rite/popular_acclaim/proc/get_assent_total()
	var/total = 0
	for(var/mob/living/carbon/human/person in assenters)
		total += get_vote_weight(person)
	return total

/datum/usurpation_rite/popular_acclaim/get_explanation()
	return {"<p>民声即神谕。人民齐声呐喊之时，没有一张王座能抵挡他们。</p>\
<p><b>发起资格</b>　自由民、法外之徒（包括被放逐的贵族）、农民阶层或城镇边缘人士（疯子、流浪者、朝圣者、佣兵、老兵）。</p>\
<p><b>拥立方式</b>　任何活人均可在王座附近说出“我愿拥立”以示支持。</p>\
<p><b>成功条件</b>　须获得<b>[ACCLAIM_REQUIRED_ASSENTS]</b>票拥立。自由民与法外之徒赌上一切争取权利，每人计<b>两票</b>，其他人每人计一票。票数达标后将通告全境，进入争夺阶段。留在王座附近，存活并保持清醒直至争夺结束，即可登基。</p>\
<p><b>限制</b>　不死者不得发起或拥立。</p>\
<p><b>成功后的政体</b>　共和国，由护民官统治。</p>"}
