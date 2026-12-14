// 只给本场确实损伤过的实例记账。首击前的数值可能已因旧伤发展或治疗而改变。
/datum/z121_dummy_safety
	var/list/opening_parts
	var/list/opening_organs
	var/list/part_limits
	var/list/organ_limits
	var/list/loss_limits
	var/list/control_limits
	var/opening_pain
	var/opening_fatigue
	var/opening_energy
	var/opening_last_fatigued
	var/last_training_fatigue
	var/training_fatigue = 0
	var/training_energy = 0
	var/fatigue_before
	var/energy_before
	var/heart_before
	var/timers_before
	var/exerting = FALSE
	var/resolving_control = FALSE
	var/slowdown_limit
	var/blur_limit
	var/stutter_limit
	var/dizzy_limit
	var/previous_move
	var/training_move
	var/previous_bait_stacks
	var/training_bait_stacks
	var/bait_dodge_delay = 0
	var/bait_dodge_limit = 0

// 冷却和目标保护已在调用前排除。只截取这次右键实际写入的差值，保留其余攻防带来的闪避变化。
/datum/z121_dummy_safety/proc/before_bait(datum/z121_ai_fight/session)
	if(restoring || halted || round_owner?.fight != session || round_owner.pawn != session.fighter || session.enemy != body || body.z121_dummy_safety != src)
		return
	return list("stacks" = body.bait_stacks, "delay" = body.dodgetime, "limit" = body.max_dodge)

/datum/z121_dummy_safety/proc/after_bait(list/before)
	if(restoring || QDELETED(body) || body.z121_dummy_safety != src || !body.has_status_effect(/datum/status_effect/debuff/baited))
		return
	if(before["stacks"] != body.bait_stacks)
		if(isnull(training_bait_stacks) || training_bait_stacks != before["stacks"])
			previous_bait_stacks = before["stacks"]
		training_bait_stacks = body.bait_stacks
	bait_dodge_delay += body.dodgetime - before["delay"]
	bait_dodge_limit += body.max_dodge - before["limit"]

/datum/z121_dummy_safety/proc/restore_bait()
	var/cleared = 0
	if(!isnull(training_bait_stacks) && body.bait_stacks == training_bait_stacks && previous_bait_stacks != training_bait_stacks)
		body.bait_stacks = previous_bait_stacks
		cleared++
	if(bait_dodge_delay || bait_dodge_limit)
		body.dodgetime = clamp(body.dodgetime - bait_dodge_delay, 0, CLICK_CD_DODGE)
		body.max_dodge = clamp(body.max_dodge - bait_dodge_limit, MAX_DODGE_FLOOR, MAX_DODGE_CEIL)
		body.hud_used?.defdelay?.mark_dirty()
		cleared++
	return cleared

/datum/z121_dummy_safety/proc/capture_condition()
	opening_parts = list()
	opening_organs = list()
	for(var/obj/item/bodypart/part as anything in body.bodyparts)
		opening_parts[part] = list(BRUTE = part.brute_dam, BURN = part.burn_dam, STAMINA = part.stamina_dam)
	for(var/obj/item/organ/organ as anything in body.internal_organs)
		opening_organs[organ] = organ.damage
	part_limits = list()
	organ_limits = list()
	loss_limits = list()
	control_limits = list()
	opening_pain = body.get_complex_pain()
	opening_fatigue = body.stamina
	opening_energy = body.energy
	opening_last_fatigued = body.last_fatigued

/datum/z121_dummy_safety/proc/before_training_part(obj/item/bodypart/part)
	if(restoring || part.owner != body || !(part in opening_parts))
		return
	var/list/limits = opening_parts[part]
	part_limits[part] = limits
	limits[BRUTE] = min(limits[BRUTE], part.brute_dam)
	limits[BURN] = min(limits[BURN], part.burn_dam)
	limits[STAMINA] = min(limits[STAMINA], part.stamina_dam)

/datum/z121_dummy_safety/proc/before_training_organ(obj/item/organ/organ)
	if(!restoring && organ.owner == body && (organ in opening_organs))
		var/limit = (organ in organ_limits) ? organ_limits[organ] : opening_organs[organ]
		organ_limits[organ] = min(limit, organ.damage)

