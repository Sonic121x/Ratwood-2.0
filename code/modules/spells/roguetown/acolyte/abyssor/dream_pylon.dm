#define GEYSER_SPREAD_RADIUS 3

/obj/structure/dream_pylon
	name = "梦境晶柱"
	desc = "一根奇异的晶柱，仿佛由一圈圈浓稠的深渊颜料凝结而成，仍在微微搏动。"
	icon = 'icons/obj/structures/abyssor_pylon.dmi'
	icon_state = "pylon"
	anchored = TRUE
	density = TRUE
	resistance_flags = FIRE_PROOF | ACID_PROOF
	max_integrity = 500

	/// Tracks the active overlay object currently attached to the pylon
	var/obj/effect/pylon_overlay/active_overlay
	/// The typepath of the status effect infusion currently hosted inside this pylon
	var/datum/status_effect/infusion/infusion_payload = /datum/status_effect/infusion/intelligence
	/// Current amount of abyssal energy stored
	var/charge = 100
	/// Max capability reservoir
	var/max_charge = 100
	/// Cost per extraction
	var/charge_cost_per_use = 25
	/// Color hex applied to the central core overlay and player outlines
	var/pylon_color
	/// Whether this pylon can currently be topped up by a replenishment miracle. Resets when infusion changes.
	var/can_recharge = TRUE

/obj/structure/dream_pylon/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("梦境晶柱上方悬着梦能光球时，与晶柱互动即可获得增益。")
	. += span_info("一旦离开作用范围，晶柱就会泛起红光，增益也会迅速衰减。")
	. += span_info("你同一时间只能获得一根晶柱的增益。")
	. += span_info("再次与晶柱互动，可提前归还增益。")
	. += span_info("信奉阿比索尔的熟练绘梦师能通过灌注为晶柱恢复部分能量，每颗种子限一次。")
	. += span_info("换上新的梦境种子可为晶柱充满能量，并使它能再次接受灌注。")
	. += span_info("离开一根晶柱的范围时，若踏入另一根同类晶柱的范围，后者便能接续相同的灌注效果。")

/obj/structure/dream_pylon/Initialize(mapload)
	. = ..()
	update_pylon_appearance()

/obj/structure/dream_pylon/Destroy()
	if(active_overlay)
		qdel(active_overlay)
		active_overlay = null
	return ..()

/obj/structure/dream_pylon/proc/update_pylon_appearance()
	if(charge < charge_cost_per_use)
		set_pylon_overlay(null, null)
	else
		var/chosen_state = pylon_color ? "ball_grey" : "ball"
		set_pylon_overlay('icons/obj/structures/abyssor_pylon.dmi', chosen_state)

/obj/structure/dream_pylon/examine(mob/user)
	. = ..()
	if(charge <= 0)
		. += "\n<span class='warning'>晶柱的核心已空空如也，正等待新的种子或灌注。</span>"
		return

	var/amount_of_charges = floor(charge / charge_cost_per_use)
	var/uses_text = (amount_of_charges > 0) ? amount_of_charges : "0"

	if(istype(src, /obj/structure/dream_pylon/geyser))
		var/obj/structure/dream_pylon/geyser/geyser_pylon = src
		var/effect_name = initial(geyser_pylon.trail_type.name)
		. += "\n<span class='notice'>晶柱积蓄着涌泉之力，能喷出<b>[effect_name]</b>。看样子还能使用 <b>[uses_text]</b> 次。</span>"
	else if(infusion_payload)
		var/infusion_name = get_pylon_infusion_display_name(infusion_payload)
		. += "\n<span class='notice'>晶柱中蕴含着<b>[infusion_name]</b>的精华。看样子还能使用 <b>[uses_text]</b> 次。</span>"
	else
		. += "\n<span class='warning'>晶柱的核心已空空如也，正等待灌注。</span>"

