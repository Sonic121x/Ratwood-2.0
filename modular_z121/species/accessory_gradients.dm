// 同一造型的所有朝向、图层和帧共用一套坐标。BYOND 的 y 轴从下向上。
/datum/z121_gradient_bounds
	var/left = INFINITY
	var/right = 0
	var/top = 0
	var/bottom = INFINITY

// 只用于测量轮廓，实际绘制始终保留原图的所有帧和帧延时。
/datum/sprite_accessory
	var/z121_gradient_frames = 1

/datum/sprite_accessory/wings/fairy
	z121_gradient_frames = 4

// 蛾翼与宽翼同为 45×34，条纹直接取对应尺寸的原画。
/datum/sprite_accessory/wings/moth
	gradient_icon = 'icons/mob/sprite_accessory/hair/hair_gradients45x34.dmi'

/datum/sprite_accessory/proc/z121_gradient_bounds(layer_state)
	var/static/list/bounds_cache = list()
	// 去掉最后的 _FRONT、_ADJ 或 _BEHIND，保留造型本身的 _open。
	var/base_state = relevant_layers ? copytext(layer_state, 1, findlasttext(layer_state, "_")) : layer_state
	var/key = "[type]|[base_state]"
	var/datum/z121_gradient_bounds/bounds = bounds_cache[key]
	if(bounds)
		return bounds

	var/list/states = list()
	if(relevant_layers)
		for(var/layer_id in relevant_layers)
			states += "[base_state]_[get_layer_suffix(layer_id)]"
	else
		states += base_state

	// 先合并轮廓，只需扫描一次像素，不读玩家染色后的图标。
	var/icon/silhouette
	for(var/state in states)
		if(!icon_exists(icon, state))
			continue
		for(var/facing in GLOB.cardinals)
			for(var/frame in 1 to z121_gradient_frames)
				var/icon/part = icon(icon, state, facing, frame)
				if(!silhouette)
					silhouette = part
				else
					silhouette.Blend(part, ICON_OVERLAY)

	bounds = new
	if(silhouette)
		var/width = silhouette.Width()
		var/height = silhouette.Height()
		for(var/y in 1 to height)
			for(var/x in 1 to width)
				if(!silhouette.GetPixel(x, y))
					continue
				bounds.left = min(bounds.left, x)
				bounds.right = max(bounds.right, x)
				bounds.top = max(bounds.top, y)
				bounds.bottom = min(bounds.bottom, y)
	bounds_cache[key] = bounds
	return bounds

/datum/sprite_accessory/proc/z121_add_gradient(mutable_appearance/standing, gradient_type, gradient_color)
	var/datum/hair_gradient/gradient = HAIR_GRADIENT(gradient_type)
	var/state = standing.icon_state
	if(color_keys != 1 || !gradient?.icon_state || !icon_exists(icon, state))
		return

	// 仅缓存未染色的图层。自然渐变、染色渐变和不同玩家可复用同一张图。
	var/static/list/gradient_cache = list()
	var/key = "[type]|[state]|[gradient_type]"
	var/icon/result = gradient_cache[key]
	if(!result)
		var/datum/z121_gradient_bounds/bounds = z121_gradient_bounds(state)
		if(!bounds.top)
			return
		result = icon(icon, state)
		var/icon/mask = gradient.z121_make_mask(result, bounds, gradient_icon)
		result.Blend(mask, ICON_MULTIPLY)
		// 到达上限时批量淘汰最早生成的 1/8，避免每次新增都移动整个列表。
		if(length(gradient_cache) >= 512)
			gradient_cache.Cut(1, 65)
		gradient_cache[key] = result

	var/mutable_appearance/overlay = mutable_appearance(result)
	overlay.color = gradient_color
	standing.overlays += overlay

// 线性插值与平滑曲线各占一半，减轻两端的色阶，同时避免中间几行变化过快。
/proc/z121_gradient_color(amount)
	amount = CLAMP01(amount)
	var/smooth = amount * amount * (3 - 2 * amount)
	return rgb(255, 255, 255, round(255 * (amount + smooth) / 2, 1))

// 21 像素宽的分色保留约 7 个中间色。小图也给交界处留出过渡空间。
/proc/z121_split_amount(offset, size)
	return 0.5 + offset / max(5, size * 0.38)

