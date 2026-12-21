/// 仪式配乐独占一个临时声道，释放前先停止所有听众的播放。
/datum/star_track
	var/channel
	var/list/heard = list()

/datum/star_track/New()
	. = ..()
	channel = SSsounds.reserve_sound_channel_for_datum(src)

/datum/star_track/proc/play(client/listener, file, elapsed, volume)
	if(!channel)
		return
	if(!volume || !file)
		if(heard[listener])
			SEND_SOUND(listener, sound(null, channel = channel))
			heard -= listener
		return
	var/key = "[file]|[volume]"
	if(heard[listener] == key)
		return
	heard[listener] = key
	var/sound/clip = sound(file, channel = channel, volume = volume, wait = FALSE)
	clip.offset = elapsed / 10
	SEND_SOUND(listener, clip)

/datum/star_track/Destroy()
	for(var/client/listener as anything in heard)
		if(listener)
			SEND_SOUND(listener, sound(null, channel = channel))
	heard = null
	return ..()

/atom/movable/screen/star_canopy
	name = "星幕"
	icon = 'modular_z121/spells/arcane/star_creation/canopy.dmi'
	icon_state = "dust"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	screen_loc = "CENTER-7,CENTER-7"
	alpha = 190

/atom/movable/screen/newborn_star
	icon = STAR_ICON
	icon_state = "star"
	color = "#fff2bc"
	screen_loc = "CENTER+3,NORTH-1"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/star_wave
	icon = STAR_CIRCLE
	icon_state = "halo"
	color = "#ffe298"
	screen_loc = "CENTER-3,CENTER-3"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/datum/star_broadcast
	var/atom/movable/screen/star_canopy/sky
	var/atom/movable/screen/text/caption
	var/atom/movable/screen/newborn_star/sun
	var/datum/star_track/music
	var/list/waves = list()
	var/line = 0
	var/headline
	var/failed = FALSE
	var/caption_cleared = FALSE
	var/static/list/score = list(
		list(0, "诸神将群星悬于天穹，教凡人仰望。"),
		list(6 SECONDS, "而今夜，凡人要亲手点亮一颗星辰。"),
		list(12 SECONDS, "群山深处的火焰，古老森林的心脏，沉睡于大地之下的力量……"),
		list(21 SECONDS, "它们正在回应三个凡人的呼唤。"),
		list(31 SECONDS, "黄金为骨，白银为血，虚空为心。"),
		list(41 SECONDS, "他们正在铸造一件从未存在于人间的事物。"),
		list(61 SECONDS, "诸神留下的星图，只画到了这里。"),
		list(68 SECONDS, "而余下的空白……"),
		list(75 SECONDS, "将由凡人亲手书写。"),
		list(84 SECONDS, "从今往后，教孩子们辨认星辰的人，要多教一个名字了。"),
	)

/datum/star_broadcast/proc/start(turf/center)
	music = new
	sky = new
	caption = new
	caption.screen_loc = "CENTER-7,NORTH-3"
	caption.maptext_height = 72
	var/place = get_building_area_display(center)
	to_chat(world, span_boldnotice("【天穹补遗】钟声自[place || "远方"]传来。三名法师正在举行造星大仪！"))

/datum/star_broadcast/proc/phase(index)
	var/static/list/titles = list("壹　窃取地火", "贰　铸造天穹", "叁　凡人登天")
	headline = titles[index]
	sky.icon_state = index == 1 ? "dust" : "vault"
	sky.color = index == 3 ? "#efceff" : null
	if(index == 2)
		sun = new
		sun.icon_state = "darkstar"
		sun.screen_loc = "CENTER,NORTH-1"
		sun.transform = matrix().Scale(0.24)
		animate(sun, transform = matrix().Scale(1.5), time = 53 SECONDS)
	refresh_caption(null)

/datum/star_broadcast/proc/refresh_caption(words)
	caption.maptext = "<div style='font-family:Microsoft YaHei;text-align:center;-dm-text-outline:1px black;color:#ffdf95;font-size:12px'>[headline]</div><div style='font-family:Microsoft YaHei;text-align:center;-dm-text-outline:1px black;color:white;font-size:13px'>[words]</div>"

