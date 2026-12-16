// 物品的归属与本场的拾取计划分开。点化前、他人掉落以及仅在地上看到的物品不建立记录。
/datum/z121_weapon_trace
	var/datum/weakref/body_ref
	var/datum/weakref/weapon_ref
	var/datum/weakref/held_with
	var/dropped_hand
	var/dropped_at
	var/grip

/datum/z121_weapon_trace/New(mob/living/carbon/human/body, obj/item/weapon, hand, held_grip)
	..()
	body_ref = WEAKREF(body)
	weapon_ref = WEAKREF(weapon)
	dropped_hand = hand
	dropped_at = world.time
	grip = held_grip
	RegisterSignal(body, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(changed_floor))
	RegisterSignal(weapon, COMSIG_MOVABLE_MOVED, PROC_REF(item_moved))
	RegisterSignal(weapon, COMSIG_ITEM_BROKEN, PROC_REF(item_broken))
	RegisterSignal(weapon, COMSIG_QDELETING, PROC_REF(item_deleted))

/datum/z121_weapon_trace/proc/changed_floor()
	SIGNAL_HANDLER
	expire("跨层")

/datum/z121_weapon_trace/proc/item_broken()
	SIGNAL_HANDLER
	expire("武器损坏")

/datum/z121_weapon_trace/proc/item_deleted()
	SIGNAL_HANDLER
	expire("物品删除")

// COMSIG_ITEM_PICKUP 先于 put_in_active_hand，甚至可能拾取失败。移动到本人身上时
// held_items 也还没写入，等原生交互返回后再由会话确认手位。
/datum/z121_weapon_trace/proc/item_moved(obj/item/weapon)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/body = body_ref.resolve()
	if(!body || !weapon.loc)
		expire("物品失效")
	else if(weapon.loc == body)
		if(!body.z121_combat_ai)
			expire("自行取回")
	else if(!isturf(weapon.loc))
		expire(ismob(weapon.loc) ? "他人拿走" : "收纳或转移")
	else if(weapon.z != body.z)
		expire("跨层")

/datum/z121_weapon_trace/proc/expire(reason)
	var/mob/living/carbon/human/body = body_ref.resolve()
	if(body?.z121_npc_pilot)
		body.z121_npc_pilot.weapon_traces -= src
	var/datum/z121_ai_fight/fight = body?.z121_combat_ai
	if(fight)
		for(var/datum/z121_weapon_drop/loss as anything in fight.weapon_losses)
			if(loss.trace == src)
				fight.finish_weapon_loss(loss, reason)
				break
	qdel(src)

/datum/z121_weapon_drop
	var/datum/z121_weapon_trace/trace
	var/before_combat = FALSE
	var/datum/weakref/weapon_ref
	var/hand
	var/dropped_hand
	var/dropped_at
	var/next_attempt = 0
	var/attempts = 0
	var/last_reason
	var/list/delays = list()
	var/list/detail
	var/skipped_unsafe = FALSE
	var/had_opportunity = FALSE
	// 只有另一件物品实际入手才建立接续关系。仅记录实例，不能按同名武器认领。
	var/partner_at

/datum/z121_weapon_drop/proc/partner_held(mob/living/carbon/human/body)
	if(isnull(partner_at))
		return FALSE
	var/obj/item/partner = trace.held_with?.resolve()
	return partner && !partner.obj_broken && body.get_held_index_of_item(partner)

/datum/z121_ai_fight
	var/list/weapon_losses = list()
	var/weapon_memory_closed = FALSE
	var/needs_backup_hand = FALSE
	var/list/recap_weapon_drops = list(0, 0)
	var/list/recap_weapon_pickups = list(0, 0)
	var/list/recap_weapon_skips = list(0, 0)
	var/list/pickup_history = list()
	var/list/pickup_delays = list()
	var/list/pickup_results = list()
	var/list/pickup_grips = list()
	var/pickup_carryover = 0
	var/pickup_from_before = 0
	var/pickup_attempts = 0
	var/pickup_steps = 0
	var/pickup_elapsed = 0
	var/pickup_empty_at
	var/pickup_empty_time = 0
	var/pickup_unarmed_at
	var/pickup_unarmed_time = 0
	var/pickup_was_down = FALSE
	var/pickup_stood_at
	var/pickup_standing_time = 0
	var/pickup_standing_count = 0
	var/paired_pickups = 0
	var/paired_recovered = 0
	var/paired_delay = 0

