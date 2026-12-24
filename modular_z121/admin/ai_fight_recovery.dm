// 起身沿用 stand_up 的移动读条和姿态更新。会话必须能在读条中途交还身体。
/datum/z121_ai_fight
	var/grounded_at
	var/rising_hand
	var/next_rise_at = 0
	var/recap_falls = 0
	var/recap_ground_time = 0
	var/recap_rise_attempts = 0
	var/recap_stood = 0
	var/list/recap_rise_interruptions = list()
	var/recap_ground_resists = 0
	var/recap_ground_escapes = 0
	var/mobility_block_at
	var/mobility_reason
	var/mobility_retry_at = 0
	var/turf/mobility_probe_origin
	var/mobility_probe_at
	var/mobility_blocks = 0
	var/mobility_recoveries = 0
	var/mobility_block_time = 0
	var/list/mobility_reasons = list()
	var/mobility_rechecks = 0
	var/mobility_repairs = 0
	var/seat_attempts = 0
	var/seat_escapes = 0

// 只认已实际扣住本人的普通家具。特殊拘束椅、坐骑及载具仍由各自系统处理。
/proc/z121_fight_plain_seat(mob/living/carbon/human/fighter)
	var/atom/movable/seat = fighter.buckled
	if(QDELETED(seat) || seat.loc != fighter.loc || !(fighter in seat.buckled_mobs) || seat.buckle_requires_restraints || seat.buckle_prevents_pull || seat.buckle_blocks_spells)
		return FALSE
	if(seat.type == /obj/structure/bed/rogue/bedroll || istype(seat, /obj/structure/bed/rogue/pillow) || seat.type == /obj/structure/chair)
		return TRUE
	return istype(seat, /obj/structure/chair/bench) || istype(seat, /obj/structure/chair/smallbench) || istype(seat, /obj/structure/chair/wood) || istype(seat, /obj/structure/chair/stool) || istype(seat, /obj/structure/chair/comfy)

// 只读，不能用会清除 doing 的 IsImmobilized() 做探测。移动冷却不属于资格异常。
/datum/z121_ai_fight/proc/mobility_block_reason()
	if(QDELETED(fighter))
		return
	if(fighter.pulledby || (fighter.pulling && fighter.is_move_blocked_by_grab()))
		return "抓握"
	if(!fighter.buckled && !fighter.anchored && can_walk_for_combat())
		return
	if(fighter.has_status_effect(STATUS_EFFECT_IMMOBILIZED))
		return "定身"
	if(fighter.IsFrozen() || fighter.GetComponent(/datum/component/z121_timestop))
		return "冻结"
	if(fighter.IsStun() || fighter.IsParalyzed())
		return "眩晕或麻痹"
	if(fighter.stat || fighter.IsUnconscious() || fighter.IsSleeping() || HAS_TRAIT(fighter, TRAIT_DEATHCOMA) || (!fighter.get_num_arms() && !fighter.get_num_legs() && !fighter.get_leg_ignore()))
		return "身体受限"
	if(fighter.restrained() || fighter.surrendering || fighter.legcuffed)
		return "拘束"
	if(fighter.force_moving || fighter.throwing || fighter.zfalling || fighter.shifting || fighter.incorporeal_move || fighter.has_status_effect(/datum/status_effect/ice_slide))
		return "强制位移"
	if(player?.movement_blocked || player?.movement_locked || fighter.notransform || fighter.anchored || !isturf(fighter.loc) || HAS_TRAIT(fighter, TRAIT_IN_FRENZY) || HAS_TRAIT(fighter, TRAIT_MOVEMENT_BLOCKED))
		return "外部移动限制"
	if(fighter.buckled)
		return z121_fight_plain_seat(fighter) ? "落座" : "坐骑、载具或特殊固定"
	// 原生荆棘、藤蔓和地形推动直接清移动位，不能用 update_mobility 抢先解除。
	if(!isfloorturf(fighter.loc) || fighter.loc.density || (locate(/obj/structure/flora/roguegrass/bush) in fighter.loc) || (locate(/obj/structure/vine) in fighter.loc) || (locate(/obj/effect/step_trigger) in fighter.loc))
		return "地形限制"
	if((fighter.mobility_flags & MOBILITY_MOVE) || !(fighter.mobility_flags & MOBILITY_USE) || fighter.pulling || fighter.buckling || fighter.IsKnockdown())
		return "其他行动限制"
	return "移动资格待复核"

