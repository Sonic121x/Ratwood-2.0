/datum/action/cooldown/qingyun
	button_icon = 'modular_z121/qingyun/sword_arts.dmi'
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED
	retrigger_after_cooldown = FALSE
	var/rank = 0
	var/casting = FALSE

/datum/qingyun_covenant/proc/art_reduction(is_sword_art = TRUE)
	// 先算境界，再将持剑招式的剩余冷却缩短两成。召剑只享受境界减免。
	return is_senior && is_sword_art ? 20 + 4 * stage : 5 * stage

/datum/action/cooldown/qingyun/proc/cast_delay(datum/qingyun_covenant/contract)
	return cooldown_time * (100 - contract.art_reduction(rank)) / 100

/datum/action/cooldown/qingyun/proc/art_data(datum/qingyun_covenant/contract, mob/living/carbon/human/user)
	var/required_affinity = rank ? contract.thresholds[rank] : 0
	return list(
		"id" = button_icon_state,
		"name" = name,
		"description" = desc,
		"rank" = rank,
		"affinity" = required_affinity,
		"cooldown" = cast_delay(contract) / (1 SECONDS),
		"remaining" = max(0, next_use_time - world.time) / (1 SECONDS),
		"casting" = casting,
		"aiming" = !casting && user.click_intercept == src,
		"available" = owner == user && isturf(user.loc) && IsAvailable(),
		"sealed" = contract.affinity < required_affinity && !!contract.unlocked_arts[button_icon_state],
		"activeSeconds" = 0,
		"orbiting" = 0,
		"deployed" = 0,
	)

/datum/action/cooldown/qingyun/IsAvailable()
	. = ..()
	var/datum/qingyun_covenant/contract = GLOB.qingyun_covenant
	return . && !casting && contract?.ready(owner) && (!rank || (contract.stage >= rank && contract.affinity >= contract.thresholds[rank] && contract.holds_blade(owner)))

/datum/action/cooldown/qingyun/Activate(atom/aim)
	var/datum/qingyun_covenant/contract = GLOB.qingyun_covenant
	if(!IsAvailable() || !isturf(owner.loc))
		return FALSE
	if(click_to_activate && (!aim || aim.z != owner.z || aim == owner || !(aim in view(7, owner))))
		return FALSE
	casting = TRUE
	var/success = perform(contract, owner, aim)
	casting = FALSE
	if(success)
		StartCooldown(cast_delay(contract))
	return success

/datum/action/cooldown/qingyun/proc/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	return FALSE

/datum/action/cooldown/qingyun/recall
	name = "召剑"
	button_icon_state = "recall"
	desc = "循剑契召回原剑。优先回到原手，双手占满时落在脚边。"
	cooldown_time = 30 SECONDS

/datum/action/cooldown/qingyun/recall/IsAvailable()
	return ..() && !GLOB.qingyun_covenant.holds_blade(owner)

/datum/action/cooldown/qingyun/recall/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	return contract.recall(user)

/datum/action/cooldown/qingyun/flying
	name = "飞剑"
	desc = "中键点选方向，祭剑击中沿途首个目标后归手。"
	button_icon_state = "flying"
	click_to_activate = TRUE
	rank = 1
	cooldown_time = 12 SECONDS

/datum/action/cooldown/qingyun/flying/art_data(datum/qingyun_covenant/contract, mob/living/carbon/human/user)
	. = ..()
	if(istype(contract.blade?.loc, /obj/effect/qingyun_flight))
		.["casting"] = TRUE

/datum/action/cooldown/qingyun/flying/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/launch_hand = user.get_held_index_of_item(contract.blade)
	var/obj/effect/qingyun_flight/flight = new(get_turf(user))
	flight.appearance = contract.blade.appearance
	flight.plane = GAME_PLANE_UPPER
	flight.layer = ABOVE_MOB_LAYER
	flight.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flight.density = FALSE
	if(!user.transferItemToLoc(contract.blade, flight))
		qdel(flight)
		return FALSE
	contract.end_duel_protection(user)
	INVOKE_ASYNC(flight, TYPE_PROC_REF(/obj/effect/qingyun_flight, fly), contract, user, get_turf(aim), launch_hand)
	return TRUE

/obj/effect/qingyun_flight
	name = "出鞘的青云剑"

