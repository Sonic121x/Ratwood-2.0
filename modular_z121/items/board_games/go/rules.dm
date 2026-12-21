// 从左上角起逐行编号。0 为空点，1 为黑子，-1 为白子。落点编号 0 表示停一手。
/datum/bg_rules/go
	var/list/neighbors
	var/list/positions = list()
	var/list/plies = list()
	var/passes = 0

/datum/bg_rules/go/New(size = 13, handicap = 3.75)
	. = ..()
	width = (size in list(9, 13, 19)) ? size : 13
	height = width
	komi = handicap
	cells = new/list(width * height)
	neighbors = new/list(cells.len)
	for(var/p in 1 to cells.len)
		cells[p] = 0
		var/list/adjacent = list()
		if((p - 1) % width)
			adjacent += p - 1
		if(p % width)
			adjacent += p + 1
		if(p > width)
			adjacent += p - width
		if(p <= cells.len - width)
			adjacent += p + width
		neighbors[p] = adjacent
	positions[position_key(cells, 1)] = 1
	dead = list()
	suggested = list()

// 使用完整盘面和下一行棋方。三个取值均能唯一拆分，停一手产生的同形也计入历史。
/datum/bg_rules/go/proc/position_key(list/board, next_side)
	return "[next_side]:[jointext(board, "")]"

/datum/bg_rules/go/proc/point_name(p)
	var/column = (p - 1) % width + 1
	var/row = height - round((p - 1) / width)
	return "[copytext("ABCDEFGHJKLMNOPQRST", column, column + 1)][row]"

// 迭代遍历同色棋串或连通空点。棋串的边界只收集气，空区的边界只收集棋子。
/datum/bg_rules/go/proc/collect(list/board, start, list/edge, list/seen)
	var/list/points = list(start)
	seen[start] = TRUE
	var/stone = board[start]
	for(var/i = 1, i <= points.len, i++)
		for(var/p in neighbors[points[i]])
			if(board[p] == stone)
				if(!seen[p])
					seen[p] = TRUE
					points += p
			else if(!board[p] || !stone)
				edge |= p
	return points

// 所有试下都在副本上完成。先提对方无气的棋，再判断禁着点和全局同形。
/datum/bg_rules/go/proc/try_point(side, target, list/result)
	if(cells[target])
		return "这里已经有棋子了。"
	var/stone = side == 1 ? 1 : -1
	var/list/board = cells.Copy()
	board[target] = stone
	var/list/seen = new/list(cells.len)
	var/list/taken = list()
	for(var/p in neighbors[target])
		if(board[p] != -stone || seen[p])
			continue
		var/list/air = list()
		var/list/chain = collect(board, p, air, seen)
		if(!air.len)
			taken += chain
	for(var/p in taken)
		board[p] = 0
	var/list/liberties = list()
	var/list/placed = collect(board, target, liberties, seen)
	if(!liberties.len)
		return "这里是禁着点，落子后己方无气。"
	var/key = position_key(board, 3 - side)
	if(positions[key])
		return "禁止全局同形，请先在别处落子。"
	result["board"] = board
	result["key"] = key
	result["taken"] = taken
	result["air"] = liberties.len
	result["size"] = placed.len
	return null

/datum/bg_rules/go/play(side, origin, target)
	if(winner || scoring)
		return "现在不能落子。"
	if((side != 1 && side != 2) || !isnum(target) || target != round(target) || target < 0 || target > cells.len)
		return "无效的落子位置。"
	var/list/record = list("target" = target, "side" = side, "passes" = passes, "notation" = notation, "notice" = notice)
	var/key
	if(target)
		var/list/result = list()
		var/problem = try_point(side, target, result)
		if(problem)
			return problem
		cells = result["board"]
		key = result["key"]
		var/list/taken = result["taken"]
		record["taken"] = taken
		notation = point_name(target)
		notice = taken.len ? "提取了 [taken.len] 子。" : ""
		passes = 0
	else
		passes++
		notation = "停一手"
		notice = passes == 1 ? "若下一方也停一手，将进入死子确认。" : "请确认死子。有争议时可以继续下棋。"
		key = position_key(cells, 3 - side)
	record["key"] = key
	plies += list(record)
	positions[key] = positions[key] ? positions[key] + 1 : 1
	if(passes == 2)
		scoring = TRUE
		suggested = estimate_dead()
		restore_suggestion()
	return null

/datum/bg_rules/go/undo()
	if(!plies.len)
		return FALSE
	var/list/record = plies[plies.len]
	plies.len--
	var/key = record["key"]
	if(positions[key] > 1)
		positions[key] = positions[key] - 1
	else
		positions -= key
	var/target = record["target"]
	if(target)
		cells[target] = 0
		var/captured = record["side"] == 1 ? -1 : 1
		for(var/p in record["taken"])
			cells[p] = captured
	passes = record["passes"]
	notation = record["notation"]
	notice = record["notice"]
	winner = 0
	reason = ""
	scoring = FALSE
	suggested = list()
	dead = list()
	score = null
	return TRUE

