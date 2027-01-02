/datum/action/cooldown/spell/chrono/warden
	click_to_activate = FALSE
	primary_resource_cost = 5
	var/bow_only = FALSE
	var/blade_only = FALSE
	var/requires_echo = TRUE
	var/requires_weapon = TRUE

/datum/action/cooldown/spell/chrono/warden/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!H || !C)
		return FALSE
	if(requires_echo && !length(C.echoes) && !(istype(src, /datum/action/cooldown/spell/chrono/warden/weave) && length(C.dogs)))
		if(feedback)
			to_chat(H, span_warning("需要至少一道时间残影。"))
		return FALSE
	if(requires_weapon)
		var/obj/item/item = H.get_active_held_item()
		var/bow = chrono_ranged_weapon(item)
		var/blade = chrono_melee_weapon(item)
		if(bow_only && !bow)
			if(feedback)
				to_chat(H, span_warning("需要手持远程武器。"))
			return FALSE
		if(blade_only && !blade)
			if(feedback)
				to_chat(H, span_warning("需要手持近战武器。"))
			return FALSE
		if(!blade && !bow)
			if(feedback)
				to_chat(H, span_warning("需要手持远程武器或近战武器。"))
			return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/obj/item/item = H.get_active_held_item()
	var/bow = chrono_ranged_weapon(item)
	var/blade = chrono_melee_weapon(item)
	if((requires_echo && !length(C.echoes)) || (!blade && !bow) || (bow_only && !bow) || (blade_only && !blade))
		return FALSE
	C.arm(item, src, bow)
	if(istype(src, /datum/action/cooldown/spell/chrono/warden/needle))
		invocations = list(bow ? "千途一矢！" : "万般可能，汇于此刃！")
	playsound(get_turf(H), 'sound/magic/heraldblink.ogg', 48, TRUE)
	to_chat(H, span_notice("[item]在我手中轻颤。趁这道回响还未消散，正好出手！"))
	return TRUE

// ---------- 残影与组件辅助 ----------

/datum/component/chronomancy/proc/take_echo(obj/structure/time_echo/E)
	if(QDELETED(E))
		return
	echoes -= E
	echo_cooldowns -= E
	qdel(E)
	update_presence_statuses()

/datum/component/chronomancy/proc/valid_echo_turf(turf/T)
	if(!T || !isopenturf(T) || T.density)
		return FALSE
	for(var/obj/structure/time_echo/E in echoes)
		if(!QDELETED(E) && E.loc == T)
			return FALSE
	return TRUE

/datum/component/chronomancy/proc/spawn_echo(turf/T, mob/living/carbon/human/H, lifetime = CHRONO_ECHO_LIFETIME)
	if(!T || !H || !valid_echo_turf(T))
		return null
	if(length(echoes) >= CHRONO_ECHO_MAX)
		take_echo(echoes[1])
	var/obj/structure/time_echo/E = new(T)
	E.owner = H
	E.appearance = H.appearance
	E.name = initial(E.name)
	E.alpha = 180
	E.color = "#74DBFF"
	E.mouse_opacity = MOUSE_OPACITY_ICON
	time_fx(E, "pulse")
	track(echoes, E)
	if(!mage && lifetime == CHRONO_ECHO_LIFETIME && chrono_garment_worn(H, /obj/item/clothing/suit/roguetown/armor/gambeson/sanctum, exact_type = TRUE))
		lifetime += 8 SECONDS
	QDEL_IN(E, lifetime)
	update_presence_statuses()
	return E

/datum/component/chronomancy/proc/find_echo_turf(mob/living/carbon/human/H, direction, list/used)
	var/list/try_dirs = list(direction, turn(direction, 45), turn(direction, -45), turn(direction, 90), turn(direction, -90), NORTH, SOUTH, EAST, WEST)
	for(var/d in try_dirs)
		var/turf/T = get_step(H, d)
		if(!T || (T in used) || !valid_echo_turf(T))
			continue
		return T
	var/turf/here = get_turf(H)
	if(here && !(here in used) && valid_echo_turf(here))
		return here
	return null

/datum/component/chronomancy/proc/summon_echo_sides(mob/living/carbon/human/H)
	var/list/dirs = list(turn(H.dir, 90), turn(H.dir, -90))
	var/list/used = list()
	var/made = 0
	for(var/d in dirs)
		var/turf/T = find_echo_turf(H, d, used)
		if(!T)
			continue
		used += T
		var/obj/structure/time_echo/E = spawn_echo(T, H)
		if(E)
			E.chrono_summoned = TRUE
			made++
	return made

/proc/chrono_ranged_weapon(obj/item/I)
	return istype(I, /obj/item/gun/ballistic/revolver/grenadelauncher/bow) || istype(I, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow) || istype(I, /obj/item/gun/ballistic/revolver/grenadelauncher/sling) || istype(I, /obj/item/gun/ballistic/firearm) || istype(I, /obj/item/gun/ballistic/revolver/rune)

/proc/chrono_ammo_in_gun(obj/item/ammo)
	if(!ammo)
		return FALSE
	var/atom/holder = ammo.loc
	while(holder && !istype(holder, /mob))
		if(istype(holder, /obj/item/gun/ballistic))
			return TRUE
		holder = holder.loc
	return FALSE

/proc/chrono_ammo_matches_gun(obj/item/gun/ballistic/B, obj/item/ammo_casing/A)
	if(!B?.magazine || !A)
		return FALSE
	return B.magazine.caliber ? A.caliber == B.magazine.caliber : A.type == B.magazine.ammo_type

/datum/component/chronomancy/proc/find_volley_weapon(mob/living/carbon/human/H)
	if(!H)
		return null
	// 优先双手，再查随身的武器，跳过没有匹配弹药的武器。
	var/list/weapons = list(H.get_active_held_item(), H.get_inactive_held_item())
	weapons |= H.get_contents()
	for(var/obj/item/gun/ballistic/B in weapons)
		if(chrono_ranged_weapon(B) && find_ready_ammo(H, B))
			return B
	return null

/datum/component/chronomancy/proc/find_ready_ammo(mob/living/carbon/human/H, obj/item/gun/ballistic/B)
	if(!H || !B)
		return null
	if(B)
		if(istype(B.chambered, /obj/item/ammo_casing))
			var/obj/item/ammo_casing/chambered_ammo = B.chambered
			if(chambered_ammo.BB)
				return chambered_ammo
		if(B.magazine)
			var/list/loaded = B.get_ammo_list(FALSE, FALSE)
			for(var/obj/item/ammo_casing/loaded_ammo in loaded)
				if(loaded_ammo?.BB)
					return loaded_ammo
	for(var/obj/item/held in list(H.get_active_held_item(), H.get_inactive_held_item()))
		if(istype(held, /obj/item/ammo_casing))
			var/obj/item/ammo_casing/held_ammo = held
			if(held_ammo.BB && chrono_ammo_matches_gun(B, held_ammo))
				return held_ammo
	var/list/contents = H.get_contents()
	for(var/obj/item/quiver/Q in contents)
		for(var/obj/item/I in Q.arrows)
			if(istype(I, /obj/item/ammo_casing))
				var/obj/item/ammo_casing/quivered = I
				if(quivered.BB && chrono_ammo_matches_gun(B, quivered))
					return quivered
	for(var/obj/item/I in contents)
		if(istype(I, /obj/item/ammo_casing))
			if(chrono_ammo_in_gun(I))
				continue
			var/obj/item/ammo_casing/loose = I
			if(loose.BB && chrono_ammo_matches_gun(B, loose))
				return loose
	return null

/datum/component/chronomancy/proc/echo_volley_power()
	var/mob/living/carbon/human/H = parent
	var/obj/item/gun/ballistic/B = find_volley_weapon(H)
	if(!B)
		return 0
	var/obj/item/ammo_casing/A = find_ready_ammo(H, B)
	if(!A?.BB)
		return 0
	var/dmg = initial(A.BB.damage)
	if(istype(B, /obj/item/gun/ballistic/revolver/grenadelauncher/bow))
		var/obj/item/gun/ballistic/revolver/grenadelauncher/bow/W = B
		return min(100, round(dmg * W.damfactor * (1 + min(H.STAPER, RANGED_STAT_SOFTCAP) * RANGED_STAT_MULT + max(0, H.STAPER - RANGED_STAT_SOFTCAP) * RANGED_STAT_CAPPEDMULT)))
	if(istype(B, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow))
		var/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/W = B
		var/power = dmg * W.damfactor
		if(W.damage_from_perception)
			power *= clamp(H.STAPER, 10, 15) / 10
		return min(100, round(power))
	if(istype(B, /obj/item/gun/ballistic/revolver/grenadelauncher/sling))
		var/obj/item/gun/ballistic/revolver/grenadelauncher/sling/W = B
		return min(100, round(dmg * W.damfactor * (1 + min(H.STAPER, RANGED_STAT_SOFTCAP) * RANGED_STAT_MULT + max(0, H.STAPER - RANGED_STAT_SOFTCAP) * RANGED_STAT_CAPPEDMULT) + W.bonus_stone_force))
	if(istype(B, /obj/item/gun/ballistic/revolver/rune))
		var/obj/item/gun/ballistic/revolver/rune/W = B
		return min(100, round(dmg * W.damfactor * W.get_per_damage_scaling(H)))
	return min(100, round(dmg))


/proc/chrono_melee_weapon(obj/item/I)
	if(!istype(I, /obj/item/rogueweapon) || !I.force || istype(I, /obj/item/rogueweapon/shield) || istype(I, /obj/item/rogueweapon/scabbard))
		return FALSE
	if(istype(I, /obj/item/rogueweapon/sword))
		return TRUE
	switch(I.associated_skill)
		if(/datum/skill/combat/swords, /datum/skill/combat/axes, /datum/skill/combat/maces, /datum/skill/combat/polearms, /datum/skill/combat/knives, /datum/skill/combat/staves, /datum/skill/combat/whipsflails)
			return TRUE
	return FALSE

// 仅远程触发时寻找备用武器，近战始终按本次攻击的武器计算。
/datum/component/chronomancy/proc/find_echo_weapon(mob/living/carbon/human/H)
	var/obj/item/held = H.get_inactive_held_item()
	if(chrono_melee_weapon(held))
		return held
	held = H.get_active_held_item()
	if(chrono_melee_weapon(held))
		return held
	for(var/obj/item/rogueweapon/I in H.get_contents())
		if(chrono_melee_weapon(I))
			return I
	return null

