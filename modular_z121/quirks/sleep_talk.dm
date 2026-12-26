#define TRAIT_Z121_SLEEP_TALK "梦话"

/datum/quirk/z121_sleep_talk
	name = "梦话"
	desc = "我睡着后，偶尔会喃喃说出一些似曾相识的话。"
	custom_text = "睡着后每隔 15～30 秒，用自己当前的语言低声复述一句过往回合的玩家发言。周围 3 格内的人能听见。"
	point_cost = 0
	triumph_cost = 0
	added_traits = list(TRAIT_Z121_SLEEP_TALK)

/proc/register_z121_sleep_talk()
	var/datum/quirk/z121_sleep_talk/quirk = GLOB.quirks[/datum/quirk/z121_sleep_talk]
	GLOB.roguetraits[TRAIT_Z121_SLEEP_TALK] = quirk.desc
	GLOB.z121_sleep_talk_history.initialize()

// 计时器随这一次睡眠销毁。续睡不会重置间隔，醒来后再入睡会重新计时。
/datum/status_effect/incapacitating/sleeping/on_apply()
	. = ..()
	if(. && HAS_TRAIT(owner, TRAIT_Z121_SLEEP_TALK) && length(GLOB.z121_sleep_talk_history.phrases))
		schedule_sleep_talk()

/datum/status_effect/incapacitating/sleeping/proc/schedule_sleep_talk()
	addtimer(CALLBACK(src, PROC_REF(sleep_talk)), rand(15, 30) SECONDS, TIMER_DELETE_ME)

/datum/status_effect/incapacitating/sleeping/proc/sleep_talk()
	if(QDELETED(owner) || owner.stat == DEAD || owner.IsSleeping() != src || !HAS_TRAIT(owner, TRAIT_Z121_SLEEP_TALK))
		return
	if(duration != -1 && world.time >= duration)
		return
	schedule_sleep_talk()
	if(!owner.client || (owner.client.prefs.muted & MUTE_IC) || GLOB.say_disabled || !SSticker.IsRoundInProgress())
		return
	var/datum/language/language = owner.get_default_language()
	if(!language || (initial(language.flags) & SIGNLANG))
		return
	var/phrase = pick(GLOB.z121_sleep_talk_history.phrases)
	if(!owner.can_speak_vocal(phrase) || CHAT_FILTER_CHECK(phrase))
		return
	// 不把历史原句交给 say() 重新解释为频道、口令或一条新的玩家发言。
	var/voice = html_encode(owner.get_alt_name() || owner.GetVoice())
	var/datum/language/spoken = GLOB.language_datum_instances[language]
	var/clear_text = html_encode(phrase)
	var/garbled_text
	for(var/mob/listener in hearers(3, owner))
		if(listener == owner || !listener.client || !listener.can_hear() || is_hidden_from_ghosts(owner, listener))
			continue
		var/heard = clear_text
		if(!listener.has_language(language) && !listener.check_language_hear(language))
			if(!garbled_text)
				garbled_text = html_encode(spoken.scramble(phrase))
			heard = garbled_text
		listener.show_message(span_notice("[voice]在睡梦中喃喃道：「[heard]」"), MSG_AUDIBLE)

#undef TRAIT_Z121_SLEEP_TALK
