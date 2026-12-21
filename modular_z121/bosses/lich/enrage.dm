// 狂暴沿用第四阶段的法术和军团进度。锁血、援军和幻身均不重新触发。
/datum/z121_lich_controller
	var/encounter_start
	var/enrage_unlocked = FALSE
	var/raging = FALSE
	var/pre_rage_max_health

// 在第一次进入锁血的伤害结算中判定。转场公告可能晚于本次受击。
/datum/z121_lich_controller/proc/record_final_phase()
	enrage_unlocked = !isnull(encounter_start) && world.time - encounter_start < 6 MINUTES
	if(enrage_unlocked)
		return
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(player.ckey == ckey("XYZToken") && living_player(player, TRUE) && (player.stat == CONSCIOUS || participants[player]))
			enrage_unlocked = TRUE
			return

/datum/z121_lich_controller/proc/attack_delay(duration)
	return raging ? duration * 0.5 : duration

/datum/z121_lich_controller/proc/accelerate_deadline(deadline)
	if(deadline <= world.time)
		return deadline
	return world.time + attack_delay(deadline - world.time)

// 由 update_stat 在原生死亡处理前调用。直接回填本次生命更新，避免递归进入死亡判定。
/datum/z121_lich_controller/proc/try_enrage()
	if(!enrage_unlocked || raging || phase != 4 || locked() || !started || boss.stat == DEAD)
		return FALSE
	enrage_unlocked = FALSE
	raging = TRUE
	pre_rage_max_health = boss.maxHealth
	boss.maxHealth = pre_rage_max_health * 2
	boss.adjustHealth(-boss.getBruteLoss(), FALSE, TRUE)
	boss.setOxyLoss(0, FALSE, TRUE)
	boss.setToxLoss(0, FALSE, TRUE)
	boss.setCloneLoss(0, FALSE, TRUE)
	boss.fireloss = 0
	boss.restore_blood()
	boss.health = boss.maxHealth

	// 只折算尚未结束的冷却。保留转场时间，避免三路法术在回血当刻齐发。
	first_judgment_due = 0
	for(var/spell_type in spell_cooldowns)
		spell_cooldowns[spell_type] = accelerate_deadline(spell_cooldowns[spell_type])
	next_major_spell = accelerate_deadline(next_major_spell)
	next_counter = accelerate_deadline(next_counter)
	next_melee = accelerate_deadline(next_melee)
	bolt_recover_until = accelerate_deadline(bolt_recover_until)
	tracking_recover_until = accelerate_deadline(tracking_recover_until)
	accelerate_defenses()
	begin_phase()
	return TRUE

/datum/z121_lich_controller/proc/reset_enrage()
	if(raging)
		boss.maxHealth = pre_rage_max_health
	pre_rage_max_health = null
	encounter_start = null
	enrage_unlocked = FALSE
	raging = FALSE