/obj/effect/qingyun_flight/proc/fly(datum/qingyun_covenant/contract, mob/living/carbon/human/user, turf/dest, launch_hand)
	var/turf/start = get_turf(src)
	for(var/turf/next in get_line(start, dest))
		if(next == start)
			continue
		if(contract.blade?.loc != src || !contract.ready(user) || contract.affinity < contract.thresholds[1] || next.is_blocked_turf(exclude_mobs = TRUE) || telegraph_path_blocked(get_turf(src), next))
			break
		transform = matrix().Turn(dir2angle(get_dir(src, next)) - 45)
		forceMove(next)
		var/hit = FALSE
		for(var/mob/living/victim in next)
			if(victim != user && victim.stat != DEAD)
				contract.strike(user, victim)
				hit = TRUE
				break
		if(hit)
			break
		sleep(1)
	if(contract.blade?.loc == src && !contract.recall(user, launch_hand, TRUE))
		contract.blade.forceMove(get_turf(src))
		if(!QDELETED(user))
			to_chat(user, span_warning("你没能接住飞剑。青云剑已落地，稍后可用「召剑」唤回。"))
	qdel(src)

/datum/qingyun_covenant/proc/strike(mob/living/carbon/human/user, mob/living/victim, pierce = FALSE, datum/z121_fight_wave/wave)
	if(QDELETED(blade) || QDELETED(victim) || victim == user || victim.stat == DEAD)
		return
	var/damage = blade.sword_strike_damage(user)
	var/style = blade.obj_broken ? BCLASS_BLUNT : (pierce ? BCLASS_STAB : BCLASS_CUT)
	SEND_SIGNAL(user, COMSIG_Z121_FULU_RANGED_HIT, victim)
	var/watching = wave?.watch_spell_hit(victim)
	. = arcyne_strike(user, victim, blade, damage, BODY_ZONE_CHEST, style, blade.armor_penetration + (pierce ? PEN_HEAVY : 0), blade.name, skip_animation = TRUE, allow_shield_check = TRUE, damage_type = blade.damtype)
	if(watching)
		wave.UnregisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED)

/obj/item/rogueweapon/sword/qingyun/proc/sword_strike_damage(mob/living/carbon/human/user)
	SHOULD_NOT_SLEEP(TRUE)
	// The melee calculator reads used_intent, which can belong to the other hand.
	// Supply the sword's ordinary cut only for this synchronous damage calculation.
	var/static/datum/intent/sword/cut/arming/cut = new
	var/datum/intent/previous = user.used_intent
	user.used_intent = cut
	var/damage = get_complex_damage(src, user)
	user.used_intent = previous
	return damage

/datum/action/cooldown/qingyun/guard
	name = "剑罡护体"
	desc = "六秒内持剑挡下来自正面的下一击。"
	button_icon_state = "guard"
	rank = 2
	cooldown_time = 40 SECONDS

/datum/action/cooldown/qingyun/guard/art_data(datum/qingyun_covenant/contract, mob/living/carbon/human/user)
	. = ..()
	var/datum/status_effect/qingyun_guard/ward = user.has_status_effect(/datum/status_effect/qingyun_guard)
	if(ward)
		.["activeSeconds"] = max(0, ward.duration - world.time) / (1 SECONDS)

/datum/action/cooldown/qingyun/guard/Remove(mob/living/remove_from)
	remove_from?.remove_status_effect(/datum/status_effect/qingyun_guard)
	return ..()

/datum/action/cooldown/qingyun/guard/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	if(!user.apply_status_effect(/datum/status_effect/qingyun_guard))
		return FALSE
	user.visible_message(span_notice("[user]竖起青云剑，一线剑罡护在身前。"), span_notice("你竖起青云剑。接下来六秒，剑罡会挡下正面的一击。"))
	return TRUE

/atom/movable/screen/alert/status_effect/buff/qingyun_guard
	name = "剑罡护体"
	desc = "手持青云剑时，可抵挡下一次正面攻击。"
	icon = 'modular_z121/qingyun/sword_arts.dmi'
	icon_state = "guard"

/datum/status_effect/qingyun_guard
	id = "qingyun_guard"
	duration = 6 SECONDS
	alert_type = /atom/movable/screen/alert/status_effect/buff/qingyun_guard
	var/deflected = FALSE

/datum/status_effect/qingyun_guard/on_apply()
	. = ..()
	if(.)
		RegisterSignal(owner, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(on_weapon))
		RegisterSignal(owner, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(on_hand))

/datum/status_effect/qingyun_guard/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOB_ITEM_BEING_ATTACKED, COMSIG_MOB_ATTACKED_BY_HAND))
	if(!deflected && world.time >= duration && owner.stat != DEAD)
		to_chat(owner, span_notice("六息已过，护在身前的剑罡悄然散去。"))
	return ..()

/datum/status_effect/qingyun_guard/proc/deflect(atom/attacker)
	if(deflected || world.time >= duration || !attacker || attacker == owner || !GLOB.qingyun_covenant?.holds_blade(owner))
		return FALSE
	if(!is_A_facing_B(owner, attacker))
		return FALSE
	deflected = TRUE
	owner.visible_message(span_notice("剑罡一闪，替[owner]挡下迎面一击。"), span_nicegreen("铮！剑罡挡住了迎面一击，散作点点青光。"))
	playsound(owner, 'sound/combat/parry/bladed/bladedthin (1).ogg', 50, TRUE)
	new /obj/effect/temp_visual/spell_impact(get_turf(owner), "#8ff5df")
	qdel(src)
	return TRUE

