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
	if(requires_echo && !length(C.echoes))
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
	to_chat(H, span_notice("[name]已准备。八秒内用[item]正常攻击。"))
	return TRUE

// ---------- 残影与组件辅助 ----------

/datum/component/chronomancy/proc/take_echo(obj/effect/time_echo/E)
	if(QDELETED(E))
		return
	echoes -= E
	echo_cooldowns -= E
	qdel(E)
	update_presence_statuses()

/datum/component/chronomancy/proc/valid_echo_turf(turf/T)
	if(!T || !isopenturf(T) || T.density)
		return FALSE
	for(var/obj/effect/time_echo/E in echoes)
		if(!QDELETED(E) && E.loc == T)
			return FALSE
	return TRUE

/datum/component/chronomancy/proc/spawn_echo(turf/T, mob/living/carbon/human/H)
	if(!T || !H || !valid_echo_turf(T))
		return null
	if(length(echoes) >= CHRONO_ECHO_MAX)
		take_echo(echoes[1])
	var/obj/effect/time_echo/E = new(T)
	E.owner = H
	E.appearance = H.appearance
	E.name = initial(E.name)
	E.alpha = 180
	E.color = "#74DBFF"
	E.mouse_opacity = MOUSE_OPACITY_ICON
	time_fx(E, "pulse")
	track(echoes, E)
	QDEL_IN(E, CHRONO_ECHO_LIFETIME)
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
		if(spawn_echo(T, H))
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

/datum/component/chronomancy/proc/find_held_ranged(mob/living/carbon/human/H)
	if(!H)
		return null
	var/obj/item/active = H.get_active_held_item()
	if(chrono_ranged_weapon(active))
		return active
	var/obj/item/inactive = H.get_inactive_held_item()
	if(chrono_ranged_weapon(inactive))
		return inactive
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
	var/obj/item/gun/ballistic/B = find_held_ranged(H)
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

/datum/component/chronomancy/proc/weave_mult()
	return weaving > world.time ? CHRONO_WEAVE_MULT : 1

/datum/component/chronomancy/proc/echo_attack_cooldown()
	return weaving > world.time ? CHRONO_WEAVE_COOLDOWN : CHRONO_ECHO_COOLDOWN

/datum/component/chronomancy/proc/echo_attack_ready(obj/effect/time_echo/E)
	if(!E || QDELETED(E) || !(E in echoes))
		return FALSE
	return world.time >= (echo_cooldowns[E] || 0)

/datum/component/chronomancy/proc/ready_echoes(turf/target_turf = null, reach = 7, list/skip = null)
	var/list/result = list()
	for(var/obj/effect/time_echo/E in echoes)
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
	var/obj/effect/time_echo/best
	var/best_dist = 999
	for(var/obj/effect/time_echo/E in echoes)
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
	for(var/obj/effect/time_echo/E in echoes)
		E.alpha = echo_attack_ready(E) ? 180 : 60

