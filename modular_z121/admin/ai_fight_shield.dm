/datum/z121_shield_hit
	var/datum/weakref/weapon_ref
	var/datum/weakref/part_ref
	var/zone
	var/precise
	var/at
	var/generation

/datum/z121_ai_fight
	var/list/recent_shield_hits = list()
	var/datum/z121_shield_hit/pending_shield_hit
	var/list/recap_shield_zones = list()
	var/recap_shield_samples = 0
	var/recap_shield_releases = 0
	var/datum/weakref/shield_hit_part
	var/shield_hit_generation
	var/shield_hit_time
	var/datum/weakref/weapon_before_shield
	var/datum/weakref/raised_offhand_shield
	var/datum/z121_counter_window/shield_opening
	var/shield_wait_until = 0

// 战技和踢击同样会触发肢体损伤，但不会触发普通盾护。只将原生普攻回执与实伤配对。
/datum/z121_ai_fight/proc/watch_shield_attacks()
	if(ishuman(enemy))
		RegisterSignal(fighter, COMSIG_ITEM_ATTACKED_SUCCESS, PROC_REF(shield_weapon_contact))
		RegisterSignal(fighter, COMSIG_ATOM_ATTACK_HAND, PROC_REF(shield_hand_contact))

/datum/z121_ai_fight/proc/unwatch_shield_attacks()
	if(fighter)
		UnregisterSignal(fighter, list(COMSIG_ITEM_ATTACKED_SUCCESS, COMSIG_ATOM_ATTACK_HAND))
	pending_shield_hit = null

// 持械命中先经过防御判定，再进入物种伤害；同拍多段伤害也必须是下一次实际结算。
/datum/z121_ai_fight/proc/shield_weapon_contact(mob/living/source, obj/item/weapon, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker != enemy || !weapon || !melee_intent(attacker.used_intent, weapon))
		return
	pending_shield_hit = new
	pending_shield_hit.weapon_ref = WEAKREF(weapon)
	pending_shield_hit.at = world.time
	pending_shield_hit.generation = source.z121_damage_generation + 1

// 徒手的顺序相反，肢体损伤之后才发命中信号。未匹配的伤害不猜测攻击意图。
/datum/z121_ai_fight/proc/shield_hand_contact(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(attacker != enemy || !pending_shield_hit || pending_shield_hit.weapon_ref)
		return
	var/datum/z121_shield_hit/hit = pending_shield_hit
	pending_shield_hit = null
	if(hit.at == world.time && hit.generation == source.z121_damage_generation && melee_intent(attacker.used_intent, null))
		remember_shield_hit(hit)

/datum/z121_ai_fight/proc/observe_shield_contact(obj/item/bodypart/part, mob/living/attacker, precise_zone, obj/item/weapon)
	if(!shield_hit_part)
		return
	var/confirmed = shield_hit_time == world.time && shield_hit_generation == fighter?.z121_damage_generation && shield_hit_part.resolve() == part
	shield_hit_part = null
	if(!confirmed || part.owner != fighter || attacker != enemy || !ishuman(attacker) || (weapon && weapon.loc != attacker))
		return
	var/zone = part.body_zone
	if(zone == BODY_ZONE_TAUR)
		zone = check_zone(precise_zone)
	if(!(zone in list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)) || fighter.get_bodypart(zone) != part)
		return
	var/datum/z121_shield_hit/hit = pending_shield_hit
	pending_shield_hit = null
	if(!weapon || istype(weapon, /obj/item/clothing/gloves))
		if(!melee_intent(attacker.used_intent, null))
			return
		hit = new
		hit.at = world.time
		hit.generation = shield_hit_generation
		pending_shield_hit = hit
	else if(!hit || hit.weapon_ref?.resolve() != weapon || hit.at != world.time || hit.generation != shield_hit_generation)
		return
	hit.part_ref = WEAKREF(part)
	hit.zone = zone
	hit.precise = precise_zone && check_zone(precise_zone) == zone && precise_zone != zone
	if(hit.weapon_ref)
		remember_shield_hit(hit)

