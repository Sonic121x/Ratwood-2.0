/obj/effect/star_plate
	name = "天穹补遗"
	icon = STAR_CIRCLE
	icon_state = "ink"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = SIGIL_LAYER
	pixel_x = -96
	pixel_y = -96
	alpha = 192

/obj/effect/temp_visual/star_fx
	name = "星辉"
	icon = STAR_ICON
	icon_state = "spark"
	randomdir = FALSE
	fade_time = 2

/obj/effect/temp_visual/star_fx/Initialize(mapload, state, lifetime, tint, scale_factor = 1)
	duration = lifetime
	icon_state = state
	color = tint
	transform = matrix().Scale(scale_factor)
	return ..()

/// 多层星仪各自旋转，透视压缩和轴角固定在世界坐标中。
/obj/effect/star_plate/proc/spin(size, tilt, axis, speed, reverse)
	for(var/step in 1 to 6)
		var/matrix/rotation = matrix()
		rotation.Turn(step * (reverse ? -60 : 60))
		rotation.Scale(size, size * tilt)
		rotation.Turn(axis)
		if(step == 1)
			animate(src, transform = rotation, time = speed, loop = -1)
		else
			animate(transform = rotation, time = speed)

/datum/star_rite/proc/layer_art(state, tint, opacity, height = 0)
	var/obj/effect/star_plate/ring = new(center)
	effects += ring
	ring.icon_state = state
	ring.color = tint
	ring.alpha = opacity
	ring.pixel_y += height
	if(height)
		ring.layer = ABOVE_MOB_LAYER
	return ring

/datum/star_rite/proc/stage_art()
	QDEL_LIST(effects)
	circle.plate.alpha = 160
	circle.plate.set_light(3 + chapter, 1, list("#9bdcff", "#ffcf6b", "#edbeff")[chapter])
	if(chapter == 1)
		playsound(center, 'sound/magic/cosmic_energy.ogg', 65, FALSE)
		return
	circle.plate.icon_state = "draw12"
	playsound(center, 'sound/magic/cosmic_expansion.ogg', 70, FALSE)
	if(chapter == 2)
		for(var/i in 1 to 3)
			var/obj/effect/star_plate/ring = layer_art("halo", i == 2 ? "#a5eaff" : "#ffd17e", 200, 12 * i)
			ring.spin(0.6 + 0.12 * i, 0.42, (i - 2) * 60, 15 + 4 * i, i == 2)
		var/obj/effect/temp_visual/star_fx/well = new(center, "darkstar", 30 SECONDS, null, 0.2)
		effects += well
		animate(well, transform = matrix().Scale(2.4), pixel_y = 30, time = 29 SECONDS)
		return
	var/obj/effect/star_plate/outer = layer_art("rings", "#dbb1ff", 138)
	outer.spin(1.11, 1, 0, 12, TRUE)
	var/obj/effect/star_plate/inner = layer_art("vortex", "#ffe2a9", 207, 22)
	inner.spin(1, 1, 0, 5, FALSE)
	for(var/mob/living/person as anything in participants)
		var/obj/effect/temp_visual/star_fx/core = new(person.loc, "darkstar", 24 SECONDS, null, 1.15)
		effects += core
		animate(core, pixel_y = 38, time = 20, easing = SINE_EASING)
		animate(pixel_y = 42, time = 180)
		animate(pixel_x = 32 * (center.x - person.x), pixel_y = 32, time = 38, easing = QUAD_EASING | EASE_IN)
	var/static/list/stones = list("#ff6375", "#68ffae", "#ffcc54", "#87c4ff", "#fffbe1")
	for(var/i in 1 to 5)
		var/obj/effect/temp_visual/star_fx/moon = new(center, "star", 24 SECONDS, stones[i], 0.68)
		effects += moon
		for(var/point in 0 to 15)
			var/angle = i * 72 + point * 22.5
			var/dx = 68 * cos(angle)
			var/dy = 33 + 31 * sin(angle)
			if(!point)
				animate(moon, pixel_x = dx, pixel_y = dy, time = 3, loop = -1)
			else
				animate(pixel_x = dx, pixel_y = dy, time = 3)

