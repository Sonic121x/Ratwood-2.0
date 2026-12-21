// 棋盘自黑方左上角起按行编号 1..90。正数为红方，负数为黑方。
#define XQ_GENERAL 1
#define XQ_ADVISOR 2
#define XQ_ELEPHANT 3
#define XQ_HORSE 4
#define XQ_ROOK 5
#define XQ_CANNON 6
#define XQ_SOLDIER 7
#define XQ_FILE(point) (((point) - 1) % 9)
#define XQ_ROW(point) (round(((point) - 1) / 9))

// 各桌共用几何关系。马和象的每条走法记录落点及必须为空的马腿或象眼。
/datum/bg_xq_square
	var/list/rays = list()
	var/list/general = list()
	var/list/advisor = list()
	var/list/elephant = list()
	var/list/horse = list()
	var/list/incoming_horses = list()
	var/list/red_pawn = list()
	var/list/black_pawn = list()

/datum/bg_rules/xiangqi
	width = 9
	height = 10
	var/static/list/squares
	var/list/cached_moves = list(null, null)
	var/list/records = list()
	var/list/repetitions = list()
	var/quiet = 0

/datum/bg_rules/xiangqi/New()
	. = ..()
	if(!squares)
		build_squares()
	cells = list(
		-5, -4, -3, -2, -1, -2, -3, -4, -5,
		 0,  0,  0,  0,  0,  0,  0,  0,  0,
		 0, -6,  0,  0,  0,  0,  0, -6,  0,
		-7,  0, -7,  0, -7,  0, -7,  0, -7,
		 0,  0,  0,  0,  0,  0,  0,  0,  0,
		 0,  0,  0,  0,  0,  0,  0,  0,  0,
		 7,  0,  7,  0,  7,  0,  7,  0,  7,
		 0,  6,  0,  0,  0,  0,  0,  6,  0,
		 0,  0,  0,  0,  0,  0,  0,  0,  0,
		 5,  4,  3,  2,  1,  2,  3,  4,  5,
	)
	var/key = position_key(cells, 1)
	records += list(list("key" = key, "notation" = ""))
	repetitions[key] = 1

/datum/bg_rules/xiangqi/proc/build_squares()
	squares = list()
	for(var/point in 1 to 90)
		squares += new /datum/bg_xq_square
	var/list/straight = list(list(1, 0), list(-1, 0), list(0, 1), list(0, -1))
	var/list/diagonal = list(list(1, 1), list(1, -1), list(-1, 1), list(-1, -1))
	for(var/point in 1 to 90)
		var/datum/bg_xq_square/square = squares[point]
		var/x = XQ_FILE(point)
		var/y = XQ_ROW(point)
		for(var/list/vector as anything in straight)
			var/dx = vector[1]
			var/dy = vector[2]
			var/nx = x + dx
			var/ny = y + dy
			if(nx < 0 || nx > 8 || ny < 0 || ny > 9)
				continue
			var/step_point = point + dx + 9 * dy
			var/list/ray = list()
			while(nx >= 0 && nx <= 8 && ny >= 0 && ny <= 9)
				ray += 1 + nx + ny * 9
				nx += dx
				ny += dy
			square.rays += list(ray)
			if(in_palace(x + dx, y + dy))
				square.general += step_point
			if(dy == -1 || (dx && y <= 4))
				square.red_pawn += step_point
			if(dy == 1 || (dx && y >= 5))
				square.black_pawn += step_point

			// 先走两步直线，再沿垂直方向左右偏移一格。
			for(var/bend in list(-1, 1))
				nx = x + 2 * dx + bend * dy
				ny = y + 2 * dy + bend * dx
				if(nx < 0 || nx > 8 || ny < 0 || ny > 9)
					continue
				var/to_point = 1 + nx + ny * 9
				square.horse += list(list(to_point, step_point))
				var/datum/bg_xq_square/arrival = squares[to_point]
				arrival.incoming_horses += list(list(point, step_point))
		for(var/list/vector as anything in diagonal)
			var/dx = vector[1]
			var/dy = vector[2]
			var/offset = dx + 9 * dy
			if(in_palace(x + dx, y + dy))
				square.advisor += point + offset
			var/nx = x + 2 * dx
			var/ny = y + 2 * dy
			if(nx >= 0 && nx <= 8 && ny >= 0 && ny <= 9 && (y < 5) == (ny < 5))
				square.elephant += list(list(point + 2 * offset, point + offset))

