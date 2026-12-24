// 留耐只保留当时的交锋条件和时限。自然恢复后重新选招，预览中的瞄点、姿态和攻击计划不跨拍。
/datum/z121_special_wait
	var/datum/weakref/opponent
	var/datum/weakref/weapon
	var/datum/weakref/partner
	var/datum/weakref/art
	var/datum/weakref/visible_weapon
	var/hand
	var/wielded
	var/grip
	var/turf/origin
	var/turf/target
	var/vision
	var/control
	var/incoming
	var/fatigue
	var/started
	var/deadline
	var/checked_at
	var/recovered_at
	var/cast_at
	var/list/row

/datum/z121_ai_fight
	var/datum/z121_special_wait/special_wait
	var/datum/z121_special_wait/special_wait_reselect
	var/datum/z121_special_wait/waited_cast
	var/special_wait_used = FALSE
	var/special_wait_count = 0
	var/special_wait_time = 0
	var/special_wait_casts = 0
	var/special_wait_damage = 0
	var/list/special_wait_reasons
	var/list/special_wait_history

// 按 update_stamina 的顺序保守取整。这里只读自身状态，不调用会改变疲劳、精力或触发动作的恢复入口。
/datum/z121_ai_fight/proc/estimate_natural_gain()
	if(fighter.max_energy <= 0)
		return 0
	var/gain = FLOOR(10 + 40 * clamp(fighter.energy / fighter.max_energy, 0, 1), 1)
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		gain = FLOOR(gain * 0.5, 1)
	if(HAS_TRAIT(fighter, TRAIT_MISSING_NOSE))
		gain = FLOOR(gain * 0.5, 1)
	if(fighter.has_status_effect(/datum/status_effect/debuff/addiction/corpulent))
		gain = FLOOR(gain * 0.5, 1)
	if(HAS_TRAIT(fighter, TRAIT_MONK_ROBE))
		gain = FLOOR(gain * 1.25, 1)
	if(HAS_TRAIT(fighter, TRAIT_WEAK_HEART))
		gain = FLOOR(gain * 0.75, 1)
	if(fighter.has_status_effect(/datum/status_effect/debuff/sleepytime/t2))
		gain = FLOOR(gain * 0.8, 1)
	else if(fighter.has_status_effect(/datum/status_effect/debuff/sleepytime/t3))
		gain = FLOOR(gain * 0.7, 1)
	return min(gain, fighter.stamina)

/datum/z121_special_wait/proc/invalid_reason(datum/z121_ai_fight/session)
	var/mob/living/carbon/human/body = session.fighter
	if(QDELETED(body) || control != session.control_revision || !session.pilot_can_act())
		return "控制权变更"
	if(QDELETED(session.enemy) || vision != session.vision_revision || opponent.resolve() != session.enemy || session.is_searching())
		return "目标变化"
	if(body.loc != origin || session.enemy.loc != target)
		return "交锋位置改变"
	if(incoming != session.incoming_sequence || session.evading || session.warned_turfs[body.loc])
		return "出现威胁"
	var/obj/item/held = body.get_active_held_item()
	if(hand != body.active_hand_index || weapon != WEAKREF(held) || partner != WEAKREF(body.get_inactive_held_item()) || wielded != held?.wielded || grip != held?.current_alt_grip?.type || art != WEAKREF(session.held_special(held)))
		return "手位或装备改变"
	if(!session.can_observe_enemy())
		return "目标不再可见"
	var/obj/item/theirs = session.enemy.get_active_held_item()
	if(visible_weapon != (session.visible_melee_weapon(session.enemy, theirs) ? WEAKREF(theirs) : null))
		return "对手装备改变"

// 这里只读取刚刚观察到的远程起手和实际威胁，不在预览中消费射击线索。
/datum/z121_ai_fight/proc/recent_ranged_pressure()
	for(var/datum/weakref/key as anything in ranged_memory)
		var/datum/z121_ranged_contact/contact = ranged_memory[key]
		if(!isnull(contact.last_threat_at) && world.time < contact.last_threat_at + 1 SECONDS)
			return TRUE
		// 目击发射时起手记录已经清除，弹体仍可能尚未进入实际预警范围。
		if((isnull(contact.cue_at) || world.time >= contact.cue_at + 1.5 SECONDS) && (isnull(contact.released_at) || world.time >= contact.released_at + 1 SECONDS))
			continue
		var/mob/living/shooter = key.resolve()
		if(!shooter || !group_can_see(shooter, turn_view()) || !z121_fight_enemy_awake(shooter))
			continue
		var/datum/z121_fight_foe/entry = foe_entry(shooter)
		if(entry && !entry.retired && (get_dir(shooter, fighter) & shooter.dir))
			return TRUE
	return FALSE

