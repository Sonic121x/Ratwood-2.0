// 每次原生副手连击都会重新发起攻击信号，各自只结算一次。
/datum/z121_ai_fight
	var/datum/intent/outcome_intent
	var/obj/item/outcome_weapon
	var/datum/weakref/outcome_swing
	var/outcome_disrupted = FALSE
	var/outcome_defensive_parry = FALSE

// 入口拦截和原生回执认同一次出手。只有本次突围按下的空手推搡例外，不扩大日常普攻候选。
/datum/z121_ai_fight/proc/submitted_melee_intent(datum/intent/intent, obj/item/weapon)
	if(!weapon && intent?.type == INTENT_DISARM && intent == pressed_intent && rest_control_plan?["intent"] == intent)
		return TRUE
	return melee_intent(intent, weapon)

/datum/z121_ai_fight/proc/begin_attack_outcome(datum/intent/intent, obj/item/weapon)
	if(!releasing || swing_interrupted || usr != fighter || !submitted_melee_intent(intent, weapon))
		return FALSE
	// 归属只在新出手时核对，已提交挥击的命中回执可晚于暂停或手动接管。
	if(player && strike_control_revision != control_revision)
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

// 防守回执只归入实际目击的定向挥击，不把顺势劈、第三人或同拍另一把武器混进来。
/datum/z121_ai_fight/proc/pending_weapon_defense(mob/living/attacker, datum/intent/incoming)
	return observed_defense_pending && attacker == enemy && incoming?.masteritem && observed_weapon?.resolve() == incoming.masteritem && observed_intent?.resolve() == incoming

// 脱距、失准等均有独立回执。没有收到结果的起手不归类为防守失败。
/datum/z121_ai_fight/proc/bind_no_defense(reason)
	observed_defense_pending = FALSE
	bind_defense_skips[reason]++
	finish_early_bind(reason)
	finish_bind_window()

/datum/z121_ai_fight/proc/defense_entry_block(datum/intent/incoming, mob/living/attacker = enemy)
	if(fighter.stat)
		return "失去意识"
	if(!(fighter.mobility_flags & MOBILITY_MOVE))
		return "移动资格缺失（[mobility_block_reason() || "原因未确认"]）"
	if(!fighter.cmode || (!fighter.mob_can_parry && !fighter.mob_can_dodge))
		return "未开启或无法防御"
	if(fighter.channeling_spell?.blocks_defense_while_channeling || (fighter.client?.charging && fighter.used_intent?.tranged && !fighter.used_intent.tshield))
		return "引导或蓄力限制"
	if(world.time < dummy_level?.open_until)
		return "人偶反击保护期"
	if(fighter.d_intent == INTENT_PARRY)
		if(!incoming.parriable_intent)
			return "来招不可招架"
		if(!defense_available())
			return "抓握或防御受限"
		if(!can_parry_incoming(incoming, attacker = attacker))
			return "招架冷却、朝向或资格不足"
	else if(fighter.d_intent == INTENT_DODGE)
		if(!incoming.dodgeable_intent)
			return "来招不可闪避"
		if(!fighter.mob_can_dodge || fighter.legcuffed || fighter.dodge_sanity || fighter.stamina >= fighter.max_stamina)
			return "闪避资格不足"
		if(!attacker.dualwield_twoswing && world.time < fighter.last_dodge + fighter.dodgetime)
			return "闪避冷却"
	else
		return "未选择防御"

// 普通交缠在 do_parry 之前返回。易伤时还可能绕过 attempt_parry，故只在共同的
// checkdefense 出口确认本击新建的占优状态，按原生实际回填的疲劳差记账。
/datum/z121_ai_fight/proc/confirm_bind(mob/living/attacker, datum/intent/incoming, predicted, previous)
	bind_successes++
	var/restored = max(0, previous - fighter.stamina)
	bind_stamina += restored
	if(restored > 0)
		if(recovering_stamina || previous >= fighter.max_stamina * 0.4)
			rest_bind_refunds++
			rest_bind_restored += restored
		note_defense_refund(attacker, "交缠", restored)
	if(predicted)
		bind_predicted_hits++
		if(early_bind_prepared)
			early_bind_hits++
	var/result = predicted ? (early_bind_prepared ? "提前预选成功" : "预判成功") : "自然触发"
	dummy_record?.event("武器交缠", "[result]，实际恢复 [round(restored, 0.1)] 点耐力")
	group_defended(attacker)
	confirm_incoming_round(attacker, "交缠")
	if(attacker != enemy)
		return
	finish_exchange("武器交缠")
	if(!dummy_level?.basic && !is_searching() && can_observe_enemy())
		if(new_root_attempt == world.time && !(enemy.mobility_flags & MOBILITY_MOVE))
			var/atom/marker = pursuit_marker(STATUS_EFFECT_IMMOBILIZED)
			if(marker)
				bind_root = WEAKREF(marker)
				bind_root_until = world.time + 0.3 SECONDS
		counter_ready = TRUE
		record_enemy_recovery(incoming)
		schedule_extra_turn(urgent = TRUE)
	var/datum/z121_practice_round/combat_dummy/practice = duel
	if(istype(practice))
		practice.record_miss(attacker, incoming, "bind")