/datum/z121_ai_fight/proc/finish_mobility_block()
	mobility_block_time += world.time - mobility_block_at
	mobility_recoveries++
	dummy_record?.event("恢复移动", "[mobility_reason]，受限 [z121_dummy_record_seconds(world.time - mobility_block_at)] 秒")
	mobility_block_at = null
	mobility_reason = null
	mobility_probe_origin = null
	mobility_probe_at = null
	forget_route()
	search_path = null
	search_retry_at = 0
	blocked_since = null
	clear_pace_hold()
	reset_parry_step()
	reset_angle_plan()
	forget_rhythm_step()
	entry_wait_until = world.time
	guard_until = null
	// 新收到的真实破绽仍可利用，旧落点的补步和等待不再有效。
	if(counter_window && (is_searching() || counter_window.deadline <= world.time || !opening_time_left()))
		close_counter_window()
	else if(counter_window?.wait_until || counter_window?.needs_approach)
		give_up_counter_for_chase(TRUE)

// 在交战和失联搜索之前共用。确有控制时让原有防守、挣脱和起身继续运行。
/datum/z121_ai_fight/proc/review_mobility()
	var/reason = mobility_block_reason()
	if(!reason)
		if(!isnull(mobility_block_at))
			finish_mobility_block()
		return FALSE
	if(isnull(mobility_block_at))
		mobility_blocks++
		mobility_block_at = world.time
	if(mobility_reason != reason)
		mobility_reason = reason
		mobility_reasons[reason]++
		mobility_probe_at = null
		mobility_probe_origin = null
		dummy_record?.event("移动受限", reason)
	if(reason == "移动资格待复核")
		// 同一格连续缺位才核实，转移中或原生状态刚开始/结束的这一拍不处理。
		if(mobility_probe_origin != fighter.loc)
			mobility_probe_origin = fighter.loc
			mobility_probe_at = world.time + 0.5 SECONDS
		if(world.time < mobility_probe_at)
			return FALSE
	else if(reason != "落座")
		return FALSE
	if(world.time < mobility_retry_at || fighter.doing || !isnull(rising_hand) || attack_unresolved() || !has_control())
		return FALSE
	if(reason == "落座")
		if(fighter.IsKnockdown() || !fighter.can_resist() || fighter.last_special > world.time || !fighter.can_unbuckle() || fighter.pulling)
			return FALSE
		mobility_retry_at = world.time + 1 SECONDS
		seat_attempts++
		fighter.execute_resist()
		if(QDELETED(src) || !has_control())
			return TRUE
		if(!fighter.buckled)
			seat_escapes++
		dummy_record?.event("尝试离座", fighter.buckled ? "尚未解除" : "已离座")
	else
		mobility_retry_at = world.time + 1 SECONDS
		// 推动器能将角色移出触发格后继续推动，受其控制时不刷新移动位。
		for(var/obj/effect/step_trigger/thrower/trigger in range(3, fighter))
			if(trigger.immobilize && (fighter in trigger.affecting))
				return FALSE
		mobility_rechecks++
		fighter.update_mobility()
		if(QDELETED(src) || !has_control())
			return TRUE
		if(fighter.mobility_flags & MOBILITY_MOVE)
			mobility_repairs++
		dummy_record?.event("复核移动资格", (fighter.mobility_flags & MOBILITY_MOVE) ? "重算恢复" : "仍受限制")
	observe_ground_state()
	if(!QDELETED(src) && !mobility_block_reason())
		finish_mobility_block()
		schedule_extra_turn(urgent = TRUE)
	return TRUE