// 只有本拍能打出的低收益普攻才可以让位。敌人正在出招、可立即反击、需要转移或安全条件不明时都不等。
/datum/z121_ai_fight/proc/try_special_wait(datum/z121_exchange_state/state, list/direct)
	if(dummy_level || (special_wait_used && !special_wait))
		return FALSE
	if(special_wait)
		if(world.time >= special_wait.deadline)
			return cancel_special_wait("等待超时")
		var/reason = special_wait.invalid_reason(src)
		if(reason || special_wait.fatigue != fighter.last_fatigued)
			return cancel_special_wait(reason || "疲劳计时改变")
	if(state.threatened || state.other_hand_ready || state.guarding || evading || warned_turfs[fighter.loc] || visible_casts[enemy] || rest_chased_recently() || rest_interrupted_recently())
		return cancel_special_wait("出现威胁")
	if(!direct?["intent"] || direct["gap"] || direct["step"] || direct["start_delay"] || direct["try_sidestep"] || direct["special"] || direct["feint"] || direct["shield_strike"])
		return cancel_special_wait("改用其他行动")
	if((!direct["armor_stops"] && !direct["parry_risk"]) || direct["terminal"] || direct["control_followup"] || direct["area_value"] || direct["hobble_value"] || direct["wear_trial"] || direct["npc_effect"])
		return cancel_special_wait("现有攻击更合适")
	if(state.opening || state.pressing || state.disabled || guard_reply_available() || own_feint_active() || confirmed_parry_break())
		return cancel_special_wait("出现进攻机会")
	if(!state.ready || recovering_stamina || attack_unresolved() || prepared_guard || !defense_available() || !can_walk_for_combat() || pilot_avoid_depletion())
		return cancel_special_wait("需要防守或调整位置")

	// 只看下一次生命处理。原生要求严格晚于疲劳门槛，已错过的调度不再顺延一个周期。
	var/due = stamina_regen_due()
	if(isnull(due) || TICK_CHECK)
		return cancel_special_wait("暂时无法预估恢复")
	var/deadline = special_wait?.deadline
	if(!special_wait)
		if(SSmobs.next_fire <= max(world.time, due) || SSmobs.next_fire > world.time + 1 SECONDS)
			return FALSE
		deadline = SSmobs.next_fire + 2 * world.tick_lag
	var/delay = deadline - world.time
	if(due >= deadline || group_risk(delay) < 1 || recent_ranged_pressure() || burning_tiles[fighter.loc] || other_trap_on(fighter.loc))
		return cancel_special_wait("位置不再安全")
	var/obj/item/held = fighter.get_active_held_item()
	var/datum/special_intent/special = held_special(held)
	if(!special || istype(special, /datum/special_intent/limbguard) || istype(special, /datum/special_intent/dagger_dash))
		return cancel_special_wait("无可用进攻战技")
	// 来招预测只用于否决等待。连续目击的节奏和当前波次预测都需覆盖等待及自身受限期。
	var/commit = max(special.z121_self_commit(), special.use_doafter ? special.delay * fighter.do_after_coefficent() : special.delay)
	if(enemy_lane_to(fighter.loc))
		if(!isnull(last_incoming_at) && world.time < last_incoming_at + 1 SECONDS)
			return cancel_special_wait("仍在承受近战压力")
		if(world.time < rhythm_expected_at && world.time + delay + commit + world.tick_lag >= rhythm_expected_at)
			return cancel_special_wait("预计来招过早")
		if(!(fighter.d_intent == INTENT_DODGE ? can_dodge_incoming(null) : can_parry_incoming(null)))
			return cancel_special_wait("无法立即防守")
	var/list/impacts = possible_weapon_impacts()
	if(!isnull(impacts?[fighter.loc]) && impacts[fighter.loc] <= delay + world.tick_lag)
		return cancel_special_wait("预计来招过早")
	var/gain = estimate_natural_gain()
	var/available = fighter.max_stamina - fighter.stamina
	var/projected = min(fighter.max_stamina, fighter.max_energy / 10, available + gain)
	var/list/options = weapon_special_plans(state.reserve, 0, delay, preview_balance = projected)
	if(!length(options))
		return cancel_special_wait("战技条件或安全覆盖失效")
	var/list/choice = choose_safe_attack(options, preview = TRUE)
	if(!valuable_art(choice) || !spell_attack_useful(choice) || choice["score"] <= direct["score"])
		return cancel_special_wait("战技收益或安全条件不足")
	if(!special_wait)
		special_wait = new
		special_wait.opponent = WEAKREF(enemy)
		special_wait.weapon = WEAKREF(held)
		special_wait.partner = WEAKREF(fighter.get_inactive_held_item())
		special_wait.art = WEAKREF(special)
		special_wait.hand = fighter.active_hand_index
		special_wait.wielded = held?.wielded
		special_wait.grip = held?.current_alt_grip?.type
		var/obj/item/theirs = enemy.get_active_held_item()
		if(visible_melee_weapon(enemy, theirs))
			special_wait.visible_weapon = WEAKREF(theirs)
		special_wait.origin = fighter.loc
		special_wait.target = enemy.loc
		special_wait.vision = vision_revision
		special_wait.control = control_revision
		special_wait.incoming = incoming_sequence
		special_wait.fatigue = fighter.last_fatigued
		special_wait.started = world.time
		special_wait.deadline = deadline
		special_wait_used = TRUE
		special_wait_count++
		special_wait.row = list("序号" = special_wait_count, "对手编号" = primary_foe?.number, "战技" = special.name,
			"开始秒数" = z121_dummy_record_seconds(world.time - recap_clock_start), "可用耐力" = round(available, 0.1),
			"预计回耐" = round(projected - available, 0.1), "实际施放" = "未确认", "确认实伤" = "未确认")
		LAZYADD(special_wait_history, list(special_wait.row))
		if(length(special_wait_history) > 10)
			special_wait_history.Cut(1, 2)
		conserve_action("为[special.name]等待下一次自然回耐")
	special_wait.checked_at = last_combat_turn_at
	defense_hold_at = world.time
	end_ready_opportunity(TRUE)
	return TRUE