/datum/component/chronomancy/proc/mark_echo_attack(obj/effect/time_echo/E)
	if(!E || QDELETED(E))
		return
	var/cooldown = echo_attack_cooldown()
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
		UnregisterSignal(bound, list(COMSIG_PROJECTILE_BEFORE_FIRE, COMSIG_PROJECTILE_ON_HIT, COMSIG_ITEM_ATTACK_SUCCESS))
	bound = null
	primed = null
	primed_bow = FALSE
	remaining = 0
	awaiting_impact = FALSE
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
	awaiting_impact = FALSE
	if(bow)
		RegisterSignal(item, COMSIG_PROJECTILE_BEFORE_FIRE, PROC_REF(shoot), override = TRUE)
	else
		sync_weapon_watch()
	var/mob/living/carbon/human/H = parent
	if(H && !QDELETED(H))
		var/datum/status_effect/buff/chrono_primed/S = H.apply_status_effect(/datum/status_effect/buff/chrono_primed)
		if(S?.linked_alert)
			S.linked_alert.name = "[skill.name]（准备）"
			S.linked_alert.desc = "八秒内以[bow ? "远程武器" : "近战武器"]命中敌人，触发[skill.name]。"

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
		UnregisterSignal(source, COMSIG_PROJECTILE_BEFORE_FIRE)
		RegisterSignal(source, COMSIG_PROJECTILE_ON_HIT, PROC_REF(impact), override = TRUE)
		prime_until = world.time + 5 SECONDS
		awaiting_impact = TRUE
		var/echo_mult = CHRONO_ECHO_SHOT_MULT * weave_mult()
		var/echo_power = round(power * echo_mult)
		var/obj/effect/time_echo/singularity_sound_echo
		if(echo_power > 0 && aim_turf)
			for(var/obj/effect/time_echo/A in ready_echoes(aim_turf, 7))
				if(time_fire(H, A, aim, echo_power, kind = "piercing", pen = 0, singularity_mult = echo_mult, effect_name = "奇点箭"))
					mark_echo_attack(A)
					if(!singularity_sound_echo)
						singularity_sound_echo = A
		if(singularity_sound_echo)
			playsound(get_turf(singularity_sound_echo), 'sound/combat/Ranged/flatbow-shot-01.ogg', 55, TRUE)
		return
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/needle))
		var/body_ray = time_ray(H, H, aim, list(power, round(power * 0.8), round(power * 0.6)), TRUE, arrow_mult = arrow.npc_simple_damage_mult)
		var/echo_ray = FALSE
		var/turf/echo_ray_turf
		if(aim_turf)
			for(var/obj/effect/time_echo/E in ready_echoes(aim_turf, 7))
				if(time_ray(H, E, aim, list(round(power * 0.6), round(power * 0.45), round(power * 0.3)), TRUE, arrow_mult = arrow.npc_simple_damage_mult))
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
		arrow.damage = 0
		arrow.nodamage = TRUE
		arrow.ammo_type = null
		arrow.fired_from = null
		arrow.range = 0
		arrow.invisibility = 101
		arrow.pass_flags |= PASSMOB
	else if(istype(primed, /datum/action/cooldown/spell/chrono/warden/repeat))
		var/obj/effect/time_echo/repeat_sound_echo
		if(aim_turf)
			for(var/obj/effect/time_echo/E in ready_echoes(aim_turf, 7))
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
			for(var/obj/effect/time_echo/used in repeat_participants.Copy())
				if(used in echoes)
					take_echo(used)
			repeat_participants.Cut()
		disarm()

/datum/component/chronomancy/proc/impact(obj/item/source, mob/living/H, atom/hit)
	SIGNAL_HANDLER
	if(H != parent || !primed || !istype(primed, /datum/action/cooldown/spell/chrono/warden/singularity) || world.time > prime_until)
		return
	var/turf/T = get_turf(hit)
	if(T && T.z == H.z && get_dist(T, H) <= 7)
		if(!time_singularity_pulse(H, T, 1))
			to_chat(H, span_warning("落点附近没有可牵引的目标。"))
	disarm()

/datum/component/chronomancy/proc/strike(obj/item/source, mob/living/victim, mob/living/carbon/human/H)
	if(H != parent || !victim || victim == H || !primed || world.time >= prime_until)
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
		var/list/needle_echoes = victim_turf ? ready_echoes(victim_turf, 7) : list()
		var/total_echoes = length(echoes)
		var/ready_count = length(needle_echoes)
		var/unready_count = max(0, total_echoes - ready_count)
		var/participant_count = ready_count + 1
		var/list/hit_sound_state = list(FALSE, FALSE)
		var/turf/cue_turf
		if(body_turf)
			time_fx(body_turf, "danger", 1, 4)
			cue_turf = body_turf
		if(victim_turf && ready_count)
			time_fx(victim_turf, "danger", 1, 4)
			cue_turf = victim_turf
		var/status_text = ready_count ? "本体与 [ready_count] 道残影参与（[unready_count] 道残影未就绪）" : "仅本体出手，没有就绪残影（[unready_count] 道未就绪）"
		H.visible_message(span_danger("[H]的针型聚焦蓄势待发：[status_text]！"), span_notice("针型聚焦：[status_text]。"))
		H.log_message("针型聚焦命中[victim]：本体参与，残影就绪 [ready_count]/[total_echoes]，未就绪 [unready_count]", LOG_ATTACK)
		log_game("[H]的针型聚焦触发：目标 [victim]，参与 [participant_count]（本体+[ready_count]残影），残影就绪 [ready_count]/[total_echoes]，未就绪 [unready_count]。")
		if(body_turf)
			addtimer(CALLBACK(src, PROC_REF(sweep), body_turf, round(power * 0.85), 1, null, H, "针型聚焦", aim_zone, hit_sound_state), 4)
		if(victim_turf && ready_count)
			for(var/obj/effect/time_echo/E in needle_echoes)
				var/turf/ET = get_turf(E)
				if(ET)
					time_fx(ET, "pulse", 0, 4)
					if(ET.z == victim_turf.z)
						E.Beam(victim_turf, time = 3)
				mark_echo_attack(E)
				addtimer(CALLBACK(src, PROC_REF(needle_echo_sweep), E, victim_turf, round(power * 0.65), H, aim_zone, hit_sound_state), 4)
		if(cue_turf)
			playsound(cue_turf, 'sound/items/stonestone.ogg', 40, TRUE)
		disarm()
		return TRUE
	if(istype(primed, /datum/action/cooldown/spell/chrono/warden/latecut))
		var/obj/effect/time_echo/E
		for(var/obj/effect/time_echo/ready in ready_echoes())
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
		var/blink_power = round(power * 1.75)
		echoes -= E
		echo_cooldowns -= E
		update_presence_statuses()
		E.forceMove(target_turf)
		time_fx(target_turf, "danger", radius, 10)
		playsound(target_turf, 'sound/magic/charged.ogg', 50, TRUE)
		H.visible_message(span_danger("[H]的残影闪现到目标处，即将斩出闪烁灵刃！"), span_notice("我的残影闪现到目标处，即将斩出闪烁灵刃！"))
		var/aim_zone = check_zone(H.zone_selected)
		addtimer(CALLBACK(src, PROC_REF(blink_cut), E, target_turf, blink_power, radius, H, aim_zone), 1 SECONDS)
		disarm()
		return TRUE
	disarm()
	return TRUE

