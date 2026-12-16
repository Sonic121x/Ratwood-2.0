/datum/z121_lich_controller
	var/mob/living/simple_animal/hostile/boss/lich/boss
	var/phase = 1
	var/next_idle_check = 0
	var/recover_until = 0
	var/next_melee = 0
	var/last_bolt_at = 0
	var/next_regeneration = 0

/datum/z121_lich_controller/New(mob/living/simple_animal/hostile/boss/lich/owner)
	..()
	boss = owner
	throne = get_turf(owner)
	arena = get_area(owner)
	RegisterSignal(boss, COMSIG_QDELETING, PROC_REF(on_boss_deleted))
	RegisterSignal(boss, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(on_damage_report))
	set_ward(TRUE)
	START_PROCESSING(SSfastprocess, src)

/datum/z121_lich_controller/proc/on_boss_deleted()
	SIGNAL_HANDLER
	qdel(src)

/datum/z121_lich_controller/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(boss)
		UnregisterSignal(boss, list(COMSIG_QDELETING, COMSIG_ATOM_WAS_ATTACKED))
		boss.z121_lich = null
		set_ward(FALSE)
	reset_spells()
	reset_movement()
	clear_guards()
	reset_targets()
	boss = null
	arena = null
	throne = null
	return ..()

/datum/z121_lich_controller/proc/automatic()
	// 无玩家楼层会暂停原生 AI，王座的空场计时仍须继续。
	return !QDELETED(boss) && !boss.ckey && !boss.notransform && !boss.rts_order && (boss.AIStatus == AI_ON || boss.AIStatus == AI_IDLE || boss.AIStatus == AI_Z_OFF)

/datum/z121_lich_controller/proc/active()
	return started && isnull(empty_since) && automatic() && !boss.binded && !boss.incapacitated() && !HAS_TRAIT(boss, TRAIT_PACIFISM) && isturf(boss.loc) && in_arena(boss)

/datum/z121_lich_controller/proc/refresh_contact()
	next_regeneration = world.time + regeneration_delay

// 仅从有挑战者的战斗分支调用。正常治疗不触发回防、阶段回退或召唤额度重置。
/datum/z121_lich_controller/proc/update_regeneration()
	if(focus || guards_engaged())
		refresh_contact()
	else if(world.time >= next_regeneration)
		next_regeneration = world.time + 1 SECONDS
		if(boss.health < boss.maxHealth)
			boss.adjustHealth(-min(regeneration_amount, boss.maxHealth - boss.health))

/datum/z121_lich_controller/proc/interrupt_combat()
	cancel_spell()
	cancel_blink()
	clear_projectiles()
	clear_effects()
	clear_maladies()
	reset_barrier()
	clear_observations()
	clear_focus(FALSE)
	visible_players.Cut()
	next_evaluation = 0
	command_guards()
	walk(boss, 0)

/datum/z121_lich_controller/process()
	if(QDELETED(boss) || boss.stat == DEAD)
		qdel(src)
		return
	if(!automatic())
		if(started && (pending || blink_destination || focus || next_evaluation || search_until || length(projectiles)))
			interrupt_combat()
		set_ward(FALSE)
		return
	if(!started && world.time < next_idle_check)
		return
	if(!isturf(boss.loc) || !in_arena(boss))
		interrupt_combat()
		return_home()
		if(QDELETED(src) || QDELETED(boss))
			return
	if(!has_challenger())
		next_idle_check = world.time + 1 SECONDS
		set_ward(TRUE)
		stand_down()
		return
	engage()
	update_elites()
	if(!active())
		cancel_spell()
		cancel_blink()
		return
	if(world.time >= next_evaluation)
		evaluate_threat()
		command_guards()
	else if(!focus)
		// 绕过拐角后即可重获目标，不额外掷潜行侦测。
		evaluate_threat(FALSE)
	// 蓄力和恢复期间也记录实际可见的最后位置与连续受阻时间。
	if(focus && !can_see_unit(focus))
		clear_focus()
		evaluate_threat(FALSE)
	if(focus)
		last_seen = get_turf(focus)
		boss.target = focus
	else if(!search_until)
		// 只在首次失去接触时启动短搜索，护卫持续交战不延长这一轮。
		begin_search()
	update_regeneration()
	track_barrier()
	if(world.time < recover_until || boss.swinging)
		return
	var/new_phase = health_phase()
	if(new_phase > phase)
		begin_phase(new_phase)
		return
	if(pending)
		advance_spell()
		return
	if(blink_destination)
		advance_blink()
		return
	// 既不打断已有动作，也不在失去目标或距离理想时继续站在火中。
	if(fire_at(boss.loc) && escape_fire())
		return
	if(focus && escape_surround())
		return
	// 首波召唤和沿最后目击方向破障不要求当前仍锁定玩家。
	if(try_summon() || try_breach())
		return
	if(!focus)
		if(searching())
			search_last_position()
		else
			patrol_arena()
		return
	boss.face_atom(focus)
	// 仍走同一调度器。若无合法弹道或处于冷却，继续尝试其它技能和走位。
	if(phase >= 3 && world.time >= last_bolt_at + bolt_interval && begin_spell(/datum/z121_lich_cast/bolt))
		return
	if(try_spell())
		return
	if(maneuver(last_seen, FALSE))
		return
	if(!can_see_unit(focus))
		return
	if(boss.melee_damage_upper && boss.Adjacent(focus) && world.time >= next_melee)
		next_melee = world.time + 2 SECONDS
		recover_until = world.time + 1 SECONDS
		INVOKE_ASYNC(boss, TYPE_PROC_REF(/mob/living/simple_animal/hostile, AttackingTarget))
		return
	begin_spell(/datum/z121_lich_cast/bolt)

/datum/z121_lich_controller/proc/begin_phase(new_phase)
	cancel_spell()
	cancel_blink()
	walk(boss, 0)
	phase = new_phase
	recover_until = world.time + transition_delay
	on_summon_phase()
	major_index = 1
	show_transition()
	playsound(boss, 'sound/magic/antimagic.ogg', 70, TRUE)
	switch(phase)
		if(2)
			announce(span_boldwarning("亡者军团！大巫妖高呼：“从坟墓中醒来，护卫你们永恒的主人！”"))
		if(3)
			announce(span_boldwarning("死亡降临！大巫妖冷笑道：“你们所信奉的诸神，救不了你们。”"))
		if(4)
			announce(span_boldwarning("永生执念！大巫妖怒吼：“死亡？我早已超越了死亡！”"))