/obj/item/proc/z121_grip_label()
	var/datum/alt_grip/mode = current_alt_grip
	var/label = wielded ? "双手" : "单手"
	return mode ? "[label]·[initial(mode.name)]" : label

// 倒地与卸装会重建手部意图。判定脱手资格只取落地前的真实物品和手位。
/obj/item/proc/z121_recoverable_weapon(list/held_intents)
	if(obj_broken || (item_flags & (ABSTRACT|NOBLUDGEON)) || istype(src, /obj/item/grabbing))
		return FALSE
	if(istype(src, /obj/item/rogueweapon/shield))
		return TRUE
	if(!force && !force_wielded)
		return FALSE
	// 特殊握法可能只在手中提供招式，卸装中又可能已清空手部列表。
	for(var/datum/intent/held in held_intents)
		if(held.masteritem == src && !held.no_attack && !held.tranged && !held.tshield)
			return TRUE
	for(var/list/intents in list(possible_item_intents, gripped_intents))
		for(var/datum/intent/option as anything in intents)
			if(ispath(option, /datum/intent))
				if(!initial(option.no_attack) && !initial(option.tranged) && !initial(option.tshield))
					return TRUE
			else if(istype(option) && !option.no_attack && !option.tranged && !option.tshield)
				return TRUE
	return FALSE

/mob/living/carbon/human/dropItemToGround(obj/item/I, force = FALSE, silent = TRUE)
	var/datum/z121_ai_fight/session = z121_combat_ai
	var/datum/z121_npc_pilot/pilot = z121_npc_pilot
	var/hand
	var/held_grip
	var/was_active
	var/obj/item/partner
	if((session || pilot) && !QDELETED(I))
		hand = get_held_index_of_item(I)
		if(hand && hand <= 2 && I.z121_recoverable_weapon(hand == active_hand_index ? possible_a_intents : possible_offhand_intents))
			held_grip = I.z121_grip_label()
			was_active = hand == active_hand_index
			partner = get_item_for_held_index(3 - hand)
	. = ..()
	if(!. || !held_grip || QDELETED(I) || I.obj_broken || !isturf(I.loc) || I.z != z)
		return
	if(QDELETED(session) || session != z121_combat_ai || session.weapon_memory_closed)
		session = null
	if(QDELETED(pilot) || pilot != z121_npc_pilot)
		pilot = null
	if(!session && (!pilot || stat == DEAD))
		return
	// 原生拾取未完成又落地时沿用原记录，不能重复订阅信号或重置补步次数。
	if(pilot)
		for(var/datum/z121_weapon_trace/pending as anything in pilot.weapon_traces)
			if(pending.weapon_ref.resolve() == I)
				return
	else if(session)
		for(var/datum/z121_weapon_drop/loss as anything in session.weapon_losses)
			if(loss.weapon_ref.resolve() == I)
				return
	var/datum/z121_weapon_trace/trace = new(src, I, hand, held_grip)
	if(!QDELETED(partner) && partner != I)
		trace.held_with = WEAKREF(partner)
	if(pilot)
		pilot.weapon_traces += trace
	if(session)
		session.note_dropped_weapon(trace, FALSE)
		if(was_active)
			session.needs_backup_hand = TRUE

/datum/z121_ai_fight/proc/init_weapon_memory()
	if(!npc_pilot)
		return
	for(var/datum/z121_weapon_trace/trace as anything in npc_pilot.weapon_traces.Copy())
		var/obj/item/weapon = trace.weapon_ref.resolve()
		if(!weapon || weapon.obj_broken || !isturf(weapon.loc) || weapon.z != fighter.z || trace.body_ref.resolve() != fighter)
			trace.expire("物品失效")
			continue
		note_dropped_weapon(trace, TRUE)

