// 粗选只使用同层、视野内的人。每轮只为威胁最高的三人比较双手可用招式。
/datum/z121_ai_fight/proc/update_opponents()
	if(finishing || changing_focus || QDELETED(src) || QDELETED(fighter) || !primary_foe)
		return FALSE
	if(!has_control(require_awake = FALSE))
		finish("当前身体或控制权已失效。")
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

/datum/z121_ai_fight/proc/escape_strike_severity(datum/intent/strike)
	return (!strike?.parriable_intent || strike.cleave || strike.masteritem?.wbalance == WBALANCE_HEAVY || strike.clickcd >= CLICK_CD_HEAVY) ? 2 : 1

/datum/z121_ai_fight/proc/group_exposure(turf/tile, list/result)
	if(!has_secondary_threat() || !tile)
		return 0
	var/reach_count = 0
	var/hits = 0
	var/first_hit = INFINITY
	var/severity = 0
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
				first_hit = min(first_hit, entry.swing_ends)
				severity += escape_strike_severity(entry.live_swing())
	if(result)
		result["count"] = reach_count
		result["flanked"] = flanked
		result["swings"] = hits
		result["first_hit"] = first_hit
		result["severity"] = severity
	return risk + max(0, reach_count - 1) * 20 + (flanked ? 24 : 0)

// 紧急撤离允许穿过暂时仍受威胁的地格。未知地形不向外展开，记忆格只作相邻终点。
/datum/z121_ai_fight/proc/urgent_walk_edge(turf/from, turf/tile, list/visible)
	if(!tile || is_blind(fighter))
		return FALSE
	var/seen = chase_tile_visible(tile, visible)
	if(!seen && !(uses_pawn_vision() ? pawn_memory_edge(from, tile) : rest_memory_edge(from, tile)))
		return FALSE
	if(!safe_footwork_step(from, tile, urgent = TRUE) || (recovering_stamina && !rest_walk_edge(from, tile)))
		return FALSE
	return seen ? !(locate(/mob/living) in tile) : (!tile.z121_automatic_transfer() && from.z121_walk_edge(fighter, tile))

