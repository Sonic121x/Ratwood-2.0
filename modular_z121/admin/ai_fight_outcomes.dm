// 每次原生副手连击都会重新发起攻击信号，各自只结算一次。
/datum/z121_ai_fight
	var/datum/intent/outcome_intent
	var/obj/item/outcome_weapon
	var/datum/weakref/outcome_swing
	var/outcome_disrupted = FALSE
	var/outcome_defensive_parry = FALSE

/datum/z121_ai_fight/proc/begin_attack_outcome(datum/intent/intent, obj/item/weapon)
	if(!releasing || swing_interrupted || usr != fighter || !melee_intent(intent, weapon))
		return FALSE
	finish_attack_outcome()
	if(interrupt_attempt)
		record_cast_attack(interrupt_attempt)
	armor_attempt_number++
	outcome_intent = intent
	outcome_weapon = weapon
	return TRUE

/datum/z121_ai_fight/proc/finish_attack_outcome()
	if(continue_combat && enemy?.stat == DEAD)
		foe_died(primary_foe)
	// 致命反击可能在原生 apply_damage 返回前就结束代打。以此时已写入的真实损伤生成复盘。
	if(enemy && releasing && length(recent_attack_intents))
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
		if(attempt.applying_damage)
			attempt.confirm_damage(enemy)
		finish_followup_hit(attempt)
	finish_cast_impact()
	clear_equipment_watch()
	clear_armor_damage_watch()
	if(outcome_intent && releasing)
		// 受击已经打断了本次挥击时，随后出现的撤离预警不能改写原因。
		note_attack_result(outcome_disrupted ? "disrupted" : (swing_interrupted ? "interrupted" : "unknown"))
	clear_attack_outcome()

/datum/z121_ai_fight/proc/clear_attack_outcome()
	hobble_pending = FALSE
	outcome_intent = null
	outcome_weapon = null
	outcome_swing = null
	outcome_disrupted = FALSE
	outcome_defensive_parry = FALSE

/datum/z121_ai_fight/proc/observing_attack(atom/victim)
	return outcome_intent && releasing && !swing_interrupted && victim == enemy && usr == fighter && fighter.z121_combat_ai == src && fighter.used_intent == outcome_intent

/datum/z121_ai_fight/proc/confirm_attack_outcome(atom/victim, kind, zone)
	if(!observing_attack(victim))
		return
	return finalize_observed_outcome(kind, zone)

/datum/z121_ai_fight/proc/finalize_observed_outcome(kind, zone)
	clear_equipment_watch()
	note_attack_result(kind, zone)
	. = outcome_intent
	clear_attack_outcome()

// 只绑定本次原生出手新建的可打断前摇。上一击的状态会在出手后短暂保留。
/datum/status_effect/swingdelay/disrupt/on_apply()
	. = ..()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(!. || !session?.outcome_weapon || !session.observing_attack(session.enemy))
		return
	if(session.interruptible_swing(session.outcome_intent))
		session.outcome_swing = WEAKREF(src)

// 在原生防御判定把前摇打断的当拍记下结果，避免攻击协程恢复时状态已过期。
/mob/living/carbon/human/checkdefense(datum/intent/intenty, mob/living/attacker)
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(!swing_state || !session?.outcome_swing || session.swing_interrupted)
		return ..()
	var/datum/status_effect/swingdelay/disrupt/swing = session.outcome_swing.resolve()
	if(!swing || swing.is_disrupted())
		return ..()
	. = ..()
	if(z121_combat_ai == session && session.outcome_swing?.resolve() == swing && swing.is_disrupted())
		session.outcome_disrupted = TRUE

// 原生在前摇后用 CanReach（武器）或目标的 Adjacent（徒手）复核距离。
// 只拦本次 AI 实际出手，不能把中断算作射程失误，也不能影响一般的相邻查询。
/datum/z121_ai_fight/proc/block_interrupted_swing(atom/victim, obj/item/weapon)
	if(!releasing || usr != fighter || victim != enemy || !outcome_intent || fighter.used_intent != outcome_intent || weapon != outcome_weapon)
		return FALSE
	if(can_resolve_swing(victim))
		return FALSE
	swing_interrupted = TRUE
	return TRUE

