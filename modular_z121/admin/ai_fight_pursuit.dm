// 追击独立于一次性的反击窗口。定身只保证落点，不能据此断定对手无法攻击。
/datum/z121_ai_fight
	var/fatigue_root_due
	var/new_root_attempt
	var/stable_target_since
	var/stable_until = 0
	var/stable_from_skill = FALSE
	var/datum/weakref/stable_marker
	var/skill_check_at
	var/skill_effect_type
	var/skill_effect_until = 0
	var/datum/weakref/skill_marker
	var/recap_fatigue_seen = 0
	var/recap_fatigue_roots = 0
	var/recap_skill_controls = 0
	var/list/recap_shin_choices = list()
	var/recap_shin_hits = 0
	var/recap_shin_controls = 0
	var/recap_shin_slows = 0
	var/datum/weakref/shin_hobble
	var/shin_chase_until = 0
	var/datum/weakref/axe_root
	var/datum/weakref/axe_exposure
	var/datum/z121_intent_recap/axe_followups = new
	var/recap_axe_casts = 0
	var/recap_axe_interrupts = 0
	var/recap_axe_hits = 0
	var/recap_axe_roots = 0
	var/recap_axe_exposures = 0

/datum/z121_ai_fight/proc/clear_pursuit()
	shield_root = null
	axe_root = null
	axe_exposure = null
	shin_hobble = null
	shin_chase_until = 0
	fatigue_root_due = null
	new_root_attempt = null
	stable_target_since = null
	stable_until = 0
	stable_marker = null
	skill_check_at = null
	skill_effect_until = 0
	skill_marker = null

// 角色可见性由观察信号和 poll_fight 核验。不能调用会清零对方 doing 的 IsImmobilized。
/datum/z121_ai_fight/proc/pursuit_marker(effect_type, mob/living/subject = enemy)
	var/datum/status_effect/effect = subject.has_status_effect(effect_type)
	var/atom/marker = effect?.mob_effect
	if(marker?.alpha && marker.invisibility <= fighter.see_invisible && (marker in subject.vis_contents))
		return marker

/datum/z121_ai_fight/proc/observe_exhaustion(mob/living/source)
	SIGNAL_HANDLER
	if(source != enemy || is_fatigue_pursuit() || get_dist(fighter, enemy) > DEFAULT_MESSAGE_RANGE || !can_observe_enemy())
		return
	recap_fatigue_seen++
	reset_stationary_target()
	fatigue_root_due = world.time + 1 SECONDS
	entry_wait_until = world.time
	guard_until = null
	schedule_extra_turn(urgent = TRUE)

// 此信号先于免疫和吸收判定，只为新出现的标记记录时间，不读取控制时长。
/datum/z121_ai_fight/proc/observe_root_attempt(mob/living/source, amount)
	SIGNAL_HANDLER
	// 原生诱招命中后先叠层再定身，第二次成功会随即清层。免疫定身也不影响猜中判定。
	if(bait_dispatching && source == enemy && ishuman(source))
		var/mob/living/carbon/human/victim = source
		if(victim.bait_stacks > 0)
			bait_confirmed = TRUE
	if(source != enemy || amount <= 0 || !can_observe_enemy() || pursuit_marker(STATUS_EFFECT_IMMOBILIZED))
		return
	new_root_attempt = world.time
	if(pursuit_waiting_for_root() && world.time >= fatigue_root_due)
		schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/confirm_visible_root(deadline, from_skill)
	if((enemy.mobility_flags & MOBILITY_MOVE) || deadline <= world.time)
		return FALSE
	var/atom/marker = pursuit_marker(STATUS_EFFECT_IMMOBILIZED)
	if(!marker || stable_marker?.resolve() == marker)
		return FALSE
	stable_marker = WEAKREF(marker)
	stable_target_since = new_root_attempt
	stable_until = deadline
	stable_from_skill = from_skill
	return TRUE

/datum/z121_ai_fight/proc/record_shin_cast(list/plan)
	var/reason = "直接伤害"
	if(plan["shin_chase"])
		reason = "限制后撤并追击"
	else if(plan["control_followup"])
		reason = plan["armor_stops"] ? "腿甲挡伤仍可接招" : "易伤追击"
	recap_shin_choices[reason]++

/datum/z121_ai_fight/proc/shin_recap_line()
	return "胫部突刺　[format_recap_counts(recap_shin_choices)]。命中锁定目标 [recap_shin_hits] 次，确认减速 [recap_shin_slows] 次，确认新易伤 [recap_shin_controls] 次。"

/datum/z121_ai_fight/proc/axe_recap_line()
	return "沉重横扫　发动 [recap_axe_casts] 次，含中断 [recap_axe_interrupts] 次。命中锁定目标 [recap_axe_hits] 次，确认新定身 [recap_axe_roots] 次、新暴露 [recap_axe_exposures] 次。控制期间追击[axe_followups.attack_summary()]。"

