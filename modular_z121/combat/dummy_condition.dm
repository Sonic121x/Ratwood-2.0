// 同部位的同类伤害只有一个总值。仅登记人偶命中的实增量，先用治疗抵扣可撤销部分。
// 两次采样间的其他变化（例如爆炸直接写入肢体伤害）不增加人偶的恢复额度。
/datum/z121_dummy_damage
	var/list/observed = list()
	var/list/refundable = list()

/datum/z121_dummy_damage/proc/observe(kind, value, training = FALSE)
	var/previous = observed[kind]
	if(!isnull(previous) && (training || value < previous))
		refundable[kind] = clamp(refundable[kind] + (value - previous), 0, max(0, value))
	observed[kind] = value
	return value - refundable[kind]

/datum/z121_dummy_damage/proc/observe_part(obj/item/bodypart/part, training = FALSE)
	observe(BRUTE, part.brute_dam, training)
	observe(BURN, part.burn_dam, training)
	observe(STAMINA, part.stamina_dam, training)

// 两次受伤之间的治疗也可能紧接着一次直接赋值，不能等到战后再猜测其抵扣量。
/obj/item/bodypart/heal_damage(brute, burn, stamina, required_status, updating_health = TRUE)
	var/datum/z121_dummy_damage/entry = owner?.z121_dummy_safety?.part_damage?[src]
	if(!entry)
		return ..()
	entry.observe_part(src)
	. = ..()
	if(!QDELETED(src))
		entry.observe_part(src)

/datum/z121_dummy_damage/proc/observe_organ(obj/item/organ/organ, training = FALSE)
	observe("damage", organ.damage, training)
	if(istype(organ, /obj/item/organ/ears))
		var/obj/item/organ/ears/ears = organ
		observe("deaf", ears.deaf, training)

/datum/z121_dummy_safety
	var/list/opening_parts
	var/list/opening_organs
	var/list/part_damage = list()
	var/list/organ_damage = list()
	var/datum/z121_dummy_damage/loss_damage = new
	var/list/severed = list()
	var/list/removed_organs = list()
	var/list/failing_organs = list()
	var/list/embedded = list()
	var/datum/mind/original_mind
	var/list/stress_limbs
	var/list/prior_limb_stress
	var/datum/stressevent/training_limb_stress
	var/training_stress_time
	var/training_stress_stacks
	var/list/limb_stress_report

/datum/z121_dummy_safety/proc/capture_condition()
	opening_parts = body.bodyparts.Copy()
	opening_organs = body.internal_organs.Copy()
	for(var/obj/item/organ/organ as anything in opening_organs)
		if(organ.organ_flags & ORGAN_FAILING)
			failing_organs |= organ
	original_mind = body.mind
	RegisterSignal(body, COMSIG_MOB_ORGAN_REMOVED, PROC_REF(organ_removed))

// 断肢信号早于抵抗重创，直接拆肢又没有该信号。只以原肢实际脱落时的来源为准。
/obj/item/bodypart/drop_limb(special)
	var/datum/z121_dummy_safety/record = owner?.z121_dummy_safety
	if(!record || !(src in record.opening_parts))
		return ..()
	var/training = record.training_damage()
	. = ..()
	if(QDELETED(record) || owner == record.body)
		return
	if(training)
		record.severed |= src
	else
		record.severed -= src

// 本人失肢心情只有一个实例，再次失肢即使已满层也会刷新时间。保留原绝对时间，
// 不能在结算时重新 add_stress，也不能只在开场记账（期间旧心情可能自然到期）。
/datum/z121_dummy_safety/proc/capture_limb_stress(obj/item/bodypart/part)
	if(!(part in opening_parts) || !part.is_organic_limb() || !training_damage())
		return
	var/datum/stressevent/event = body.get_stress_event(/datum/stressevent/dismembered)
	return list("event" = event, "time" = event?.time_added, "stacks" = event?.stacks)

/datum/z121_dummy_safety/proc/note_limb_stress(obj/item/bodypart/part, list/prior)
	if(restoring || QDELETED(body) || body.z121_dummy_safety != src || !(part in severed) || part.owner == body)
		return
	var/datum/stressevent/event = body.get_stress_event(/datum/stressevent/dismembered)
	if(!event || event.time_added != world.time)
		return
	// 多次连断只保留首次刷新前的状态。如果中途发生外部变化，新的基线优先。
	if(!prior_limb_stress || prior["event"] != training_limb_stress || prior["time"] != training_stress_time || prior["stacks"] != training_stress_stacks)
		prior_limb_stress = prior
	training_limb_stress = event
	training_stress_time = event.time_added
	training_stress_stacks = event.stacks
	LAZYSET(stress_limbs, part.body_zone, part)
	limb_stress_report = list("涉及部位数" = length(stress_limbs), "结果" = "未结算，原身体不可恢复。")