// 首次自然恢复（包括不足额）、主动取消和战斗结束共用一次收尾，后续回执只能补充本次结果。
/datum/z121_ai_fight/proc/cancel_special_wait(reason)
	special_wait_reselect = null
	if(!special_wait)
		return FALSE
	var/datum/z121_special_wait/held = special_wait
	special_wait = null
	var/elapsed = max(0, world.time - held.started)
	special_wait_time += elapsed
	LAZYINITLIST(special_wait_reasons)
	special_wait_reasons[reason]++
	held.row["结束原因"] = reason
	held.row["等待秒数"] = z121_dummy_record_seconds(elapsed)
	dummy_record?.event("战技留耐结束", "[held.row["战技"]]，[reason]，等待 [held.row["等待秒数"]] 秒")
	return FALSE

/datum/z121_ai_fight/proc/special_wait_gain(previous_fatigue, restored)
	var/datum/z121_special_wait/held = special_wait
	if(world.time > held.deadline)
		return cancel_special_wait("等待超时")
	var/reason = held.invalid_reason(src)
	if(reason || previous_fatigue != held.fatigue)
		return cancel_special_wait(reason || "疲劳计时改变")
	held.row["实际回耐"] = round(restored, 0.1)
	var/datum/special_intent/special = held.art.resolve()
	var/cost = special_cost_or_reason(special, fighter.get_active_held_item(), defense_reserve(0), 0)
	cancel_special_wait(isnum(cost) ? "自然回耐后重选" : "回耐后[cost]")
	if(isnum(cost))
		held.recovered_at = world.time
		held.checked_at = last_combat_turn_at
		special_wait_reselect = held
	schedule_extra_turn(urgent = TRUE)

// 只绑定到账后第一轮实际重新选中的原战技。原生 do_after 可能在右键调用返回前就结算伤害。
/datum/z121_ai_fight/proc/bind_waited_special(datum/special_intent/special)
	waited_cast = null
	var/datum/z121_special_wait/held = special_wait_reselect
	special_wait_reselect = null
	if(!held || held.art.resolve() != special || world.time > held.recovered_at + SSfastprocess.wait + world.tick_lag || held.invalid_reason(src))
		return
	waited_cast = held
	held.cast_at = recap_cast_started_at
	if(dummy_record?.cast_event)
		dummy_record.cast_event["留耐序号"] = held.row["序号"]

/datum/z121_ai_fight/proc/finish_waited_special(datum/special_intent/special, succeeded)
	if(!waited_cast || waited_cast.cast_at != recap_cast_started_at || waited_cast.art.resolve() != special)
		return
	if(!succeeded)
		waited_cast = null
		return
	special_wait_casts++
	waited_cast.row["实际施放"] = "是"

/datum/z121_ai_fight/proc/confirm_waited_damage()
	if(!waited_cast || waited_cast.cast_at != recap_cast_started_at || waited_cast.art.resolve() != started_special || waited_cast.vision != vision_revision || waited_cast.control != control_revision || waited_cast.opponent.resolve() != enemy)
		return
	special_wait_damage++
	waited_cast.row["确认实伤"] = "是"
	waited_cast = null

/datum/z121_ai_fight/proc/special_wait_metrics()
	return list("启动次数" = special_wait_count, "累计等待秒数" = z121_dummy_record_seconds(special_wait_time, special_wait?.started),
		"结束原因" = special_wait_reasons?.Copy() || list(), "重选后实际施放" = special_wait_casts, "确认实伤" = special_wait_damage,
		"最近十次" = special_wait_history?.Copy() || list())

/datum/z121_ai_fight/proc/special_wait_recap()
	return "战技留耐　启动 [special_wait_count] 次，共等待 [z121_dummy_record_seconds(special_wait_time, special_wait?.started)] 秒，重选后实际施放 [special_wait_casts] 次，确认实伤 [special_wait_damage] 次。结束原因　[format_recap_counts(special_wait_reasons)]。"