/datum/star_broadcast/proc/sync(elapsed)
	if(!failed)
		var/previous = line
		while(line < length(score) && elapsed >= score[line + 1][1])
			line++
		if(line != previous)
			caption_cleared = FALSE
			refresh_caption(score[line][2])
			to_chat(world, span_notice("「[score[line][2]]」"))
		else if(!caption_cleared && elapsed - score[line][1] >= 9 SECONDS)
			caption_cleared = TRUE
			refresh_caption(null)
	var/theme = failed ? 'modular_z121/spells/arcane/star_creation/sound/fracture.ogg' : 'modular_z121/spells/arcane/star_creation/sound/firmament.ogg'
	for(var/client/listener as anything in GLOB.clients)
		if(!listener?.mob)
			continue
		listener.screen |= sky
		listener.screen |= caption
		if(sun)
			listener.screen |= sun
		if(length(waves))
			listener.screen |= waves
		var/datum/preferences/prefs = listener.prefs
		if(!prefs)
			continue
		music.play(listener, theme, elapsed, round(prefs.at_overall(prefs.musicvol) * 0.78))

/datum/star_broadcast/proc/triumph(star_name, creators)
	headline = "新星诞生　「[star_name]」"
	to_chat(world, span_boldnotice("【新星诞生】[creators]在天穹点亮了「[star_name]」。一枚天穹仪落回凡间。"))
	sun.icon_state = "star"
	sun.screen_loc = "CENTER,CENTER"
	sun.transform = matrix().Scale(0.1)
	animate(sun, transform = matrix().Scale(4.5), time = 6, easing = QUAD_EASING | EASE_OUT, flags = ANIMATION_END_NOW)
	animate(transform = matrix(), pixel_y = 156, time = 42, easing = SINE_EASING)
	animate(sky, alpha = 0, time = 58)
	for(var/i in 1 to 3)
		var/atom/movable/screen/star_wave/wave = new
		waves += wave
		if(i == 2)
			wave.color = "#a5edff"
		wave.transform = matrix().Scale(0.12)
		animate(wave, transform = matrix().Scale(2.8), alpha = 0, time = 12 + i * 8, easing = QUAD_EASING | EASE_OUT)
	sync(84 SECONDS)
	new /datum/star_night(star_name)

/datum/star_broadcast/proc/collapse()
	failed = TRUE
	// 仪式失败后会立即清空 show，计时器须持有广播本身，直到星陨字幕和配乐清理完毕。
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(qdel), src), 6 SECONDS)
	headline = "造星大仪　星陨"
	var/words = "那道几乎触及天穹的光，终究坠回了大地。"
	refresh_caption(words)
	to_chat(world, span_warning("「[words]」"))
	sky.color = "#f57586"
	animate(sky, alpha = 0, time = 48)
	if(sun)
		animate(sun, transform = matrix().Scale(0.01), alpha = 0, time = 12, flags = ANIMATION_END_NOW)
	sync(0)

/datum/star_broadcast/Destroy()
	for(var/client/listener as anything in GLOB.clients)
		listener.screen -= sky
		listener.screen -= caption
		if(sun)
			listener.screen -= sun
		listener.screen -= waves
	QDEL_LIST(waves)
	QDEL_NULL(music)
	QDEL_NULL(sky)
	QDEL_NULL(caption)
	QDEL_NULL(sun)
	return ..()

/// 每局只诞生一次。仅在室外夜空添加一点光，不改写昼夜、天气或照明。
/datum/star_night
	var/atom/movable/screen/newborn_star/star

/datum/star_night/New(star_name)
	. = ..()
	star = new
	star.name = star_name
	star.transform = matrix().Scale(0.66)
	addtimer(CALLBACK(src, PROC_REF(refresh)), 6 SECONDS)

/datum/star_night/proc/refresh()
	for(var/client/listener as anything in GLOB.clients)
		var/turf/ground = get_turf(listener.mob)
		if(GLOB.tod == "night" && ground && ground.can_see_sky())
			listener.screen |= star
		else
			listener.screen -= star
	addtimer(CALLBACK(src, PROC_REF(refresh)), 3 SECONDS)
