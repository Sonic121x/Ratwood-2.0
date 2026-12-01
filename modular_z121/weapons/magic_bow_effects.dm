/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic
	var/last_magic_shot
	var/blade_cycle = 0
	var/primal_cycle = 0
	var/turf/draw_origin
	var/draw_time_factor = 1
	var/obj/effect/z121_void_anchor/void_anchor

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/drawer_moved(mob/living/drawer)
	SIGNAL_HANDLER
	if(get_turf(drawer) != draw_origin)
		clear_draw_origin()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/draw_tile_exited(turf/tile, atom/movable/leaving, atom/destination)
	SIGNAL_HANDLER
	if(get_turf(destination) != tile && (leaving == hand_holder || leaving.contains(hand_holder)))
		clear_draw_origin()

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/proc/clear_draw_origin()
	if(draw_origin)
		UnregisterSignal(draw_origin, COMSIG_ATOM_EXITED)
		draw_origin = null

/obj/projectile/bullet/z121_magic_arrow
	var/list/shot_aspects
	var/full_draw
	var/turf/release_turf
	var/release_direction
	var/shot_damage_bonus = 0
	var/blade_shot = FALSE
	var/phase
	var/pierced = FALSE
	var/eligible_prey = FALSE
	var/impact_killed = FALSE
	var/impact_wounded = FALSE

/obj/projectile/bullet/z121_magic_arrow/on_bodypart_wounded(mob/living/carbon/victim)
	if(victim == impact_target && damage_started)
		impact_wounded = TRUE

/obj/projectile/bullet/z121_magic_arrow/proc/has_aspect(aspect_type)
	return !!shot_aspects?[aspect_type]

// 父弓随后按部位、感知和实际蓄力修正。每支箭只保存松弦时的特性。
/obj/projectile/bullet/z121_magic_arrow/proc/configure_drawn_shot(obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow, mob/living/user)
	shot_aspects = list()
	for(var/datum/z121_bow_aspect/aspect in bow.aspect_slots)
		shot_aspects[aspect.type] = TRUE
	full_draw = user.client.chargedprog >= 100
	release_turf = get_turf(user)
	release_direction = user.dir
	if(has_aspect(/datum/z121_bow_aspect/troll) && world.time >= bow.last_magic_shot + 5 SECONDS)
		damage += 8
	if(has_aspect(/datum/z121_bow_aspect/orc))
		damage += 6
		accuracy -= 10
	if(has_aspect(/datum/z121_bow_aspect/construct))
		damage *= 0.9
		armor_penetration = PEN_MEDIUM
	if(full_draw && has_aspect(/datum/z121_bow_aspect/earth) && bow.draw_origin && release_turf == bow.draw_origin)
		shot_damage_bonus += 0.15
	if(full_draw && has_aspect(/datum/z121_bow_aspect/giant))
		shot_damage_bonus += 0.20
	if(has_aspect(/datum/z121_bow_aspect/monster))
		blade_shot = bow.blade_cycle == 2
	if(has_aspect(/datum/z121_bow_aspect/primal))
		phase = list("fire", "water", "wind")[bow.primal_cycle + 1]

// 此时原版弹仓已设置弧射标志与落点射程。
/obj/projectile/bullet/z121_magic_arrow/proc/configure_flight(mob/living/archer)
	var/speed_bonus = 0
	if(arcshot)
		if(has_aspect(/datum/z121_bow_aspect/mimic))
			flag = "blunt"
			woundclass = BCLASS_BLUNT
		range = min(range, initial(range) + (has_aspect(/datum/z121_bow_aspect/deepone) ? 3 : 0))
	else if(has_aspect(/datum/z121_bow_aspect/leyline))
		range += 2
		speed_bonus += 0.40
	if(has_aspect(/datum/z121_bow_aspect/human))
		bonus_accuracy += 12
	if(full_draw && has_aspect(/datum/z121_bow_aspect/giant))
		speed_bonus -= 0.15
	if(has_aspect(/datum/z121_bow_aspect/drow) && release_turf?.get_lumcount() < archer.rogue_sneaking_light_threshhold)
		accuracy += 15
		speed_bonus += 0.15
	if(phase == "wind")
		speed_bonus += 0.35
	speed /= 1 + speed_bonus
	decayedRange = range

/obj/item/ammo_casing/caseless/rogue/arrow/magic/throw_proj(atom/target, turf/targloc, mob/living/user, params, spread)
	var/obj/projectile/bullet/z121_magic_arrow/arrow = BB
	if(istype(arrow) && !arrow.full_draw && arrow.has_aspect(/datum/z121_bow_aspect/goblin))
		spread *= 0.65
	return ..(target, targloc, user, params, spread)

