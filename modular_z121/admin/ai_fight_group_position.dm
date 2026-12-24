// 粗选只使用同层、视野内的人。每轮只为威胁最高的三人比较双手可用招式。
/datum/z121_ai_fight/proc/update_opponents()
	if(finishing || changing_focus || QDELETED(src) || QDELETED(fighter) || !primary_foe)
		return FALSE
	if(!has_control(require_awake = FALSE))
		finish("当前身体或控制权已失效。")
		return FALSE
	if(curtain_strike)
		return FALSE
	if(!isnull(primary_foe.curtain_death_at) && try_curtain_strike())
		return FALSE
	if(duel && (primary_foe.retired || QDELETED(enemy)))
		finish("目标已离场或死亡。")
		return FALSE
	if(dummy_level || !own_condition || level_landing_timer)
		return TRUE
	var/datum/z121_fight_watch/watch = player?.z121_fight_watch
	var/on_hold = watch && !watch.allows_actions()
	if(!duel && (npc_pilot || length(opponents) > 1 || on_hold))
		var/own_loss = own_condition.defeat_reason(fighter)
		if(own_loss)
			finish("自身[own_loss]。")
			return FALSE
	// 暂停和临时接管只保留待命监听、失效清理与已提交动作的回执。
	if(on_hold)
		if(!length(watch.enemies) && !busy && !releasing && !special_pending())
			finish(enemy?.stat == DEAD ? "目标已死亡。" : "敌人已离场或移出名单。")
		return FALSE
	if(watch?.sync_pending)
		watch.sync_opponents(src)
	if(!isnull(last_group_scan) && last_group_scan == world.time && !primary_foe.retired)
		return TRUE
	last_group_scan = world.time
	// 普通拖动不建立敌对关系。强抓只允许在看清抓握者之后成为攻击依据。
	var/mob/living/grabber = fighter.pulledby
	if(istype(grabber) && grabber.grab_state > GRAB_PASSIVE && group_can_see(grabber) && z121_fight_enemy_awake(grabber) && (!npc_pilot || fighter.should_target(grabber)) && (!player || player.z121_fight_watch?.has_enemy(grabber)))
		register_foe(grabber)
	if(!npc_pilot && length(opponents) == 1)
		if(primary_foe.retired || QDELETED(enemy))
			finish(enemy?.stat == DEAD ? "目标已死亡。" : "目标已离场。")
			return FALSE
		primary_foe.seen_now = group_can_see(enemy)
		if(!primary_foe.seen_now && primary_foe.learning)
			primary_foe.learning.swing_revision = null
		if(player)
			if(primary_foe.seen_now)
				observe_foe_state(primary_foe, enemy)
				if(!permitted_foe(primary_foe, enemy))
					player.z121_fight_watch?.forget_enemy(enemy)
					finish("目标不再敌对或表现为死亡。")
					return FALSE
				primary_foe.seen_at = world.time
			else
				primary_foe.stop_disabled_clock()
				if(!primary_foe.selected && world.time - primary_foe.seen_at >= 10 SECONDS)
					finish("自动识别的敌人已失联，恢复待命。")
					return FALSE
		group_visible_count = primary_foe.seen_now && !(sustained_combat() && primary_foe.disabled(enemy)) ? 1 : 0
		primary_foe.update_contact_time()
		return TRUE
	group_view = view(combat_view(), fighter)
	group_view_origin = fighter.loc
	group_view_time = world.time
	if(npc_pilot && world.time >= next_native_scan)
		next_native_scan = world.time + 0.2 SECONDS
		for(var/mob/living/candidate in group_view)
			if(group_can_see(candidate, group_view) && z121_fight_enemy_awake(candidate) && fighter.should_target(candidate))
				register_foe(candidate)
	visible_threats.Cut()
	var/list/leaders = list()
	var/datum/z121_fight_foe/backup
	var/datum/z121_fight_foe/followup
	var/contested = FALSE
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		var/mob/living/other = entry.body.resolve()
		entry.seen_now = FALSE
		entry.longest = null
		if(entry.retired || !other)
			continue
		var/in_view = group_can_see(other, group_view)
		if(!in_view && entry.learning)
			entry.learning.swing_revision = null
		if(!duel)
			if(other.stat == DEAD)
				foe_died(entry)
				entry.departed()
				continue
			if(!in_view)
				entry.stop_disabled_clock()
			else
				observe_foe_state(entry, other)
				if(!permitted_foe(entry, other))
					player?.z121_fight_watch?.forget_enemy(other)
					// 假死、停战或敌我关系改变后，重新索敌不能继承原先的交战资格。
					entry.engaged = FALSE
					entry.retired = TRUE
					entry.learning = null
					entry.stop_disabled_clock()
					continue
				if(entry == primary_foe)
					entry.engaged = TRUE
		if(!in_view && !entry.selected && !npc_pilot && world.time - entry.seen_at >= 10 SECONDS)
			entry.retired = TRUE
			entry.learning = null
			continue
		if(!duel && (!backup || (entry.selected && !backup.selected) || (entry.selected == backup.selected && entry.seen_at > backup.seen_at)))
			backup = entry
		if(!in_view || (!sustained_combat() && !z121_fight_enemy_awake(other)))
			continue
		if(other.loc != entry.sighting)
			entry.course = (entry.sighting?.z == other.z && get_dist(entry.sighting, other) == 1) ? get_dir(entry.sighting, other) : null
			entry.last_motion = null
		entry.sighting = other.loc
		entry.seen_now = TRUE
		entry.seen_at = world.time
		if(sustained_combat() && entry.disabled(other))
			// 可见且仍可攻击，但不构成夹击或新来招。失能者也能维持十秒搜索的目击时间。
			entry.swing = null
			entry.swing_ends = 0
			entry.exhausted_until = 0
			entry.priority = 1
			entry.reason = "继续处理已交战的失能目标"
			if(!duel)
				entry.priority += max(0, 12 - get_dist(fighter, other))
				if(world.time >= entry.next_followup_at)
					entry.priority += 40
				// 距离近不代表隔着护栏能出手。优先当前手已有攻击线的目标，持续受阻的路线留到下一次重算。
				for(var/datum/intent/intent as anything in fighter.possible_a_intents)
					if(melee_intent(intent, fighter.get_active_held_item()) && (fighter.loc == other.loc || attack_lane_clear(fighter.loc, other.loc, intent, fighter, other)))
						entry.priority += 25
						break
				if(world.time < entry.route_retry_at)
					entry.priority *= 0.1
				if(!followup || entry.priority > followup.priority || (entry.priority == followup.priority && entry == primary_foe))
					followup = entry
			continue
		visible_threats += entry
		if(read_group_threat(entry, other))
			contested = TRUE
	update_group_contact()
	if(duel)
		return TRUE
	// 先收齐所有方向的来招，再评估补步。不能因为施法者排在名单前面就忽略侧翼。
	var/list/shooters = ranged_contacts(group_view)
	for(var/datum/z121_fight_foe/entry as anything in visible_threats)
		var/mob/living/other = entry.body.resolve()
		if(entry.priority < 300 && visible_casts[other] && interrupt_priority(other))
			entry.priority = max(entry.priority, 215)
			entry.reason = "可及时打断施法"
			contested = TRUE
		else if(entry.priority < 200 && priority_shooter(entry, shooters?[other]))
			entry.priority = max(entry.priority, 175)
			entry.reason = "持续远程威胁"
			contested = TRUE
		var/position = 1
		for(var/datum/z121_fight_foe/prior as anything in leaders)
			if(entry.priority > prior.priority)
				break
			position++
		if(position <= 3)
			leaders.Insert(position, entry)
			if(length(leaders) > 3)
				leaders.Cut(4)
	if(group_visible_count || followup)
		last_opposition_at = world.time
	else if(npc_pilot && backup && world.time - last_opposition_at >= 10 SECONDS)
		finish("失去全部敌人视野已达 10 秒，恢复日常行为。")
		return FALSE
	if(!backup)
		if(npc_pilot)
			finish(npc_exit_reason())
			return FALSE
		finish(enemy?.stat == DEAD ? "目标已死亡。" : "敌人已离场或不再敌对。")
		return FALSE
	if(busy || moving || evading || releasing || !z121_fight_enemy_awake(fighter))
		if((length(leaders) || followup) && level_in_flight && !level_in_flight.committed)
			level_in_flight.interrupted = "重新发现敌人"
		return !primary_foe.retired
	var/datum/z121_fight_foe/best
	var/datum/z121_fight_foe/preferred = foe_entry(watch?.focus_target())
	// 主攻不参与普通的加分竞赛。仍保留所有可见敌人的来招观察、紧急排序和失能后续战限制。
	var/ordered = preferred && !preferred.retired && preferred.seen_now && (preferred in visible_threats)
	if(ordered)
		var/datum/z121_fight_foe/urgent = length(leaders) ? leaders[1] : null
		if(urgent && urgent.priority >= 300)
			best = urgent
		else
			best = preferred
			best.reason = "管理员指定主攻"
	// 多人场合只预选当前手可就地发动的即时攻击。切换后仍要通过完整选招、线路和误伤检查。
	else if(followup && !length(leaders))
		best = preferred?.seen_now && !preferred.retired && world.time >= max(preferred.next_followup_at, preferred.route_retry_at) ? preferred : followup
	else if(followup && !contested && world.time >= max(followup.next_followup_at, followup.avoid_contested_until) && !pressed_intent && !special_pending() && !recovering_stamina && !fighter.pulledby && !fighter.pulling && hand_ready() && target_attack_value(followup, TRUE) > 0)
		followup.reason = "清醒威胁未能触及，原地即时追击"
		best = followup
	else if(length(leaders) == 1)
		best = leaders[1]
	else
		for(var/datum/z121_fight_foe/entry as anything in leaders)
			// 回气期间只按眼前威胁排序，不能因为无法兑现的慢招或磨甲方案丢失当前来招记录。
			if(!recovering_stamina)
				entry.priority += target_attack_value(entry)
			if(!best || entry.priority > best.priority || (entry.priority == best.priority && entry == primary_foe))
				best = entry
	if(!best && preferred && !preferred.retired)
		best = preferred
	if(!best && primary_foe.retired)
		best = backup
	if(!best || best == primary_foe)
		return TRUE
	if(ordered && best == preferred && best.priority < 300)
		// 新目标可在下一次合法决策接手，但不能改写尚在结算的战技归属。
		if(special_pending())
			return !primary_foe.retired
	else if(primary_foe.seen_now)
		var/immediate = best.priority >= 300 && best.priority > primary_foe.priority
		if(sustained_combat() && (best == followup || primary_foe.disabled(enemy)))
			// 一旦清醒对手逼近或即时攻击已不成立，不能被换人间隔、蓄力或上轮评分卡住。
			immediate = best != followup || !primary_foe.disabled(enemy) || world.time < primary_foe.next_followup_at
		if(!immediate && (world.time < switch_after || best.priority < primary_foe.priority * 1.2 || pressed_intent || special_pending()))
			return TRUE
	change_focus(best)
	return !QDELETED(src) && !primary_foe.retired

