#define Z121_STAND_RANGE 5
#define Z121_STAND_RECOVERY (3 MINUTES)
#define Z121_STAND_RECALLED "z121_stand_recalled"

/mob/living/carbon/human
	var/mob/living/simple_animal/z121_stand/z121_stand

/mob/living/simple_animal/z121_stand
	name = "替身"
	desc = "本体精神力量的化身。"
	gender = NEUTER
	health = 150
	maxHealth = 150
	mob_biotypes = MOB_SPIRIT
	rot_type = null
	dextrous = FALSE
	base_intents = list(INTENT_HARM)
	can_have_ai = FALSE
	AIStatus = AI_OFF
	wander = FALSE
	unsuitable_atmos_damage = 0
	var/mob/living/carbon/human/stand_host
	var/recalled = TRUE
	var/list/manifest_actions = list()
	var/recovery_timer

/mob/living/simple_animal/z121_stand/proc/bind_to_host(mob/living/carbon/human/host)
	if(!istype(host) || QDELETED(host) || host.stat == DEAD || host.z121_stand || stand_host || stat == DEAD)
		return FALSE
	stand_host = host
	host.z121_stand = src
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_host_moved))
	RegisterSignal(host, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING), PROC_REF(on_host_lost))
	for(var/mob/participant as anything in list(host, src))
		var/datum/action/cooldown/z121_manifest_stand/ability = new(src)
		ability.button_icon = icon
		ability.button_icon_state = icon_living
		manifest_actions += ability
		ability.Grant(participant)
		add_verb(participant, /mob/proc/z121_stand_communicate)
	recall()
	return TRUE

/mob/living/simple_animal/z121_stand/Destroy()
	on_stand_recalled()
	QDEL_LIST(manifest_actions)
	if(recovery_timer)
		deltimer(recovery_timer)
		recovery_timer = null
	if(stand_host)
		UnregisterSignal(stand_host, list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING))
		if(stand_host.z121_stand == src)
			stand_host.z121_stand = null
			remove_verb(stand_host, /mob/proc/z121_stand_communicate)
		stand_host = null
	remove_verb(src, /mob/proc/z121_stand_communicate)
	if(key)
		ghostize(can_reenter_corpse = FALSE)
	return ..()

/mob/living/simple_animal/z121_stand/proc/on_host_lost()
	SIGNAL_HANDLER
	to_chat(src, span_warning("你与本体的联系消散了。"))
	qdel(src)

/mob/living/simple_animal/z121_stand/proc/is_manifested()
	return !recalled && stat != DEAD && !QDELETED(stand_host) && stand_host.stat != DEAD && isturf(loc)

/datum/action/cooldown/z121_manifest_stand
	name = "显现／回归替身"
	desc = "让替身在本体身旁显现，或回到本体内。双方共用1秒冷却。"
	cooldown_time = 1 SECONDS
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/cooldown/z121_manifest_stand/Activate(atom/cast_on)
	var/mob/living/simple_animal/z121_stand/stand = target
	if(!istype(stand) || QDELETED(stand) || QDELETED(stand.stand_host) || stand.stand_host.z121_stand != stand)
		return FALSE
	if(owner != stand && owner != stand.stand_host)
		return FALSE
	if(stand.stat == DEAD)
		to_chat(owner, span_warning("替身正在本体内恢复。"))
		return FALSE
	var/cannot_act = owner == stand ? stand.incapacitated(ignore_recall = TRUE) : owner.incapacitated()
	if(cannot_act)
		to_chat(owner, span_warning("你现在无力令替身显现或回归。"))
		return FALSE
	if(stand.recalled && !isturf(stand.stand_host.loc))
		to_chat(owner, span_warning("本体必须先离开容器，替身才能显现。"))
		return FALSE
	for(var/datum/action/cooldown/z121_manifest_stand/ability as anything in stand.manifest_actions)
		ability.StartCooldown()
	if(stand.recalled)
		stand.manifest()
	else
		stand.recall()
	return TRUE

/mob/living/simple_animal/z121_stand/proc/manifest()
	if(!recalled || QDELETED(stand_host) || !isturf(stand_host.loc) || stat == DEAD || stand_host.stat == DEAD)
		return
	recalled = FALSE
	REMOVE_TRAIT(src, TRAIT_MOVEMENT_BLOCKED, Z121_STAND_RECALLED)
	forceMove(stand_host.loc)
	visible_message(span_notice("[src]在[stand_host]身旁显现。"))

/mob/living/simple_animal/z121_stand/proc/recall()
	if(QDELETED(stand_host))
		return
	if(!recalled)
		visible_message(span_notice("[src]的身影淡去，回到了[stand_host]体内。"))
	recalled = TRUE
	on_stand_recalled()
	ADD_TRAIT(src, TRAIT_MOVEMENT_BLOCKED, Z121_STAND_RECALLED)
	stop_pulling()
	if(buckled)
		buckled.unbuckle_mob(src, force = TRUE)
	if(has_buckled_mobs())
		unbuckle_all_mobs(force = TRUE)
	if(loc != stand_host)
		forceMove(stand_host)

