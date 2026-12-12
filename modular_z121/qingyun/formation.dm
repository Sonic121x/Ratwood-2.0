/datum/action/cooldown/qingyun/formation
	name = "万剑归宗"
	desc = "九道剑影随身六十秒。持剑时每秒派出一剑，追击六格内的敌人。"
	button_icon_state = "formation"
	rank = 6
	cooldown_time = 180 SECONDS
	var/datum/qingyun_formation/active
	var/list/opponents = list()

/datum/action/cooldown/qingyun/formation/art_data(datum/qingyun_covenant/contract, mob/living/carbon/human/user)
	. = ..()
	if(QDELETED(active) || world.time >= active.expires)
		return
	.["activeSeconds"] = (active.expires - world.time) / (1 SECONDS)
	for(var/obj/effect/qingyun_shadow/shadow as anything in active.shadows)
		if(shadow.circling)
			.["orbiting"]++
		else
			.["deployed"]++

/datum/action/cooldown/qingyun/formation/Grant(mob/grant_to)
	if(owner == grant_to || !ishuman(grant_to))
		return
	. = ..()
	var/mob/living/fighter = owner
	fighter.request_attack_relay()
	RegisterSignal(fighter, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT), PROC_REF(remember))
	RegisterSignal(fighter, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_attack))
	RegisterSignal(fighter, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(on_unarmed))
	RegisterSignal(fighter, COMSIG_LIVING_DEATH, PROC_REF(dismiss))

/datum/action/cooldown/qingyun/formation/Remove(mob/living/remove_from)
	QDEL_NULL(active)
	UnregisterSignal(remove_from, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_Z121_FULU_RANGED_HIT, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, COMSIG_LIVING_DEATH))
	remove_from.release_attack_relay()
	opponents.Cut()
	return ..()

/datum/action/cooldown/qingyun/formation/proc/dismiss()
	SIGNAL_HANDLER
	QDEL_NULL(active)

/datum/action/cooldown/qingyun/formation/proc/remember(datum/source, mob/living/foe)
	SIGNAL_HANDLER
	if(!isliving(foe) || foe == owner)
		return
	for(var/datum/weakref/ref as anything in opponents)
		if(opponents[ref] <= world.time || !ref.resolve())
			opponents -= ref
	opponents[WEAKREF(foe)] = world.time + 15 SECONDS

/datum/action/cooldown/qingyun/formation/proc/on_attack(datum/source, mob/living/foe, mob/living/user, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon?.force > 0)
		remember(source, foe)

/datum/action/cooldown/qingyun/formation/proc/on_unarmed(mob/living/user, atom/foe)
	SIGNAL_HANDLER
	if(user.cmode && user.used_intent?.type != INTENT_HELP)
		remember(user, foe)

/datum/action/cooldown/qingyun/formation/perform(datum/qingyun_covenant/contract, mob/living/carbon/human/user, atom/aim)
	if(!QDELETED(active))
		return FALSE
	active = new(src, contract)
	return TRUE

/datum/qingyun_formation
	var/datum/action/cooldown/qingyun/formation/art
	var/datum/qingyun_covenant/contract
	var/mob/living/carbon/human/master
	var/list/shadows = list()
	var/cursor = 1
	var/next_launch = 0
	var/expires

/datum/qingyun_formation/New(datum/action/cooldown/qingyun/formation/source, datum/qingyun_covenant/bond)
	..()
	art = source
	contract = bond
	master = art.owner
	for(var/i in 1 to 9)
		var/obj/effect/qingyun_shadow/shadow = new(get_turf(master))
		shadow.phase = 40 * (i - 1)
		shadow.circle_master(master)
		shadows += shadow
	expires = world.time + 60 SECONDS
	RegisterSignal(master, COMSIG_MOVABLE_MOVED, PROC_REF(follow))
	START_PROCESSING(SSfastprocess, src)

/datum/qingyun_formation/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(master)
		UnregisterSignal(master, COMSIG_MOVABLE_MOVED)
	QDEL_LIST(shadows)
	if(art?.active == src)
		art.active = null
	art = null
	master = null
	contract = null
	return ..()

/datum/qingyun_formation/proc/follow()
	SIGNAL_HANDLER
	var/turf/here = get_turf(master)
	if(!here)
		qdel(src)
		return
	for(var/obj/effect/qingyun_shadow/shadow as anything in shadows)
		if(shadow.circling)
			shadow.forceMove(here)

