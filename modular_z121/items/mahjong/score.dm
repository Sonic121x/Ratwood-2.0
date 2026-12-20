// 同一牌种可被多张指示牌重复指中，赤五也可同时是普通宝牌。
/proc/mj_bonus_count(list/counts, list/indicators)
	var/total = 0
	for(var/indicator in indicators)
		total += counts[mj_dora(mj_kind(indicator))]
	return total

// base 是庄闲、自摸或荣和系数之前的基本点。本场、供托和包牌由牌桌结算。
/proc/mj_score_value(list/yaku, list/yakuman, list/bonuses, fu)
	var/list/entries = list()
	var/han = 0
	var/base = 0
	var/limit_name = ""
	if(length(yakuman))
		var/multiple = 0
		for(var/label in yakuman)
			multiple += yakuman[label]
			var/description = yakuman[label] == 2 ? "双倍役满" : "役满"
			entries += "[label] [description]"
		fu = 0
		han = 13 * multiple
		base = 8000 * multiple
		limit_name = multiple == 1 ? "役满" : "[multiple]倍役满"
	else
		// 必须先有役，宝牌不能满足一番起和。
		if(!length(yaku))
			return null
		for(var/label in yaku)
			han += yaku[label]
			entries += "[label] [yaku[label]]番"
		for(var/label in bonuses)
			if(bonuses[label])
				han += bonuses[label]
				entries += "[label] [bonuses[label]]番"
		if(han >= 13)
			base = 8000
			limit_name = "累计役满"
		else if(han >= 11)
			base = 6000
			limit_name = "三倍满"
		else if(han >= 8)
			base = 4000
			limit_name = "倍满"
		else if(han >= 6)
			base = 3000
			limit_name = "跳满"
		else
			base = fu * (4 << han)
			if(han == 5 || base >= 2000)
				base = 2000
				limit_name = "满贯"
	return list(
		"yaku" = entries,
		"han" = han,
		"fu" = fu,
		"base" = base,
		"limit" = limit_name,
		"dragons" = yakuman["大三元"] || 0,
		"winds" = yakuman["大四喜"] || 0,
	)

// tiles 只含未公开的手牌，不含 win_tile。相同的和张可以补成不同的
// 面子或雀头，须分别判定听型、暗刻和符数，再与七对子等特殊牌形择高。
/proc/mj_score(list/tiles, list/melds, win_tile, list/ctx)
	if(!win_tile || length(tiles) != 13 - 3 * length(melds))
		return null
	var/win_kind = mj_kind(win_tile)
	var/list/all_tiles = tiles.Copy()
	all_tiles += win_tile
	var/list/counts = mj_counts(all_tiles)
	var/kokushi = !length(melds) && mj_kokushi(counts)
	var/seven_pairs = !length(melds) && mj_seven_pairs(counts)
	var/closed = TRUE
	var/list/groups = list()
	for(var/list/meld as anything in melds)
		var/list/fixed = meld["tiles"]
		all_tiles += fixed
		if(meld["type"] != "ankan")
			closed = FALSE
		if(meld["type"] == "chi")
			groups += mj_kind(min(fixed[1], fixed[2], fixed[3]))
		else
			groups += -mj_kind(fixed[1])

	var/list/shapes = list()
	if(!kokushi)
		mj_find_shapes(counts, 1, 0, groups, shapes)
	if(!kokushi && !seven_pairs && !length(shapes))
		return null
	if(length(melds))
		counts = mj_counts(all_tiles)
	for(var/kind in 1 to 34)
		if(counts[kind] > 4)
			return null

	var/list/yaku = list()
	var/list/yakuman = list()
	mj_common_yaku(counts, win_kind, ctx, closed, length(melds), yaku, yakuman)
	if(kokushi)
		if(counts[win_kind] == 2 || yakuman["天和"])
			yakuman["国士无双十三面"] = 2
		else
			yakuman["国士无双"] = 1
		return mj_score_value(yaku, yakuman, null, 0)

	var/reds = 0
	for(var/tile in all_tiles)
		if(mj_red(tile))
			reds++
	var/list/bonuses = list(
		"宝牌" = mj_bonus_count(counts, ctx["dora"]),
		"赤宝牌" = reds,
		"里宝牌" = (closed && ctx["riichi"]) ? mj_bonus_count(counts, ctx["ura"]) : 0,
	)
	var/list/best
	if(seven_pairs)
		var/list/seven_yaku = yaku.Copy()
		seven_yaku["七对子"] = 2
		best = mj_score_value(seven_yaku, yakuman, bonuses, 25)

	for(var/list/shape as anything in shapes)
		var/list/parts = shape["groups"]
		for(var/win_index in 0 to 4)
			if(!win_index)
				if(shape["pair"] != win_kind)
					continue
			else
				if(win_index <= length(melds))
					continue
				var/group_code = parts[win_index]
				if(win_index > length(melds) + 1 && parts[win_index - 1] == group_code)
					continue
				if(group_code < 0)
					if(-group_code != win_kind)
						continue
				else if(win_kind < group_code || win_kind > group_code + 2)
					continue
			var/list/normal = yaku.Copy()
			var/list/limits = yakuman.Copy()
			var/fu = mj_group_yaku(shape, melds, win_kind, win_index, ctx, closed, normal, limits)
			var/list/candidate = mj_score_value(normal, limits, bonuses, fu)
			if(!candidate)
				continue
			if(!best || candidate["base"] > best["base"])
				best = candidate
			// 同分时真役满（符数为零）优先于累计役满，普通牌形优先展示番数较高者。
			else if(candidate["base"] == best["base"] && best["fu"] && (!candidate["fu"] || candidate["han"] > best["han"]))
				best = candidate
	return best