/datum/z121_ai_fight/proc/remember_shield_hit(datum/z121_shield_hit/hit)
	if(!can_observe_enemy())
		return
	// 同一拍双持两击共享瞄准，不能凭一次出手就认定对手反复攻击同一部位。
	if(length(recent_shield_hits))
		var/datum/z121_shield_hit/last = recent_shield_hits[length(recent_shield_hits)]
		if(last.at == hit.at)
			recent_shield_hits[length(recent_shield_hits)] = hit
			return
	recap_shield_samples++
	recent_shield_hits += hit
	if(length(recent_shield_hits) > 4)
		recent_shield_hits.Cut(1, 2)

/datum/z121_ai_fight/proc/preferred_shield_zone(require_repeat = FALSE)
	var/obj/item/active = enemy.get_active_held_item()
	if(active && (!active.alpha || active.invisibility > fighter.see_invisible))
		return require_repeat ? null : BODY_ZONE_CHEST
	var/datum/weakref/weapon_ref = active ? WEAKREF(active) : null
	var/list/scores = list()
	var/list/counts = list()
	var/list/latest = list()
	for(var/index in length(recent_shield_hits) to 1 step -1)
		var/datum/z121_shield_hit/hit = recent_shield_hits[index]
		var/weight = (12 SECONDS) - (world.time - hit.at)
		if(weight <= 0)
			break
		if(hit.weapon_ref != weapon_ref)
			continue
		var/obj/item/bodypart/part = hit.part_ref.resolve()
		if(!part || part != fighter.get_bodypart(hit.zone))
			continue
		// 眼、手、足等精确命中归入对应大部位。只用自己能感受到的损伤，不读取对方瞄准输入。
		var/injury = clamp((part.brute_dam + part.burn_dam) / max(1, part.max_damage), 0, 1)
		scores[hit.zone] += weight * (1 + 0.35 * injury + 0.25 * hit.precise)
		counts[hit.zone]++
		if(isnull(latest[hit.zone]))
			latest[hit.zone] = hit.at
	var/best_zone = BODY_ZONE_CHEST
	var/best_score = 0
	for(var/zone in scores)
		if(scores[zone] > best_score)
			best_zone = zone
			best_score = scores[zone]
	// 盾势结束后战技进入长冷却，旧的两次命中不足以为当前武器换手。
	if(require_repeat && (counts[best_zone] < 2 || world.time >= latest[best_zone] + 6 SECONDS))
		return
	return best_zone

// 收招必须足够让半透明盾势真正生效；自己佯攻制造的暴露不能保证换手安全。
/datum/z121_ai_fight/proc/shield_opening_safe(opening, shield_hand)
	var/datum/status_effect/buff/clash/limbguard/guard_type = /datum/status_effect/buff/clash/limbguard
	if(opening < initial(guard_type.start_delay) + world.tick_lag || world.time < feint_opening_until || enemy_hand_may_answer() || enemy_attack_pending())
		return FALSE
	if(pressed_intent || releasing || fighter.atkswinging || fighter.is_swinging() || fighter.doing || fighter.pulledby || fighter.pulling || fighter.incapacitated() || fighter.restrained() || fighter.notransform)
		return FALSE
	if(fighter.next_click >= world.time || world.time < max(fighter.next_move, shield_hand == 1 ? fighter.next_lmove : fighter.next_rmove, special_recovery_until, fighter.toggle_timer))
		return FALSE
	return !evading && !warned_turfs[fighter.loc] && fighter.Adjacent(enemy) && !fighter.has_status_effect(/datum/status_effect/buff/clash)

