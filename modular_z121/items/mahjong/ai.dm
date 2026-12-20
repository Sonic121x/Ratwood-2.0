// 每一步只接收本家的手牌、裁判给出的合法动作和桌面公开信息。
// 缓存仅在本次思考内复用，相同形状的万、筒、索共用拆分结果。
//
// 一种拆分只需记录面子数 m、有无对子 p 和贡献 a = 2m + 搭子数（含对子）。
// 一共最多 14 张牌，a 不超过 9。高位放 m、p，低四位放 a，合并时对子标志只留一个。
// 若另一拆分的 (m,p) 字典序和 a 同时不小于它，就不必再考虑它。
#define MJ_AI_PAIR_FLAG 16
#define MJ_AI_MELD 34
#define MJ_AI_VALUE_MASK 15

/proc/mj_ai_combine(list/out, list/parts, extra)
	for(var/part in parts)
		var/combined = part + extra - (part & extra & MJ_AI_PAIR_FLAG)
		var/score = combined & MJ_AI_VALUE_MASK
		var/keep = TRUE
		for(var/i = out.len, i >= 1, i--)
			var/prev = out[i]
			if(prev >= combined && (prev & MJ_AI_VALUE_MASK) >= score)
				keep = FALSE
				break
			if(prev <= combined && (prev & MJ_AI_VALUE_MASK) <= score)
				out.Cut(i, i + 1)
		if(keep)
			out += combined

/proc/mj_ai_suit(list/counts, first, last, list/cache)
	var/key = jointext(counts, "", first, last + 1)
	var/list/result = cache[key]
	if(result)
		return result
	var/k = first
	while(k <= last && !counts[k])
		k++
	if(k > last)
		cache[key] = list(0)
		return cache[key]

	counts[k]--
	var/list/skipped = mj_ai_suit(counts, first, last, cache)
	result = skipped.Copy()
	// 相同牌优先分配给顺子或搭子，最后两张再考虑作对，避免把四张拆成两个同种对子。
	if(counts[k] == 1)
		counts[k]--
		mj_ai_combine(result, mj_ai_suit(counts, first, last, cache), MJ_AI_PAIR_FLAG + 1)
		counts[k]++
	if(counts[k] >= 2)
		counts[k] -= 2
		mj_ai_combine(result, mj_ai_suit(counts, first, last, cache), MJ_AI_MELD)
		counts[k] += 2
	if(first < 28)
		if(k + 1 <= last && counts[k + 1])
			counts[k + 1]--
			mj_ai_combine(result, mj_ai_suit(counts, first, last, cache), 1)
			if(k + 2 <= last && counts[k + 2])
				counts[k + 2]--
				mj_ai_combine(result, mj_ai_suit(counts, first, last, cache), MJ_AI_MELD)
				counts[k + 2]++
			counts[k + 1]++
		if(k + 2 <= last && counts[k + 2])
			counts[k + 2]--
			mj_ai_combine(result, mj_ai_suit(counts, first, last, cache), 1)
			counts[k + 2]++
	counts[k]++
	cache[key] = result
	return result

/proc/mj_ai_distance(list/counts, meld_count, list/cache)
	var/list/shapes = list(meld_count * MJ_AI_MELD)
	for(var/first = 1, first <= 28, first += 9)
		var/list/options = mj_ai_suit(counts, first, min(first + 8, 34), cache)
		if(options.len == 1 && !options[1])
			continue
		var/list/next = list()
		for(var/shape in shapes)
			mj_ai_combine(next, options, shape)
		shapes = next

	// 四个面子以外最多再留一对雀头，多余的搭子不能反复减向听数。
	var/distance = 8
	for(var/shape in shapes)
		var/capacity = 4 + (shape >> 5) + ((shape & MJ_AI_PAIR_FLAG) ? 1 : 0)
		distance = min(distance, 8 - min(capacity, shape & MJ_AI_VALUE_MASK))
	if(meld_count)
		return distance
	var/pairs = 0
	var/distinct = 0
	var/orphans = 0
	var/orphan_pair = 0
	for(var/k in 1 to 34)
		if(!counts[k])
			continue
		distinct++
		if(counts[k] >= 2)
			pairs++
		if(mj_terminal(k))
			orphans++
			if(counts[k] >= 2)
				orphan_pair = 1
	return min(distance, 6 - pairs + max(0, 7 - distinct), 13 - orphans - orphan_pair)

