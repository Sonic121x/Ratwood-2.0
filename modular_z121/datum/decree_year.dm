/// 兼容上游 09399bec3c 调整纪年前的特许状。显示时保留签发距今的年数，不重新抽取年份。
/datum/decree/proc/get_display_year()
	if(!isnum(year) || year < 1)
		return CALENDAR_EPOCH_YEAR
	if(year <= CALENDAR_EPOCH_YEAR)
		return year

	// 奥塔瓦协定的固定年份由上游单独改定，不能按两套纪年的差值推算。
	if(id == DECREE_OTAVAN_ACCORDS && year == 1492)
		return roll_initial_year()

	// 旧版以 1513 年为当年，最早的大敕令可追溯至 200 年前。
	var/legacy_age = 1513 - year
	if(legacy_age >= 0 && legacy_age <= 200)
		return CALENDAR_EPOCH_YEAR - legacy_age
	return CALENDAR_EPOCH_YEAR