/datum/z121_ai_fight/proc/try_offhand_shield(opening, reserve)
	// 原生部位防护只拦人形持械/徒手命中；动物的直接撕咬不会触发该盾技。
	if(!opening || weapon_before_shield || !ishuman(enemy) || !length(recent_shield_hits) || recovering_stamina)
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || !istype(shield.special, /datum/special_intent/limbguard) || shield.obj_broken || shield.wielded)
		return FALSE
	var/shield_hand = fighter.get_inactive_hand_index()
	if(!weapon || istype(weapon, /obj/item/rogueweapon/shield) || weapon.wielded || !usable_melee_index(fighter.active_hand_index) || !fighter.has_hand_for_held_index(shield_hand, TRUE) || fighter.check_arm_grabbed(shield_hand))
		return FALSE
	if(!shield_opening_safe(opening, shield_hand) || isnull(ready_special_cost(shield.special, shield, reserve)) || !preferred_shield_zone(TRUE))
		return FALSE
	// 同一收招内第二次出手不再走首次反击选择，仍须给赶得上的主手追击让路。
	if(counter_window?.attacked && counter_hand_ready_at(fighter.active_hand_index) < world.time + opening)
		for(var/list/plan as anything in counter_plans(opening, reserve, armor_by_type = turn_ratings(), require_contact = TRUE, position = fighter.loc))
			if(counter_strike_reliable(plan))
				return FALSE
	stop_short_chase()
	if(!validate() || react_to_warnings())
		return TRUE
	if(fighter.get_active_held_item() != weapon || fighter.get_inactive_held_item() != shield || !shield_opening_safe(opening_time_left(), shield_hand))
		return FALSE
	hands_changed = TRUE
	if(!fighter.swap_hand(shield_hand))
		return FALSE
	if(!validate())
		return TRUE
	weapon_before_shield = WEAKREF(weapon)
	raised_offhand_shield = WEAKREF(shield)
	if(fighter.get_active_held_item() == shield && fighter.get_inactive_held_item() == weapon && shield_opening_safe(opening_time_left(), shield_hand) && preferred_shield_zone(TRUE))
		shield_opening = counter_window
		shield_wait_until = enemy_opening_until + CLICK_CD_MELEE
		if(try_weapon_special(reserve, opening_time_left()) && !QDELETED(src) && !QDELETED(prepared_guard) && prepared_guard.shield_origin == shield)
			recap_shield_zones[parse_zone(prepared_guard.protected_zone)]++
	if(!QDELETED(src))
		handle_offhand_shield()
	return TRUE

// 盾势的撤下会触发原生战技冷却。只为新的可靠普攻收盾，不用截止时间的长短区分两次机会。
/datum/z121_ai_fight/proc/can_lower_shield_for_counter(opening, reserve)
	if(!opening || !counter_window || counter_window == shield_opening || counter_window.attacked || world.time >= counter_window.deadline)
		return FALSE
	if(pressed_intent || fighter.atkswinging || fighter.pulling || moving || evading || warned_turfs[fighter.loc])
		return FALSE
	if(enemy_hand_may_answer() || visible_enemy_guard(/datum/status_effect/buff/clash))
		return FALSE
	if(enemy_attack_pending())
		return FALSE
	// 原主手现在是非活动手。冷却中继续持盾，到了可操作的那一拍再检查距离和护甲。
	var/ready_at = max(fighter.toggle_timer, counter_hand_ready_at(fighter.get_inactive_hand_index()))
	if(ready_at > world.time)
		counter_window.miss_reason = "冷却未结束"
		if(ready_at < world.time + opening)
			schedule_counter_wake(ready_at)
		return FALSE
	// 传入实际站位，让反击评分同时核对所有预计落点及顺势劈误伤。
	var/list/plans = counter_plans(opening, reserve, swapping = TRUE, require_contact = TRUE, position = fighter.loc, lowering_shield = TRUE)
	for(var/list/plan as anything in plans)
		if(!plan["start_delay"] && plan["windup"] < opening && counter_strike_reliable(plan) && counter_lane_clear(fighter.loc, enemy.loc, list(plan["intent"])))
			return TRUE
	counter_window.miss_reason = counter_obstacle(opening, reserve)
	return FALSE