// 提前预选只归属下一轮的同一件武器和同招首击。即使副手或其他对手碰巧交缠，也只能算自然触发。
/datum/z121_ai_fight/proc/early_bind_matches(datum/intent/incoming)
	if(!early_bind_prepared || world.time > bind_window_at || !melee_observer_active() || attack_unresolved() || fighter.zone_selected != early_bind.landed_zone)
		return FALSE
	if(!early_bind.bind_round.current_for(src) || primary_foe?.incoming_round?.extra || melee_contact_id(enemy) != early_bind.bind_round.id + 1)
		return FALSE
	return early_bind.attacker_ref.resolve() == enemy && early_bind.weapon_ref.resolve() == incoming.masteritem && early_bind.bind_intent_type == incoming.type && can_observe_enemy()

// 在原生防御判定把前摇打断的当拍记下结果，避免攻击协程恢复时状态已过期。
/mob/living/carbon/human/checkdefense(datum/intent/intenty, mob/living/attacker)
	var/datum/z121_ai_fight/session = z121_combat_ai
	if(!session)
		return ..()
	var/datum/status_effect/swingdelay/disrupt/swing
	if(swing_state && !session.swing_interrupted)
		swing = session.outcome_swing?.resolve()
		if(swing?.is_disrupted())
			swing = null
	var/observed = session.pending_weapon_defense(attacker, intenty)
	if(observed)
		session.observed_defense_pending = FALSE
	var/datum/z121_fight_foe/receipt
	var/track_contact = session.is_admin_pilot() || (!session.duel && isanimal(attacker) && session.uses_rest_footwork())
	if(track_contact && attacker?.used_intent == intenty && session.melee_contact_id(attacker) && session.melee_observer_active() && session.group_can_see(attacker))
		receipt = session.foe_entry(attacker)
		if(receipt.incoming_round.defense_checked)
			receipt = null
		else
			receipt.incoming_round.defense_checked = TRUE
	var/blocked = (observed || receipt) ? session.defense_entry_block(intenty, attacker) : null
	var/immobilized = receipt && !(mobility_flags & MOBILITY_MOVE) && has_status_effect(STATUS_EFFECT_IMMOBILIZED)
	var/predicted = observed && session.bind_window_zone && session.bind_window_zone == zone_selected && !session.bind_window_block && world.time <= session.bind_window_at + world.tick_lag && !session.attack_unresolved()
	if(observed && session.early_bind)
		predicted = session.early_bind_matches(intenty)
	var/had_bind = has_status_effect(/datum/status_effect/buff/weapon_binded)
	var/previous = stamina
	. = ..()
	if(QDELETED(session) || z121_combat_ai != session)
		return
	if(swing && session.outcome_swing?.resolve() == swing && swing.is_disrupted())
		session.outcome_disrupted = TRUE
		blocked = "自身挥击被打断"
	if(!QDELETED(receipt))
		if(. || !blocked)
			receipt.incoming_totals["进入防御"]++
		else
			receipt.incoming_totals[immobilized ? "定身未判定" : "防御受限"]++
		if(. && isanimal(attacker))
			session.confirm_incoming_round(attacker, "防住兽击")
	var/bound = . && !had_bind && has_status_effect(/datum/status_effect/buff/weapon_binded)
	if(bound)
		session.confirm_bind(attacker, intenty, predicted, previous)
	if(observed)
		if(blocked && !.)
			session.bind_no_defense(blocked)
		else
			session.finish_bind_window(bound && predicted)