// 同一片空区只接触一种颜色才归该方。单局双方都未下子时全盘也视作公空。
/datum/bg_rules/go/proc/owner_of(list/board, list/edge)
	var/owner = 0
	for(var/p in edge)
		if(owner && owner != board[p])
			return 0
		owner = board[p]
	return owner

// 每个点引用所属棋串或空区，共享各串的气，避免估计死子和选点时反复遍历。
/datum/bg_rules/go/proc/analyze_board()
	var/list/seen = new/list(cells.len)
	var/list/regions = new/list(cells.len)
	for(var/p in 1 to cells.len)
		if(seen[p])
			continue
		var/list/edge = list()
		var/list/points = collect(cells, p, edge, seen)
		var/list/region = list("points" = points, "edge" = edge)
		if(!cells[p])
			region["owner"] = owner_of(cells, edge)
		for(var/member in points)
			regions[member] = region
	return regions

// 只建议移除被强敌包围、没有两眼也难以逃出的孤串。相邻敌串气紧时留给棋手判断。
/datum/bg_rules/go/proc/enclosed(list/regions, list/chain, stone)
	var/list/points = chain["points"]
	var/list/liberties = chain["edge"]
	if(liberties.len > 3)
		return FALSE
	var/list/boundary = list()
	for(var/p in points)
		for(var/n in neighbors[p])
			if(cells[n] == -stone)
				boundary |= n
	var/eyes = 0
	var/room = 0
	var/list/checked = list()
	for(var/p in liberties)
		var/list/region = regions[p]
		var/list/space = region["points"]
		if(space[1] in checked)
			continue
		checked += space[1]
		room += space.len
		if(room > 4)
			return FALSE
		if(region["owner"] == stone)
			eyes++
			if(eyes >= 2)
				return FALSE
		for(var/n in region["edge"])
			if(cells[n] == -stone)
				boundary |= n
			else if(regions[n] != chain)
				return FALSE
	if(!boundary.len)
		return FALSE
	for(var/n in boundary)
		var/list/enemy = regions[n]
		if(length(enemy["edge"]) <= max(2, liberties.len))
			return FALSE
	return TRUE

/datum/bg_rules/go/proc/estimate_dead()
	var/list/regions = analyze_board()
	var/list/marked = list()
	for(var/p in 1 to cells.len)
		if(!cells[p])
			continue
		var/list/chain = regions[p]
		var/list/points = chain["points"]
		if(points[1] == p && enclosed(regions, chain, cells[p]))
			marked += points
	return marked

/datum/bg_rules/go/toggle_dead(target)
	if(!scoring || !isnum(target) || target != round(target) || target < 1 || target > cells.len || !cells[target])
		return FALSE
	var/list/chain = collect(cells, target, list(), new/list(cells.len))
	if(target in dead)
		dead -= chain
	else
		dead += chain
	count_area()
	return TRUE

/datum/bg_rules/go/proc/restore_suggestion()
	if(!scoring)
		return FALSE
	dead = suggested.Copy()
	count_area()
	return TRUE

// 在副本上移除死子，共有空点平分。净胜以子计，仅扣一次黑贴子。
/datum/bg_rules/go/proc/count_area()
	var/list/board = cells.Copy()
	var/dead_black = 0
	for(var/p in dead)
		if(board[p] == 1)
			dead_black++
		board[p] = 0
	var/black_area = 0
	var/list/seen = new/list(board.len)
	for(var/p in 1 to board.len)
		if(board[p] == 1)
			black_area++
		if(board[p] || seen[p])
			continue
		var/list/edge = list()
		var/list/zone = collect(board, p, edge, seen)
		var/owner = owner_of(board, edge)
		if(owner == 1)
			black_area += zone.len
		else if(!owner)
			black_area += zone.len / 2
	score = list("black" = black_area, "white" = board.len - black_area, "margin" = black_area - board.len / 2 - komi, "deadBlack" = dead_black, "deadWhite" = dead.len - dead_black)

/datum/bg_rules/go/finish_score()
	if(!scoring)
		return
	scoring = FALSE
	var/margin = score["margin"]
	if(margin > 0)
		winner = 1
		reason = "黑棋胜 [margin] 子。"
	else if(margin < 0)
		winner = 2
		reason = "白棋胜 [-margin] 子。"
	else
		winner = 3
		reason = "结算后双方持平，和棋。"
	notice = ""

/datum/bg_rules/go/resume_play()
	if(!scoring)
		return
	scoring = FALSE
	passes = 0
	suggested = list()
	dead = list()
	score = null
	notice = ""
