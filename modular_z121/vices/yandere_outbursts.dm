// 只共享移动限制，不创建能拖行、扭断肢体或升级抓握的 /obj/item/grabbing。
/mob/living/carbon/human
	var/datum/z121_yandere_hold/z121_yandere_hold

/mob/living/carbon/human/start_pulling(atom/movable/AM, state, force = pull_force, supress_message = FALSE, obj/item/item_override)
	if(z121_yandere_hold)
		return FALSE
	return ..()

/datum/charflaw/yandere
	var/datum/z121_yandere_hold/active_hold

/datum/charflaw/yandere/proc/clear_outbursts()
	QDEL_NULL(active_hold)

/datum/charflaw/yandere/proc/start_reunion_hug(mob/living/carbon/human/H, mob/living/carbon/human/crush)
	if(!is_original_crush(crush) || !can_reach_person(H, crush) || !can_start_hold(H, crush))
		return FALSE
	new /datum/z121_yandere_hold(src, H, crush, TRUE)
	H.visible_message(span_notice("[H]一把抱紧了[crush]，久久不肯松手。"), span_warning("我死死抱住[crush]，怎么也不愿松手。"), ignored_mobs = list(crush))
	to_chat(crush, span_warning("[H]紧紧抱住了我。我可以用「挣脱」挣开。"))
	log_combat(H, crush, "因病娇恶习失控，重逢时紧抱了")
	return TRUE

/datum/charflaw/yandere/proc/can_start_hold(mob/living/carbon/human/H, mob/living/carbon/human/target)
	if(active_hold || in_breakdown() || H.z121_yandere_hold || target.z121_yandere_hold)
		return FALSE
	if(!H.can_resist() || !target.can_resist() || !z121_can_stay_held(H) || !z121_can_stay_held(target))
		return FALSE
	if(!(H.mobility_flags & MOBILITY_PULL) || (target.status_flags & GODMODE) || HAS_TRAIT(target, TRAIT_GRABIMMUNE) || COOLDOWN_TIMELEFT(target, broke_free))
		return FALSE
	return H.has_hand_for_held_index(1, TRUE) && H.has_hand_for_held_index(2, TRUE)

/proc/z121_can_stay_held(mob/living/carbon/human/person)
	if(QDELETED(person) || !isturf(person.loc) || person.client?.mob != person || person.mind?.current != person)
		return FALSE
	if(person.stat != CONSCIOUS || person.incapacitated() || person.surrendering || HAS_TRAIT(person, TRAIT_PARALYSIS))
		return FALSE
	if(person.control_object || person.remote_control || person.resisting || HAS_TRAIT(person, TRAIT_IN_FRENZY))
		return FALSE
	if(person.buckled || length(person.buckled_mobs) || person.throwing || person.pulling || person.pulledby || length(person.grabbedby))
		return FALSE
	return (person.mobility_flags & MOBILITY_MOVE) && (person.mobility_flags & MOBILITY_STAND)

/datum/z121_yandere_hold
	var/datum/charflaw/yandere/flaw
	var/mob/living/carbon/human/holder
	var/mob/living/carbon/human/target
	var/is_hug
	var/static/list/interrupt_signals = list(COMSIG_MOVABLE_MOVED, COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_LIVING_GRAB_SELF_ATTEMPT)

/datum/z121_yandere_hold/New(datum/charflaw/yandere/source_flaw, mob/living/carbon/human/H, mob/living/carbon/human/other, hug)
	..()
	flaw = source_flaw
	holder = H
	target = other
	is_hug = hug
	flaw.active_hold = src
	for(var/mob/living/carbon/human/person as anything in list(holder, target))
		person.z121_yandere_hold = src
		RegisterSignal(person, interrupt_signals, PROC_REF(interrupt))
		ADD_TRAIT(person, TRAIT_MOVEMENT_BLOCKED, REF(src))
	RegisterSignal(target, COMSIG_LIVING_RESIST, PROC_REF(break_free))
	START_PROCESSING(SSfastprocess, src)
	addtimer(CALLBACK(src, PROC_REF(interrupt)), is_hug ? (5 SECONDS) : (2 SECONDS))

/datum/z121_yandere_hold/proc/break_free()
	SIGNAL_HANDLER
	if(COOLDOWN_TIMELEFT(target, broke_free) < (1 SECONDS))
		COOLDOWN_START(target, broke_free, 1 SECONDS)
	target.visible_message(span_notice("[target]挣开了[holder]的双臂。"), span_notice("我挣开了[holder]的双臂。"))
	log_combat(target, holder, "挣脱了病娇恶习造成的[is_hug ? "紧抱" : "抓扯"]")
	qdel(src)