/datum/hair_gradient/proc/z121_make_mask(icon/source, datum/z121_gradient_bounds/bounds, pattern_file)
	var/width = source.Width()
	var/height = source.Height()
	if(icon_state == "streaks")
		return z121_streak_mask(pattern_file, width, height)
	if(icon_state == "vsplit")
		return z121_split_mask(source, bounds)

	// 在原图的副本上覆盖每一帧，只改变叠色强度，不模糊原图轮廓。
	var/icon/mask = icon(source)
	mask.DrawBox(null, 1, 1, width, height)
	var/span = bounds.top - bounds.bottom
	if(icon_state == "wavy" || icon_state == "wavy_spiked")
		z121_draw_waves(mask, bounds)
		return mask

	// 可见高度很小时优先留出中间色，短渐变的过渡带不会比普通渐变更长。
	var/fade_span = span
	switch(icon_state)
		if("short_fade_up", "short_fade_down")
			fade_span = min(span, max(5, span * 0.4))
		if("fadeup", "fadedown")
			fade_span = min(span, max(6, span * 0.72))
	var/inverse = (icon_state in list("fadedown", "short_fade_down", "long_fade_down", "reflected_inverse_high"))
	for(var/y in bounds.bottom to bounds.top)
		var/distance = bounds.top - y
		var/amount = (span < 4) ? (distance + 0.5) / (span + 1) : distance / fade_span
		switch(icon_state)
			if("bottomflat")
				amount = z121_split_amount(distance - span / 2, span + 1)
			if("reflected_high", "reflected_inverse_high")
				// 单行胡须取两色的中间值，极短胡须降低镜像峰谷的反差。
				amount = 0.5 + (abs(amount * 2 - 1) - 0.5) * min(1, span / 6)
		if(inverse)
			amount = 1 - amount
		mask.DrawBox(z121_gradient_color(amount), 1, y, width, y)
	return mask

// 每行只计算一次波浪颜色。尖刺沿用原图每四列一组的错位，宽翼相应加宽。
/datum/hair_gradient/proc/z121_draw_waves(icon/mask, datum/z121_gradient_bounds/bounds)
	var/width = mask.Width()
	var/span = bounds.top - bounds.bottom
	var/bands = max(1, round((span + 1) / 11, 1))
	var/phase = 360 * bands / max(4, span)
	var/amplitude = 0.46 * min(1, span / 8)
	var/list/rows = list()
	// 额外保留上下各一行供尖刺错位取色。
	for(var/distance in -1 to span + 1)
		var/amount = 0.5 - amplitude * cos(distance * phase)
		rows += rgb(255, 255, 255, round(255 * amount, 1))
	var/step_width = max(1, round(width / 32, 1))
	for(var/y in bounds.bottom to bounds.top)
		var/index = bounds.top - y + 2
		mask.DrawBox(rows[index], 1, y, width, y)
		if(icon_state == "wavy_spiked")
			var/offset = -1
			for(var/x = 1 + step_width, x <= width, x += 2 * step_width)
				mask.DrawBox(rows[index + offset], x, y, min(width, x + step_width - 1), y)
				offset = -offset

// 正背面互为镜像，侧面只显示角色该侧的颜色。
/datum/hair_gradient/proc/z121_split_mask(icon/source, datum/z121_gradient_bounds/bounds)
	var/icon/mask = new
	var/center = (bounds.left + bounds.right) / 2
	var/span_width = bounds.right - bounds.left + 1
	for(var/facing in GLOB.cardinals)
		var/icon/side = icon(source, dir = facing)
		side.DrawBox(null, 1, 1, source.Width(), source.Height())
		if(facing == WEST)
			side.DrawBox("#FFFFFF", 1, 1, source.Width(), source.Height())
		else if(facing != EAST)
			var/sign = (facing == SOUTH) ? 1 : -1
			for(var/x in bounds.left to bounds.right)
				var/amount = z121_split_amount(sign * (x - center), span_width)
				side.DrawBox(z121_gradient_color(amount), x, bounds.bottom, x, bounds.top)
		mask.Insert(side, "", facing)
	return mask

// 沿用原贴图的不规则发束，只在水平方向柔化遮罩。窄发型截取局部，不挤压全部条纹。
/datum/hair_gradient/proc/z121_streak_mask(pattern_file, width, height)
	var/static/list/pattern_cache = list()
	var/key = "[pattern_file]|[width]x[height]"
	if(pattern_cache[key])
		return pattern_cache[key]
	var/icon/pattern = icon(pattern_file, icon_state)
	if(pattern.Width() != width || pattern.Height() != height)
		pattern.Scale(width, height)
	// 透明度转成灰度，左右相邻列各贡献 20%，中间列保留 60%。
	pattern.MapColors(0,0,0,0, 0,0,0,0, 0,0,0,0, 1,1,1,0, 0,0,0,1)
	pattern.SwapColor(null, COLOR_BLACK)
	var/icon/fringe = icon(pattern)
	fringe.Blend("#333333", ICON_MULTIPLY)
	pattern.Blend("#999999", ICON_MULTIPLY)
	pattern.Blend(fringe, ICON_OR, 0, 1)
	pattern.Blend(fringe, ICON_OR, 2, 1)
	pattern.BecomeAlphaMask()
	pattern_cache[key] = pattern
	return pattern
