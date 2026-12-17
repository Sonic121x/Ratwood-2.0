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
	if(marker.loc in centers)
		marker.color = "#ff4040"

/datum/z121_lich_cast/mist
	warning_style = /obj/effect/temp_visual/frozen_mist_tile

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

/obj/effect/temp_visual/wither_strike/z121_lich
	light_outer_range = 0

/obj/effect/temp_visual/zizo_crack/z121_lich
	duration = 0.8 SECONDS
	color = GLOW_COLOR_ZIZO

/datum/z121_lich_controller/proc/launch_bolt(turf/aim, offset, list/struck, mob/living/caster = src.boss, mob/living/aimed_unit)
	if(!active() || QDELETED(caster) || caster.stat != CONSCIOUS || !in_arena(caster) || !in_arena(aim))
		return
	var/obj/projectile/magic/arcane_barrage/z121_lich/bolt = new(get_turf(caster))
	projectiles += bolt
	bolt.controller = src
	bolt.struck = struck
	bolt.firer = caster
	bolt.fired_from = caster
	if(caster != boss)
		bolt.name = "分身的火球"
		bolt.damage = 35
		bolt.splash_damage = 15
		bolt.scorch = FALSE
	bolt.preparePixelProjectile(aim, caster, spread = offset)
	// 原生弹体会越过非直瞄的卧地者。弹道仍按预警格计算，只有中心弹能补刀。
	if(caster == boss && !offset && aimed_unit?.loc == aim && can_finish(aimed_unit))
		bolt.original = aimed_unit
		bolt.finish_tile = aim
	bolt.fire()
	if(caster == boss && bolt?.fired)
		last_bolt_at = world.time

/datum/z121_lich_controller/proc/clear_projectiles()
	clear_souls()
	QDEL_NULL(bolt_probe)
	for(var/obj/projectile/bolt as anything in projectiles.Copy())
		qdel(bolt)

// 保留王座弹体的路径和原生直击链。只借用火球外观，不调用会点燃地面、损坏建筑的原生爆炸。
/obj/projectile/magic/arcane_barrage/z121_lich
	name = "炼狱火球"
	icon_state = "fireball"
	damage = 60
	spell_impact_color = GLOW_COLOR_FIRE
	ricochets_max = 0
	object_damage_multiplier = 0
	cannot_cross_z = TRUE
	var/datum/z121_lich_controller/controller
	var/list/struck
	var/splash_damage = 30
	var/scorch = TRUE
	var/turf/impact_tile
	var/turf/finish_tile
	var/mob/living/direct_victim
	var/injury_before

/obj/projectile/magic/arcane_barrage/z121_lich/z121_spell_splash()
	return 1

// 原生先按完整伤害结算装备耐久。王座火球的直击和溅射共用穿甲比例。
/mob/living/run_armor_check(def_zone = null, attack_flag = "blunt", absorb_text = null, soften_text = null, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon = null, pen_info, no_debuff = FALSE)
	. = ..()
	if(attack_flag == "fire" && istype(used_weapon, /obj/projectile/magic/arcane_barrage/z121_lich) && damage > 0)
		. = z121_lich_armor_block(., damage, 0.2)

/obj/projectile/magic/arcane_barrage/z121_lich/Destroy()
	if(controller)
		controller.projectiles -= src
		controller = null
	struck = null
	direct_victim = null
	impact_tile = null
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/Move(atom/newloc, dir = NONE)
	if(!controller?.active() || !isturf(newloc) || !controller.bolt_clear(get_turf(src), newloc, firer))
		qdel(src)
		return FALSE
	return ..()

// 有人坐下的椅子和长凳会在原生 Cross 中拦截投射物。只放行已经通过弹道检查的王座火球。
/obj/structure/chair/Cross(atom/movable/mover)
	. = ..()
	if(!. && !opacity && istype(mover, /obj/projectile/magic/arcane_barrage/z121_lich))
		return TRUE

/obj/projectile/magic/arcane_barrage/z121_lich/proc/can_strike(atom/target)
	if(!isliving(target) || !controller || (target == original && finish_tile && target.loc != finish_tile))
		return FALSE
	return controller.can_hit(target, finish_tile && target == original && firer == controller.boss)