/datum/z121_dummy_safety/proc/restore_limb_stress()
	var/datum/stressevent/event = body.get_stress_event(/datum/stressevent/dismembered)
	if(!event)
		return "断肢心情已经消退。"
	if(event != training_limb_stress || event.time_added != training_stress_time || event.stacks != training_stress_stacks)
		return "断肢心情已由其他来源更新，按现状保留。"
	// 仅核对造成该心情的原肢体，不能用接回的器官总数或其他替代肢体抵消。
	for(var/zone in stress_limbs)
		var/obj/item/bodypart/part = stress_limbs[zone]
		if(QDELETED(part) || part.owner != body || body.bodyparts_by_zone[zone] != part)
			return "原肢体尚未全部接回，保留断肢心情。"
	if(prior_limb_stress["event"] == event && prior_limb_stress["time"] + event.timer > world.time)
		event.time_added = prior_limb_stress["time"]
		event.stacks = prior_limb_stress["stacks"]
		return "断肢心情已恢复至原有期限。"
	body.remove_stress(/datum/stressevent/dismembered)
	return "已消除本场对练造成的断肢心情。"

/datum/z121_dummy_safety/proc/organ_removed(mob/living/source, obj/item/organ/organ)
	SIGNAL_HANDLER
	if(restoring || !(organ in opening_organs))
		return
	if(training_damage())
		removed_organs |= organ
	else
		removed_organs -= organ

/datum/z121_dummy_safety/proc/can_return_organ(obj/item/organ/organ)
	if(QDELETED(organ) || !(organ in removed_organs) || organ.owner || body.getorganslot(organ.slot))
		return FALSE
	if(istype(organ, /obj/item/organ/brain))
		var/obj/item/organ/brain/brain = organ
		if(brain.is_foreign_to(body) || (brain.brainmob?.mind && brain.brainmob.mind != original_mind) || (brain.brainmob?.key && !brain.brainmob.mind))
			return FALSE
	return TRUE

/datum/z121_dummy_safety/proc/can_return_limb(obj/item/bodypart/part)
	if(QDELETED(part) || part.owner || !isturf(part.loc) || body.get_bodypart(part.body_zone))
		return FALSE
	// attach_limb 会连同内部器官一起移植。不得挤走替代器官、接回别人的脑或召回持有中的肢体。
	for(var/obj/item/organ/stored in part)
		if(!can_return_organ(stored))
			return FALSE
	if(istype(part, /obj/item/bodypart/head))
		var/obj/item/bodypart/head/head = part
		if((head.brainmob?.mind && head.brainmob.mind != original_mind) || (head.brainmob?.key && !head.brainmob.mind))
			return FALSE
		if(head.brain && (!can_return_organ(head.brain) || head.brain.loc != head))
			return FALSE
	return TRUE

/datum/z121_dummy_safety/proc/restore_anatomy()
	var/rejoined = 0
	var/missing = 0
	for(var/obj/item/bodypart/part as anything in severed)
		if(!QDELETED(part) && part.owner == body)
			continue
		if(can_return_limb(part))
			part.throwing?.finalize(FALSE)
			if(can_return_limb(part))
				// 避免原生重接时再次执行本场重创的致死或致残效果。
				for(var/datum/wound/wound as anything in part.wounds)
					if((wound in training_wounds) && !wound.owner && !wound.bodypart_owner)
						part.wounds -= wound
						qdel(wound)
				if(part.attach_limb(body, TRUE))
					rejoined++
					continue
		missing++
	for(var/obj/item/organ/organ as anything in removed_organs)
		if(!QDELETED(organ) && organ.owner == body)
			continue
		if(can_return_organ(organ) && isturf(organ.loc) && body.get_bodypart(organ.zone_checked))
			organ.Insert(body, TRUE)
			if(organ.owner == body)
				rejoined++
				continue
		missing++
	for(var/obj/item/item as anything in embedded)
		var/obj/item/bodypart/part = embedded[item]
		if(!QDELETED(item) && !QDELETED(part) && part.owner == body && (item in part.embedded_objects))
			part.remove_embedded_object(item)
	if(rejoined)
		body.update_mobility()
		recovery += "已接回 [rejoined] 个脱落部件。"
	if(missing)
		recovery += "有 [missing] 个原部件丢失或无法安全接回。"
	return !missing

/datum/z121_dummy_safety/proc/track_part(obj/item/bodypart/part, training)
	if(restoring || part.owner != body || !(part in opening_parts))
		return
	var/datum/z121_dummy_damage/entry = part_damage[part]
	if(!entry && training)
		entry = new
		part_damage[part] = entry
	entry?.observe_part(part)
	return entry

