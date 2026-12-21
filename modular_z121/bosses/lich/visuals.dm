// 单帧画布按尺寸分文件。长条动画以地格为底，其余贴图以地格中心对齐。
/proc/z121_lich_icon(size)
	switch(size)
		if(32)
			return 'modular_z121/bosses/lich/icons/runes.dmi'
		if(48)
			return 'modular_z121/bosses/lich/icons/souls.dmi'
		if(64)
			return 'modular_z121/bosses/lich/icons/crowns.dmi'
		if(96)
			return 'modular_z121/bosses/lich/icons/rituals.dmi'
		if(160)
			return 'modular_z121/bosses/lich/icons/eclipse.dmi'
		if(3264)
			return 'modular_z121/bosses/lich/icons/spires.dmi'
		if(3296)
			return 'modular_z121/bosses/lich/icons/columns.dmi'

/proc/z121_lich_state(state, red)
	return red ? "rage_[state]" : state

/proc/z121_lich_overlay(state, red)
	var/mutable_appearance/crest = mutable_appearance(z121_lich_icon(64), z121_lich_state(state, red))
	crest.pixel_x = -16
	crest.pixel_y = -16
	crest.appearance_flags |= RESET_COLOR
	return crest

// 持续外观由施法记录、法域或角色持有。短动画由控制器统一收回。
/obj/effect/z121_lich_fx
	name = "巫妖魔影"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	appearance_flags = RESET_COLOR

/obj/effect/z121_lich_fx/ex_act(severity, target)
	return

/obj/effect/z121_lich_fx/Initialize(mapload, state, size, red)
	. = ..()
	icon = z121_lich_icon(size)
	icon_state = z121_lich_state(state, red)
	if(size <= 160)
		pixel_x = (32 - size) / 2
		pixel_y = pixel_x

/datum/z121_lich_controller/proc/lich_fx(turf/tile, state, size = 32, duration = 5, red = null)
	if(!tile)
		return
	var/obj/effect/z121_lich_fx/effect = new(tile, state, size, isnull(red) ? raging : red)
	track_effect(effect)
	QDEL_IN(effect, duration)
	return effect

// 预警随施法生命周期结束。无伤害印记无需关联攻击判定。
/datum/z121_lich_controller/proc/lich_marker(turf/tile, state, duration, red = null)
	var/obj/effect/z121_lich_warning/mark = new(tile)
	mark.icon_state = z121_lich_state(state, isnull(red) ? raging : red)
	mark.alpha = 185
	animate(mark, alpha = 255, time = duration)
	return mark

// 结算时复用危险格的对象。一整轮共用一个两帧余光计时器。
/datum/z121_lich_afterglow
	var/list/runes = list()
	var/datum/z121_lich_controller/owner

/datum/z121_lich_afterglow/New(datum/z121_lich_controller/fight)
	..()
	owner = fight
	owner.afterglows += src
	QDEL_IN(src, 2)

/datum/z121_lich_afterglow/Destroy()
	owner.afterglows -= src
	owner = null
	telegraph_clear(runes)
	return ..()

/datum/z121_lich_cast
	var/art
	var/red = FALSE
	var/charge_size = 64
	var/impact_size
	var/impact_frames = 6

/datum/z121_lich_cast/bones
	art = "bones"
	impact_size = 3264

/datum/z121_lich_cast/lightning
	art = "lightning"
	impact_size = 3296
	impact_frames = 5

/datum/z121_lich_cast/lightning/verdict
	art = "verdict"
	impact_frames = 6

/datum/z121_lich_cast/rain
	art = "rain"
	impact_size = 3296

/datum/z121_lich_cast/bloodblade
	art = "blade"

/datum/z121_lich_cast/sweep
	art = "sweep"

/datum/z121_lich_cast/wither
	art = "wither"
	impact_size = 32
	impact_frames = 5

/datum/z121_lich_cast/pressure
	art = "pressure"
	impact_size = 3264
	impact_frames = 5

/datum/z121_lich_cast/repulse
	art = "repulse"

/datum/z121_lich_cast/domain
	art = "domain"

/datum/z121_lich_cast/breach
	art = "breach"

/datum/z121_lich_cast/dark_sun
	art = "sun"

/datum/z121_lich_cast/bolt
	art = "bolt"
	charge_size = 32

/datum/z121_lich_cast/bolt/fan
	art = "fan"
	charge_size = 96

/datum/z121_lich_cast/souls
	art = "souls"
	charge_size = 32

/datum/z121_lich_cast/life_theft
	art = "theft"
	charge_size = 32

/datum/z121_lich_cast/ring
	art = "ring"
	impact_size = 64

/datum/z121_lich_cast/mist
	art = "mist"
	impact_size = 48
	impact_frames = 5

/datum/z121_lich_cast/affliction/miasma
	art = "miasma"
	impact_size = 48

/datum/z121_lich_cast/affliction/drowning
	art = "drowning"
	impact_size = 48

/datum/z121_lich_cast/judgment
	art = "judgment"
	impact_size = 96

/datum/z121_lich_cast/proc/wave_art()
	return waves > 1 ? "[art][wave]" : art

/datum/z121_lich_cast/proc/show_charge()
	var/obj/effect/z121_lich_fx/crest = new(null, "cast_[wave_art()]", charge_size, red)
	if(charge_size == 32)
		crest.pixel_x = art == "bolt" ? 12 : -12
		crest.pixel_y = 12
	else
		crest.layer = BELOW_MOB_LAYER
		// 将七焰弧抬到主法印之上，给两侧的追踪印和杖端留空。
		if(art == "fan")
			crest.pixel_y += 20
	controller.boss.vis_contents += crest
	markers += crest

/datum/z121_lich_cast/proc/dress_marker(obj/effect/z121_lich_warning/marker, delay)
	marker.icon_state = z121_lich_state("mark_[wave_art()]", red)

/datum/z121_lich_cast/lightning/verdict/dress_marker(obj/effect/z121_lich_warning/marker, delay)
	if(marker.loc in centers)
		marker.icon_state = z121_lich_state("mark_core", red)
	else
		..()

/datum/z121_lich_cast/proc/show_impact(turf/tile)
	if(impact_size)
		controller.lich_fx(tile, wave_art(), impact_size, impact_frames, red)

/datum/z121_lich_cast/lightning/verdict/show_impact(turf/tile)
	if(tile in centers)
		..()
	else
		controller.lich_fx(tile, "lightning", 3296, 5, red)

/datum/z121_lich_cast/judgment/show_impact(turf/tile)
	..()
	if(wave == 2)
		controller.lich_fx(tile, "lightning", 3296, 5, red)