/obj/structure/dream_pylon/proc/set_pylon_overlay(new_icon, new_icon_state)
	if(active_overlay)
		cut_overlay(active_overlay)
		qdel(active_overlay)
		active_overlay = null

	if(!new_icon || !new_icon_state)
		return

	var/obj/effect/pylon_overlay/overlay = new(src)
	overlay.icon = new_icon
	overlay.icon_state = new_icon_state
	if(pylon_color)
		overlay.color = pylon_color
	active_overlay = overlay
	add_overlay(active_overlay)

/obj/effect/pylon_overlay
	name = "梦能光球"
	desc = "呜呜呜……我是吓人的深渊光球，呜呜呜……正在凝视我的水晶球。"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_OBJ_LAYER

/obj/structure/dream_pylon/interact(mob/living/user)
	if(!istype(user) || user.stat != CONSCIOUS)
		return

	var/datum/status_effect/infusion/existing_effect
	for(var/datum/status_effect/infusion/infusion in user.status_effects)
		existing_effect = infusion
		break

	if(existing_effect)
		var/obj/structure/dream_pylon/target_pylon = existing_effect.pylon_ref?.resolve()
		if(target_pylon == src && existing_effect.type == infusion_payload)
			src.visible_message(span_notice("[user]触碰[src]，将身上的灌注之力还给了晶柱。"))
			existing_effect.refund_charge()
			return
		else
			to_chat(user, span_warning("你已与一根晶柱的灌注之力相连！先清空思绪。"))
			return

	if(charge < charge_cost_per_use)
		to_chat(user, span_warning("晶柱剩余的能量不足以施加灌注。"))
		return

	charge = max(0, charge - charge_cost_per_use)
	user.apply_status_effect(infusion_payload, src)
	src.visible_message(span_purple("[user]从[src]中吸收了一团搏动的颜料！"))
	update_pylon_appearance()

/obj/structure/dream_pylon/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/dream_material/dream_seed))
		if(!do_after(user, 1 SECONDS))
			to_chat(user, span_warning("我被打断了！"))
			return
		var/obj/item/dream_material/dream_seed/seed = attacking_item
		seed.apply_to_pylon(src, user)
		return TRUE

	return ..()

/obj/structure/dream_pylon/proc/set_infusion(datum/status_effect/infusion/new_infusion, new_max_charge, new_charge, new_color)
	infusion_payload = new_infusion
	max_charge = new_max_charge
	charge = new_charge
	pylon_color = new_color
	can_recharge = TRUE
	update_pylon_appearance()

/obj/structure/dream_pylon/geyser
	name = "涌泉晶柱"
	desc = "一根奇异的晶柱，能像涌泉一样喷发，让四周洒满深渊颜料。"
	pylon_color = "#333749"
	/// The trail type path created when a projectile lands.
	var/obj/effect/ink_trail/trail_type = /obj/effect/ink_trail
	/// Amount of projectiles launched upon activation.
	var/geyser_projectile_count = 6
	/// Timestamp tracking when the pylon can next be triggered.
	var/next_geyser_use = 0
	/// Cooldown in seconds when a geyser pylon can be next triggered.
	var/geyser_use_cooldown_time = 8 SECONDS

/obj/structure/dream_pylon/geyser/get_mechanics_examine(mob/user)
	. = ..()
	. += span_greentext("涌泉晶柱会积蓄深渊能量，激活时喷出漫天颜料，在四周留下一滩滩墨汁。")
	. += span_greentext("飞溅的颜料会穿过活物，撞上坚实的障碍物时则会提前落地成滩。")

/obj/structure/dream_pylon/geyser/interact(mob/living/user)
	if(!istype(user) || user.stat != CONSCIOUS)
		return

	if(world.time < next_geyser_use)
		to_chat(user, span_warning("晶柱上次喷发后还没恢复！"))
		return

	if(charge < charge_cost_per_use)
		to_chat(user, span_warning("晶柱剩余的能量不足以喷发。"))
		return

	next_geyser_use = world.time + geyser_use_cooldown_time
	charge = max(0, charge - charge_cost_per_use)
	src.visible_message(span_purple("[user]触发了[src]，颜料四处飞溅！"))
	erupt_paint()
	update_pylon_appearance()

