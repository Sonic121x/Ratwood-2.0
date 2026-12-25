// The two runtimes read the same data. Character options are shared across names.
/datum/z121_pinyin
	var/list/readings = list()
	var/list/words = list()
	var/list/catalog = list()
	var/list/recent = list()
	var/list/previous = list()

/datum/z121_pinyin/New()
	..()
	var/list/groups = json_decode(file2text('modular_z121/pinyin/readings.json'))
	for(var/group in groups)
		var/list/options = splittext(group, " ")
		for(var/sound in options.Copy())
			options |= copytext(sound, 1, 2)
		var/chars = groups[group]
		var/count = length_char(chars)
		for(var/i in 1 to count)
			readings[copytext_char(chars, i, i + 1)] = options

	var/list/phrases = json_decode(file2text('modular_z121/pinyin/phrases.json'))
	for(var/phrase in phrases)
		var/first = copytext_char(phrase, 1, 2)
		if(!words[first])
			words[first] = list()
		var/list/by_first = words[first]
		var/list/sequence = list()
		for(var/sound in splittext(phrases[phrase], " "))
			sequence += list(list(sound, copytext(sound, 1, 2)))
		by_first[phrase] = sequence

// Static names are finite and shared by all players. Only dynamic names rotate.
/datum/z121_pinyin/proc/preindex(label)
	if(!istext(label) || length_char(label) == length(label) || catalog[label])
		return
	var/normalized = lowertext(label)
	if(!catalog[normalized])
		catalog[normalized] = build_index(normalized)
	if(normalized != label)
		catalog[label] = catalog[normalized]

/datum/z121_pinyin/proc/index_dynamic_name(label)
	var/list/indexed = recent[label]
	if(indexed)
		return indexed
	if(length(recent) >= 2048)
		previous = recent
		recent = list()
	indexed = previous[label]
	if(!indexed)
		indexed = build_index(lowertext(label))
	recent[label] = indexed
	return indexed

/datum/z121_pinyin/proc/build_index(normalized)
	var/size = length_char(normalized)
	var/list/tokens = list()
	var/initials = ""
	var/offset = 1
	var/has_reading = FALSE
	var/i = 1
	while(i <= size)
		var/first = copytext_char(normalized, i, i + 1)
		var/list/sequence
		var/list/candidates = words[first]
		if(candidates)
			for(var/phrase in candidates)
				var/list/sounds = candidates[phrase]
				if(length(sounds) > length(sequence) && copytext_char(normalized, i, i + length(sounds)) == phrase)
					sequence = sounds
		var/span = sequence ? length(sequence) : 1
		for(var/j in 1 to span)
			var/ch = copytext_char(normalized, i, i + 1)
			i++
			if(ch != " ")
				var/list/options = sequence ? sequence[j] : readings[ch]
				var/starts = ch
				if(options)
					has_reading = TRUE
					for(var/sound in options)
						if(length(sound) == 1)
							starts += sound
				initials += starts
				tokens += list(list(ch, options, starts, offset))
			offset += length(ch)
	return list(has_reading ? initials : "", tokens)

// Return a BYOND byte offset, like findtext(), for callers that rank prefix hits.
// Keep all reachable query offsets at a character boundary, not all pronunciations.
/datum/z121_pinyin/proc/find_match(label, list/needle)
	var/list/indexed = catalog[label]
	if(!indexed)
		if(length_char(label) == length(label))
			return 0
		indexed = index_dynamic_name(label)
	var/first = needle["first"]
	if(!findtextEx(indexed[1], first))
		return 0
	var/list/tokens = indexed[2]
	var/query = needle["text"]
	var/size = needle["size"]
	for(var/start in 1 to length(tokens))
		var/list/token = tokens[start]
		if(!findtextEx(token[3], first))
			continue
		if(size == 1)
			return token[4]
		var/list/active = list(1)
		for(var/i = start, i <= length(tokens), i++)
			token = tokens[i]
			var/list/options = token[2]
			var/list/following = list()
			for(var/pos in active)
				for(var/k = 0, k <= length(options), k++)
					var/part = k ? options[k] : token[1]
					var/end = pos + length(part)
					if(end > size)
						if(copytext(part, 1, size - pos + 2) == copytext(query, pos))
							var/list/matched = tokens[start]
							return matched[4]
					else if(copytext(query, pos, end) == part)
						following |= end
			if(!length(following))
				break
			active = following
	return 0

/proc/z121_pinyin_dictionary()
	var/static/datum/z121_pinyin/dictionary
	if(!dictionary)
		dictionary = new
	return dictionary

// Prepare once outside the loop. A literal-only search needs no pinyin index.
/proc/z121_pinyin_query(query)
	if(!istext(query) || !length(query))
		return null
	var/static/regex/letters = regex(@"[a-zA-ZüÜ]")
	if(!letters.Find(query))
		return null
	var/text = replacetext(replacetext(lowertext(query), "ü", "v"), " ", "")
	return list("text" = text, "first" = copytext_char(text, 1, 2), "size" = length(text), "dictionary" = z121_pinyin_dictionary())

/proc/z121_pinyin_find(label, list/needle)
	if(!needle || !istext(label))
		return 0
	var/datum/z121_pinyin/dictionary = needle["dictionary"]
	return dictionary.find_match(label, needle)

// Reuse the actual selection rules and precompute only their display names.
/proc/z121_prepare_pinyin_catalogs(list/packs)
	var/datum/z121_pinyin/dictionary = z121_pinyin_dictionary()
	for(var/datum/supply_pack/pack as anything in packs)
		dictionary.preindex(pack.group)
		dictionary.preindex(pack.name)
		CHECK_TICK
	var/list/items = z121_admin_item_catalog()
	for(var/id in items)
		dictionary.preindex(items[id])
		CHECK_TICK
	var/list/creatable = z121_philo_creatable_index()
	for(var/item_type in creatable)
		dictionary.preindex(creatable[item_type])
		CHECK_TICK

// Package one cacheable script for TGUI, browse() windows and the stat panel.
/datum/asset/simple/z121_pinyin
	assets = list()

/datum/asset/simple/z121_pinyin/register()
	var/source = file2text('modular_z121/pinyin/matcher.js')
	var/groups = file2text('modular_z121/pinyin/readings.json')
	var/phrases = file2text('modular_z121/pinyin/phrases.json')
	var/filename = "data/z121_pinyin_asset.js"
	rustg_file_write("window.z121Pinyin = (function(){\n[source]\nreturn createPinyinSearch([groups],[phrases]);\n})();", filename)
	assets["z121_pinyin.js"] = fcopy_rsc(filename)
	fdel(filename)
	return ..()

/proc/z121_pinyin_script(client/viewer)
	var/datum/asset/simple/z121_pinyin/script = get_asset_datum(/datum/asset/simple/z121_pinyin)
	script.send(viewer)
	var/url = SSassets.transport.get_asset_url("z121_pinyin.js")
	return "<script charset='utf-8' src='[url]'></script>"