/datum/z121_ai_fight/proc/note_dropped_weapon(datum/z121_weapon_trace/trace, carryover)
	var/obj/item/weapon = trace.weapon_ref.resolve()
	var/hand = original_items.Find(weapon)
	var/datum/z121_weapon_drop/loss = new
	loss.trace = trace
	loss.before_combat = carryover
	loss.weapon_ref = trace.weapon_ref
	loss.dropped_hand = trace.dropped_hand
	loss.dropped_at = trace.dropped_at
	loss.hand = hand || trace.dropped_hand
	loss.detail = list("武器" = initial(weapon.name), "来源" = carryover ? "点化开战前" : "本场脱手",
		"掉落时刻秒" = (trace.dropped_at - recap_clock_start) / (1 SECONDS), "实际手位" = trace.dropped_hand == 1 ? "左手" : "右手",
		"开场手位" = !hand ? "未持有" : (hand == 1 ? "左手" : "右手"),
		"原手位" = !hand ? "开场未持有" : (hand == original_hand ? "主手" : "副手"), "脱手握法" = trace.grip,
		"拾取尝试" = 0, "补步格数" = 0, "结果" = "追踪中")
	if(carryover)
		pickup_carryover++
	else
		recap_weapon_drops[loss.hand]++
		clear_turn_cache()
		interrupt_counter_setup("装备变化")
	weapon_losses += loss
	pickup_history += list(loss.detail)
	if(length(pickup_history) > 5)
		pickup_history.Cut(1, 2)
	pickup_grips -= trace.weapon_ref
	if(dummy_record)
		record_weapon_loss(loss, weapon)
	sample_weapon_hands()

/datum/z121_ai_fight/proc/record_weapon_loss(datum/z121_weapon_drop/loss, obj/item/weapon)
	if(!dummy_record || loss.detail["武器编号"])
		return
	loss.detail["武器编号"] = dummy_record.weapon_number(weapon)
	var/list/row = dummy_record.event(loss.before_combat ? "接续追踪武器" : "武器掉落", loss.detail["原手位"])
	for(var/key in list("武器编号", "武器", "开场手位", "实际手位", "脱手握法", "掉落时刻秒"))
		row[key] = loss.detail[key]

/datum/z121_ai_fight/proc/pickup_deferred(datum/z121_weapon_drop/loss, reason)
	if(!(loss in weapon_losses) || !reason)
		return
	loss.last_reason = reason
	loss.detail["最近暂缓"] = reason
	if(loss.delays[reason])
		return
	loss.delays[reason] = TRUE
	pickup_delays[reason]++
	if(!loss.before_combat && !loss.skipped_unsafe && (reason in list("物品危险", "来招或预警", "缺少安全窗口", "无安全路线", "拾取线路受阻")))
		loss.skipped_unsafe = TRUE
		recap_weapon_skips[loss.hand]++
	dummy_record?.weapon_change("暂缓拾取", loss.weapon_ref.resolve(), reason)

/datum/z121_ai_fight/proc/pickup_attempt(datum/z121_weapon_drop/loss)
	if(!(loss in weapon_losses))
		return
	loss.had_opportunity = TRUE
	loss.attempts++
	loss.detail["拾取尝试"] = loss.attempts
	pickup_attempts++

/datum/z121_ai_fight/proc/pickup_step_taken(datum/z121_weapon_drop/loss)
	if(!(loss in weapon_losses))
		return
	loss.route_steps++
	loss.detail["补步格数"]++
	pickup_steps++

/datum/z121_ai_fight/proc/pickup_confirmed(datum/z121_weapon_drop/loss, obj/item/weapon)
	if(!(loss in weapon_losses) || QDELETED(weapon) || weapon.loc != fighter || loss.weapon_ref.resolve() != weapon)
		return FALSE
	var/hand = fighter.get_held_index_of_item(weapon)
	if(!hand)
		return FALSE
	clear_turn_cache()
	interrupt_counter_setup("装备变化")
	needs_backup_hand = TRUE
	if(loss.before_combat)
		pickup_from_before++
	else
		recap_weapon_pickups[loss.hand]++
	pickup_elapsed += world.time - loss.dropped_at
	loss.detail["拾回手位"] = hand == 1 ? "左手" : "右手"
	loss.detail["拾回耗时秒"] = (world.time - loss.dropped_at) / (1 SECONDS)
	loss.detail["拾回握法"] = weapon.z121_grip_label()
	loss.detail["恢复握法"] = loss.detail["拾回握法"]
	pickup_grips[loss.weapon_ref] = loss.detail
	if(loss.partner_held(fighter))
		paired_recovered++
		paired_delay += world.time - loss.partner_at
		loss.detail["补齐双手耗时秒"] = (world.time - loss.partner_at) / (1 SECONDS)
	else
		// 原生逐件卸下装备，两件物品的掉落回执可能分拍。以脱手前实际同持为准。
		for(var/datum/z121_weapon_drop/other as anything in weapon_losses)
			if(other == loss || (other.trace.held_with != loss.weapon_ref && loss.trace.held_with != other.weapon_ref))
				continue
			if(isnull(other.partner_at))
				paired_pickups++
			// 先掉落的一件可能是唯一见过同持关系的记录。把证据传给留下的追踪，
			// 这样刚捡回的物品再度脱手、两件拾取顺序对调时仍能认出原配对。
			other.trace.held_with = loss.weapon_ref
			other.partner_at = world.time
			other.detail["另一件已拾回"] = loss.detail["武器编号"] || initial(weapon.name)
			dummy_record?.weapon_change("接续拾取", other.weapon_ref.resolve(), "等另一手可用后复核")
			break
	if(!isnull(pickup_stood_at) && !istype(weapon, /obj/item/rogueweapon/shield))
		loss.detail["起身后恢复持械秒"] = (world.time - pickup_stood_at) / (1 SECONDS)
	dummy_record?.weapon_change("拾回武器", weapon, loss.detail["原手位"])
	loss.trace.expire("成功拾回")
	sample_weapon_hands()
	return TRUE

