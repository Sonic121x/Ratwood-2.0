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

/datum/z121_lich_controller/proc/clear_projectiles()
	QDEL_NULL(bolt_probe)
	for(var/obj/projectile/bolt as anything in projectiles.Copy())
		qdel(bolt)

// 沿用奥术魔箭的 20 点伤害、护甲和抗魔结算。同一次齐射的箭共用命中记录。
/obj/projectile/magic/arcane_barrage/z121_lich
	ricochets_max = 0
	object_damage_multiplier = 0
	cannot_cross_z = TRUE
	var/datum/z121_lich_controller/controller
	var/list/struck

/obj/projectile/magic/arcane_barrage/z121_lich/Destroy()
	if(controller)
		controller.projectiles -= src
		controller = null
	struck = null
	return ..()

/obj/projectile/magic/arcane_barrage/z121_lich/Move(atom/newloc, dir = NONE)
	if(!controller?.active() || !isturf(newloc) || !controller.bolt_clear(get_turf(src), newloc))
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

// 在护盾、偏转和伤害结算前占用这一轮的命中机会，防止同轮后续飞弹重复消耗防守。
/obj/projectile/magic/arcane_barrage/z121_lich/resolve_impact(atom/target, pointblank = FALSE)
	if(!isliving(target) || !controller?.active() || !controller.can_hit(target) || (target in struck))
		return BULLET_ACT_BLOCK
	var/mob/living/victim = target
	struck += victim
	if((victim.status_flags & GODMODE) || victim.guard_deflect_spell(name, FALSE, controller.boss, FALSE))
		return BULLET_ACT_BLOCK
	return ..()