/datum/component/chronomancy/proc/warden_melee_power(mob/living/carbon/human/H, obj/item/weapon)
	if(!chrono_melee_weapon(weapon))
		return 0
	return max(0, round(get_complex_damage(weapon, H, null, null)))

/datum/component/chronomancy
	var/next_afterlife_command = 0
	var/next_interval_parry = 0

/datum/component/chronomancy/proc/wielding_vesper(mob/living/carbon/human/H)
	if(mage || !ishuman(H) || QDELETED(H))
		return FALSE
	var/obj/item/held = H.get_active_held_item()
	return chrono_equipped(held, /obj/item/rogueweapon/greatsword/grenz/flamberge/vesper) && held.wielded && H.is_holding(held)

/datum/component/chronomancy/proc/weave_mult(include_vesper = TRUE)
	if(weaving <= world.time)
		return 1
	if(include_vesper && wielding_vesper(parent))
		return 1.35
	return CHRONO_WEAVE_MULT

/datum/component/chronomancy/proc/echo_attack_cooldown()
	return weaving > world.time ? CHRONO_WEAVE_COOLDOWN : CHRONO_ECHO_COOLDOWN

/datum/component/chronomancy/proc/echo_attack_ready(obj/structure/time_echo/E)
	if(!E || QDELETED(E) || !(E in echoes))
		return FALSE
	return world.time >= (echo_cooldowns[E] || 0)

/datum/component/chronomancy/proc/ready_echoes(turf/target_turf = null, reach = 7, list/skip = null)
	var/list/result = list()
	for(var/obj/structure/time_echo/E in echoes)
		if(QDELETED(E) || (skip && (E in skip)))
			continue
		if(!echo_attack_ready(E))
			continue
		if(target_turf)
			var/turf/E_turf = get_turf(E)
			if(!E_turf || E_turf.z != target_turf.z || get_dist(E_turf, target_turf) > reach)
				continue
			if(!time_clear(E, target_turf, reach))
				continue
		result += E
	return result

/datum/component/chronomancy/proc/nearest_ready_echo(atom/victim, reach = 7, list/skip = null, min_reach = 0)
	if(QDELETED(victim))
		return null
	var/turf/target_turf = get_turf(victim)
	if(!target_turf)
		return null
	var/obj/structure/time_echo/best
	var/best_dist = 999
	for(var/obj/structure/time_echo/E in echoes)
		if(QDELETED(E) || (skip && (E in skip)) || !echo_attack_ready(E))
			continue
		var/dist = get_dist(E, victim)
		if(dist < min_reach || dist > reach || dist >= best_dist)
			continue
		if(!time_clear(E, target_turf, reach))
			continue
		best = E
		best_dist = dist
	return best

/datum/component/chronomancy/proc/refresh_echo_brightness()
	for(var/obj/structure/time_echo/E in echoes)
		E.alpha = echo_attack_ready(E) ? 180 : 60

/datum/component/chronomancy/proc/mark_echo_attack(obj/structure/time_echo/E, override_delay = null)
	if(!E || QDELETED(E))
		return
	var/cooldown = override_delay || echo_attack_cooldown()
	echo_cooldowns[E] = world.time + cooldown
	refresh_echo_brightness()
	addtimer(CALLBACK(src, PROC_REF(refresh_echo_brightness)), cooldown)

/datum/component/chronomancy/proc/has_crosscut(mob/living/carbon/human/H)
	if(!H)
		return FALSE
	for(var/datum/action/A in H.actions)
		if(istype(A, /datum/action/cooldown/spell/chrono/warden/crosscut))
			var/datum/action/cooldown/spell/chrono/warden/crosscut/crosscut_action = A
			return crosscut_action.crosscut_enabled
	return FALSE

/datum/component/chronomancy/proc/sync_crosscut_status(mob/living/carbon/human/H)
	if(clearing || !H || QDELETED(H) || H.stat == DEAD)
		return
	if(has_crosscut(H))
		if(!H.has_status_effect(/datum/status_effect/buff/chrono_crosscut))
			H.apply_status_effect(/datum/status_effect/buff/chrono_crosscut)
	else
		H.remove_status_effect(/datum/status_effect/buff/chrono_crosscut)

// ---------- 武技准备 ----------

/datum/component/chronomancy/proc/disarm()
	if(!QDELETED(bound))
		UnregisterSignal(bound, list(COMSIG_PROJECTILE_BEFORE_FIRE, COMSIG_ITEM_ATTACK_SUCCESS))
	bound = null
	primed = null
	primed_bow = FALSE
	remaining = 0
	repeat_participants.Cut()
	var/mob/living/carbon/human/H = parent
	if(H && !QDELETED(H))
		H.remove_status_effect(/datum/status_effect/buff/chrono_primed)
	if(!clearing)
		sync_weapon_watch()

/datum/component/chronomancy/proc/arm(obj/item/item, datum/action/cooldown/spell/chrono/warden/skill, bow)
	disarm()
	primed = skill
	bound = item
	primed_bow = bow ? TRUE : FALSE
	repeat_participants.Cut()
	prime_until = world.time + 8 SECONDS
	remaining = istype(skill, /datum/action/cooldown/spell/chrono/warden/repeat) ? 4 : 1
	if(bow)
		RegisterSignal(item, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(shoot), override = TRUE)
	else
		sync_weapon_watch()
	var/mob/living/carbon/human/H = parent
	if(H && !QDELETED(H))
		var/datum/status_effect/buff/chrono_primed/S = H.apply_status_effect(/datum/status_effect/buff/chrono_primed)
		if(S?.linked_alert)
			S.linked_alert.name = "[skill.name]（准备）"
			S.linked_alert.desc = bow ? "八秒内射击以触发[skill.name]。" : "八秒内近战命中以触发[skill.name]。"

/datum/component/chronomancy/proc/shoot(obj/item/source, obj/projectile/arrow, atom/aim)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, TYPE_PROC_REF(/datum/component/chronomancy, handle_shoot), source, arrow, aim)

/datum/component/chronomancy/proc/handle_shoot(obj/item/source, obj/projectile/arrow, atom/aim)
	if(!primed || !arrow || arrow.firer != parent || !aim)
		return
	var/mob/living/carbon/human/H = parent
	if(H.get_active_held_item() != source || world.time >= prime_until)
		disarm()
		return
	var/power = round(arrow.damage)
	var/turf/aim_turf = get_turf(aim)
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/singularity))
		if(fire_singularity(arrow, aim_turf))
			bow_echo(source)
			disarm()
		return
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/needle))
		var/list/landing = list()
		var/body_ray = time_ray(H, H, aim, list(power, round(power * 0.8), round(power * 0.6)), TRUE, arrow_mult = arrow.npc_simple_damage_mult, landing = landing)
		var/echo_ray = FALSE
		var/turf/echo_ray_turf
		if(aim_turf)
			for(var/obj/structure/time_echo/E in ready_echoes(aim_turf, 7))
				if(time_ray(H, E, aim_turf, list(round(power * 0.6), round(power * 0.45), round(power * 0.3)), TRUE, arrow_mult = min(3, arrow.npc_simple_damage_mult)))
					echo_ray = TRUE
					if(!echo_ray_turf)
						echo_ray_turf = get_turf(E)
					mark_echo_attack(E)
		if(!body_ray && !echo_ray)
			to_chat(H, span_warning("目标与射击者同格，针型聚焦无法形成射线，保留普通弹药。"))
			return
		var/turf/ray_sound_turf = body_ray ? get_turf(H) : echo_ray_turf
		if(ray_sound_turf)
			playsound(ray_sound_turf, 'sound/magic/soulshot.ogg', 44, TRUE)
		for(var/mob/living/simple_animal/time_hound/D in dogs)
			if(D.needle_ready(aim_turf) && time_ray(H, D, aim_turf, list(round(power * 0.45), round(power * 0.3375), round(power * 0.225)), TRUE, arrow_mult = min(3, arrow.npc_simple_damage_mult)))
				D.next_needle = world.time + echo_attack_cooldown()
				time_fx(D, "pulse")
		bow_echo(source)
		var/obj/item/recovered = chrono_convert_shot(arrow)
		if(recovered && !chrono_homing_recover(H, recovered))
			recovered.forceMove(length(landing) ? landing[1] : get_turf(H))
	else if(istype(primed, /datum/action/cooldown/spell/chrono/warden/repeat))
		var/obj/structure/time_echo/repeat_sound_echo
		if(aim_turf)
			for(var/obj/structure/time_echo/E in ready_echoes(aim_turf, 7))
				if(time_fire(H, E, aim, round(power * 1.0 * weave_mult()), kind = "piercing", pen = 0, effect_name = "箭矢回响"))
					mark_echo_attack(E)
					if(!repeat_sound_echo)
						repeat_sound_echo = E
					if(!(E in repeat_participants))
						repeat_participants += E
		if(repeat_sound_echo)
			playsound(get_turf(repeat_sound_echo), 'sound/combat/Ranged/flatbow-shot-01.ogg', 55, TRUE)
	else
		disarm()
		return
	if(!--remaining)
		if(istype(primed, /datum/action/cooldown/spell/chrono/warden/repeat))
			for(var/obj/structure/time_echo/used in repeat_participants.Copy())
				if(used in echoes)
					take_echo(used)
			repeat_participants.Cut()
		disarm()

