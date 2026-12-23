#define COMSIG_Z121_MELEE_MISS "z121_melee_miss"
#define COMSIG_Z121_EXHAUSTED "z121_exhausted"

#include "ai_fight_incoming_round.dm"

// 人形的耐力修正已在子类处理。只有原生耗尽分支发出公开提示并推迟回气，
// 饥渴导致心脏病的提前返回不算。观察者只收到事件，不接收耐力或点击冷却。
/mob/living/carbon/stamina_add(added as num, emote_override, force_emote = TRUE)
	var/previous = stamina
	. = ..()
	var/payment = z121_combat_ai?.record_stamina_change(previous, added)
	z121_combat_ai?.dummy_record?.sample(src)
	z121_combat_ai?.observe_own_stamina(previous, !. && last_fatigued == world.time + 3 SECONDS, payment)
	if(!. && ishuman(src) && last_fatigued == world.time + 3 SECONDS)
		z121_combat_ai?.dummy_record?.exhausted(src)
		SEND_SIGNAL(src, COMSIG_Z121_EXHAUSTED)

// 原生空挥、失准和成功闪避都经由 aftermiss 结算。
/mob/living/aftermiss()
	. = ..()
	SEND_SIGNAL(src, COMSIG_Z121_MELEE_MISS)

/datum/z121_ai_fight
	var/enemy_opening_until = 0
	var/feint_opening_until = 0
	var/datum/weakref/recovery_intent
	var/recovery_hand
	var/recovery_type
	var/datum/z121_observed_pair/observed_pair
	var/both_hands_committed = FALSE
	var/dual_recoveries = 0
	var/observed_swing_at
	var/datum/weakref/observed_weapon
	var/datum/weakref/observed_victim
	var/datum/weakref/observed_intent
	var/observed_defense_pending = FALSE
	var/windup_seen_at
	var/windup_button
	var/datum/weakref/windup_intent
	var/datum/weakref/released_windup_intent
	var/last_feint_at
	var/repeated_feint_until = 0

/datum/z121_ai_fight/proc/watch_enemy_openings()
	watch_shield_attacks()
	if(istype(duel, /datum/z121_practice_round/combat_dummy))
		var/datum/z121_practice_round/combat_dummy/practice = duel
		practice.watch_player(COMSIG_Z121_EXHAUSTED)
		if(practice.record_challenge)
			practice.start_challenge_record()
	if(is_admin_pilot())
		RegisterSignal(enemy, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_Z121_RTS_COMMAND), PROC_REF(profile_control_changed))
	RegisterSignal(enemy, COMSIG_Z121_EXHAUSTED, PROC_REF(observe_exhaustion))
	RegisterSignal(enemy, COMSIG_LIVING_STATUS_IMMOBILIZE, PROC_REF(observe_root_attempt))
	RegisterSignal(enemy, list(COMSIG_LIVING_STATUS_STUN, COMSIG_LIVING_STATUS_PARALYZE), PROC_REF(observe_hard_control))
	RegisterSignal(enemy, COMSIG_Z121_MELEE_MISS, PROC_REF(observe_enemy_miss))
	RegisterSignal(enemy, COMSIG_MOB_ITEM_ATTACK, PROC_REF(observe_enemy_swing))
	RegisterSignal(enemy, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(observe_unarmed_swing))

/datum/z121_ai_fight/proc/unwatch_enemy_openings()
	clear_incoming_round()
	unwatch_shield_attacks()
	clear_pursuit()
	close_counter_window()
	counter_window = null
	clear_special_reply()
	if(enemy)
		if(player)
			UnregisterSignal(enemy, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_TRANSFERRED_OUT_OF, COMSIG_Z121_RTS_COMMAND))
		clear_pilot_focus()
		UnregisterSignal(enemy, list(COMSIG_Z121_EXHAUSTED, COMSIG_LIVING_STATUS_IMMOBILIZE))
		UnregisterSignal(enemy, list(COMSIG_LIVING_STATUS_STUN, COMSIG_LIVING_STATUS_PARALYZE))
		UnregisterSignal(enemy, list(COMSIG_Z121_MELEE_MISS, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK))
	clear_observed_swing()