/datum/z121_dummy_safety/proc/before_training_loss(kind)
	if(restoring)
		return
	var/current = body.get_damage_amount(kind)
	loss_limits[kind] = (kind in loss_limits) ? min(loss_limits[kind], current) : current

/datum/z121_dummy_safety/proc/restore_parts()
	var/total = 0
	var/count = 0
	for(var/obj/item/bodypart/part as anything in part_limits)
		if(QDELETED(part) || part.owner != body || !(part in body.bodyparts))
			continue
		var/list/limits = part_limits[part]
		var/old = part.brute_dam + part.burn_dam + part.stamina_dam
		// heal_damage 会被强化增幅，也会被圣火拦截。直接撤销本场差额后做同样的刷新。
		part.brute_dam = min(part.brute_dam, limits[BRUTE])
		part.burn_dam = min(part.burn_dam, limits[BURN])
		part.stamina_dam = min(part.stamina_dam, limits[STAMINA])
		var/removed = old - (part.brute_dam + part.burn_dam + part.stamina_dam)
		if(removed <= 0)
			continue
		total += removed
		count++
		part.consider_processing()
		part.update_disabled()
		part.update_bodypart_damage_state()
	if(count)
		recovery += "已修复 [count] 个部位共 [round(total, 0.01)] 点损伤。"
		body.mark_zone_selector_hud_dirty()
		body.update_damage_overlays()
	var/organ_total = 0
	for(var/obj/item/organ/organ as anything in organ_limits)
		if(QDELETED(organ) || organ.owner != body || !(organ in body.internal_organs) || organ.damage <= organ_limits[organ])
			continue
		var/old = organ.damage
		organ.setOrganDamage(organ_limits[organ])
		organ_total += old - organ.damage
	if(organ_total > 0)
		recovery += "已修复 [round(organ_total, 0.01)] 点器官损伤。"
	var/static/list/labels = list(OXY = "缺氧", TOX = "毒素", CLONE = "细胞")
	for(var/kind in loss_limits)
		var/old = body.get_damage_amount(kind)
		if(old <= loss_limits[kind])
			continue
		switch(kind)
			if(OXY)
				body.setOxyLoss(loss_limits[kind], FALSE, TRUE)
			if(TOX)
				body.setToxLoss(loss_limits[kind], FALSE, TRUE)
			if(CLONE)
				body.setCloneLoss(loss_limits[kind], FALSE, TRUE)
		var/removed = old - body.get_damage_amount(kind)
		if(removed > 0)
			recovery += "已消除 [round(removed, 0.01)] 点[labels[kind]]损伤。"

// 耐力在原生代码中按疲劳记正数。只记录实际支出，回气和恢复精力都冲减可返还额度。
/datum/z121_dummy_safety/proc/before_exertion(added)
	exerting = !restoring && added > 0 && (usr == body || usr == round_owner.pawn || training_damage())
	fatigue_before = body.stamina
	energy_before = body.energy
	heart_before = body.heart_attacking
	timers_before = length(body.active_timers)

/datum/z121_dummy_safety/proc/after_exertion()
	if(restoring || QDELETED(body))
		return
	var/change = body.stamina - fatigue_before
	if(change < 0 || exerting)
		training_fatigue = max(0, training_fatigue + change)
	if(!exerting)
		return
	exerting = FALSE
	last_training_fatigue = body.last_fatigued
	training_energy += max(0, energy_before - body.energy)
	if(body.last_fatigued == world.time + 3 SECONDS || (!heart_before && body.heart_attacking))
		defer_controls(TRUE, timers_before)

// 战斗姿态本身也有持续消耗。独立施法、疾病和其他直接调用 energy_add 的支出不计入。
/mob/living/carbon/human/update_energy()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	var/previous = energy
	. = ..()
	if(!QDELETED(safety) && !safety.restoring && cmode)
		safety.training_energy = max(0, safety.training_energy + previous - energy)