// 只在原有名单内排序。能安全走近才转火，绝不因远程加分跨过 300 分的紧急切换门槛。
/datum/z121_ai_fight/proc/priority_shooter(datum/z121_fight_foe/candidate, datum/z121_ranged_contact/contact)
	if(isnull(contact?.repeated_until) || world.time >= contact.repeated_until || recovering_stamina || fighter.pulledby || warned_turfs[fighter.loc])
		return FALSE
	var/turf/origin = fighter.loc
	for(var/datum/z121_fight_foe/other as anything in visible_threats)
		if(other.covers(src, origin, TRUE))
			return FALSE
	if(candidate.covers(src, origin) && get_dist(origin, candidate.sighting) == 1)
		return TRUE
	if(!can_walk_for_combat() || !can_spend_stamina(0, defense_reserve(0)) || is_searching())
		return FALSE
	// 逐拍复核朝射手缩短距离的安全入口。无法脱离近身缠斗时先处理近敌。
	for(var/direction in GLOB.cardinals)
		if(!(direction & get_dir(origin, candidate.sighting)))
			continue
		var/turf/step = get_step(origin, direction)
		if(!clear_chase_step(origin, step, group_view) || !safe_chase_surface(step) || steps_into_swing(origin, step) || group_exposure(step) >= 12)
			continue
		var/unsafe = FALSE
		for(var/datum/z121_fight_foe/other as anything in visible_threats)
			if(other != candidate && other.covers(src, step))
				unsafe = TRUE
				break
		if(!unsafe)
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/npc_exit_reason()
	if(primary_foe.observed_state == "假死停手")
		return "敌人呈现死亡表象，停止交战。"
	if(!primary_foe.death_recorded)
		return "敌人已离场或不再敌对。"
	for(var/key in opponents)
		var/datum/z121_fight_foe/entry = opponents[key]
		if(entry.engaged && !entry.death_recorded)
			return "敌人已离场或不再敌对。"
	return "已交战的敌人均已死亡。"