// 起手与收招必须仍使用原手的同一件武器及意图；倒地、受控和换手引起的中断不参与学习。
/datum/z121_ai_fight/proc/enemy_windup_intent(button)
	if(!enemy.cmode || !(enemy.mobility_flags & MOBILITY_STAND) || enemy.incapacitated() || enemy.restrained())
		return
	var/datum/intent/intent = enemy.used_intent
	var/obj/item/weapon
	if(button == LEFT_CLICK && intent == enemy.a_intent)
		weapon = enemy.get_active_held_item()
	else if(button == RIGHT_CLICK && enemy.oactive && intent == enemy.o_intent)
		weapon = enemy.get_inactive_held_item()
	if(weapon && !weapon.obj_broken && weapon.alpha && weapon.invisibility <= fighter.see_invisible && (!weapon.altgripped || weapon.can_see_altgrip_name(fighter, enemy)) && melee_intent(intent, weapon))
		return intent

// 以亲眼看见起手的时刻计时。玩家与对练角色均只观察身体动作，实际出手由攻击信号确认。
/datum/z121_ai_fight/proc/observe_enemy_windup()
	refresh_pursuit()
	if(!enemy_has_controls())
		windup_seen_at = null
		ignored_hold = FALSE
		return
	if(enemy.is_swinging())
		confirmed_enemy_attack()
		return
	if(!enemy.atkswinging)
		ignored_hold = FALSE
		released_windup_intent = null
		if(threat_seen && !isnull(windup_seen_at) && world.time >= windup_seen_at + 0.3 SECONDS)
			var/datum/intent/current = enemy_windup_intent(windup_button)
			if(current && current == windup_intent?.resolve())
				if(!isnull(last_feint_at) && world.time < last_feint_at + 8 SECONDS)
					repeated_feint_until = world.time + 8 SECONDS
				last_feint_at = world.time
		windup_seen_at = null
		return
	var/datum/intent/intent = enemy_windup_intent(enemy.atkswinging)
	// 命中回调后身体可能还留着刚释放的蓄力标记，不能用它撤销这一击刚刚留下的破绽。
	if(!intent?.get_chargetime())
		if(!ignored_hold && !released_windup_intent)
			ignored_hold = TRUE
			recap_ignored_holds++
		windup_seen_at = null
		return
	ignored_hold = FALSE
	if(released_windup_intent?.resolve() == intent)
		windup_seen_at = null
		return
	released_windup_intent = null
	if(isnull(windup_seen_at) || windup_intent?.resolve() != intent || enemy.atkswinging != windup_button)
		windup_intent = WEAKREF(intent)
		windup_button = enemy.atkswinging
		windup_seen_at = world.time
		threat_seen = FALSE
	// 蓄力者转向或走近后才可能威胁当前格。同一次起手只撤销一次旧反击。
	if(!threat_seen && observed_charge_threat())
		threat_seen = TRUE
		recap_charge_threats++
		clear_pursuit()
		if((counter_window && counter_window.opened_at < world.time) || (pending_special_until && special_reply_wave.cast_at < world.time))
			discard_enemy_opening()

/datum/z121_ai_fight/proc/discount_enemy_windup()
	if(world.time >= repeated_feint_until || isnull(windup_seen_at) || enemy.is_swinging())
		return FALSE
	var/datum/intent/intent = windup_intent?.resolve()
	return intent && world.time < windup_seen_at + min(0.6 SECONDS, intent.get_chargetime())

// 原生挥击标记会比实际前摇多留 0.2 秒。仅放行亲眼确认已结算的那一次，下一击重新防守。
/datum/z121_ai_fight/proc/enemy_attack_pending()
	if(isanimal(enemy))
		return !!primary_foe?.live_swing()
	if(observed_charge_threat())
		return TRUE
	var/swing = enemy.is_swinging()
	if(!swing)
		return FALSE
	// 法印与挥击可以复用 swingdelay。亲眼见到的真实挥击仍优先。
	// 法术蓄力的 swingdelay.on_apply 同样会设置 swing_state，不能用该布尔值区分。
	if(isnull(observed_swing_at))
		// 脚下法印也可能属于被锁定的受术者，不能据此忽略真实挥击。
		var/datum/z121_cast_sighting/cue = live_cast_cue(enemy)
		if(cue && (cue.volley || istype(cue.sign, /obj/effect/spell_rune)))
			return FALSE
	if(!enemy.swing_state && duel_resolved_swing?.resolve() == swing)
		return FALSE
	return enemy.swing_state || !counter_window || world.time >= counter_window.deadline || counter_window.resolved_swing?.resolve() != swing

