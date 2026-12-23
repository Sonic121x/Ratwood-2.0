#define TRAIT_Z121_SPEECH_HABIT "口癖"
#define Z121_SPEECH_HABIT_LIMIT 8

/datum/quirk/z121_speech_habit
	name = "口癖"
	desc = "无论是说话、喊话还是耳语，我都会在句首或句末带上自己的口头禅。"
	point_cost = 0
	triumph_cost = 0
	configurable = TRUE
	added_traits = list(TRAIT_Z121_SPEECH_HABIT)
	var/prefix = ""
	var/suffix = ""

/datum/quirk/z121_speech_habit/config_summary()
	return "句首：[length(prefix) ? html_encode(prefix) : "无"]　句末：[length(suffix) ? html_encode(suffix) : "无"]"

/datum/quirk/z121_speech_habit/configure(mob/user)
	var/new_prefix = input_piece(user, prefix, TRUE)
	if(isnull(new_prefix))
		return
	var/new_suffix = input_piece(user, suffix, FALSE)
	if(isnull(new_suffix))
		return
	prefix = new_prefix
	suffix = new_suffix

/datum/quirk/z121_speech_habit/proc/input_piece(mob/user, current, at_start)
	var/position = at_start ? "句首" : "句末"
	var/hint = at_start ? "例如「那个，」。" : "例如「喵」。问号和感叹号请留在发言中。"
	while(user?.client)
		// 输入框按 UTF-16 计数，留出空间让服务端按实际字符数校验并提示修改。
		var/value = tgui_input_text(user, "输入[position]口癖，最多 [Z121_SPEECH_HABIT_LIMIT] 个字符。[hint]留空可清除，取消则放弃本次修改。", name, current, max_length = Z121_SPEECH_HABIT_LIMIT * 2, encode = FALSE)
		if(isnull(value))
			return null
		value = trim(value)
		var/problem = validate_piece(value, at_start)
		if(!problem)
			return value
		current = value
		hint = problem

/// 存档和输入框都使用原始文本，显示时再由对应界面转义。
/datum/quirk/z121_speech_habit/proc/validate_piece(value, at_start)
	if(!istext(value) || length_char(value) > Z121_SPEECH_HABIT_LIMIT)
		return "请填写不超过 [Z121_SPEECH_HABIT_LIMIT] 个字符的文字。"
	if(!length(value))
		return
	var/static/regex/reserved = regex(@"[\x00-\x1F\x7F<>\[\]*]")
	if(reserved.Find(value))
		return "请使用单行纯文本，不要加入星号、方括号或尖括号。"
	if(at_start && (copytext_char(value, 1, 2) in list("#", ";", "%", ":", ".", ",", "@")))
		return "请不要以频道、语言或动作指令开头。"
	if(!at_start && say_tone(value) != "0")
		return "请把问号和感叹号留在发言中，以免改变语气或喊话距离。"
	if(CHAT_FILTER_CHECK(value))
		return "口癖含有角色聊天中禁止使用的词语。"

/datum/quirk/z121_speech_habit/save_config()
	return list("prefix" = prefix, "suffix" = suffix)

/datum/quirk/z121_speech_habit/load_config(list/data, list/S)
	if(!islist(data))
		return
	var/saved_prefix = istext(data["prefix"]) ? trim(data["prefix"]) : ""
	var/saved_suffix = istext(data["suffix"]) ? trim(data["suffix"]) : ""
	prefix = validate_piece(saved_prefix, TRUE) ? "" : saved_prefix
	suffix = validate_piece(saved_suffix, FALSE) ? "" : saved_suffix

/datum/quirk/z121_speech_habit/apply_to_human(mob/living/carbon/human/recipient)
	. = ..()
	if(length(prefix) || length(suffix))
		recipient.AddComponent(/datum/component/z121_speech_habit, prefix, suffix)

/// 只保留入场时的配置，切换存档或重新配置不会改变本轮角色。
/datum/component/z121_speech_habit
	dupe_mode = COMPONENT_DUPE_UNIQUE
	var/prefix
	var/suffix

/datum/component/z121_speech_habit/Initialize(new_prefix, new_suffix)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	prefix = new_prefix
	suffix = new_suffix

/datum/component/z121_speech_habit/RegisterWithParent()
	RegisterSignal(parent, SIGNAL_REMOVETRAIT(TRAIT_Z121_SPEECH_HABIT), PROC_REF(on_trait_removed))

