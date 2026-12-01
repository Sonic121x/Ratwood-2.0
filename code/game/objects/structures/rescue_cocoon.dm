/// Player-woven rescue silk; deliberately independent of the Mire Lurker cocoon.
/obj/structure/spider/rescue_cocoon
	name = "救护丝茧"
	desc = "层层蛛丝贴身包裹着伤者，托住身体。可以用利剪剪出开口，也可以用力将茧打破。"
	icon = 'icons/roguetown/misc/rescue_cocoon.dmi'
	icon_state = "intact"
	max_integrity = 40
	resistance_flags = FLAMMABLE
	static_debris = list(/obj/item/natural/silk = 1)
	/// Patient enclosed by this cocoon; retained as a corpse if they die inside.
	var/mob/living/occupant
	/// Whether the cocoon has become a spent shell and no longer contains a patient.
	var/opened = FALSE
	/// Prevents overlapping escape attempts by the occupant.
	var/struggling = FALSE
	/// Interval between the occupant's two-second treatment ticks.
	COOLDOWN_DECLARE(treatment_cooldown)
	/// Limits healing sensations to at most one message every 45 seconds.
	COOLDOWN_DECLARE(sensation_cooldown)
	/// Groups extinguishing notices from several fire effects igniting together.
	COOLDOWN_DECLARE(smother_notice_cooldown)
	/// Tracks consciousness transitions so regaining awareness has its own message.
	var/was_conscious = FALSE
	/// Brute and burn healing per treatment tick: six of each per minute.
	var/healing_amount = 0.2
	/// Blood restored per treatment tick: sixty blood per minute.
	var/blood_recovery = 2
	/// Oxygen damage removed per treatment tick.
	var/oxygen_recovery = 4

/obj/structure/spider/rescue_cocoon/proc/enclose(mob/living/patient)
	if(opened || occupant || QDELETED(patient) || patient.stat == DEAD || !isturf(patient.loc) || patient.buckled || length(patient.buckled_mobs))
		return FALSE
	occupant = patient
	if(!patient.forceMove(src) || patient.loc != src)
		occupant = null
		return FALSE
	if(patient.on_fire && !smother_flames())
		return FALSE
	was_conscious = patient.stat == CONSCIOUS
	RegisterSignal(patient, COMSIG_LIVING_DEATH, PROC_REF(on_patient_death))
	RegisterSignal(patient, COMSIG_PARENT_QDELETING, PROC_REF(on_patient_deleted))
	RegisterSignal(patient, COMSIG_LIVING_IGNITED, PROC_REF(on_patient_ignited))
	ADD_TRAIT(patient, TRAIT_SILK_COMPRESSION, REF(src))
	if(patient.get_bleed_rate())
		to_chat(patient, span_notice("蛛丝紧紧压住伤口。伤口仍然敞着，血流却缓了下来。"))
	COOLDOWN_START(src, treatment_cooldown, 2 SECONDS)
	START_PROCESSING(SSobj, src)
	return TRUE

/obj/structure/spider/rescue_cocoon/proc/on_patient_ignited()
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, PROC_REF(smother_flames))

/obj/structure/spider/rescue_cocoon/proc/smother_flames()
	if(QDELETED(src) || opened || QDELETED(occupant) || occupant.loc != src || !occupant.on_fire)
		return FALSE
	occupant.extinguish_mob()
	if(occupant.on_fire)
		// Preserve the game's unextinguishable-fire rule without trapping its victim.
		to_chat(occupant, span_warning("蛛丝压不住火势，丝茧被烧裂了。"))
		open_cocoon("smashed")
		return FALSE
	if(!COOLDOWN_TIMELEFT(src, smother_notice_cooldown))
		COOLDOWN_START(src, smother_notice_cooldown, 1 SECONDS)
		to_chat(occupant, span_notice("裹住你的蛛丝闷熄了身上的火焰。"))
	return TRUE

/obj/structure/spider/rescue_cocoon/proc/on_patient_death()
	SIGNAL_HANDLER
	REMOVE_TRAIT(occupant, TRAIT_SILK_COMPRESSION, REF(src))
	STOP_PROCESSING(SSobj, src)

/obj/structure/spider/rescue_cocoon/proc/on_patient_deleted()
	SIGNAL_HANDLER
	clear_patient()
	opened = TRUE
	icon_state = "snipped"
	desc = "一只空茧，原本托住伤者的蛛丝松垮垮地垂在开口四周。"

/obj/structure/spider/rescue_cocoon/proc/clear_patient()
	STOP_PROCESSING(SSobj, src)
	if(occupant)
		UnregisterSignal(occupant, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING, COMSIG_LIVING_IGNITED))
		REMOVE_TRAIT(occupant, TRAIT_SILK_COMPRESSION, REF(src))
	occupant = null

/obj/structure/spider/rescue_cocoon/Exited(atom/movable/gone, atom/new_loc)
	. = ..()
	if(gone == occupant)
		clear_patient()
		if(!opened)
			open_cocoon("snipped")

/obj/structure/spider/rescue_cocoon/Exit(atom/movable/leaving)
	if(leaving == occupant && !opened)
		return FALSE
	return ..()