/datum/z121_ai_fight/proc/special_pending()
	if(!started_special || started_special.cancelled || started_special.howner != fighter)
		return FALSE
	if(cast_pending && started_special.is_doing)
		return TRUE
	for(var/offset in started_special.affected_turfs)
		var/datum/z121_fight_wave/wave = started_special.z121_recap_waves?[offset]
		if(!length(started_special.affected_turfs[offset]))
			continue
		if(!wave && !started_special.z121_recap_waves?[0])
			continue
		if(!wave || (!wave.resolved && !wave.cancelled))
			return TRUE
		for(var/datum/weakref/ref as anything in wave.pending_victims)
			if(ref.resolve())
				return TRUE
	return FALSE

/datum/z121_ai_fight/proc/read_group_threat(datum/z121_fight_foe/entry, mob/living/other)
	entry.reach = 1
	if(isanimal(other))
		entry.longest = entry.swing?.resolve()
		entry.reach = max(1, entry.longest?.reach)
	if(ishuman(other))
		for(var/hand in 1 to 2)
			var/obj/item/weapon = other.get_item_for_held_index(hand)
			if(!weapon || weapon.obj_broken || !weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, other)))
				continue
			var/list/options = hand == other.active_hand_index ? other.possible_a_intents : other.possible_offhand_intents
			for(var/datum/intent/intent as anything in options)
				if(intent.reach > entry.reach && melee_intent(intent, weapon) && (intent.allow_offhand || (!other.get_item_for_held_index(3 - hand) && other.get_num_arms(FALSE) >= 2)))
					entry.reach = intent.reach
					entry.longest = intent
	var/distance = get_dist(fighter, entry.sighting)
	var/immediate_threat = TRUE
	if(fighter.pulledby == other)
		entry.priority = 600
		entry.reason = "抓握者"
	else if(entry.live_swing() && entry.covers(src, fighter.loc, TRUE))
		entry.priority = 400 - (entry.swing_ends - world.time)
		entry.reason = "挥击即将命中"
	else if(entry.covers(src, fighter.loc))
		entry.priority = 105 + (distance == 1 ? 20 : 0)
		entry.reason = "近身威胁"
	else
		immediate_threat = FALSE
		entry.priority = max(5, 78 - distance * 10)
		entry.reason = "距离与攻击线"
	if(!isnull(entry.last_swing) && world.time < entry.last_swing + 1 SECONDS)
		entry.priority += 16
	if(pursuit_marker(/datum/status_effect/debuff/exposed, other) || pursuit_marker(/datum/status_effect/debuff/vulnerable, other) || pursuit_marker(STATUS_EFFECT_IMMOBILIZED, other) || entry.exhausted_until > world.time || (entry == primary_foe && pursuit_time_left()))
		entry.priority += distance <= 2 ? 40 : 10
		if(entry.priority < 300)
			entry.reason = "可见破绽"
	return immediate_threat