/datum/z121_yandere_hold/proc/interrupt()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_yandere_hold/process()
	if(QDELETED(flaw) || !flaw.is_current_owner(holder) || flaw.in_breakdown() || (is_hug && !flaw.is_original_crush(target)))
		qdel(src)
		return
	if(!z121_can_stay_held(holder) || !z121_can_stay_held(target) || HAS_TRAIT(target, TRAIT_GRABIMMUNE))
		qdel(src)
		return
	var/turf/here = holder.loc
	if(!here.Adjacent(target.loc))
		qdel(src)

/datum/z121_yandere_hold/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(flaw?.active_hold == src)
		flaw.active_hold = null
	if(target)
		UnregisterSignal(target, COMSIG_LIVING_RESIST)
	for(var/mob/living/carbon/human/person in list(holder, target))
		UnregisterSignal(person, interrupt_signals)
		if(person.z121_yandere_hold == src)
			person.z121_yandere_hold = null
		REMOVE_TRAIT(person, TRAIT_MOVEMENT_BLOCKED, REF(src))
	holder = null
	target = null
	flaw = null
	return ..()

/datum/charflaw/yandere/proc/ready_to_strike(mob/living/carbon/human/H)
	if(H.z121_yandere_hold || H.throwing || H.buckled || !(H.mobility_flags & MOBILITY_STAND) || HAS_TRAIT(H, TRAIT_PACIFISM))
		return FALSE
	if(!(H.mobility_flags & MOBILITY_USE) || H.surrendering || H.resisting || H.doing || H.control_object || H.remote_control || H.channeling_spell)
		return FALSE
	if(!H.has_hand_for_held_index(1, TRUE) || !H.has_hand_for_held_index(2, TRUE) || H.check_arm_grabbed(1) || H.check_arm_grabbed(2))
		return FALSE
	for(var/obj/item/held in H.held_items)
		if(held)
			return FALSE
	if(H.atkswinging || H.is_swinging() || H.client?.charging || H.dualwield_processing || H.dualwield_twoswing)
		return FALSE
	if(H.next_move > world.time || H.next_lmove > world.time || H.next_rmove > world.time || H.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	// 原版闪避的 aftermiss 会读取当事人当前的意图，绝不替换它或借用武器意图。
	return H.used_intent?.unarmed && !H.used_intent.masteritem

/datum/charflaw/yandere/proc/can_tackle(mob/living/carbon/human/rival)
	if(rival.buckled || rival.throwing || rival.IsKnockdown() || !(rival.mobility_flags & MOBILITY_STAND))
		return FALSE
	return (rival.status_flags & CANKNOCKDOWN) && !HAS_TRAIT(rival, TRAIT_STUNIMMUNE) && !HAS_TRAIT(rival, TRAIT_PUSHIMMUNE) && !rival.is_shove_knockdown_blocked()

// 独立意图仅供防守方判定。不走点击、武器、手套、武术连招或副手追击。
/datum/charflaw/yandere/proc/rival_defended(mob/living/carbon/human/H, mob/living/carbon/human/rival, punch)
	if(rival.has_status_effect(/datum/status_effect/buff/clash) && rival.get_active_held_item())
		rival.process_clash(H, rival.get_active_held_item())
		return TRUE
	if(rival.checkmiss(H))
		return TRUE
	var/datum/intent/unarmed/strike = punch ? new /datum/intent/unarmed/punch(H) : new /datum/intent/unarmed/grab(H)
	var/defended = rival.checkdefense(strike, H)
	qdel(strike)
	if(defended || rival.check_shields(H, 0, H.name, attack_type = UNARMED_ATTACK))
		return TRUE
	if(SEND_SIGNAL(rival, COMSIG_MOB_ATTACKED_BY_HAND, H, rival, null) & COMPONENT_HAND_NO_ATTACK)
		return TRUE
	return rival.check_block()

#define Z121_YANDERE_PUNCH 1
#define Z121_YANDERE_TACKLE 2
#define Z121_YANDERE_GRAB 3

/datum/charflaw/yandere/proc/can_attack_rival(mob/living/carbon/human/H, mob/living/carbon/human/rival)
	if(in_breakdown() || !can_reach_person(H, rival) || is_original_crush(rival))
		return FALSE
	return rival.mind && same_rival(rival.weak_reference, rival)

/datum/charflaw/yandere/proc/attack_rival(mob/living/carbon/human/H, mob/living/carbon/human/rival)
	if(!can_attack_rival(H, rival))
		return
	H.wiggle(rival)
	if(!ready_to_strike(H) || rival.z121_yandere_hold || (rival.status_flags & GODMODE) || !rival.get_bodypart(BODY_ZONE_CHEST) || !H.stamina_add(2, force_emote = FALSE))
		H.visible_message(span_warning("[H]猛地扑向[rival]，却扑了个空！"), span_warning("我冲向[rival]，却扑了个空！"))
		log_combat(H, rival, "因病娇恶习失控，扑向", addition = "无法安全徒手攻击，扑空")
		return
	var/list/actions = list(Z121_YANDERE_PUNCH)
	if(can_tackle(rival))
		actions += Z121_YANDERE_TACKLE
	if(can_start_hold(H, rival))
		actions += Z121_YANDERE_GRAB
	var/action = pick(actions)
	var/action_name = "出拳"
	if(action == Z121_YANDERE_TACKLE)
		action_name = "扑倒"
	else if(action == Z121_YANDERE_GRAB)
		action_name = "抓扯"
	var/result = resolve_rival_strike(H, rival, action)
	H.changeNext_move(CLICK_CD_QUICK)
	log_combat(H, rival, "因病娇恶习失控，尝试对其[action_name]", addition = result)

/datum/charflaw/yandere/proc/resolve_rival_strike(mob/living/carbon/human/H, mob/living/carbon/human/rival, action)
	rival.on_attacked_as_pacifist(H)
	if(rival_defended(H, rival, action == Z121_YANDERE_PUNCH))
		to_chat(H, span_warning("我没能碰到[rival]！"))
		return "攻击失手或被防住"
	// 防守反应可能改变位置、持物或控制权。落空后不重选目标和招式。
	if(!can_attack_rival(H, rival) || !ready_to_strike(H) || rival.z121_yandere_hold || (rival.status_flags & GODMODE))
		return "动作被打断"
	var/obj/item/bodypart/chest = rival.get_bodypart(BODY_ZONE_CHEST)
	if(!chest)
		return "无法够到躯干"
	switch(action)
		if(Z121_YANDERE_TACKLE)
			if(!can_tackle(rival))
				return "未能扑倒"
			var/datum/status_effect/incapacitating/knockdown/fall = rival.Knockdown(1 SECONDS)
			if(!fall)
				return "击倒被抵抗"
			fall.duration = min(fall.duration, world.time + (1 SECONDS))
			H.visible_message(span_danger("[H]猛地扑倒了[rival]！"), span_danger("我猛地扑倒了[rival]！"))
			return "扑倒成功"
		if(Z121_YANDERE_GRAB)
			if(!can_start_hold(H, rival) || (rival.has_status_effect(/datum/status_effect/buff/oiled) && !rival.is_limb_covered(chest) && prob(50)))
				return "未能抓住"
			new /datum/z121_yandere_hold(src, H, rival, FALSE)
			H.visible_message(span_danger("[H]一把攥住了[rival]的腰身！"), span_danger("我一把攥住了[rival]的腰身！"), ignored_mobs = list(rival))
			to_chat(rival, span_warning("[H]攥住了我的腰身！我可以用「挣脱」挣开。"))
			return "抓住躯干"
		if(Z121_YANDERE_PUNCH)
			var/blocked = rival.run_armor_check(BODY_ZONE_CHEST, "blunt", armor_penetration = PEN_NONE, damage = 10, blade_dulling = BCLASS_PUNCH, intdamfactor = 1)
			rival.lastattacker = H.real_name
			rival.lastattackerckey = H.ckey
			rival.lastattacker_weakref = WEAKREF(H)
			if(rival.mind)
				rival.mind.attackedme[H.real_name] = world.time
			if(!rival.apply_damage(10, BRUTE, chest, blocked))
				H.visible_message(span_warning("[H]一拳砸在[rival]胸前，没能伤到对方。"), span_warning("我这一拳没能伤到[rival]。"))
				return "出拳被护甲或减伤抵消"
			rival.got_attacked_effects(null, H)
			rival.on_hit_as_pacifist(H)
			H.visible_message(span_danger("[H]一拳砸中了[rival]的胸口！"), span_danger("我一拳砸中了[rival]的胸口！"))
			return "击中躯干，基础钝伤 10"

#undef Z121_YANDERE_PUNCH
#undef Z121_YANDERE_TACKLE
#undef Z121_YANDERE_GRAB
