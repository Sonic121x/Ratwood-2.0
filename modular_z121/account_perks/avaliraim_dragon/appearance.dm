// dragon.dmi 只有四个四向静态姿势。masks.dmi 保存分区、纹理和角棘，不含动作帧。
#define Z121_DRAGON_MASKS 'modular_z121/account_perks/avaliraim_dragon/icons/masks.dmi'

/proc/z121_dragon_color_layer(state, red_part, green_part, blue_part)
	var/icon/layer = icon(Z121_DRAGON_MASKS, state)
	layer.MapColors(red_part, green_part, blue_part, "#000000")
	return layer

// 各花纹在四种姿势之间复用。用分区亮度同时限制花纹的明暗和覆盖范围。
/proc/z121_dragon_mark(icon/result, list/style, region, state, red_channel)
	var/pattern = style["[region]_pattern"]
	if(pattern == "none")
		return
	var/icon/mask = icon(Z121_DRAGON_MASKS, state)
	var/r = red_channel ? 1 : 0
	var/g = 1 - r
	mask.MapColors(r,r,r,r, g,g,g,g, 0,0,0,0, 0,0,0,0, 0,0,0,0)
	var/icon/mark = icon(Z121_DRAGON_MASKS, pattern)
	mark.Blend(style["[region]_pattern_color"], ICON_MULTIPLY)
	mark.Blend(mask, ICON_MULTIPLY)
	result.Blend(mark, ICON_OVERLAY)

/proc/z121_dragon_paint(list/style, pose)
	var/icon/result = icon(Z121_DRAGON_MASKS, "[pose]_skin")
	result.Blend(z121_dragon_color_layer("[pose]_c1", style["head"], style["body"], style["belly"]), ICON_OVERLAY)
	result.Blend(z121_dragon_color_layer("[pose]_c2", style["wing_bone"], style["wing_membrane"], style["claw"]), ICON_OVERLAY)
	result.Blend(z121_dragon_color_layer("[pose]_c3", style["tail"], style["tail_tip"], style["claw_tip"]), ICON_OVERLAY)
	result.Blend(z121_dragon_color_layer("[pose]_c4", style["eye_left"], style["eye_right"], style["spine"]), ICON_OVERLAY)
	z121_dragon_mark(result, style, "head", "[pose]_c1", TRUE)
	z121_dragon_mark(result, style, "body", "[pose]_c1", FALSE)
	z121_dragon_mark(result, style, "wing", "[pose]_c2", FALSE)
	z121_dragon_mark(result, style, "tail", "[pose]_c3", TRUE)
	var/spines = style["spine_shape"]
	if(spines != "none")
		var/crest = spines == "tall" ? "crest" : "spines"
		result.Blend(z121_dragon_color_layer("[pose]_[crest]", style["spine"], "#332A44", "#E5F7FF"), ICON_OVERLAY)
	var/horns = style["horn_shape"]
	result.Blend(z121_dragon_color_layer("[pose]_[horns]", style["horn"], "#342437", "#FFFAE4"), ICON_OVERLAY)
	return result

// 只有主动摇尾时才从已着色的静态图里取出尾尖，身体、翅膀及前爪保持不动。
/proc/z121_dragon_wag_icon(icon/source, pose)
	var/icon/result = new()
	for(var/direction in GLOB.cardinals)
		var/icon/mask = icon(Z121_DRAGON_MASKS, "[pose]_wag", direction)
		var/icon/part = icon(source, "", direction)
		var/icon/still = icon(part)
		part.AddAlphaMask(mask)
		mask.MapColors(0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,-1, 1,1,1,1)
		still.AddAlphaMask(mask)
		var/frame = 0
		for(var/amount in list(0, 1, 0, -1))
			var/icon/combined = icon(still)
			combined.Blend(part, ICON_OVERLAY, 1 + amount, 1)
			result.Insert(combined, "", direction, ++frame, delay = 2)
	return result

// 地图、试色和怀抱使用同一套配色。只有已确认的组合写入缓存。
/proc/z121_dragon_icon(list/style, pose = "idle", wagging = FALSE, cache_result = TRUE)
	var/static/list/cache
	var/static/default_key
	if(!cache)
		cache = list()
		default_key = json_encode(z121_dragon_default_style())
	if(!(pose in list("idle", "fly", "rest", "beg", "held")))
		pose = "idle"
	var/style_key = style ? json_encode(style) : default_key
	var/cache_key = "[pose]|[wagging]|[style_key]"
	if(cache[cache_key])
		return cache[cache_key]
	var/icon/result
	if(pose == "held")
		result = icon(z121_dragon_icon(style, cache_result = cache_result))
		result.Scale(32, 32)
	else
		if(style_key == default_key)
			result = icon('modular_z121/account_perks/avaliraim_dragon/icons/dragon.dmi', pose)
		else
			result = z121_dragon_paint(style, pose)
		if(wagging)
			result = z121_dragon_wag_icon(result, pose)
	result.GetPixel(1, 1)
	if(!cache_result)
		return result
	if(length(cache) >= 24)
		cache.Cut(1, 2)
	cache[cache_key] = result
	return result

#undef Z121_DRAGON_MASKS
