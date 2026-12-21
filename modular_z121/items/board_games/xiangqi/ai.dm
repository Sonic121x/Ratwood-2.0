// 搜索按当前行棋方计分，子节点返回时取反。所有试着均在独立盘面上进行。
#define XQ_MATE_SCORE 100000
#define XQ_NODE_LIMIT 1200
#define XQ_CHUNK_SIZE 32

/datum/bg_xq_node
	var/list/board
	var/side
	var/list/moves
	var/index = 1
	var/alpha_floor = -XQ_MATE_SCORE
	var/beta_ceiling = XQ_MATE_SCORE
	var/score = 0
	var/best = -XQ_MATE_SCORE
	var/list/choice
	var/list/record
	var/quiet

/datum/bg_xq_node/proc/accept(list/candidate, value)
	if(value > best)
		best = value
		choice = candidate
	alpha_floor = max(alpha_floor, value)

/datum/bg_rules/xiangqi
	var/list/search_stack
	var/list/completed_choice
	var/search_depth = 1
	var/nodes_examined = 0
	var/deadline = 0

/datum/bg_rules/xiangqi/reset_ai()
	search_stack = null
	completed_choice = null
	search_depth = 1
	nodes_examined = 0
	deadline = 0

// 底线起算，奖励过河兵卒、向中路发展的马、出动的车和中炮。
/datum/bg_rules/xiangqi/proc/piece_value(piece, point)
	if(!piece)
		return 0
	var/static/list/weights = list(10000, 210, 210, 430, 900, 460, 100)
	var/kind = abs(piece)
	var/rank = round((point - 1) / 9)
	var/advance = piece > 0 ? 9 - rank : rank
	var/center = 4 - abs((point - 1) % 9 - 4)
	var/value = weights[kind]
	switch(kind)
		if(1)
			value += center * 4 - advance * 6
		if(4)
			value += center * 6 + min(advance, 9 - advance) * 8
		if(5)
			value += center * 2 + min(advance, 3) * 4
		if(6)
			value += center * 4
		if(7)
			if(advance >= 5)
				value += 70 + center * 9 + (advance == 9 ? -30 : advance * 5)
			else
				value += advance * 6
	return value

// 每项为起点、落点、子力净变化与搜索优先级。优先尝试上轮最佳着法，再考虑以小吃大。
/datum/bg_rules/xiangqi/proc/ordered_moves(list/board, list/options, list/preferred)
	var/list/result = list()
	for(var/key in options)
		var/origin = text2num(key)
		var/piece = board[origin]
		var/current = piece_value(piece, origin)
		for(var/target in options[key])
			var/capture = piece_value(board[target], target)
			var/gain = capture + piece_value(piece, target) - current
			var/priority = capture ? 16 * capture - current : gain
			if(preferred && preferred[1] == origin && preferred[2] == target)
				priority = XQ_MATE_SCORE
			var/low = 1
			var/high = result.len + 1
			while(low < high)
				var/mid = round((low + high) / 2)
				var/list/other = result[mid]
				if(other[4] >= priority)
					low = mid + 1
				else
					high = mid
			result.Insert(low, list(list(origin, target, gain, priority)))
	return result

/datum/bg_rules/xiangqi/proc/start_depth(side)
	var/datum/bg_xq_node/root_node = new
	root_node.board = cells.Copy()
	root_node.side = side
	root_node.quiet = quiet
	root_node.moves = ordered_moves(cells, legal(side), completed_choice)
	for(var/point in 1 to 90)
		var/piece = cells[point]
		if(piece)
			var/value = piece_value(piece, point)
			root_node.score += ((piece > 0) == (side == 1)) ? value : -value
	search_stack = list(root_node)

// 三层内不可能复现本次搜索先前的局面，所以只有实战中已出现两次的局面才需核对长将。
/datum/bg_rules/xiangqi/proc/search_repetition(list/record)
	var/list/history = records.Copy()
	for(var/datum/bg_xq_node/frame as anything in search_stack)
		if(frame.record)
			history += list(frame.record)
	history += list(record)
	return repetition_result(record["key"], history)

/datum/bg_rules/xiangqi/proc/search_move(datum/bg_xq_node/frame, list/candidate)
	var/list/position = frame.board.Copy()
	var/origin = candidate[1]
	var/target = candidate[2]
	var/next_quiet = position[target] ? 0 : frame.quiet + 1
	position[target] = position[origin]
	position[origin] = 0
	var/opponent = 3 - frame.side
	var/leaf = search_stack.len >= search_depth
	var/list/replies = available(position, opponent, leaf)
	var/mate = XQ_MATE_SCORE - search_stack.len
	if(!replies.len)
		frame.accept(candidate, mate)
		return
	var/check = checked(position, position.Find(opponent == 1 ? 1 : -1))
	var/key = position_key(position, opponent)
	var/list/record = list("key" = key, "side" = frame.side, "check" = check)
	if(repetitions[key] >= 2)
		var/result = search_repetition(record)
		frame.accept(candidate, result == 3 ? 0 : (result == frame.side ? mate : -mate))
		return
	if(next_quiet >= 120)
		frame.accept(candidate, 0)
		return
	var/value = frame.score + candidate[3]
	if(leaf)
		frame.accept(candidate, value + (check ? 24 : 0))
		return
	var/datum/bg_xq_node/child = new
	child.board = position
	child.side = opponent
	child.moves = ordered_moves(position, replies)
	child.alpha_floor = -frame.beta_ceiling
	child.beta_ceiling = -frame.alpha_floor
	child.score = -value
	child.record = record
	child.quiet = next_quiet
	search_stack += child

// 每次最多扩展 32 个节点，跨 tick 仅保留显式搜索栈。到时取最近完整一层的答案。
/datum/bg_rules/xiangqi/ai_step(side)
	if(!search_stack)
		deadline = world.time + 2 SECONDS
		start_depth(side)
	var/batch = 0
	var/datum/bg_xq_node/frame = search_stack[search_stack.len]
	while(TRUE)
		if(frame.index > frame.moves.len || frame.alpha_floor >= frame.beta_ceiling)
			if(search_stack.len > 1)
				search_stack.len--
				var/datum/bg_xq_node/parent_node = search_stack[search_stack.len]
				parent_node.accept(parent_node.moves[parent_node.index - 1], -frame.best)
				frame = parent_node
				continue
			completed_choice = frame.choice
			if(search_depth >= 3 || frame.moves.len <= 1 || frame.best >= XQ_MATE_SCORE - 3)
				break
			search_depth++
			start_depth(side)
			frame = search_stack[1]
		if(nodes_examined >= XQ_NODE_LIMIT || world.time >= deadline)
			break
		if(batch >= XQ_CHUNK_SIZE || TICK_CHECK)
			return null
		var/list/candidate = frame.moves[frame.index]
		frame.index++
		nodes_examined++
		batch++
		search_move(frame, candidate)
		frame = search_stack[search_stack.len]
	var/datum/bg_xq_node/root_node = search_stack[1]
	var/list/selected = completed_choice || root_node.choice
	if(!selected && root_node.moves.len)
		selected = root_node.moves[1]
	reset_ai()
	return selected ? list(selected[1], selected[2]) : null

#undef XQ_MATE_SCORE
#undef XQ_NODE_LIMIT
#undef XQ_CHUNK_SIZE
