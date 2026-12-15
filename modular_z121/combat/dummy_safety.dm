// 只挂在开战时的原身体上。真战、管理员代打和准备阶段都没有此记录。
/mob/living/var/tmp/datum/z121_dummy_safety/z121_dummy_safety

/datum/z121_dummy_safety
	var/mob/living/carbon/human/body
	var/datum/z121_practice_round/combat_dummy/round_owner
	var/restoring = FALSE
	var/halted = FALSE
	var/list/recovery = list()
	var/datum/z121_melee_attempt/receipt
	var/datum/intent/strike
	var/strike_generation
	var/counter_depth = 0
	var/counter_time
	var/obj/item/organ/ears/affected_ears
	var/deaf_limit

/datum/z121_dummy_safety/proc/capture(datum/z121_practice_round/combat_dummy/duel)
	round_owner = duel
	body = duel.target
	capture_condition()
	capture_wounds()
	for(var/obj/item/bodypart/part in body.bodyparts)
		RegisterSignal(part, COMSIG_MOB_DISMEMBER, PROC_REF(stop_dismemberment))
	RegisterSignal(body, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(item_attack))
	RegisterSignal(body, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(hand_attack))
	RegisterSignal(body, COMSIG_MOB_KICKED, PROC_REF(kick_attack))
	RegisterSignal(body, list(COMSIG_ATOM_BULLET_ACT, COMSIG_LIVING_IGNITED, COMSIG_LIVING_ELECTROCUTE_ACT, COMSIG_MOB_ORGAN_REMOVED), PROC_REF(outside_effect))
	body.z121_dummy_safety = src

/datum/z121_dummy_safety/Destroy()
	if(body?.z121_dummy_safety == src)
		body.z121_dummy_safety = null
	body = null
	round_owner = null
	receipt = null
	strike = null
	return ..()

// 该信号在颈部、护甲及不可断肢判定之后，断头和肢体脱离之前发出。
/datum/z121_dummy_safety/proc/stop_dismemberment(obj/item/bodypart/part)
	SIGNAL_HANDLER
	if(part.owner == body && before_fatal())
		return COMPONENT_CANCEL_DISMEMBER

/datum/z121_dummy_safety/proc/item_attack(mob/living/source, mob/living/victim, mob/living/attacker, obj/item/weapon)
	SIGNAL_HANDLER
	if(attacker != round_owner?.pawn && weapon?.force && !(weapon.item_flags & NOBLUDGEON) && attacker?.used_intent?.type != INTENT_HELP)
		interrupt()

/datum/z121_dummy_safety/proc/hand_attack(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker != round_owner?.pawn && attacker?.used_intent?.type != INTENT_HELP)
		interrupt()

/datum/z121_dummy_safety/proc/kick_attack(mob/living/source, mob/living/victim)
	SIGNAL_HANDLER
	// 踢击者也收到同名信号，附有被踢者参数。
	if(!victim && usr != round_owner?.pawn)
		interrupt()

/datum/z121_dummy_safety/proc/outside_effect()
	SIGNAL_HANDLER
	interrupt()

// 只在原生护甲检查已经确认命中的位置绑定这次出手。副手有独立回执。
/datum/z121_dummy_safety/proc/record_strike(datum/z121_ai_fight/session, datum/intent/action)
	if(session != round_owner?.fight || session.fighter != round_owner.pawn || session.enemy != body)
		return
	strike = action
	receipt = session.recent_attack_intents[length(session.recent_attack_intents)]
	strike_generation = body.z121_damage_generation

// 原生架反在挑战者的调用栈里执行，usr 此时不是人偶。
/datum/z121_dummy_safety/proc/enter_counter(mob/living/defender)
	if(!defender || defender != round_owner?.pawn || defender.z121_combat_ai != round_owner.fight)
		return
	counter_time = world.time
	counter_depth++
	return src

/datum/z121_dummy_safety/proc/leave_counter()
	counter_depth--