/datum/z121_ai_fight/proc/mobility_metrics()
	var/duration = mobility_block_time + (isnull(mobility_block_at) ? 0 : world.time - mobility_block_at)
	return list(
		"移动受限次数" = mobility_blocks, "受限秒数" = round(duration / (1 SECONDS), 0.01), "恢复移动次数" = mobility_recoveries,
		"受限原因" = mobility_reasons.Copy(), "定身次数" = mobility_reasons["定身"] || 0, "落座次数" = mobility_reasons["落座"] || 0,
		"离座尝试" = seat_attempts, "成功离座" = seat_escapes,
		"资格异常次数" = mobility_reasons["移动资格待复核"] || 0, "重新计算次数" = mobility_rechecks, "重算恢复次数" = mobility_repairs,
	)

/datum/z121_ai_fight/proc/mobility_recap_lines()
	if(!mobility_blocks)
		return list()
	var/list/stats = mobility_metrics()
	return list(
		"移动受限 [mobility_blocks] 次，累计 [stats["受限秒数"]] 秒，恢复 [mobility_recoveries] 次。原因　[format_recap_counts(mobility_reasons)]",
		"离座尝试 [seat_attempts] 次，成功 [seat_escapes] 次。复核移动资格 [mobility_rechecks] 次，重算恢复 [mobility_repairs] 次。",
	)

// 路径和撞停记录都依赖通行姿态。例如可匍匐穿过的护栏，站起来后要重新判断。
/datum/z121_ai_fight/proc/observe_ground_state()
	var/down = !!(fighter.resting || fighter.lying || !(fighter.mobility_flags & MOBILITY_STAND))
	if(down == !isnull(grounded_at))
		return down
	forget_route()
	search_path = null
	stopped_edges = null
	blocked_since = null
	guard_until = null
	if(!down)
		dummy_record?.event("恢复站立")
		mark_collision_rise()
		recap_ground_time += world.time - grounded_at
		grounded_at = null
		sample_weapon_recovery()
		return FALSE
	grounded_at = world.time
	mark_collision_fall()
	lower_prepared_guard()
	recap_falls++
	dummy_record?.event("倒地")
	next_rise_at = 0
	stop_short_chase()
	interrupt_counter_setup("倒地恢复")
	if(releasing)
		swing_interrupted = TRUE
	else if(pressed_intent)
		cancel_press()
	return TRUE

/datum/z121_ai_fight/proc/ground_defense()
	// 起身读条可以跨过失联和重新目击，失联期间保持原来的防御和朝向。
	if(!pilot_can_act() || is_searching() || !can_observe_enemy())
		return
	fighter.face_atom(enemy)
	update_defense(enemy_attack_pending() ? enemy.used_intent : null, defense_reserve(0))

// MOBILITY_MOVE 和 MOBILITY_CANSTAND 相互独立。单纯定身时仍可起身。
/datum/z121_ai_fight/proc/rise_blocker()
	if(fighter.pulledby)
		return "被抓住"
	if(fighter.IsKnockdown())
		return "再次击倒"
	if(fighter.IsStun() || fighter.IsParalyzed())
		return "眩晕或麻痹"
	if(fighter.stat || fighter.buckled || fighter.notransform || !(fighter.mobility_flags & MOBILITY_CANSTAND))
		return "无法站立"
	if(!fighter.resting || (fighter.mobility_flags & MOBILITY_STAND))
		return "已改变姿态"
	if(!isnull(rising_hand) && fighter.active_hand_index != rising_hand)
		return "换手"

/datum/z121_ai_fight/proc/rise_still_valid()
	// move_after 自己持有 doing，期间允许预警撤离，结束后再次完整核验会话。
	return !isnull(rising_hand) && has_control() && fighter.cmode && !rise_blocker()

/datum/z121_ai_fight/proc/interrupt_rise(reason)
	if(isnull(rising_hand))
		return
	rising_hand = null
	recap_rise_interruptions[reason]++