/datum/z121_fight_foe/proc/live_swing()
	if(!seen_now || swing_ends <= world.time || !swing)
		return
	var/mob/living/other = body.resolve()
	var/datum/intent/current = swing.resolve()
	if(isanimal(other))
		var/mob/living/simple_animal/beast = other
		return beast.swinging ? current : null
	if(other && current && other.used_intent == current && other.is_swinging())
		return current

/datum/z121_fight_foe/proc/covers(datum/z121_ai_fight/session, turf/tile, committed = FALSE)
	var/mob/living/other = body.resolve()
	if(session.uses_pawn_vision() && !session.group_can_see(other, session.turn_view()))
		return FALSE
	if(!other || !seen_now || !tile || sighting != other.loc || tile.z != sighting.z)
		return FALSE
	var/datum/intent/strike = committed ? live_swing() : longest
	if(strike)
		return session.attack_lane_clear(sighting, tile, strike, other, session.fighter)
	return !committed && get_dist(sighting, tile) == 1 && sighting.Adjacent(tile, session.fighter, other)

// 横向比较只读。不能临时改写 enemy，否则嵌套回执会被算给正在试算的对手。
/datum/z121_ai_fight/proc/target_attack_value(datum/z121_fight_foe/entry, immediate = FALSE)
	var/mob/living/other = entry.body.resolve()
	if(!other || !entry.seen_now)
		return 0
	var/best = 0
	var/reserve = !primary_foe.seen_now ? fighter.max_stamina * 0.5 : defense_reserve(0)
	var/list/ratings = list()
	for(var/hand in 1 to 2)
		if(!fighter.has_hand_for_held_index(hand) || fighter.check_arm_grabbed(hand))
			continue
		var/obj/item/weapon = fighter.get_item_for_held_index(hand)
		var/swapping = hand != fighter.active_hand_index
		if(weapon?.obj_broken || (swapping && (!weapon || immediate)))
			continue
		var/list/options = swapping ? fighter.possible_offhand_intents : fighter.possible_a_intents
		var/wait = max(0, counter_hand_ready_at(hand) - world.time)
		for(var/datum/intent/intent as anything in options)
			if(!usable_attack_intent(intent, weapon, swapping, check_cleave = FALSE, opponent = other) || !((immediate && fighter.loc == entry.sighting) || attack_lane_clear(fighter.loc, entry.sighting, intent, fighter, other)))
				continue
			var/delay = attack_windup(intent)
			if(immediate && (wait || delay))
				continue
			if(immediate && intent.cleave && !cleave_safe(intent.cleave, other, intent.cleave.get_cleave_turfs(fighter, entry.sighting), preview = TRUE))
				continue
			var/cost = next_attack_cost(intent, weapon, swapping, delay = delay)
			if(!can_spend_stamina(cost, reserve))
				continue
			var/power = strike_power(intent)
			var/kind = weapon ? intent.item_d_type : "blunt"
			if(ishuman(other) && kind)
				var/mob/living/carbon/human/person = other
				if(isnull(ratings[kind]))
					var/least = INFINITY
					var/list/regions = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
					if(immediate && entry.disabled(other))
						regions += list(BODY_ZONE_PRECISE_NECK, BODY_ZONE_PRECISE_SKULL)
					for(var/zone in regions)
						if(person.get_bodypart(zone))
							least = min(least, armor_rating(person, zone, kind))
					ratings[kind] = least
				if(ratings[kind] > intent.penfactor)
					if(immediate)
						continue
					power *= 0.35
			var/recovery = max(0, estimate_attack_clickcd(intent.clickcd) - delay)
			var/value = attack_timing_value(power, delay + wait, recovery, 0) * attack_stamina_weight(cost, reserve)
			best = max(best, value)
	return min(45, best * 2)