/datum/bg_rules/xiangqi/proc/in_palace(x, y)
	return x >= 3 && x <= 5 && ((y >= 0 && y <= 2) || (y >= 7 && y <= 9))

// 从将帅所在点反查攻击。敌士、象不可能进入己方九宫，兵卒到此必已过河。
/datum/bg_rules/xiangqi/proc/checked(list/board, king)
	var/datum/bg_xq_square/square = squares[king]
	var/enemy = -board[king]
	for(var/list/attack as anything in square.incoming_horses)
		if(board[attack[1]] == enemy * XQ_HORSE && !board[attack[2]])
			return TRUE
	for(var/list/ray as anything in square.rays)
		var/screened = FALSE
		for(var/point in ray)
			var/occupant = board[point]
			if(!occupant)
				continue
			if(screened)
				if(occupant == enemy * XQ_CANNON)
					return TRUE
				break
			if(occupant == enemy * XQ_ROOK)
				return TRUE
			if(occupant == enemy * XQ_GENERAL && XQ_FILE(point) == XQ_FILE(king))
				return TRUE
			if(occupant == enemy * XQ_SOLDIER && (point == king + 9 * enemy || abs(point - king) == 1))
				return TRUE
			screened = TRUE
	return FALSE

/datum/bg_rules/xiangqi/proc/candidates(list/board, origin, piece)
	var/datum/bg_xq_square/square = squares[origin]
	var/kind = abs(piece)
	switch(kind)
		if(XQ_GENERAL)
			return square.general
		if(XQ_ADVISOR)
			return square.advisor
		if(XQ_SOLDIER)
			return piece > 0 ? square.red_pawn : square.black_pawn
		if(XQ_ELEPHANT, XQ_HORSE)
			var/list/jumps = list()
			var/list/paths = kind == XQ_HORSE ? square.horse : square.elephant
			for(var/list/path as anything in paths)
				if(!board[path[2]])
					jumps += path[1]
			return jumps
	var/list/options = list()
	for(var/list/ray as anything in square.rays)
		var/screened = FALSE
		for(var/point in ray)
			if(board[point])
				if(kind == XQ_ROOK || screened)
					options += point
					break
				screened = TRUE
			else if(!screened)
				options += point
	return options

// 玩家与搜索共用此处的自将检查。仅需判断有无合法应手时可提前返回。
/datum/bg_rules/xiangqi/proc/available(list/board, side, first_only = FALSE)
	var/list/result = list()
	var/color_sign = side == 1 ? 1 : -1
	var/king = board.Find(color_sign * XQ_GENERAL)
	for(var/origin in 1 to 90)
		var/piece = board[origin]
		if(piece * color_sign <= 0)
			continue
		var/list/allowed = list()
		for(var/target in candidates(board, origin, piece))
			var/taken = board[target]
			if(taken * color_sign > 0 || abs(taken) == XQ_GENERAL)
				continue
			board[origin] = 0
			board[target] = piece
			var/unsafe = checked(board, origin == king ? target : king)
			board[origin] = piece
			board[target] = taken
			if(unsafe)
				continue
			allowed += target
			if(first_only)
				break
		if(allowed.len)
			result["[origin]"] = allowed
			if(first_only)
				break
	return result

/datum/bg_rules/xiangqi/legal(side)
	if(winner || (side != 1 && side != 2))
		return list()
	if(!cached_moves[side])
		cached_moves[side] = available(cells, side)
	return cached_moves[side]

/datum/bg_rules/xiangqi/proc/position_key(list/board, next_side)
	// 每格恰有一个数字，可选的负号标明黑子。
	return "[next_side][jointext(board, "")]"

// records 首项是初始局面。回溯至第一次出现该局面，检查两个循环的全部将军记录。
/datum/bg_rules/xiangqi/proc/repetition_result(key, list/history)
	var/list/continuous = list(TRUE, TRUE)
	var/seen = 0
	for(var/i = history.len, i >= 2, i--)
		var/list/entry = history[i]
		if(!entry["check"])
			continuous[entry["side"]] = FALSE
		var/list/before = history[i - 1]
		if(before["key"] == key)
			seen++
			if(seen == 2)
				break
	if(continuous[1] == continuous[2])
		return 3
	return continuous[1] ? 2 : 1