/obj/projectile/bullet/z121_magic_arrow/proc/target_damage_bonus(mob/living/victim, turf/hit_tile, burning)
	. = shot_damage_bonus
	if(has_aspect(/datum/z121_bow_aspect/sandworm) && get_dist(release_turf, hit_tile) >= 6)
		. += 0.18
	if(has_aspect(/datum/z121_bow_aspect/deepone) && istype(hit_tile, /turf/open/water))
		. += 0.12
	if(has_aspect(/datum/z121_bow_aspect/undead) && victim.health < victim.maxHealth * 0.4)
		. += 0.18
	if(has_aspect(/datum/z121_bow_aspect/infernal) && burning)
		. += 0.20

/obj/projectile/bullet/z121_magic_arrow/select_target(turf/tile, atom/target)
	if(full_draw && !arcshot && has_aspect(/datum/z121_bow_aspect/spirit) && tile)
		if(tile.density && !(tile in permutated))
			return tile
		for(var/obj/obstacle in tile)
			if(obstacle.density && !(obstacle in permutated) && !obstacle.CanPass(src, get_turf(src)))
				return obstacle
	return ..()

/obj/projectile/bullet/z121_magic_arrow/resolve_impact(atom/target, pointblank = FALSE)
	// 同格的第二次碰撞也要恢复正常阻挡，不能借第一次穿透越过墙或盾。
	if(pierced && temporary_unstoppable_movement)
		temporary_unstoppable_movement = FALSE
		DISABLE_BITFIELD(movement_type, UNSTOPPABLE)
	if(!isliving(target))
		. = ..()
		if(target.density && full_draw && !arcshot && has_aspect(/datum/z121_bow_aspect/spirit))
			return BULLET_ACT_HIT
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD)
		return ..()
	impact_target = victim
	eligible_prey = is_prey(victim, original_archer?.resolve())
	RegisterSignal(victim, COMSIG_MOB_APPLY_DAMGE, PROC_REF(on_prey_damage))
	RegisterSignal(victim, COMSIG_LIVING_DEATH, PROC_REF(on_prey_death))
	var/turf/hit_tile = get_turf(victim)
	var/burning = victim.on_fire
	var/previous_health = victim.health
	var/previous_brute = victim.getBruteLoss()
	var/shot_direction = !pointblank && isnum(Angle) ? angle2dir(Angle) : release_direction
	var/saved_damage = damage
	var/aimed_zone = def_zone
	damage *= (1 + target_damage_bonus(victim, hit_tile, burning)) * (pierced ? 0.55 : 1)
	. = ..(target, FALSE)
	// 有些敌人的死亡监听会立即删除活体。仅在本箭伤害调用内补记一次。
	if(!impact_killed && damage_started && victim.stat == DEAD)
		on_prey_death(victim)
	var/actually_hit = impact_killed || impact_wounded || (damage_started && !QDELETED(victim) && (victim.health < previous_health || victim.getBruteLoss() > previous_brute))
	var/hit_zone = def_zone
	end_impact()
	damage = saved_damage
	def_zone = aimed_zone
	if(actually_hit)
		after_arrow_damage(victim, hit_tile, shot_direction, hit_zone, burning)
		if(pierced)
			return BULLET_ACT_HIT
		if(full_draw && !arcshot && has_aspect(/datum/z121_bow_aspect/spirit))
			pierced = TRUE
			return BULLET_ACT_FORCE_PIERCE
	// 成功格挡截停穿魂箭，包括同格或同格内连续命中两个目标。
	if(pointblank || (. == BULLET_ACT_FORCE_PIERCE && full_draw && !arcshot && has_aspect(/datum/z121_bow_aspect/spirit)))
		. = BULLET_ACT_HIT

