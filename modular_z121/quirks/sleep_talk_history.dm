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
	var/collecting = FALSE

/datum/z121_sleep_talk_history/proc/initialize()
	if(fexists(Z121_SLEEP_TALK_FILE))
		if(!load_rounds(safe_json_decode(file2text(Z121_SLEEP_TALK_FILE))))
			log_world("梦话语录库无法读取，本回合暂停收录并保留原文件。")
			return
	for(var/list/round_lines as anything in rounds)
		phrases |= round_lines
	collecting = TRUE
	RegisterSignal(SSdcs, COMSIG_GLOB_LIVING_SAY_SPECIAL, PROC_REF(on_spoken))
	SSticker.OnRoundend(CALLBACK(src, PROC_REF(save_round)))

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
	// 没有合格发言的回合也占一格，使旧语录按实际回合数过期。
	rounds += list(sample)
	if(length(rounds) > Z121_SLEEP_TALK_ROUNDS)
		rounds.Cut(1, 2)
	var/encoded = json_encode(list("version" = 1, "rounds" = rounds))
	rustg_file_write(encoded, Z121_SLEEP_TALK_FILE)
	if(file2text(Z121_SLEEP_TALK_FILE) != encoded)
		log_world("梦话语录库写入失败，请检查 [Z121_SLEEP_TALK_FILE]。")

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
/datum/z121_sleep_talk_history/proc/on_spoken(datum/source, atom/movable/speaker, message)
	SIGNAL_HANDLER
	if(istype(speaker, /obj/item/bodypart/head/dullahan))
		var/obj/item/bodypart/head/dullahan/head = speaker
		speaker = head.original_owner
	var/list/speech = speech_args[speaker]
	if(!speech || speech[SPEECH_MODE] || speech[SPEECH_MESSAGE] != message)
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