/datum/component/chronomancy/proc/needle_echo_sweep(obj/effect/time_echo/E, turf/T, amount, mob/living/carbon/human/H, aim_zone, list/hit_sound_state)
	if(QDELETED(src) || QDELETED(T) || QDELETED(H))
		return
	if(H.stat == DEAD || H.z != T.z)
		return
	if(!QDELETED(E))
		var/turf/ET = get_turf(E)
		if(ET)
			time_fx(ET, "hit", 0, 3)
			if(ET.z == T.z)
				E.Beam(T, time = 3)
	if(hit_sound_state && !hit_sound_state[2])
		hit_sound_state[2] = TRUE
		time_fx(T, "hit", 1, 3)
	sweep(T, amount, 1, null, H, "残影·针型聚焦", aim_zone, hit_sound_state, FALSE)


/datum/component/chronomancy/proc/blink_cut(obj/effect/time_echo/E, turf/T, power, radius, mob/living/carbon/human/H, aim_zone = null)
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
	for(var/mob/living/L in view(radius, T))
		if(L == H || L.stat == DEAD)
			continue
		var/turf/lturf = get_turf(L)
		if(!lturf || get_dist(T, lturf) > radius || !time_clear(T, lturf, radius))
			continue
		time_hit(H, L, round(power * blink_mult), "slash", 0, E, effect_name = "闪烁灵刃", aim_zone = aim_zone)
	qdel(E)

/datum/component/chronomancy/proc/sweep(turf/T, amount, radius = 1, list/skip = null, mob/living/H = null, effect_name = "针型聚焦", aim_zone = null, list/hit_sound_state = null, show_fx = TRUE)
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
		if(L == H || L.stat == DEAD)
			continue
		if(skip && (L in skip))
			continue
		var/turf/lturf = get_turf(L)
		if(!lturf || get_dist(T, lturf) > radius || !time_clear(T, lturf, radius))
			continue
		time_hit(H, L, amount, "slash", 0, T, effect_name = effect_name, aim_zone = aim_zone)

// ---------- 被动残影攻击与武器监听 ----------

// 使用发射时的目标和伤害。落空、贯穿或被盾挡都不会再追加一发。
/datum/component/chronomancy/proc/echo_shot(mob/living/carbon/human/H, atom/aim, base_power, aim_zone = null, list/used_echoes = null)
	var/power = round(base_power * CHRONO_ECHO_SHOT_MULT * weave_mult())
	if(power <= 0 || !length(echoes) || QDELETED(aim))
		return
	var/obj/effect/time_echo/E = nearest_ready_echo(aim, 7, used_echoes, min_reach = 1)
	if(E && time_fire(H, E, aim, power, kind = "piercing", pen = 0, effect_name = "螺旋射击", aim_zone = aim_zone))
		playsound(get_turf(E), 'sound/combat/Ranged/flatbow-shot-01.ogg', 55, TRUE)
		mark_echo_attack(E)
		if(used_echoes)
			used_echoes += E

