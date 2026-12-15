/datum/z121_lich_controller
	var/mob/living/simple_animal/hostile/boss/lich/boss
	var/phase = 1
	var/next_idle_check = 0
	var/recover_until = 0
	var/next_wave = 0
	var/elite_due = FALSE
	var/next_melee = 0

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

/datum/z121_lich_controller/proc/interrupt_combat()
	cancel_spell()
	cancel_blink()
	clear_projectiles()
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
	if(!active())
		cancel_spell()
		cancel_blink()
		return
	if(world.time >= next_evaluation)
		evaluate_threat()
		command_guards()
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
	if(focus && !can_see_unit(focus))
		clear_focus()
		evaluate_threat(FALSE)
	if(focus)
		last_seen = get_turf(focus)
		boss.target = focus
		boss.face_atom(focus)
	else if(!searching() && guards_engaged())
		begin_search()
	// 既不打断已有动作，也不在失去目标或距离理想时继续站在火中。
	if(fire_at(boss.loc) && escape_fire())
		return
	if(!focus && !searching())
		return
	if(try_summon())
		return
	if(!focus)
		search_last_position()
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
	try_spell()

/datum/z121_lich_controller/proc/begin_phase(new_phase)
	cancel_spell()
	cancel_blink()
	walk(boss, 0)
	phase = new_phase
	recover_until = world.time + transition_delay
	elite_due = phase == 2 || phase == 3
	playsound(boss, 'sound/magic/antimagic.ogg', 70, TRUE)
	switch(phase)
		if(2)
			announce(span_boldwarning("亡者军团！大巫妖高呼：“从坟墓中醒来，护卫你们永恒的主人！”"))
		if(3)
			announce(span_boldwarning("死亡降临！大巫妖冷笑道：“你们所信奉的诸神，救不了你们。”"))
		if(4)
			announce(span_boldwarning("永生执念！大巫妖怒吼：“死亡？我早已超越了死亡！”"))

// 跨阶段只补当前阶段的一波。普通增援与精英增援不在同一拍结算。
/datum/z121_lich_controller/proc/try_summon()
	if(phase == 4)
		return FALSE
	// 第三阶段入场时护卫可能仍满员。之后每波增援也检查空缺，仍受本场总额限制。
	if(elite_due || (phase == 3 && world.time >= next_wave && elite_spawned < 4))
		elite_due = FALSE
		if(summon_wave(TRUE, 2))
			announce(span_danger("两侧的黑雾中传来甲胄碰撞的声音，骷髅护卫应召而来！"))
			recover_until = world.time + 1 SECONDS
			return TRUE
	if(world.time < next_wave)
		return FALSE
	var/amount = !next_wave && phase == 1 ? 3 : 2
	next_wave = world.time + reinforcement_delay
	if(!summon_wave(FALSE, amount))
		return FALSE
	announce(span_danger("大巫妖喝道：“仆从们，到我这里来！”"))
	recover_until = world.time + 1 SECONDS
	return TRUE
