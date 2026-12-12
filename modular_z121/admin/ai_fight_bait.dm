/datum/z121_ai_fight
	var/bait_applied_at
	var/recap_baits = 0
	var/recap_baits_taken = 0
	var/recap_baits_protected = 0

// 诱招在对手右键的瞬间读取双方选区。只在自己的空档收回瞄点，不响应对方的输入。
/datum/z121_ai_fight/proc/settle_combat_posture()
	if(QDELETED(fighter) || fighter.z121_combat_ai != src || QDELETED(enemy))
		return
	// 原生结算后 swingdelay 还会保留两拍，单凭该状态不能认定仍在挥击。
	if(pressed_intent || releasing || guard_kick || fighter.atkswinging || (fighter.swing_state && fighter.is_swinging()) || cast_pending)
		return
	// 部分战技在 apply_hit 才读取选区。即使预计时间已到，也要等原生结算。
	if(started_special?.howner == fighter && !started_special.cancelled)
		for(var/offset in started_special.z121_recap_waves)
			var/datum/z121_fight_wave/wave = started_special.z121_recap_waves[offset]
			if(!wave.resolved && !wave.cancelled)
				return
	if(pre_attack_mode == /datum/rmb_intent/riposte)
		restore_attack_mode()
	// 脆弱时原生允许猜中来招部位发动交锋。已有诱招保护时可利用近期实际受击部位。
	var/zone = BODY_ZONE_CHEST
	if(fighter.has_status_effect(/datum/status_effect/debuff/vulnerable) && fighter.has_status_effect(/datum/status_effect/debuff/baited) && istype(fighter.get_active_held_item(), /obj/item/rogueweapon))
		zone = preferred_shield_zone(TRUE) || zone
	if(zone != fighter.zone_selected)
		aim_at_zone(zone)

// 原生诱招成功和失败都会新建相同的保护状态，保护期内的重复尝试不产生新状态。
/datum/status_effect/debuff/baited/on_apply()
	. = ..()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(. && session && session.fighter == owner)
		session.recap_baits++
		session.bait_applied_at = world.time

/datum/status_effect/debuff/baited/refresh()
	. = ..()
	var/datum/z121_ai_fight/session = owner?.z121_combat_ai
	if(session && session.fighter == owner)
		session.recap_baits_protected++

// 成功时先叠层再定身，第二层或决斗戒指可能连续触发两次定身，随后清层。
/datum/z121_ai_fight/proc/observe_bait_result(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!isnull(bait_applied_at) && bait_applied_at == world.time && source.bait_stacks > 0)
		recap_baits_taken++
		bait_applied_at = null