/datum/component/chronomancy/proc/passive_echo_attack(mob/living/carbon/human/H, mob/living/victim, ranged_hit, obj/item/weapon, list/used_echoes = null, list/attack_sound = null)
	if(passive_mode == CHRONO_PASSIVE_NONE || !length(echoes) || QDELETED(victim) || victim.stat == DEAD)
		return
	var/weave_bonus = weave_mult()
	if(passive_mode == CHRONO_PASSIVE_SHOT)
		echo_shot(H, victim, 40 * 1.3, H.zone_selected, used_echoes)
	else if(passive_mode == CHRONO_PASSIVE_SLASH)
		var/obj/item/melee = (!ranged_hit && chrono_melee_weapon(weapon)) ? weapon : find_echo_weapon(H)
		var/base_power = melee ? warden_melee_power(H, melee) : H.get_punch_dmg()
		var/slash_power = round(base_power * CHRONO_ECHO_SLASH_MULT * weave_bonus)
		if(slash_power <= 0)
			return
		var/slash_reach = (!ranged_hit && melee && melee == weapon && melee.wielded) ? 2 : 1
		var/obj/effect/time_echo/slash_echo = nearest_ready_echo(victim, slash_reach, used_echoes)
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
	for(var/obj/effect/time_echo/E in echoes.Copy())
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

/datum/component/chronomancy/proc/on_melee_success(obj/item/source, mob/living/victim, mob/living/user)
	if(QDELETED(src) || clearing || QDELETED(user) || user != parent)
		return
	if(QDELETED(source) || !isliving(victim) || victim == user)
		return
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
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
	if(QDELETED(src) || QDELETED(H) || QDELETED(victim) || victim == H || victim.stat == DEAD)
		return
	var/list/used_echoes = list()
	var/list/attack_sound = list("echo" = null, "dist" = 999)
	if(!ranged_hit && chrono_melee_weapon(weapon))
		try_crosscut(H, victim, weapon, used_echoes, attack_sound)
	if((ranged_hit && passive_mode == CHRONO_PASSIVE_SLASH) || (!ranged_hit && passive_mode == CHRONO_PASSIVE_SHOT))
		passive_echo_attack(H, victim, ranged_hit, weapon, used_echoes, attack_sound)
	var/obj/effect/time_echo/echo_origin = attack_sound["echo"]
	if(echo_origin && !QDELETED(echo_origin))
		playsound(get_turf(echo_origin), 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)

/datum/component/chronomancy/proc/sync_weapon_watch()
	if(clearing)
		return
	var/mob/living/carbon/human/H = parent
	if(!H || QDELETED(H))
		return
	sync_crosscut_status(H)
	if(!(passive_mode != CHRONO_PASSIVE_NONE || has_crosscut(H) || (primed && !primed_bow)))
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

/datum/component/chronomancy/proc/release_volley(obj/effect/chrono_volley_aim/illusion, turf/T, power, aim_zone, list/sound_state = null)
	if(QDELETED(illusion))
		return
	var/turf/origin = get_turf(illusion)
	if(!QDELETED(src) && (illusion in fields) && origin && !QDELETED(T) && T.z == origin.z)
		volley(origin, T, power, aim_zone, sound_state)
	if(origin)
		time_fx(origin, "shards", 0, 4)
	qdel(illusion)

/obj/effect/chrono_volley_aim
	name = "万箭残影"
	desc = "金色的身影正瞄准远处，箭离弦时便会消散。"
	anchored = TRUE
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

// ---------- 时空守卫技能 ----------