// 只维持到对手有机会回一击。超过等候时限时只等已经挥出的那一击，不被反复假蓄力拖住。
/datum/z121_ai_fight/proc/handle_offhand_shield()
	if(!weapon_before_shield)
		return FALSE
	var/obj/item/rogueweapon/shield/shield = raised_offhand_shield?.resolve()
	var/obj/item/weapon = weapon_before_shield.resolve()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	var/ours = !QDELETED(guard) && guard.owner == fighter && guard.shield_origin == shield && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) == guard
	if(ours && weapon && shield && !shield.obj_broken && fighter.get_active_held_item() == shield && fighter.get_inactive_held_item() == weapon)
		var/has_time = world.time < shield_wait_until
		var/datum/intent/swing = observed_intent?.resolve()
		if(swing && observed_victim?.resolve() == fighter && enemy.swing_state && enemy.is_swinging() && !isnull(observed_swing_at))
			// 原生护位在对手进入持械前摇之前就检查瞄准区。已经挥出的不可招架攻击交回抢断和闪避。
			if(!swing.parriable_intent || interruptible_swing(swing))
				has_time = FALSE
				recap_shield_releases++
			else if(!has_time && observed_swing_at <= shield_wait_until)
				has_time = world.time <= observed_swing_at + swing.swingdelay + world.tick_lag
		var/can_hold = !fighter.pulledby && !fighter.restrained() && !fighter.incapacitated() && fighter.has_hand_for_held_index(fighter.active_hand_index, TRUE) && !fighter.check_arm_grabbed(fighter.active_hand_index)
		if(has_time && can_hold && fighter.Adjacent(enemy))
			fighter.face_atom(enemy)
			var/opening = opening_time_left()
			var/reserve = defense_reserve(opening)
			if(!should_conserve_stamina(reserve) && !can_lower_shield_for_counter(opening, reserve))
				return TRUE
	// 已失效的原盾势不能清除后来补上的同类效果。remove_self 走原生 on_remove 并施加冷却。
	if(ours)
		lower_prepared_guard()
		if(!validate())
			return TRUE
	var/obj/item/current = fighter.get_active_held_item()
	if(weapon && fighter.get_inactive_held_item() == weapon && (!current || current == shield))
		// 松盾后若正在挣脱抓握或另一架势刚建立，先交给相应流程；装备未变才择机换回。
		if(fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.pulledby || fighter.doing || fighter.is_swinging() || pressed_intent)
			return FALSE
		if(fighter.has_status_effect(/datum/status_effect/buff/clash) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
			return FALSE
		if(!current?.wielded && usable_melee_index(fighter.get_inactive_hand_index()))
			if(!fighter.swap_hand(fighter.get_inactive_hand_index()) || !validate() || fighter.get_active_held_item() != weapon)
				return TRUE
	weapon_before_shield = null
	raised_offhand_shield = null
	shield_opening = null
	// 换手重建了意图，原生动作也可能让出执行权。安全时由同一轮 combat_step 重新选招。
	return !validate() || react_to_warnings()

/datum/z121_ai_fight/proc/lower_prepared_guard()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	prepared_guard = null
	if(!QDELETED(guard) && guard.owner == fighter && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) == guard)
		guard.remove_self()

/datum/z121_ai_fight/proc/shield_recap_line()
	if(!length(recap_shield_zones) && !istype(fighter?.get_inactive_held_item(), /obj/item/rogueweapon/shield))
		return
	return "副手盾护　确认对方普攻造成实伤 [recap_shield_samples] 轮，实际举盾部位 [format_recap_counts(recap_shield_zones)]，为应对已挥出的攻击提前收盾 [recap_shield_releases] 次。"
