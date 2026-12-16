// 由施法记录统一移除，不给每个预警格单独创建光源和倒计时。
/obj/effect/z121_lich_warning
	name = "巫妖法印"
	icon = 'icons/effects/telegraph.dmi'
	icon_state = "warning"
	layer = HUD_LAYER
	plane = ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	density = FALSE

/datum/z121_lich_controller
	var/list/projectiles = list()
	var/list/active_effects = list()

// 预警由施法记录拥有，已释放的短动画由遭遇持有，确保正常施法结束后仍能播完。
/datum/z121_lich_controller/proc/track_effect(obj/effect/effect)
	if(QDELETED(effect))
		return
	active_effects += effect
	RegisterSignal(effect, COMSIG_QDELETING, PROC_REF(forget_effect))

/datum/z121_lich_controller/proc/forget_effect(obj/effect/effect)
	SIGNAL_HANDLER
	active_effects -= effect

/datum/z121_lich_controller/proc/clear_effects()
	for(var/obj/effect/effect as anything in active_effects.Copy())
		qdel(effect)
	active_effects.Cut()

/datum/z121_lich_controller/proc/show_transition()
	var/turf/tile = get_turf(boss)
	track_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7/wide(tile, transition_delay, phase == 3 ? "#ff4040" : GLOW_COLOR_ZIZO))
	switch(phase)
		if(2)
			track_effect(new /obj/effect/temp_visual/small_smoke(tile))
		if(3)
			track_effect(new /obj/effect/temp_visual/zizo_ring(tile))
		if(4)
			track_effect(new /obj/effect/temp_visual/zizo_crack/z121_lich(tile))
			track_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7/inner(tile, transition_delay, "#ff4040"))

/datum/z121_lich_cast/proc/remember_effect(obj/effect/effect)
	controller.track_effect(effect)

// 复用原生施法者附着动画，单波仅生成一次粒子，不启动玩家蓄力循环定时器。
/datum/z121_lich_cast/proc/show_charge()
	var/mob/living/caster = controller.boss
	var/obj/effect/spell_rune_under/rune = new(null, caster, tint)
	var/obj/effect/temp_visual/particle_up/particles = new(null, caster, rune)
	particles.color = tint
	caster.vis_contents += rune
	caster.vis_contents += particles
	// 原版 particle_up 会在关联法阵删除时一同清理。
	markers += rune

/datum/z121_lich_cast/proc/finish_warning()
	telegraph_clear(markers)
	var/mob/living/caster = controller.boss
	var/obj/effect/temp_visual/wave_up/burst = new(null, caster)
	burst.color = tint
	caster.vis_contents += burst
	remember_effect(burst)
	if(impact_sound)
		playsound(origin, impact_sound, 75, TRUE)

/datum/z121_lich_cast/proc/show_warning(turf/tile, delay)
	return

/datum/z121_lich_cast/proc/show_impact(turf/tile)
	return

// 直接取原版预警图案。整片区域共用调度器的 due，避免每格各自计时、重复照明和登记危险。
/datum/z121_lich_cast
	var/warning_style

/datum/z121_lich_cast/proc/dress_marker(obj/effect/z121_lich_warning/marker, delay)
	if(warning_style)
		var/obj/effect/temp_visual/template = warning_style
		marker.icon = initial(template.icon)
		marker.icon_state = initial(template.icon_state)
		marker.dir = initial(template.dir)
	if(warning_style == /obj/effect/temp_visual/telegraph/pillar/fadein)
		marker.alpha = 90
		animate(marker, alpha = 255, time = delay)

/datum/z121_lich_cast/wither
	warning_style = /obj/effect/temp_visual/telegraph/wither_line

/datum/z121_lich_cast/wither/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/wither_strike/z121_lich(tile))

/datum/z121_lich_cast/pressure
	warning_style = /obj/effect/temp_visual/gravity_trap

/datum/z121_lich_cast/pressure/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/gravity(tile))

/datum/z121_lich_cast/breach/show_warning(turf/tile, delay)
	var/obj/effect/temp_visual/zizo_crack/crack = new(tile)
	crack.color = GLOW_COLOR_ZIZO
	crack.alpha = 160
	markers += crack

/datum/z121_lich_cast/lightning
	warning_style = /obj/effect/temp_visual/telegraph/thunderstrike

/datum/z121_lich_cast/lightning/show_impact(turf/tile)
	if(tile in centers)
		remember_effect(new /obj/effect/temp_visual/thunderstrike_actual(tile))
	else
		remember_effect(new /obj/effect/temp_visual/thunderstrike_actual/z121_lich(tile))

/datum/z121_lich_cast/lightning/verdict
	warning_style = /obj/effect/temp_visual/telegraph/pillar/fadein

/datum/z121_lich_cast/lightning/verdict/dress_marker(obj/effect/z121_lich_warning/marker, delay)
	..()
	if(marker.loc == aim)
		marker.color = "#ff4040"

/datum/z121_lich_cast/mist/show_warning(turf/tile, delay)
	markers += new /obj/effect/temp_visual/frozen_mist_tile/z121_lich(tile, delay)

/datum/z121_lich_cast/mist/show_impact(turf/tile)
	var/obj/effect/temp_visual/small_smoke/halfsecond/smoke = new(tile)
	smoke.color = tint
	remember_effect(smoke)

/datum/z121_lich_cast/rain
	warning_style = /obj/effect/temp_visual/telegraph/pillar/fadein

