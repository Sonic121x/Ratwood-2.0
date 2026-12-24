// 就绪无进展与真实冷却分开计时。重选仍走原生点击和本档动作，不另起决策计时器。
/datum/z121_ai_fight
	var/turf/progress_origin
	var/progress_since
	var/progress_revision
	var/progress_reason
	var/no_candidate_at
	var/progress_retry_at = 0
	var/list/progress_event
	var/list/progress_history = list()
	var/stall_count = 0
	var/stall_duration = 0
	var/stall_longest = 0
	var/stall_replans = 0
	var/stall_replies = 0
	var/stall_repaths = 0
	var/list/submission_failures = list()
	var/rejection_at
	var/rejection_reason
	var/rejected_action
	var/rejected_mode
	var/rejected_zone
	var/rejected_weapon
	var/rejected_revision
	var/rejection_until = 0
	var/rejection_count = 0
	var/rejection_skips = 0

// 仅短暂避开本目标和这件装备的失败组合，不从失败推断对手的护甲或防御。
/datum/z121_ai_fight/proc/action_rejected(obj/item/weapon, action, mode, zone)
	if(world.time >= rejection_until || rejected_revision != vision_revision || rejected_action != action || rejected_weapon != (weapon ? REF(weapon) : null))
		return FALSE
	if(rejection_reason == "意图失效" || rejection_reason == "换手失败" || action == "feint" || ispath(action, /datum/special_intent))
		return TRUE
	return rejected_mode == mode && (rejection_reason == "姿态失败" || rejected_zone == zone)

/datum/z121_ai_fight/proc/reject_attack(reason, list/plan, mode, zone)
	if(QDELETED(src) || QDELETED(fighter) || is_searching() || evading || rejection_at == world.time)
		return
	var/datum/intent/intent = plan?["intent"] || fighter.a_intent
	var/datum/special_intent/special = plan?["special"]
	var/action = plan?["feint"] ? "feint" : (special?.type || intent?.type)
	var/obj/item/weapon = plan?["weapon"] || intent?.masteritem
	var/id = weapon ? REF(weapon) : null
	mode = plan?["mode"] || mode
	zone = plan?["zone"] || zone
	if(reason == "意图失效" || reason == "换手失败" || reason == "战技未发动" || reason == "佯攻未发动")
		mode = null
		zone = null
	else if(reason == "姿态失败")
		zone = null
	var/repeated = !isnull(rejection_at) && world.time <= rejection_at + 2 SECONDS && rejected_revision == vision_revision && rejected_weapon == id && rejected_action == action && rejected_mode == mode && rejected_zone == zone && rejection_reason == reason
	rejection_count = repeated ? rejection_count + 1 : 1
	rejection_at = world.time
	rejection_reason = reason
	rejected_revision = vision_revision
	rejected_weapon = id
	rejected_action = action
	rejected_mode = mode
	rejected_zone = zone
	rejection_until = 0
	if(!repeated)
		submission_failures[reason]++
	if(rejection_count >= 2)
		rejection_until = world.time + 2 SECONDS
		if(rejection_count == 2)
			rejection_skips++
			dummy_record?.event("暂缓失败组合", reason)

// 暂停与恢复均以实际动作回执为准，选了候选、转身或请求移动都不重置时钟。
/datum/z121_ai_fight/proc/finish_stall(result)
	if(progress_event)
		var/elapsed = world.time - progress_since
		stall_duration += elapsed
		stall_longest = max(stall_longest, elapsed)
		progress_event["持续秒数"] = z121_dummy_record_seconds(elapsed)
		progress_event["恢复结果"] = result
		if(result == "实际出手")
			stall_replies++
		dummy_record?.event("停顿结束", "[result]，持续 [progress_event["持续秒数"]] 秒")
		progress_event = null
	progress_since = null
	progress_reason = null
	progress_origin = null
	progress_retry_at = 0

/datum/z121_ai_fight/proc/attack_progress()
	// 同一次进攻机会只能主动留耐一次。换目标、换武器和受击均不能续期。
	if(special_wait_used)
		cancel_special_wait("改用其他攻击")
		special_wait_used = FALSE
	rejection_until = 0
	rejection_at = null
	rejection_count = 0
	finish_stall("实际出手")