// 原生 paincrit 和力竭将控制延迟一秒。仅接管此次调用刚创建的对应回调，
// 交给场次持有，结束后不再触发，不改变玩家已有的控制或心脏病计时。
/datum/z121_dummy_safety/proc/defer_controls(exhaustion, previous_count)
	for(var/i = length(body.active_timers); i > previous_count; i--)
		var/datum/timedevent/event = body.active_timers[i]
		if(event.spent || event.timeToRun != world.time + event.wait || !findtext(event.source, exhaustion ? "energystamina.dm:" : "life.dm:"))
			continue
		var/datum/callback/pending = event.callBack
		if(exhaustion && !heart_before && pending.delegate == TYPE_PROC_REF(/mob/living/carbon, finish_heart_attack))
			deltimer(event)
			body.heart_attacking = FALSE
			defeat()
			continue
		if(event.wait != CEILING(1 SECONDS, world.tick_lag) || pending.arguments?[1] != (exhaustion ? 30 : 110))
			continue
		if(pending.delegate != TYPE_PROC_REF(/mob/living, Knockdown) && pending.delegate != (exhaustion ? TYPE_PROC_REF(/mob/living, Immobilize) : TYPE_PROC_REF(/mob/living, Stun)))
			continue
		deltimer(event)
		addtimer(CALLBACK(src, PROC_REF(resolve_control), pending), 1 SECONDS)

/datum/z121_dummy_safety/proc/resolve_control(datum/callback/pending)
	if(restoring || halted || QDELETED(body) || body.z121_dummy_safety != src)
		return
	resolving_control = TRUE
	pending.Invoke()
	resolving_control = FALSE

/mob/living/carbon/human/paincrit()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || safety.restoring || safety.resolving_control || !safety.training_damage())
		return ..()
	var/previous_count = length(active_timers)
	var/old_stutter = stuttering
	safety.resolving_control = TRUE
	. = ..()
	if(!QDELETED(safety))
		safety.finish_pain(previous_count, old_stutter)

/mob/living/carbon/human/handle_random_events()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || safety.restoring || safety.resolving_control || !length(safety.part_limits) || safety.opening_pain >= pain_threshold || get_complex_pain() <= safety.opening_pain)
		return ..()
	var/previous_count = length(active_timers)
	var/old_stutter = stuttering
	safety.resolving_control = TRUE
	. = ..()
	if(!QDELETED(safety))
		safety.finish_pain(previous_count, old_stutter)

/datum/z121_dummy_safety/proc/finish_pain(previous_count, old_stutter)
	resolving_control = FALSE
	track_stutter(old_stutter)
	defer_controls(FALSE, previous_count)

/datum/z121_dummy_safety/proc/track_stutter(previous)
	if(body.stuttering > previous)
		stutter_limit = isnull(stutter_limit) ? previous : min(previous, stutter_limit)

// 只给实际生效的控制实例记录绝对到期时间。外界再次延长同一效果时保留其延长部分。
/datum/z121_dummy_safety/proc/track_control(datum/status_effect/effect, old_end, amount)
	if(restoring || QDELETED(effect) || effect.owner != body || old_end < 0 || effect.duration < 0 || amount <= 0)
		return
	if(resolving_control || training_damage())
		if(effect.duration > old_end)
			control_limits[effect] = (effect in control_limits) ? min(control_limits[effect], old_end) : old_end
	else if(effect in control_limits)
		control_limits[effect] = max(control_limits[effect], world.time + amount)

#define Z121_DUMMY_CONTROL(path, effect_type) \
path { \
	var/datum/z121_dummy_safety/safety = z121_dummy_safety; \
	if(!safety || safety.restoring) return ..(); \
	var/datum/status_effect/previous = has_status_effect(effect_type); \
	var/old_end = previous?.duration || 0; \
	. = ..(); \
	if(!QDELETED(safety) && istype(., /datum/status_effect)) safety.track_control(., old_end, amount); \
}