/obj/structure/dream_pylon/geyser/proc/erupt_paint()
	var/turf/epicenter = get_turf(src)
	if(!epicenter)
		return

	var/list/turf/target_turfs = list()
	for(var/turf/candidate_turf in range(GEYSER_SPREAD_RADIUS, epicenter))
		if(candidate_turf != epicenter && !candidate_turf.density)
			target_turfs += candidate_turf

	if(!target_turfs.len)
		return

	for(var/projectile_index in 1 to geyser_projectile_count)
		var/delay = (projectile_index - 1) * 0.1 SECONDS
		addtimer(CALLBACK(src, PROC_REF(fire_geyser_projectile), epicenter, target_turfs), delay)

/obj/structure/dream_pylon/geyser/proc/fire_geyser_projectile(turf/epicenter, list/turf/target_turfs)
	if(QDELETED(src) || !epicenter || !target_turfs.len)
		return

	var/turf/target = pick(target_turfs)
	var/obj/projectile/ink_geyser/glob = new(epicenter)
	glob.spawn_trail_type = trail_type
	glob.color = pylon_color
	glob.range = rand(1, 4)
	glob.preparePixelProjectile(target, src)
	glob.fire()

/obj/structure/dream_pylon/geyser/proc/set_geyser_type(new_trail_type, new_max_charge, new_charge, new_pylon_color, ink_puddle_spawn_amount)
	trail_type = new_trail_type
	max_charge = new_max_charge
	charge = new_charge
	pylon_color = new_pylon_color
	can_recharge = TRUE
	if(ink_puddle_spawn_amount)
		geyser_projectile_count = ink_puddle_spawn_amount
	update_pylon_appearance()

/obj/projectile/ink_geyser
	name = "颜料团"
	icon = 'icons/mob/actions/abyssormiracles.dmi'
	icon_state = "paint_gray"
	pass_flags = PASSMOB // Phases through players to reach its intended target
	speed = 10
	damage = 0
	nodamage = TRUE
	range = 3
	var/obj/effect/ink_trail/spawn_trail_type = /obj/effect/ink_trail

/obj/projectile/ink_geyser/on_hit(atom/target, blocked = 0)
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return ..()

	if(target_turf.density || (isobj(target) && target.density))
		var/turf/proj_turf = get_turf(src)
		var/turf/landing_turf
		if(proj_turf == target_turf)
			landing_turf = get_step_towards(target_turf, starting) || get_step(target_turf, turn(dir, 180))
		else
			landing_turf = proj_turf

		if(landing_turf && !landing_turf.density)
			spawn_puddle(landing_turf)
	else
		spawn_puddle(target_turf)

	return ..()

/obj/projectile/ink_geyser/on_range()
	var/turf/current_turf = get_turf(src)
	if(current_turf)
		spawn_puddle(current_turf)
	qdel(src)

/obj/projectile/ink_geyser/proc/spawn_puddle(turf/puddle_turf)
	if(!puddle_turf || puddle_turf.density)
		return

	var/obj/effect/ink_trail/existing = locate(spawn_trail_type) in puddle_turf
	if(existing)
		existing.refresh_lifetime()
	else
		new spawn_trail_type(puddle_turf)

/obj/structure/dream_pylon/geyser/healing
	pylon_color = "#b6e6b6"
	trail_type = /obj/effect/ink_trail/healing
	geyser_projectile_count = 12

/obj/structure/dream_pylon/geyser/invigorating
	pylon_color = "#3a86ff"
	trail_type = /obj/effect/ink_trail/invigorating

/obj/structure/dream_pylon/geyser/spiked
	pylon_color = "#580000"
	trail_type = /obj/effect/ink_trail/evil
	geyser_projectile_count = 15

#undef GEYSER_SPREAD_RADIUS