/datum/z121_ai_fight/proc/legitimate_wait()
	if(is_searching() || QDELETED(enemy) || !isturf(fighter.loc) || !isturf(enemy.loc) || fighter.z != enemy.z)
		return "失去视野"
	if(evading || moving || warned_turfs[fighter.loc])
		return "紧急避险"
	if(recovering_stamina || followup_delayed())
		return "回气或失能追击间隔"
	if(!hand_ready() || world.time < special_recovery_until || (dummy_level && !dummy_level.attack_ready()))
		return "冷却或难度间隔"
	if(attack_unresolved() || offhand_reply_active || fighter.doing || opening_door)
		return "动作进行中"
	if((mobility_reason && mobility_reason != "移动资格待复核") || fighter.pulledby || fighter.buckled || fighter.notransform || fighter.restrained() || !isnull(grounded_at) || fighter.incapacitated() || !(fighter.mobility_flags & MOBILITY_USE))
		return "受控或起身"
	if(other_trap_on(fighter.loc) || fire_at_step(fighter.loc))
		return "紧急避险"
	if(known_enemy_guard() || fighter.has_status_effect(/datum/status_effect/buff/clash) || recovering_from_clash() || enemy_attack_pending())
		return "来招或防守"
	if(has_secondary_threat())
		for(var/datum/z121_fight_foe/other as anything in visible_threats)
			if(other != primary_foe && other.covers(src, fighter.loc, TRUE))
				return "侧方来招"
	if(defense_hold_at == world.time || rhythm_origin || world.time < entry_wait_until || world.time < counter_window?.wait_until)
		return "节奏观察或反击等待"
	if(world.time < movement_ready_at() && !counter_lane_clear(fighter.loc, enemy.loc, fighter.possible_a_intents))
		return "移动冷却"
	return null

/datum/z121_ai_fight/proc/watch_exchange_progress()
	// 本轮优先处理了其他行动，或回耐后重选未提交该战技。不能把后续施放归到本次留耐。
	if(special_wait && special_wait.checked_at != last_combat_turn_at)
		cancel_special_wait(special_wait.invalid_reason(src) || (world.time >= special_wait.deadline ? "等待超时" : "改用其他行动"))
	else if(special_wait_reselect && special_wait_reselect.checked_at != last_combat_turn_at)
		special_wait_reselect = null
	if(!isnull(progress_since) && (progress_revision != vision_revision || fighter.loc != progress_origin))
		finish_stall(progress_revision != vision_revision ? "目标变化" : "实际移动")
	if(last_commit_at == world.time || is_searching() || QDELETED(enemy) || fighter.loc != turn_origin || turn_revision != vision_revision)
		return
	var/waiting = legitimate_wait()
	if(waiting)
		finish_stall(waiting)
		return
	progress_reason = rejection_at == world.time ? rejection_reason : (no_candidate_at == world.time ? "无有效候选" : attack_delay_reason)
	if(isnull(progress_since))
		progress_since = world.time
		progress_origin = fighter.loc
		progress_revision = vision_revision
		progress_retry_at = world.time + 0.5 SECONDS

/datum/z121_ai_fight/proc/stall_snapshot(distance)
	stall_replans++
	progress_retry_at = world.time + 1 SECONDS
	if(progress_event)
		progress_event["重新选招"]++
		return
	var/turf/origin = fighter.loc
	var/list/nearby = list()
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(!tile || tile.density)
			nearby |= "墙体或边界"
			continue
		var/obj/structure/obstacle = origin.z121_bench_blocker(tile) || origin.z121_structure_blocker(fighter, tile)
		if(obstacle)
			nearby |= obstacle.building_label_display("name", initial(obstacle.name))
		else if(locate(/obj/structure/bed/rogue/bedroll) in tile)
			nearby |= "铺盖卷（邻格）"
		else if(locate(/obj/structure/bed/rogue/pillow) in tile)
			nearby |= "大坐垫（邻格）"
	stall_count++
	if(progress_reason == "无有效候选")
		submission_failures[progress_reason]++
	progress_event = list("开始秒数" = z121_dummy_record_seconds(progress_since - recap_clock_start), "距离" = distance, "附近建筑" = nearby,
		"攻击线" = counter_lane_clear(origin, enemy.loc, fighter.possible_a_intents) ? "畅通" : "受阻或脱距",
		"手部冷却秒数" = z121_dummy_record_seconds(max(0, counter_hand_ready_at(fighter.active_hand_index) - world.time)),
		"移动资格" = mobility_block_reason() || "正常", "决策" = progress_reason || "没有有效动作", "重新选招" = 1, "恢复结果" = "尚未恢复")
	progress_history += list(progress_event)
	if(length(progress_history) > 5)
		progress_history.Cut(1, 2)
	dummy_record?.event("就绪停顿", "[distance] 格，[progress_event["决策"]]，重新决策")

