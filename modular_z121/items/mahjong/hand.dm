// 计数已含和张，抢暗杠时也使用同一判定。
/proc/mj_kokushi(list/counts)
	var/has_pair = FALSE
	for(var/kind in 1 to 34)
		if(!mj_terminal(kind))
			if(counts[kind])
				return FALSE
			continue
		if(counts[kind] == 2 && !has_pair)
			has_pair = TRUE
		else if(counts[kind] != 1)
			return FALSE
	return has_pair

/proc/mj_seven_pairs(list/counts)
	var/pairs = 0
	for(var/kind in 1 to 34)
		if(counts[kind] == 2)
			pairs++
		else if(counts[kind])
			return FALSE
	return pairs == 7

// 每次从最小的剩余牌开始拆。正数记录顺子首张，负数记录刻子或杠的牌种。
// 已声明的面子在 groups 开头。只查听牌时找到第一种拆法就可以返回。
/proc/mj_find_shapes(list/counts, first, pair, list/groups, list/shapes, previous_run = 0)
	while(first <= 34 && !counts[first])
		first++
	if(first > 34)
		if(!pair)
			return FALSE
		if(shapes)
			shapes += list(list("pair" = pair, "groups" = groups.Copy()))
		return TRUE

	var/found = FALSE
	// 同种牌既可做雀头或刻子又可开顺子时，约定先取雀头或刻子，避免枚举排列。
	if(first != previous_run && !pair && counts[first] >= 2)
		counts[first] -= 2
		found = mj_find_shapes(counts, first, first, groups, shapes)
		counts[first] += 2
		if(found && !shapes)
			return TRUE

	if(first != previous_run && counts[first] >= 3)
		counts[first] -= 3
		if(shapes)
			groups += -first
		if(mj_find_shapes(counts, first, pair, groups, shapes))
			found = TRUE
		if(shapes)
			groups.len--
		counts[first] += 3
		if(found && !shapes)
			return TRUE

	if(first <= 25 && ((first - 1) % 9) <= 6 && counts[first + 1] && counts[first + 2])
		counts[first]--
		counts[first + 1]--
		counts[first + 2]--
		if(shapes)
			groups += first
		if(mj_find_shapes(counts, first, pair, groups, shapes, first))
			found = TRUE
		if(shapes)
			groups.len--
		counts[first]++
		counts[first + 1]++
		counts[first + 2]++
	return found

// 只检查牌形。役种、明牌数和振听不影响这里的听牌种类。
/proc/mj_waits(list/tiles, meld_count)
	var/list/waits = list()
	if(length(tiles) != 13 - 3 * meld_count)
		return waits
	var/list/counts = mj_counts(tiles)
	var/list/residues = list(0, 0, 0, 0)
	var/pairs = 0
	var/orphans = 0
	for(var/kind in 1 to 34)
		if(!counts[kind])
			continue
		residues[1 + round((kind - 1) / 9)] += counts[kind]
		if(counts[kind] == 2)
			pairs++
		if(mj_terminal(kind))
			orphans++

	// 每个面子在同一门内消耗三张。和牌前，各门张数除以三的余数
	// 只有一门为 1 或两门为 2 时，才可能组成四面子一雀头。
	var/residue_sum = 0
	for(var/family in 1 to 4)
		residues[family] %= 3
		residue_sum += residues[family]
	for(var/kind in 1 to 34)
		if(counts[kind] >= 4)
			continue
		if(!meld_count && pairs == 6 && counts[kind] == 1)
			waits += kind
			continue
		if(!meld_count && orphans >= 12 && mj_terminal(kind))
			counts[kind]++
			var/kokushi = mj_kokushi(counts)
			counts[kind]--
			if(kokushi)
				waits += kind
				continue
		var/residue = residues[1 + round((kind - 1) / 9)]
		if(!((residue_sum == 1 && residue == 1) || (residue_sum == 4 && residue == 2)))
			continue
		if(!counts[kind])
			if(kind >= 28)
				continue
			var/has_left = (kind % 9) != 1 && counts[kind - 1]
			var/has_right = (kind % 9) != 0 && counts[kind + 1]
			if(!has_left && !has_right)
				continue
		counts[kind]++
		if(mj_find_shapes(counts, 1, 0, null, null))
			waits += kind
		counts[kind]--
	return waits