// g 是该格下次可以移动的时刻。尚在攻击线内的中间格，必须能在命中前再迈一步。
// 主目标定向挥击必须实际断线。夹击没有全身而退的出口时，可先减少已经挥出的重击。
/datum/z121_ai_fight/proc/melee_escape_step(start_at, deadline, datum/intent/strike, list/current, risk)
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/list/contacts = ranged_contacts(visible)
	var/shots = ranged_exposure(origin, contacts, visible)
	var/list/impacts = possible_weapon_impacts()
	var/datum/path_minheap/frontier = new
	var/datum/PathNode/z121_evasion/start = new(origin, null, start_at, 0, 0)
	frontier.Insert(start)
	var/list/earliest = list()
	earliest[origin] = start_at
	var/list/first_cost = list()
	var/turf/best
	var/datum/PathNode/best_parent
	var/turf/best_exit
	var/best_cost = INFINITY
	var/max_severity = INFINITY
	if(!strike)
		best_cost = risk + current["severity"] * 80 + current["count"] * 12
	else if(has_secondary_threat())
		// 无法完全避开时，不能为躲轻击而接下另一人的重击。
		current = list()
		risk = group_exposure(origin, current)
		max_severity = max(escape_strike_severity(strike), current["severity"])
		best_cost = max(45, risk) + max_severity * 80 + current["count"] * 12
	var/clear_at = INFINITY
	while(length(frontier.L))
		var/datum/PathNode/z121_evasion/node = frontier.Pop()
		if(node.g > min(deadline, clear_at))
			break
		if(node.g != earliest[node.source])
			continue
		if(!retreat_search_available(TRUE))
			break
		for(var/direction in GLOB.cardinals)
			var/turf/tile = get_step(node.source, direction)
			if(!tile || (!isnull(earliest[tile]) && earliest[tile] <= node.g) || !urgent_walk_edge(node.source, tile, visible))
				continue
			var/turf/first = node.first_step || tile
			var/ready = node.g + angle_interval(node.source, tile)
			var/list/proposal = list()
			var/cost = group_exposure(tile, proposal)
			var/seen = chase_tile_visible(tile, visible)
			if(!node.first_step)
				first_cost[first] = (enters_charge_lane(origin, first, visible) ? 30 : 0) + (first == last_footwork_origin ? 3 : 0)
				if(leaves_spell_cover(first, visible))
					first_cost[first] += 80
			var/escaped
			if(strike)
				escaped = proposal["severity"] <= max_severity && !attack_lane_clear(enemy.loc, tile, strike, enemy, fighter)
			else
				var/reduced = proposal["count"] < current["count"] || (current["flanked"] && !proposal["flanked"])
				escaped = proposal["severity"] < current["severity"] || (proposal["severity"] == current["severity"] && reduced)
			if(escaped)
				cost += first_cost[first] + proposal["severity"] * 80 + proposal["count"] * 12 + phalanx_front[tile]
				cost += max(0, ranged_exposure(tile, contacts, visible) - shots) * 16
				cost += strafe_exposure(tile, impacts, ready - world.time) + node.nodes_traversed
				if(!recovering_stamina && fighter.a_intent && !attack_lane_clear(tile, enemy.loc, fighter.a_intent))
					cost += 6
				if(cost < best_cost)
					best = first
					best_parent = node
					best_exit = tile
					best_cost = cost
					if(!proposal["swings"] && !proposal["count"] && cost < 12)
						clear_at = node.g
			if(!seen || ready > min(deadline, clear_at) || (!isnull(earliest[tile]) && earliest[tile] <= ready))
				continue
			if(proposal["swings"] && ready + world.tick_lag > proposal["first_hit"])
				continue
			earliest[tile] = ready
			var/datum/PathNode/z121_evasion/next = new(tile, node, ready, 0, node.nodes_traversed + 1)
			next.first_step = first
			frontier.Insert(next)
	// 立即能脱险的落点优先。已有退路不会比新方案更慢时，避免为了重新看见终点而折返。
	if(recovering_stamina && strike && !has_secondary_threat() && (!best || best_parent.prevNode))
		var/turf/next_exit = continue_melee_exit(start_at, best ? min(best_parent.g, deadline) : deadline, strike)
		if(next_exit)
			return next_exit
	remember_melee_exit(best, best_parent, best_exit)
	return best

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
	if(urgent && uses_full_rest_tactics())
		var/deadline = current["swings"] ? current["first_hit"] - world.tick_lag : INFINITY
		var/turf/step = melee_escape_step(world.time, deadline, null, current, risk)
		if(!step)
			return guarding && !recovering_stamina
		var/turf/target = enemy.loc
		var/revision = vision_revision
		if(pressed_intent && (pressed_intent.movement_interrupt || !attack_lane_clear(step, target, pressed_intent)))
			cancel_press()
		if(QDELETED(src) || !switch_to_walk() || !validate() || is_searching() || vision_revision != revision || fighter.loc != origin || enemy.loc != target || evading || warned_turfs[origin] || world.time > deadline)
			return TRUE
		if(!urgent_walk_edge(origin, step, turn_view()) || !move_one(step, purpose = "脱离夹击", urgent = TRUE))
			return guarding || step_consumed_turn(origin)
		if(!QDELETED(src) && fighter.loc == step)
			group_moves++
			next_footwork = world.time + SSfastprocess.wait
			move_requested = TRUE
		return TRUE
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
		// 持架时四个正交方向都不能立即减压，仍让回气步法检查斜向和多步出口。
		return guarding && !(recovering_stamina && uses_full_rest_tactics())
	if(pressed_intent && (pressed_intent.movement_interrupt || !attack_lane_clear(best, enemy.loc, pressed_intent)))
		cancel_press()
	if(!move_one(best, purpose = urgent ? "脱离夹击" : "侧移减少来招", urgent = urgent))
		return guarding || QDELETED(src)
	if(!QDELETED(src))
		group_moves++
		next_footwork = world.time + SSfastprocess.wait
	return TRUE