/datum/z121_ai_fight/proc/confirmed_enemy_attack()
	released_windup_intent = (enemy.atkswinging && enemy.used_intent) ? WEAKREF(enemy.used_intent) : null
	windup_seen_at = null
	last_feint_at = null
	repeated_feint_until = 0

/datum/z121_ai_fight/proc/clear_observed_swing()
	observed_defense_pending = FALSE
	escaped_reach_failed = FALSE
	var/obj/item/weapon = observed_weapon?.resolve()
	if(weapon)
		UnregisterSignal(weapon, list(COMSIG_ITEM_ATTACK_SUCCESS, COMSIG_ITEM_AFTERATTACK))
	observed_weapon = null
	observed_victim = null
	observed_intent = null
	observed_swing_at = null

/datum/z121_ai_fight/proc/opening_time_left(other_hand_ready)
	var/remaining = max(0, enemy_opening_until - world.time)
	if(!remaining)
		guard_opening_effect = null
		if(special_reply_wave && !pending_special_until)
			clear_special_reply()
		return 0
	if(guard_opening_effect)
		if(guard_reply_available())
			return remaining
		guard_opening_effect = null
	else if(world.time < feint_opening_until)
		if(own_feint_active())
			return remaining
	else if(special_reply_wave && !pending_special_until)
		if(special_reply_valid())
			return remaining
		clear_special_reply()
		close_counter_window("战技中断或装备变化")
	else
		if(!ishuman(enemy) || !enemy_has_controls() || observed_recovery())
			if(isnull(other_hand_ready))
				other_hand_ready = enemy_hand_may_answer()
			return other_hand_ready ? min(remaining, 0.5 SECONDS) : remaining
		interrupt_counter_setup("武器或握法改变")
	enemy_opening_until = 0
	feint_opening_until = 0
	return 0

// 原生双持每次自动换手都会删除两手的意图对象。只在原装备仍在原槽、公开握法不变
// 时找回已见过的招式，不读当前选中的意图，也不延长收招时间。
/datum/z121_observed_pair
	var/list/weapons = list(null, null)
	var/list/grips = list(null, null)
	var/list/ready_at = list(0, 0)
	var/same_kind = FALSE

/datum/z121_observed_pair/New(mob/living/attacker)
	. = ..()
	for(var/hand in 1 to 2)
		var/obj/item/item = attacker.get_item_for_held_index(hand)
		weapons[hand] = WEAKREF(item)
		grips[hand] = item.current_alt_grip?.type
	var/obj/item/left = attacker.get_item_for_held_index(1)
	var/obj/item/right = attacker.get_item_for_held_index(2)
	same_kind = left.type == right.type && grips[1] == grips[2]

/datum/z121_observed_pair/proc/unchanged(mob/living/attacker, mob/living/viewer)
	for(var/hand in 1 to 2)
		var/obj/item/item = attacker.get_item_for_held_index(hand)
		var/datum/weakref/original = weapons[hand]
		if(!item || original.resolve() != item || item.wielded || item.obj_broken || !item.alpha || item.invisibility > viewer.see_invisible)
			return FALSE
		if((item.altgripped && !item.can_see_altgrip_name(viewer, attacker)) || item.current_alt_grip?.type != grips[hand])
			return FALSE
	return TRUE

/datum/z121_ai_fight/proc/observe_weapon_pair()
	if(observed_pair?.unchanged(enemy, fighter))
		return observed_pair
	forget_paired_sequence()
	observed_pair = null
	if(!enemy_has_two_melee_weapons())
		return
	for(var/hand in 1 to 2)
		var/obj/item/item = enemy.get_item_for_held_index(hand)
		if(item.altgripped && !item.can_see_altgrip_name(fighter, enemy))
			return
	observed_pair = new(enemy)
	return observed_pair