/datum/z121_ai_fight/proc/axe_pursuit_active()
	return (axe_root && axe_root == stable_marker && stable_target_time()) || (axe_exposure && axe_exposure == skill_marker && skill_effect_time())

// 原生横扫的三格分三波结算。预警、命中和中止仍走公共流程，每次施放分别去重两种控制。
/datum/special_intent/axe_swing
	var/z121_rooted = FALSE
	var/z121_exposed = FALSE
	var/z121_interrupted = FALSE

/datum/special_intent/axe_swing/_delay(list/turfs, newdelay)
	var/datum/z121_fight_wave/first = z121_recap_waves?[0]
	if(!newdelay)
		z121_rooted = FALSE
		z121_exposed = FALSE
		z121_interrupted = FALSE
		var/datum/z121_ai_fight/session = first?.pilot?.resolve()
		if(session)
			session.recap_axe_casts++
	// 紧急规避可能发生在余波绘制之前，此时公共 _delay 会直接返回。
	if(cancelled && first?.pilot)
		z121_cancel_pending_waves()
	return ..()

/datum/special_intent/axe_swing/z121_cancel_pending_waves()
	var/datum/z121_fight_wave/first = z121_recap_waves?[0]
	var/datum/z121_ai_fight/session = first?.pilot?.resolve()
	if(session && !z121_interrupted)
		z121_interrupted = TRUE
		session.recap_axe_interrupts++
	return ..()

// 定身先于原生腿部伤害，暴露在其后，倒地者甚至没有伤害回执。
// 在本波实际命中格内核对前后标记，不能从护甲损耗、预选落点或后来的第三方控制推断。
/datum/special_intent/axe_swing/post_delay(list/turfs)
	var/datum/z121_fight_wave/wave = z121_resolving_wave
	var/datum/z121_ai_fight/session = wave?.pilot?.resolve()
	var/watching = session && !cancelled && length(turfs) && session.can_observe_enemy() && (session.enemy in get_hearers_in_view(0, turfs[1]))
	var/atom/old_root
	var/atom/old_exposure
	if(watching)
		old_root = session.pursuit_marker(STATUS_EFFECT_IMMOBILIZED)
		old_exposure = session.pursuit_marker(/datum/status_effect/debuff/exposed)
	. = ..()
	if(!watching || QDELETED(session) || session.vision_revision != wave.pilot_vision_revision || !session.can_observe_enemy())
		return
	var/first_control = !z121_rooted && !z121_exposed
	var/rooted = !z121_rooted && !old_root && session.new_root_attempt == world.time && session.confirm_visible_root(world.time + immob_dur, TRUE)
	var/atom/marker = session.pursuit_marker(/datum/status_effect/debuff/exposed)
	var/opened = !z121_exposed && marker && marker != old_exposure
	if(!rooted && !opened)
		return
	if(rooted)
		z121_rooted = TRUE
		session.fatigue_root_due = null
		session.axe_root = session.stable_marker
		session.recap_axe_roots++
	if(opened)
		z121_exposed = TRUE
		session.skill_check_at = null
		session.skill_effect_type = /datum/status_effect/debuff/exposed
		session.skill_marker = WEAKREF(marker)
		session.skill_effect_until = world.time + exposed_dur
		session.axe_exposure = session.skill_marker
		session.recap_axe_exposures++
	if(first_control)
		session.record_cast_hit(src)
		session.recap_skill_controls++
		session.confirm_stationary_control()
	session.schedule_extra_turn(urgent = TRUE)

// 原生先施加减速，再打腿，最后才施加易伤。在本波返回时核对命中回执与新标记，
// 避免认领随后第三方施加的易伤。减速不提供定身保证，不设置 stable_until。
/datum/special_intent/shin_swipe/post_delay(list/turfs)
	var/datum/z121_fight_wave/wave = z121_resolving_wave
	var/datum/z121_ai_fight/session = wave?.pilot?.resolve()
	var/before_hits
	var/atom/prior
	var/datum/status_effect/previous_slow
	if(session && session.unhit_cast == src && session.can_observe_enemy())
		before_hits = session.recap_shin_hits
		prior = session.pursuit_marker(/datum/status_effect/debuff/vulnerable)
		previous_slow = session.enemy.has_status_effect(/datum/status_effect/debuff/hobbled)
	. = ..()
	if(isnull(before_hits) || QDELETED(session) || session.recap_shin_hits == before_hits || session.vision_revision != wave.pilot_vision_revision || !session.can_observe_enemy())
		return
	var/atom/marker = session.pursuit_marker(/datum/status_effect/debuff/vulnerable)
	var/datum/status_effect/slow = session.enemy.has_status_effect(/datum/status_effect/debuff/hobbled)
	var/slowed = slow && slow != previous_slow
	var/opened = marker && marker != prior
	if(!slowed && !opened)
		return
	if(slowed)
		session.shin_hobble = WEAKREF(slow)
		session.shin_chase_until = world.time + 3 SECONDS
		session.recap_shin_slows++
	if(opened)
		session.skill_check_at = null
		session.skill_effect_type = /datum/status_effect/debuff/vulnerable
		session.skill_marker = WEAKREF(marker)
		session.skill_effect_until = world.time + 3 SECONDS
		session.recap_shin_controls++
	session.recap_skill_controls++
	session.confirm_stationary_control()
	session.schedule_extra_turn(urgent = TRUE)