/datum/component/chronomancy/proc/strike(obj/item/source, mob/living/victim, mob/living/carbon/human/H)
	if(H != parent || !victim || victim == H || chrono_attuned(H, victim) || !primed || world.time >= prime_until)
		return FALSE
	if(H.get_active_held_item() != source || bound != source)
		disarm()
		return FALSE
	if(!H.used_intent || H.used_intent.no_attack)
		return FALSE
	var/power = warden_melee_power(H, source)
	if(power <= 0)
		return FALSE
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/needle))
		var/turf/body_turf = get_turf(H)
		var/turf/victim_turf = get_turf(victim)
		var/aim_zone = check_zone(H.zone_selected)
		var/echo_pen = (!mage && chrono_equipped(source, /obj/item/rogueweapon/sword/rapier/foresight)) ? 1 : 0
		var/list/needle_echoes = victim_turf ? ready_echoes(victim_turf, 7) : list()
		var/total_echoes = length(echoes)
		var/ready_count = length(needle_echoes)
		var/unready_count = max(0, total_echoes - ready_count)
		var/list/needle_dogs = list()
		for(var/mob/living/simple_animal/time_hound/D in dogs)
			if(D.needle_ready(victim_turf))
				needle_dogs += D
		var/participant_count = ready_count + length(needle_dogs) + 1
		var/list/hit_sound_state = list(FALSE, FALSE, FALSE)
		var/turf/cue_turf
		var/datum/z121_fight_wave/chrono/wave = new(H, 4)
		if(body_turf)
			time_fx(body_turf, "danger", 1, 4, wave)
			cue_turf = body_turf
		if(victim_turf && ready_count)
			time_fx(victim_turf, "danger", 1, 4, wave)
			cue_turf = victim_turf
		var/status_text = "本体与 [ready_count] 道残影参与"
		if(length(needle_dogs))
			status_text += "，另有 [length(needle_dogs)] 只猎犬协同"
		H.visible_message(span_danger("[H]的针型聚焦蓄势待发：[status_text]！"), span_notice("针型聚焦：[status_text]。"))
		H.log_message("针型聚焦命中[victim]：本体参与，残影就绪 [ready_count]/[total_echoes]，未就绪 [unready_count]", LOG_ATTACK)
		log_game("[H]的针型聚焦触发：目标 [victim]，参与 [participant_count]（本体+[ready_count]残影+[length(needle_dogs)]猎犬），残影就绪 [ready_count]/[total_echoes]，未就绪 [unready_count]。")
		if(body_turf)
			addtimer(CALLBACK(src, PROC_REF(sweep), body_turf, round(power * 0.85), 1, null, H, "针型聚焦", aim_zone, hit_sound_state), 4)
		if(victim_turf && ready_count)
			for(var/obj/structure/time_echo/E in needle_echoes)
				var/turf/ET = get_turf(E)
				if(ET)
					time_fx(ET, "pulse", 0, 4)
					if(ET.z == victim_turf.z)
						E.Beam(victim_turf, time = 3)
				mark_echo_attack(E, chrono_equipped(source, /obj/item/rogueweapon/sword/long/parallel) ? echo_attack_cooldown() / 2 : null)
				addtimer(CALLBACK(src, PROC_REF(needle_echo_sweep), E, victim_turf, round(power * 0.65), H, aim_zone, hit_sound_state, echo_pen), 4)
		for(var/mob/living/simple_animal/time_hound/D in needle_dogs)
			if(D.needle_ready(victim_turf))
				D.next_needle = world.time + echo_attack_cooldown()
				var/turf/at = get_turf(D)
				time_fx(at, "danger", 1, 4, wave)
				D.do_attack_animation_simple(victim, ATTACK_EFFECT_BITE)
				addtimer(CALLBACK(D, TYPE_PROC_REF(/mob/living/simple_animal/time_hound, needle_bite), H, at, round(power * 0.65), aim_zone, hit_sound_state), 4)
		if(cue_turf)
			playsound(cue_turf, 'sound/items/stonestone.ogg', 40, TRUE)
		disarm()
		return TRUE
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/latecut))
		var/obj/structure/time_echo/E
		for(var/obj/structure/time_echo/ready in ready_echoes())
			E = ready
			break
		if(!E)
			to_chat(H, span_warning("没有就绪的时间残影，闪烁灵刃未触发。"))
			disarm()
			return TRUE
		var/turf/target_turf = get_turf(victim)
		if(!target_turf)
			disarm()
			return TRUE
		var/radius = source.wielded ? 2 : 1
		var/through_direct = !mage && source.wielded && chrono_equipped(source, /obj/item/rogueweapon/estoc/through)
		var/blink_power = round(power * 1.75)
		QDEL_NULL(E.tether)
		echoes -= E
		echo_cooldowns -= E
		update_presence_statuses()
		E.forceMove(target_turf)
		time_fx(target_turf, "danger", radius, 10, new /datum/z121_fight_wave/chrono(H, 10))
		playsound(target_turf, 'sound/magic/charged.ogg', 50, TRUE)
		H.visible_message(span_danger("[H]的残影闪现到目标处，即将斩出闪烁灵刃！"), span_notice("我的残影闪现到目标处，即将斩出闪烁灵刃！"))
		var/aim_zone = check_zone(H.zone_selected)
		addtimer(CALLBACK(src, PROC_REF(blink_cut), E, target_turf, blink_power, radius, H, aim_zone, victim, through_direct), 1 SECONDS)
		disarm()
		return TRUE
	disarm()
	return TRUE

/datum/component/chronomancy/proc/needle_echo_sweep(obj/structure/time_echo/E, turf/T, amount, mob/living/carbon/human/H, aim_zone, list/hit_sound_state, penetration = 0)
	if(QDELETED(src) || QDELETED(E) || QDELETED(T) || QDELETED(H))
		return
	if(H.stat == DEAD || H.z != T.z)
		return
	var/turf/ET = get_turf(E)
	if(ET)
		time_fx(ET, "hit", 0, 3)
		if(ET.z == T.z)
			E.Beam(T, time = 3)
	if(hit_sound_state && !hit_sound_state[2])
		hit_sound_state[2] = TRUE
		time_fx(T, "hit", 1, 3)
	sweep(T, amount, 1, null, H, "残影·针型聚焦", aim_zone, hit_sound_state, FALSE, penetration)


/datum/component/chronomancy/proc/blink_cut(obj/structure/time_echo/E, turf/T, power, radius, mob/living/carbon/human/H, aim_zone = null, mob/living/original_target = null, through_direct = FALSE)
	if(QDELETED(src) || QDELETED(E) || !T)
		if(!QDELETED(E))
			qdel(E)
		return
	if(QDELETED(H) || H.stat || H.z != T.z || get_dist(H, T) > 8)
		qdel(E)
		return
	H.visible_message(span_danger("[H]的残影闪现到目标处并斩出闪烁灵刃！"), span_notice("我的残影闪现到目标处并斩出闪烁灵刃！"))
	playsound(T, pick('sound/combat/hits/bladed/genslash (1).ogg', 'sound/combat/hits/bladed/genslash (2).ogg', 'sound/combat/hits/bladed/genslash (3).ogg'), 55, TRUE)
	new /obj/effect/temp_visual/spell_impact(T, "#74DBFF", SPELL_IMPACT_LOW)
	time_fx(T, "hit", radius, 3)
	var/blink_mult = weave_mult()
	var/mob/living/direct_target = (through_direct && !QDELETED(original_target)) ? original_target : null
	for(var/mob/living/L in view(radius, T))
		if(L == H || chrono_attuned(H, L) || L.stat == DEAD)
			continue
		var/turf/lturf = get_turf(L)
		if(!lturf || get_dist(T, lturf) > radius || !time_clear(T, lturf, radius))
			continue
		var/direct = (L == direct_target)
		time_hit(H, L, round(power * blink_mult), direct ? "piercing" : "slash", direct ? 3 : 0, E, effect_name = "闪烁灵刃", aim_zone = aim_zone)
	qdel(E)

/datum/component/chronomancy/proc/sweep(turf/T, amount, radius = 1, list/skip = null, mob/living/H = null, effect_name = "针型聚焦", aim_zone = null, list/hit_sound_state = null, show_fx = TRUE, penetration = 0)
	if(!T || amount <= 0)
		return
	if(!H)
		H = parent
	if(QDELETED(H) || H.stat == DEAD || H.z != T.z)
		return
	if(hit_sound_state && !hit_sound_state[1])
		hit_sound_state[1] = TRUE
		playsound(T, 'sound/magic/blade_burst.ogg', 48, TRUE)
	if(show_fx)
		time_fx(T, "hit", radius, 3)
	for(var/mob/living/L in view(radius, T))
		if(L == H || chrono_attuned(H, L) || L.stat == DEAD)
			continue
		if((skip && (L in skip)) || (L in dogs))
			continue
		var/turf/lturf = get_turf(L)
		if(!lturf || get_dist(T, lturf) > radius || !time_clear(T, lturf, radius))
			continue
		time_hit(H, L, amount, "slash", penetration, T, effect_name = effect_name, aim_zone = aim_zone)

// ---------- 被动残影攻击与武器监听 ----------

// 使用发射时的目标和伤害。落空、贯穿或被盾挡都不会再追加一发。
/datum/component/chronomancy/proc/echo_shot(mob/living/carbon/human/H, atom/aim, base_power, aim_zone = null, list/used_echoes = null)
	var/power = round(base_power * CHRONO_ECHO_SHOT_MULT * weave_mult())
	if(power <= 0 || !length(echoes) || QDELETED(aim) || chrono_attuned(H, aim))
		return
	var/obj/structure/time_echo/E = nearest_ready_echo(aim, 7, used_echoes, min_reach = 1)
	if(E && time_fire(H, E, aim, power, kind = "piercing", pen = 0, effect_name = "螺旋射击", aim_zone = aim_zone))
		playsound(get_turf(E), 'sound/combat/Ranged/flatbow-shot-01.ogg', 55, TRUE)
		mark_echo_attack(E)
		if(used_echoes)
			used_echoes += E

/datum/component/chronomancy/proc/passive_echo_attack(mob/living/carbon/human/H, mob/living/victim, ranged_hit, obj/item/weapon, list/used_echoes = null, list/attack_sound = null)
	if(passive_mode == CHRONO_PASSIVE_NONE || !length(echoes) || QDELETED(victim) || victim.stat == DEAD || chrono_attuned(H, victim))
		return
	var/weave_bonus = weave_mult()
	if(passive_mode == CHRONO_PASSIVE_SHOT)
		echo_shot(H, victim, 40 * 1.3, H.zone_selected, used_echoes)
	else if(passive_mode == CHRONO_PASSIVE_SLASH)
		var/obj/item/melee = (!ranged_hit && chrono_melee_weapon(weapon)) ? weapon : find_echo_weapon(H)
		var/base_power = melee ? warden_melee_power(H, melee) : H.get_punch_dmg()
		var/slash_mult = CHRONO_ECHO_SLASH_MULT
		if(!ranged_hit && !mage && chrono_equipped(weapon, /obj/item/rogueweapon/sword/short/messer/sever) && H.is_holding(weapon))
			slash_mult = 1.1
		var/slash_power = round(base_power * slash_mult * weave_bonus)
		if(slash_power <= 0)
			return
		var/slash_reach = (!ranged_hit && melee && melee == weapon && melee.wielded) ? 2 : 1
		var/obj/structure/time_echo/slash_echo = nearest_ready_echo(victim, slash_reach, used_echoes)
		if(!slash_echo)
			return
		if(slash_echo.z == victim.z)
			slash_echo.Beam(victim, time = 3)
		time_fx(slash_echo, "hit", 0, 3)
		var/slash_dist = get_dist(slash_echo, victim)
		time_hit(H, victim, slash_power, melee ? "slash" : "blunt", 0, slash_echo, effect_name = "螺旋斩击")
		mark_echo_attack(slash_echo)
		if(used_echoes)
			used_echoes += slash_echo
		if(!melee)
			return
		if(attack_sound)
			if(!attack_sound["echo"] || slash_dist < attack_sound["dist"])
				attack_sound["echo"] = slash_echo
				attack_sound["dist"] = slash_dist
		else
			playsound(get_turf(slash_echo), 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)

