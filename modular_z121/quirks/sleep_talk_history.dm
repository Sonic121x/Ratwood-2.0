#define Z121_SLEEP_TALK_FILE "data/z121_sleep_talk.json"
#define Z121_SLEEP_TALK_ROUNDS 5
#define Z121_SLEEP_TALK_SAMPLE 100

GLOBAL_DATUM_INIT(z121_sleep_talk_history, /datum/z121_sleep_talk_history, new)

// 参考 Bubber 的 Poly 和 listen_and_repeat。本局样本不进入可复述的往局语录。
/datum/z121_sleep_talk_history
	var/list/rounds = list()
	var/list/phrases = list()
	var/list/sample = list()
	var/list/seen = list()
	var/list/input_spans = list()
	var/list/speech_args = list()
	var/list/sleep_spans = list()
	var/attempts = 0
	var/broadcasts = 0
	var/collecting = FALSE

/datum/z121_sleep_talk_history/proc/initialize()
	var/has_file = fexists(Z121_SLEEP_TALK_FILE)
	if(has_file && !load_rounds(safe_json_decode(file2text(Z121_SLEEP_TALK_FILE))))
		log_world("\[梦话\] 梦话语录库无法读取，本回合暂停收录并保留原文件 [Z121_SLEEP_TALK_FILE]。")
		return
	for(var/list/round_lines as anything in rounds)
		phrases |= round_lines
	collecting = TRUE
	RegisterSignal(SSdcs, COMSIG_GLOB_LIVING_SAY_SPECIAL, PROC_REF(on_spoken))
	SSticker.OnRoundend(CALLBACK(src, PROC_REF(save_round)))
	if(!has_file)
		log_world("\[梦话\] 未找到历史语录文件，本回合仅收录，正常结算时创建存档。")
	else if(!length(phrases))
		log_world("\[梦话\] 已加载 [length(rounds)] 个回合，语录库为空，本回合仅收录。")
	else
		log_world("\[梦话\] 加载完成，已读取 [length(rounds)] 个回合，共 [length(phrases)] 条可用语录。")

/datum/z121_sleep_talk_history/proc/valid_length(line)
	if(!istext(line))
		return FALSE
	var/size = length_char(line)
	return size >= 4 && size <= 80

/datum/z121_sleep_talk_history/proc/load_rounds(list/data)
	if(!islist(data) || data["version"] != 1)
		return FALSE
	var/list/saved = data["rounds"]
	if(!islist(saved) || length(saved) > Z121_SLEEP_TALK_ROUNDS)
		return FALSE
	for(var/list/round_lines as anything in saved)
		if(!islist(round_lines) || length(round_lines) > Z121_SLEEP_TALK_SAMPLE)
			return FALSE
		for(var/line in round_lines)
			if(!valid_length(line))
				return FALSE
	rounds = saved
	return TRUE

/datum/z121_sleep_talk_history/proc/save_round()
	if(!collecting)
		return
	collecting = FALSE
	UnregisterSignal(SSdcs, COMSIG_GLOB_LIVING_SAY_SPECIAL)
	log_world("\[梦话\] 本回合触发 [attempts] 次，成功发出 [broadcasts] 次。")
	// 没有合格发言的回合也占一格，使旧语录按实际回合数过期。
	rounds += list(sample)
	if(length(rounds) > Z121_SLEEP_TALK_ROUNDS)
		rounds.Cut(1, 2)
	var/encoded = json_encode(list("version" = 1, "rounds" = rounds))
	rustg_file_write(encoded, Z121_SLEEP_TALK_FILE)
	if(file2text(Z121_SLEEP_TALK_FILE) != encoded)
		log_world("\[梦话\] 梦话语录库写入失败，请检查 [Z121_SLEEP_TALK_FILE]。")
		return
	log_world("\[梦话\] 保存成功，本回合收录 [length(sample)] 条语录，现保留 [length(rounds)] 个回合。")

// 沿用真实发言链。独立的样式列表随声音传到广播出口，不会给听众添加可见标记。
/datum/z121_sleep_talk_history/proc/speak(mob/living/speaker, phrase, datum/language/language)
	var/list/spans = list()
	sleep_spans[speaker] = spans
	speaker.say(phrase, spans = spans, language = language, forced = /datum/quirk/z121_sleep_talk)
	// 项圈等机制可能提前截获发言，此时没有广播信号。
	sleep_spans -= speaker

