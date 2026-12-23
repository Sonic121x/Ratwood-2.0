#define Z121_AI_KNOCKOUT_LIMIT (16 SECONDS)
#define COMSIG_Z121_AI_KNOCKOUT "z121_ai_knockout"

// 原生的 COMSIG_LIVING_STATUS_UNCONSCIOUS 在免疫判定之前发出。只记录真正创建的状态，
// 续晕只会改同一实例的 duration，不会再次开始计时。
/datum/status_effect/incapacitating/unconscious/on_creation(mob/living/new_owner, set_duration, updating_canmove)
	. = ..()
	if(!QDELETED(src) && owner)
		SEND_SIGNAL(owner, COMSIG_Z121_AI_KNOCKOUT, src)

/datum/z121_fight_condition
	var/list/opening_paralysis
	var/datum/status_effect/incapacitating/unconscious/episode
	var/started_at
	var/pending = FALSE
	var/timed_out = FALSE

/datum/z121_fight_condition/New(mob/living/body)
	..()
	var/list/sources = body.status_traits?[TRAIT_PARALYSIS]
	opening_paralysis = sources?.Copy()
	RegisterSignal(body, COMSIG_Z121_AI_KNOCKOUT, PROC_REF(begin_knockout))

/datum/z121_fight_condition/proc/begin_knockout(mob/living/body, datum/status_effect/incapacitating/unconscious/effect)
	SIGNAL_HANDLER
	episode = effect
	started_at = world.time
	pending = TRUE
	RegisterSignal(effect, COMSIG_QDELETING, PROC_REF(end_knockout))

/datum/z121_fight_condition/proc/over_limit()
	// 原生在 duration < world.time 时才移除。到期和 AI 轮询顺序不能改变正好 16 秒的结果。
	var/deadline = started_at + Z121_AI_KNOCKOUT_LIMIT
	return world.time > deadline && episode.duration > deadline

/datum/z121_fight_condition/proc/end_knockout(datum/status_effect/incapacitating/unconscious/effect)
	SIGNAL_HANDLER
	if(effect != episode)
		return
	// 状态也可能先于 AI 在本拍被移除。只锁存结果，不在伤害或清理调用栈内结算对练。
	if(over_limit())
		timed_out = TRUE
	episode = null
	started_at = null

// 只认重创导致的全身瘫痪。单肢残疾和临时麻痹都不等同于重创失能。
/proc/z121_fight_wound_paralysis(mob/living/body, list/excluded)
	if(HAS_TRAIT(body, TRAIT_PARALYSIS))
		for(var/source in body.status_traits[TRAIT_PARALYSIS])
			if(istext(source) && !(source in excluded) && ispath(text2path(source), /datum/wound))
				return TRUE
	return FALSE

// 血量和伤势可能已达到重危线，而原生 update_stat 还没把角色切到昏迷。
// 战斗结束和代打待命必须检查同一组身体条件；普通倒地仍由起身流程处理。
/proc/z121_fight_body_loss(mob/living/body, list/opening_paralysis)
	if(body.stat == DEAD)
		return "已死亡"
	if(HAS_TRAIT(body, TRAIT_DEATHCOMA))
		return "陷入死亡昏迷"
	if(body.IsSleeping())
		return "陷入睡眠"
	// 与 carbon/update_stat 的重危分支一致。定时击昏和失血、缺氧等重危可以同时存在。
	if(iscarbon(body) && !(body.status_flags & GODMODE) && !HAS_TRAIT(body, TRAIT_NOHARDCRIT))
		if(body.get_blood_volume() <= BLOOD_VOLUME_SURVIVE && !HAS_TRAIT(body, TRAIT_BLOODLOSS_IMMUNE) && !HAS_TRAIT(body, TRAIT_NO_BLOODLOSS_EFFECTS))
			return "严重失血"
		if(body.getOxyLoss() > 75)
			return "严重缺氧"
		if(body.health <= HEALTH_THRESHOLD_FULLCRIT)
			return "伤势过重"
	if(z121_fight_wound_paralysis(body, opening_paralysis))
		return "重创导致全身瘫痪"

