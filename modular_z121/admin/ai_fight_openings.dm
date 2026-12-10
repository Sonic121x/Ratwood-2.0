#define COMSIG_Z121_MELEE_MISS "z121_melee_miss"

// 原生空挥、失准和成功闪避都经由 aftermiss 结算。
/mob/living/aftermiss()
	. = ..()
	SEND_SIGNAL(src, COMSIG_Z121_MELEE_MISS)

/datum/z121_ai_fight
	var/enemy_opening_until = 0
	var/observed_swing_at
	var/datum/weakref/observed_weapon
	var/datum/weakref/observed_victim
	var/datum/weakref/observed_intent

/datum/z121_ai_fight/proc/watch_enemy_openings()
	RegisterSignal(enemy, COMSIG_Z121_MELEE_MISS, PROC_REF(observe_enemy_miss))
	RegisterSignal(enemy, COMSIG_MOB_ITEM_ATTACK, PROC_REF(observe_enemy_swing))
	RegisterSignal(enemy, COMSIG_HUMAN_MELEE_UNARMED_ATTACK, PROC_REF(observe_unarmed_swing))

/datum/z121_ai_fight/proc/unwatch_enemy_openings()
	if(enemy)
		UnregisterSignal(enemy, list(COMSIG_Z121_MELEE_MISS, COMSIG_MOB_ITEM_ATTACK, COMSIG_HUMAN_MELEE_UNARMED_ATTACK))
	clear_observed_swing()

/datum/z121_ai_fight/proc/clear_observed_swing()
	var/obj/item/weapon = observed_weapon?.resolve()
	if(weapon)
		UnregisterSignal(weapon, list(COMSIG_ITEM_ATTACK_SUCCESS, COMSIG_ITEM_AFTERATTACK))
	observed_weapon = null
	observed_victim = null
	observed_intent = null
	observed_swing_at = null

/datum/z121_ai_fight/proc/opening_time_left()
	return max(0, enemy_opening_until - world.time)

/datum/z121_ai_fight/proc/can_observe_enemy()
	return fighter && player?.mob == fighter && enemy && z121_fight_enemy_visible(fighter, enemy)

/datum/z121_ai_fight/proc/observe_unarmed_swing(mob/living/attacker, atom/victim, proximity)
	SIGNAL_HANDLER
	if(!proximity || !melee_intent(attacker.used_intent, null) || !can_observe_enemy() || !group_mindlink_visible(fighter, victim))
		return
	clear_observed_swing()
	enemy_opening_until = 0
	counter_ready = FALSE

/datum/z121_ai_fight/proc/observe_enemy_swing(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	clear_observed_swing()
	enemy_opening_until = 0
	counter_ready = FALSE
	if(source != enemy || attacker != enemy || !can_observe_enemy())
		return
	var/datum/intent/intent = enemy.used_intent
	if(!weapon || !melee_intent(intent, weapon) || intent.noaa || !group_mindlink_visible(fighter, victim))
		return
	observed_swing_at = world.time
	observed_weapon = WEAKREF(weapon)
	observed_victim = WEAKREF(victim)
	observed_intent = WEAKREF(intent)
	RegisterSignal(weapon, COMSIG_ITEM_ATTACK_SUCCESS, PROC_REF(observe_enemy_hit))
	RegisterSignal(weapon, COMSIG_ITEM_AFTERATTACK, PROC_REF(observe_enemy_followthrough))

/datum/z121_ai_fight/proc/observe_enemy_hit(obj/item/weapon, mob/living/victim, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker != enemy || victim != observed_victim?.resolve())
		return
	var/datum/intent/intent = observed_intent?.resolve()
	if(intent && group_mindlink_visible(fighter, victim) && (weapon.wbalance == WBALANCE_HEAVY || intent.clickcd >= CLICK_CD_HEAVY))
		record_enemy_recovery(intent)
	clear_observed_swing()

/datum/z121_ai_fight/proc/observe_enemy_miss(mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker == enemy)
		record_enemy_recovery(attacker.used_intent)
		clear_observed_swing()

// 目标在不可打断的挥击前摇中走出射程时，原生攻击链直接返回，不会调用 aftermiss。
/datum/z121_ai_fight/proc/observe_enemy_followthrough(obj/item/weapon, atom/victim, mob/living/attacker, proximity)
	SIGNAL_HANDLER
	if(attacker != enemy || !proximity || victim != observed_victim?.resolve())
		return
	var/datum/intent/intent = observed_intent?.resolve()
	if(intent && intent.swingdelay > 0 && (intent.swingdelay_type in list(SWINGDELAY_NORMAL, SWINGDELAY_PENALTY)) && world.time >= observed_swing_at + intent.swingdelay)
		if(enemy.a_intent == intent && enemy.get_active_held_item() == weapon && !enemy.incapacitated() && victim.z == enemy.z && get_dist(enemy, victim) > intent.reach && group_mindlink_visible(fighter, victim))
			record_enemy_recovery(intent)
	clear_observed_swing()

/datum/z121_ai_fight/proc/record_enemy_recovery(datum/intent/intent)
	if(!intent || intent.no_attack || intent.noaa || intent.tranged || intent.tshield || !can_observe_enemy())
		return
	// 点击冷却从起手算起。只参照看见的招式和经过的前摇，估算可追击的时间。
	// 对空地挥武器直接结算落空，没有对活物挥击时的原生前摇。
	var/started_at = world.time
	if(intent == observed_intent?.resolve())
		started_at = observed_swing_at
	else if(!intent.masteritem && intent.swingdelay_type)
		started_at -= intent.swingdelay
	var/remaining = started_at + enemy.get_rmb_clickcd(intent.clickcd) - world.time
	enemy_opening_until = world.time + clamp(remaining, 0, 2 SECONDS)

#undef COMSIG_Z121_MELEE_MISS
