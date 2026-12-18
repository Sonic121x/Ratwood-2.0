// 雷柱和火柱只从最终危险格中选取。预警、动画和裁决伤害共用这份名单。
/datum/z121_lich_cast/proc/pillar_centers()
	var/list/points = list()
	for(var/turf/tile as anything in tiles)
		if(pillar_core(tile.x + shift_x, tile.y + shift_y))
			points |= tile
	return points

/datum/z121_lich_cast/proc/pillar_core(column, row)
	return !(column % 8) && !(row % 8)

/datum/z121_lich_cast/lightning
	pattern_names = list("十字电网", "菱形电网", "分叉闪电", "同心雷圈", "错位蜂巢")

/datum/z121_lich_cast/lightning/finalize_pattern()
	centers = pillar_centers()

/datum/z121_lich_cast/lightning/safety_rank(turf/tile, column, row)
	if(pillar_core(column, row))
		return 15
	var/x = column % 8
	var/y = row % 8
	var/dx = abs(x - 4)
	var/dy = abs(y - 4)
	switch(pattern_index)
		if(1)
			return min(3, dx, dy) * 4 + (max(dx, dy) + 1) % 4
		if(2)
			return min(3, abs(dx + dy - 4)) * 4 + (dx + 2) % 4
		if(3)
			var/trunk = abs(x - 4 + round((y + 1) / 2) % 2)
			return min(3, abs(trunk - clamp(y - 2, 0, 3))) * 4 + (y + 1) % 4
		if(4)
			var/radius = round(sqrt((tile.x - origin.x) ** 2 + (tile.y - origin.y) ** 2))
			return band_rank(radius + shift_x, column + 2 * row)
		if(5)
			var/hx = abs((column + round(row / 4) * 2) % 4 - 2)
			var/hy = abs(row % 4 - 2)
			return max(2 * hx, hx + 2 * hy) + hx
	return 15

/datum/z121_lich_cast/lightning/verdict
	pattern_names = list("方阵雷柱", "错行雷柱", "星形辐射", "环形雷柱", "弧形雷链")

// 每个 7×7 区块保留一个雷核。星形按九宫格辐射，环形每四个区块共用圆心。
/datum/z121_lich_cast/lightning/verdict/pillar_core(column, row)
	var/block_x = round(column / 7)
	var/block_y = round(row / 7)
	var/core_x = 3
	var/core_y = 3
	switch(pattern_index)
		if(2)
			core_x = block_y % 2 ? 5 : 1
		if(3)
			var/spoke_x = block_x % 3 - 1
			var/spoke_y = block_y % 3 - 1
			core_x += spoke_x * (spoke_y ? -2 : 1)
			core_y += spoke_y * (spoke_x ? -2 : 1)
		if(4)
			core_x = 6 - 2 * (block_x % 2) - 4 * (block_y % 2)
			core_y = 2 + 4 * (block_x % 2) - 2 * (block_y % 2)
		if(5)
			core_y += round(2 * sin((block_x * 7 + 3) * 360 / 28), 1)
	return column % 7 == core_x && row % 7 == core_y

/datum/z121_lich_cast/lightning/verdict/safety_rank(turf/tile, column, row)
	if(pillar_core(column, row))
		return 15
	switch(pattern_index)
		if(1)
			return (6 - abs(column % 7 - 3) - abs(row % 7 - 3)) * 2
		if(2)
			var/offset = round(row / 7) % 2 ? 5 : 1
			return min(15, abs(abs(column % 7 - offset) - 3) * 3 + row % 3)
		if(3)
			var/dx = abs(column % 21 - 10)
			var/dy = abs(row % 21 - 10)
			return min(3, dx, dy, abs(dx - dy)) * 4 + (max(dx, dy) + 1) % 4
		if(4)
			var/rx = column % 14 - 6.5
			var/ry = row % 14 - 6.5
			return band_rank(round(sqrt(rx * rx + ry * ry)) - 2, min(abs(rx), abs(ry)) - 0.5)
		if(5)
			return band_rank(row - round(2 * sin(column * 360 / 28), 1), column)
	return 15

/datum/z121_lich_cast/rain
	pattern_names = list("散落星点", "成簇火柱", "流星带", "环形火坑", "分岔火线")

/datum/z121_lich_cast/rain/finalize_pattern()
	centers = pillar_centers()

/datum/z121_lich_cast/rain/safety_rank(turf/tile, column, row)
	if(pillar_core(column, row))
		return 15
	var/x = column % 8
	var/y = row % 8
	switch(pattern_index)
		if(1)
			var/seed = (column * 83 + row * 47) % 101
			return ((seed * seed + 5 * seed) % 101) % 16
		if(2)
			return min(15, (x - 2) ** 2 + (y - 2) ** 2, (x - 5) ** 2 + (y - 6) ** 2)
		if(3)
			return band_rank(column - round(row / 2), row)
		if(4)
			var/dx = (column + 4) % 8 - 4
			var/dy = (row + 4) % 8 - 4
			return min(15, abs(dx * dx + dy * dy - 9))
		if(5)
			var/branch = abs(abs(y - 4) - abs(x - 4))
			return min(3, abs(y - 4), branch) * 4 + (x + 2) % 4
	return 15