// 主攻目标失能后不会占用威胁名额，仍须防范唯一清醒的侧方来招。
/datum/z121_ai_fight/proc/has_secondary_threat()
	return group_visible_count > 1 || (sustained_combat() && length(visible_threats) == 1 && visible_threats[1] != primary_foe)

// 多名敌人的威胁独立计入普通走位和收招，只有正在出招或确有夹击才按紧急脱困处理。
/datum/z121_ai_fight/proc/group_risk(delay)
	if(!delay || !has_secondary_threat())
		return 1
	var/risk = 0
	for(var/datum/z121_fight_foe/entry as anything in visible_threats)
		if(entry == primary_foe)
			continue
		if(entry.covers(src, fighter.loc))
			risk += entry.live_swing() ? 0.55 : min(0.3, delay / (3 SECONDS))
		else if(get_dist(fighter, entry.sighting) == entry.reach + 1)
			risk += min(0.15, delay / (6 SECONDS))
	return max(0.45, 1 - risk)

/datum/z121_ai_fight/proc/group_exposure(turf/tile, list/result)
	if(!has_secondary_threat() || !tile)
		return 0
	var/reach_count = 0
	var/hits = 0
	var/risk = 0
	var/list/bearings = list()
	var/flanked = FALSE
	var/facing = get_dir(tile, primary_foe.sighting)
	for(var/datum/z121_fight_foe/entry as anything in visible_threats)
		var/direction = get_dir(tile, entry.sighting)
		if(entry.covers(src, tile))
			reach_count++
			// 相隔至少 135 度才算夹击。正前方的左右两个斜格仍是同一侧。
			if((turn(direction, 180) in bearings) || (turn(direction, 135) in bearings) || (turn(direction, -135) in bearings))
				flanked = TRUE
			bearings |= direction
			if(entry != primary_foe && (direction & turn(facing, 180)))
				risk += 12
		if(entry.covers(src, tile, TRUE))
			hits++
			risk += 45 + max(0, 10 - (entry.swing_ends - world.time))
	if(result)
		result["count"] = reach_count
		result["flanked"] = flanked
		result["swings"] = hits
	return risk + max(0, reach_count - 1) * 20 + (flanked ? 24 : 0)

/datum/z121_ai_fight/proc/handle_flank(reserve, datum/intent/main_swing, guarding = FALSE)
	if(dummy_level || !has_secondary_threat() || fighter.pulledby || fighter.pulling || !(fighter.mobility_flags & MOBILITY_STAND))
		return FALSE
	var/turf/origin = fighter.loc
	var/list/current = list()
	var/risk = group_exposure(origin, current)
	var/urgent = current["swings"] || current["flanked"]
	if(guarding && !urgent)
		return FALSE
	var/datum/intent/incoming
	var/soonest = INFINITY
	for(var/datum/z121_fight_foe/entry as anything in visible_threats)
		if(entry != primary_foe && entry.swing_ends < soonest && entry.covers(src, origin, TRUE))
			soonest = entry.swing_ends
			incoming = entry.live_swing()
	if(incoming && ((!main_swing && !guarding) || !incoming.parriable_intent))
		update_defense(incoming, reserve)
	if(!risk || world.time < max(movement_ready_at(), special_recovery_until) || !can_walk_for_combat())
		return FALSE
	if(!urgent && (recovering_stamina || pressed_intent || hand_ready() || world.time < next_footwork))
		return FALSE
	var/our_reach = exchange_reach()
	var/turf/best
	var/best_score = risk
	var/list/impacts = possible_weapon_impacts()
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(origin, direction)
		if(!safe_footwork_step(origin, tile) || !can_step(tile))
			continue
		var/list/proposal = list()
		var/cost = group_exposure(tile, proposal)
		if(enters_charge_lane(origin, tile))
			if(!urgent)
				continue
			// 真实挥击的危险仍高于可能发生的冲撞，有其他出口时优先侧让。
			cost += 30
		if(proposal["swings"] > current["swings"] || (proposal["swings"] == current["swings"] && proposal["count"] >= current["count"] && (!current["flanked"] || proposal["flanked"])))
			continue
		if(!recovering_stamina && get_dist(tile, enemy) > our_reach)
			if(!urgent || get_dist(tile, enemy) > our_reach + 1)
				continue
			cost += 15
		cost += strafe_exposure(tile, impacts, evasion_step_interval(origin, direction))
		var/exits = 0
		for(var/exit_dir in GLOB.cardinals)
			var/turf/exit = get_step(tile, exit_dir)
			if(exit != origin && safe_footwork_step(tile, exit))
				exits++
		if(!exits)
			cost += 14
		if(cost < best_score)
			best = tile
			best_score = cost
	if(!best)
		return guarding
	if(pressed_intent && (pressed_intent.movement_interrupt || !attack_lane_clear(best, enemy.loc, pressed_intent)))
		cancel_press()
	if(!move_one(best, purpose = urgent ? "脱离夹击" : "侧移减少来招", urgent = urgent))
		return guarding || QDELETED(src)
	if(!QDELETED(src))
		group_moves++
		next_footwork = world.time + SSfastprocess.wait
	return TRUE

