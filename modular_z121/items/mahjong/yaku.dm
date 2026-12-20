// 这些役只看和牌时机和整手牌的组成，所有拆法共用同一份结果。
/proc/mj_common_yaku(list/counts, win_kind, list/ctx, closed, meld_count, list/yaku, list/yakuman)
	if(closed && ctx["riichi"])
		if(ctx["riichi"] == 2)
			yaku["双立直"] = 2
		else
			yaku["立直"] = 1
		if(ctx["ippatsu"])
			yaku["一发"] = 1
	if(ctx["tsumo"])
		if(closed)
			yaku["门前清自摸和"] = 1
		if(!meld_count && ctx["first"])
			if(ctx["seat"] == 28)
				yakuman["天和"] = 1
			else
				yakuman["地和"] = 1
		if(ctx["rinshan"])
			yaku["岭上开花"] = 1
		else if(ctx["last"])
			yaku["海底摸月"] = 1
	else if(ctx["chankan"])
		yaku["抢杠"] = 1
	else if(ctx["last"])
		yaku["河底捞鱼"] = 1

	var/suit = 0
	var/has_honors = FALSE
	var/all_green = TRUE
	var/all_simples = TRUE
	var/all_outside = TRUE
	var/static/list/green_kinds = list(20, 21, 22, 24, 26, 33)
	for(var/kind in 1 to 34)
		if(!counts[kind])
			continue
		if(kind >= 28)
			has_honors = TRUE
		else
			var/family = 1 + round((kind - 1) / 9)
			if(!suit)
				suit = family
			else if(suit != family)
				suit = -1
		if(!(kind in green_kinds))
			all_green = FALSE
		if(mj_terminal(kind))
			all_simples = FALSE
		else
			all_outside = FALSE

	if(all_green)
		yakuman["绿一色"] = 1
	if(all_simples)
		yaku["断幺九"] = 1
	if(all_outside)
		if(!has_honors)
			yakuman["清老头"] = 1
		else if(!suit)
			yakuman["字一色"] = 1
		else
			yaku["混老头"] = 2
	if(suit <= 0)
		return
	if(has_honors)
		yaku["混一色"] = closed ? 3 : 2
		return
	yaku["清一色"] = closed ? 6 : 5
	if(meld_count)
		return

	// 九莲的基本形共十三张。和张恰为多出的一张时是九面听。
	var/offset = (suit - 1) * 9
	var/pure = FALSE
	for(var/rank in 1 to 9)
		var/needed = (rank == 1 || rank == 9) ? 3 : 1
		if(counts[offset + rank] < needed)
			return
		if(offset + rank == win_kind && counts[win_kind] > needed)
			pure = TRUE
	if(pure || yakuman["天和"])
		yakuman["纯正九莲宝灯"] = 2
	else
		yakuman["九莲宝灯"] = 1

// win_index 为 0 表示单骑。荣和补成的刻子算明刻，但不破坏门前清。
/proc/mj_group_yaku(list/shape, list/melds, win_kind, win_index, list/ctx, closed, list/yaku, list/yakuman)
	var/list/groups = shape["groups"]
	var/pair = shape["pair"]
	var/wait_fu = 0
	if(!win_index)
		wait_fu = 2
	else if(groups[win_index] > 0)
		var/start = groups[win_index]
		var/position = win_kind - start
		var/rank = 1 + (start - 1) % 9
		if(position == 1 || (rank == 1 && position == 2) || (rank == 7 && position == 0))
			wait_fu = 2
	var/pair_fu = 0
	if(pair >= 32 || pair == ctx["seat"])
		pair_fu += 2
	if(pair == ctx["round"])
		pair_fu += 2

	var/fu = 20 + pair_fu + wait_fu
	var/list/runs = new/list(27)
	var/list/triplets = new/list(34)
	var/sequence_pairs = 0
	var/triplet_count = 0
	var/concealed_count = 0
	var/kan_count = 0
	var/dragons = 0
	var/winds = 0
	var/has_honors = pair >= 28
	var/outside = mj_terminal(pair)
	var/static/list/honor_names = list("东", "南", "西", "北", "白", "发", "中")
	for(var/i in 1 to 4)
		var/group_code = groups[i]
		if(group_code > 0)
			runs[group_code]++
			if(!(runs[group_code] % 2))
				sequence_pairs++
			if((group_code % 9) != 1 && (group_code % 9) != 7)
				outside = FALSE
			continue

		var/kind = -group_code
		triplets[kind] = TRUE
		triplet_count++
		var/concealed = ctx["tsumo"] || i != win_index
		var/quad = FALSE
		if(i <= length(melds))
			var/list/meld = melds[i]
			concealed = meld["type"] == "ankan"
			quad = length(meld["tiles"]) == 4
		if(concealed)
			concealed_count++
		if(quad)
			kan_count++
		var/group_fu = concealed ? 4 : 2
		if(mj_terminal(kind))
			group_fu *= 2
		else
			outside = FALSE
		if(quad)
			group_fu *= 4
		fu += group_fu
		if(kind < 28)
			continue
		has_honors = TRUE
		var/honor = honor_names[kind - 27]
		if(kind >= 32)
			dragons++
			yaku["役牌·[honor]"] = 1
		else
			winds++
			if(kind == ctx["seat"])
				yaku["自风·[honor]"] = 1
			if(kind == ctx["round"])
				yaku["场风·[honor]"] = 1

	if(dragons == 3)
		yakuman["大三元"] = 1
	else if(dragons == 2 && pair >= 32)
		yaku["小三元"] = 2
	if(winds == 4)
		yakuman["大四喜"] = 2
	else if(winds == 3 && pair >= 28 && pair <= 31)
		yakuman["小四喜"] = 1
	if(concealed_count == 4)
		if(!win_index || yakuman["天和"])
			yakuman["四暗刻单骑"] = 2
		else
			yakuman["四暗刻"] = 1
	else if(concealed_count == 3)
		yaku["三暗刻"] = 2
	if(kan_count == 4)
		yakuman["四杠子"] = 1
	else if(kan_count == 3)
		yaku["三杠子"] = 2

	if(triplet_count == 4)
		yaku["对对和"] = 2
	else if(outside)
		if(has_honors)
			yaku["混全带幺九"] = closed ? 2 : 1
		else
			yaku["纯全带幺九"] = closed ? 3 : 2
	if(closed)
		if(sequence_pairs == 2)
			yaku["二杯口"] = 3
		else if(sequence_pairs == 1)
			yaku["一杯口"] = 1
	for(var/start in list(1, 10, 19))
		if(runs[start] && runs[start + 3] && runs[start + 6])
			yaku["一气通贯"] = closed ? 2 : 1
	for(var/rank in 1 to 9)
		if(runs[rank] && runs[rank + 9] && runs[rank + 18])
			yaku["三色同顺"] = closed ? 2 : 1
		if(triplets[rank] && triplets[rank + 9] && triplets[rank + 18])
			yaku["三色同刻"] = 2

	// 平和自摸固定二十符。副露后无加符的荣和按三十符算。
	if(closed && !triplet_count && !pair_fu && !wait_fu)
		yaku["平和"] = 1
		return ctx["tsumo"] ? 20 : 30
	if(ctx["tsumo"])
		fu += 2
	else if(closed)
		fu += 10
	return max(30, 10 * round((fu + 9) / 10))