/datum/status_effect/qingyun_guard/proc/on_weapon(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon?.force && deflect(attacker))
		return COMPONENT_ITEM_NO_ATTACK

/datum/status_effect/qingyun_guard/proc/on_hand(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker.cmode && deflect(attacker))
		return COMPONENT_HAND_NO_ATTACK

/obj/item/rogueweapon/sword/qingyun/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text, final_block_chance, damage, attack_type)
	var/datum/status_effect/qingyun_guard/ward = owner.has_status_effect(/datum/status_effect/qingyun_guard)
	if(ward && damage > 0)
		var/obj/projectile/projectile = hitby
		var/atom/origin = istype(projectile) ? projectile.starting : hitby
		if(ward.deflect(origin))
			return TRUE
	return ..()

/datum/action/cooldown/qingyun/ride
	name = "御剑乘风"
	desc = "中键点选落点，沿直线掠过最多四格，遇阻即停。"
	button_icon_state = "ride"
	click_to_activate = TRUE
	rank = 3
	cooldown_time = 20 SECONDS

/datum/action/cooldown/qingyun/ride/IsAvailable()
	if(!..())
		return FALSE
	var/mob/living/user = owner
	return !user.buckled && !user.anchored && !!(user.mobility_flags & MOBILITY_MOVE)

/datum/action/cooldown/qingyun/ride/proc/ride_step(datum/qingyun_covenant/contract, mob/living/carbon/human/user, turf/next)
	if(!next || next.is_blocked_turf(source_atom = user) || !user.Move(next, get_dir(user, next)))
		return FALSE
	// 途中若跌落、被传送或被制住，不能再沿原地层的路径前进。
	return user.loc == next && !user.buckled && !user.anchored && (user.mobility_flags & MOBILITY_MOVE) && contract.holds_blade(user)

/datum/action/cooldown/qingyun/ride/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/turf/start = get_turf(user)
	var/turf/destination = get_turf(aim)
	var/first_axis = abs(destination.x - start.x) >= abs(destination.y - start.y) ? (EAST | WEST) : (NORTH | SOUTH)
	var/turf/previous = start
	for(var/turf/next in get_line(start, destination))
		if(next == start)
			continue
		if(get_dist(start, next) > 4)
			break
		var/direction = get_dir(previous, next)
		// 本服 Move 处理斜向时只走一个正交格。逐个检查拐角，不能穿墙抄近道。
		if(ISDIAGONALDIR(direction))
			if(next.is_blocked_turf(source_atom = user))
				break
			var/turf/corner = get_step(previous, direction & first_axis)
			if(!corner || corner.is_blocked_turf(source_atom = user))
				corner = get_step(previous, direction & ~first_axis)
			if(!ride_step(contract, user, corner))
				break
		if(!ride_step(contract, user, next))
			break
		new /obj/effect/temp_visual/qingyun_glint(previous, direction)
		previous = next
	var/turf/landing = get_turf(user)
	if(landing == start)
		to_chat(user, span_warning("身前没有落脚的地方。"))
		return FALSE
	playsound(start, 'sound/combat/wooshes/bladed/wooshsmall (2).ogg', 45, TRUE)
	if(landing)
		new /obj/effect/temp_visual/spell_impact(landing, "#8ff5df")
	return TRUE

/datum/action/cooldown/qingyun/fan
	name = "分光化影"
	desc = "中键指定方向，三道剑影散开，扫过六格内的目标。"
	button_icon_state = "fan"
	rank = 4
	click_to_activate = TRUE
	cooldown_time = 25 SECONDS

/datum/action/cooldown/qingyun/fan/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/list/struck = list()
	var/turf/start = get_turf(user)
	var/forward = get_dir(user, aim)
	if(!forward)
		return FALSE
	var/launched = FALSE
	for(var/angle in list(-45, 0, 45))
		var/turf/tile = start
		var/direction = turn(forward, angle)
		for(var/i in 1 to 6)
			var/turf/next = get_step(tile, direction)
			if(!next || next.is_blocked_turf(exclude_mobs = TRUE) || telegraph_path_blocked(tile, next))
				break
			if(!launched)
				launched = TRUE
				contract.end_duel_protection(user)
				playsound(start, 'sound/combat/wooshes/bladed/wooshlarge (1).ogg', 55, TRUE)
			new /obj/effect/temp_visual/qingyun_glint(next, direction)
			for(var/mob/living/victim in next)
				if(victim == user || victim.stat == DEAD || (victim in struck))
					continue
				struck += victim
				if(contract.strike(user, victim) > 0)
					new /obj/effect/temp_visual/spell_impact(next, "#8ff5df")
				if(user.loc != start || !contract.holds_blade(user))
					to_chat(user, span_warning("剑势一乱，余下的剑影散了。"))
					return TRUE
			tile = next
	if(!launched)
		to_chat(user, span_warning("前路受阻，剑影未能展开。"))
	else if(!length(struck))
		to_chat(user, span_notice("三道剑影掠过，尽数落空。"))
	return launched