/datum/component/chronomancy/proc/try_crosscut(mob/living/carbon/human/H, mob/living/victim, obj/item/weapon, list/used_echoes = null, list/attack_sound = null)
	if(!has_crosscut(H) || !length(echoes) || QDELETED(victim) || victim.stat == DEAD || !weapon)
		return
	var/turf/victim_turf = get_turf(victim)
	if(!victim_turf)
		return
	var/reach = weapon.wielded ? 2 : 1
	var/base_power = warden_melee_power(H, weapon)
	if(base_power <= 0)
		return
	var/power = round(base_power * weave_mult())
	for(var/obj/structure/time_echo/E in echoes.Copy())
		if(QDELETED(victim) || victim.stat == DEAD)
			break
		if(used_echoes && (E in used_echoes))
			continue
		if(!echo_attack_ready(E))
			continue
		if(get_dist(E, victim) > reach)
			continue
		if(!time_clear(E, victim_turf, reach))
			continue
		if(E.z == victim.z)
			E.Beam(victim, time = 3)
		time_fx(E, "hit", 0, 3)
		time_fx(victim, "pulse", 0, 3)
		var/echo_dist = get_dist(E, victim)
		time_hit(H, victim, power, "slash", 0, E, effect_name = "交错斩击")
		mark_echo_attack(E)
		if(used_echoes)
			used_echoes += E
		if(attack_sound)
			if(!attack_sound["echo"] || echo_dist < attack_sound["dist"])
				attack_sound["echo"] = E
				attack_sound["dist"] = echo_dist
		else
			playsound(get_turf(E), 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)

/datum/component/chronomancy/proc/has_afterlife_weapon(mob/living/carbon/human/H)
	if(mage || !ishuman(H) || QDELETED(H))
		return FALSE
	for(var/obj/item/weapon in list(H.get_active_held_item(), H.get_inactive_held_item()))
		if(chrono_equipped(weapon, /obj/item/rogueweapon/huntingknife/afterlife))
			return TRUE
	return FALSE

/datum/component/chronomancy/proc/try_afterlife_command(mob/living/carbon/human/H, mob/living/victim, obj/item/weapon)
	if(QDELETED(src) || clearing || mage || !ishuman(H) || QDELETED(H))
		return
	if(world.time < next_afterlife_command || QDELETED(victim) || !isliving(victim) || victim == H || victim.stat == DEAD)
		return
	if(chrono_attuned(H, victim) || (victim in dogs))
		return
	if(!chrono_equipped(weapon, /obj/item/rogueweapon/huntingknife/afterlife) || !H.is_holding(weapon))
		return
	var/mob/living/simple_animal/time_hound/chosen
	var/best_dist = 999
	for(var/mob/living/simple_animal/time_hound/D in dogs)
		if(QDELETED(D) || D.stat == DEAD || D.pack != src || QDELETED(victim))
			continue
		if(!D.Adjacent(victim))
			continue
		var/dist = get_dist(D, victim)
		if(dist < best_dist)
			chosen = D
			best_dist = dist
	if(!chosen)
		return
	next_afterlife_command = world.time + 5 SECONDS
	chosen.commanded_bite(H, victim)

/datum/component/chronomancy/proc/on_melee_success(obj/item/source, mob/living/victim, mob/living/user)
	if(QDELETED(src) || clearing || QDELETED(user) || user != parent)
		return
	if(QDELETED(source) || !isliving(victim) || victim == user)
		return
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
	try_afterlife_command(H, victim, source)
	if(primed && !primed_bow)
		if(world.time >= prime_until)
			disarm()
		else if(bound != source || H.get_active_held_item() != bound)
			disarm()
		else if(strike(source, victim, H))
			return
	if(victim.stat == DEAD)
		return
	on_weapon_hit(H, victim, FALSE, source)

/datum/component/chronomancy/proc/on_weapon_hit(mob/living/carbon/human/H, mob/living/victim, ranged_hit, obj/item/weapon)
	if(QDELETED(src) || QDELETED(H) || QDELETED(victim) || victim == H || chrono_attuned(H, victim) || victim.stat == DEAD)
		return
	if(!ranged_hit)
		try_afterlife_command(H, victim, weapon)
	var/list/used_echoes = list()
	var/list/attack_sound = list("echo" = null, "dist" = 999)
	if(!ranged_hit && chrono_melee_weapon(weapon))
		try_crosscut(H, victim, weapon, used_echoes, attack_sound)
	if((ranged_hit && passive_mode == CHRONO_PASSIVE_SLASH) || (!ranged_hit && passive_mode == CHRONO_PASSIVE_SHOT))
		passive_echo_attack(H, victim, ranged_hit, weapon, used_echoes, attack_sound)
	var/obj/structure/time_echo/echo_origin = attack_sound["echo"]
	if(echo_origin && !QDELETED(echo_origin))
		playsound(get_turf(echo_origin), 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)

/datum/component/chronomancy/proc/sync_weapon_watch()
	if(clearing)
		return
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
	sync_crosscut_status(H)
	if(!(passive_mode != CHRONO_PASSIVE_NONE || has_crosscut(H) || (primed && !primed_bow) || has_afterlife_weapon(H)))
		if(weapon_listener)
			qdel(weapon_listener)
			weapon_listener = null
		return
	if(!weapon_listener)
		weapon_listener = new /datum/time_combo_listener(src)
	weapon_listener.sync()

/datum/time_combo_listener
	var/datum/component/chronomancy/state
	var/list/watched_ranged = list()
	var/list/watched_melee = list()

/datum/time_combo_listener/New(datum/component/chronomancy/C)
	state = C
	..()
	RegisterSignal(C.parent, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(punch_started))
	RegisterSignal(C.parent, COMSIG_MOB_ITEM_ATTACK, PROC_REF(swing_started))

// 攻击信号早于闪避与格挡。只响应有效的近战动作，不等待命中回调。
/datum/time_combo_listener/proc/swing_started(mob/living/carbon/human/H, mob/living/victim, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(QDELETED(state) || state.passive_mode != CHRONO_PASSIVE_SLASH || H != user || H != state.parent || !length(state.echoes))
		return
	if(QDELETED(victim) || victim == H || H.incapacitated() || HAS_TRAIT(H, TRAIT_PACIFISM))
		return
	if(!istype(weapon, /obj/item/rogueweapon) && !istype(weapon, /obj/item/gun))
		return
	if(!weapon.force || (weapon.item_flags & NOBLUDGEON) || !H.used_intent || H.used_intent.no_attack || H.used_intent.tranged)
		return
	if(!H.is_holding(weapon) || !H.CanReach(victim, weapon))
		return
	INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/component/chronomancy, passive_echo_attack), H, victim, FALSE, weapon)

/datum/time_combo_listener/proc/punch_started(mob/living/carbon/human/H, atom/target, proximity)
	SIGNAL_HANDLER
	if(QDELETED(state) || state.passive_mode != CHRONO_PASSIVE_SLASH || !length(state.echoes))
		return
	if(!proximity || !isliving(target) || target == H || H.incapacitated() || HAS_TRAIT(H, TRAIT_PACIFISM))
		return
	if(H.used_intent?.type == INTENT_HARM && !H.get_active_held_item() && !state.find_echo_weapon(H))
		INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/component/chronomancy, passive_echo_attack), H, target, FALSE, null)

/datum/time_combo_listener/Destroy()
	if(!QDELETED(state) && !QDELETED(state.parent))
		UnregisterSignal(state.parent, list(COMSIG_HUMAN_MELEE_UNARMED_ATTACK, COMSIG_MOB_ITEM_ATTACK))
	for(var/obj/item/watched_gun in watched_ranged)
		if(!QDELETED(watched_gun))
			UnregisterSignal(watched_gun, list(COMSIG_PROJECTILE_ON_HIT, COMSIG_PROJECTILE_BEFORE_FIRE))
	for(var/obj/item/watched_weapon in watched_melee)
		if(!QDELETED(watched_weapon))
			UnregisterSignal(watched_weapon, COMSIG_ITEM_ATTACK_SUCCESS)
	watched_ranged.Cut()
	watched_melee.Cut()
	state = null
	return ..()

/datum/time_combo_listener/proc/sync()
	if(QDELETED(state) || QDELETED(src))
		return
	var/mob/living/carbon/human/H = state.parent
	if(!H || QDELETED(H))
		return
	var/list/current = H.get_contents()
	for(var/obj/item/old_gun in watched_ranged.Copy())
		if(QDELETED(old_gun) || !(old_gun in current))
			if(!QDELETED(old_gun))
				UnregisterSignal(old_gun, list(COMSIG_PROJECTILE_ON_HIT, COMSIG_PROJECTILE_BEFORE_FIRE))
			watched_ranged -= old_gun
	for(var/obj/item/old_weapon in watched_melee.Copy())
		if(QDELETED(old_weapon) || !(old_weapon in current))
			if(!QDELETED(old_weapon))
				UnregisterSignal(old_weapon, COMSIG_ITEM_ATTACK_SUCCESS)
			watched_melee -= old_weapon
	for(var/obj/item/held_item in current)
		if(QDELETED(held_item) || !istype(held_item))
			continue
		if(istype(held_item, /obj/item/gun))
			if(!(held_item in watched_ranged))
				RegisterSignal(held_item, COMSIG_PROJECTILE_ON_HIT, PROC_REF(gun_hit), override = TRUE)
				RegisterSignal(held_item, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(gun_fired), override = TRUE)
				watched_ranged += held_item
			if(!(held_item in watched_melee))
				RegisterSignal(held_item, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(melee_hit), override = TRUE)
				watched_melee += held_item
		else if(istype(held_item, /obj/item/rogueweapon))
			if(!(held_item in watched_melee))
				RegisterSignal(held_item, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(melee_hit), override = TRUE)
				watched_melee += held_item