/mob/living/simple_animal/z121_stand/proc/on_stand_recalled()
	return

/mob/living/simple_animal/z121_stand/proc/on_host_moved()
	SIGNAL_HANDLER
	check_range()

/mob/living/simple_animal/z121_stand/Moved()
	. = ..()
	check_range()

/mob/living/simple_animal/z121_stand/proc/check_range()
	if(QDELETED(src) || QDELETED(stand_host))
		return
	if(recalled)
		if(loc != stand_host)
			recall()
		return
	if(!isturf(loc) || !isturf(stand_host.loc) || z != stand_host.z || get_dist(src, stand_host) > Z121_STAND_RANGE)
		recall()

/mob/living/simple_animal/z121_stand/adjustHealth(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0 && !is_manifested())
		return FALSE
	var/previous_loss = getBruteLoss()
	var/previous_health = max(0, health)
	var/mob/living/carbon/human/host = stand_host
	. = ..()
	// 父调用可使替身死亡并回归；仍须传递致命一击中实际失去的生命值。
	var/shared_damage = min(previous_health, getBruteLoss() - previous_loss)
	if(shared_damage > 0 && !QDELETED(host) && host.stat != DEAD)
		host.adjustBruteLoss(shared_damage)

/mob/living/simple_animal/z121_stand/death(gibbed)
	if(stat == DEAD)
		return FALSE
	. = ..(FALSE)
	if(QDELETED(src) || QDELETED(stand_host) || stand_host.stat == DEAD)
		return
	recall()
	recovery_timer = addtimer(CALLBACK(src, PROC_REF(finish_recovery)), Z121_STAND_RECOVERY, TIMER_STOPPABLE)
	to_chat(stand_host, span_warning("[src]溃散了。三分钟后，它会在你体内复原。"))
	to_chat(src, span_notice("你的形体已经溃散，三分钟后将复原。你仍可与本体交流心声。"))

/mob/living/simple_animal/z121_stand/gib(no_brain, no_organs, no_bodyparts)
	death()

/mob/living/simple_animal/z121_stand/dust(just_ash, drop_items, force)
	death()

/mob/living/simple_animal/z121_stand/proc/finish_recovery()
	recovery_timer = null
	if(QDELETED(stand_host) || stand_host.stat == DEAD || stat != DEAD)
		return
	if(revive(full_heal = TRUE))
		to_chat(stand_host, span_notice("[src]已经复原，可以再次显现了。"))
		to_chat(src, span_notice("你的力量已经恢复，可以再次显现了。"))
		if(!client)
			notify_ghost_cloning("你的替身已经复原，可以回到自己的替身体内。", source = src)

/mob/living/simple_animal/z121_stand/revive(full_heal = FALSE, admin_revive = FALSE, bypass_foreign_brain_check = FALSE)
	if(recovery_timer && !admin_revive)
		return FALSE
	. = ..()
	if(.)
		layer = initial(layer)
		if(recovery_timer)
			deltimer(recovery_timer)
			recovery_timer = null

/mob/living/simple_animal/z121_stand/put_in_hand(obj/item/item, hand_index, forced = FALSE, ignore_anim = TRUE)
	return FALSE

/mob/living/simple_animal/z121_stand/ClickOn(atom/target, params)
	if(is_manifested())
		return ..()

/mob/living/simple_animal/z121_stand/incapacitated(ignore_restraints = FALSE, ignore_grab = TRUE, check_immobilized = FALSE, ignore_stasis = FALSE, ignore_recall = FALSE)
	return (!ignore_recall && stand_host && recalled) || ..(ignore_restraints, ignore_grab, check_immobilized, ignore_stasis)

/mob/living/simple_animal/z121_stand/start_pulling(atom/movable/target, state, force = pull_force, supress_message = FALSE, obj/item/item_override)
	if(is_manifested())
		return ..()

/mob/living/simple_animal/z121_stand/say(message, bubble_type, list/spans = list(), sanitize = TRUE, datum/language/language = null, ignore_spam = FALSE, forced = null, message_mode = null)
	if(!is_manifested())
		to_chat(src, span_notice("回归期间，你可以通过心声与本体交流。"))
		return
	return ..()

/mob/living/simple_animal/z121_stand/emote(act, m_type = null, message = null, intentional = FALSE, forced = FALSE, targetted = FALSE, custom_me = FALSE, anthro_noise = FALSE, travel = null, erp = FALSE)
	if(is_manifested())
		return ..()

#undef Z121_STAND_RANGE
#undef Z121_STAND_RECOVERY
#undef Z121_STAND_RECALLED