// 保留原说话队列和口癖处理。直接调用 say() 的法术、系统和 NPC 不经过此入口。
/mob/living/say_verb(message as text)
	set name = "说话"
	set hidden = TRUE
	if(!client || !length(message) || GLOB.say_disabled || !GLOB.z121_sleep_talk_history.collecting || !SSticker.IsRoundInProgress())
		return ..()
	var/entry = trim(message)
	if(get_message_mode(entry) || SSradio.saymodes[get_key(entry)])
		return ..()
	// 受伤时输入框可能把未完成的内容强制送到普通说话入口。
	for(var/cry in client.tgui_say?.hurt_phrases)
		if(entry == cry || findtext(entry, "-[cry]"))
			return ..()
	clear_typing_indicator("sent")
	QUEUE_OR_CALL_VERB_FOR(VERB_CALLBACK(GLOB.z121_sleep_talk_history, TYPE_PROC_REF(/datum/z121_sleep_talk_history, player_say), src, message), SSspeech_controller)

/datum/z121_sleep_talk_history/proc/player_say(mob/living/speaker, message)
	if(QDELETED(speaker) || !speaker.client)
		return
	if(!collecting || input_spans[speaker])
		return speaker.say(message)
	// 每次调用带独立的样式列表，借用列表身份区分嵌套的自动发言，不添加显示标记。
	var/list/spans = list()
	input_spans[speaker] = spans
	RegisterSignal(speaker, COMSIG_MOB_SAY, PROC_REF(on_saying))
	. = speaker.say(message, spans = spans)
	UnregisterSignal(speaker, COMSIG_MOB_SAY)
	input_spans -= speaker
	speech_args -= speaker

/datum/z121_sleep_talk_history/proc/on_saying(mob/living/speaker, list/speech)
	SIGNAL_HANDLER
	if(speech[SPEECH_SPANS] == input_spans[speaker])
		speech_args[speaker] = speech

// 全局信号也会收到耳语和手语。只有这次玩家输入确实发出后，才按最终模式及正文收录。
/datum/z121_sleep_talk_history/proc/on_spoken(datum/source, atom/movable/speaker, message, list/spans)
	SIGNAL_HANDLER
	if(istype(speaker, /obj/item/bodypart/head/dullahan))
		var/obj/item/bodypart/head/dullahan/head = speaker
		speaker = head.original_owner
	if(!spans || !speaker)
		return
	if(sleep_spans[speaker] == spans)
		sleep_spans -= speaker
		broadcasts++
		if(broadcasts == 1)
			log_world("\[梦话\] 本回合首次梦话已成功发出。")
		return
	var/list/speech = speech_args[speaker]
	if(!speech || speech[SPEECH_SPANS] != spans || speech[SPEECH_MODE] || speech[SPEECH_MESSAGE] != message)
		return
	var/datum/language/language = speech[SPEECH_LANGUAGE]
	if(!language || (initial(language.flags) & SIGNLANG))
		return
	speech_args -= speaker
	var/static/regex/tags = regex(@"<[^>]*>", "g")
	var/line = trim(html_decode(tags.Replace(parsemarkdown_basic(message, limited = TRUE, barebones = TRUE), "")))
	if(!valid_length(line) || CHAT_FILTER_CHECK(line))
		return
	var/static/regex/punctuation = regex(@"^[\s　\x21-\x2f\x3a-\x40\x5b-\x60\x7b-\x7e，。！？、；：‘’“”「」『』（）【】《》—～…]+$")
	if(punctuation.Find(line))
		return
	sample_line(line)

/datum/z121_sleep_talk_history/proc/sample_line(line)
	// 对不同原句做蓄水池抽样。只为去重保留摘要，未入选的原句无需留存。
	var/key = md5(line)
	if(seen[key])
		return
	seen[key] = TRUE
	if(length(sample) < Z121_SLEEP_TALK_SAMPLE)
		sample += line
		return
	var/slot = rand(1, length(seen))
	if(slot <= Z121_SLEEP_TALK_SAMPLE)
		sample[slot] = line

#undef Z121_SLEEP_TALK_FILE
#undef Z121_SLEEP_TALK_ROUNDS
#undef Z121_SLEEP_TALK_SAMPLE
