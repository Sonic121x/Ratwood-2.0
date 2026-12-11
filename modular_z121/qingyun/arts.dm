/datum/action/cooldown/qingyun
	button_icon = 'modular_z121/qingyun/sword_arts.dmi'
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_HANDS_BLOCKED
	retrigger_after_cooldown = FALSE
	var/rank = 0
	var/casting = FALSE

/datum/action/cooldown/qingyun/proc/cast_delay(datum/qingyun_covenant/contract)
	return cooldown_time * (100 - 5 * contract.stage) / 100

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
	desc = "循剑契召回青云剑。"
	cooldown_time = 30 SECONDS

/datum/action/cooldown/qingyun/recall/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	return contract.recall(user)

/datum/action/cooldown/qingyun/flying
	name = "飞剑"
	desc = "中键点选方向，祭剑击中沿途首个目标后归手。"
	button_icon_state = "flying"
	click_to_activate = TRUE
	rank = 1
	cooldown_time = 12 SECONDS

/datum/action/cooldown/qingyun/flying/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/obj/effect/qingyun_flight/flight = new(get_turf(user))
	flight.appearance = contract.blade.appearance
	flight.plane = GAME_PLANE_UPPER
	flight.layer = ABOVE_MOB_LAYER
	flight.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flight.density = FALSE
	if(!user.transferItemToLoc(contract.blade, flight))
		qdel(flight)
		return FALSE
	INVOKE_ASYNC(flight, TYPE_PROC_REF(/obj/effect/qingyun_flight, fly), contract, user, get_turf(aim))
	return TRUE

/obj/effect/qingyun_flight
	name = "出鞘的青云剑"

/obj/effect/qingyun_flight/proc/fly(datum/qingyun_covenant/contract, mob/living/carbon/human/user, turf/dest)
	var/turf/start = get_turf(src)
	for(var/turf/next in get_line(start, dest))
		if(next == start)
			continue
		if(contract.blade?.loc != src || !contract.ready(user) || next.is_blocked_turf(exclude_mobs = TRUE) || telegraph_path_blocked(get_turf(src), next))
			break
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
	if(contract.blade?.loc == src)
		contract.blade.forceMove(get_turf(src))
		if(contract.ready(user))
			contract.recall(user)
	qdel(src)

/datum/qingyun_covenant/proc/strike(mob/living/carbon/human/user, mob/living/victim, pierce = FALSE, datum/z121_fight_wave/wave)
	if(QDELETED(blade) || QDELETED(victim) || victim == user || victim.stat == DEAD)
		return
	var/damage = blade.sword_strike_damage(user)
	var/style = blade.obj_broken ? BCLASS_BLUNT : (pierce ? BCLASS_STAB : BCLASS_CUT)
	SEND_SIGNAL(user, COMSIG_Z121_FULU_RANGED_HIT, victim)
	var/watching = wave?.watch_spell_hit(victim)
	arcyne_strike(user, victim, blade, damage, BODY_ZONE_CHEST, style, blade.armor_penetration + (pierce ? PEN_HEAVY : 0), blade.name, skip_animation = TRUE, allow_shield_check = TRUE, damage_type = blade.damtype)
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
	desc = "六秒内挡下来自正面的下一击。"
	button_icon_state = "guard"
	rank = 2
	cooldown_time = 40 SECONDS

/datum/action/cooldown/qingyun/guard/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	user.apply_status_effect(/datum/status_effect/qingyun_guard)
	user.visible_message(span_notice("[user]竖起青云剑，一线剑罡护在身前。"))
	return TRUE

/datum/status_effect/qingyun_guard
	id = "qingyun_guard"
	duration = 6 SECONDS
	alert_type = null

/datum/status_effect/qingyun_guard/on_apply()
	. = ..()
	if(.)
		RegisterSignal(owner, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(on_weapon))
		RegisterSignal(owner, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(on_hand))

/datum/status_effect/qingyun_guard/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOB_ITEM_BEING_ATTACKED, COMSIG_MOB_ATTACKED_BY_HAND))
	return ..()

/datum/status_effect/qingyun_guard/proc/deflect(atom/attacker)
	if(!attacker || attacker == owner || !GLOB.qingyun_covenant?.holds_blade(owner))
		return FALSE
	if(!is_A_facing_B(owner, attacker))
		return FALSE
	owner.visible_message(span_notice("剑罡一闪，替[owner]挡下迎面一击。"))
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
	desc = "中键指定方向，乘风掠过最多四格，遇阻即停。"
	button_icon_state = "ride"
	click_to_activate = TRUE
	rank = 3
	cooldown_time = 20 SECONDS

/datum/action/cooldown/qingyun/ride/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	if(user.buckled || user.anchored || !(user.mobility_flags & MOBILITY_MOVE))
		return FALSE
	var/direction = get_dir(user, aim)
	var/turf/start = get_turf(user)
	for(var/i in 1 to min(4, get_dist(user, aim)))
		var/turf/next = get_step(user, direction)
		if(!next || next.is_blocked_turf(source_atom = user) || telegraph_path_blocked(get_turf(user), next) || !user.Move(next, direction))
			break
		new /obj/effect/temp_visual/small_smoke/halfsecond(next)
	return get_turf(user) != start

/datum/action/cooldown/qingyun/fan
	name = "分光化影"
	desc = "中键指定方向，三道剑影散开，扫过六格内的目标。"
	button_icon_state = "fan"
	rank = 4
	click_to_activate = TRUE
	cooldown_time = 25 SECONDS

/datum/action/cooldown/qingyun/fan/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	var/list/struck = list()
	var/forward = get_dir(user, aim)
	for(var/angle in list(-45, 0, 45))
		var/turf/tile = get_turf(user)
		var/direction = turn(forward, angle)
		for(var/i in 1 to 6)
			var/turf/next = get_step(tile, direction)
			if(!next || next.is_blocked_turf(exclude_mobs = TRUE) || telegraph_path_blocked(tile, next))
				break
			var/obj/effect/temp_visual/qingyun_glint/glint = new(next)
			glint.setDir(direction)
			for(var/mob/living/victim in next)
				if(victim != user && !(victim in struck))
					struck += victim
					contract.strike(user, victim)
			tile = next
	return TRUE

/obj/effect/temp_visual/qingyun_glint
	name = "青云剑影"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	alpha = 165
	duration = 4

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
	if(!istype(victim) || victim.stat == DEAD || get_dist(user, victim) > 2)
		return FALSE
	var/turf/marked = get_turf(victim)
	user.visible_message(span_danger("[user]压低剑锋，直指[victim]！"))
	var/datum/z121_ai_fight/session = victim.client?.z121_fight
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
	if(!QDELETED(session) && session.qingyun_recap_wave == wave)
		session.qingyun_pierce_mark = null
		session.qingyun_recap_wave = null
	wave.resolved = TRUE
	if(!completed || !contract.holds_blade(user))
		wave.cancelled = TRUE
		return FALSE
	if(!QDELETED(victim) && victim.loc == marked && user.z == marked.z && get_dist(user, marked) <= 2 && !telegraph_path_blocked(get_turf(user), marked))
		contract.strike(user, victim, TRUE, wave)
	return TRUE
