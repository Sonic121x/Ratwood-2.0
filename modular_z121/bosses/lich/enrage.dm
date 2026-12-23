// 狂暴沿用第四阶段的法术和军团进度。锁血、援军和幻身均不重新触发。
/datum/z121_lich_controller
	var/hard_start = FALSE
	var/enrage_unlocked = FALSE
	var/raging = FALSE
	var/pre_rage_max_health

/datum/z121_lich_controller/proc/is_hard_challenger(mob/living/player)
	return player?.ckey == ckey("XYZToken")

// 第四阶段只能升档。狂暴资格消耗后仍维持高难度，前三阶段的波次始终按开场难度计算。
/datum/z121_lich_controller/proc/hard_mode()
	return hard_start || enrage_unlocked || raging

// 只在首次锁血时检查在场资格。由指定玩家开战也不能跳过这次检查。
/datum/z121_lich_controller/proc/record_final_phase()
	for(var/mob/living/player in SSmobs.clients_by_zlevel[throne.z])
		if(is_hard_challenger(player) && living_player(player, TRUE) && (player.stat == CONSCIOUS || participants[player]))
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
	hard_start = FALSE
	enrage_unlocked = FALSE
	raging = FALSE
