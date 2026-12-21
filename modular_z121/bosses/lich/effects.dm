// 由施法记录统一移除，不给每个预警格单独创建光源和倒计时。
/obj/effect/z121_lich_warning
	name = "巫妖法印"
	icon = 'modular_z121/bosses/lich/icons/runes.dmi'
	icon_state = "mark_bones"
	layer = HUD_LAYER
	plane = ABOVE_LIGHTING_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	density = FALSE

// 地面印记只由对应施法撤销，爆炸不能提前抹去仍有效的预警。
/obj/effect/z121_lich_warning/ex_act(severity, target)
	return

/datum/z121_lich_controller
	var/list/projectiles = list()
	var/list/active_effects = list()
	var/list/afterglows = list()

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
	for(var/datum/z121_lich_afterglow/glow as anything in afterglows.Copy())
		qdel(glow)
	for(var/obj/effect/effect as anything in active_effects.Copy())
		qdel(effect)
	active_effects.Cut()

/datum/z121_lich_controller/proc/show_transition()
	if(raging)
		lich_fx(get_turf(boss), "rebirth", 160, transition_delay)
	else
		lich_fx(get_turf(boss), "phase[phase]", 96, transition_delay)

/datum/z121_lich_cast/proc/finish_warning()
	if(!harmless && !istype(src, /datum/z121_lich_cast/bolt))
		var/datum/z121_lich_afterglow/glow = new(controller)
		var/flash = z121_lich_state("flash_[wave_art()]", red)
		for(var/obj/effect/effect as anything in markers)
			if(QDELETED(effect))
				continue
			if(!istype(effect, /obj/effect/z121_lich_warning))
				qdel(effect)
				continue
			var/obj/effect/z121_lich_warning/mark = effect
			mark.z121_lich_cast_ref = null
			mark.icon_state = flash
			mark.layer = HUD_LAYER - 1
			glow.runes += mark
		markers.Cut()
	else
		telegraph_clear(markers)
	if(impact_sound)
		playsound(origin, impact_sound, 75, TRUE)

/datum/z121_lich_controller/proc/launch_bolt(turf/aim, offset, list/struck, mob/living/caster = src.boss, red = null, fan = FALSE)
	if(!active() || QDELETED(caster) || caster.stat != CONSCIOUS || !in_arena(caster) || !in_arena(aim))
		return
	var/obj/projectile/magic/arcane_barrage/z121_lich/bolt = new(get_turf(caster))
	projectiles += bolt
	bolt.controller = src
	bolt.struck = struck
	bolt.red = isnull(red) ? raging : red
	bolt.shape = caster != boss ? "echo_bolt" : (fan ? "fan" : "bolt")
	bolt.icon_state = z121_lich_state(bolt.shape, bolt.red)
	bolt.firer = caster
	bolt.fired_from = caster
	if(caster != boss)
		bolt.name = "分身的火球"
		bolt.damage = 35
		bolt.splash_damage = 15
		bolt.scorch = FALSE
	bolt.preparePixelProjectile(aim, caster, spread = offset)
	bolt.fire()

/datum/z121_lich_controller/proc/clear_projectiles()
	clear_souls()
	QDEL_NULL(bolt_probe)
	for(var/obj/projectile/bolt as anything in projectiles.Copy())
		qdel(bolt)

// 保留王座弹体的路径和原生直击链。不调用会点燃地面、损坏建筑的原生爆炸。
/obj/projectile/magic/arcane_barrage/z121_lich
	name = "炼狱火球"
	icon = 'modular_z121/bosses/lich/icons/runes.dmi'
	icon_state = "bolt"
	var/red
	var/shape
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
	return isliving(target) && controller?.can_receive_attack(target)

/obj/projectile/magic/arcane_barrage/z121_lich/can_hit_target(atom/target, list/passthrough, direct_target = FALSE, ignore_loc = FALSE)
	if(!can_strike(target) || (target in struck))
		return FALSE
	// 只在原生碰撞检查中将沿途卧地者视为直瞄目标。弹道仍指向预警格，不追踪移动的角色。
	var/mob/living/victim = target
	return ..(target, passthrough, direct_target || victim.lying || victim.stat != CONSCIOUS, ignore_loc)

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
	controller.lich_fx(center, "[shape]_burst", 96, 5, red)
	playsound(center, pick(explode_sound), 75, TRUE)
	for(var/turf/tile in range(1, center))
		if(!controller.area_clear(center, tile))
			continue
		for(var/mob/living/victim in tile)
			if((victim in struck) || !can_strike(victim))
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
			if(scorch && can_strike(victim) && burn_injury(victim) > before)
				apply_scorch_stack(victim)
			if(QDELETED(src) || !controller?.active())
				return