/obj/projectile/magic/arcane_barrage/z121_lich/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(!can_strike(target) || (target in struck))
		return FALSE
	return ..(target, passthrough, direct_target || (finish_tile && target == original), ignore_loc)

/obj/projectile/magic/arcane_barrage/z121_lich/prehit(atom/target)
	if(!controller?.active() || !can_strike(target) || (target in struck))
		return FALSE
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/on_hit(atom/target, blocked = FALSE)
	if(!can_strike(target))
		return BULLET_ACT_BLOCK
	// 骑乘等原生命中转移也必须遵守同一轮的命中名单和新目标的防御。
	if(target != direct_victim)
		if(target in struck)
			return BULLET_ACT_BLOCK
		struck += target
		if(warded(target))
			return BULLET_ACT_BLOCK
	. = ..()
	// 盾挡同样会调用 on_hit(..., 100)。先记录通过防御的落点，等原生直伤结算完再引爆。
	if(. == BULLET_ACT_HIT && !QDELETED(src) && !QDELETED(target) && blocked < 100 && blocked < damage)
		impact_tile = get_turf(target)
		direct_victim = target
		if(scorch)
			injury_before = burn_injury(direct_victim)

// 简单生物将灼伤计入统一的 bruteloss，碳基生物则按部位累计。完全免伤时不叠灼烧。
/obj/projectile/magic/arcane_barrage/z121_lich/proc/burn_injury(mob/living/victim)
	return istype(victim, /mob/living/simple_animal) ? victim.getBruteLoss() : victim.getFireLoss()

// 直击与溅射均在检查防御前占用本次齐射的命中机会，抵挡第一发后不会被其余火球再次消耗防守。
/obj/projectile/magic/arcane_barrage/z121_lich/resolve_impact(atom/target, pointblank = FALSE)
	if(!controller?.active() || !can_strike(target) || (target in struck))
		return BULLET_ACT_BLOCK
	var/mob/living/victim = target
	struck += victim
	if(warded(victim))
		return BULLET_ACT_BLOCK
	direct_victim = victim
	. = ..()
	if(QDELETED(src) || !impact_tile || !controller?.active())
		return
	if(scorch && can_strike(direct_victim) && burn_injury(direct_victim) > injury_before)
		apply_scorch_stack(direct_victim, 2, def_zone)
	burst(impact_tile)

/obj/projectile/magic/arcane_barrage/z121_lich/proc/warded(mob/living/victim)
	return HAS_TRAIT(victim, TRAIT_NOFIRE) || HAS_TRAIT(victim, TRAIT_RESISTHEAT) || victim.z121_has_spatial_barrier() || victim.guard_deflect_spell(name, FALSE, firer, FALSE)

/obj/projectile/magic/arcane_barrage/z121_lich/on_range()
	if(!impact_tile && !QDELETED(src))
		burst(get_turf(src))
	qdel(src)

/obj/projectile/magic/arcane_barrage/z121_lich/proc/burst(turf/center)
	if(!controller?.active() || !controller.in_arena(center))
		return
	controller.track_effect(new /obj/effect/temp_visual/explosion(center))
	playsound(center, pick(explode_sound), 75, TRUE)
	for(var/turf/tile in range(1, center))
		if(!controller.area_clear(center, tile))
			continue
		for(var/mob/living/victim in tile)
			if((victim in struck) || !controller.can_hit(victim))
				continue
			struck += victim
			if(warded(victim) || victim.anti_magic_check())
				continue
			if(ishuman(victim))
				var/mob/living/carbon/human/human = victim
				if(human.check_shields(src, splash_damage, name, PROJECTILE_ATTACK, armor_penetration))
					continue
			var/blocked = victim.run_armor_check(BODY_ZONE_CHEST, "fire", damage = splash_damage, blade_dulling = BCLASS_BURN, intdamfactor = 1, used_weapon = src, no_debuff = TRUE)
			z121_spell_effect_applied(victim)
			var/before = scorch ? burn_injury(victim) : 0
			victim.apply_damage(splash_damage, BURN, BODY_ZONE_CHEST, blocked, spread_damage = TRUE)
			if(scorch && controller?.can_hit(victim) && burn_injury(victim) > before)
				apply_scorch_stack(victim)
			if(QDELETED(src) || !controller?.active())
				return