/datum/bg_rules/xiangqi/play(side, origin, target)
	if(winner || side != (records.len % 2 ? 1 : 2))
		return "现在不能走棋。"
	if(!isnum(origin) || !isnum(target) || origin != round(origin) || target != round(target) || origin < 1 || origin > 90 || target < 1 || target > 90)
		return "请在棋盘上选择棋子和落点。"
	var/list/moves = legal(side)
	var/list/targets = moves["[origin]"]
	if(!targets || !(target in targets))
		return notice ? "己方正在被将军，必须先应将。" : "这步棋不合法。"
	reset_ai()
	notation = describe_move(origin, target)
	var/taken = cells[target]
	var/previous_quiet = quiet
	quiet = taken ? 0 : quiet + 1
	cells[target] = cells[origin]
	cells[origin] = 0
	cached_moves = list(null, null)
	var/opponent = 3 - side
	var/check = checked(cells, cells.Find(side == 1 ? -XQ_GENERAL : XQ_GENERAL))
	var/key = position_key(cells, opponent)
	records += list(list("key" = key, "side" = side, "origin" = origin, "target" = target, "taken" = taken, "quiet" = previous_quiet, "check" = check, "notation" = notation))
	repetitions[key] = (repetitions[key] || 0) + 1
	notice = check ? "将军" : ""
	var/list/replies = legal(opponent)
	if(!replies.len)
		winner = side
		reason = check ? "将死" : "困毙"
	else if(repetitions[key] >= 3)
		winner = repetition_result(key, records)
		reason = winner == 3 ? "相同局面出现三次，和棋" : "单方长将，长将方判负"
	else if(quiet >= 120)
		winner = 3
		reason = "连续六十回合未吃子，和棋"
	return null

/datum/bg_rules/xiangqi/undo()
	if(records.len < 2)
		return FALSE
	reset_ai()
	var/list/entry = records[records.len]
	records.len--
	var/key = entry["key"]
	if(repetitions[key] == 1)
		repetitions -= key
	else
		repetitions[key]--
	cells[entry["origin"]] = cells[entry["target"]]
	cells[entry["target"]] = entry["taken"]
	quiet = entry["quiet"]
	cached_moves = list(null, null)
	winner = 0
	reason = ""
	var/list/previous = records[records.len]
	notice = previous["check"] ? "将军" : ""
	notation = previous["notation"]
	return TRUE

/datum/bg_rules/xiangqi/proc/numeral(value, red)
	var/static/list/red_digits = list("一", "二", "三", "四", "五", "六", "七", "八", "九")
	return red ? red_digits[value] : "[value]"

/datum/bg_rules/xiangqi/proc/describe_move(origin, target)
	var/static/list/red_pieces = list("帅", "仕", "相", "马", "车", "炮", "兵")
	var/static/list/black_pieces = list("将", "士", "象", "马", "车", "炮", "卒")
	var/piece = cells[origin]
	var/kind = abs(piece)
	var/red = piece > 0
	var/glyph = red ? red_pieces[kind] : black_pieces[kind]
	var/column = XQ_FILE(origin)
	var/rank_delta = XQ_ROW(origin) - XQ_ROW(target)
	var/action = !rank_delta ? "平" : ((red ? rank_delta : -rank_delta) > 0 ? "进" : "退")
	var/destination = red ? 9 - XQ_FILE(target) : 1 + XQ_FILE(target)
	if(column == XQ_FILE(target))
		destination = abs(rank_delta)
	var/file_name = numeral(red ? 9 - column : column + 1, red)
	var/prefix = "[glyph][file_name]"
	if(kind >= XQ_HORSE)
		var/ahead = 0
		var/behind = 0
		for(var/y in 0 to 9)
			var/point = 1 + column + 9 * y
			if(point == origin || cells[point] != piece)
				continue
			if(red ? point < origin : point > origin)
				ahead++
			else
				behind++
		if(ahead || behind)
			var/order = !ahead ? "前" : "后"
			if(ahead && behind)
				order = ahead + behind == 2 ? "中" : numeral(ahead + 1, TRUE)
			prefix = "[order][glyph]"
			// 若有两路以上的兵卒重叠，再写出所在路数以区分。
			if(kind == XQ_SOLDIER)
				var/list/occupied_files = list()
				for(var/point in 1 to 90)
					if(cells[point] != piece || XQ_FILE(point) == column)
						continue
					if(XQ_FILE(point) in occupied_files)
						prefix += file_name
						break
					occupied_files += XQ_FILE(point)
	return "[prefix][action][numeral(destination, red)]"

#undef XQ_GENERAL
#undef XQ_ADVISOR
#undef XQ_ELEPHANT
#undef XQ_HORSE
#undef XQ_ROOK
#undef XQ_CANNON
#undef XQ_SOLDIER
#undef XQ_FILE
#undef XQ_ROW