/obj/effect/temp_visual/qingyun_glint
	name = "青云剑影"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	plane = GAME_PLANE_UPPER
	color = "#8ff5df"
	randomdir = FALSE
	alpha = 195
	duration = 4

/obj/effect/temp_visual/qingyun_glint/Initialize(mapload, direction, charging = FALSE)
	if(charging)
		duration = 1 SECONDS
	. = ..()
	var/angle = dir2angle(direction)
	transform = matrix().Turn(angle - 45)
	var/offset_x = round(15 * sin(angle))
	var/offset_y = round(15 * cos(angle))
	if(charging)
		alpha = 70
		animate(src, pixel_x = offset_x, pixel_y = offset_y, alpha = 255, time = duration)
		return
	pixel_x = -offset_x
	pixel_y = -offset_y
	animate(src, pixel_x = offset_x, pixel_y = offset_y, alpha = 0, time = duration)

/datum/action/cooldown/qingyun/pierce
	name = "破虚一剑"
	desc = "中键选中两格内的敌人，蓄势一秒后直刺破甲。"
	button_icon_state = "pierce"
	click_to_activate = TRUE
	rank = 5
	cooldown_time = 35 SECONDS

/datum/z121_ai_fight
	var/turf/qingyun_pierce_mark

/datum/action/cooldown/qingyun/pierce/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/mob/living/victim = aim
	if(!istype(victim) || victim.stat == DEAD || !isturf(victim.loc) || get_dist(user, victim) > 2)
		to_chat(user, span_warning("破虚一剑需指向两格内的敌人。"))
		return FALSE
	var/turf/marked = get_turf(victim)
	if(telegraph_path_blocked(get_turf(user), marked))
		to_chat(user, span_warning("你与目标之间有阻隔，无法出剑。"))
		return FALSE
	contract.end_duel_protection(user)
	var/direction = get_dir(user, marked) || user.dir
	var/obj/effect/temp_visual/qingyun_glint/charge = new(get_turf(user), direction, TRUE)
	playsound(user, 'sound/magic/scrapeblade.ogg', 45, FALSE)
	user.visible_message(span_danger("[user]压低剑锋，直指[victim]！"), span_notice("你压低剑锋，凝神盯住[victim]脚下那一寸地。"))
	var/datum/z121_ai_fight/session = victim?.z121_combat_ai
	var/datum/z121_fight_wave/wave = new(name, user, world.time, 1)
	if(!QDELETED(session) && session.fighter == victim && session.enemy == user && session.can_observe_enemy())
		// 剑尖指向目标就是这招的可见预警。原生只会命中起手时的地格。
		session.qingyun_pierce_mark = marked
		session.qingyun_recap_wave = wave
		session.see_recap_wave(wave, null, TRUE)
		INVOKE_ASYNC(session, TYPE_PROC_REF(/datum/z121_ai_fight, react_to_enemy_telegraph))
	else
		session = null
	var/completed = do_after(user, 1 SECONDS, target = user)
	QDEL_NULL(charge)
	if(!QDELETED(session) && session.qingyun_recap_wave == wave)
		session.qingyun_pierce_mark = null
		session.qingyun_recap_wave = null
	wave.resolved = TRUE
	if(!completed || owner != user || !contract.holds_blade(user))
		wave.cancelled = TRUE
		if(!QDELETED(user))
			to_chat(user, span_warning("蓄势被打断，破虚一剑未能出手。"))
		return FALSE
	var/turf/start = get_turf(user)
	if(!marked || user.z != marked.z || get_dist(user, marked) > 2 || telegraph_path_blocked(start, marked))
		to_chat(user, span_warning("剑锋受阻，没能刺到原处。"))
		return TRUE
	for(var/turf/tile in get_line(start, marked))
		new /obj/effect/temp_visual/qingyun_glint(tile, direction)
	if(QDELETED(victim) || victim.stat == DEAD || victim.loc != marked)
		playsound(user, 'sound/combat/wooshes/bladed/wooshmed (2).ogg', 45, TRUE)
		to_chat(user, span_notice("剑锋破空而过，原处已无人可刺。"))
		return TRUE
	if(contract.strike(user, victim, TRUE, wave) == ARCYNE_STRIKE_WARDED)
		to_chat(user, span_warning("这一刺被挡开了。"))
	else
		new /obj/effect/temp_visual/spell_impact(marked, "#8ff5df", SPELL_IMPACT_MEDIUM)
	return TRUE