/datum/z121_ai_fight/proc/rise_from_ground()
	var/obj/item/held = fighter.get_active_held_item()
	rising_hand = fighter.active_hand_index
	recap_rise_attempts++
	fighter.visible_message(span_info("[fighter]开始起身。"))
	var/completed = move_after(fighter, 2 SECONDS, target = fighter, extra_checks = CALLBACK(src, PROC_REF(rise_still_valid)))
	if(QDELETED(src) || isnull(rising_hand) || !session_valid())
		return
	var/reason = rise_blocker()
	if(!reason && fighter.get_active_held_item() != held)
		reason = "手持物变化"
	if(!completed || reason || !fighter.cmode)
		interrupt_rise(reason || "动作中断")
		return
	fighter.set_resting(FALSE, FALSE)
	if(QDELETED(src))
		return
	if(observe_ground_state())
		interrupt_rise("未能站稳")
		next_rise_at = world.time + 0.5 SECONDS
		return
	rising_hand = null
	recap_stood++
	// 不沿用读条前的目标位置和出手方案，由下一次正常决策重新检查。
	if(!evading && !warned_turfs[fighter.loc])
		ground_defense()

// 同一轮只处理一个动作。起身期间 take_turn 的 busy 阻止换握、拾取和新的攻击。
/datum/z121_ai_fight/proc/recover_on_ground()
	if(pressed_intent)
		cancel_press()
	if(!isnull(rising_hand) || fighter.doing || releasing || fighter.notransform || fighter.buckled || fighter.incapacitated(ignore_restraints = TRUE))
		return
	if(fighter.pulledby)
		var/mob/living/puller = fighter.pulledby
		if(isliving(puller) && can_resist_grab(puller, defense_reserve(0)))
			resist_combat_grab()
		return
	ground_defense()
	if(!rise_blocker())
		if(world.time >= next_rise_at && !fighter.z121_attack_held() && !(fighter.swing_state && fighter.is_swinging()))
			rise_from_ground()
		return
	stationary_reply()

// 倒地不能起身或剑舞堵死退路时只在原格还击。两击都须能立即结算。
/datum/z121_ai_fight/proc/stationary_reply(blade_reply = FALSE)
	if(!validate())
		return
	var/distance = get_dist(fighter, enemy)
	if(distance > 1 || unsafe_for_reply(blade_reply) || !hand_ready() || world.time < special_recovery_until || fighter.restrained() || !(fighter.mobility_flags & MOBILITY_USE))
		return
	var/reserve = defense_reserve(0)
	if(should_conserve_stamina(reserve) || enemy_attack_pending() || known_enemy_guard() || recovering_from_clash() || !usable_melee_index(fighter.active_hand_index))
		return
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!fighter.CanReach(enemy, weapon))
		return
	if(dummy_level)
		if(!dummy_level.attack_ready())
			return
		if(dummy_level.basic)
			dummy_basic_step(stationary = TRUE, ground_reply = !blade_reply, blade_reply = blade_reply)
			return
	var/list/reply = immediate_reply(distance, reserve)
	if(!reply || !apply_attack_intent(reply) || !validate() || evading || unsafe_for_reply(blade_reply))
		return
	if((blade_reply ? cornered_by_blades() : rise_blocker()) && !fighter.pulledby && !enemy_attack_pending() && can_afford_attack(reply["mode"]))
		attack(reply["zone"], reply["mode"], reply["strong_reply"], reply, ground_reply = !blade_reply, blade_reply = blade_reply)