// 原生在前摇后用 CanReach（武器）或目标的 Adjacent（徒手）复核距离。
// 只拦本次 AI 实际出手，不能把中断算作射程失误，也不能影响一般的相邻查询。
/datum/z121_ai_fight/proc/block_interrupted_swing(atom/victim, obj/item/weapon)
	if(!releasing || usr != fighter || victim != enemy || !outcome_intent || fighter.used_intent != outcome_intent || weapon != outcome_weapon)
		return FALSE
	if(can_resolve_swing(victim, committed = TRUE))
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
		if(observer?.pending_weapon_defense(src, used_intent) && used_intent.masteritem == tool)
			observer.bind_no_defense("来招未通过触及检查")
		if(observer && observer.enemy == src && observer.observed_victim?.resolve() == defender && observer.observed_weapon?.resolve() == tool)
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
	var/datum/z121_ai_fight/defender = z121_combat_ai
	var/pilot_weapon = defender?.is_admin_pilot() && defender.pilot_can_act() && isitem(used_weapon) && istext(def_zone) && isnum(damage) && damage > 0
	var/valid_user = isliving(usr) && !QDELETED(usr)
	if(!valid_user && !pilot_weapon)
		return ..()
	var/datum/z121_ai_fight/session = valid_user ? usr.z121_combat_ai : null
	var/datum/intent/strike
	if(session?.outcome_intent && istext(def_zone) && isnum(damage) && used_weapon == session.outcome_weapon && blade_dulling == session.outcome_intent.blade_class && (used_weapon || (attack_flag == "blunt" && intdamfactor == session.outcome_intent.intent_intdamage_factor)))
		strike = session.confirm_attack_outcome(src, "hit", def_zone)
		if(strike)
			z121_dummy_safety?.record_strike(session, strike)
			var/rating = session.watch_armor_layers(def_zone, attack_flag, session.recent_attack_intents[length(session.recent_attack_intents)], strike)
			session.record_hit_context(def_zone, rating)
	. = ..()
	if(pilot_weapon)
		var/obj/item/contact_weapon = used_weapon
		if(!QDELETED(defender) && defender == z121_combat_ai && !QDELETED(contact_weapon))
			defender.pilot_armor_contact(contact_weapon, def_zone, attack_flag, blade_dulling, .)
	else if(z121_combat_ai && istext(def_zone) && isnum(damage) && damage > 0)
		if(isliving(usr) && usr != src && used_weapon && usr.used_intent?.masteritem == used_weapon && blade_dulling == usr.used_intent?.blade_class)
			z121_combat_ai.group_received(usr, FALSE)
		if(. >= damage)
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
	// 原生失准内的 aftermiss 会同步清理观察状态，先匹配当前来招，返回后再按结果记账。
	var/datum/z121_ai_fight/observer = z121_combat_ai
	var/observed = observer?.pending_weapon_defense(user, user?.used_intent)
	. = ..()
	if(.)
		user?.z121_combat_ai?.confirm_attack_outcome(src, "miss")
		if(observed && !QDELETED(observer) && z121_combat_ai == observer && observer.enemy == user)
			observer.bind_no_defense("来招失准")

/mob/living/simple_animal/checkmiss(mob/living/user)
	. = ..()
	if(.)
		user?.z121_combat_ai?.confirm_attack_outcome(src, "miss")

/mob/living/carbon/human/lying_attack_check(mob/living/attacker, obj/item/weapon)
	. = ..()
	// 持械普攻的部位检查在 checkdefense 之后，不能归为未进入防御。
	var/datum/z121_ai_fight/session = attacker?.z121_combat_ai
	if(!. && session && weapon == session.outcome_weapon)
		session.confirm_attack_outcome(src, "miss")

// 普通招架与本地加成招架都会在选定防具并支付耐力后返回这里。
// 后续耗盾由 attempt_parry 原生结算，仍由其现有回执记录一次被招架。
/mob/living/carbon/human/do_parry(obj/item/weapon, parrydrain, mob/living/attacker)
	var/balance_before = max_stamina - stamina
	var/fatigue_before = last_fatigued
	var/datum/z121_ai_fight/observer = z121_combat_ai
	var/previous_pool = observer?.mark_stamina("招架")
	. = ..()
	observer?.mark_stamina(previous_pool)
	z121_combat_ai?.paid_parry(balance_before, fatigue_before)
	if(. && z121_combat_ai && attacker)
		if(has_status_effect(/datum/status_effect/buff/weapon_binded))
			z121_combat_ai.bind_parries++
		z121_combat_ai.group_defended(attacker)
		z121_combat_ai.confirm_incoming_round(attacker, "招架")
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
	var/spent_before = stamina
	var/fatigue_before = last_fatigued
	// 闪避会改变位置和可见性。移动前核对本轮近战，其他类型的闪避不发放防守步。
	var/dodge_round = session?.melee_contact_id(attacker)
	if(dodge_round && !session.group_can_see(attacker))
		dodge_round = null
	var/turf/previous = session && !session.dummy_level?.basic && session.enemy == attacker && !session.is_searching() ? get_turf(src) : null
	var/turf/contact = previous ? session.last_seen_tile : null
	var/sequence = (session && attacker && session.enemy == attacker && session.mutual_exchange()) ? session.retreat_id : null
	var/datum/z121_ai_fight/attacking = attacker?.z121_combat_ai
	var/attack_sequence
	if(attacking && !isnull(attacking.retreated_at) && attacking.observing_attack(src) && length(attacking.recent_attack_intents))
		var/datum/z121_melee_attempt/attempt = attacking.recent_attack_intents[length(attacking.recent_attack_intents)]
		if(attempt.exchange_id == attacking.retreat_id && attacking.mutual_exchange())
			attack_sequence = attempt.exchange_id
	var/previous_pool = session?.mark_stamina("闪避")
	. = ..()
	session?.mark_stamina(previous_pool)
	if(session == z121_combat_ai && !QDELETED(session))
		session.observe_rest_defense(spent_before, fatigue_before, attacker)
	if(.)
		session?.group_defended(attacker)
		if(dodge_round && session == z121_combat_ai && !QDELETED(session))
			session.confirm_incoming_round(attacker, "闪避", dodge_round = dodge_round)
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