/obj/projectile/bullet/z121_magic_arrow/proc/after_arrow_damage(mob/living/victim, turf/hit_tile, direction, zone, burning)
	if(full_draw && has_aspect(/datum/z121_bow_aspect/skeleton))
		bone_splinter(hit_tile, direction, victim)
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/z121_magic/bow = source_bow?.resolve()
	if(full_draw && bow && has_aspect(/datum/z121_bow_aspect/void))
		QDEL_NULL(bow.void_anchor)
		bow.void_anchor = new(hit_tile, victim, bow)
	if(QDELETED(victim) || victim.stat == DEAD)
		return
	var/bonus = 0
	if(bow && (has_aspect(/datum/z121_bow_aspect/nightmare) || has_aspect(/datum/z121_bow_aspect/lizard)))
		victim.apply_status_effect(/datum/status_effect/z121_bow_marks)
		var/datum/status_effect/z121_bow_marks/marks = victim.has_status_effect(/datum/status_effect/z121_bow_marks)
		if(has_aspect(/datum/z121_bow_aspect/nightmare))
			bonus += marks.strike(bow, FALSE, hit_tile)
		if(has_aspect(/datum/z121_bow_aspect/lizard))
			bonus += marks.strike(bow, TRUE, hit_tile)
	if(has_aspect(/datum/z121_bow_aspect/fae))
		victim.apply_status_effect(/datum/status_effect/z121_bow_glow)
	if(has_aspect(/datum/z121_bow_aspect/deadite))
		victim.apply_status_effect(/datum/status_effect/z121_bow_corrosion)
	if(phase == "water")
		victim.apply_status_effect(/datum/status_effect/z121_arrow_frost/bow_slow, 0.15)
	if(has_aspect(/datum/z121_bow_aspect/spider) && claim_cooldown(victim, /datum/z121_bow_aspect/spider, 5 SECONDS))
		victim.apply_status_effect(/datum/status_effect/z121_arrow_frost/bow_slow, 0.25)
	if(full_draw)
		displace_target(victim, direction)
		if(has_aspect(/datum/z121_bow_aspect/dragon) && !HAS_TRAIT(victim, TRAIT_NOFIRE) && claim_cooldown(victim, /datum/z121_bow_aspect/dragon, 5 SECONDS))
			victim.adjust_fire_stacks(1)
			victim.ignite_mob()
	var/burn = (phase == "fire" ? 5 : 0) + (!burning && has_aspect(/datum/z121_bow_aspect/infernal) ? 4 : 0)
	if(blade_shot)
		var/armor = victim.run_armor_check(zone, "slash", armor_penetration = armor_penetration, damage = 8)
		victim.apply_damage(8, BRUTE, zone, armor)
	if(burn && !QDELETED(victim))
		victim.apply_damage(burn, BURN, zone)
	if(bonus && !QDELETED(victim))
		victim.apply_damage(bonus, BRUTE, zone)

/obj/projectile/bullet/z121_magic_arrow/proc/claim_cooldown(mob/living/victim, aspect_type, interval)
	victim.apply_status_effect(/datum/status_effect/z121_bow_recovery)
	var/datum/status_effect/z121_bow_recovery/recovery = victim.has_status_effect(/datum/status_effect/z121_bow_recovery)
	if(world.time < recovery.ready_at[aspect_type])
		return FALSE
	recovery.ready_at[aspect_type] = world.time + interval
	return TRUE

/obj/projectile/bullet/z121_magic_arrow/proc/displace_target(mob/living/victim, direction)
	if(victim.anchored || victim.buckled || !(victim.status_flags & CANPUSH) || !isturf(victim.loc) || HAS_TRAIT(victim, TRAIT_PUSHIMMUNE) || victim.move_resist > MOVE_FORCE_DEFAULT)
		return
	var/push = !arcshot && has_aspect(/datum/z121_bow_aspect/minotaur) && claim_cooldown(victim, /datum/z121_bow_aspect/minotaur, 6 SECONDS)
	var/mob/living/archer = original_archer?.resolve()
	var/pull_dir = archer && archer.z == victim.z ? get_dir(victim, archer) : 0
	var/pull = pull_dir && has_aspect(/datum/z121_bow_aspect/flesh) && claim_cooldown(victim, /datum/z121_bow_aspect/flesh, 6 SECONDS)
	if(push && pull && direction == turn(pull_dir, 180))
		return
	if(push)
		step(victim, direction)
	if(pull)
		step(victim, pull_dir)

/obj/projectile/bullet/z121_magic_arrow/proc/bone_splinter(turf/from, direction, mob/living/primary)
	var/turf/behind = get_step(from, direction)
	if(!behind || behind.density || diagonally_blocked(from, behind))
		return
	for(var/obj/obstacle in from)
		if(obstacle.density && (obstacle.flags_1 & ON_BORDER_1) && !obstacle.CanPass(src, behind))
			return
	for(var/obj/obstacle in behind)
		if(obstacle.density && !obstacle.CanPass(src, from))
			return
	for(var/mob/living/other in behind)
		if(other != primary && other.stat != DEAD)
			var/armor = other.run_armor_check(BODY_ZONE_CHEST, "piercing", armor_penetration = PEN_LIGHT, damage = 8)
			other.apply_damage(8, BRUTE, BODY_ZONE_CHEST, armor)
			return
