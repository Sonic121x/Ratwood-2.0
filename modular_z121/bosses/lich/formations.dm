// 坐标偏移仅在独立抽取图案时产生。需要圆心的法阵一律参照本次施法原点。
/datum/z121_lich_cast/bones
	pattern_names = list("错列骨排", "人字骨刺", "阶梯断层", "放射骨刺", "交叉骨架")

/datum/z121_lich_cast/bones/safety_rank(turf/tile, column, row)
	switch(pattern_index)
		if(1)
			return band_rank(column + 2 * (round(row / 4) % 2), row + round(column / 4))
		if(2)
			return band_rank(row - abs(column % 8 - 4), column + 1)
		if(3)
			return band_rank(column - round(row / 3), row + round(column / 4))
		if(4)
			var/dx = tile.x - origin.x
			var/dy = tile.y - origin.y
			var/angle = (dx || dy) ? arctan(dx, dy) : 0
			return band_rank(round((angle + shift_x) / 9), max(abs(dx), abs(dy)) + shift_y)
		if(5)
			var/x = abs(column % 8 - 4)
			var/y = abs(row % 8 - 4)
			return min(3, abs(x - y), x) * 4 + (x + row) % 4
	return ..()

/datum/z121_lich_cast/mist
	pattern_names = list("平行雾带", "交错雾团", "蛇形雾道", "双侧合拢", "螺旋雾带")
	continuous_pattern = TRUE

/datum/z121_lich_cast/mist/safety_rank(turf/tile, column, row)
	var/advance = wave - 1
	switch(pattern_index)
		if(1)
			return band_rank(column - advance, row + round((column - advance) / 4))
		if(2)
			var/x = MODULUS(column - 2 * advance + 2 * round(row / 4), 4)
			var/y = row % 4
			return 4 * (round(x / 2) + 2 * round(y / 2)) + 2 * (x % 2) + y % 2
		if(3)
			return band_rank(row - advance - round(2 * sin(30 * column), 1), column + round((row - advance) / 4))
		if(4)
			return band_rank(abs(tile.x - origin.x) + shift_x + advance, row + (tile.x < origin.x ? 2 : 0))
		if(5)
			var/dx = tile.x - origin.x
			var/dy = tile.y - origin.y
			var/angle = (dx || dy) ? arctan(dx, dy) : 0
			return band_rank(round(sqrt(dx * dx + dy * dy) + angle / 45) + shift_x - advance, round(angle / 15) + shift_y)
	return ..()

/datum/z121_lich_cast/ring
	pattern_names = list("同心圆环", "菱形环", "方形环", "四瓣波环", "交错断环")
	continuous_pattern = TRUE

/datum/z121_lich_cast/ring/safety_rank(turf/tile, column, row)
	var/dx = tile.x - origin.x
	var/dy = tile.y - origin.y
	var/angle = (dx || dy) ? arctan(dx, dy) : 0
	var/radius = sqrt(dx * dx + dy * dy)
	switch(pattern_index)
		if(2)
			radius = abs(dx) + abs(dy)
		if(3)
			radius = max(abs(dx), abs(dy))
		if(4)
			radius *= 1 + 0.2 * cos(4 * angle)
		if(5)
			radius += 2 * MODULUS(round((angle + shift_y) / 45), 2)
	// 第二轮沿同一组等距线外扩两格，已命中名单仍由两轮共用。
	return band_rank(round(radius) + shift_x - 2 * (wave - 1), round(angle / 15) + shift_y)

/datum/z121_lich_cast/judgment
	pattern_names = list("纵向裂隙", "横向雷带", "交叉斜纹", "内缩菱阵", "放射裂隙")

/datum/z121_lich_cast/judgment/safety_rank(turf/tile, column, row)
	switch(pattern_index)
		if(1)
			return band_rank(column, row + round(column / 4))
		if(2)
			return band_rank(row, column - round(row / 4))
		if(3)
			var/x = abs(column % 8 - 3.5)
			var/y = abs(row % 8 - 3.5)
			return min(3, abs(x - y)) * 4 + (column + round(row / 2)) % 4
		if(4)
			var/distance = abs(tile.x - origin.x) + abs(tile.y - origin.y)
			return band_rank(distance + shift_x + wave, column + round(distance / 4))
		if(5)
			var/dx = tile.x - origin.x
			var/dy = tile.y - origin.y
			var/angle = (dx || dy) ? arctan(dx, dy) : 0
			return band_rank(round((angle + shift_y) / 15), round(sqrt(dx * dx + dy * dy)) + shift_x)
	return ..()