/datum/z121_fight_condition/proc/defeat_reason(mob/living/body)
	var/loss = z121_fight_body_loss(body, opening_paralysis)
	if(loss)
		return loss
	if(timed_out || (episode && over_limit()))
		return "连续晕厥超过 16 秒"
	if(episode?.duration == -1 || (!episode && body.stat >= UNCONSCIOUS && !body.IsUnconscious()))
		return "已失去战斗能力"

/datum/z121_ai_fight
	var/datum/z121_fight_condition/own_condition
	var/datum/z121_fight_condition/enemy_condition
	var/waiting_for_wake = FALSE

/datum/z121_ai_fight/proc/defeat_result()
	var/own_loss = own_condition.defeat_reason(fighter)
	if(sustained_combat())
		// 点化由多人索敌单独移除离场者。人偶仍按自身原有的失能规则判负。
		if(duel && enemy.stat == DEAD)
			foe_died(primary_foe)
			return "落败，你已死亡。"
		if(duel && apparent_death(enemy) && can_observe_enemy())
			observe_foe_state(primary_foe, enemy)
			return "落败，人偶已将你判作死亡，未确认击杀。"
		if(own_loss)
			return duel ? "胜利，人偶[own_loss]。" : "自身[own_loss]。"
		return
	var/enemy_loss = enemy_condition.defeat_reason(enemy)
	if(!own_loss && !enemy_loss)
		return
	if(own_loss && enemy_loss)
		return "平局，双方均已失去战斗能力（[own_loss]、[enemy_loss]）。"
	if(istype(duel, /datum/z121_practice_round/combat_dummy))
		return own_loss ? "胜利，人偶[own_loss]。" : "落败，你[enemy_loss]。"
	return own_loss ? "自身[own_loss]。" : "目标[enemy_loss]。"

// 不从施伤回调中撤销仍在结算的命中。新晕厥会马上封住后续动作，在下一拍统一收手。
/datum/z121_ai_fight/proc/knockout_pending()
	return waiting_for_wake || own_condition?.pending || (enemy_condition?.pending && !sustained_combat())

/datum/z121_ai_fight/proc/can_resolve_swing(mob/living/victim, committed = FALSE)
	if(QDELETED(src) || !releasing || swing_interrupted || victim != enemy)
		return FALSE
	return curtain_strike ? (curtain_item_entered && curtain_strike_ready(victim)) : validate(committed)

// 距离检查失败时原生 attack 返回空值。中断的 AI 挥击还必须阻止后续 afterattack。
/obj/item/rogueweapon/attack(mob/living/M, mob/living/user)
	var/datum/z121_ai_fight/session = user?.z121_combat_ai
	if(!session?.releasing || usr != user || session.enemy != M || !session.has_swing_delay(user.used_intent))
		return ..()
	. = ..()
	if(QDELETED(session) || session.swing_interrupted)
		return TRUE

// 接回身体后没有旧会话可供距离检查。两种前摇都要求缓存的招式仍是当前招式，
// 只在中途交还身体时重新生成招式实例，保留原生选择和两手各自的徒手记忆。
/datum/z121_ai_fight/proc/invalidate_pending_swing()
	fighter.dualwield_finisher = FALSE
	var/datum/intent/strike = fighter.used_intent
	if(QDELETED(fighter) || QDELETED(strike) || fighter.a_intent != strike || (!strike.unarmed && !has_swing_delay(strike)))
		return
	var/left_index = fighter.l_ua_index
	var/right_index = fighter.r_ua_index
	fighter.update_a_intents()
	fighter.l_ua_index = left_index
	fighter.r_ua_index = right_index

/mob/living/carbon/human/complete_dualwield_attack(atom/target, params)
	if(z121_combat_ai?.releasing && (!z121_combat_ai.pilot_can_act() || target != z121_combat_ai.enemy || z121_combat_ai.knockout_pending() || !z121_fight_enemy_awake(src) || !z121_combat_ai.can_engage_enemy()))
		dualwield_finisher = FALSE
		return
	return ..()