/obj/structure/spider/rescue_cocoon/process()
	if(QDELETED(occupant) || occupant.loc != src || opened)
		clear_patient()
		return
	if(occupant.stat == DEAD)
		on_patient_death()
		return
	if(COOLDOWN_TIMELEFT(src, treatment_cooldown))
		return
	COOLDOWN_START(src, treatment_cooldown, 2 SECONDS)
	if(occupant.stat == CONSCIOUS && !was_conscious)
		to_chat(occupant, span_notice("你在蛛丝的包裹中清醒过来。层层蛛丝托住身体，随着每一次呼吸微微起伏。"))
	was_conscious = occupant.stat == CONSCIOUS
	if(occupant.construct)
		return
	var/brute_before = occupant.getBruteLoss()
	var/burn_before = occupant.getFireLoss()
	occupant.adjustBruteLoss(-healing_amount)
	occupant.adjustFireLoss(-healing_amount)
	occupant.adjustOxyLoss(-oxygen_recovery)
	if(iscarbon(occupant))
		var/mob/living/carbon/patient = occupant
		if(!(NOBLOOD in patient.dna?.species?.species_traits) && patient.get_blood_volume() < BLOOD_VOLUME_NORMAL)
			patient.set_blood_volume(min(BLOOD_VOLUME_NORMAL, patient.get_blood_volume() + blood_recovery))
	if(COOLDOWN_TIMELEFT(src, sensation_cooldown))
		return
	var/list/sensations = list()
	if(occupant.getBruteLoss() < brute_before)
		sensations += "蛛丝稳稳托住伤处，疼痛稍稍缓解了。"
	if(occupant.getFireLoss() < burn_before)
		sensations += "丝下的灼伤泛起些许凉意，火辣辣的刺痛也减轻了。"
	if(length(sensations))
		to_chat(occupant, span_notice(pick(sensations)))
		COOLDOWN_START(src, sensation_cooldown, 45 SECONDS)

/obj/structure/spider/rescue_cocoon/proc/escape_time(mob/living/patient)
	return max(0, 30 SECONDS * (1 - max(0, patient.STASTR - 10) * 0.1))

/obj/structure/spider/rescue_cocoon/container_resist(mob/living/user)
	if(user != occupant || opened || struggling || user.incapacitated(ignore_restraints = TRUE))
		return
	if(is_species(user, /datum/species/arachnid) || user.has_status_effect(/datum/status_effect/buff/spider_speak))
		visible_message(span_notice("[user]熟练地拨开丝层，从[src]里钻了出来。"), ignored_mobs = list(user))
		to_chat(user, span_notice("你摸到蛛丝的松动处，熟练地将它拨开。"))
		open_cocoon("snipped")
		return
	struggling = TRUE
	var/delay = escape_time(user)
	to_chat(user, span_notice("你撑住蛛丝，开始把缠绕的丝层一点点拨开。大约要花[DisplayTimeText(delay)]。"))
	visible_message(span_notice("[src]晃动起来，里面的人正试图挣开蛛丝。"), ignored_mobs = list(user))
	var/finished = do_after(user, delay, needhand = FALSE, target = src)
	if(QDELETED(src))
		return
	struggling = FALSE
	if(user != occupant || opened || QDELETED(user))
		return
	if(!finished || user.incapacitated(ignore_restraints = TRUE))
		to_chat(user, span_notice("你停止挣扎，层层蛛丝重新贴紧身体。"))
		return
	to_chat(user, span_notice("你终于撑开了层层蛛丝，茧上露出一个开口。"))
	open_cocoon("snipped")

/obj/structure/spider/rescue_cocoon/proc/open_cocoon(open_state)
	if(opened)
		return FALSE
	opened = TRUE
	icon_state = open_state
	name = "敞开的救护丝茧"
	desc = open_state == "smashed" ? "丝茧已经塌了。托住它的丝层被扯断，只剩一团皱巴巴的残壳。" : "茧壁上有一道整齐的开口，分开的蛛丝松垂在两旁。"
	var/mob/living/patient = occupant
	clear_patient()
	if(patient && !QDELETED(patient))
		patient.forceMove(get_turf(src))
		if(patient.stat != DEAD)
			if(open_state == "smashed")
				to_chat(patient, span_warning("身边的蛛丝撕裂了，托住身体的力道骤然消失。"))
			else
				to_chat(patient, span_notice("蛛丝沿开口分开，身体四周的压力消退了。"))
	// Leave a spent shell; a later snip or blow can harvest it.
	obj_integrity = max_integrity
	obj_destroyed = FALSE
	return TRUE

/obj/structure/spider/rescue_cocoon/attacked_by(obj/item/tool, mob/living/user)
	if(user.used_intent?.type != /datum/intent/snip)
		return ..()
	var/was_open = opened
	var/snip_time = max(1, 5 SECONDS - user.get_skill_level(/datum/skill/craft/sewing) * 1 SECONDS)
	user.visible_message(span_notice("[user]开始剪开[src]的丝层。"))
	if(occupant && occupant.stat != DEAD)
		to_chat(occupant, span_notice("蛛丝被轻轻扯动，有人正在茧上剪出开口。"))
	if(!do_after(user, snip_time, target = src) || QDELETED(src) || opened != was_open)
		return TRUE
	if(!opened)
		visible_message(span_notice("[user]分开剪断的丝层，在[src]上开了一道口子。"))
		open_cocoon("snipped")
	else
		for(var/i in 1 to rand(1, 2))
			new /obj/item/natural/silk(get_turf(src))
		user.mind?.add_sleep_experience(/datum/skill/craft/sewing, user.STAINT / 2)
		qdel(src)
	playsound(user, 'sound/items/flint.ogg', 100, TRUE)
	return TRUE

/obj/structure/spider/rescue_cocoon/obj_destruction(damage_flag)
	if(!opened)
		visible_message(span_warning("[src]裂开了，层层蛛丝随之塌落。"))
		open_cocoon("smashed")
		return
	return ..()

/obj/structure/spider/rescue_cocoon/Destroy()
	var/turf/release_turf = get_turf(src)
	clear_patient()
	for(var/atom/movable/contained as anything in contents)
		contained.forceMove(release_turf)
	return ..()