// 每层帷幕只触发一次。共用一份弱引用，避免多个点化单位对同一次死亡分别补刀。
/datum/status_effect/buff/necra_death_curtain
	var/datum/weakref/z121_struck_by

/datum/z121_ai_fight
	var/datum/intent/curtain_strike
	var/curtain_hand
	var/curtain_item_entered = FALSE
	var/curtain_decap_seen = FALSE

// 一次决策，只允许当前手能立刻发动的普通单体招。失去机会不挂计时器、不拦正常清场。
/datum/z121_ai_fight/proc/try_curtain_strike()
	var/reason
	if(busy || releasing || attack_unresolved() || last_combat_turn_at == world.time || !hand_ready() || world.time < special_recovery_until)
		reason = "当前动作或冷却未结束"
	else if(!curtain_scene_safe())
		reason = "失去目击或现场不安全"
	else
		var/obj/item/rogueweapon/weapon = fighter.get_active_held_item()
		if(istype(weapon) && !dual_finisher_due(weapon, FALSE))
			for(var/datum/intent/option as anything in fighter.possible_a_intents)
				if(!curtain_can_cut(option, weapon))
					continue
				if(!can_spend_stamina(attack_cost(option, weapon, /datum/rmb_intent/feint), defense_reserve(0)))
					continue
				curtain_strike = option
				if(option == fighter.a_intent || option.blade_class == BCLASS_CHOP)
					break
		if(!curtain_strike)
			reason = "无可立即断头的单体招式"
	if(reason)
		primary_foe.clear_curtain_window()
		finisher_event("帷幕补斩跳过", reason)
		return FALSE
	busy = TRUE
	curtain_hand = fighter.active_hand_index
	turn_control_revision = control_revision
	cancel_extra_turn()
	INVOKE_ASYNC(src, PROC_REF(run_curtain_strike))
	return TRUE

/datum/z121_ai_fight/proc/curtain_scene_safe()
	if(!pilot_can_act() || !has_control(require_awake = FALSE) || duel || changing_focus || is_searching() || !primary_foe?.retired)
		return FALSE
	if(isnull(primary_foe.curtain_death_at) || control_revision != primary_foe.curtain_revision || primary_foe.body.resolve() != enemy || QDELETED(enemy))
		return FALSE
	if(enemy.stat != DEAD || enemy.timeofdeath != primary_foe.curtain_death_at || enemy.loc != primary_foe.curtain_tile || fighter.loc != primary_foe.curtain_origin)
		return FALSE
	var/datum/status_effect/buff/necra_death_curtain/veil = primary_foe.seen_curtain?.resolve()
	// 与 necra_death_curtain 的五秒复活时限对应。保留一拍余量，不在复活回调同拍提交。
	if(!veil?.triggered || veil.owner != enemy || enemy.has_status_effect(/datum/status_effect/buff/necra_death_curtain) != veil || world.time + world.tick_lag >= enemy.timeofdeath + 5 SECONDS)
		return FALSE
	if(veil.z121_struck_by && (!releasing || veil.z121_struck_by.resolve() != src))
		return FALSE
	if(opponent_count() || length(player?.z121_fight_watch?.enemies) || (npc_pilot && !npc_still_hostile(enemy)))
		return FALSE
	if(fighter.stat != CONSCIOUS || !fighter.cmode || knockout_pending() || own_condition?.defeat_reason(fighter) || fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		return FALSE
	if(moving || evading || level_in_flight || level_landing_timer || weapon_switch || special_pending() || recovering_stamina || recovering_from_clash())
		return FALSE
	if(fighter.buckled || fighter.pulling || fighter.pulledby || fighter.resting || !(fighter.mobility_flags & MOBILITY_STAND) || enemy.buckled || enemy.pulledby)
		return FALSE
	if(fighter.doing || fighter.in_throw_mode || fighter.z121_dash || fighter.channeling_spell || fighter.click_intercept || player?.click_intercept || fighter.dualwield_processing)
		return FALSE
	if(!fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) || fighter.check_arm_grabbed(fighter.active_hand_index))
		return FALSE
	if(HAS_TRAIT(fighter, TRAIT_PACIFISM) || HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS) || HAS_TRAIT(fighter, TRAIT_GNARLYDIGITS) || HAS_TRAIT(fighter, TRAIT_WEAPONLESS))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) || enemy.has_status_effect(/datum/status_effect/buff/clash) || warned_turfs[fighter.loc] || fire_at_step(fighter.loc) || other_trap_on(fighter.loc))
		return FALSE
	var/list/visible = view(combat_view(), fighter)
	if(!can_observe_enemy(visible))
		return FALSE
	for(var/mob/living/other in visible)
		if(other == enemy || !group_can_see(other, visible))
			continue
		if(get_dist(fighter, other) <= 1 || get_dist(enemy, other) <= 1)
			return FALSE
		if(z121_fight_enemy_awake(other) && (other.cmode || other.is_swinging() || (npc_pilot && fighter.should_target(other))))
			return FALSE
	return TRUE