/mob/living/carbon/human/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(tool && !view_only && session?.block_interrupted_swing(ultimate_target, tool))
		return FALSE
	. = ..()
	// 原生在前摇后清除 swing_state，再核对本次活物攻击的可达性。只旁听失败回执，
	// 等对应武器的 afterattack 确认此次挥击已结束，排除选招预览、受击打断和原生闪避。
	if(!. && tool && !view_only && !swing_state && ishuman(ultimate_target))
		var/mob/living/carbon/human/defender = ultimate_target
		var/datum/z121_ai_fight/observer = defender.z121_combat_ai
		if(observer?.duel_stepped && observer.enemy == src && observer.observed_victim?.resolve() == defender && observer.observed_weapon?.resolve() == tool)
			if(used_intent && observer.observed_intent?.resolve() == used_intent && world.time >= observer.observed_swing_at + used_intent.swingdelay && observer.can_observe_enemy())
				observer.escaped_reach_failed = TRUE
	if(. || !tool || view_only || session?.outcome_weapon != tool || z != ultimate_target?.z || !session.observing_attack(ultimate_target))
		return
	var/distance = get_dist(src, ultimate_target)
	if(distance > session.outcome_intent.reach)
		session.confirm_attack_outcome(ultimate_target, "range")
	else if(distance > 0 && isturf(loc) && isturf(ultimate_target.loc) && !session.attack_lane_clear(loc, ultimate_target.loc, session.outcome_intent))
		session.confirm_attack_outcome(ultimate_target, "blocked")

/mob/living/carbon/human/Adjacent(atom/neighbor)
	if(!isliving(usr) || QDELETED(usr))
		return ..()
	var/datum/z121_ai_fight/session = usr.z121_combat_ai
	if(usr == neighbor && session?.outcome_intent?.unarmed && session.block_interrupted_swing(src, null))
		return FALSE
	. = ..()
	if(. || usr != neighbor || z != neighbor?.z || get_dist(src, neighbor) <= 1)
		return
	if(session?.outcome_intent?.unarmed)
		session.confirm_attack_outcome(src, "range")

// 人形目标在精准命中、部位存在、姿势及格挡判定后，以实际部位查询护甲；
// 此时尚未施加伤害，也能记录最终一击。护甲承伤仍属于命中。
/mob/living/carbon/human/run_armor_check(def_zone, attack_flag = "blunt", absorb_text, soften_text, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff = FALSE)
	if(!isliving(usr) || QDELETED(usr))
		return ..()
	var/datum/z121_ai_fight/session = usr.z121_combat_ai
	var/datum/intent/strike
	if(session?.outcome_intent && istext(def_zone) && isnum(damage) && used_weapon == session.outcome_weapon && blade_dulling == session.outcome_intent.blade_class && (used_weapon || (attack_flag == "blunt" && intdamfactor == session.outcome_intent.intent_intdamage_factor)))
		strike = session.confirm_attack_outcome(src, "hit", def_zone)
		if(strike)
			z121_dummy_safety?.record_strike(session, strike)
			var/rating = session.watch_armor_layers(def_zone, attack_flag, session.recent_attack_intents[length(session.recent_attack_intents)], strike)
			session.record_hit_context(def_zone, rating)
	. = ..()
	if(z121_combat_ai && istext(def_zone) && isnum(damage) && damage > 0 && isliving(usr) && usr != src && used_weapon && usr.used_intent?.masteritem == used_weapon && blade_dulling == usr.used_intent?.blade_class)
		z121_combat_ai.group_received(usr, FALSE)
	if(z121_combat_ai && istext(def_zone) && isnum(damage) && damage > 0 && . >= damage)
		z121_combat_ai.observe_shield_absorb(usr, used_weapon, def_zone, attack_flag, blade_dulling)
	if(strike && !QDELETED(session))
		session.clear_equipment_watch()
		session.watch_armor_damage(strike, def_zone, armor_penetration, ., attack_flag, damage)

// 怪物的查询使用物种自有部位表，人形部位的命中统计不适用。
/mob/living/simple_animal/run_armor_check(def_zone, attack_flag = "blunt", absorb_text, soften_text, armor_penetration = PEN_NONE, penetrated_text, damage, blade_dulling, intdamfactor, used_weapon, pen_info, no_debuff = FALSE)
	if(!isliving(usr) || QDELETED(usr))
		return ..()
	var/datum/z121_ai_fight/session = usr.z121_combat_ai
	var/datum/intent/strike
	if(session?.outcome_intent && isnum(damage) && used_weapon == session.outcome_weapon && isnull(def_zone) && attack_flag == (used_weapon ? session.outcome_intent.blade_class : session.outcome_intent.item_d_type))
		strike = session.confirm_attack_outcome(src, "hit")
		if(strike)
			session.record_hit_context(null, session.animal_armor_rating(attack_flag))
	. = ..()
	if(strike && !QDELETED(session))
		session.watch_armor_damage(strike, null, armor_penetration, ., attack_flag, damage)

// aftermiss 也会由成功闪避调用，直接读取目标的失准判定才能区分这两个结果。
/mob/living/carbon/checkmiss(mob/living/user)
	var/datum/z121_ai_fight/session = user?.z121_combat_ai
	if(session?.guard_kick && session.enemy == src && !session.guard_kick_still_valid())
		return TRUE
	. = ..()
	if(.)
		user?.z121_combat_ai?.confirm_attack_outcome(src, "miss")