/datum/z121_ai_fight/proc/finish_weapon_loss(datum/z121_weapon_drop/loss, reason)
	weapon_losses -= loss
	loss.detail["结果"] = reason
	pickup_results[reason]++
	if(dummy_record && reason != "成功拾回")
		var/list/row = dummy_record.event("停止追踪武器", reason)
		row["武器编号"] = loss.detail["武器编号"]
		row["武器"] = loss.detail["武器"]

/datum/z121_ai_fight/proc/sample_weapon_hands()
	var/armed = FALSE
	var/shield = FALSE
	for(var/hand in 1 to 2)
		var/obj/item/held = fighter.get_item_for_held_index(hand)
		if(QDELETED(held) || held.obj_broken)
			continue
		if(istype(held, /obj/item/rogueweapon/shield))
			shield = TRUE
		else if(held.z121_recoverable_weapon(hand == fighter.active_hand_index ? fighter.possible_a_intents : fighter.possible_offhand_intents))
			armed = TRUE
			break
	if(armed || shield || weapon_memory_closed)
		if(!isnull(pickup_empty_at))
			pickup_empty_time += world.time - pickup_empty_at
			pickup_empty_at = null
	else if(isnull(pickup_empty_at))
		pickup_empty_at = world.time
	if(armed || weapon_memory_closed)
		if(!isnull(pickup_unarmed_at))
			pickup_unarmed_time += world.time - pickup_unarmed_at
			pickup_unarmed_at = null
		if(armed && !isnull(pickup_stood_at))
			pickup_standing_time += world.time - pickup_stood_at
			pickup_standing_count++
		pickup_stood_at = null
	else
		if(isnull(pickup_unarmed_at))
			pickup_unarmed_at = world.time
		if(!isnull(grounded_at))
			pickup_stood_at = null
		else if(pickup_was_down)
			pickup_stood_at = world.time
	pickup_was_down = !isnull(grounded_at)

/datum/z121_ai_fight/proc/sample_weapon_recovery()
	if(weapon_memory_closed || QDELETED(fighter))
		return
	if(length(weapon_losses))
		for(var/datum/z121_weapon_drop/loss as anything in weapon_losses.Copy())
			var/obj/item/weapon = loss.weapon_ref.resolve()
			if(!weapon || weapon.obj_broken)
				loss.trace.expire(weapon ? "武器损坏" : "物品删除")
				continue
			record_weapon_loss(loss, weapon)
			if(weapon.loc == fighter && pickup_confirmed(loss, weapon))
				continue
			if(!isturf(weapon.loc) || weapon.z != fighter.z)
				loss.trace.expire(isturf(weapon.loc) ? "跨层" : "收纳或转移")
			else if(!isnull(grounded_at))
				pickup_deferred(loss, "倒地或受控")
	if(!isnull(pickup_unarmed_at))
		sample_weapon_hands()
	// 标准双手握持有时要等点击冷却。持续观察实际恢复的握法，不能在刚入手时推定。
	for(var/datum/weakref/key as anything in pickup_grips)
		var/obj/item/weapon = key.resolve()
		if(!weapon || weapon.obj_broken || !fighter.get_held_index_of_item(weapon))
			pickup_grips -= key
			continue
		var/list/row = pickup_grips[key]
		row["恢复握法"] = weapon.z121_grip_label()
		if(row["恢复握法"] == row["脱手握法"])
			pickup_grips -= key

