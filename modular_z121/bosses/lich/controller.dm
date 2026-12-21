/datum/z121_lich_controller
	var/mob/living/simple_animal/hostile/boss/lich/boss
	var/phase = 1
	var/announced_phase = 1
	var/queued_phase = 0
	var/opening_at = 0
	var/next_idle_check = 0
	var/recover_until = 0
	var/next_melee = 0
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
	reset_summons()
	clear_echoes()
	reset_defenses()
	reset_targets()
	boss = null
	arena = null
	throne = null
	return ..()

/datum/z121_lich_controller/proc/automatic()
	// 无玩家楼层会暂停原生 AI，王座的空场计时仍须继续。
	return !QDELETED(boss) && !boss.ckey && !boss.notransform && !boss.rts_order && (boss.AIStatus == AI_ON || boss.AIStatus == AI_IDLE || boss.AIStatus == AI_Z_OFF)

/datum/z121_lich_controller/proc/active()
	return battle_open() && !boss.binded && !boss.incapacitated() && !HAS_TRAIT(boss, TRAIT_PACIFISM)

// 已登记的军团和发射后的索魂不依赖本体的行动能力。
/datum/z121_lich_controller/proc/battle_open()
	return started && length(participants) && isnull(empty_since) && !all_down_expired() && automatic() && boss.stat != DEAD && isturf(boss.loc) && in_arena(boss)

/datum/z121_lich_controller/proc/refresh_contact()
	next_regeneration = world.time + regeneration_delay

// 仅从有挑战者的战斗分支调用。正常治疗不触发回防、阶段回退或召唤额度重置。
/datum/z121_lich_controller/proc/update_regeneration()
	if(focus || guards_engaged())
		refresh_contact()
	else if(!locked() && world.time >= next_regeneration)
		next_regeneration = world.time + 1 SECONDS
		if(boss.health < boss.maxHealth)
			boss.adjustHealth(-min(regeneration_amount, boss.maxHealth - boss.health))

/datum/z121_lich_controller/proc/interrupt_combat()
	cancel_spell()
	clear_claws()
	QDEL_NULL(domain)
	cancel_blink()
	melee_since.Cut()
	clear_projectiles()
	clear_effects()
	clear_maladies()
	reset_barrier()
	clear_observations()
	clear_focus(FALSE)
	visible_players.Cut()
	next_evaluation = 0
	pause_summons()
	pause_echoes()
	walk(boss, 0)

// 伤害入口只提高已解锁阶段。演出可以跳过中间阶段，军团和幻身的登记不能跳过。
/datum/z121_lich_controller/proc/update_phases()
	phase = max(phase, health_phase())
	if(phase > announced_phase)
		begin_phase()
	if(world.time < opening_at)
		return
	while(queued_phase < phase)
		queued_phase++
		queue_guard_phase(queued_phase)
		queue_echo_phase(queued_phase)

/datum/z121_lich_controller/process()
	if(QDELETED(boss) || boss.stat == DEAD)
		qdel(src)
		return
	update_defenses()
	if(!automatic())
		if(started && (pending || casting_auxiliary() || domain || blink_destination || focus || next_evaluation || search_until || length(projectiles) || length(soul_flights) || length(claws)))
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
	if(!continue_battle())
		next_idle_check = world.time + 1 SECONDS
		set_ward(TRUE)
		stand_down()
		return
	engage()
	if(QDELETED(src) || QDELETED(boss))
		return
	update_phases()
	domain?.refresh_players()
	if(isnull(all_down_since))
		update_summons()
		update_elites()
		update_echoes()
	update_souls()
	if(QDELETED(src))
		return
	if(!active())
		if(!length(participants))
			stand_down()
			return
		cancel_spell()
		clear_claws()
		cancel_blink()
		melee_since.Cut()
		return
	update_claws()
	if(QDELETED(src) || !active())
		return
	if(world.time >= next_evaluation)
		evaluate_threat()
		if(isnull(all_down_since))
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
	var/pressured = track_melee_pressure()
	// 先结算同拍到期的三路预警。任一路都可能在反击或信号处理中结束遭遇。
	if(pending)
		advance_spell(pending)
	if(!QDELETED(src) && pending_bolt)
		advance_spell(pending_bolt)
	if(!QDELETED(src) && pending_tracking)
		advance_spell(pending_tracking)
	if(!QDELETED(src) && !length(participants))
		stand_down()
		return
	if(QDELETED(src) || !active())
		return
	if(blink_destination)
		advance_blink()
		return
	if(boss.swinging || echo_swap_due || world.time < opening_at || world.time < auxiliary_pause_until)
		return
	if(!pending && first_judgment_due && world.time >= first_judgment_due)
		begin_spell(/datum/z121_lich_cast/judgment, get_turf(boss))
	// 贴身时让已起手的次法术先完成，不用下一次蓄力挤掉闪现机会。
	if(pressured && blink_ready() && fits_before_judgment(1 SECONDS) && (!pending || pending.allows_blink()))
		if(casting_auxiliary() || world.time < recover_until || escape_melee())
			return
	if(!pending && world.time >= recover_until)
		if(fire_at(boss.loc) && can_stride() && (casting_auxiliary() || escape_fire()))
			return
		choose_main_action()
	if(!QDELETED(src) && active())
		try_auxiliary()

