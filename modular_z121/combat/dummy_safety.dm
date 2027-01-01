// 只挂在开战时的原身体上。真战、管理员代打和准备阶段都没有此记录。
/mob/living/var/tmp/datum/z121_dummy_safety/z121_dummy_safety

/datum/z121_dummy_safety
	var/mob/living/carbon/human/body
	var/datum/z121_practice_round/combat_dummy/round_owner
	var/restoring = FALSE
	var/training_death = FALSE
	var/uncertain_damage = FALSE
	var/finish_queued = FALSE
	var/finish_deadline
	var/finishing_hit = FALSE
	var/list/recovery = list()
	var/datum/z121_melee_attempt/receipt
	var/datum/intent/strike
	var/strike_generation
	var/counter_depth = 0
	var/counter_time
	var/external_depth = 0
	var/list/training_fires
	var/processing_fire = FALSE

/datum/z121_dummy_safety/proc/capture(datum/z121_practice_round/combat_dummy/duel)
	round_owner = duel
	body = duel.target
	capture_condition()
	capture_wounds()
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

/datum/z121_dummy_safety/proc/mark_uncertain()
	uncertain_damage = TRUE

// 已知外来攻击只排除这次调用中的伤势，不影响人偶后续出手。
/datum/z121_dummy_safety/proc/exclude_attack(mob/living/attacker, datum/z121_melee_attempt/attempt)
	if((attacker && attacker != round_owner?.pawn) || (attempt && (attempt != receipt || attempt.damage_generation != body.z121_damage_generation)))
		external_depth++
		return src

/datum/z121_dummy_safety/proc/end_exclusion()
	external_depth--

// 银器点燃后的伤害由状态子系统结算。只认人偶独立施加的同一个燃烧效果。
/datum/z121_dummy_safety/proc/note_fire(datum/status_effect/fire_handler/fire_stacks/fire, previous)
	if(!fire.stacks)
		LAZYREMOVE(training_fires, fire)
		return
	if(training_damage())
		if(!previous)
			LAZYADD(training_fires, fire)
		else if(!(fire in training_fires))
			mark_uncertain()
	else if(fire in training_fires)
		LAZYREMOVE(training_fires, fire)
		mark_uncertain()

/datum/status_effect/fire_handler/fire_stacks/set_stacks(new_stacks)
	var/previous = stacks
	. = ..()
	owner?.z121_dummy_safety?.note_fire(src, previous)

/datum/status_effect/fire_handler/fire_stacks/adjust_stacks(new_stacks)
	var/previous = stacks
	. = ..()
	if(new_stacks > 0 || !stacks)
		owner?.z121_dummy_safety?.note_fire(src, previous)

/datum/status_effect/fire_handler/fire_stacks/ignite(silent = FALSE)
	var/was_burning = on_fire
	. = ..()
	if(!was_burning && on_fire)
		owner?.z121_dummy_safety?.note_fire(src, stacks)

/mob/living/carbon/human/on_fire_stack(seconds_per_tick, datum/status_effect/fire_handler/fire_stacks/fire_handler)
	var/datum/z121_dummy_safety/record = z121_dummy_safety
	if(!record)
		return ..()
	var/training = (fire_handler in record.training_fires)
	if(training)
		// 物种灼伤按总火层计算。混入其他火源后不能把这一跳全部算给人偶。
		for(var/datum/status_effect/fire_handler/fire_stacks/other in status_effects)
			if(other.stacks && !(other in record.training_fires))
				training = FALSE
				record.mark_uncertain()
				break
	if(training)
		record.processing_fire = TRUE
	else
		record.external_depth++
	. = ..()
	if(training)
		record.processing_fire = FALSE
	else
		record.end_exclusion()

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
	if(restoring || external_depth || !body || body.z121_dummy_safety != src || round_owner?.target != body)
		return FALSE
	if(processing_fire)
		return TRUE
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

// 死亡、断头时的换身和退出战斗模式都可能发生在同一击尚未结算完时。
// 等该击结算完毕再撤销伤势。不能在伤口的 on_gain 里将它删除。
/datum/z121_dummy_safety/proc/defer_finish(reason)
	if(restoring || finishing_hit || QDELETED(body))
		return FALSE
	// 抓技由挑战者提交，usr 不是人偶。只用原命中回执决定是否等末击，不放宽伤害归属。
	if(!finish_queued && (training_damage() || training_hypoxia() || (round_owner?.wrestling_violation && resolving_strike(round_owner.fight))))
		finish_queued = TRUE
		finish_deadline = world.time + 2 SECONDS
		addtimer(CALLBACK(src, PROC_REF(finish_after_hit), reason), world.tick_lag)
	return finish_queued

/datum/z121_dummy_safety/proc/finish_after_hit(reason)
	// 武器嵌刃后还可能等待一秒再拔出。仅等已确认命中的这一刀。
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
		for(var/datum/status_effect/fire_handler/fire_stacks/fire as anything in training_fires)
			if(!QDELETED(fire) && fire.owner == body && (fire in body.status_effects))
				qdel(fire)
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
		if(!restore_condition())
			complete = FALSE
		else if(limb_stress_report)
			limb_stress_report["结果"] = restore_limb_stress()
			recovery += limb_stress_report["结果"]
	catch(var/exception/condition_error)
		complete = FALSE
		log_runtime("战斗人偶恢复伤势失败：[condition_error]")
	recovery.Insert(1, complete ? "已结算本场对练伤势。" : "本场伤势未能完整恢复，请联系管理员。")
	if(uncertain_damage)
		recovery += "部分伤势来源无法区分，已保留无法确认的部分。"
	recovery += "保留旧伤、外伤、战斗消耗及控制效果。本场未发放战斗或运动技能经验。"