/datum/time_combo_listener/proc/gun_hit(obj/item/source, mob/living/firer, atom/target)
	SIGNAL_HANDLER
	if(!QDELETED(state) && isliving(target) && firer == state.parent)
		INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/component/chronomancy, on_weapon_hit), firer, target, TRUE, source)

/datum/time_combo_listener/proc/melee_hit(obj/item/source, mob/living/target, mob/living/user)
	SIGNAL_HANDLER
	if(!QDELETED(state) && isliving(target) && user == state.parent)
		INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/component/chronomancy, on_melee_success), source, target, user)

/datum/time_combo_listener/proc/gun_fired(obj/item/source, obj/projectile/P, atom/target)
	SIGNAL_HANDLER
	if(QDELETED(state) || state.passive_mode != CHRONO_PASSIVE_SHOT || QDELETED(P) || P.firer != state.parent)
		return
	// 已准备的齐射优先调度残影，避免射击监听器的注册顺序改变参战数量。
	if(state.primed && state.primed_bow && state.bound == source && world.time < state.prime_until)
		return
	if(P.nodamage || P.damage <= 0 || !target || target == P.firer)
		return
	INVOKE_ASYNC(state, TYPE_PROC_REF(/datum/component/chronomancy, echo_shot), P.firer, target, round(P.damage), P.def_zone)

/datum/component/chronomancy/proc/volley(turf/origin, turf/aim, power, aim_zone, list/sound_state = null)
	if(QDELETED(src) || QDELETED(parent) || !origin || !aim || !power)
		return
	var/mob/living/carbon/human/H = parent
	if(H.stat || H.z != origin.z || get_dist(H, origin) > 7)
		return
	var/list/fan = list(
		list(0, 1.0),
		list(-15, 0.6),
		list(15, 0.6),
		list(-30, 0.4),
		list(30, 0.4),
	)
	var/volley_mult = weave_mult()
	var/fired = FALSE
	for(var/list/shot in fan)
		var/amount = round(power * shot[2] * volley_mult)
		if(amount > 0 && time_fire(H, origin, aim, amount, kind = "piercing", pen = 0, angle_offset = shot[1], effect_name = "万箭归一", aim_zone = aim_zone))
			fired = TRUE
	if(fired && (!sound_state || !sound_state[1]))
		if(sound_state)
			sound_state[1] = TRUE
		playsound(origin, 'sound/combat/Ranged/flatbow-shot-01.ogg', 55, TRUE)

/datum/component/chronomancy/proc/release_volley(obj/structure/time_echo/illusion, turf/T, power, aim_zone, list/sound_state = null)
	if(QDELETED(illusion))
		return
	var/turf/origin = get_turf(illusion)
	if(!QDELETED(src) && (illusion in fields) && origin && !QDELETED(T) && T.z == origin.z)
		volley(origin, T, power, aim_zone, sound_state)
	if(origin)
		time_fx(origin, "shards", 0, 4)
	qdel(illusion)

// ---------- 时空守卫技能 ----------

/datum/action/cooldown/spell/chrono/warden/echo
	invocations = list("另一个我，与我并肩！")
	name = "时间残影"
	desc = "脚下留下残影 · 持续 30 秒 · 上限 3 道 · 耐久 40\n超出 7 格消散 · 右键驱散"
	button_icon_state = "echo"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 3.5 SECONDS
	primary_resource_cost = 4
	strain = 16
	click_to_activate = FALSE
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/echo/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!H || !C)
		return FALSE
	for(var/obj/structure/time_echo/old in C.echoes)
		if(old.loc == H.loc)
			if(feedback)
				to_chat(H, span_warning("当前位置已经有一道时间残影。"))
			return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/echo/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!C.spawn_echo(get_turf(H), H))
		return FALSE
	playsound(get_turf(H), 'sound/magic/blink.ogg', 52, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/needle
	invocations = list("万般可能，汇于此刃！")
	name = "针型聚焦"
	desc = "下一击发动射线或横扫，残影协同出手。"
	button_icon_state = "focus"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 10 SECONDS
	primary_resource_cost = 10
	strain = 14
	click_to_activate = FALSE
	requires_echo = FALSE

/datum/action/cooldown/spell/chrono/warden/passive
	click_to_activate = TRUE
	charge_required = FALSE
	charge_time = 0
	cooldown_time = 0
	primary_resource_cost = 0
	strain = 0
	requires_echo = FALSE
	requires_weapon = FALSE
	var/mode = CHRONO_PASSIVE_NONE

/datum/action/cooldown/spell/chrono/warden/passive/Grant(mob/grant_to)
	. = ..()
	build_all_button_icons()

/datum/action/cooldown/spell/chrono/warden/passive/apply_button_icon(atom/movable/screen/movable/action_button/button, force)
	. = ..()
	var/datum/component/chronomancy/C = owner?.GetComponent(/datum/component/chronomancy)
	var/active
	if(mode != CHRONO_PASSIVE_NONE)
		active = C && C.passive_mode == mode
	else if(istype(src, /datum/action/cooldown/spell/chrono/warden/crosscut))
		var/datum/action/cooldown/spell/chrono/warden/crosscut/crosscut_action = src
		active = crosscut_action.crosscut_enabled
	update_chrono_mode_label(button, active ? "开启" : "关闭", active ? "#8dff9b" : "#9aa7b5")

/datum/action/cooldown/spell/chrono/warden/passive/can_cast_spell(feedback = TRUE)
	return !!owner

/datum/action/cooldown/spell/chrono/warden/passive/InterceptClickOn(mob/living/clicker, list/modifiers, atom/click_target)
	return FALSE

/datum/action/cooldown/spell/chrono/warden/passive/toggle_alt_mode(mob/user)
	if(user != owner || QDELETED(user))
		return FALSE
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return FALSE
	var/turning_on = C.passive_mode != mode
	C.passive_mode = turning_on ? mode : CHRONO_PASSIVE_NONE
	H.remove_status_effect(/datum/status_effect/buff/chrono_shot_stance)
	H.remove_status_effect(/datum/status_effect/buff/chrono_slash_stance)
	if(turning_on)
		H.apply_status_effect(mode == CHRONO_PASSIVE_SHOT ? /datum/status_effect/buff/chrono_shot_stance : /datum/status_effect/buff/chrono_slash_stance)
	C.sync_weapon_watch()
	var/state_text = turning_on ? "启用" : "关闭"
	to_chat(H, span_notice("[name]已[state_text]。"))
	for(var/datum/action/cooldown/spell/chrono/warden/passive/A in H.actions)
		A.build_all_button_icons()
	return TRUE

/datum/action/cooldown/spell/chrono/warden/passive/shot
	name = "螺旋射击"
	desc = "射击时追射 50% 投射物威力。近战命中时追射 26 点。"
	fluff_desc = "最近一道就绪残影出手，穿刺，穿甲 0。"
	button_icon_state = "helix_arrow"
	mode = CHRONO_PASSIVE_SHOT
	keep_at_end = TRUE

/datum/action/cooldown/spell/chrono/warden/passive/slash
	name = "螺旋斩击"
	desc = "近战出手或远程命中时，附近残影追加 80% 近战威力。"
	fluff_desc = "单手距离 1 格，双手 2 格。无可用武器改用 80% 拳伤。"
	button_icon_state = "helix_blade"
	mode = CHRONO_PASSIVE_SLASH
	keep_at_end = TRUE

/datum/action/cooldown/spell/chrono/warden/weave
	invocations = list("昨日与明日，共赴此战！")
	name = "编织战线"
	desc = "残影攻击冷却降至 2 秒 · 伤害 +20%\n持续 12 秒"
	button_icon_state = "weave"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 28 SECONDS
	primary_resource_cost = 16
	strain = 12
	click_to_activate = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/weave/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!length(C.echoes) && !length(C.dogs))
		return FALSE
	var/had_weave = H.has_status_effect(/datum/status_effect/buff/chrono_weave)
	C.weaving = world.time + 12 SECONDS
	for(var/obj/structure/time_echo/E in C.echoes)
		if((C.echo_cooldowns[E] || 0) > world.time + CHRONO_WEAVE_COOLDOWN)
			C.echo_cooldowns[E] = world.time + CHRONO_WEAVE_COOLDOWN
	C.refresh_echo_brightness()
	addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, refresh_echo_brightness)), CHRONO_WEAVE_COOLDOWN)
	var/datum/status_effect/S = H.apply_status_effect(/datum/status_effect/buff/chrono_weave)
	if(S?.linked_alert && C.hound_path)
		S.linked_alert.desc = "残影攻击冷却 2 秒 · 残影和猎犬伤害 +20% · 猎犬攻速 +100%"
	if(S && !had_weave)
		playsound(get_turf(H), 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/repeat
	invocations = list("昨日的箭，再度离弦！")
	name = "箭矢回响"
	desc = "接下来四次射击，所有就绪残影同步追射。\n100% 投射物威力 · 穿刺 · 穿甲 0"
	fluff_desc = "第四次消耗参加过的残影。"
	button_icon_state = "double_arrow"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 14 SECONDS
	primary_resource_cost = 12
	strain = 12
	click_to_activate = FALSE
	bow_only = TRUE

/datum/action/cooldown/spell/chrono/warden/repeat/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!length(C.ready_echoes()))
		if(feedback)
			to_chat(H, span_warning("没有就绪的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/singularity
	invocations = list("万物皆向此处坠落！")
	name = "奇点箭"
	desc = "下一发命中或到达落点时收缩 · 7 格\n直击 125% 穿刺 · 定身 1.5 秒\n收缩 80% 钝伤 · 牵引 2 格 · 定身 0.5 秒\n就绪残影同步发射 · 预警 0.6 秒"
	fluff_desc = "直击继承弹药穿甲与简单生物倍率。残影威力 40%，编织期间 48%，对简单生物倍率最高 3 倍。落点周围两格收缩，穿甲 0，同一目标只受最强一次收缩。"
	button_icon_state = "singularity"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 12 SECONDS
	primary_resource_cost = 10
	strain = 14
	click_to_activate = FALSE
	bow_only = TRUE
	requires_echo = FALSE

/datum/action/cooldown/spell/chrono/warden/volley
	invocations = list("千弦齐鸣，万箭归一！")
	click_to_activate = TRUE
	name = "万箭归一"
	desc = "消耗全部参战残影 · 扇形五箭\n中央 100% · 内侧 60% · 外侧 40%\n穿刺 · 穿甲 0 · 瞄准预警 1 秒"
	fluff_desc = "携带远程武器和匹配弹药即可，无需手持。七格内就绪残影参战。基础威力上限 100，同一目标可被多箭命中。"
	button_icon_state = "volley"
	charge_time = 1.2 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	charge_swingdelay_type = SWINGDELAY_CANCEL
	cooldown_time = 28 SECONDS
	primary_resource_cost = 24
	strain = 24
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/volley/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!C.find_volley_weapon(H))
		if(feedback)
			to_chat(H, span_warning("需要携带远程武器和匹配的弹药。"))
		return FALSE
	var/turf/volley_turf = target ? get_turf(target) : null
	var/usable_echo = FALSE
	for(var/obj/structure/time_echo/E in C.ready_echoes(volley_turf, 7))
		if(!volley_turf || get_turf(E) != volley_turf)
			usable_echo = TRUE
			break
	if(!usable_echo)
		if(feedback)
			to_chat(H, span_warning("需要就绪的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/volley/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/power = C.echo_volley_power()
	if(!power)
		return FALSE
	var/turf/T = get_turf(target)
	if(!T)
		return FALSE
	var/list/participants = C.ready_echoes(T, 7)
	var/list/origins = list()
	for(var/obj/structure/time_echo/volley_echo in participants)
		var/turf/echo_turf = get_turf(volley_echo)
		if(echo_turf && echo_turf != T)
			origins[echo_turf] = volley_echo
	if(!length(origins))
		return FALSE
	var/obj/effect/time_field/F = new(T)
	F.color = "#FF5151"
	F.alpha = 215
	F.name = "万箭预警"
	QDEL_IN(F, 1 SECONDS)
	// 保留原残影及剩余耐久。脱离待命队列后，击碎它可中断该处齐射。
	for(var/turf/origin_turf in origins)
		var/obj/structure/time_echo/illusion = origins[origin_turf]
		QDEL_NULL(illusion.tether)
		C.echoes -= illusion
		C.echo_cooldowns -= illusion
		C.fields |= illusion
		illusion.name = "万箭残影"
		illusion.desc = "金色的身影正瞄准远处，击碎它即可阻止这道残影放箭。"
		illusion.dir = get_dir(origin_turf, T)
		illusion.alpha = 185
		illusion.color = "#FFE08A"
		animate(illusion, alpha = 255, time = 1 SECONDS)
		QDEL_IN(illusion, 15)
		time_fx(origin_turf, "pulse", 0, 10)
	C.update_presence_statuses()
	var/aim_zone = H.zone_selected
	var/list/sound_state = list(FALSE)
	for(var/turf/origin_turf in origins)
		var/dx = T.x - origin_turf.x
		var/dy = T.y - origin_turf.y
		if(!dx && !dy)
			dx = 1
		var/list/warned = list()
		for(var/ang in list(0, -15, 15, -30, 30))
			var/rx = dx * cos(ang) - dy * sin(ang)
			var/ry = dx * sin(ang) + dy * cos(ang)
			var/mag = sqrt(rx * rx + ry * ry)
			if(!mag)
				continue
			var/ex = clamp(origin_turf.x + round(rx / mag * 7), 1, world.maxx)
			var/ey = clamp(origin_turf.y + round(ry / mag * 7), 1, world.maxy)
			var/turf/end_turf = locate(ex, ey, origin_turf.z)
			if(!end_turf)
				continue
			for(var/turf/tile in getline(origin_turf, end_turf))
				if(!time_clear(origin_turf, tile, 7))
					break
				if(tile == origin_turf || (tile in warned))
					continue
				warned += tile
				time_fx(tile, "warning", 0, 10)
		addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, release_volley), origins[origin_turf], T, power, aim_zone, sound_state), 1 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/crosscut
	parent_type = /datum/action/cooldown/spell/chrono/warden/passive
	name = "交错斩击"
	desc = "近战命中时，附近所有就绪残影各追加 100% 近战威力。"
	button_icon_state = "cross"
	var/crosscut_enabled = TRUE

/datum/action/cooldown/spell/chrono/warden/crosscut/Grant(mob/grant_to)
	. = ..()
	if(!ishuman(grant_to))
		return
	var/mob/living/carbon/human/H = grant_to
	if(crosscut_enabled && !H.has_status_effect(/datum/status_effect/buff/chrono_crosscut))
		H.apply_status_effect(/datum/status_effect/buff/chrono_crosscut)

/datum/action/cooldown/spell/chrono/warden/crosscut/toggle_alt_mode(mob/user)
	if(user != owner || QDELETED(user))
		return FALSE
	var/mob/living/carbon/human/H = owner
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C)
		return FALSE
	crosscut_enabled = !crosscut_enabled
	C.sync_weapon_watch()
	var/state_text = crosscut_enabled ? "启用" : "关闭"
	to_chat(H, span_notice("[name]已[state_text]。"))
	build_all_button_icons()
	return TRUE

