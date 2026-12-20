/// 实体牌 1..136；万、筒、索各九种，再依次为东南西北白发中。
/proc/mj_kind(tile)
	return round((tile - 1) / 4) + 1

/proc/mj_red(tile)
	return tile == 17 || tile == 53 || tile == 89

/proc/mj_counts(list/tiles)
	var/list/counts = new/list(34)
	for(var/i in 1 to 34)
		counts[i] = 0
	for(var/tile in tiles)
		counts[mj_kind(tile)]++
	return counts

/proc/mj_dora(kind)
	switch(kind)
		if(9, 18, 27)
			return kind - 8
		if(31)
			return 28
		if(34)
			return 32
	return kind + 1

/proc/mj_terminal(kind)
	return kind >= 28 || kind % 9 == 1 || kind % 9 == 0

/// 顺位按出牌顺序递增。
/proc/mj_next(index, offset = 1)
	return (index + offset - 1) % 4 + 1

/proc/mj_option(action_type, list/tiles, called = 0)
	return list("type" = action_type, "tiles" = tiles || list(), "called" = called)

/// 吃碰可选保留赤五或普通五，等价的普通牌只给一个按钮。
/proc/mj_variants(list/hand, kind, amount)
	var/list/plain = list()
	var/red_tile = 0
	for(var/tile in hand)
		if(mj_kind(tile) != kind)
			continue
		if(mj_red(tile))
			red_tile = tile
		else
			plain += tile
	var/list/variants = list()
	if(plain.len >= amount)
		variants += list(plain.Copy(1, amount + 1))
	if(red_tile && plain.len >= amount - 1)
		variants += list(plain.Copy(1, amount) + red_tile)
	return variants