#undef MJ_AI_PAIR_FLAG
#undef MJ_AI_MELD
#undef MJ_AI_VALUE_MASK

// 只为最佳向听数的候选打牌统计有效进张。手牌和可见牌合计之后，假想弃牌仍是已知牌。
/proc/mj_ai_improvements(list/counts, meld_count, list/cache, list/known, distance)
	var/distinct = 0
	var/orphans = 0
	if(!meld_count)
		for(var/k in 1 to 34)
			if(counts[k])
				distinct++
				if(mj_terminal(k))
					orphans++
	var/total = 0
	for(var/k in 1 to 34)
		if(known[k] >= 4)
			continue
		// 孤张只有在七对子缺牌种、国士无双缺幺九时才需要单独考虑。
		var/special = !meld_count && (distinct < 7 || (orphans + distance >= 12 && mj_terminal(k)))
		if(!counts[k] && !special)
			if(k >= 28)
				continue
			var/rank = (k - 1) % 9 + 1
			var/left = (rank > 1 && counts[k - 1]) || (rank > 2 && counts[k - 2])
			var/right = (rank < 9 && counts[k + 1]) || (rank < 8 && counts[k + 2])
			if(!left && !right)
				continue
		counts[k]++
		if(mj_ai_distance(counts, meld_count, cache) < distance)
			total += 4 - known[k]
		counts[k]--
	return total

// 每位立直者独立判断现物。筋和已见字牌只降低风险，不当作绝对安全。
/proc/mj_ai_risk(kind, list/threats, list/known)
	var/risk = 0
	for(var/list/river as anything in threats)
		if(kind in river)
			continue
		if(kind >= 28)
			risk += max(3, 28 - 8 * known[kind])
			continue
		var/rank = (kind - 1) % 9 + 1
		var/left = rank > 3 && !((kind - 3) in river)
		var/right = rank < 7 && !((kind + 3) in river)
		risk += (mj_terminal(kind) ? 5 : 9) + (left ? 10 : 0) + (right ? 10 : 0)
	return risk

// 副露要有做役方向。已确定的役牌优先，其他常见路线包括断幺、混一色和对对和。
/proc/mj_ai_open_value(list/counts, list/melds, list/value_honors, list/action)
	var/list/all_counts = counts.Copy()
	var/has_sequence = action && action["type"] == "chi"
	for(var/list/group as anything in melds)
		if(group["type"] == "chi")
			has_sequence = TRUE
		for(var/tile in group["tiles"])
			all_counts[mj_kind(tile)]++
	if(action)
		for(var/tile in action["tiles"])
			all_counts[mj_kind(tile)]++
		all_counts[mj_kind(action["called"])]++
	var/simple = TRUE
	var/suits = 0
	var/pairs = 0
	for(var/k in 1 to 34)
		if(!all_counts[k])
			continue
		if(all_counts[k] >= 3 && (k in value_honors))
			return 3
		if(mj_terminal(k))
			simple = FALSE
		if(k <= 27)
			suits |= 1 << round((k - 1) / 9)
		if(all_counts[k] >= 2)
			pairs++
	if(simple || !(suits & (suits - 1)))
		return 2
	if(!has_sequence && pairs >= 5)
		return 1
	return 0

// 吃碰后还须能合法打出一张。明杠已扣去三张，直接比较补牌前的形状。
/proc/mj_ai_call(list/counts, list/melds, list/actions, list/known, list/threats, list/value_honors, list/pass_action)
	var/list/cache = list()
	var/current = mj_ai_distance(counts, melds.len, cache)
	if(current <= 0)
		return pass_action
	var/list/best = pass_action
	var/best_score = 0
	for(var/list/action as anything in actions)
		if(action["type"] == "pass" || (action["type"] == "kan" && threats.len))
			continue
		var/list/remaining = counts.Copy()
		for(var/tile in action["tiles"])
			remaining[mj_kind(tile)]--
		// 明杠原本就有手中刻子，向听数不变也能补牌。优先保留可直接进听的吃碰。
		if(action["type"] == "kan")
			if(mj_ai_distance(remaining, melds.len + 1, cache) <= current)
				var/bonus = mj_ai_open_value(remaining, melds, value_honors, action)
				if(bonus > best_score && (melds.len || bonus == 3))
					best_score = bonus
					best = action
			continue
		var/list/forbidden = mj_forbidden(action)
		for(var/k in 1 to 34)
			if(!remaining[k] || (k in forbidden))
				continue
			remaining[k]--
			var/distance = mj_ai_distance(remaining, melds.len + 1, cache)
			if(distance < current && (!threats.len || !distance))
				var/value = mj_ai_open_value(remaining, melds, value_honors, action)
				var/score = 100 * (current - distance) + 10 * value - mj_ai_risk(k, threats, known)
				if(value && score > best_score)
					best_score = score
					best = action
			remaining[k]++
	return best