// 死后仅作否决检查，不用隐藏伤值给活人评分，不试掷判定或调用会消耗保护的 try_resist_critical。
/datum/z121_ai_fight/proc/curtain_can_cut(datum/intent/option, obj/item/rogueweapon/weapon)
	if(spell_direct_protected(enemy))
		return FALSE
	if(QDELETED(option) || !istype(weapon) || QDELETED(weapon) || weapon.obj_broken || weapon.damtype != BRUTE)
		return FALSE
	if(option.cleave || attack_windup(option) || option.item_d_type != "slash" || istype(option, /datum/intent/effect) || !usable_attack_intent(option, weapon))
		return FALSE
	if(!species_can_cut(weapon, option.blade_class, strike_power(option, /datum/rmb_intent/feint)) || range_penalty(option, get_dist(fighter, enemy)))
		return FALSE
	if(!posture_allows_zone(BODY_ZONE_PRECISE_NECK, weapon) || (fighter.loc != enemy.loc && !attack_lane_clear(fighter.loc, enemy.loc, option)))
		return FALSE
	var/mob/living/carbon/human/body = enemy
	var/obj/item/bodypart/head/head = primary_foe.curtain_head?.resolve()
	if(!head || head.owner != body || body.get_bodypart(BODY_ZONE_HEAD) != head || !head.max_damage || !head.can_dismember(weapon))
		return FALSE
	if(head.rotted || head.skeletonized || head.brainkill || body.has_foreign_brain() || istype(head, /obj/item/bodypart/head/dullahan) || body.z121_dummy_safety || body.physiology.damage_resistance >= 100)
		return FALSE
	if((body.status_flags & GODMODE) || (body.mobility_flags & MOBILITY_STAND) || HAS_TRAIT(body, TRAIT_NODISMEMBER) || HAS_TRAIT(body, TRAIT_CRITICAL_RESISTANCE))
		return FALSE
	if(head.two_stage_death && body.client && !weapon.vorpal && !head.grievously_wounded)
		return FALSE
	if(body.z121_has_spatial_barrier() || body.has_status_effect(/datum/status_effect/buff/harmless_dismemberment) || istype(body, /mob/living/carbon/human/species/human/northern/deranged_knight))
		return FALSE
	if(armor_rating(body, BODY_ZONE_PRECISE_NECK, option.item_d_type) > option.penfactor)
		return FALSE
	// 下方原生概率查询依赖当前 used_intent。预先排除 get_complex_damage 会随机提示的力量不足、钝刃分支。
	if(weapon.minstr > fighter.STASTR * (weapon.wielded ? 2 : 1) || (weapon.max_blade_int && weapon.blade_int < weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD))
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/curtain_strike_ready(atom/target)
	if(target != enemy || !curtain_scene_safe() || QDELETED(curtain_strike) || pressed_intent != curtain_strike)
		return FALSE
	if(fighter.active_hand_index != curtain_hand || fighter.a_intent != curtain_strike || fighter.used_intent != curtain_strike || fighter.zone_selected != BODY_ZONE_PRECISE_NECK)
		return FALSE
	// 民兵等原生 NPC 没有右键姿态，沿用自身普通左击，不给它们添加姿态。
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/feint) && !(npc_pilot && !fighter.rmb_intent && !length(fighter.possible_rmb_intents)))
		return FALSE
	var/obj/item/rogueweapon/weapon = fighter.get_active_held_item()
	if(!curtain_can_cut(curtain_strike, weapon))
		return FALSE
	// ClickOn 与 attackby 已经支付冷却，后续回执不能再拿支付前的手位、耐力预算阻拦本次攻击。
	if(!releasing && (!hand_ready() || dual_finisher_due(weapon, FALSE)))
		return FALSE
	return weapon.get_dismemberment_chance(primary_foe.curtain_head.resolve(), fighter, BODY_ZONE_PRECISE_NECK) > 0

