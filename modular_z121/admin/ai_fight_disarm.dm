#include "ai_fight_equipment_memory.dm"

/datum/z121_ai_fight/proc/usable_melee_index(hand)
	var/obj/item/weapon = fighter.get_item_for_held_index(hand)
	if(weapon?.obj_broken || !fighter.has_hand_for_held_index(hand, !!weapon) || fighter.check_arm_grabbed(hand))
		return 0
	if(hand == fighter.active_hand_index)
		return intent_index(fighter.possible_a_intents, weapon, fighter.a_intent)
	return intent_index(fighter.possible_offhand_intents, weapon, fighter.o_intent)

// 原生 swap_hand 会打断挥击或触发破架，临时切盾、追加击期间也不能抢回活动手。
/datum/z121_ai_fight/proc/prefer_other_hand(obj/item/active, index)
	if(active?.wielded || weapon_before_shield || offhand_reply_active || pressed_intent || releasing || fighter.z121_attack_held() || fighter.atkreleasing || fighter.dualwield_processing || fighter.doing || fighter.is_swinging() || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return FALSE
	var/other = fighter.get_inactive_hand_index()
	var/obj/item/backup = fighter.get_inactive_held_item()
	if(!usable_melee_index(other))
		return FALSE
	if(!index)
		return !istype(backup, /obj/item/rogueweapon/shield) || !prepared_guard
	if(!active)
		return backup || (!fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) && fighter.has_hand_for_held_index(other, TRUE))
	if(!istype(active, /obj/item/rogueweapon/shield) || !backup || backup.wielded || istype(backup, /obj/item/rogueweapon/shield))
		return FALSE
	for(var/datum/intent/candidate as anything in fighter.possible_offhand_intents)
		if(usable_attack_intent(candidate, backup, TRUE, FALSE))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/free_pickup_hand(hand)
	return !fighter.get_item_for_held_index(hand) && fighter.has_hand_for_held_index(hand, TRUE) && !fighter.check_arm_grabbed(hand)

/datum/z121_weapon_drop
	var/turf/attempt_origin
	var/turf/attempt_tile
	var/attempt_hand
	var/attempt_error
	var/turf/previous_step
	var/turf/step_goal
	var/route_steps = 0
	var/approach_after = 0

// 脱险后须从实际落点重新找到完整短路。保留上次可见的装备位置，普通追击或换角不刷新步数。
/datum/z121_weapon_drop/proc/interrupt_route(reason)
	if(!route_steps)
		return
	route_steps = 0
	previous_step = null
	detail["路线中断次数"]++
	detail["最近中断原因"] = reason

/datum/z121_ai_fight/proc/interrupt_pickup_routes(reason)
	for(var/datum/z121_weapon_drop/loss as anything in weapon_losses)
		loss.interrupt_route(reason)

/datum/z121_ai_fight/proc/weapon_pickup_hand(obj/item/weapon, preferred, check_cooldown = TRUE, plan_ungrip = FALSE)
	var/obj/item/active = fighter.get_active_held_item()
	if(active?.wielded && (!plan_ungrip || !can_free_grip_for_pickup(active)))
		return
	for(var/hand in list(preferred, 3 - preferred))
		if(!free_pickup_hand(hand) || (check_cooldown && counter_hand_ready_at(hand) > world.time))
			continue
		if(!weapon.twohands_required || (free_pickup_hand(3 - hand) && fighter.get_num_arms() >= 2))
			return hand

// 有盾仍需要恢复主攻武器。另一手的可用短兵可以立即顶替脱手的原主手。
/datum/z121_ai_fight/proc/needs_first_weapon()
	for(var/hand in 1 to 2)
		var/obj/item/weapon = fighter.get_item_for_held_index(hand)
		if(weapon && !istype(weapon, /obj/item/rogueweapon/shield) && usable_melee_index(hand))
			return FALSE
	return TRUE