/datum/z121_ai_fight/proc/observed_hand_intent(hand, intent_type)
	if(!observed_pair?.unchanged(enemy, fighter))
		return
	var/obj/item/weapon = enemy.get_item_for_held_index(hand)
	var/list/available = hand == enemy.active_hand_index ? enemy.possible_a_intents : enemy.possible_offhand_intents
	for(var/datum/intent/option as anything in available)
		if(option.type == intent_type && melee_intent(option, weapon))
			return option

/datum/z121_ai_fight/proc/observed_recovery()
	var/datum/intent/seen = recovery_intent?.resolve()
	if(seen && ((seen in enemy.possible_a_intents) || (seen in enemy.possible_offhand_intents)))
		return seen
	if(!recovery_intent || !recovery_hand)
		return
	seen = observed_hand_intent(recovery_hand, recovery_type)
	if(seen)
		recovery_intent = WEAKREF(seen)
		if(counter_window && !counter_window.rechecked_swap)
			counter_window.rechecked_swap = TRUE
			dual_recoveries++
		return seen

/datum/z121_ai_fight/proc/enemy_has_two_melee_weapons()
	if(!ishuman(enemy))
		return FALSE
	for(var/hand in 1 to 2)
		var/obj/item/weapon = enemy.get_item_for_held_index(hand)
		if(!weapon || !weapon.alpha || weapon.invisibility > fighter.see_invisible || weapon.wielded || weapon.obj_broken || istype(weapon, /obj/item/rogueweapon/shield) || istype(weapon, /obj/item/flashlight))
			return FALSE
		var/list/intents = hand == enemy.active_hand_index ? enemy.possible_a_intents : enemy.possible_offhand_intents
		if(!intent_index(intents, weapon, null))
			return FALSE
	return TRUE

// 另一手未确认收招时，保留当前反击机会，但只敢投入很短的动作。
// 换武器后不能沿用旧武器的观察，佯攻造成的确切破绽则对两手都有效。
/datum/z121_ai_fight/proc/enemy_hand_may_answer()
	if(world.time >= enemy_opening_until || guard_reply_available() || world.time < feint_opening_until || (special_reply_wave && !pending_special_until) || bind_opening())
		return FALSE
	if(both_hands_committed && observed_pair?.unchanged(enemy, fighter))
		return FALSE
	return enemy_has_two_melee_weapons()

// 只有同步估算射程和走位风险时传入本轮 view。移动、攻击提交及信号回调仍即时复核。
/datum/z121_ai_fight/proc/can_observe_enemy(list/visible)
	return fighter && fighter.z121_combat_ai == src && (duel || npc_pilot || player?.mob == fighter) && group_can_see(enemy, visible)

/datum/z121_ai_fight/proc/observe_unarmed_swing(mob/living/attacker, atom/victim, proximity)
	SIGNAL_HANDLER
	if(!proximity || !melee_intent(attacker.used_intent, null) || !can_observe_enemy() || !sees(victim))
		return
	if(victim == fighter)
		shield_punch_at = world.time
	observe_melee_round(primary_foe, attacker, victim, attacker.used_intent)
	observe_attack_rhythm(victim, attacker.used_intent)
	observe_new_attack()

// 看见对手再次出手时，先撤销上一次收招的估计及其待执行反击。
/datum/z121_ai_fight/proc/observe_new_attack()
	reset_duel_exchange(next_strike = TRUE)
	clear_pursuit()
	confirmed_enemy_attack()
	discard_enemy_opening()

/datum/z121_ai_fight/proc/discard_enemy_opening(lost = FALSE)
	last_incoming_at = lost ? null : world.time
	if(lost)
		last_direct_swing = null
	control_until = 0
	// 原生双重打击在第一击的同一拍出副手。先废弃旧计划，结算后仍由同一个窗口记录这轮机会。
	if(!lost && enemy.dualwield_twoswing && counter_window && !counter_window.is_feint && counter_window.opened_at == world.time)
		interrupt_counter_setup("敌人重新起手")
	else
		close_counter_window(lost ? "目标离开视野" : "敌人重新起手")
	clear_observed_swing()
	clear_special_reply()
	recovery_intent = null
	recovery_hand = null
	if(lost)
		clear_incoming_round()
		observed_pair = null
	guard_opening_effect = null
	enemy_opening_until = 0
	feint_opening_until = 0
	both_hands_committed = FALSE
	counter_ready = FALSE