/mob/living/simple_animal/checkmiss(mob/living/user)
	. = ..()
	if(.)
		user?.z121_combat_ai?.confirm_attack_outcome(src, "miss")

/mob/living/carbon/human/lying_attack_check(mob/living/attacker, obj/item/weapon)
	. = ..()
	var/datum/z121_ai_fight/session = attacker?.z121_combat_ai
	if(!. && session && weapon == session.outcome_weapon)
		session.confirm_attack_outcome(src, "miss")

// 普通招架与本地加成招架都会在选定防具并支付耐力后返回这里。
// 后续耗盾由 attempt_parry 原生结算，仍由其现有回执记录一次被招架。
/mob/living/carbon/human/do_parry(obj/item/weapon, parrydrain, mob/living/attacker)
	var/balance_before = max_stamina - stamina
	var/fatigue_before = last_fatigued
	. = ..()
	z121_combat_ai?.paid_parry(balance_before, fatigue_before)
	if(. && z121_combat_ai && attacker)
		z121_combat_ai.group_defended(attacker)
		if(weapon && attacker != z121_combat_ai.enemy)
			z121_combat_ai.dummy_record?.parried_with(weapon)
	if(. && weapon && z121_combat_ai?.enemy == attacker && attacker)
		z121_combat_ai.finish_exchange("招架")
		z121_combat_ai.record_parrying_item(weapon)
	if(!.)
		return
	var/datum/z121_ai_fight/session = attacker?.z121_combat_ai
	if(session?.observing_attack(src) && session.can_observe_enemy())
		// 只在 do_parry 成功并公开发出「反击」提示后分类，不预读对方姿态。
		session.outcome_defensive_parry = istype(rmb_intent, /datum/rmb_intent/riposte)
		if(!istype(weapon, /obj/item/rogueweapon/shield))
			return
		session.recap_shield_parries++
		session.record_equipment_resistance(weapon)
		session.watch_equipment(weapon, session.outcome_intent)

/mob/living/simple_animal/attempt_parry(datum/intent/intenty, mob/living/attacker)
	. = ..()
	if(.)
		attacker?.z121_combat_ai?.confirm_attack_outcome(src, "parry")

// 树精和「世界」从自己的招架流程直接进入这里；同一击只接受第一次确切结果。
/mob/living/simple_animal/do_unarmed_parry(parrydrain, mob/living/attacker)
	. = ..()
	if(.)
		attacker?.z121_combat_ai?.confirm_attack_outcome(src, "parry")

/mob/living/carbon/attempt_dodge(datum/intent/intenty, mob/living/attacker)
	// 原生闪避会先移动再返回成功。双方在移动前核实攻击线，移动后只核对该次交锋是否仍有效。
	var/datum/z121_ai_fight/session = z121_combat_ai
	var/turf/previous = session && !session.dummy_level?.basic && session.enemy == attacker && !session.is_searching() ? get_turf(src) : null
	var/turf/contact = previous ? session.last_seen_tile : null
	var/sequence = (session && attacker && session.enemy == attacker && session.mutual_exchange()) ? session.retreat_id : null
	var/datum/z121_ai_fight/attacking = attacker?.z121_combat_ai
	var/attack_sequence
	if(attacking && !isnull(attacking.retreated_at) && attacking.observing_attack(src) && length(attacking.recent_attack_intents))
		var/datum/z121_melee_attempt/attempt = attacking.recent_attack_intents[length(attacking.recent_attack_intents)]
		if(attempt.exchange_id == attacking.retreat_id && attacking.mutual_exchange())
			attack_sequence = attempt.exchange_id
	. = ..()
	if(.)
		session?.group_defended(attacker)
		if(contact && session == z121_combat_ai && !QDELETED(session) && !session.is_searching() && isturf(loc) && z == previous.z && previous != loc)
			session.note_spacing_move(previous, loc, contact, "原生闪避", TRUE)
		if(sequence && !QDELETED(session) && session == z121_combat_ai)
			session.finish_exchange("闪避", sequence, before_dodge = TRUE)
		if(attack_sequence && !QDELETED(attacking) && attacker?.z121_combat_ai == attacking)
			attacking.finish_exchange("对方闪避", attack_sequence, before_dodge = TRUE)
		attacker?.z121_combat_ai?.confirm_attack_outcome(src, "dodge")

/mob/living/simple_animal/attempt_dodge(datum/intent/intenty, mob/living/attacker)
	. = ..()
	if(.)
		attacker?.z121_combat_ai?.confirm_attack_outcome(src, "dodge")
