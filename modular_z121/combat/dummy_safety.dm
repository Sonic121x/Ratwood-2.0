// 只挂在开战时的原身体上。真战、管理员代打和准备阶段都没有此记录。
/mob/living/var/tmp/datum/z121_dummy_safety/z121_dummy_safety

/datum/z121_dummy_safety
	var/mob/living/carbon/human/body
	var/datum/z121_practice_round/combat_dummy/round_owner
	var/restoring = FALSE
	var/training_death = FALSE
	var/outside = FALSE
	var/finish_queued = FALSE
	var/finish_deadline
	var/finishing_hit = FALSE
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
	RegisterSignal(body, COMSIG_MOB_ITEM_BEING_ATTACKED, PROC_REF(item_attack))
	RegisterSignal(body, COMSIG_MOB_ATTACKED_BY_HAND, PROC_REF(hand_attack))
	RegisterSignal(body, COMSIG_MOB_KICKED, PROC_REF(kick_attack))
	RegisterSignal(body, list(COMSIG_ATOM_BULLET_ACT, COMSIG_LIVING_ELECTROCUTE_ACT), PROC_REF(outside_effect))
	RegisterSignal(body, COMSIG_LIVING_IGNITED, PROC_REF(on_ignition))
	body.z121_dummy_safety = src

/datum/z121_dummy_safety/Destroy()
	for(var/datum/wound/wound as anything in detached_wounds)
		if(!QDELETED(wound) && !wound.owner && !wound.bodypart_owner)
			qdel(wound)
	if(body?.z121_dummy_safety == src)
		body.z121_dummy_safety = null
	body = null
	round_owner = null
	receipt = null
	strike = null
	return ..()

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

/datum/z121_dummy_safety/proc/on_ignition()
	SIGNAL_HANDLER
	// 银质武器可能在本次攻击中途点燃目标。等该击完整结算，不将后续来源不明的火伤算入本场。
	if(training_damage())
		round_owner.finish("对练中止，武器点燃了挑战者。")
	else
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
	if(restoring || outside || !body || body.z121_dummy_safety != src || round_owner?.target != body)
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
	// 精准右键没有近战或战技回执。只在本场人偶同步执行原生诱招期间标记同次攻击。
	if(session.bait_dispatching)
		return TRUE
	if(session.guard_kick && session.kick_guard_verified && session.fighter.used_intent == session.guard_kick)
		return TRUE
	return resolving_strike(session)

/datum/z121_dummy_safety/proc/resolving_strike(datum/z121_ai_fight/session)
	if(QDELETED(session) || !session.releasing || !receipt || session.fighter?.used_intent != strike || !length(session.recent_attack_intents))
		return FALSE
	if(session.recent_attack_intents[length(session.recent_attack_intents)] != receipt)
		return FALSE
	return body.z121_damage_generation == strike_generation || body.z121_damage_generation == strike_generation + 1

// 这些入口只区分来源。绝不以返回值阻止伤害、重创、断肢或死亡。
/datum/z121_dummy_safety/proc/before_injury(mob/living/attacker, datum/z121_melee_attempt/attempt)
	if(restoring || outside)
		return FALSE
	if((attacker && attacker != round_owner?.pawn) || (attempt && (attempt != receipt || attempt.damage_generation != body.z121_damage_generation)) || !training_damage())
		interrupt()
		return FALSE
	return TRUE

/datum/z121_dummy_safety/proc/before_loss(kind)
	if((kind == OXY && training_hypoxia()) || before_injury())
		before_training_loss(kind)

/datum/z121_dummy_safety/proc/before_ear_damage(obj/item/organ/ears/ears)
	if(!before_injury() || !(ears in opening_organs))
		return
	before_training_organ(ears)
	affected_ears = ears
	deaf_limit = isnull(deaf_limit) ? ears.deaf : min(deaf_limit, ears.deaf)

/datum/z121_dummy_safety/proc/interrupt()
	if(restoring || outside || round_owner?.ending)
		return
	// 在外伤真正写入之前结清已有对练伤势。中止后不能把外部伤亡算给人偶。
	outside = TRUE
	round_owner?.finish("对练中止，外来或非对练伤害不予恢复。")

// 死亡、断头时的换身和退出战斗模式都可能发生在同一击尚未结算完时。
// 只延后本次收尾，外来伤害仍可立即中止。不能在伤口的 on_gain 里将它删除。
/datum/z121_dummy_safety/proc/defer_finish(reason)
	if(outside || restoring || finishing_hit || QDELETED(body))
		return FALSE
	// 抓技由挑战者提交，usr 不是人偶。只用原命中回执决定是否等末击，不放宽伤害归属。
	if(!finish_queued && (training_damage() || training_hypoxia() || (round_owner?.wrestling_violation && resolving_strike(round_owner.fight))))
		finish_queued = TRUE
		finish_deadline = world.time + 2 SECONDS
		addtimer(CALLBACK(src, PROC_REF(finish_after_hit), reason), world.tick_lag)
	return finish_queued

/datum/z121_dummy_safety/proc/finish_after_hit(reason)
	// 武器嵌刃后还可能等待一秒再拔出。仅等已确认命中的这一刀，外伤仍立即中止。
	if(world.time < finish_deadline && receipt && round_owner?.fight?.releasing && round_owner.pawn?.doing)
		addtimer(CALLBACK(src, PROC_REF(finish_after_hit), reason), world.tick_lag)
		return
	finishing_hit = TRUE
	round_owner?.finish(reason)

/datum/z121_dummy_safety/proc/restore()
	if(restoring || QDELETED(body) || body.z121_dummy_safety != src || round_owner?.target != body)
		return
	restoring = TRUE
	body.z121_dummy_safety = null
	if((body.mind && body.mind != original_mind) || (body.stat == DEAD && !training_death))
		recovery += "原身体已易主或死亡原因不属于本场对练，未恢复。"
		return
	var/complete = TRUE
	try
		complete = restore_anatomy()
	catch(var/exception/error)
		complete = FALSE
		log_runtime("战斗人偶接回肢体或器官失败：[error]")
	try
		restore_wounds()
	catch(var/exception/wound_error)
		complete = FALSE
		log_runtime("战斗人偶恢复伤口失败：[wound_error]")
	try
		if(!QDELETED(affected_ears) && affected_ears.owner == body)
			affected_ears.deaf = min(affected_ears.deaf, deaf_limit)
		if(!restore_condition())
			complete = FALSE
		else if(limb_stress_report)
			limb_stress_report["结果"] = restore_limb_stress()
			recovery += limb_stress_report["结果"]
	catch(var/exception/condition_error)
		complete = FALSE
		log_runtime("战斗人偶恢复伤势失败：[condition_error]")
	recovery.Insert(1, complete ? "已结算本场对练伤势。" : "本场伤势未能完整恢复，请联系管理员。")
	recovery += "保留原伤、战斗消耗及控制效果。本场未发放战斗或运动技能经验。"