/datum/z121_ai_fight/proc/observe_enemy_swing(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	clear_observed_swing()
	if(source != enemy || attacker != enemy || !can_observe_enemy())
		forget_paired_sequence()
		return
	var/datum/intent/intent = enemy.used_intent
	if(!weapon || !melee_intent(intent, weapon) || intent.noaa || !sees(victim) || (!dummy_level?.basic && !visible_melee_weapon(attacker, weapon)))
		forget_paired_sequence()
		return
	observe_melee_round(primary_foe, attacker, victim, intent, weapon)
	observe_attack_rhythm(victim, intent)
	observe_new_attack()
	var/hand = enemy.get_held_index_of_item(weapon)
	if(observed_pair && (hand == 1 || hand == 2))
		observed_pair.ready_at[hand] = 0
	follow_swing(weapon, victim, intent, world.time)
	if(victim == fighter && !dummy_level?.basic && has_swing_delay(intent))
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/follow_swing(obj/item/weapon, mob/living/victim, datum/intent/intent, started)
	observed_swing_at = started
	observed_weapon = WEAKREF(weapon)
	observed_victim = WEAKREF(victim)
	observed_intent = WEAKREF(intent)
	// 与本次挥击同时建立，避免清理前一轮反击计划时一起丢掉新来招。
	observed_defense_pending = victim == fighter
	RegisterSignal(weapon, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(observe_enemy_hit))
	RegisterSignal(weapon, COMSIG_ITEM_AFTERATTACK, PROC_REF(observe_enemy_followthrough))

/datum/z121_ai_fight/proc/observe_enemy_hit(obj/item/weapon, mob/living/victim, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker != enemy || weapon != observed_weapon?.resolve() || victim != observed_victim?.resolve())
		return
	// 原生先向武器派发成功信号，再通知受击者。到这里仍未进入 checkdefense 才算跳过。
	if(observed_defense_pending)
		bind_no_defense("命中前跳过防御")
	var/datum/intent/intent = observed_intent?.resolve()
	if(intent && sees(victim) && (weapon.wbalance == WBALANCE_HEAVY || intent.clickcd >= CLICK_CD_HEAVY || enemy_has_two_melee_weapons()))
		record_enemy_recovery(intent)
	if(duel_stepped && victim == fighter && can_observe_enemy())
		finish_strike_escape("撤步后仍被命中")
	clear_observed_swing()

/datum/z121_ai_fight/proc/observe_enemy_miss(mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker == enemy)
		if(can_observe_enemy())
			// 对地挥空没有起手信号。重复的同拍 aftermiss 仍只确认同一次收招。
			if(!observed_intent && (pending_special_until || (counter_window && counter_window.opened_at < world.time)))
				discard_enemy_opening()
			confirmed_enemy_attack()
			record_enemy_recovery(attacker.used_intent)
			observe_rhythm_miss(attacker.used_intent)
			note_duel_miss(attacker.used_intent)
		clear_observed_swing()

// 原生 CanReach 失败时不会调用 aftermiss。可打断招式也会在前摇后复核距离，
// 但真正受到打断时在 CanReach 之前就已返回，不能把这类中止算为走位避开。
/datum/z121_ai_fight/proc/observe_enemy_followthrough(obj/item/weapon, atom/victim, mob/living/attacker, proximity)
	SIGNAL_HANDLER
	if(attacker != enemy || weapon != observed_weapon?.resolve() || !proximity || victim != observed_victim?.resolve())
		return
	var/datum/intent/intent = observed_intent?.resolve()
	if(has_swing_delay(intent) && world.time >= observed_swing_at + intent.swingdelay && can_observe_enemy() && sees(victim))
		var/datum/status_effect/swingdelay/disrupt/rigid = enemy.is_swinging(disrupt_only = TRUE)
		var/unchanged = enemy.a_intent == intent && enemy.get_active_held_item() == weapon && !enemy.incapacitated()
		var/completed = !interruptible_swing(intent) || escaped_reach_failed || (rigid && !rigid.is_disrupted())
		if(unchanged && completed && victim.z == enemy.z && isturf(victim.loc) && isturf(enemy.loc))
			if(get_dist(enemy, victim) > intent.reach || (victim == fighter && victim.loc != enemy.loc && !attack_lane_clear(enemy.loc, fighter.loc, intent, enemy, fighter)))
				if(victim == fighter && escaped_reach_failed)
					confirm_incoming_whiff(intent)
				record_enemy_recovery(intent)
				note_duel_miss(intent, out_of_reach = escaped_reach_failed)
		if(victim == fighter)
			finish_strike_escape("挥击结束，未确认避开")
	clear_observed_swing()

// 诱步回切和真实收招共用可见招式的最短基础冷却，不读取对方的右键姿态。
/datum/z121_ai_fight/proc/shortest_observed_recovery(datum/intent/intent)
	return min(intent.clickcd, max(round(intent.clickcd * CLICK_CD_MOD_SWIFT), CLICK_CD_INTENTCAP))

/datum/z121_ai_fight/proc/record_enemy_recovery(datum/intent/intent)
	if(isanimal(enemy) || !intent || intent.no_attack || intent.noaa || intent.tranged || intent.tshield || !can_observe_enemy() || guard_reply_available())
		return
	guard_opening_effect = null
	recovery_intent = WEAKREF(intent)
	recovery_hand = null
	feint_opening_until = 0
	// 点击冷却从起手算起。只参照看见的招式和经过的前摇，估算可追击的时间。
	// 对空地挥武器直接结算落空，没有对活物挥击时的原生前摇。
	var/started_at = world.time
	if(intent == observed_intent?.resolve())
		started_at = observed_swing_at
	else if(!intent.masteritem && intent.swingdelay_type)
		started_at -= intent.swingdelay
	var/recovery_end = started_at + shortest_observed_recovery(intent)
	if(bind_opening())
		recovery_end = max(recovery_end, bind_root_until)
	enemy_opening_until = world.time + clamp(recovery_end - world.time, 0, 2 SECONDS)
	both_hands_committed = FALSE
	var/obj/item/weapon = intent.masteritem
	var/hand = weapon ? enemy.get_held_index_of_item(weapon) : 0
	if((hand == 1 || hand == 2) && observe_weapon_pair())
		recovery_hand = hand
		recovery_type = intent.type
		// 只有同一对武器的两击都已观察到，才采用最后一击的完整收招时间。
		var/other_end = observed_pair.ready_at[3 - hand]
		both_hands_committed = other_end && started_at <= other_end + world.tick_lag
		observed_pair.ready_at[hand] = recovery_end
	record_counter_window(melee_resolved = TRUE)

#undef COMSIG_Z121_MELEE_MISS
// 主目标由原追击流程处理。旁侧敌人只记公开提示对应的等待期，不能假设定身成功。
/datum/z121_fight_foe
	var/datum/weakref/observer

/datum/z121_fight_foe/proc/watch_exhaustion(datum/z121_ai_fight/session, mob/living/other)
	observer = WEAKREF(session)
	RegisterSignal(other, COMSIG_Z121_EXHAUSTED, PROC_REF(mark_exhaustion))
	if(ishuman(other))
		RegisterSignal(other, COMSIG_MOB_ITEM_ATTACK, PROC_REF(side_weapon_round))
		RegisterSignal(other, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(side_hand_round))

/datum/z121_fight_foe/proc/mark_exhaustion(mob/living/other)
	SIGNAL_HANDLER
	var/datum/z121_ai_fight/session = observer.resolve()
	if(!session || retired || other == session.enemy || !session.group_can_see(other) || get_dist(session.fighter, other) > DEFAULT_MESSAGE_RANGE || exhausted_until > world.time)
		return
	exhausted_until = world.time + 1 SECONDS
	session.recap_fatigue_seen++
	session.schedule_extra_turn(urgent = TRUE)

#undef COMSIG_Z121_EXHAUSTED

#include "ai_fight_contact.dm"