// 当场结算只收口一次。点化 NPC 尚在原层的失物继续由点化对象保管，手动接管时一并撤销。
/datum/z121_ai_fight/proc/close_weapon_memory()
	if(weapon_memory_closed)
		return
	sample_weapon_recovery()
	weapon_memory_closed = TRUE
	if(!QDELETED(fighter))
		sample_weapon_hands()
	else
		if(!isnull(pickup_empty_at))
			pickup_empty_time += world.time - pickup_empty_at
		if(!isnull(pickup_unarmed_at))
			pickup_unarmed_time += world.time - pickup_unarmed_at
	for(var/datum/z121_weapon_drop/loss as anything in weapon_losses.Copy())
		var/reason = "结束前无操作机会"
		if(loss.attempts)
			reason = "尝试后未拾回"
		else if(loss.had_opportunity)
			reason = "出现机会但未拾取"
		else if(loss.last_reason && (length(loss.delays) > 1 || loss.last_reason != "倒地或受控"))
			reason = "拾取条件未满足"
		finish_weapon_loss(loss, reason)
		if(!npc_pilot || !(loss.trace in npc_pilot.weapon_traces))
			qdel(loss.trace)
	pickup_grips.Cut()

/datum/z121_ai_fight/proc/pickup_metrics()
	var/recovered = recap_weapon_pickups[1] + recap_weapon_pickups[2] + pickup_from_before
	return list("开战前遗留" = pickup_carryover, "开战前遗留拾回" = pickup_from_before, "实际尝试" = pickup_attempts, "确认拾回" = recovered,
		"平均拾回耗时秒" = recovered ? round(pickup_elapsed / recovered / (1 SECONDS), 0.01) : "无", "脱手后徒手秒" = pickup_empty_time / (1 SECONDS),
		"绕行补步格数" = pickup_steps, "脱手后无主攻武器秒" = pickup_unarmed_time / (1 SECONDS), "起身后恢复持械次数" = pickup_standing_count,
		"起身后平均恢复持械秒" = pickup_standing_count ? round(pickup_standing_time / pickup_standing_count / (1 SECONDS), 0.01) : "无",
		"双手脱手后捡回首件" = paired_pickups, "补齐双手" = paired_recovered, "平均补齐耗时秒" = paired_recovered ? round(paired_delay / paired_recovered / (1 SECONDS), 0.01) : null,
		"暂缓原因（每次掉落去重）" = pickup_delays, "处理结果" = pickup_results, "最近五次武器恢复" = pickup_history)

/datum/z121_ai_fight/proc/weapon_recovery_recap()
	var/side = 3 - original_hand
	var/list/lines = list("武器恢复　主手掉落 [recap_weapon_drops[original_hand]] 次，拾回 [recap_weapon_pickups[original_hand]] 次，安全暂缓 [recap_weapon_skips[original_hand]] 次。副手掉落 [recap_weapon_drops[side]] 次，拾回 [recap_weapon_pickups[side]] 次，安全暂缓 [recap_weapon_skips[side]] 次。")
	if(length(pickup_history))
		if(paired_pickups)
			lines += "双手脱手后捡回首件 [paired_pickups] 次，补齐双手 [paired_recovered] 次。"
		if(pickup_carryover)
			lines += "点化后开战前掉落 [pickup_carryover] 件，本场拾回 [pickup_from_before] 件。"
		lines += "拾取　实际尝试 [pickup_attempts] 次，补步 [pickup_steps] 格，脱手后徒手 [pickup_empty_time / (1 SECONDS)] 秒。暂缓原因 [format_recap_counts(pickup_delays)]。"
		for(var/list/row as anything in pickup_history)
			var/elapsed = row["拾回耗时秒"]
			var/detail = "[row["掉落时刻秒"]] 秒 [row["武器编号"]] [html_encode(row["武器"])]（[row["原手位"]]，脱手时在[row["实际手位"]]）[row["结果"]]"
			if(!isnull(elapsed))
				detail += "，耗时 [elapsed] 秒，[row["拾回手位"]][html_encode(row["恢复握法"])]"
				if(!isnull(row["起身后恢复持械秒"]))
					detail += "，起身后 [row["起身后恢复持械秒"]] 秒恢复持械"
				if(!isnull(row["补齐双手耗时秒"]))
					detail += "，首件拾回后 [row["补齐双手耗时秒"]] 秒补齐双手"
			else if(row["最近暂缓"])
				detail += "（[row["最近暂缓"]]）"
			if(row["路线中断次数"])
				detail += "，路线中断 [row["路线中断次数"]] 次，最近因[row["最近中断原因"]]"
			lines += "[detail]。"
	return jointext(lines, "<br>")