// 重选只用当前手能立即落下的安全攻击。进阶保持权限，基础档按原有轮换和攻击间隔执行。
/datum/z121_ai_fight/proc/retry_stalled_exchange(distance, reserve)
	if(isnull(progress_since) || world.time < progress_retry_at || progress_origin != fighter.loc || progress_revision != vision_revision || legitimate_wait())
		return FALSE
	if(targeting_disabled() || enemy_hand_may_answer() || !fighter.a_intent)
		return FALSE
	stall_snapshot(distance)
	clear_pace_hold()
	forget_rhythm_step()
	stationary_shift_ready = FALSE
	parry_hold_at = null
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/intent/travel = dummy_level?.basic ? dummy_basic_intent(distance, FALSE) : spacing_attack_intent(visible_enemy_reach())
	if(!travel)
		return FALSE
	var/lane = counter_lane_clear(fighter.loc, enemy.loc, fighter.possible_a_intents)
	if(!dummy_level?.basic && (lane || distance <= pressure_reach()))
		var/list/choice = immediate_reply(distance, reserve, reselect = TRUE)
		if(choice)
			progress_event["处理"] = "重选即时攻击"
			mark_ready_opportunity(choice)
			if(!apply_attack_intent(choice))
				reject_attack("意图失效", choice)
				return TRUE
			if(!validate() || evading || react_to_warnings() || !hand_ready() || !can_afford_attack(choice["mode"]) || !progress_event)
				return TRUE
			if(fighter.CanReach(enemy, weapon))
				attack(choice["zone"], choice["mode"], choice["strong_reply"], choice)
				return TRUE
			lane = FALSE
	if(!validate() || evading || react_to_warnings() || !progress_event)
		return TRUE
	if(!can_walk_for_combat() || world.time < movement_ready_at())
		return FALSE
	var/turf/origin = fighter.loc
	if(!lane && distance)
		progress_event["处理"] = "重算接近路线"
		stall_repaths++
		path = null
		path_goal = null
		var/turf/goal = enemy.loc
		var/datum/intent/active = fighter.a_intent
		// 寻路可能让出执行权。原地没有提交移动才允许本轮继续比较副手或战技。
		return approach(travel) || step_consumed_turn(origin) || !validate() || enemy.loc != goal || fighter.a_intent != active || last_combat_turn_at != world.time || warned_turfs[origin]
	if(!parry_step_used() && !dummy_level?.basic && !pending_counter())
		progress_event["处理"] = "比较安全换角"
		return strafe_player(weapon_spacing(), FALSE, hold_range = TRUE, safer_only = TRUE) || step_consumed_turn(origin)
	return FALSE

/datum/z121_ai_fight/proc/stall_metrics()
	var/ongoing = progress_event ? world.time - progress_since : 0
	if(progress_event)
		progress_event["持续秒数"] = z121_dummy_record_seconds(ongoing)
	return list("停顿次数" = stall_count, "累计停顿秒数" = z121_dummy_record_seconds(stall_duration + ongoing),
		"最长停顿秒数" = z121_dummy_record_seconds(max(stall_longest, ongoing)), "重新选招" = stall_replans,
		"恢复出手" = stall_replies, "重新寻路" = stall_repaths, "提交失败原因" = submission_failures,
		"暂缓失败组合" = rejection_skips, "最近停顿" = progress_history)

/datum/z121_ai_fight/proc/stall_recap_lines()
	var/list/stats = stall_metrics()
	var/list/lines = list("行动停顿　[stall_count] 次，共 [stats["累计停顿秒数"]] 秒，最长 [stats["最长停顿秒数"]] 秒。重新选招 [stall_replans] 次，恢复出手 [stall_replies] 次，重算路线 [stall_repaths] 次，暂缓失败组合 [rejection_skips] 次。")
	for(var/reason in submission_failures)
		lines += "提交受阻　[reason] × [submission_failures[reason]]"
	for(var/list/row as anything in progress_history)
		lines += "+[row["开始秒数"]]秒　持续 [row["持续秒数"]] 秒，[row["距离"]] 格，[row["攻击线"]]，手冷却 [row["手部冷却秒数"]] 秒，移动[row["移动资格"]]，附近 [english_list(row["附近建筑"], "无", "、", "、")]。[row["决策"]] → [row["处理"] || "按原策略复查"]，[row["恢复结果"]]。"
	return lines