// 即使全员失去意识，已参战的存活敌人仍可成为目标。召唤军团和分身继续暂停。
/datum/z121_lich_controller/proc/choose_main_action()
	if(focus && can_finish(focus) && can_see_unit(focus) && !casting_auxiliary() && try_melee())
		return
	if(focus && begin_spell(/datum/z121_lich_cast/repulse))
		return
	if(phase >= 2 && begin_spell(/datum/z121_lich_cast/domain))
		return
	if(try_breach() || (isnull(all_down_since) && try_echo_swap()))
		return
	if(focus && can_see_unit(focus))
		boss.face_atom(focus)
	// 全厅法阵只看地形。不能在次法术蓄力途中自行走掉，导致三路一起中断。
	if(try_spell() || casting_auxiliary())
		return
	if(!focus)
		if(searching())
			search_last_position()
		else
			patrol_arena()
		return
	if(!maneuver(last_seen, FALSE) && can_see_unit(focus))
		try_melee()

/datum/z121_lich_controller/proc/try_melee()
	if(!boss.melee_damage_upper || !boss.Adjacent(focus) || world.time < next_melee || !fits_before_judgment(1 SECONDS))
		return FALSE
	next_melee = world.time + attack_delay(2 SECONDS)
	recover_until = world.time + attack_delay(1 SECONDS)
	INVOKE_ASYNC(boss, TYPE_PROC_REF(/mob/living/simple_animal/hostile, AttackingTarget))
	return TRUE

/datum/z121_lich_controller/proc/begin_phase()
	cancel_spell()
	clear_claws()
	cancel_blink()
	cancel_echo_swap()
	walk(boss, 0)
	// 二、三阶段首个常规强攻后展示新法术。直跳四阶段按三阶段起步，否则继承轮换进度。
	if(announced_phase < 3)
		majors_before_affliction = 1
		prefer_drowning = phase >= 3
	announced_phase = phase
	recover_until = max(opening_at, world.time + transition_delay)
	auxiliary_pause_until = recover_until
	major_index = 1
	show_transition()
	playsound(boss, 'sound/magic/antimagic.ogg', 70, TRUE)
	if(raging)
		track_effect(new /obj/effect/temp_visual/zizo_ring/z121_lich(get_turf(boss)))
		playsound(boss, 'sound/magic/cosmic_expansion.ogg', 90, FALSE)
		announce(span_boldannounce("大巫妖怒吼道：“我竟会败给你们这群凡人？不！我不承认这是我的结局！”"))
		announce(span_boldwarning("魂火重燃！大巫妖的生命已完全恢复，法阵间的生路正急剧收窄！"))
		return
	switch(phase)
		if(2)
			announce(span_boldwarning("亡者军团！大巫妖高呼：“从坟墓中醒来，护卫你们永恒的主人！”"))
		if(3)
			announce(span_boldwarning("死亡降临！大巫妖冷笑道：“你们所信奉的诸神，救不了你们。”"))
		if(4)
			announce(span_boldwarning("永生执念！大巫妖怒吼：“死亡早已臣服于我！凡人，你们妄图终结永恒？”"))