/proc/mj_ai_choose(list/hand, list/melds, list/actions, list/visible, list/threats, seat_wind, round_wind, list/indicators)
	if(actions.len == 1)
		return actions[1]
	var/list/pass_action
	var/list/abort_action
	for(var/list/action as anything in actions)
		switch(action["type"])
			if("tsumo", "ron")
				return action
			if("pass")
				pass_action = action
			if("abort")
				abort_action = action
	var/list/counts = mj_counts(hand)
	var/list/known = mj_counts(visible + hand)
	var/list/value_honors = list(32, 33, 34, seat_wind, round_wind)
	if(pass_action)
		return mj_ai_call(counts, melds, actions, known, threats, value_honors, pass_action)

	// 同一牌种的普通弃牌、赤五、立直选项共用向听及进张结果。
	var/list/cache = list()
	var/list/distances = new/list(34)
	var/list/improvements = new/list(34)
	var/min_distance = 9
	for(var/list/action as anything in actions)
		if(action["type"] != "discard" && action["type"] != "riichi")
			continue
		var/list/tiles = action["tiles"]
		var/k = mj_kind(tiles[1])
		if(!isnull(distances[k]))
			continue
		counts[k]--
		distances[k] = mj_ai_distance(counts, melds.len, cache)
		counts[k]++
		min_distance = min(min_distance, distances[k])
	if(abort_action && min_distance >= 4)
		return abort_action

	// 有人立直时不开新杠。暗杠增加面子，加杠替换原碰，两者都要等岭上牌。
	if(!threats.len)
		for(var/list/action as anything in actions)
			if(action["type"] != "ankan" && action["type"] != "kakan")
				continue
			var/list/remaining = counts.Copy()
			for(var/tile in action["tiles"])
				remaining[mj_kind(tile)]--
			if(mj_ai_distance(remaining, melds.len + (action["type"] == "ankan"), cache) <= min_distance)
				return action

	var/list/best = actions[1]
	var/best_score = -10000
	var/open_hand = FALSE
	for(var/list/group as anything in melds)
		if(group["type"] != "ankan")
			open_hand = TRUE
			break
	for(var/list/action as anything in actions)
		if(action["type"] != "discard" && action["type"] != "riichi")
			continue
		var/list/tiles = action["tiles"]
		var/tile = tiles[1]
		var/k = mj_kind(tile)
		var/distance = distances[k]
		if(distance == min_distance && isnull(improvements[k]))
			counts[k]--
			improvements[k] = mj_ai_improvements(counts, melds.len, cache, known, distance)
			counts[k]++
		var/live = improvements[k] || 0
		var/score = -100 * distance + min(live, 36) * 2
		if(open_hand)
			counts[k]--
			if(!mj_ai_open_value(counts, melds, value_honors, null))
				score -= 80
			counts[k]++
		if(!distance && !live)
			score -= 95
		if(action["type"] == "riichi")
			score += live ? 15 : -15
		if(mj_red(tile))
			score -= 25
		for(var/indicator in indicators)
			if(mj_dora(mj_kind(indicator)) == k)
				score -= 25
		if((k in value_honors) && counts[k] >= 2)
			score -= 16
		if(mj_terminal(k))
			score += 3
		// 离听牌越远越偏向现物，听牌时仍可为较宽的待牌进攻。
		score -= mj_ai_risk(k, threats, known) * (min_distance >= 2 ? 6 : min_distance + 1)
		if(score > best_score)
			best_score = score
			best = action
	return best