// 不用攻击资格 validate()。转身取物、搜索和回气时均按自身控制权与实际可见的装备复核。
/datum/z121_ai_fight/proc/pickup_blocker(pressing = FALSE)
	if(!has_control() || !fighter.cmode)
		return "暂不可操作"
	if(fighter.resting || fighter.lying || !(fighter.mobility_flags & MOBILITY_STAND) || !(fighter.mobility_flags & MOBILITY_PICKUP) || fighter.pulledby || fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		return "倒地或受控"
	if(!pressing && (pressed_intent || fighter.z121_attack_held() || is_charging()))
		return "暂不可操作"
	if(releasing || fighter.atkreleasing || fighter.is_swinging() || fighter.dualwield_processing || weapon_before_shield || offhand_reply_active || fighter.pulling || fighter.doing || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return "暂不可操作"
	if(evading || moving || warned_turfs[fighter.loc] || other_trap_on(fighter.loc) || burning_tiles[fighter.loc])
		return "来招或预警"
	// 已挥出的攻击一律优先处理；仍在蓄力的情况按具体物品位置复核。
	if(!is_searching() && can_observe_enemy() && enemy.is_swinging() && enemy_attack_pending())
		return "来招或预警"
	if(world.time < max(fighter.next_move, special_recovery_until, dummy_level?.open_until) || fighter.next_click >= world.time)
		return "原生冷却"

// 物品格上有人不会阻止伸手。预计落脚的格子则必须无人且安全。
/datum/z121_ai_fight/proc/pickup_item_blocker(obj/item/weapon)
	if(!weapon || !isturf(weapon.loc) || weapon.z != fighter.z || !sees(weapon))
		return "暂不可见"
	if(weapon.throwing || weapon.pulledby)
		return "正在移动"
	// 原生 put_in_hand_check 会直接造成灼伤、麻痹和倒地，不能用它试拿。
	if((weapon.is_silver || weapon.smeltresult == /obj/item/ingot/silver) && HAS_TRAIT(fighter, TRAIT_SILVER_WEAK) && fighter.get_vampire_generation() < GENERATION_METHUSELAH)
		return "物品危险"
	if(weapon.anchored || weapon.obj_broken || !(weapon.interaction_flags_item & INTERACT_ITEM_ATTACK_HAND_PICKUP) || weapon.w_class >= WEIGHT_CLASS_GIGANTIC || (weapon.resistance_flags & ON_FIRE) || weapon.acid_level > 20)
		return "物品危险"
	var/turf/tile = weapon.loc
	if(warned_turfs[tile] || fire_at_step(tile) || visible_trap_on(tile, FALSE) || !tile.can_traverse_safely(fighter))
		return "物品危险"

// 首件及同次脱手的另一件均可在没有实际来招时伸手拾取。离开原位仍需安全补步窗口。
/datum/z121_ai_fight/proc/pickup_window(turf/tile, opening, first_only, delay = 0, datum/z121_weapon_drop/loss)
	if(is_searching())
		return TRUE
	if(has_secondary_threat())
		var/list/risk = list()
		group_exposure(tile, risk)
		if(risk["swings"] || risk["flanked"] || (delay && risk["count"] > 1))
			return FALSE
		if((delay || !first_only) && risk["count"])
			for(var/datum/z121_fight_foe/entry as anything in visible_threats)
				if(entry != primary_foe && entry.covers(src, tile))
					return FALSE
	// 对手长按不放时只允许伸手补齐同批掉落，不为取物迎着前摇走近。
	if(!delay && loss?.partner_held(fighter))
		return TRUE
	if(observed_charge_threat())
		return FALSE
	if(!delay && first_only)
		return TRUE
	if(!last_seen_tile || targeting_disabled())
		return TRUE
	var/reach = max(1, visible_enemy_reach())
	if(get_dist(tile, last_seen_tile) > reach || rest_clearance(tile, reach, rest_longest_intent(reach)) > 0)
		return TRUE
	return !recovering_stamina && !enemy_hand_may_answer() && world.time >= feint_opening_until && opening > delay + SSfastprocess.wait

// 广度优先找到能伸手的最近落点。只预演正交步，不用带 mover 的 ClickCross 触发家具交互。
/datum/z121_ai_fight/proc/weapon_recovery_route(datum/z121_weapon_drop/loss, obj/item/weapon, opening, first_only, budget)
	var/turf/origin = fighter.loc
	var/list/visible = turn_view()
	var/list/first = list()
	var/list/depth = list()
	var/list/delay = list()
	first[origin] = origin
	depth[origin] = 0
	delay[origin] = 0
	var/index = 1
	while(index <= length(first))
		var/turf/from = first[index++]
		var/spent = depth[from] + 1
		if(spent > budget || (index > 2 && TICK_CHECK))
			break
		for(var/direction in GLOB.cardinals)
			var/turf/step = get_step(from, direction)
			if(!step || first[step] || get_dist(step, weapon) > budget - spent + 1)
				continue
			if(from == origin && step == loss.previous_step)
				continue
			if(!clear_chase_step(from, step, visible) || !rest_walk_edge(from, step))
				continue
			var/elapsed = delay[from] + evasion_step_interval(from, direction)
			if(!pickup_window(step, opening, first_only, elapsed))
				continue
			first[step] = from == origin ? step : first[from]
			if(step.Adjacent(weapon, weapon))
				return list("step" = first[step], "steps" = spent)
			depth[step] = spent
			delay[step] = elapsed

/datum/z121_ai_fight/proc/pickup_option(datum/z121_weapon_drop/loss, opening, first_only, adjacent_only, preview)
	var/obj/item/weapon = loss.weapon_ref.resolve()
	var/blocked = pickup_item_blocker(weapon)
	if(blocked)
		return blocked
	if(loss.step_goal && loss.step_goal != weapon.loc)
		loss.interrupt_route("装备落点改变")
		// 补步途中物品被反复挪动时不追着折返。移到手边仍可立即拾取。
		loss.step_goal = weapon.loc
		loss.approach_after = world.time + 0.5 SECONDS
	var/hand = weapon_pickup_hand(weapon, loss.hand, plan_ungrip = TRUE)
	if(!hand)
		if(weapon_pickup_hand(weapon, loss.hand, FALSE, TRUE))
			return "手部冷却"
		return weapon.twohands_required ? "需要双手" : "没有可用手"
	if(world.time < loss.next_attempt && fighter.loc == loss.attempt_origin && weapon.loc == loss.attempt_tile && hand == loss.attempt_hand)
		return loss.attempt_error
	var/turf/origin = fighter.loc
	var/list/option
	if(origin.Adjacent(weapon, weapon))
		if(!pickup_window(origin, opening, first_only, loss = loss))
			return "缺少安全窗口"
		option = list("steps" = 0)
	else
		// 回气期间只允许伸手拾取，首件武器与预留手位的试算也不例外。
		if(adjacent_only || (recovering_stamina && !dummy_level?.basic))
			return "回气中只拾取手边装备"
		if(world.time < loss.approach_after)
			return "等待装备落稳"
		var/budget = (first_only ? 3 : 1) - loss.route_steps
		if(budget <= 0)
			return "补步次数用尽"
		if(get_dist(origin, weapon) > budget + 1)
			return "超出补步范围"
		if(!can_walk_for_combat() || fighter.buckled || fighter.confused || fighter.get_buckled_animal_mount())
			return "暂不可操作"
		if(world.time < movement_ready_at() && !preview)
			move_requested = TRUE
			return "移动冷却"
		option = weapon_recovery_route(loss, weapon, opening, first_only, budget)
		if(!option)
			return get_dist(origin, weapon) <= 1 ? "拾取线路受阻" : "无安全路线"
	option["loss"] = loss
	option["weapon"] = weapon
	option["hand"] = hand
	return option

// 仅为眼前有可行拾取方案的装备保留手位，失联、受阻或远处的掉落不长期封锁换握。
/datum/z121_ai_fight/proc/save_hand_for_recovery()
	if(!length(weapon_losses))
		return FALSE
	var/obj/item/active = fighter.get_active_held_item()
	if(active?.wielded)
		return FALSE
	// 会话刚建立时尚未打开战斗模式，留到第一轮可完整判断的位置再决定换握。
	if(!own_condition)
		return TRUE
	var/blocked = pickup_blocker()
	if(blocked && blocked != "原生冷却")
		return FALSE
	var/first_only = needs_first_weapon()
	var/opening = is_searching() ? 0 : max(0, enemy_opening_until - world.time)
	for(var/datum/z121_weapon_drop/loss as anything in weapon_losses)
		if(wait_for_paired_pickup(loss) || (!blocked && islist(pickup_option(loss, opening, first_only, FALSE, TRUE))))
			return TRUE
	return FALSE

// 原生 ClickOn 在 next_click 当拍仍拒绝操作。只为能立即伸手取得的同批装备
// 留出这次短冷却，不能追出去后才开始考虑副手，也不能为远处或受控的物品停步。
/datum/z121_ai_fight/proc/wait_for_paired_pickup(datum/z121_weapon_drop/loss)
	if(!loss.partner_held(fighter) || world.time < loss.next_attempt)
		return FALSE
	var/deadline = loss.partner_at + 0.3 SECONDS
	if(world.time > deadline)
		return FALSE
	var/obj/item/weapon = loss.weapon_ref.resolve()
	if(pickup_item_blocker(weapon) || !fighter.loc.Adjacent(weapon, weapon))
		return FALSE
	var/hand = weapon_pickup_hand(weapon, loss.hand, FALSE)
	if(!hand || max(counter_hand_ready_at(hand), dummy_level?.open_until) > deadline)
		return FALSE
	return pickup_window(fighter.loc, 0, FALSE, loss = loss)

// 战斗中先补齐同次脱手的双持或剑盾。一般的备用武器仍留给空档，回气只伸手不追物品。
/datum/z121_ai_fight/proc/restore_combat_loadout(opening, searching = FALSE)
	if(!length(weapon_losses))
		return FALSE
	var/first_only = needs_first_weapon()
	var/adjacent_only = recovering_stamina && !dummy_level?.basic
	if(!first_only && !adjacent_only && !searching && !dummy_level?.basic)
		var/paired = FALSE
		for(var/datum/z121_weapon_drop/loss as anything in weapon_losses)
			if(loss.partner_held(fighter))
				paired = TRUE
				break
		if(!paired)
			return FALSE
	return try_recover_weapon(opening, first_only, adjacent_only)

/datum/z121_ai_fight/proc/try_recover_weapon(opening, first_only = FALSE, adjacent_only = FALSE)
	if(!length(weapon_losses) || first_only != needs_first_weapon())
		return FALSE
	var/blocked = pickup_blocker()
	var/list/best
	var/list/backup
	var/waiting = FALSE
	for(var/datum/z121_weapon_drop/loss as anything in weapon_losses)
		var/option = blocked || pickup_option(loss, opening, first_only, adjacent_only, FALSE)
		if(!islist(option))
			pickup_deferred(loss, option)
			if((option == "原生冷却" || option == "手部冷却") && wait_for_paired_pickup(loss))
				waiting = TRUE
			continue
		var/is_shield = istype(option["weapon"], /obj/item/rogueweapon/shield)
		var/list/prior = is_shield ? backup : best
		if(prior)
			var/datum/z121_weapon_drop/other = prior["loss"]
			if(prior["steps"] < option["steps"] || (prior["steps"] == option["steps"] && (loss.hand != original_hand || other.hand == original_hand)))
				continue
		if(is_shield)
			backup = option
		else
			best = option
	// 先捡手边的盾兜底，不能因此占用稍后捡回双手武器所需的空手。
	if(backup && best && backup["steps"] < best["steps"])
		var/obj/item/primary = best["weapon"]
		if(!primary.twohands_required && free_pickup_hand(3 - backup["hand"]))
			best = backup
	best = best || backup
	if(!best)
		return waiting
	var/datum/z121_weapon_drop/selected = best["loss"]
	selected.had_opportunity = TRUE
	var/obj/item/weapon = best["weapon"]
	var/obj/item/active = fighter.get_active_held_item()
	if(active?.wielded)
		return free_grip_for_pickup(active, selected)
	var/turf/step = best["step"]
	if(!step)
		return pick_up_lost_weapon(selected, weapon, best["hand"], first_only)
	var/turf/origin = fighter.loc
	var/turf/goal = weapon.loc
	if(!switch_to_walk() || !has_control() || fighter.loc != origin || !(selected in weapon_losses) || QDELETED(weapon) || weapon.loc != goal)
		return TRUE
	if(pickup_blocker() || pickup_item_blocker(weapon) || first_only != needs_first_weapon() || !weapon_pickup_hand(weapon, selected.hand))
		return FALSE
	if(!is_searching())
		if(!can_observe_enemy())
			return TRUE
		opening = opening_time_left()
	if(!pickup_window(step, opening, first_only, evasion_step_interval(origin, get_dir(origin, step))))
		pickup_deferred(selected, "缺少安全窗口")
		return FALSE
	if(!rest_walk_edge(origin, step) || !move_one(step, purpose = "拾回武器"))
		if(!QDELETED(src))
			pickup_deferred(selected, "无安全路线")
		return QDELETED(src)
	if(QDELETED(src))
		return TRUE
	if(fighter.loc == step && (selected in weapon_losses))
		selected.previous_step = origin
		selected.step_goal = goal
		pickup_step_taken(selected)
		path = null
		search_path = null
		repath_at = 0
		blocked_since = null
	return TRUE

// 同一站位、物品位置和可用手均未变化时，原生交互失败后才等待一秒。
/datum/z121_ai_fight/proc/delay_pickup(datum/z121_weapon_drop/loss, obj/item/weapon, hand, reason)
	if(!(loss in weapon_losses) || QDELETED(weapon))
		return
	loss.attempt_origin = fighter.loc
	loss.attempt_tile = weapon.loc
	loss.attempt_hand = hand
	loss.attempt_error = reason
	loss.next_attempt = world.time + 1 SECONDS
	pickup_deferred(loss, reason)

/datum/z121_ai_fight/proc/pick_up_lost_weapon(datum/z121_weapon_drop/loss, obj/item/weapon, hand, first_only)
	var/previous_hand = fighter.active_hand_index
	var/obj/item/backup = fighter.get_active_held_item()
	var/prefer_recovered = !istype(weapon, /obj/item/rogueweapon/shield) && (first_only || loss.hand == original_hand)
	hands_changed = TRUE
	if(hand != previous_hand && !fighter.swap_hand(hand))
		if(!QDELETED(src) && has_control())
			delay_pickup(loss, weapon, hand, "换手失败")
		return FALSE
	if(QDELETED(src) || !has_control())
		return TRUE
	if(react_to_warnings() || QDELETED(src))
		return TRUE
	if(still_can_pick_up(loss, weapon, hand, first_only))
		touch_dropped_weapon(loss, weapon, hand, first_only)
	if(QDELETED(src) || !has_control())
		return TRUE
	var/obj/item/current = fighter.get_active_held_item()
	if(!QDELETED(weapon) && fighter.get_held_index_of_item(weapon))
		pickup_confirmed(loss, weapon)
		if(prefer_recovered)
			return TRUE
	if(hand != previous_hand && fighter.active_hand_index == hand && fighter.get_inactive_held_item() == backup && !current?.wielded && !fighter.has_status_effect(/datum/status_effect/buff/clash))
		fighter.swap_hand(previous_hand)
	return TRUE

/datum/z121_ai_fight/proc/still_can_pick_up(datum/z121_weapon_drop/loss, obj/item/weapon, hand, first_only, pressing = FALSE)
	if(!(loss in weapon_losses) || loss.weapon_ref.resolve() != weapon || fighter.active_hand_index != hand)
		return FALSE
	var/blocked = pickup_blocker(pressing) || pickup_item_blocker(weapon)
	if(blocked)
		pickup_deferred(loss, blocked)
		return FALSE
	if(first_only != needs_first_weapon() || weapon_pickup_hand(weapon, hand) != hand)
		return FALSE
	if(!fighter.Adjacent(weapon) || !fighter.CanReach(weapon))
		delay_pickup(loss, weapon, hand, "拾取线路受阻")
		return FALSE
	if(!is_searching() && can_observe_enemy() && !pickup_window(fighter.loc, first_only ? 0 : opening_time_left(), first_only, loss = loss))
		pickup_deferred(loss, "缺少安全窗口")
		return FALSE
	return TRUE

// 沿用原生触碰或抓取的按下和点击。不能用当前拳击意图点击地上的装备。
/datum/z121_ai_fight/proc/touch_dropped_weapon(datum/z121_weapon_drop/loss, obj/item/weapon, hand, first_only)
	if(!pilot_can_act())
		return
	var/datum/intent/touch = locate(/datum/intent/unarmed/help) in fighter.possible_a_intents
	if(!touch)
		touch = locate(/datum/intent/unarmed/grab) in fighter.possible_a_intents
	if(!touch)
		delay_pickup(loss, weapon, hand, "暂不可操作")
		return
	var/previous_index = fighter.possible_a_intents.Find(fighter.a_intent)
	fighter.rog_intent_change(fighter.possible_a_intents.Find(touch))
	if(QDELETED(src) || !has_control() || fighter.a_intent != touch)
		return
	pressed_intent = touch
	press_attack(weapon)
	if(!QDELETED(src) && has_control() && pressed_intent == touch && fighter.atkswinging == LEFT_CLICK && fighter.used_intent == touch && still_can_pick_up(loss, weapon, hand, first_only, TRUE))
		pickup_attempt(loss)
		fighter.ClickOn(weapon, "left=1")
		if(!QDELETED(src) && has_control() && !fighter.get_held_index_of_item(weapon))
			delay_pickup(loss, weapon, hand, "原生拾取失败")
	if(QDELETED(src) || !has_control())
		return
	if(pressed_intent == touch)
		cancel_press()
	if(previous_index && pilot_can_act() && fighter.active_hand_index == hand && !fighter.get_active_held_item() && fighter.a_intent == touch)
		fighter.rog_intent_change(previous_index)
