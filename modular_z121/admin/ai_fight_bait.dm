/datum/z121_ai_fight
	var/bait_applied_at
	var/recap_baits = 0
	var/recap_baits_taken = 0
	var/recap_baits_protected = 0
	var/list/bait_contacts = list()
	var/bait_round_hit = FALSE
	var/bait_dispatching = FALSE
	var/bait_confirmed = FALSE
	var/recap_bait_rounds = 0
	var/list/recap_bait_zones = list()
	var/recap_bait_streak = 0
	var/recap_bait_streak_zone
	var/recap_bait_attempts = 0
	var/recap_bait_successes = 0
	var/list/recap_bait_predictions = list()
	var/list/recap_bait_blocks = list()
	var/list/bait_round_blocks = list()

/datum/z121_ai_fight/proc/attack_unresolved()
	// 原生结算后 swingdelay 还会保留两拍，单凭该状态不能认定仍在挥击。
	if(pressed_intent || releasing || guard_kick || fighter.atkswinging || (fighter.swing_state && fighter.is_swinging()) || cast_pending)
		return TRUE
	// 部分战技在 apply_hit 才读取选区。即使预计时间已到，也要等原生结算。
	if(started_special?.howner == fighter && !started_special.cancelled)
		for(var/offset in started_special.z121_recap_waves)
			var/datum/z121_fight_wave/wave = started_special.z121_recap_waves[offset]
			if(!wave.resolved && !wave.cancelled)
				return TRUE
	return FALSE

// 诱招在对手右键的瞬间读取双方选区。只在自己的空档收回瞄点，不响应对方的输入。
/datum/z121_ai_fight/proc/settle_combat_posture()
	if(QDELETED(fighter) || fighter.z121_combat_ai != src || QDELETED(enemy) || attack_unresolved())
		return
	if(pre_attack_mode == /datum/rmb_intent/riposte)
		restore_attack_mode()
	// 脆弱时原生允许猜中来招部位发动交锋。已有诱招保护时可利用近期实际受击部位。
	var/zone = BODY_ZONE_CHEST
	if(fighter.has_status_effect(/datum/status_effect/debuff/vulnerable) && fighter.has_status_effect(/datum/status_effect/debuff/baited) && istype(fighter.get_active_held_item(), /obj/item/rogueweapon))
		zone = preferred_shield_zone(TRUE) || zone
	if(zone != fighter.zone_selected)
		aim_at_zone(zone)

// 只消费盾护已核实的近战落点。独立按轮学习，不按手或武器分组，也不改变盾护的权重。
/datum/z121_ai_fight/proc/remember_bait_contact(datum/z121_shield_hit/hit)
	if(enemy.dualwield_twoswing && bait_round_hit)
		return
	bait_round_hit = TRUE
	bait_round_blocks.Cut()
	recap_bait_rounds++
	recap_bait_zones[hit.zone]++
	bait_contacts += hit
	if(length(bait_contacts) > 4)
		bait_contacts.Cut(1, 2)
	if(hit.zone == BODY_ZONE_CHEST)
		return
	// 复盘保留整场最明显的一次规律。实战决策始终按当时的视野和时间窗重新判断。
	var/streak = recent_bait_streak(hit.zone)
	if(streak > recap_bait_streak)
		recap_bait_streak = streak
		recap_bait_streak_zone = hit.zone

/datum/z121_ai_fight/proc/recent_bait_streak(zone)
	var/streak = 0
	for(var/i in length(bait_contacts) to 1 step -1)
		var/datum/z121_shield_hit/contact = bait_contacts[i]
		if(contact.zone != zone || world.time > contact.at + 12 SECONDS)
			break
		streak++
	return streak

/datum/z121_ai_fight/proc/bait_zone_label(zone)
	switch(zone)
		if(BODY_ZONE_L_LEG)
			return "左侧腿脚"
		if(BODY_ZONE_R_LEG)
			return "右侧腿脚"
		if(BODY_ZONE_L_ARM)
			return "左臂和左手"
		if(BODY_ZONE_R_ARM)
			return "右臂和右手"
		if(BODY_ZONE_HEAD)
			return "头部"
	return "躯干"

// 每组新证据对同一原因只计一次，避免把每次 AI 唤醒都算成一次错失。
/datum/z121_ai_fight/proc/bait_declined(reason)
	if(!(reason in bait_round_blocks))
		bait_round_blocks += reason
		recap_bait_blocks[reason]++
	return FALSE