/datum/action/cooldown/spell/chrono/warden/echo
	invocations = list("另一个我，与我并肩！")
	name = "时间残影"
	desc = "在脚下留下持续三十秒的残影。最多三道，离开七格后消散；主人七格内可右键点击残影将其驱散。"
	button_icon_state = "echo"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 3.5 SECONDS
	primary_resource_cost = 4
	strain = 24
	click_to_activate = FALSE
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/echo/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!H || !C)
		return FALSE
	for(var/obj/effect/time_echo/old in C.echoes)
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
	desc = "无需残影，且不消耗残影。持远程武器：下一发变为本体与七格内全部就绪残影各自一道七格射线，对无心智且无特殊保护的简单生物沿用所射弹药的伤害倍率。本体造成本次远程伤害 100/80/60%、每道残影造成 60/45/30% 的穿刺伤害（穿透 0）。持近战武器：下一次命中时横扫本体周围一格 85% 近战威力（包含主目标），七格内全部就绪残影另在目标周围一格各进行 3×3 的 65% 近战威力横扫。两处横扫均预警 0.4 秒；参战残影攻击后进入 4 秒冷却。"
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
	desc = "被动效果：选中后按 Shift+G 切换，与螺旋斩击互斥。远程投射物发射时，最近的一道就绪残影立即向同一目标射出时空箭，造成该投射物 50% 的伤害，近战命中固定按长弓基础威力 40×1.3=52 的一半即 26 造成伤害，且无需携带远程武器和弹药；参与攻击的残影冷却四秒。编织战线期间冷却缩短为两秒且伤害提高 20%。"
	button_icon_state = "helix_arrow"
	mode = CHRONO_PASSIVE_SHOT
	keep_at_end = TRUE

/datum/action/cooldown/spell/chrono/warden/passive/slash
	name = "螺旋斩击"
	desc = "被动效果：选中后按 Shift+G 切换，与螺旋射击互斥。近战出手时（即使被格挡或闪避）或远程命中时，只触发目标旁一格（双手握持近战武器为两格）内距离目标最近的一道未冷却残影斩击目标，伤害为近战威力的 80%。无可用近战武器时，远程命中或空手出拳会让残影以 80% 拳伤造成钝击。参与攻击的残影冷却四秒。编织战线期间冷却缩短为两秒且伤害提高 20%。"
	button_icon_state = "helix_blade"
	mode = CHRONO_PASSIVE_SLASH
	keep_at_end = TRUE

