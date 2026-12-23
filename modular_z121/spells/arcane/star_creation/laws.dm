// 只有存续中的星域参加伤害和施法判定。站在边界上也算在内。
GLOBAL_LIST_EMPTY(z121_star_wards)
GLOBAL_LIST_EMPTY(z121_star_choruses)

/proc/cast_star_law(index, mob/living/carbon/human/caster, turf/center)
	if(QDELETED(caster) || caster.stat != CONSCIOUS || !isturf(center) || caster.z != center.z)
		return FALSE
	var/obj/effect/temp_visual/z121_star_field/field
	switch(index)
		if(1)
			field = new /obj/effect/temp_visual/z121_star_field/ward(center, caster)
		if(2)
			field = new /obj/effect/temp_visual/z121_star_field/chorus(center, caster)
		if(3)
			field = new /obj/effect/temp_visual/z121_star_field/collapse(center, caster)
		if(4)
			field = new /obj/effect/temp_visual/z121_star_field/rewind(center, caster)
	return !QDELETED(field)

/obj/effect/temp_visual/z121_star_field
	name = "星域"
	icon = STAR_CIRCLE
	icon_state = "rings"
	randomdir = FALSE
	layer = SIGIL_LAYER
	pixel_x = -96
	pixel_y = -96
	alpha = 145
	duration = 30 SECONDS
	var/radius = 7
	var/ends_at
	var/datum/weakref/caster_ref
	var/obj/effect/z121_star_boundary/boundary
	var/glyph = "mark"

/obj/effect/temp_visual/z121_star_field/Initialize(mapload, mob/living/carbon/human/caster)
	. = ..()
	if(!isturf(loc) || QDELETED(caster))
		return INITIALIZE_HINT_QDEL
	caster_ref = WEAKREF(caster)
	ends_at = world.time + duration
	boundary = new(loc, radius, glyph, color)
	var/scale = (2 * radius + 1) / 7
	transform = matrix().Scale(0.3)
	animate(src, transform = matrix().Scale(scale), time = 8, easing = SINE_EASING | EASE_OUT)
	var/matrix/turned = matrix().Scale(scale)
	turned.Turn(90)
	animate(transform = turned, time = duration - 8)

/obj/effect/temp_visual/z121_star_field/Destroy()
	QDEL_NULL(boundary)
	return ..()

/obj/effect/temp_visual/z121_star_field/proc/covers(mob/living/target)
	var/turf/place = get_turf(target)
	return place && place.z == z && get_dist(place, src) <= radius

// 实际判定使用方形距离。独立边界不会跟着圆环转动，四角也能看清安全线。
/obj/effect/z121_star_boundary
	name = "星域边界"
	icon_state = "nothing"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = SIGIL_LAYER

/obj/effect/z121_star_boundary/Initialize(mapload, radius, glyph, tint)
	. = ..()
	var/list/markers = list()
	for(var/x_offset in -radius to radius)
		for(var/y_offset in -radius to radius)
			if(max(abs(x_offset), abs(y_offset)) != radius)
				continue
			var/mutable_appearance/marker = mutable_appearance(STAR_ICON, glyph)
			marker.pixel_x = x_offset * 32
			marker.pixel_y = y_offset * 32
			marker.color = tint
			markers += marker
	add_overlay(markers)
	animate(src, alpha = 120, time = 8, loop = -1)
	animate(alpha = 240, time = 8)

/obj/effect/z121_star_boundary/ex_act(severity, target)
	return

/obj/effect/temp_visual/z121_star_field/ward
	name = "众生不朽"
	icon_state = "halo"
	glyph = "ward"
	duration = 20 SECONDS
	color = "#daefff"

/obj/effect/temp_visual/z121_star_field/ward/Initialize(mapload, mob/living/carbon/human/caster)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	GLOB.z121_star_wards += src
	for(var/mob/living/target in range(radius, src))
		if(target.stat != DEAD)
			new /obj/effect/temp_visual/star_fx(get_turf(target), "ward", 16, color, 1.4)

/obj/effect/temp_visual/z121_star_field/ward/Destroy()
	GLOB.z121_star_wards -= src
	return ..()

// 直接在受击与死亡结算时判断位置。离场、重入和星域重叠均不写入 GODMODE。
/mob/living/proc/z121_in_star_ward()
	if(!length(GLOB.z121_star_wards) || stat == DEAD || QDELETED(src))
		return FALSE
	for(var/obj/effect/temp_visual/z121_star_field/ward/field as anything in GLOB.z121_star_wards)
		if(world.time < field.ends_at && field.covers(src))
			return TRUE
	return FALSE