/datum/z121_dummy_safety/proc/track_organ(obj/item/organ/organ, training)
	if(restoring || organ.owner != body || !(organ in opening_organs))
		return
	var/datum/z121_dummy_damage/entry = organ_damage[organ]
	if(!entry && training)
		entry = new
		organ_damage[organ] = entry
	entry?.observe_organ(organ)
	return entry

/datum/z121_dummy_safety/proc/before_loss(kind)
	loss_damage.observe(kind, body.get_damage_amount(kind))
	return (kind == OXY && training_hypoxia()) || training_damage()

/datum/z121_dummy_safety/proc/after_loss(kind, training, absolute = FALSE)
	if(!restoring && !QDELETED(body))
		var/value = body.get_damage_amount(kind)
		// 外部回溯或管理操作直接写入更高的总伤，不沿用被覆盖的对练份额。
		if(absolute && !training && value > loss_damage.observed[kind])
			loss_damage.refundable -= kind
		loss_damage.observe(kind, value, training)

/datum/z121_dummy_safety/proc/restore_parts()
	var/total = 0
	var/count = 0
	for(var/obj/item/bodypart/part as anything in part_damage)
		if(QDELETED(part) || part.owner != body || !(part in body.bodyparts))
			continue
		var/datum/z121_dummy_damage/entry = part_damage[part]
		var/old = part.brute_dam + part.burn_dam + part.stamina_dam
		var/old_burn = part.burn_dam
		// heal_damage 会被强化增幅，也会被圣火拦截。直接撤销本场差额后做同样的刷新。
		part.brute_dam = entry.observe(BRUTE, part.brute_dam)
		part.burn_dam = entry.observe(BURN, part.burn_dam)
		part.stamina_dam = entry.observe(STAMINA, part.stamina_dam)
		var/removed = old - (part.brute_dam + part.burn_dam + part.stamina_dam)
		if(removed <= 0)
			continue
		total += removed
		count++
		if(old_burn != part.burn_dam)
			for(var/datum/wound/dynamic/burn/burn in part.wounds)
				burn.update_stage()
		part.consider_processing()
		part.update_disabled()
		part.update_bodypart_damage_state()
	if(count)
		recovery += "已修复 [count] 个部位共 [round(total, 0.01)] 点损伤。"
		body.mark_zone_selector_hud_dirty()
		body.update_damage_overlays()
	var/organ_total = 0
	for(var/obj/item/organ/organ as anything in organ_damage)
		if(QDELETED(organ) || organ.owner != body || !(organ in body.internal_organs))
			continue
		var/datum/z121_dummy_damage/entry = organ_damage[organ]
		if(istype(organ, /obj/item/organ/ears))
			var/obj/item/organ/ears/ears = organ
			ears.deaf = entry.observe("deaf", ears.deaf)
		var/old = organ.damage
		var/retained = entry.observe("damage", old)
		if(old <= retained)
			continue
		organ.setOrganDamage(retained)
		if(organ.damage < organ.maxHealth && !(organ in failing_organs))
			organ.organ_flags &= ~ORGAN_FAILING
		organ_total += old - organ.damage
	if(organ_total > 0)
		recovery += "已修复 [round(organ_total, 0.01)] 点器官损伤。"
	var/static/list/labels = list(OXY = "缺氧", TOX = "毒素", CLONE = "细胞")
	for(var/kind in loss_damage.refundable)
		var/old = body.get_damage_amount(kind)
		var/retained = loss_damage.observe(kind, old)
		if(old <= retained)
			continue
		switch(kind)
			if(OXY)
				body.setOxyLoss(retained, FALSE, TRUE)
			if(TOX)
				body.setToxLoss(retained, FALSE, TRUE)
			if(CLONE)
				body.setCloneLoss(retained, FALSE, TRUE)
		var/removed = old - body.get_damage_amount(kind)
		if(removed > 0)
			recovery += "已消除 [round(removed, 0.01)] 点[labels[kind]]损伤。"

/datum/z121_dummy_safety/proc/restore_condition()
	restore_parts()
	body.updatehealth()
	if(body.stat == DEAD)
		// 不走管理员全愈、换脑或强制转移玩家的路径。
		if(!training_death || !body.revive(FALSE, FALSE))
			recovery += "未能复活原身体。"
			return FALSE
		recovery += "已复活因本场对练死亡的挑战者。"
	body.mark_pain_hud_dirty()
	body.mark_zone_selector_hud_dirty()
	body.update_blood_hud()
	return TRUE