// 倒地、剑刃之舞困角、回气均不预支蓄力或追加击的安全时间。
/datum/z121_ai_fight/proc/immediate_reply(distance, budget, resting = FALSE, disrupt_cast = FALSE, reselect = FALSE, single_strike = FALSE)
	var/list/reliable = list()
	var/list/backup
	var/list/risky
	var/opening = resting ? opening_time_left() : 0
	var/other_can_reply = resting && enemy_hand_may_answer()
	var/list/ratings = turn_ratings()
	var/list/options = list()
	if(!resting || (hand_ready() && usable_melee_index(fighter.active_hand_index)))
		options = rank_attack_intents(fighter.possible_a_intents, fighter.get_active_held_item(), distance, FALSE, opening, budget, other_can_reply, ratings, require_contact = TRUE, immediate_only = TRUE)
	// 仅完整 AI 在主手冷却或副手更有把握时临时换手。沿用原生换手及追加击资格，盾留作防守。
	if(resting && !dummy_level && !offhand_reply_active && pressure_hand_ready())
		var/list/side = rank_attack_intents(fighter.possible_offhand_intents, fighter.get_inactive_held_item(), distance, FALSE, opening, budget, other_can_reply, ratings, swapping = TRUE, require_contact = TRUE, immediate_only = TRUE)
		for(var/list/option as anything in side)
			option["offhand"] = TRUE
		options += side
	for(var/list/plan as anything in options)
		var/datum/intent/paired = plan["paired"]
		if((paired && (single_strike || attack_windup(paired))) || plan["score"] <= 0)
			continue
		if(reselect)
			if(!plan["armor_stops"] || plan["quick_wear"] || plan["control_followup"])
				reliable += list(plan)
			continue
		if(!resting)
			if(counter_strike_reliable(plan))
				reliable += list(plan)
			else if(disrupt_cast && !plan["utility"] && (plan["weak_point"] || plan["quick_wear"]))
				// 可中断引导按原生受击信号判定，护甲吸收也有机会打断。
				LAZYADD(backup, list(plan))
			continue
		if(ispath(plan["mode"], /datum/rmb_intent/strong))
			continue
		if(!dummy_level)
			if(plan["area_value"])
				continue
			if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
				var/obj/item/weapon = plan["offhand"] ? fighter.get_inactive_held_item() : fighter.get_active_held_item()
				var/payment = next_attack_cost(plan["intent"], weapon, plan["offhand"], plan["mode"], paired_intent = paired, per_payment = TRUE)
				if(fighter.max_stamina - fighter.stamina - payment < budget)
					continue
		if(secure_strike(plan))
			reliable += list(plan)
		else if(single_strike)
			continue
		else if(opening && !plan["parry_risk"] && !other_can_reply && plan["weak_point"] && plan["body_chance"] >= 30 && plan["cost"] <= BASE_PARRY_STAMINA_DRAIN)
			// 重甲缺少稳定实伤时只在收招中比较低耗弱点。纯磨甲不打断回气。
			LAZYADD(backup, list(plan))
		else if(plan["parry_risk"] && !other_can_reply && !plan["offhand"] && !plan["rhythm_risk"] && counter_strike_reliable(plan))
			// 有实伤潜力但可能被挡，只交给回气中的破防或低耗还击复核。
			LAZYADD(risky, list(plan))
	if(reselect)
		var/list/choice = pressure_choice(reliable)
		var/hold = dummy_level ? 0 : pressure_reserve(choice, budget)
		if(hold && !can_spend_stamina(choice["cost"] + hold, budget))
			return
		return remember_attack_choice(choice, reliable)
	return ranked_reaction_choice(length(reliable) ? reliable : (backup || risky))

/datum/z121_ai_fight/proc/resist_combat_grab()
	var/down = !(fighter.mobility_flags & MOBILITY_STAND)
	if(down)
		RegisterSignal(fighter, COMSIG_LIVING_RESIST, PROC_REF(count_ground_resist))
	var/before = recap_ground_resists
	fighter.execute_resist()
	if(down && !QDELETED(src))
		UnregisterSignal(fighter, COMSIG_LIVING_RESIST)
		if(recap_ground_resists > before && !fighter.pulledby)
			recap_ground_escapes++

/datum/z121_ai_fight/proc/count_ground_resist(mob/living/source)
	SIGNAL_HANDLER
	if(isliving(source.pulledby))
		recap_ground_resists++

/datum/z121_ai_fight/proc/ground_recap()
	interrupt_rise("会话结束")
	var/duration = recap_ground_time + (isnull(grounded_at) ? 0 : world.time - grounded_at)
	return list(
		"倒地 [recap_falls] 次，累计 [round(duration / (1 SECONDS), 0.01)] 秒。倒地挣脱 [recap_ground_resists] 次，成功 [recap_ground_escapes] 次。",
		"起身　尝试 [recap_rise_attempts] 次，成功 [recap_stood] 次，中断 [recap_rise_attempts - recap_stood] 次。中断原因　[format_recap_counts(recap_rise_interruptions)]",
	)