// 单次 ClickOn 中也只放行一次武器入口，阻止连击或重入。触及和结算回执只复核这次入口。
/datum/z121_ai_fight/proc/admit_curtain_item(atom/target)
	if(curtain_item_entered || !curtain_strike_ready(target))
		return FALSE
	curtain_item_entered = TRUE
	return TRUE

/datum/z121_ai_fight/proc/run_curtain_strike()
	if(QDELETED(src) || !curtain_strike || !busy || releasing)
		return
	world.PushUsr(fighter, CALLBACK(src, PROC_REF(release_curtain_strike)))
	if(QDELETED(src))
		return
	primary_foe.clear_curtain_window()
	curtain_strike = null
	curtain_hand = null
	busy = FALSE
	if(!opponent_count() && !length(player?.z121_fight_watch?.enemies))
		finish(npc_pilot ? npc_exit_reason() : "目标已死亡。")

/datum/z121_ai_fight/proc/release_curtain_strike()
	if(QDELETED(src) || !curtain_strike || !busy || releasing || usr != fighter)
		return
	var/mode = npc_pilot && !fighter.rmb_intent && !length(fighter.possible_rmb_intents) ? null : /datum/rmb_intent/feint
	if(!curtain_scene_safe() || !apply_attack_intent(list("index" = fighter.possible_a_intents.Find(curtain_strike), "intent" = curtain_strike)) || !apply_attack_mode(mode))
		finisher_event("帷幕补斩跳过", "操作条件变化")
		return
	aim_at_zone(BODY_ZONE_PRECISE_NECK)
	pressed_intent = curtain_strike
	// can_afford_attack 可能触发回气和走跑切换，只能在提交阶段调用，不能从物品攻击信号调用。
	if(!curtain_strike_ready(enemy) || !can_afford_attack() || !fighter.CanReach(enemy, curtain_strike.masteritem))
		pressed_intent = null
		finisher_event("帷幕补斩跳过", "原生断头条件或触及检查未通过")
		return
	press_attack(enemy)
	if(QDELETED(src))
		return
	if(fighter.atkswinging != LEFT_CLICK || !curtain_strike_ready(enemy) || !can_afford_attack())
		cancel_press()
		finisher_event("帷幕补斩跳过", "按键失败或条件变化")
		return
	var/datum/status_effect/buff/necra_death_curtain/veil = primary_foe.seen_curtain.resolve()
	veil.z121_struck_by = WEAKREF(src)
	finisher_event("帷幕补斩尝试", "确认死亡后原地单体斩颈")
	swing_interrupted = FALSE
	releasing = TRUE
	curtain_item_entered = FALSE
	curtain_decap_seen = FALSE
	RegisterSignal(enemy, COMSIG_MOB_DECAPPED, PROC_REF(curtain_decap_signal))
	watch_attack_entry()
	fighter.ClickOn(enemy, "left=1")
	if(QDELETED(src))
		return
	if(!QDELETED(enemy))
		UnregisterSignal(enemy, COMSIG_MOB_DECAPPED)
	unwatch_attack_entry()
	if(curtain_decap_seen && !QDELETED(enemy) && !enemy.get_bodypart(BODY_ZONE_HEAD))
		finisher_event("帷幕补斩断头", "补斩结算后确认头部已脱离")
	finish_attack_outcome()
	releasing = FALSE
	cancel_press()

// 这个信号也在第一阶段颈伤前发出。必须在 ClickOn 返回后再确认原身体确已失头。
/datum/z121_ai_fight/proc/curtain_decap_signal(mob/living/body)
	SIGNAL_HANDLER
	if(!releasing || swing_interrupted || usr != fighter || body != enemy || strike_control_revision != control_revision || !length(recent_attack_intents))
		return
	var/datum/z121_melee_attempt/attempt = recent_attack_intents[length(recent_attack_intents)]
	if(fighter.used_intent == curtain_strike && attempt.recorded_enemy == primary_foe.body && attempt.weapon_ref?.resolve() == curtain_strike.masteritem && attempt.zone == BODY_ZONE_PRECISE_NECK)
		curtain_decap_seen = TRUE