/datum/action/cooldown/spell/chrono/warden/latecut
	invocations = list("越过此刻，取其首级！")
	name = "闪烁灵刃"
	desc = "近战命中时消耗一道就绪残影突袭\n175% 近战威力 · 预警 1 秒\n单手半径 1 格 · 双手 2 格"
	button_icon_state = "delayed_blade"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 10 SECONDS
	primary_resource_cost = 9
	strain = 10
	click_to_activate = FALSE
	blade_only = TRUE

/datum/action/cooldown/spell/chrono/warden/latecut/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!length(C.ready_echoes()))
		if(feedback)
			to_chat(H, span_warning("没有就绪的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/blades
	invocations = list("尚未落下的千刃，斩！")
	name = "千刃回响"
	desc = "战斗姿态 · 消耗全部就绪残影\n三连击 60% / 100% / 150% 近战威力\n预警 1.2 秒 · 间隔 0.5 秒"
	fluff_desc = "每道残影以自身为中心横扫。单手半径 1 格，双手 2 格。"
	button_icon_state = "blades"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	charge_swingdelay_type = SWINGDELAY_CANCEL
	cooldown_time = 25 SECONDS
	primary_resource_cost = 22
	strain = 22
	click_to_activate = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/blades/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!chrono_melee_weapon(H.get_active_held_item()))
		if(feedback)
			to_chat(H, span_warning("需要手持近战武器。"))
		return FALSE
	if(!H.used_intent)
		if(feedback)
			to_chat(H, span_warning("需要进入战斗姿态。"))
		return FALSE
	if(!length(C.ready_echoes()))
		if(feedback)
			to_chat(H, span_warning("没有就绪的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/blades/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/obj/item/weapon = H.get_active_held_item()
	if(!chrono_melee_weapon(weapon) || !length(C.echoes) || !H.used_intent)
		return FALSE
	var/power = C.warden_melee_power(H, weapon)
	if(power <= 0)
		return FALSE
	var/list/participants = C.ready_echoes()
	if(!length(participants))
		return FALSE
	var/radius = weapon.wielded ? 2 : 1
	var/zone = check_zone(H.zone_selected)
	var/list/sound_state = list(FALSE, FALSE)
	var/turf/warning_turf
	var/datum/z121_fight_wave/chrono/wave = new(H, 12, "千刃回响")
	wave.z121_spell_hits = list(world.time + 12, world.time + 17, world.time + 22)
	wave.z121_hold_until = world.time + 22
	for(var/obj/structure/time_echo/E in participants)
		var/turf/ET = get_turf(E)
		if(!ET)
			continue
		if(!warning_turf)
			warning_turf = ET
		QDEL_NULL(E.tether)
		C.echoes -= E
		C.echo_cooldowns -= E
		QDEL_IN(E, 25)
		time_fx(ET, "danger", radius, 12, wave)
		E.visible_message(span_danger("[H]的千刃回响即将在残影周围[radius]格爆发！"))
		H.log_message("千刃回响在坐标 [ET.x], [ET.y], [ET.z] 周围 [radius] 格爆发", LOG_ATTACK)
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, power * 0.60, radius, H, zone, "千刃回响", E, 1, sound_state), 12)
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, power * 1.00, radius, H, zone, "千刃回响", E, 2, sound_state), 17)
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, power * 1.50, radius, H, zone, "千刃回响", E, 3, sound_state, weapon), 22)
	if(warning_turf)
		playsound(warning_turf, 'sound/magic/charged.ogg', 50, TRUE)
	C.update_presence_statuses()
	return TRUE

/datum/action/cooldown/spell/chrono/warden/blades/proc/echo_sweep(datum/component/chronomancy/C, turf/ET, damage, radius, mob/living/carbon/human/H, zone, effect_name, obj/structure/time_echo/E, stage, list/sound_state, obj/item/initial_blade = null)
	if(!QDELETED(E) && !QDELETED(C) && !QDELETED(ET) && !QDELETED(H) && H.stat != DEAD && H.z == ET.z)
		if(stage == 1 && sound_state && !sound_state[1])
			sound_state[1] = TRUE
			playsound(ET, 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)
		if(stage == 3 && sound_state && !sound_state[2])
			sound_state[2] = TRUE
			playsound(ET, 'sound/magic/blade_burst.ogg', 48, TRUE)
		var/obj/item/blade = H.get_active_held_item()
		var/bonus = stage == 3 && blade == initial_blade && chrono_equipped(blade, /obj/item/rogueweapon/greatsword/terminus) && blade.wielded
		C.sweep(ET, round(damage * C.weave_mult()), radius, null, H, effect_name, zone, penetration = bonus ? 3 : 0)
	if(stage == 3 && !QDELETED(E))
		qdel(E)

