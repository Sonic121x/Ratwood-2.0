/datum/mind
	/// Round-local outcomes, independent of the circle which made the scroll or taught the words.
	var/list/noc_lessons
	var/list/noc_chants

/obj/item/noc_lesson
	name = "教学卷轴"
	desc = "一张缀满示意图和注解的卷轴。识字者可在手中展开研读，每人最多从研究卷轴学会两门法术。"
	icon = 'icons/roguetown/items/misc.dmi'
	icon_state = "enchantment"
	w_class = WEIGHT_CLASS_SMALL
	var/lesson

/obj/item/noc_lesson/Initialize(mapload, spell_type)
	. = ..()
	if(ispath(spell_type, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/spell = spell_type
		lesson = spell_type
		name = "[initial(spell.name)]教学卷轴"

/obj/item/noc_lesson/attack_self(mob/living/user)
	if(!lesson || !ishuman(user) || !user.mind || user.incapacitated() || !user.is_holding(src) || !user.can_read(src))
		return
	var/datum/mind/student = user.mind
	if(student.has_spell(lesson, TRUE) || (locate(lesson) in user.mob_spell_list) || (lesson in student.noc_lessons))
		to_chat(user, span_notice("我已经学过这一门法术了。"))
		return
	if(length(student.noc_lessons) >= 2)
		to_chat(user, span_warning("我已经从研究卷轴中学了两门法术，不能再学。"))
		return
	var/datum/action/cooldown/spell/spell = new lesson
	student.AddSpell(spell, user)
	if(QDELETED(spell) || !(spell in student.spell_list))
		to_chat(user, span_warning("这段咒文未能留在我的心中。"))
		return
	LAZYADD(student.noc_lessons, lesson)
	to_chat(user, span_notice("我读懂了最后一个符号，学会了[spell.name]。"))
	qdel(src)

/proc/noc_is_arcane_spell(datum/spell)
	if(!spell || !(GLOB.z121_arcane_spell_types[spell.type] || istype(spell, /datum/action/cooldown/spell/z121_fulu)))
		return FALSE
	if(istype(spell, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/modern = spell
		return modern.primary_resource_type != SPELL_COST_DEVOTION && modern.secondary_resource_type != SPELL_COST_DEVOTION
	var/obj/effect/proc_holder/spell/legacy = spell
	return istype(legacy) && !legacy.miracle

/proc/noc_spell_lines(datum/spell)
	var/list/lines = list()
	if(!noc_is_arcane_spell(spell))
		return lines
	var/words
	var/voice
	if(istype(spell, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/modern = spell
		words = modern.invocations
		voice = modern.invocation_type
	else if(istype(spell, /obj/effect/proc_holder/spell))
		var/obj/effect/proc_holder/spell/legacy = spell
		words = legacy.invocations
		voice = legacy.invocation_type
	else
		return lines
	if(words && (voice in list(INVOCATION_SHOUT, INVOCATION_WHISPER)))
		lines |= words
	// Only take the original keys, never the Crimson Code's replacement phrases.
	for(var/key in noc_staged_lines(spell.type))
		lines |= key
	if(istype(spell, /datum/action/cooldown/spell/z121/self/explosion))
		var/datum/action/cooldown/spell/z121/self/explosion/explosion = spell
		lines |= explosion.explosion_chant_lines
	if(istype(spell, /datum/action/cooldown/spell/z121_fulu))
		var/datum/action/cooldown/spell/z121_fulu/formula = spell
		lines |= formula.edict
	lines -= null
	return lines

/proc/noc_chant_entries(mob/user)
	var/list/result = list()
	var/list/known = user.mind.spell_list | user.mob_spell_list
	for(var/datum/spell as anything in known)
		var/list/overrides = user.mind.noc_chants?[spell.type]
		for(var/original in noc_spell_lines(spell))
			if(!istext(original) || !length(original) || copytext_char(original, 1, 2) == "*")
				continue
			result += list(list("spell" = REF(spell), "title" = spell:name, "original" = original, "custom" = overrides?[original]))
	return result

/obj/effect/decal/cleanable/roguerune/noc_tile/eye/proc/noc_edit_chant(mob/user, list/params, restore)
	var/datum/spell
	for(var/datum/known as anything in (user.mind.spell_list | user.mob_spell_list))
		if(REF(known) == params["spell"])
			spell = known
			break
	var/original = params["original"]
	if(QDELETED(spell) || !istext(original) || !length(original) || copytext_char(original, 1, 2) == "*" || !(original in noc_spell_lines(spell)))
		return FALSE
	var/datum/mind/author = user.mind
	var/list/overrides = author.noc_chants?[spell.type]
	if(restore)
		if(overrides)
			overrides -= original
			if(!length(overrides))
				author.noc_chants -= spell.type
		return TRUE
	var/verse = tgui_input_text(user, original, "亲笔咒文 · 最多四十字", overrides?[original], max_length = 40, encode = FALSE)
	if(!verse || QDELETED(src) || !can_study(user) || user.mind != author || QDELETED(spell) || !(spell in (author.spell_list | user.mob_spell_list)) || !(original in noc_spell_lines(spell)))
		return FALSE
	verse = trim(verse)
	var/static/regex/invalid = regex(@"[<>\x00-\x1f\x7f]|^[*:;,.#%+~/\\]")
	if(!length(verse) || length_char(verse) > 40 || invalid.Find(verse))
		to_chat(user, span_warning("请写一句普通咒文，勿使用标记、换行或发言指令。"))
		return FALSE
	LAZYINITLIST(author.noc_chants)
	overrides = author.noc_chants[spell.type]
	if(!overrides)
		overrides = list()
		author.noc_chants[spell.type] = overrides
	overrides[original] = verse
	return TRUE

/// Resolve the caster's own spell instance before changing anything sent to speech.
/proc/noc_personal_line(datum/mind/author, datum/origin, original)
	if(!length(author?.noc_chants) || !origin || !istext(original))
		return
	if(istype(origin, /obj/item/z121_fulu))
		var/obj/item/z121_fulu/talisman = origin
		origin = talisman.formula
	if(!noc_is_arcane_spell(origin))
		return
	var/list/overrides = author.noc_chants[origin.type]
	if(!overrides || (!(origin in author.spell_list) && !(origin in author.current?.mob_spell_list)))
		return
	var/verse = overrides[original]
	if(verse)
		return noc_spoken_chant(original, verse)

/// 发言系统按句末的感叹号决定传播距离。只在发声时校正音量，手稿保留原样。
/proc/noc_spoken_chant(original, verse)
	var/original_tone = say_tone(original)
	var/verse_tone = say_tone(verse)
	if(original_tone == verse_tone || ((original_tone in list("0", "1")) && (verse_tone in list("0", "1"))))
		return verse

	var/body = say_strip_tone_padding(verse)
	var/closing_quotes = copytext_char(verse, length_char(body) + 1)
	var/static/regex/ending = regex(@"[.!?。！？…]+$")
	var/original_body = say_strip_tone_padding(original)
	var/suffix = ending.Find(original_body) ? ending.match : ""
	body = ending.Replace(body, "")
	// 去掉感叹号后，空句或引号内露出的感叹号仍需用句号收尾。
	if(!length(suffix) && (!length(body) || (say_tone(body) in list("2", "3"))))
		suffix = "。"
	return "[body][suffix][closing_quotes]"