// 人形与肢体伤害已由空间屏障覆盖。普通生物、动物及绕过伤害的即死入口另行拦截。
/mob/living/simple_animal/adjustHealth(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/adjustBruteLoss(amount, updating_health = TRUE, forced = FALSE, required_status)
	if(amount > 0 && z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/adjustFireLoss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/simple_animal/death(gibbed)
	if(z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/brain/death(gibbed)
	if(z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/brain/gib(no_brain = FALSE, no_organs = FALSE, no_bodyparts = FALSE)
	if(z121_in_star_ward())
		return
	return ..()

/mob/living/death(gibbed, nocutscene = FALSE)
	if(z121_in_star_ward())
		return FALSE
	return ..()

/mob/living/gib(no_brain, no_organs, no_bodyparts)
	if(z121_in_star_ward())
		return
	return ..()

/mob/living/dust(just_ash, drop_items, force)
	if(z121_in_star_ward())
		return
	return ..()

/obj/effect/temp_visual/z121_star_field/chorus
	name = "万法齐鸣"
	glyph = "resonance"
	color = "#ce9eff"
	var/list/voices = list()

/obj/effect/temp_visual/z121_star_field/chorus/Initialize(mapload, mob/living/carbon/human/caster)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		GLOB.z121_star_choruses += src

/obj/effect/temp_visual/z121_star_field/chorus/Destroy()
	GLOB.z121_star_choruses -= src
	for(var/key in voices)
		var/obj/effect/z121_star_crown/crown = voices[key]
		qdel(crown)
	voices = null
	return ..()

// 仅在成功施法、正常支付资源并产生冷却后归还冷却。旧法术使用单独的充能计数。
/datum/action/cooldown/spell/after_cast(atom/cast_on)
	. = ..()
	if(!length(GLOB.z121_star_choruses) || QDELETED(src) || !isliving(owner) || next_use_time <= world.time || cooldown_time <= 0 || zizo_spell)
		return
	if(istype(src, /datum/action/cooldown/spell/z121))
		var/datum/action/cooldown/spell/z121/custom = src
		if(custom.miracle || custom.is_cdr_exempt || custom.cooldown_min > 0)
			return
	if(istype(src, /datum/action/cooldown/spell/z121/self/moonlight_weapon_spell) || istype(src, /datum/action/cooldown/spell/z121/self/timestop) || istype(src, /datum/action/cooldown/spell/z121/self/explosion))
		return
	if(z121_spend_star_voice(owner, src))
		reset_spell_cooldown()

/obj/effect/proc_holder/spell/after_cast(list/targets, mob/user = usr)
	. = ..()
	if(!length(GLOB.z121_star_choruses) || QDELETED(src) || !isliving(user) || zizo_spell || is_cdr_exempt || devotion_cost)
		return
	if(charge_type == "recharge" && charge_counter < recharge_time && z121_spend_star_voice(user, src))
		finish_recharge()
		var/datum/action/spell_action/button = action
		button?.update_all_maptext(0)

/proc/z121_spend_star_voice(mob/living/caster, datum/spell)
	if(QDELETED(caster) || caster.stat == DEAD || !caster.mind || !(spell in caster.mind.spell_list))
		return FALSE
	if(!noc_is_arcane_spell(spell) || (spell.type in GLOB.z121_admin_learnable_spells))
		return FALSE
	for(var/obj/effect/temp_visual/z121_star_field/chorus/field as anything in GLOB.z121_star_choruses)
		if(world.time >= field.ends_at || !field.covers(caster))
			continue
		var/obj/effect/z121_star_crown/crown = field.voices[caster.mind]
		if(!crown)
			crown = new(null)
			field.voices[caster.mind] = crown
		if(crown.count < 5)
			crown.light_star(caster)
			return TRUE
	return FALSE

/obj/effect/z121_star_crown
	name = "五曜星冠"
	icon_state = "nothing"
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	pixel_y = 28
	vis_flags = NONE
	var/count = 0
	var/datum/weakref/wearer_ref

/obj/effect/z121_star_crown/proc/light_star(mob/living/caster)
	var/mob/living/previous = wearer_ref?.resolve()
	if(caster != previous)
		if(previous)
			previous.vis_contents -= src
		wearer_ref = WEAKREF(caster)
		caster.vis_contents += src
	count++
	var/mutable_appearance/star = mutable_appearance(STAR_ICON, "star")
	star.transform = matrix().Scale(0.35)
	star.pixel_x = (count - 3) * 8
	star.pixel_y = 6 - abs(count - 3) * 3
	star.color = "#ffe9ad"
	add_overlay(star)
	to_chat(caster, span_notice("星光应和了我的咒语，法术已能再次施放。（[count]/5）"))
	if(count == 5)
		add_overlay(mutable_appearance(STAR_ICON, "constellation"))
		animate(src, alpha = 0, pixel_y = 48, time = 16, easing = SINE_EASING | EASE_IN)

/obj/effect/z121_star_crown/Destroy()
	var/mob/living/wearer = wearer_ref?.resolve()
	if(wearer)
		wearer.vis_contents -= src
	return ..()

/obj/effect/temp_visual/z121_star_field/collapse
	name = "群星坍缩"
	icon_state = "vortex"
	glyph = "warning"
	duration = 5 SECONDS
	color = "#ff8caa"
	var/obj/effect/z121_star_boundary/core
	var/obj/effect/temp_visual/star_fx/dark_star
	var/datum/z121_fight_wave/collapse_wave

/obj/effect/temp_visual/z121_star_field/collapse/Initialize(mapload, mob/living/carbon/human/caster)
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	core = new(loc, 3, "warning", "#ffcf61")
	dark_star = new(loc, "darkstar", duration, "#c59cff")
	animate(dark_star, transform = matrix().Scale(5), time = duration, easing = QUAD_EASING | EASE_IN)
	collapse_wave = new(name, caster, world.time, 1)
	collapse_wave.z121_guardable = TRUE
	collapse_wave.z121_blocked_by_antimagic = TRUE
	collapse_wave.z121_cover_rule = "collapse"
	for(var/mob/living/target in range(radius, src))
		if(target.stat != DEAD)
			to_chat(target, span_userdanger("暗星正在膨胀！五秒后星域将坍缩，快逃出红色星界！"))
			target.z121_combat_ai?.star_notice(src)
	draw_in()

/obj/effect/temp_visual/z121_star_field/collapse/Destroy()
	collapse_wave?.z121_cancel_impact()
	QDEL_NULL(core)
	QDEL_NULL(dark_star)
	return ..()

/obj/effect/temp_visual/z121_star_field/collapse/proc/draw_in()
	if(world.time >= ends_at || !isturf(loc))
		return
	var/remaining = ends_at - world.time
	for(var/i in 1 to 8)
		var/angle = i * 45 + remaining * 2
		var/lifetime = min(9, remaining)
		var/obj/effect/temp_visual/star_fx/spark = new(loc, "spark", lifetime, "#ffc9ff")
		spark.pixel_x = round(220 * cos(angle))
		spark.pixel_y = round(220 * sin(angle))
		animate(spark, pixel_x = 0, pixel_y = 0, alpha = 35, time = lifetime, easing = QUAD_EASING | EASE_IN)
	// 只尝试正常移动一格，墙壁、固定和骑乘都能挡住引力。预警阶段不连续扣除反魔法充能。
	for(var/mob/living/target in range(radius, src))
		if(target.stat == DEAD || target.anchored || target.buckled || target.has_buckled_mobs() || target.loc == loc || (target.status_flags & GODMODE))
			continue
		if(isturf(target.loc) && !target.anti_magic_check(chargecost = 0))
			step(target, get_dir(target, src))
	addtimer(CALLBACK(src, PROC_REF(draw_in)), 0.5 SECONDS)

/obj/effect/temp_visual/z121_star_field/collapse/timed_out()
	if(!isturf(loc))
		return ..()
	var/mob/living/carbon/human/caster = caster_ref?.resolve()
	new /obj/effect/temp_visual/star_fx(loc, "burst", 12, "#fff3d5", 8)
	var/list/watched = collapse_wave?.z121_watch_impact(loc, radius)
	for(var/mob/living/target in range(radius, src))
		if(QDELETED(target) || target.stat == DEAD || (target.status_flags & GODMODE) || !isturf(target.loc))
			continue
		new /obj/effect/temp_visual/star_fx(target.loc, "burst", 6, color)
		if(target.anti_magic_check() || target.guard_deflect_spell(name, FALSE, caster, FALSE))
			continue
		var/damage = get_dist(src, target) <= 3 ? 150 : 75
		if(caster && ishuman(target))
			if(arcyne_strike(caster, target, null, damage, BODY_ZONE_CHEST, BCLASS_BLUNT, spell_name = name, skip_animation = TRUE) == ARCYNE_STRIKE_WARDED)
				continue
		else
			target.adjustBruteLoss(damage)
			if(caster && !QDELETED(target))
				SEND_SIGNAL(target, COMSIG_ATOM_WAS_ATTACKED, caster, damage)
		if(!QDELETED(target) && target.stat != DEAD)
			target.Knockdown(3 SECONDS)
	collapse_wave?.z121_finish_impact(watched)
	return ..()