/datum/action/cooldown/spell/chrono/warden/weave
	invocations = list("昨日与明日，共赴此战！")
	name = "编织战线"
	desc = "需残影。十二秒内残影攻击的冷却缩短为两秒，且残影攻击力提高 20%。"
	button_icon_state = "weave"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 28 SECONDS
	primary_resource_cost = 16
	strain = 12
	click_to_activate = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/weave/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!length(C.echoes))
		return FALSE
	var/had_weave = H.has_status_effect(/datum/status_effect/buff/chrono_weave)
	C.weaving = world.time + 12 SECONDS
	for(var/obj/effect/time_echo/E in C.echoes)
		if((C.echo_cooldowns[E] || 0) > world.time + CHRONO_WEAVE_COOLDOWN)
			C.echo_cooldowns[E] = world.time + CHRONO_WEAVE_COOLDOWN
	C.refresh_echo_brightness()
	addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, refresh_echo_brightness)), CHRONO_WEAVE_COOLDOWN)
	var/datum/status_effect/S = H.apply_status_effect(/datum/status_effect/buff/chrono_weave)
	if(S && !had_weave)
		playsound(get_turf(H), 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/repeat
	invocations = list("昨日的箭，再度离弦！")
	name = "箭矢回响"
	desc = "需残影与远程武器。接下来四次自身射击，每次由七格内全部就绪残影各发射一道时空箭，造成本次远程伤害 100% 的穿刺伤害（穿透 0；编织战线期间伤害变为 120% 且冷却缩短为 2 秒）。每道参战残影攻击后冷却 4 秒，第四次射击后消耗实际参战过的残影。"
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
	desc = "无需残影，需持远程武器。下一发命中时牵引落点两格内除你之外的生物一格并造成 40 钝击伤害；七格内全部可攻击的残影同步发射奇点箭，直接伤害与牵引伤害均按残影倍率计算（50%，编织战线期间 60%），每道参战残影进入 4 秒冷却。"
	button_icon_state = "singularity"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 14 SECONDS
	primary_resource_cost = 14
	strain = 14
	click_to_activate = FALSE
	bow_only = TRUE
	requires_echo = FALSE

/datum/action/cooldown/spell/chrono/warden/volley
	invocations = list("千弦齐鸣，万箭归一！")
	click_to_activate = TRUE
	name = "万箭归一"
	desc = "需就绪残影、远程武器与弹药，点击七格内地点施放。两秒预警后全部就绪残影向该处各发射五发扇形弹幕，角度为 0°、±15°、±30°，伤害依次为本次远程伤害的 100%、60%、60%、40%、40%（穿透 0，单发基础威力上限 100），同一目标所受总伤害不设上限。参战残影会被消耗，冷却中的残影不受影响。"
	button_icon_state = "volley"
	charge_time = 2 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_HEAVY
	charge_swingdelay_type = SWINGDELAY_CANCEL
	cooldown_time = 28 SECONDS
	primary_resource_cost = 24
	strain = 24
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/volley/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	var/obj/item/gun/ballistic/B = C.find_held_ranged(H)
	if(!B)
		if(feedback)
			to_chat(H, span_warning("需要手持远程武器。"))
		return FALSE
	if(!C.find_ready_ammo(H, B))
		if(feedback)
			to_chat(H, span_warning("需要可用的弹药。"))
		return FALSE
	var/turf/volley_turf = target ? get_turf(target) : null
	var/usable_echo = FALSE
	for(var/obj/effect/time_echo/E in C.ready_echoes(volley_turf, 7))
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
	var/list/used_echoes = list()
	var/list/origin_echoes = list()
	for(var/obj/effect/time_echo/volley_echo in participants)
		var/turf/echo_turf = get_turf(volley_echo)
		if(echo_turf && echo_turf != T)
			if(!(echo_turf in origins))
				origins += echo_turf
				origin_echoes[echo_turf] = volley_echo
			used_echoes += volley_echo
	if(!length(origins))
		return FALSE
	var/obj/effect/time_field/F = new(T)
	F.color = "#FF5151"
	F.alpha = 215
	F.name = "万箭预警"
	QDEL_IN(F, 2 SECONDS)
	var/list/aim_illusions = list()
	for(var/turf/origin_turf in origins)
		var/obj/effect/time_echo/src_echo = origin_echoes[origin_turf]
		var/obj/effect/chrono_volley_aim/illusion = new(origin_turf)
		if(src_echo)
			illusion.appearance = src_echo.appearance
		illusion.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		illusion.name = "万箭残影"
		illusion.desc = "金色的身影正瞄准远处，箭离弦时便会消散。"
		illusion.dir = get_dir(origin_turf, T)
		illusion.alpha = 185
		illusion.color = "#FFE08A"
		animate(illusion, alpha = 255, time = 2 SECONDS)
		C.track(C.fields, illusion)
		QDEL_IN(illusion, 25)
		aim_illusions[origin_turf] = illusion
		time_fx(origin_turf, "pulse", 0, 20)
	for(var/obj/effect/time_echo/volley_echo in used_echoes)
		C.take_echo(volley_echo)
	var/aim_zone = check_zone(H.zone_selected)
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
				time_fx(tile, "pulse", 0, 20)
		addtimer(CALLBACK(C, TYPE_PROC_REF(/datum/component/chronomancy, release_volley), aim_illusions[origin_turf], T, power, aim_zone, sound_state), 2 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/crosscut
	parent_type = /datum/action/cooldown/spell/chrono/warden/passive
	name = "交错斩击"
	desc = "被动效果：选中后按 Shift+G 切换。持近战武器命中目标时，目标旁一格（单手）或两格（双手）内全部就绪残影同时追加一次 100% 近战威力的斩击（不消耗残影）。每道残影攻击后冷却四秒；编织战线期间冷却缩短为两秒并提高 20% 伤害。"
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
	desc = "需残影与近战武器。下一次近战攻击命中时选择一道就绪残影消耗（无就绪残影则不触发），残影先传送到目标点并预警一秒，随后以 175% 近战威力斩击目标及其周围一格（单手）或两格（双手）。"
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
	desc = "需就绪残影、近战武器与战斗姿态。消耗全部就绪残影（不消耗冷却中的残影），各自在周围一格（单手）或两格（双手）蓄势 1.2 秒后每 0.3 秒连续三击，依次造成 60%、100%、150% 近战威力伤害。"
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
	for(var/obj/effect/time_echo/E in participants)
		var/turf/ET = get_turf(E)
		if(!ET)
			continue
		if(!warning_turf)
			warning_turf = ET
		C.echoes -= E
		C.echo_cooldowns -= E
		QDEL_IN(E, 20)
		time_fx(ET, "danger", radius, 12)
		E.visible_message(span_danger("[H]的千刃回响即将在残影周围[radius]格爆发！"))
		H.log_message("千刃回响在坐标 [ET.x], [ET.y], [ET.z] 周围 [radius] 格爆发", LOG_ATTACK)
		var/blade_mult = C.weave_mult()
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, round(power * 0.60 * blade_mult), radius, H, zone, "千刃回响", E, 1, sound_state), 12)
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, round(power * 1.00 * blade_mult), radius, H, zone, "千刃回响", E, 2, sound_state), 15)
		addtimer(CALLBACK(src, PROC_REF(echo_sweep), C, ET, round(power * 1.50 * blade_mult), radius, H, zone, "千刃回响", E, 3, sound_state), 18)
	if(warning_turf)
		playsound(warning_turf, 'sound/magic/charged.ogg', 50, TRUE)
	C.update_presence_statuses()
	return TRUE