/datum/action/cooldown/spell/chrono/warden/hound
	invocations = list("循着时流，来到我身边！")
	name = "猎犬具现"
	desc = "消耗最早残影 · 召唤猎犬 28 秒\n生命 100 · 上限 2 只 · 每 2 秒撕咬\n到期返还 12 秒残影，阵亡返还 8 秒"
	fluff_desc = "撕咬 22–28 凿伤，可闪避或格挡。攻击指定猎物每 3 秒最多缩减一道残影冷却 1 秒。参与针型聚焦，编织期间攻速翻倍。"
	button_icon_state = "hound"
	charge_time = 1.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 12 SECONDS
	primary_resource_cost = 18
	strain = 12
	click_to_activate = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/hound/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(length(C.dogs) >= 2)
		if(feedback)
			to_chat(H, span_warning("时空猎犬最多同时存在两只。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/hound/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!length(C.echoes) || length(C.dogs) >= 2)
		return FALSE
	var/obj/structure/time_echo/E = C.echoes[1]
	var/mob/living/simple_animal/time_hound/D = new(get_turf(E))
	D.pack = C
	time_fx(D, "pulse")
	playsound(get_turf(D), 'sound/vo/mobs/vw/dgrowl.ogg', 35, TRUE)
	C.track(C.dogs, D)
	C.take_echo(E)
	addtimer(CALLBACK(D, TYPE_PROC_REF(/mob/living/simple_animal/time_hound, expire)), 28 SECONDS)
	return TRUE

/datum/action/cooldown/chrono_hunt_command
	name = "猎犬指令"
	desc = "中键点选 7 格内的生物指定猎物，点自己或当前猎物召回。战斗姿态受袭时优先反击。冷却 2 秒。"
	button_icon = 'modular_z121/spells/chronomancy/chronomancy.dmi'
	button_icon_state = "command"
	check_flags = AB_CHECK_CONSCIOUS
	click_to_activate = TRUE
	retrigger_after_cooldown = FALSE
	cooldown_time = 2 SECONDS

/datum/action/cooldown/chrono_hunt_command/InterceptClickOn(mob/living/clicker, list/modifiers, atom/aim)
	if(istext(modifiers))
		modifiers = params2list(modifiers)
	if(clicker != owner || !modifiers)
		return FALSE
	if(!modifiers[BUTTON_CHANGED] && modifiers[MIDDLE_CLICK] && !modifiers[LEFT_CLICK] && !modifiers[RIGHT_CLICK])
		modifiers[BUTTON_CHANGED] = MIDDLE_CLICK
	if(modifiers[BUTTON_CHANGED] != MIDDLE_CLICK)
		return FALSE
	..(clicker, modifiers, aim)
	return TRUE

/datum/action/cooldown/chrono_hunt_command/Activate(atom/aim)
	var/mob/living/carbon/human/H = owner
	if(!istype(H) || !isturf(H.loc) || !IsAvailable())
		return FALSE
	var/datum/component/chronomancy/C = H.GetComponent(/datum/component/chronomancy)
	if(!C?.hound_path || !length(C.dogs))
		to_chat(H, span_warning("需要至少一只时空猎犬。"))
		return FALSE
	var/mob/living/prey = aim
	if(!istype(prey) || QDELETED(prey) || prey.stat == DEAD || (prey in C.dogs))
		to_chat(H, span_warning("请选择存活的猎物或自己。"))
		return FALSE
	if(prey != H && (!isturf(prey.loc) || !time_clear(H, get_turf(prey), 7)))
		to_chat(H, span_warning("目标须在七格内，且没有遮挡。"))
		return FALSE
	StartCooldown()
	if(prey == H || prey == C.prey || prey == C.auto_prey)
		C.recall_hounds(H)
	else
		C.prey = prey
		C.auto_prey = null
		C.recalled_attacker = null
		C.auto_recall_until = 0
		time_fx(prey, "pulse")
		to_chat(H, span_notice("猎犬已锁定目标：[prey]。"))
	for(var/mob/living/simple_animal/time_hound/D in C.dogs)
		if(!QDELETED(D) && get_turf(D))
			playsound(D, 'sound/vo/mobs/vw/bark (1).ogg', 25, TRUE)
			break
	return TRUE

/datum/component/chronomancy/proc/recall_hounds(mob/living/carbon/human/H)
	if(auto_prey)
		recalled_attacker = auto_prey
		auto_recall_until = world.time + 10 SECONDS
	auto_prey = null
	prey = null
	for(var/mob/living/simple_animal/time_hound/D in dogs)
		D.next_bite = 0
		D.next_move_at = 0
	if(H)
		to_chat(H, span_notice("时空猎犬已召回。"))

/datum/action/cooldown/spell/chrono/warden/summon
	invocations = list("未曾倒下的我，回应征召！")
	name = "守卫之召"
	desc = "在两侧召唤两道残影。超过三道时替换最早的一道。"
	button_icon_state = "summon"
	charge_time = 0.8 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 24 SECONDS
	primary_resource_cost = 15
	strain = 32
	click_to_activate = FALSE
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/summon/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/made = C.summon_echo_sides(H)
	if(!made)
		return FALSE
	playsound(get_turf(H), 'sound/magic/blink.ogg', 52, TRUE)
	to_chat(H, span_notice("左右两侧的时空残影已就位。"))
	return TRUE

/datum/action/cooldown/spell/chrono/warden/guard
	invocations = list("让另一条命运承受此击！")
	name = "并行守护"
	desc = "自己或同伴 · 5 格内 · 消耗一道残影\n持续 6 秒 · 分担下一次伤害的 50% · 上限 35"
	fluff_desc = "与护体灵符和延迟伤害互斥。施法者为目标消耗一道残影。"
	button_icon_state = "guard"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 20 SECONDS
	primary_resource_cost = 12
	strain = 12
	click_to_activate = TRUE
	self_cast_possible = TRUE
	cast_range = 5
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/guard/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!target)
		return TRUE
	if(!ishuman(target))
		if(feedback)
			to_chat(H, span_warning("请选中自己或一名活着的同伴。"))
		return FALSE
	var/mob/living/carbon/human/recipient = target
	if(recipient.stat == DEAD)
		if(feedback)
			to_chat(H, span_warning("请选中自己或一名活着的同伴。"))
		return FALSE
	if(recipient.z121_fulu_ward)
		if(feedback)
			to_chat(H, span_warning("[recipient]已有护盾或延迟效果生效中。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/guard/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!precast_requirements(H, C, TRUE, target) || !target || !ishuman(target))
		return FALSE
	var/mob/living/carbon/human/recipient = target
	if(!length(C.echoes) || recipient.z121_fulu_ward)
		return FALSE
	var/datum/status_effect/S = recipient.apply_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard)
	if(!S)
		return FALSE
	C.take_echo(C.echoes[1])
	playsound(get_turf(recipient), 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	if(recipient != H)
		to_chat(recipient, span_notice("[H]用一道时间残影为你分担下一次伤害。"))
	return TRUE

/datum/action/cooldown/spell/chrono/warden/tether
	invocations = list("以此为锚，休想远离！")
	click_to_activate = TRUE
	name = "空间系绳"
	desc = "以残影为锚 · 持续 12 秒 · 1 秒后生效\n超过 3 格，每秒 3 × 距离凿伤\n上限 30 · 穿甲 2 · 不消耗残影"
	fluff_desc = "锚点仍能攻击。残影被消耗或消散时系绳同时消失。"
	button_icon_state = "tether"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 15 SECONDS
	cast_range = 7
	primary_resource_cost = 12
	strain = 12
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/tether/proc/find_nearest_echo(datum/component/chronomancy/C, mob/living/target)
	var/turf/T = get_turf(target)
	if(!T)
		return null
	var/obj/structure/time_echo/best
	var/best_dist = 999
	for(var/obj/structure/time_echo/E in C.echoes)
		if(QDELETED(E) || !E.loc || !QDELETED(E.tether))
			continue
		var/d = get_dist(E, target)
		if(d > 7)
			continue
		if(!time_clear(E, T, 7))
			continue
		if(d < best_dist)
			best = E
			best_dist = d
	return best

/datum/action/cooldown/spell/chrono/warden/tether/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!target)
		return TRUE
	if(!isliving(target) || target == H)
		if(feedback)
			to_chat(H, span_warning("空间系绳需要选择其他生物作为目标。"))
		return FALSE
	if(chrono_attuned(H, target))
		if(feedback)
			to_chat(H, span_warning("无法束缚与你同调的人。"))
		return FALSE
	var/obj/structure/time_echo/E = find_nearest_echo(C, target)
	if(!E)
		if(feedback)
			to_chat(H, span_warning("目标七格内没有可见的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/tether/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!isliving(target) || target == H || chrono_attuned(H, target))
		return FALSE
	var/obj/structure/time_echo/E = find_nearest_echo(C, target)
	if(!E)
		return FALSE
	var/turf/ET = get_turf(E)
	if(!ET)
		return FALSE
	E.tether = C.field(ET, link = target)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/mine
	invocations = list("在此埋下破碎的距离！")
	name = "空间地雷"
	desc = "在自己或残影脚下布置五枚排斥地雷。"
	button_icon_state = "mine"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 20 SECONDS
	primary_resource_cost = 12
	strain = 12
	click_to_activate = TRUE
	self_cast_possible = TRUE
	cast_range = 7
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/mine/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	var/turf/T = get_turf(target)
	if(T == get_turf(H))
		return C.lay_mines(T)
	for(var/obj/structure/time_echo/E in C.echoes)
		if(E.loc == T)
			return C.lay_mines(T)
	to_chat(H, span_warning("只能在自己或残影脚下布雷。"))
	return FALSE

// ---------- 时空猎犬 ----------

/mob/living/simple_animal/time_hound
	name = "时空猎犬"
	desc = "这头猎犬的轮廓在几道影子之间摇曳。它听从守卫的猎犬指令，追击指定的猎物，或回到守卫身边。"
	icon = 'icons/roguetown/mob/monster/vol.dmi'
	icon_state = "vv"
	icon_living = "vv"
	icon_dead = "vvd"
	alpha = 165
	color = "#85DEFF"
	can_have_ai = FALSE
	AIStatus = AI_OFF
	wander = FALSE
	base_intents = list(/datum/intent/simple/bite/chrono_hound)
	maxHealth = 100
	health = 100
	del_on_death = TRUE
	var/datum/component/chronomancy/pack
	var/next_bite = 0
	var/next_needle = 0
	var/next_pack_refresh = 0
	var/empowered = FALSE
	var/returned = FALSE
	var/first_bite = TRUE
	var/next_move_at = 0
	var/move_cycle = 0

/mob/living/simple_animal/time_hound/proc/needle_ready(turf/T)
	return !stat && T && world.time >= next_needle && time_clear(src, T, 7)

/mob/living/simple_animal/time_hound/proc/needle_bite(mob/living/H, turf/T, power, zone, list/sounds)
	if(QDELETED(pack) || stat || QDELETED(H) || H.stat == DEAD || H.z != T.z)
		return
	if(!sounds[3])
		sounds[3] = TRUE
		playsound(T, 'sound/vo/mobs/vw/dgrowl.ogg', 42, TRUE)
	time_fx(T, "hit", 1, 3)
	for(var/mob/living/L in view(1, T))
		if(L == H || (L in pack.dogs) || L.stat == DEAD || !time_clear(T, get_turf(L), 1))
			continue
		time_hit(H, L, power, "stab", 0, src, BCLASS_BITE, H, "针型聚焦·撕咬", zone)

/mob/living/simple_animal/time_hound/proc/commanded_bite(mob/living/carbon/human/H, mob/living/L)
	if(QDELETED(src) || stat == DEAD || QDELETED(pack) || QDELETED(H) || H.stat == DEAD)
		return FALSE
	if(QDELETED(L) || !isliving(L) || L == H || L.stat == DEAD || (L in pack.dogs) || chrono_attuned(H, L))
		return FALSE
	if(!Adjacent(L))
		return FALSE
	next_bite = max(next_bite, world.time + (empowered ? 1 SECONDS : 2 SECONDS))
	if(src.loc != L.loc)
		src.do_attack_animation_simple(L, ATTACK_EFFECT_BITE)
	playsound(get_turf(src), pick('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg'), 55, TRUE)
	new /obj/effect/temp_visual/spell_impact(get_turf(L), "#85DEFF", SPELL_IMPACT_LOW)
	var/bit = time_hit(H, L, round(rand(22, 28) * pack.weave_mult(FALSE)), "stab", 0, src, BCLASS_BITE, src, "撕咬")
	if(bit && first_bite && !QDELETED(L))
		L.stamina_add(12)
		first_bite = FALSE
	return bit

/mob/living/simple_animal/time_hound/proc/sync_weave()
	var/active = pack.weaving > world.time
	if(active == empowered)
		return
	empowered = active
	if(active)
		icon = 'modular_z121/spells/chronomancy/hunt_outfits.dmi'
		icon_state = "hound"
		color = null
		alpha = 245
		next_bite = min(next_bite, world.time + 1 SECONDS)
		next_needle = min(next_needle, world.time + CHRONO_WEAVE_COOLDOWN)
	else
		icon = initial(icon)
		icon_state = initial(icon_state)
		color = initial(color)
		alpha = initial(alpha)
	time_fx(src, "pulse")

/mob/living/simple_animal/time_hound/proc/return_echo(lifetime)
	if(returned || QDELETED(pack) || pack.clearing)
		return
	returned = TRUE
	var/mob/living/carbon/human/H = pack.parent
	if(QDELETED(H) || H.stat == DEAD || H.z != z || get_dist(H, src) > 7)
		return
	var/turf/T = get_turf(src)
	if(!pack.valid_echo_turf(T))
		T = pack.find_echo_turf(H, get_dir(H, src), list())
	var/obj/structure/time_echo/E = pack.spawn_echo(T, H, lifetime)
	if(E)
		E.chrono_hound_echo = TRUE

/mob/living/simple_animal/time_hound/death(gibbed)
	if(stat != DEAD)
		return_echo(8 SECONDS)
	return ..()

/mob/living/simple_animal/time_hound/proc/expire()
	if(stat != DEAD)
		return_echo(12 SECONDS)
	qdel(src)

/mob/living/simple_animal/time_hound/Initialize(mapload)
	. = ..()
	used_intent = a_intent
	START_PROCESSING(SSfastprocess, src)

/mob/living/simple_animal/time_hound/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/mob/living/simple_animal/time_hound/process()
	if(!QDELETED(pack) && !stat)
		sync_weave()
	if(world.time < next_move_at)
		return TRUE
	next_move_at = world.time + 2
	move_cycle = (move_cycle % 4) + 1
	if(move_cycle == 4)
		return TRUE
	if(QDELETED(src) || stat)
		return TRUE
	if(QDELETED(pack))
		qdel(src)
		return TRUE
	var/mob/living/carbon/human/H = pack.parent
	if(QDELETED(H) || H.stat == DEAD || H.z != z || get_dist(src, H) > 7)
		qdel(src)
		return TRUE
	var/mob/living/L = pack.auto_prey
	if(L && (!H.cmode || QDELETED(L) || L.stat == DEAD || L.z != z || get_dist(H, L) > 7 || L == H || (L in pack.dogs)))
		if(pack.auto_prey == L)
			pack.auto_prey = null
		L = null
	if(!L)
		L = pack.prey
		if(L && (QDELETED(L) || L.stat == DEAD || L.z != z || get_dist(H, L) > 7 || L == H || (L in pack.dogs)))
			if(pack.prey == L)
				pack.prey = null
			L = null
	if(!L)
		L = H
	if(!Adjacent(L))
		var/list/path = get_path_to(src, get_turf(L), TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 10, 60, 1)
		if(QDELETED(src) || QDELETED(L))
			return TRUE
		if(length(path) >= 2)
			step(src, get_dir(src, path[2]))
		else
			step(src, get_dir(src, L))
	else if(L != H && world.time >= next_bite)
		next_bite = world.time + (empowered ? 1 SECONDS : 2 SECONDS)
		if(src.loc != L.loc)
			src.do_attack_animation_simple(L, ATTACK_EFFECT_BITE)
		playsound(get_turf(src), pick('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg'), 55, TRUE)
		new /obj/effect/temp_visual/spell_impact(get_turf(L), "#85DEFF", SPELL_IMPACT_LOW)
		var/bit = time_hit(H, L, round(rand(22, 28) * pack.weave_mult(FALSE)), "stab", 0, src, BCLASS_BITE, src, "撕咬")
		if(bit && L == pack.prey && world.time >= next_pack_refresh)
			var/obj/structure/time_echo/best
			var/latest = world.time
			for(var/obj/structure/time_echo/E in pack.echoes)
				if(pack.echo_cooldowns[E] > latest)
					best = E
					latest = pack.echo_cooldowns[E]
			if(best)
				pack.echo_cooldowns[best] -= 1 SECONDS
				next_pack_refresh = world.time + 3 SECONDS
				pack.refresh_echo_brightness()
		if(bit && first_bite && !QDELETED(L))
			L.stamina_add(12)
			first_bite = FALSE
	return TRUE

// ---------- 远望长弓 ----------

/datum/component/chronomancy
	var/next_farsight_shot = 0

/datum/component/chronomancy/proc/expedite_echo_cooldowns(amount = 1 SECONDS)
	if(QDELETED(src) || clearing)
		return FALSE
	var/changed = FALSE
	var/list/timed = list()
	for(var/obj/structure/time_echo/E in echoes)
		if(QDELETED(E))
			continue
		var/ready_at = echo_cooldowns[E] || 0
		if(ready_at <= world.time)
			continue
		var/new_ready = max(world.time, ready_at - amount)
		if(new_ready >= ready_at)
			continue
		echo_cooldowns[E] = new_ready
		changed = TRUE
		if(new_ready > world.time)
			timed += E
	if(!changed)
		return FALSE
	refresh_echo_brightness()
	for(var/obj/structure/time_echo/E in timed)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/component/chronomancy, refresh_echo_brightness)), echo_cooldowns[E] - world.time)
	return TRUE

/datum/farsight_shot_tracker
	var/obj/projectile/expected_shot
	var/mob/living/firer
	var/fired = FALSE

/datum/farsight_shot_tracker/New(obj/projectile/expected_shot, mob/living/firer)
	src.expected_shot = expected_shot
	src.firer = firer

/datum/farsight_shot_tracker/proc/on_before_fire(obj/item/source, obj/projectile/P, atom/original_target)
	SIGNAL_HANDLER
	if(fired || !P || P.firer != firer)
		return
	if(expected_shot && P != expected_shot)
		return
	fired = TRUE

/obj/item/gun/ballistic/revolver/grenadelauncher/bow/longbow/farsight/process_fire(atom/target, mob/living/user, message = TRUE, params = null, zone_override = "", bonus_spread = 0)
	var/mob/living/carbon/human/H
	if(ishuman(user))
		H = user
	var/datum/component/chronomancy/C
	var/datum/farsight_shot_tracker/tracker
	var/obj/item/ammo_casing/loaded_arrow
	if(H && !QDELETED(H) && !QDELETED(src) && !obj_broken && H.is_holding(src))
		C = H.GetComponent(/datum/component/chronomancy)
		if(C && !QDELETED(C) && !C.mage && !C.clearing && C.parent == H && world.time >= C.next_farsight_shot)
			var/draw_progress = H.client ? clamp(H.client.chargedprog, 0, 100) : 100
			var/full_draw = draw_progress >= 100
			var/was_primed_bow = C.primed_bow
			var/was_primed = !isnull(C.primed)
			if(full_draw && !was_primed_bow && !was_primed && chrono_homing_arrow(chambered))
				loaded_arrow = chambered
				tracker = new /datum/farsight_shot_tracker(loaded_arrow.BB, H)
				tracker.RegisterSignal(src, COMSIG_PROJECTILE_BEFORE_FIRE, TYPE_PROC_REF(/datum/farsight_shot_tracker, on_before_fire))
	. = ..()
	if(tracker)
		if(!QDELETED(src))
			tracker.UnregisterSignal(src, COMSIG_PROJECTILE_BEFORE_FIRE)
		var/tracker_fired = tracker.fired
		tracker.expected_shot = null
		tracker.firer = null
		qdel(tracker)
		if(. && tracker_fired && chambered != loaded_arrow && !QDELETED(C) && !QDELETED(H))
			if(C.expedite_echo_cooldowns(1 SECONDS))
				C.next_farsight_shot = world.time + 3 SECONDS
	return .
