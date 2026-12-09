/proc/fellowship_name_key(candidate)
	if(!contains_chinese_name_character(candidate))
		return ckey(candidate)
	var/name_key = ""
	for(var/i in 1 to length_char(candidate))
		var/codepoint = text2ascii_char(candidate, i)
		var/character = ascii2text(codepoint)
		name_key += is_chinese_name_character(codepoint) ? character : ckey(character)
	return name_key // 自定义修改：保留汉字作为团名标识的一部分，其他字符沿用原有的 ckey 规则。

/proc/fellowship_name_available(candidate)
	if(!candidate)
		return FALSE
	var/slug = fellowship_name_key(candidate) // 自定义修改：冒险团查重与阵营标识使用相同的团名规则。
	if(length_char(slug) < 2) // 自定义修改：按字符检查有效团名，汉字计为一个字符。
		return FALSE
	var/full_tag = "[FELLOWSHIP_FACTION_PREFIX][slug]"
	for(var/datum/fellowship/F as anything in GLOB.fellowships)
		if(F.faction_tag == full_tag)
			return FALSE
		if(LOWER_TEXT(F.name) == LOWER_TEXT(candidate))
			return FALSE
	return TRUE

/proc/apply_fellowship_faction(mob/living/summoner, mob/living/summoned)
	if(!istype(summoner) || !istype(summoned))
		return
	var/datum/fellowship/F = summoner.current_fellowship
	if(!F)
		return
	summoned.faction |= F.faction_tag

/proc/refresh_fellowship_ui_for(mob/M)
	if(!M)
		return
	var/datum/fellowship_ui/holder = GLOB.fellowship_uis_by_mob[M]
	if(holder)
		holder.refresh()

/proc/shares_fellowship(mob/living/A, mob/living/B)
	if(!istype(A) || !istype(B))
		return FALSE
	var/datum/fellowship/F = A.current_fellowship
	if(!F)
		return FALSE
	return F == B.current_fellowship