Z121_DUMMY_CONTROL(/mob/living/carbon/Stun(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_STUN)
Z121_DUMMY_CONTROL(/mob/living/carbon/Knockdown(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_KNOCKDOWN)
Z121_DUMMY_CONTROL(/mob/living/carbon/Immobilize(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_IMMOBILIZED)
Z121_DUMMY_CONTROL(/mob/living/carbon/Paralyze(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_PARALYZED)
Z121_DUMMY_CONTROL(/mob/living/carbon/Unconscious(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_UNCONSCIOUS)
Z121_DUMMY_CONTROL(/mob/living/carbon/Sleeping(amount, updating = TRUE, ignore_canstun = FALSE), STATUS_EFFECT_SLEEPING)
Z121_DUMMY_CONTROL(/mob/living/carbon/OffBalance(amount, updating = TRUE), STATUS_EFFECT_OFFBALANCED)

#undef Z121_DUMMY_CONTROL

// 战技及架反直接施加的唯一状态。只有新建的实例会走到这里。
/datum/status_effect/debuff/exposed/on_apply()
	. = ..()
	if(.)
		owner?.z121_dummy_safety?.track_control(src, 0, duration)

/datum/status_effect/debuff/vulnerable/on_apply()
	. = ..()
	if(.)
		owner?.z121_dummy_safety?.track_control(src, 0, duration)

/datum/status_effect/debuff/clickcd/on_apply()
	. = ..()
	if(.)
		owner?.z121_dummy_safety?.track_control(src, 0, duration)

// 原生 refresh 以初始时长重新计时，可能比开场已有的自定义时长短。外部续期直接接管实例。
/datum/z121_dummy_safety/proc/track_debuff_refresh(datum/status_effect/effect, previous)
	if(restoring || effect.owner != body)
		return
	if(!training_damage())
		control_limits -= effect
		return
	var/old_end = (effect in control_limits) ? control_limits[effect] : previous
	effect.duration = max(old_end, effect.duration)
	track_control(effect, old_end, effect.duration - world.time)

/datum/status_effect/debuff/exposed/refresh()
	var/previous = duration
	. = ..()
	owner?.z121_dummy_safety?.track_debuff_refresh(src, previous)

/datum/status_effect/debuff/clickcd/refresh()
	var/previous = duration
	. = ..()
	owner?.z121_dummy_safety?.track_debuff_refresh(src, previous)

// 原生架反与力竭还会直接推迟下一次操作。仅还原本场最后一次写入的公共冷却，保留手部出招冷却。
/mob/living/carbon/human/changeNext_move(num, hand, override = FALSE)
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || hand)
		return ..()
	var/before = next_move
	var/training = safety.training_damage() || (safety.exerting && num == CLICK_CD_EXHAUSTED)
	// 较短的外部操作延迟会被人偶施加的长延迟盖住。按原生逻辑更新外部基线，再取两者中的较晚时间。
	var/overlap = !training && !override && before > world.time && before == safety.training_move
	if(overlap)
		next_move = safety.previous_move
	. = ..()
	if(QDELETED(safety))
		return
	if(overlap && next_move < before)
		safety.previous_move = next_move
		next_move = before
	else if(!training)
		safety.training_move = null
	else if(next_move > before)
		if(isnull(safety.training_move) || safety.training_move != before)
			safety.previous_move = before
		safety.training_move = next_move

/datum/status_effect/debuff/hobbled/on_creation(mob/living/new_owner, ...)
	. = ..()
	if(.)
		owner?.z121_dummy_safety?.track_control(src, 0, duration)

/mob/living/carbon/human/Slowdown(amount)
	var/old = slowdown
	. = ..()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || safety.restoring || amount <= 0)
		return
	if(safety.training_damage())
		if(slowdown > old)
			safety.slowdown_limit = isnull(safety.slowdown_limit) ? old : min(old, safety.slowdown_limit)
	else if(!isnull(safety.slowdown_limit) && (status_flags & CANSTUN) && !HAS_TRAIT(src, TRAIT_STUNIMMUNE))
		safety.slowdown_limit = max(safety.slowdown_limit, amount)

/mob/living/carbon/human/blur_eyes(amount)
	var/old = eye_blurry
	. = ..()
	var/datum/z121_dummy_safety/safety = z121_dummy_safety
	if(!safety || safety.restoring || amount <= 0)
		return
	var/blood_blur = safety.processing_blood && safety.training_blood_loss > 0 && get_blood_volume() + safety.training_blood_loss >= BLOOD_VOLUME_OKAY
	if(safety.exerting || blood_blur || safety.training_damage())
		if(eye_blurry > old)
			safety.blur_limit = isnull(safety.blur_limit) ? old : min(old, safety.blur_limit)
	else if(!isnull(safety.blur_limit))
		safety.blur_limit = max(safety.blur_limit, amount)

/mob/living/carbon/human/Dizzy(amount)
	var/old = dizziness
	. = ..()
	if(!z121_dummy_safety || amount <= 0)
		return
	if(z121_dummy_safety.training_damage())
		if(dizziness > old)
			z121_dummy_safety.dizzy_limit = isnull(z121_dummy_safety.dizzy_limit) ? old : min(old, z121_dummy_safety.dizzy_limit)
	else if(!isnull(z121_dummy_safety.dizzy_limit))
		z121_dummy_safety.dizzy_limit = max(z121_dummy_safety.dizzy_limit, amount)

// 这些数值按生命周期递减。让旧效果照常衰减。
/mob/living/carbon/human/handle_status_effects()
	var/old = slowdown
	var/old_stutter = stuttering
	var/old_dizzy = dizziness
	. = ..()
	if(z121_dummy_safety && !isnull(z121_dummy_safety.dizzy_limit) && dizziness < old_dizzy)
		z121_dummy_safety.dizzy_limit = max(0, z121_dummy_safety.dizzy_limit + dizziness - old_dizzy)
	if(z121_dummy_safety && !isnull(z121_dummy_safety.stutter_limit))
		z121_dummy_safety.stutter_limit = max(0, z121_dummy_safety.stutter_limit + stuttering - old_stutter)
	if(z121_dummy_safety && !isnull(z121_dummy_safety.slowdown_limit) && slowdown < old)
		z121_dummy_safety.slowdown_limit = max(0, z121_dummy_safety.slowdown_limit - (old - slowdown))

/mob/living/carbon/human/adjust_blurriness(amount)
	var/old = eye_blurry
	. = ..()
	if(z121_dummy_safety && !isnull(z121_dummy_safety.blur_limit))
		z121_dummy_safety.blur_limit = max(0, z121_dummy_safety.blur_limit + eye_blurry - old)

/datum/z121_dummy_safety/proc/restore_condition(pain_before)
	if(QDELETED(body) || body.stat == DEAD)
		return
	restore_parts()
	var/pain_removed = pain_before - body.get_complex_pain()
	if(pain_removed > 0)
		recovery += "肢体疼痛减轻 [round(pain_removed, 0.01)] 点。"
	var/cleared = restore_bait()
	for(var/datum/status_effect/effect as anything in control_limits)
		if(QDELETED(effect) || effect.owner != body || effect.duration <= control_limits[effect])
			continue
		if(control_limits[effect] > world.time)
			effect.duration = control_limits[effect]
			effect.linked_alert?.update_countdown(effect.duration - world.time)
		else
			qdel(effect)
		cleared++
	if(!isnull(slowdown_limit) && body.slowdown > slowdown_limit)
		body.slowdown = slowdown_limit
		if(!body.slowdown)
			body.remove_movespeed_modifier(MOVESPEED_ID_LIVING_SLOWDOWN_STATUS)
		cleared++
	if(!isnull(blur_limit) && body.eye_blurry > blur_limit)
		body.set_blurriness(blur_limit)
		cleared++
	if(!isnull(stutter_limit) && body.stuttering > stutter_limit)
		body.stuttering = stutter_limit
		cleared++
	if(!isnull(dizzy_limit) && body.dizziness > dizzy_limit)
		body.set_dizziness(dizzy_limit)
		cleared++
	if(training_move > world.time && body.next_move == training_move)
		body.next_move = previous_move
		body.hud_used?.cdmid?.mark_dirty()
		cleared++
	if(cleared)
		recovery += "已解除或缩短 [cleared] 项本场造成的控制与不适。"
	var/fatigue = min(training_fatigue, body.stamina - opening_fatigue)
	if(fatigue > 0)
		body.stamina -= fatigue
		recovery += "已恢复 [round(fatigue, 0.01)] 点体力。"
	if(!isnull(last_training_fatigue) && body.last_fatigued == last_training_fatigue)
		body.last_fatigued = min(body.last_fatigued, opening_last_fatigued)
	var/energy = min(training_energy, min(opening_energy, body.max_energy) - body.energy)
	if(energy > 0)
		body.energy += energy
		recovery += "已恢复 [round(energy, 0.01)] 点精力。"
	body.updatehealth()
	body.update_stamina_hud()
	body.update_energy_hud()
	body.mark_pain_hud_dirty()
	body.update_blood_hud()