/datum/action/cooldown/spell/chrono/warden/blades/proc/echo_sweep(datum/component/chronomancy/C, turf/ET, damage, radius, mob/living/carbon/human/H, zone, effect_name, obj/effect/time_echo/E, stage, list/sound_state)
	if(!QDELETED(C) && !QDELETED(ET) && !QDELETED(H) && H.stat != DEAD && H.z == ET.z)
		if(stage == 1 && sound_state && !sound_state[1])
			sound_state[1] = TRUE
			playsound(ET, 'sound/combat/hits/bladed/genslash (1).ogg', 48, TRUE)
		if(stage == 3 && sound_state && !sound_state[2])
			sound_state[2] = TRUE
			playsound(ET, 'sound/magic/blade_burst.ogg', 48, TRUE)
		C.sweep(ET, damage, radius, null, H, effect_name, zone)
	if(stage == 3 && !QDELETED(E))
		qdel(E)

/datum/action/cooldown/spell/chrono/warden/hound
	invocations = list("循着时流，来到我身边！")
	name = "猎犬具现"
	desc = "需残影。消耗最早的一道残影，在其位置生成一只持续二十八秒、生命 100 的时空猎犬。最多同时存在两只。"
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
	var/obj/effect/time_echo/E = C.echoes[1]
	var/mob/living/simple_animal/time_hound/D = new(get_turf(E))
	D.pack = C
	time_fx(D, "pulse")
	playsound(get_turf(D), 'sound/vo/mobs/vw/dgrowl.ogg', 35, TRUE)
	C.track(C.dogs, D)
	C.take_echo(E)
	QDEL_IN(D, 28 SECONDS)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/hunt
	invocations = list("追猎他的未来！")
	click_to_activate = TRUE
	name = "猎犬指令"
	desc = "点击七格内非猎犬生物指定为猎物；选择自己或当前目标可召回猎犬并清除指令。守卫开启战斗模式并受到生物攻击时，猎犬会优先攻击该攻击者。"
	button_icon_state = "command"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_SMALL
	cooldown_time = 2 SECONDS
	primary_resource_cost = 0
	strain = 0
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/hunt/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(!length(C.dogs))
		if(feedback)
			to_chat(H, span_warning("需要至少一只时空猎犬。"))
		return FALSE
	if(target && (!isliving(target) || (target in C.dogs)))
		if(feedback)
			to_chat(H, span_warning("请选择一个非猎犬的生物作为目标。"))
		return FALSE
	if(target && target != H && get_dist(H, target) > 7)
		if(feedback)
			to_chat(H, span_warning("目标超出七格范围。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/hunt/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!length(C.dogs) || !isliving(target) || (target in C.dogs))
		return FALSE
	var/turf/bark_turf = get_turf(H)
	for(var/mob/living/simple_animal/time_hound/D in C.dogs)
		if(!QDELETED(D) && get_turf(D))
			bark_turf = get_turf(D)
			break
	if(target == H || target == C.prey || target == C.auto_prey)
		invocations = list("循声归队！")
		C.recall_hounds(H)
		if(bark_turf)
			playsound(bark_turf, 'sound/vo/mobs/vw/bark (1).ogg', 25, TRUE)
		return TRUE
	invocations = list("追猎他的未来！")
	C.prey = target
	C.auto_prey = null
	time_fx(target, "pulse")
	C.recalled_attacker = null
	C.auto_recall_until = 0
	to_chat(H, span_notice("猎犬已锁定目标：[target]。"))
	if(bark_turf)
		playsound(bark_turf, 'sound/vo/mobs/vw/bark (1).ogg', 25, TRUE)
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
	desc = "在左右两侧各召唤一道时间残影，共两道。无需已有残影；超过三道时替换最早的一道。"
	button_icon_state = "summon"
	charge_time = 0.5 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 24 SECONDS
	primary_resource_cost = 15
	strain = 28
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
	desc = "需残影，且当前没有护体灵符、延迟伤害或并行守护生效。消耗一道残影，六秒内下一次受到的伤害由残影分担 50%，最多分担 35 点。"
	button_icon_state = "guard"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 20 SECONDS
	primary_resource_cost = 12
	strain = 12
	click_to_activate = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/guard/precast_requirements(mob/living/carbon/human/H, datum/component/chronomancy/C, feedback = TRUE, atom/target)
	if(!..())
		return FALSE
	if(H.z121_fulu_ward)
		if(feedback)
			to_chat(H, span_warning("已有护盾或延迟效果生效中。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/guard/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!length(C.echoes) || H.z121_fulu_ward)
		return FALSE
	var/had_guard = H.has_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard)
	C.take_echo(C.echoes[1])
	var/datum/status_effect/S = H.apply_status_effect(/datum/status_effect/buff/z121_fulu_ward/time_guard)
	if(S && !had_guard)
		playsound(get_turf(H), 'sound/magic/buffrollelectric.ogg', 48, TRUE)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/tether
	invocations = list("以此为锚，休想远离！")
	click_to_activate = TRUE
	name = "空间系绳"
	desc = "点击七格内一名其他生物。浅蓝锁链连接目标与锚点。目标七格内须有可见残影，挑选最近的一道变为空间系绳并消耗该残影。一秒后生效，持续十二秒；目标离系绳超过三格时每秒受到 3×距离 的凿伤（穿透 2），单次最多 30。"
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
	var/obj/effect/time_echo/best
	var/best_dist = 999
	for(var/obj/effect/time_echo/E in C.echoes)
		if(QDELETED(E) || !E.loc)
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
	var/obj/effect/time_echo/E = find_nearest_echo(C, target)
	if(!E)
		if(feedback)
			to_chat(H, span_warning("目标七格内没有可见的时间残影。"))
		return FALSE
	return TRUE

/datum/action/cooldown/spell/chrono/warden/tether/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	if(!isliving(target) || target == H)
		return FALSE
	var/obj/effect/time_echo/E = find_nearest_echo(C, target)
	if(!E)
		return FALSE
	var/turf/ET = get_turf(E)
	if(!ET)
		return FALSE
	C.take_echo(E)
	C.field(ET, FALSE, FALSE, target)
	return TRUE

/datum/action/cooldown/spell/chrono/warden/mine
	invocations = list("在此埋下破碎的距离！")
	name = "空间地雷"
	desc = "无需残影。在脚下布置持续四十八秒的排斥地雷，延迟一秒武装。非施法者进入一格时触发，两格内除施法者外的生物受到 40 钝击伤害并被推离最多四格，随后获得两秒位移免疫。"
	button_icon_state = "mine"
	charge_time = 1 SECONDS
	charge_slowdown = CHARGING_SLOWDOWN_MEDIUM
	cooldown_time = 14 SECONDS
	primary_resource_cost = 12
	strain = 12
	click_to_activate = FALSE
	requires_echo = FALSE
	requires_weapon = FALSE

/datum/action/cooldown/spell/chrono/warden/mine/perform(mob/living/carbon/human/H, datum/component/chronomancy/C, atom/target)
	C.field(get_turf(H), FALSE, FALSE, null, 4, 48 SECONDS)
	return TRUE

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
	maxHealth = 100
	health = 100
	del_on_death = TRUE
	var/datum/component/chronomancy/pack
	var/next_bite = 0
	var/first_bite = TRUE
	var/next_move_at = 0
	var/move_cycle = 0

/mob/living/simple_animal/time_hound/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSfastprocess, src)

/mob/living/simple_animal/time_hound/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	return ..()

/mob/living/simple_animal/time_hound/process()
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
		next_bite = world.time + 2 SECONDS
		if(src.loc != L.loc)
			src.do_attack_animation_simple(L, ATTACK_EFFECT_BITE)
		src.visible_message(span_danger("[src]扑向[L]并狠狠撕咬！"), span_danger("[src]扑向我并狠狠撕咬！"), null, COMBAT_MESSAGE_RANGE)
		playsound(get_turf(src), pick('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg'), 55, TRUE)
		new /obj/effect/temp_visual/spell_impact(get_turf(L), "#85DEFF", SPELL_IMPACT_LOW)
		var/bit = time_hit(H, L, rand(22, 28), "stab", 0, src, BCLASS_BITE, src)
		if(bit && first_bite)
			L.stamina_add(12)
			first_bite = FALSE
	return TRUE
