// 每次决策仅划分一次棋串与空区。候选点取前 32 个，每次回调最多试下 4 手。
#define BG_GO_CANDIDATES 32
#define BG_GO_BATCH 4

/datum/bg_rules/go
	var/ai_side = 0
	var/list/ai_regions
	var/list/ai_order
	var/list/ai_priorities
	var/ai_scan
	var/ai_next
	var/ai_best
	var/ai_value

/datum/bg_rules/go/reset_ai()
	ai_side = 0
	ai_regions = null
	ai_order = null
	ai_priorities = null
	ai_scan = 1
	ai_next = 1
	ai_best = 0
	ai_value = 0

// 根据相邻棋串的生死与距离边线的位置先粗排。重复接触同一串只计一次。
/datum/bg_rules/go/proc/point_priority(stone, target)
	var/list/area = ai_regions[target]
	var/list/checked = list()
	var/allies = 0
	var/rivals = 0
	var/attack = 0
	var/defense = 0
	var/captures = 0
	var/rescue = FALSE
	var/near_friend = FALSE
	var/near_enemy = FALSE
	for(var/p in neighbors[target])
		if(!cells[p])
			for(var/n in neighbors[p])
				if(cells[n] == stone)
					near_friend = TRUE
				else if(cells[n] == -stone)
					near_enemy = TRUE
			continue
		var/list/chain = ai_regions[p]
		var/list/points = chain["points"]
		if(points[1] in checked)
			continue
		checked += points[1]
		var/air = length(chain["edge"])
		if(cells[p] == stone)
			allies++
			if(air == 1)
				rescue = TRUE
				defense += 80 + min(10, points.len) * 12
			else if(air == 2)
				defense += 9
		else
			rivals++
			if(air == 1)
				captures += points.len
			else if(air == 2)
				attack += 16
	// 不填己方实地，除非能救出被打吃的棋串。敌方的小块实地中只考虑立即提子。
	if(!rescue && area["owner"] == stone)
		return 0
	if(!captures && area["owner"] == -stone && length(area["points"]) <= 5)
		return 0
	if(captures)
		attack += 90 + min(10, captures) * 15
	var/x = (target - 1) % width
	var/y = round((target - 1) / width)
	var/file_dist = min(x, width - 1 - x)
	var/rank_dist = min(y, height - 1 - y)
	var/line = min(file_dist, rank_dist)
	var/preferred = width == 19 ? 3 : 2
	var/value = 6 + attack + defense + rand(0, 3)
	if(line == 0)
		value -= 4
	else if(line == preferred || (width == 19 && line == 2))
		value += 6
	if(allies > 1)
		value += 14 * (allies - 1)
	if(rivals > 1)
		value += 8 * (rivals - 1)
	if(allies && rivals)
		value += 7
	else if(allies == 1 && !defense)
		value -= 5
	if(!allies && !rivals)
		if(near_friend)
			value += 3
		if(near_enemy)
			value += 5
		if(!near_friend && !near_enemy && file_dist == preferred && rank_dist == preferred)
			value += 24
	return value

/datum/bg_rules/go/proc/queue_point(target, priority)
	if(priority <= 0)
		return
	if(ai_order.len >= BG_GO_CANDIDATES && priority <= ai_priorities[ai_order[BG_GO_CANDIDATES]])
		return
	var/slot = ai_order.len + 1
	while(slot > 1 && priority > ai_priorities[ai_order[slot - 1]])
		slot--
	ai_priorities[target] = priority
	ai_order.Insert(slot, target)
	if(ai_order.len > BG_GO_CANDIDATES)
		ai_order.len = BG_GO_CANDIDATES

/datum/bg_rules/go/ai_step(side)
	if(scoring || winner || TICK_CHECK)
		return null
	if(ai_side != side)
		reset_ai()
		ai_side = side
		ai_regions = analyze_board()
		ai_order = list()
		ai_priorities = new/list(cells.len)
	var/stone = side == 1 ? 1 : -1
	while(ai_scan <= cells.len)
		if(TICK_CHECK)
			return null
		if(!cells[ai_scan])
			queue_point(ai_scan, point_priority(stone, ai_scan))
		ai_scan++
	for(var/i in 1 to BG_GO_BATCH)
		if(ai_next > ai_order.len)
			break
		if(TICK_CHECK)
			return null
		var/target = ai_order[ai_next++]
		var/list/trial = list()
		if(try_point(side, target, trial))
			continue
		var/taken = length(trial["taken"])
		var/air = trial["air"]
		// 避免自己送吃。能从交换中获利或形成单子劫时仍可考虑。
		if(air == 1 && taken < trial["size"])
			continue
		var/value = ai_priorities[target] + min(4, air) * 3
		if(air == 2 && !taken)
			value -= 7
		if(value > ai_value)
			ai_best = target
			ai_value = value
	if(ai_next <= ai_order.len)
		return null
	// 无值得落子的点时停一手。提交前仍经与真人相同的合法性检查。
	return list(0, ai_best)

#undef BG_GO_BATCH
#undef BG_GO_CANDIDATES