// 原生换手可能让出执行权，再次复核后才允许扣耐力和发出第二击。
/mob/living/carbon/human/fire_dualwield_paired(atom/A, params)
	if(z121_combat_ai?.releasing && (z121_combat_ai.curtain_strike || !z121_combat_ai.can_resolve_swing(A)))
		return
	return ..()

/datum/z121_ai_fight/proc/announce_knockout(recovered)
	if(npc_pilot)
		return
	if(player && sustained_combat())
		to_chat(player, span_warning(recovered ? "已恢复意识，代打继续。" : "自身暂时失去意识，代打等待恢复。"))
		return
	var/opponent = duel ? "战斗人偶" : "代打角色"
	var/list/recipients = list()
	for(var/client/viewer in list(player, enemy?.client))
		if(viewer in recipients)
			continue
		recipients += viewer
		if(sustained_combat())
			to_chat(viewer, span_warning(recovered ? "人偶已恢复意识，真实厮杀继续！" : "人偶暂时失去意识，连续晕厥超过 16 秒将判定你获胜。"))
			continue
		if(recovered)
			to_chat(viewer, span_notice("双方已恢复意识，[duel ? "对练" : "战斗"]继续！"))
			continue
		var/message
		if(own_condition.episode && enemy_condition.episode)
			message = "双方暂时失去意识，正在等待苏醒。"
		else if(own_condition.episode)
			message = "[viewer == player ? "你" : opponent]暂时失去意识，正在等待苏醒。"
		else
			message = "[viewer == enemy.client ? "你" : "目标"]暂时失去意识，[opponent]已停止进攻，等待苏醒。"
		to_chat(viewer, span_warning("[message]连续晕厥超过 16 秒将判定落败。"))

/datum/z121_ai_fight/proc/interrupt_for_knockout()
	reset_pawn_observation()
	vision_revision++
	cancel_extra_turn()
	if(releasing)
		swing_interrupted = TRUE
		fighter.swing_state = FALSE
	cancel_press()
	cancel_unseen_cast()
	if(started_special?.howner == fighter && started_special.is_doing)
		started_special.cancelled = TRUE
	interrupt_rise("晕厥中断")
	if(level_in_flight && !level_in_flight.committed)
		level_in_flight.interrupted = "晕厥中断"
		end_level_travel(level_in_flight, level_in_flight.interrupted)
	stop_short_chase()
	forget_route()
	search_path = null
	close_counter_window("晕厥中断")
	discard_enemy_opening(lost = TRUE)
	clear_pursuit()
	reset_contact_pressure()
	reset_parry_step()
	reset_duel_exchange()
	reset_attack_rhythm()
	if(own_condition.episode)
		lower_prepared_guard()
	release_reactive_guard()

/datum/z121_ai_fight/proc/update_knockout_wait()
	var/was_waiting = waiting_for_wake
	var/wait_for_enemy = !sustained_combat()
	waiting_for_wake = !!(own_condition.episode || (wait_for_enemy && enemy_condition.episode))
	if(own_condition.pending || enemy_condition.pending)
		var/pause = own_condition.pending || (wait_for_enemy && enemy_condition.pending)
		if(pause)
			dummy_record?.knockout(own_condition.pending, wait_for_enemy && enemy_condition.pending)
		own_condition.pending = FALSE
		enemy_condition.pending = FALSE
		if(pause)
			interrupt_for_knockout()
		if(QDELETED(src))
			return TRUE
	if(was_waiting != waiting_for_wake)
		announce_knockout(!waiting_for_wake)
		if(!waiting_for_wake)
			dummy_record?.event(wait_for_enemy ? "双方恢复意识" : "自身恢复意识")
			// 不追补等待期间出现的反击机会。让本拍从实际视野、姿态和剩余装备重新决策。
			discard_enemy_opening(lost = TRUE)
			clear_pursuit()
			needs_backup_hand = TRUE
	return waiting_for_wake

#undef COMSIG_Z121_AI_KNOCKOUT
#undef Z121_AI_KNOCKOUT_LIMIT