/datum/z121_ai_fight/proc/try_predictive_bait(reserve)
	var/required = dummy_level?.basic ? 3 : 2
	var/count = length(bait_contacts)
	if(count < required || dummy_level?.beginner || !ishuman(enemy) || attack_unresolved() || is_charging() || offhand_reply_active || is_searching())
		return FALSE
	var/datum/z121_shield_hit/latest = bait_contacts[count]
	if(latest.zone == BODY_ZONE_CHEST || world.time > latest.at + 6 SECONDS)
		return FALSE
	var/streak = recent_bait_streak(latest.zone)
	if(streak < required || !can_observe_enemy())
		return FALSE
	if(!fighter.Adjacent(enemy))
		return bait_declined("距离过远")
	if(fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return bait_declined("诱招冷却")
	if(enemy.has_status_effect(/datum/status_effect/debuff/baited))
		return bait_declined("目标处于诱招保护期")
	if(recovering_stamina || !can_spend_stamina(fighter.max_stamina * 0.2, reserve))
		return bait_declined("耐力不足以承担猜错代价和防御开销")
	if(!hand_ready() || world.time < special_recovery_until || (dummy_level && !dummy_level.attack_ready()))
		return bait_declined("出手冷却")
	if(evading || warned_turfs[fighter.loc] || fighter.doing || fighter.pulledby || fighter.has_status_effect(/datum/status_effect/buff/clash) || HAS_TRAIT(fighter, TRAIT_PACIFISM))
		return FALSE
	var/absorbed = 0
	for(var/i in (count - streak + 1) to count)
		var/datum/z121_shield_hit/hit = bait_contacts[i]
		if(hit.absorbed)
			absorbed++
	stop_short_chase()
	if(!validate() || react_to_warnings())
		return TRUE
	var/prior_mode = fighter.rmb_intent?.type
	if(!apply_attack_mode(/datum/rmb_intent/aimed))
		return FALSE
	aim_at_zone(latest.zone)
	// 只有原生右键判定读取双方当前选区。成功和失败都会赋予施放者冷却，单凭调用返回值不能确认发动。
	var/started_at = world.time
	var/datum/z121_dummy_safety/safety = enemy.z121_dummy_safety
	var/list/before = safety?.before_bait(src)
	bait_confirmed = FALSE
	bait_dispatching = TRUE
	try
		fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	catch(var/exception/error)
		bait_dispatching = FALSE
		if(before && !QDELETED(safety))
			safety.after_bait(before)
		throw error
	bait_dispatching = FALSE
	if(before && !QDELETED(safety))
		safety.after_bait(before)
	if(QDELETED(src) || QDELETED(fighter))
		return TRUE
	if(istype(fighter.rmb_intent, /datum/rmb_intent/aimed) && prior_mode)
		apply_attack_mode(prior_mode)
	if(!fighter.has_status_effect(/datum/status_effect/debuff/baitcd))
		return FALSE
	if(dummy_level)
		dummy_level.next_attack_at = max(dummy_level.next_attack_at, started_at + dummy_level.attack_interval)
	recap_bait_attempts++
	if(bait_confirmed)
		recap_bait_successes++
	var/evidence = "连续 [streak] 轮命中[bait_zone_label(latest.zone)][absorbed ? "（护甲完全吸收 [absorbed] 轮）" : ""]，诱招[bait_confirmed ? "成功" : "猜错"]"
	recap_bait_predictions[evidence]++
	dummy_record?.event("主动诱招", evidence)
	return TRUE

// 原生诱招成功和失败都会新建相同的保护状态，保护期内的重复尝试不产生新状态。
/datum/status_effect/debuff/baited/on_apply()
	. = ..()
	var/datum/z121_dummy_safety/safety = owner?.z121_dummy_safety
	if(. && safety)
		if(safety.round_owner?.fight?.bait_dispatching)
			safety.track_control(src, 0, duration)
		else
			// 外来诱招拥有自己的层数结算，不能在对练结束时覆盖它。
			safety.training_bait_stacks = null
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(. && session && session.fighter == owner && usr == session.enemy)
		session.recap_baits++
		session.bait_applied_at = world.time

/datum/status_effect/debuff/baited/refresh()
	. = ..()
	// 人偶不会对处于保护期的目标诱招。外部刷新应接管整段保护时间及当前层数。
	var/datum/z121_dummy_safety/safety = owner?.z121_dummy_safety
	if(safety && !safety.round_owner?.fight?.bait_dispatching)
		safety.control_limits -= src
		safety.training_bait_stacks = null
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(session && session.fighter == owner && usr == session.enemy)
		session.recap_baits_protected++

// 成功时先叠层再定身，第二层或决斗戒指可能连续触发两次定身，随后清层。
/datum/z121_ai_fight/proc/observe_bait_result(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!isnull(bait_applied_at) && bait_applied_at == world.time && source.bait_stacks > 0)
		recap_baits_taken++
		bait_applied_at = null