// record_cast_hit 仅对本次施放第一次命中锁定目标调用。鞭索先定身再结算伤害，
// 脆弱和撼地重击的破绽则在伤害之后施加，留到下一拍检查新标记。
/datum/z121_ai_fight/proc/note_control_impact(datum/special_intent/special)
	if(istype(special, /datum/special_intent/axe_swing))
		recap_axe_hits++
		return
	if(istype(special, /datum/special_intent/shin_swipe))
		recap_shin_hits++
		return
	var/datum/special_intent/whip_coil/coil = special
	if((!istype(coil) && !istype(special, /datum/special_intent/ground_smash)) || !can_observe_enemy())
		return
	if(istype(coil) && new_root_attempt == world.time && confirm_visible_root(world.time + coil.immob_dur, TRUE))
		recap_skill_controls++
		confirm_stationary_control()
		fatigue_root_due = null
	else
		skill_check_at = world.time
		skill_effect_type = istype(coil) ? /datum/status_effect/debuff/vulnerable : /datum/status_effect/debuff/exposed
		var/atom/prior = pursuit_marker(skill_effect_type)
		skill_marker = prior ? WEAKREF(prior) : null
	schedule_extra_turn(urgent = TRUE)

/datum/z121_ai_fight/proc/refresh_pursuit()
	if(stable_marker && !stable_target_time())
		stable_marker = null
		stable_target_since = null
		stable_until = 0
	if(!isnull(fatigue_root_due) && world.time >= fatigue_root_due)
		// 等一轮容纳原生计时器与决策的先后差异。没有新定身就恢复普通进攻。
		if(new_root_attempt >= fatigue_root_due && new_root_attempt <= fatigue_root_due + SSfastprocess.wait && confirm_visible_root(fatigue_root_due + 3 SECONDS, FALSE))
			recap_fatigue_roots++
			fatigue_root_due = null
		else if(!pursuit_waiting_for_root())
			fatigue_root_due = null
	if(!isnull(skill_check_at) && world.time > skill_check_at)
		var/atom/marker = pursuit_marker(skill_effect_type)
		// 超过一次正常决策的宽限就放弃归因，不能认领后来由第三方打出的破绽。
		if(world.time <= skill_check_at + SSfastprocess.wait + world.tick_lag && marker && marker != skill_marker?.resolve())
			skill_marker = WEAKREF(marker)
			skill_effect_until = skill_check_at + (skill_effect_type == /datum/status_effect/debuff/vulnerable ? 2 SECONDS : 2.5 SECONDS)
			recap_skill_controls++
			confirm_stationary_control()
		skill_check_at = null

/datum/z121_ai_fight/proc/stable_target_time()
	if(world.time >= stable_until || (enemy.mobility_flags & MOBILITY_MOVE))
		return 0
	var/atom/marker = stable_marker?.resolve()
	return marker && marker == pursuit_marker(STATUS_EFFECT_IMMOBILIZED) ? stable_until - world.time : 0

/datum/z121_ai_fight/proc/pursuit_waiting_for_root()
	return !isnull(fatigue_root_due) && world.time < fatigue_root_due + SSfastprocess.wait

/datum/z121_ai_fight/proc/skill_effect_time()
	if(world.time >= skill_effect_until || !isnull(skill_check_at))
		return 0
	var/atom/marker = skill_marker?.resolve()
	return marker && marker == pursuit_marker(skill_effect_type) ? skill_effect_until - world.time : 0

/datum/z121_ai_fight/proc/is_fatigue_pursuit()
	return pursuit_waiting_for_root() || (!stable_from_skill && stable_target_time() > 0)

/datum/z121_ai_fight/proc/is_skill_pursuit()
	return skill_effect_time() > 0 || (stable_from_skill && stable_target_time() > 0) || shin_pursuit_time() > 0

// 减速可用来追步，但不能保证对方无法移动、招架或反击。
/datum/z121_ai_fight/proc/shin_pursuit_time()
	if(world.time >= shin_chase_until)
		return 0
	var/datum/status_effect/slow = shin_hobble?.resolve()
	return slow && slow.owner == enemy ? shin_chase_until - world.time : 0

/datum/z121_ai_fight/proc/pursuit_time_left()
	var/pending = pursuit_waiting_for_root() ? fatigue_root_due + SSfastprocess.wait - world.time : 0
	return max(pending, stable_target_time(), skill_effect_time(), shin_pursuit_time())