/datum/z121_lich_cast/rain/show_impact(turf/tile)
	if(tile in centers)
		remember_effect(new /obj/effect/temp_visual/fire_pillar(tile))
	else
		remember_effect(new /obj/effect/temp_visual/dragonfire/z121_lich(tile))

/datum/z121_lich_cast/ring/release()
	remember_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(origin))
	return ..()

/datum/z121_lich_cast/ring/show_impact(turf/tile)
	remember_effect(new /obj/effect/temp_visual/zizorite(tile))

/datum/z121_lich_cast/judgment/show_impact(turf/tile)
	switch(wave)
		if(1)
			remember_effect(new /obj/effect/temp_visual/zizo_crack/z121_lich(tile))
		if(2)
			remember_effect(new /obj/effect/temp_visual/thunderstrike_actual/z121_lich(tile))
		if(3)
			remember_effect(new /obj/effect/temp_visual/cult/rune_spawn/rune7/center(tile, 0.6 SECONDS, tint))

// 铺满区域的副本不带独立光源。仅中心柱、施法者和实际命中处发光。
/obj/effect/temp_visual/dragonfire/z121_lich
	light_outer_range = 0

/obj/effect/temp_visual/thunderstrike_actual/z121_lich
	light_outer_range = 0

/obj/effect/temp_visual/frozen_mist_tile/z121_lich
	light_outer_range = 0

/obj/effect/temp_visual/wither_strike/z121_lich
	light_outer_range = 0

/obj/effect/temp_visual/zizo_crack/z121_lich
	duration = 0.8 SECONDS
	color = GLOW_COLOR_ZIZO

/datum/z121_lich_controller/proc/launch_bolt(turf/aim, offset, list/struck)
	if(!active())
		return
	var/obj/projectile/magic/arcane_barrage/z121_lich/bolt = new(get_turf(boss))
	projectiles += bolt
	bolt.controller = src
	bolt.struck = struck
	bolt.firer = boss
	bolt.fired_from = boss
	bolt.preparePixelProjectile(aim, boss, spread = offset)
	bolt.fire()
	// 取消的预警、失去视野和未能发射的投射物都不重置补箭计时。
	if(bolt?.fired)
		last_bolt_at = world.time

/datum/z121_lich_controller/proc/clear_projectiles()
	QDEL_NULL(bolt_probe)
	for(var/obj/projectile/bolt as anything in projectiles.Copy())
		qdel(bolt)

// 只有王座魔箭提高伤害。沿用原版护甲和抗魔结算，同一次齐射的箭共用命中记录。
/obj/projectile/magic/arcane_barrage/z121_lich
	damage = 40
	spell_impact_color = GLOW_COLOR_ARCANE
	ricochets_max = 0
	object_damage_multiplier = 0
	cannot_cross_z = TRUE
	var/datum/z121_lich_controller/controller
	var/list/struck

// 原生先按完整伤害结算装备耐久。仅王座魔箭和弹幕减少护甲吸收，盾挡仍在查甲前生效。
/mob/living/run_armor_check(def_zone = null, attack_flag = "blunt", absorb_text = null, soften_text = null, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon = null, pen_info, no_debuff = FALSE)
	. = ..()
	if(attack_flag == "fire" && istype(used_weapon, /obj/projectile/magic/arcane_barrage/z121_lich) && damage > 0)
		. = z121_lich_armor_block(., damage, 0.2)

/obj/projectile/magic/arcane_barrage/z121_lich/Destroy()
	if(controller)
		controller.projectiles -= src
		controller = null
	struck = null
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/Move(atom/newloc, dir = NONE)
	if(!controller?.active() || !isturf(newloc) || !controller.bolt_clear(get_turf(src), newloc, firer))
		qdel(src)
		return FALSE
	return ..()

// 有人坐下的椅子和长凳会在原生 Cross 中拦截投射物。只放行已经通过弹道检查的王座魔箭。
/obj/structure/chair/Cross(atom/movable/mover)
	. = ..()
	if(!. && !opacity && istype(mover, /obj/projectile/magic/arcane_barrage/z121_lich))
		return TRUE

/obj/projectile/magic/arcane_barrage/z121_lich/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(!isliving(target) || !controller?.can_hit(target) || (target in struck))
		return FALSE
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/prehit(atom/target)
	if(!isliving(target) || !controller?.active() || !controller.can_hit(target) || (target in struck))
		return FALSE
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/on_hit(atom/target, blocked = FALSE)
	. = ..()
	if(. == BULLET_ACT_HIT && !QDELETED(src) && !QDELETED(controller) && isliving(target) && !QDELETED(target) && blocked < 100 && blocked < damage)
		controller.track_effect(new /obj/effect/temp_visual/spell_impact(get_turf(target), spell_impact_color, spell_impact_intensity))

// 在护盾、偏转和伤害结算前占用这一轮的命中机会，防止同轮后续飞弹重复消耗防守。
/obj/projectile/magic/arcane_barrage/z121_lich/resolve_impact(atom/target, pointblank = FALSE)
	if(!isliving(target) || !controller?.active() || !controller.can_hit(target) || (target in struck))
		return BULLET_ACT_BLOCK
	var/mob/living/victim = target
	struck += victim
	if((victim.status_flags & GODMODE) || victim.z121_has_spatial_barrier() || victim.guard_deflect_spell(name, FALSE, controller.boss, FALSE))
		return BULLET_ACT_BLOCK
	return ..()