/datum/qingyun_formation/proc/eligible(mob/living/foe)
	return !QDELETED(foe) && isturf(foe.loc) && foe.z == master.z && get_dist(master, foe) <= 6 && (foe in view(6, master)) && z121_flying_weapon_enemy(master, foe, art.opponents) && !telegraph_path_blocked(get_turf(master), get_turf(foe))

/datum/qingyun_formation/proc/choose_target()
	var/list/engaged = list()
	for(var/obj/effect/qingyun_shadow/shadow as anything in shadows)
		if(shadow.quarry)
			engaged |= shadow.quarry
	var/mob/living/best
	var/best_score = 20
	for(var/mob/living/foe in view(6, master))
		if(!eligible(foe))
			continue
		var/score = get_dist(master, foe) + ((foe in engaged) ? 7 : 0)
		if(score < best_score)
			best_score = score
			best = foe
	return best

/datum/qingyun_formation/process()
	if(world.time >= expires || QDELETED(master) || master.stat == DEAD || QDELETED(contract) || master.mind != contract.master || QDELETED(contract.blade) || contract.affinity < contract.thresholds[art.rank])
		qdel(src)
		return
	for(var/obj/effect/qingyun_shadow/shadow as anything in shadows)
		if(shadow.circling)
			continue
		if(!eligible(shadow.quarry))
			shadow.quarry = null
		var/turf/dest = get_turf(shadow.quarry || master)
		var/turf/next = get_step_towards(shadow, dest)
		if(!dest || shadow.z != dest.z || (shadow.loc != dest && (!next || next.is_blocked_turf(exclude_mobs = TRUE) || telegraph_path_blocked(get_turf(shadow), next))))
			shadow.circle_master(master)
			continue
		if(shadow.loc != dest)
			shadow.forceMove(next)
		if(shadow.loc != dest)
			continue
		if(!shadow.quarry)
			shadow.circle_master(master)
		else
			if(eligible(shadow.quarry) && contract.holds_blade(master))
				contract.strike(master, shadow.quarry)
				if(QDELETED(src))
					return
			shadow.quarry = null
	if(world.time < next_launch || !contract.holds_blade(master))
		return
	// 按原顺序找一轮，略过还在追敌或折返的剑影。仅在出击后推进轮次。
	var/obj/effect/qingyun_shadow/launcher
	var/count = length(shadows)
	var/index = cursor
	for(var/i in 1 to count)
		var/obj/effect/qingyun_shadow/candidate = shadows[index]
		if(candidate.circling)
			launcher = candidate
			break
		index = index % count + 1
	if(!launcher)
		return
	var/mob/living/foe = choose_target()
	next_launch = world.time + 1 SECONDS
	if(foe)
		cursor = index % count + 1
		launcher.launch(foe)

/obj/effect/qingyun_shadow
	name = "青云剑影"
	icon = 'modular_z121/qingyun/qingyun_jian.dmi'
	icon_state = "qingyun_jian"
	alpha = 185
	color = "#a2e9df"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_MOB_LAYER
	anchored = TRUE
	var/phase
	var/circling = FALSE
	var/mob/living/quarry

/obj/effect/qingyun_shadow/proc/circle_master(mob/master)
	forceMove(get_turf(master))
	quarry = null
	circling = TRUE
	animate(src)
	// 环绕周期为 12 段 × 0.2 秒，回剑按当前相位归位，避免与别的剑影重叠。
	var/current_phase = phase + 15 * (world.time % 24)
	pixel_x = round(27 * sin(current_phase))
	pixel_y = 12 + round(18 * cos(current_phase))
	for(var/i in 1 to 12)
		var/angle = current_phase + i * 30
		if(i == 1)
			animate(src, pixel_x = round(27 * sin(angle)), pixel_y = 12 + round(18 * cos(angle)), time = 2, loop = -1)
		else
			animate(pixel_x = round(27 * sin(angle)), pixel_y = 12 + round(18 * cos(angle)), time = 2)

/obj/effect/qingyun_shadow/proc/launch(mob/living/foe)
	circling = FALSE
	quarry = foe
	animate(src)
	pixel_x = 0
	pixel_y = 0