/datum/star_rite/proc/pulse(elapsed)
	var/static/list/spectra = list("#ff7154", "#71ffc1", "#5ebdff")
	if(chapter == 1)
		circle.plate.icon_state = "draw[clamp(1 + round(elapsed / 15), 1, 12)]"
		for(var/i in 1 to 3)
			var/obj/effect/temp_visual/star_fx/stream = new(center, "spark", 14, spectra[i], 0.85)
			stream.pixel_x = (i - 2) * 64
			stream.pixel_y = 96
			animate(stream, pixel_y = 10, time = 8, easing = SINE_EASING)
			animate(pixel_x = 0, pixel_y = 30, alpha = 0, time = 6)
	else if(chapter == 2)
		for(var/i in 1 to 3)
			var/obj/effect/temp_visual/star_fx/drop = new(center, "spark", 17, "#ffbc4c", 0.8)
			drop.pixel_x = -64
			drop.pixel_y = -64
			animate(drop, pixel_x = rand(-85, 85), pixel_y = rand(38, 102), time = 11, easing = QUAD_EASING | EASE_OUT)
			animate(pixel_x = 0, pixel_y = 26, alpha = 0, time = 6)
	else
		if(elapsed >= 74 SECONDS && !(locate(/obj/effect/star_plate/column) in effects))
			var/obj/effect/star_plate/column/beam = new(center)
			effects += beam
			animate(beam, alpha = 224, transform = matrix().Scale(1.35, 2), pixel_y = 118, time = 90)
		for(var/i in 1 to 5)
			var/obj/effect/temp_visual/star_fx/spark = new(center, "spark", 11, pick(spectra))
			var/angle = rand(0, 359)
			spark.pixel_x = 110 * cos(angle)
			spark.pixel_y = 110 * sin(angle)
			animate(spark, pixel_x = 0, pixel_y = 32, time = 10, easing = QUAD_EASING | EASE_IN)

/obj/effect/star_plate/column
	icon_state = "beam"
	layer = ABOVE_MOB_LAYER
	alpha = 22
	pixel_y = 14

/datum/star_rite/proc/finale(obj/item/celestial_orrery/relic)
	QDEL_LIST(effects)
	for(var/mob/living/person as anything in participants)
		animate(person, pixel_z = 12, time = 9, flags = ANIMATION_PARALLEL | ANIMATION_RELATIVE, easing = SINE_EASING)
		animate(pixel_z = -12, time = 14, flags = ANIMATION_RELATIVE, easing = SINE_EASING)
	for(var/i in 1 to 3)
		var/obj/effect/star_plate/halo = layer_art("halo", i == 2 ? "#b4e8ff" : "#ffdd83", 245, 28)
		animate(halo, transform = matrix().Scale(2 + i * 0.4), alpha = 0, time = 10 + 8 * i, easing = QUAD_EASING | EASE_OUT)
	for(var/turf/tile in range(3, center))
		var/obj/effect/temp_visual/star_fx/shard = new(tile, "spark", 38, pick("#ffedab", "#c0ecff"), rand(6, 14) / 10)
		animate(shard, pixel_y = rand(105, 226), pixel_x = rand(-30, 30), alpha = 0, time = rand(17, 38), easing = QUAD_EASING | EASE_IN)
	// 用独立星核表现坠落，拾取成品时不会把动画偏移带进背包。
	var/obj/effect/temp_visual/star_fx/kernel = new(center, "star", 28, "#ffed9c", 3)
	kernel.pixel_y = 162
	animate(kernel, pixel_y = 0, transform = matrix(), alpha = 0, time = 28, easing = SINE_EASING)
	playsound(relic, 'modular_z121/spells/arcane/star_creation/sound/ascend.ogg', 65, FALSE)