/datum/component/z121_speech_habit/UnregisterFromParent()
	UnregisterSignal(parent, SIGNAL_REMOVETRAIT(TRAIT_Z121_SPEECH_HABIT))

/datum/component/z121_speech_habit/proc/on_trait_removed()
	SIGNAL_HANDLER
	qdel(src)

// 仅处理玩家主动输入的发言。法术和强制台词直接调用 say 或 whisper。
/mob/living/carbon/human/say_verb(message as text)
	set name = "说话"
	set hidden = TRUE
	var/datum/component/z121_speech_habit/habit = GetComponent(/datum/component/z121_speech_habit)
	if(habit)
		message = habit.format_message(message)
	return ..(message)

/mob/living/carbon/human/whisper_verb(message as text)
	set name = "耳语"
	set hidden = TRUE
	var/datum/component/z121_speech_habit/habit = GetComponent(/datum/component/z121_speech_habit)
	if(habit)
		message = habit.format_message(message, TRUE)
	return ..(message)

/// 保留说话模式、语言和自定义动词，交回原有发言队列处理口音、过滤和发送。
/datum/component/z121_speech_habit/proc/format_message(message, whisper = FALSE)
	var/mob/living/carbon/human/speaker = parent
	if(!istext(message) || !length(message) || length(message) >= MAX_MESSAGE_LEN || speaker.stat == DEAD)
		return message
	// 独立耳语命令由 whisper() 补上 #，解析时按同样的顺序识别频道和语言。
	var/original = whisper ? "#[message]" : message
	var/text = trim(original)
	if(!length(text) || (copytext_char(text, 1, 2) in list("*", "@")))
		return message
	var/mode = speaker.get_message_mode(text)
	if((mode && mode != MODE_WHISPER) || SSradio.saymodes[speaker.get_key(text)])
		return message

	var/body_start = mode == MODE_WHISPER ? 2 : 1
	if(copytext(text, body_start, body_start + 1) == " ")
		body_start++
	var/datum/language/language = speaker.get_message_language(copytext(text, body_start))
	if(language)
		body_start += 2
		if(copytext(text, body_start, body_start + 1) == " ")
			body_start++
	if(body_start > length(text) || findtext(text, ",m", body_start, body_start + 2))
		return message
	if(!language || !speaker.can_speak_in_language(language))
		language = speaker.get_default_language()
	if(language && (initial(language.flags) & SIGNLANG))
		return message
	var/verb_end = findtext(text, "*", body_start)
	if(verb_end)
		body_start = verb_end + 1
	if(body_start > length(text))
		return message

	// 保留原文的禁词检查，包括用于口音转义的方括号。拼接结果由 say() 再检查。
	var/static/regex/escape_brackets = regex(@"\[([^\]]*)\]?", "g")
	var/filtered = findtext(original, "\[") ? replacetext(original, escape_brackets, "$1") : original
	if(CHAT_FILTER_CHECK(filtered))
		return message
	var/result = copytext(text, 1, body_start) + format_sentences(copytext(text, body_start))
	if(length(sanitize(result)) >= MAX_MESSAGE_LEN)
		return message
	return whisper ? copytext(result, 2) : result

/// 只遍历原文中的句子，保留连续标点、引号和空白，口癖本身不参与再次分句。
/datum/component/z121_speech_habit/proc/format_sentences(body)
	// 两个数字之间的小数点属于正文。
	var/static/regex/sentence = regex(@"(?:[0-9]\.(?=[0-9])|[^.!?。！？…．])+")
	var/static/regex/padding = regex(@{"^([\s　「」『』“”‘’"'（）()《》【】]*)(.*?)([\s　」』”’"'）)》】]*)$"})
	var/static/regex/punctuation_only = regex(@"^[\s　\x21-\x2F\x3A-\x40\x5B-\x60\x7B-\x7E，、；：‘’“”「」『』（）【】《》—～]+$")
	var/list/parts = list()
	var/start = 1
	while(sentence.Find(body, start))
		parts += copytext(body, start, sentence.index)
		var/phrase = sentence.match
		start = sentence.index + length(phrase)
		if(punctuation_only.Find(phrase) || !padding.Find(phrase))
			parts += phrase
			continue
		parts += "[padding.group[1]][prefix][padding.group[2]][suffix][padding.group[3]]"
	parts += copytext(body, start)
	return parts.Join("")

#undef Z121_SPEECH_HABIT_LIMIT