/datum/z121_dummy_safety/proc/training_damage()
	if(restoring || !body || body.z121_dummy_safety != src || round_owner?.target != body)
		return FALSE
	var/datum/z121_ai_fight/session = round_owner.fight
	if(QDELETED(session) || session.enemy != body || session.fighter != round_owner.pawn || session.fighter?.z121_combat_ai != session)
		return FALSE
	if(counter_depth && counter_time == world.time)
		return TRUE
	// 延迟战技不依赖 usr。原生波次带有施放者、会话、施放时刻；即时效果可用本次部位回执。
	var/datum/special_intent/special = session.started_special
	if(special && special.howner == session.fighter && !special.cancelled)
		var/datum/z121_fight_wave/wave = special.z121_resolving_wave
		if(wave && wave.pilot?.resolve() == session && wave.caster?.resolve() == session.fighter && wave.cast_at == session.recap_cast_started_at)
			return TRUE
		var/datum/z121_melee_attempt/impact = session.cast_impact
		if(impact && impact.started_at == session.recap_cast_started_at && (body.z121_damage_generation == impact.damage_generation || body.z121_damage_generation == impact.damage_generation + 1))
			return TRUE
	if(usr != session.fighter)
		return FALSE
	// 精准右键没有近战或战技回执。只在本场人偶同步执行原生诱招期间归因其控制和体力消耗。
	if(session.bait_dispatching)
		return TRUE
	if(session.guard_kick && session.kick_guard_verified && session.fighter.used_intent == session.guard_kick)
		return TRUE
	if(!session.releasing || !receipt || session.fighter.used_intent != strike || !length(session.recent_attack_intents))
		return FALSE
	if(session.recent_attack_intents[length(session.recent_attack_intents)] != receipt)
		return FALSE
	return body.z121_damage_generation == strike_generation || body.z121_damage_generation == strike_generation + 1

// 外伤必须在原生写值之前同步恢复；识别失败时绝不拦截原伤害。
/datum/z121_dummy_safety/proc/before_injury(mob/living/attacker, datum/z121_melee_attempt/attempt)
	if((attacker && attacker != round_owner?.pawn) || (attempt && (attempt != receipt || attempt.damage_generation != body.z121_damage_generation)) || !training_damage())
		interrupt()
		return FALSE
	return halted

/datum/z121_dummy_safety/proc/before_loss(kind)
	if(before_injury())
		return TRUE
	if(!restoring && body?.z121_dummy_safety == src)
		before_training_loss(kind)
	return FALSE

// 耳部的直接损伤绕过 applyOrganDamage，并另有独立的耳聋倒计时。
/datum/z121_dummy_safety/proc/before_ear_damage(obj/item/organ/ears/ears, damage)
	if(before_injury())
		return TRUE
	if(restoring || body?.z121_dummy_safety != src || !(ears in opening_organs))
		return FALSE
	if(damage > 0 && ears.damage + damage * ears.damage_multiplier >= ears.maxHealth)
		defeat()
		return TRUE
	before_training_organ(ears)
	affected_ears = ears
	deaf_limit = isnull(deaf_limit) ? ears.deaf : min(deaf_limit, ears.deaf)
	return FALSE

/datum/z121_dummy_safety/proc/before_fatal(mob/living/attacker)
	if((attacker && attacker != round_owner?.pawn) || !training_damage())
		interrupt()
		return FALSE
	defeat()
	return TRUE

/datum/z121_dummy_safety/proc/interrupt()
	if(!restoring && !round_owner?.ending)
		round_owner?.finish("对练中止，受到外来或非对练伤害。")

/datum/z121_dummy_safety/proc/defeat()
	if(halted || restoring || round_owner?.ending)
		return
	halted = TRUE
	var/mob/living/carbon/human/species/z121_practice/combat_dummy/opponent = round_owner.pawn
	if(!QDELETED(opponent))
		opponent.deactivated = TRUE
	// try_crit 会在一个伤口被拒绝后继续尝试其他伤口。先停手，等这次原生调用返回再恢复。
	addtimer(CALLBACK(round_owner, TYPE_PROC_REF(/datum/z121_practice_round, finish), "落败，人偶触发生命保护。"), world.tick_lag)

/datum/z121_dummy_safety/proc/restore()
	if(restoring || QDELETED(body) || body.z121_dummy_safety != src || round_owner?.target != body)
		return
	restoring = TRUE
	body.z121_dummy_safety = null
	var/complete = TRUE
	var/pain_before = body.get_complex_pain()
	try
		restore_wounds()
	catch(var/exception/error)
		complete = FALSE
		log_runtime("战斗人偶恢复伤口失败：[error]")
	try
		if(!QDELETED(affected_ears) && affected_ears.owner == body)
			affected_ears.deaf = min(affected_ears.deaf, deaf_limit)
		restore_condition(pain_before)
	catch(var/exception/condition_error)
		complete = FALSE
		log_runtime("战斗人偶恢复生命状态失败：[condition_error]")
	recovery.Insert(1, complete ? "生命状态恢复完成" : "生命状态未能完整恢复，请联系管理员")
	recovery += "装备损耗已保留。本场对练未发放战斗或运动技能经验。"
