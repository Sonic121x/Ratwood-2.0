/datum/z121_shield_hit
	var/datum/weakref/attacker_ref
	var/datum/weakref/weapon_ref
	var/datum/attack_source
	var/datum/weakref/part_ref
	var/zone
	var/precise
	var/landed_zone
	var/absorbed = FALSE
	var/damage_type
	var/at
	var/generation
	var/armor_round
	var/armor_block
	var/armor_zone

/datum/z121_ai_fight
	var/list/recent_shield_hits = list()
	var/datum/z121_shield_hit/pending_shield_hit
	var/list/recap_shield_zones = list()
	var/recap_shield_samples = 0
	var/recap_shield_absorbs = 0
	var/datum/weakref/shield_hit_part
	var/shield_hit_generation
	var/shield_hit_time
	var/datum/weakref/weapon_before_shield
	var/datum/weakref/raised_offhand_shield
	var/shield_quiet_since
	var/shield_punch_at
	var/datum/weakref/shield_root
	var/rest_shield_choices = 0
	var/rest_shield_refunds = 0
	var/rest_shield_restored = 0

// 一次护位只等一轮来招，后续预测不得续期。
/datum/status_effect/buff/clash/limbguard
	var/z121_rest_until

// 战技和踢击同样会触发肢体损伤，但不会触发普通盾护。只将原生普攻回执与实伤配对。
/datum/z121_ai_fight/proc/watch_shield_attacks()
	for(var/obj/item/rogueweapon/shield/shield in fighter.held_items)
		note_shield_skill(shield)
	if(!dummy_level || ishuman(enemy))
		RegisterSignal(fighter, COMSIG_ITEM_ATTACKED_SUCCESS, PROC_REF(shield_weapon_contact))
		RegisterSignal(fighter, COMSIG_ATOM_ATTACK_HAND, PROC_REF(shield_hand_contact))

/datum/z121_ai_fight/proc/unwatch_shield_attacks()
	reset_bind_evidence()
	bait_contacts.Cut()
	if(fighter)
		UnregisterSignal(fighter, list(COMSIG_ITEM_ATTACKED_SUCCESS, COMSIG_ATOM_ATTACK_HAND))
	pending_shield_hit = null

// 持械命中先经过防御判定，再进入物种伤害；同拍多段伤害也必须是下一次实际结算。
/datum/z121_ai_fight/proc/shield_weapon_contact(mob/living/source, obj/item/weapon, mob/living/attacker)
	SIGNAL_HANDLER
	if(!weapon || !ishuman(attacker) || !melee_intent(attacker.used_intent, weapon) || (attacker != enemy && !melee_contact_id(attacker)))
		return
	pending_shield_hit = new
	pending_shield_hit.attacker_ref = WEAKREF(attacker)
	pending_shield_hit.weapon_ref = WEAKREF(weapon)
	pending_shield_hit.at = world.time
	pending_shield_hit.generation = source.z121_damage_generation + 1

// NPC 的 melee_attack_chain 传递明确的 user，未必有 usr。成功信号还可能只是缴械，
// 所以要等本次武器真正查询受击部位的防具，且与目击的定向来招、伤害代次相符。
/datum/z121_ai_fight/proc/pilot_armor_contact(obj/item/weapon, precise_zone, attack_flag, blade_class, blocked)
	var/datum/z121_shield_hit/hit = pending_shield_hit
	if(!hit || hit.at != world.time || hit.generation != fighter.z121_damage_generation + 1 || hit.weapon_ref?.resolve() != weapon)
		return
	var/mob/living/attacker = hit.attacker_ref?.resolve()
	if(!attacker || weapon.loc != attacker || weapon.d_type != attack_flag || !melee_intent(attacker.used_intent, weapon) || attacker.used_intent.blade_class != blade_class)
		return
	var/round_id = melee_contact_id(attacker)
	if(!round_id || !group_can_see(attacker))
		return
	var/datum/z121_fight_foe/entry = foe_entry(attacker)
	if(entry.incoming_round.armor_checked)
		return
	entry.incoming_round.armor_checked = TRUE
	hit.armor_round = round_id
	hit.armor_zone = precise_zone
	hit.armor_block = blocked
	if(!attacker.client && usr != attacker)
		entry.incoming_totals["无客户端命中复核"]++
	group_received(attacker, FALSE)

// 物种在 run_armor_check 返回后才乘弱点倍率。用实际传给 apply_damage 的伤害
// 和同一笔防具减免确认吸收，护盾抵消、部位封顶、没有实伤回执都不能替代它。
/datum/z121_ai_fight/proc/confirm_pilot_absorb(mob/living/victim, damage, damage_type, def_zone, blocked)
	var/datum/z121_shield_hit/hit = pending_shield_hit
	if(!hit?.armor_round || victim != fighter || hit.at != world.time || hit.generation != victim.z121_damage_generation + 1)
		return
	if(damage <= 0 || blocked < damage || blocked != hit.armor_block || check_zone(hit.armor_zone) != def_zone || !is_admin_pilot() || !pilot_can_act())
		return
	var/mob/living/attacker = hit.attacker_ref?.resolve()
	var/obj/item/weapon = hit.weapon_ref?.resolve()
	if(!attacker || !weapon || weapon.loc != attacker || weapon.damtype != damage_type || melee_contact_id(attacker) != hit.armor_round)
		return
	observe_shield_absorb(attacker, weapon, hit.armor_zone, weapon.d_type, attacker.used_intent.blade_class)

// 徒手的顺序相反，肢体损伤之后才发命中信号。未匹配的伤害不猜测攻击意图。
/datum/z121_ai_fight/proc/shield_hand_contact(mob/living/source, mob/living/attacker)
	SIGNAL_HANDLER
	if(!pending_shield_hit || pending_shield_hit.weapon_ref || pending_shield_hit.attacker_ref?.resolve() != attacker)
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
	if(confirmed && part.owner == fighter && ishuman(attacker))
		group_received(attacker, TRUE)
	if(!confirmed || part.owner != fighter || !ishuman(attacker) || (weapon && weapon.loc != attacker) || (attacker != enemy && !melee_contact_id(attacker)))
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
		hit.attacker_ref = WEAKREF(attacker)
		hit.at = world.time
		hit.generation = shield_hit_generation
		pending_shield_hit = hit
	else if(!hit || hit.attacker_ref?.resolve() != attacker || hit.weapon_ref?.resolve() != weapon || hit.at != world.time || hit.generation != shield_hit_generation)
		return
	hit.part_ref = WEAKREF(part)
	hit.damage_type = weapon?.d_type || "blunt"
	hit.zone = zone
	hit.precise = precise_zone && check_zone(precise_zone) == zone && precise_zone != zone
	if(hit.precise)
		hit.landed_zone = precise_zone
	if(hit.weapon_ref)
		remember_shield_hit(hit)

// 原生普攻完成选区后才有护甲回执。只认来自同一轮攻击的实际落点，不读取对手的瞄准输入。
/datum/z121_ai_fight/proc/observe_shield_absorb(mob/living/attacker, obj/item/weapon, precise_zone, damage_type, blade_class)
	if(!ishuman(attacker) || !melee_intent(attacker.used_intent, weapon) || attacker.used_intent.blade_class != blade_class)
		return
	var/datum/z121_shield_hit/hit = pending_shield_hit
	if(weapon)
		if(!hit || hit.attacker_ref?.resolve() != attacker || hit.weapon_ref?.resolve() != weapon || hit.at != world.time || hit.generation != fighter.z121_damage_generation + 1 || weapon.d_type != damage_type)
			return
	else
		if(damage_type != "blunt")
			return
		if(attacker == enemy)
			if(isnull(shield_punch_at) || shield_punch_at != world.time)
				return
			shield_punch_at = null
		else if(!melee_contact_id(attacker))
			return
		hit = new
		hit.attacker_ref = WEAKREF(attacker)
		hit.at = world.time
	var/zone = check_zone(precise_zone)
	var/obj/item/bodypart/part = fighter.get_bodypart(zone)
	if(!part || !(zone in list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
		return
	hit.absorbed = TRUE
	hit.damage_type = damage_type
	hit.zone = zone
	hit.precise = precise_zone != zone
	if(hit.precise)
		hit.landed_zone = precise_zone
	hit.part_ref = WEAKREF(part)
	pending_shield_hit = null
	remember_shield_hit(hit)

/datum/z121_ai_fight/proc/remember_shield_hit(datum/z121_shield_hit/hit)
	var/mob/living/attacker = hit.attacker_ref?.resolve()
	if(!attacker)
		return
	if(is_admin_pilot() && pilot_can_act() && melee_contact_id(attacker) && group_can_see(attacker))
		var/datum/z121_fight_foe/entry = foe_entry(attacker)
		entry.incoming_totals[hit.absorbed ? "护甲吸收" : "确认实伤"]++
	confirm_incoming_round(attacker, hit.absorbed ? "护甲吸收" : "命中")
	// 只在实际起手的自缚窗口内、移动确实受限时统计已匹配到普攻的回执。
	var/datum/special_intent/greatsword_swing/ring = started_special
	if(istype(ring) && ring.z121_recap_started_at == recap_cast_started_at && world.time < recap_cast_started_at + ring.self_immob && !(fighter.mobility_flags & MOBILITY_MOVE))
		var/key = hit.absorbed ? "定身期普攻全吸收" : "定身期普攻实伤"
		ring_wave_results[key]++
		if(dummy_record?.cast_event)
			dummy_record.cast_event[key]++
	if(attacker != enemy)
		return
	// 通用对练副本没有建筑人偶的独立评分回执，改用已确认的本次肢体或护甲接触。
	if(duel && !istype(duel, /datum/z121_practice_round/combat_dummy))
		notice_direction(enemy, "受击")
		vision_incoming("hit")
	if(is_searching() || !can_observe_enemy())
		return
	finish_exchange("承受来招")
	if(hit.weapon_ref)
		hit.attack_source = observed_pair?.same_kind && observed_pair.unchanged(enemy, fighter) ? observed_pair : hit.weapon_ref
	remember_bait_contact(hit)
	note_angle_incoming(!hit.absorbed)
	if(recovering_from_clash())
		clash_recovery_hits++
		if(!hit.absorbed)
			clash_recovery_damage++
	// 同一拍双持两击共享瞄准，不能凭一次出手就认定对手反复攻击同一部位。
	if(length(recent_shield_hits))
		var/datum/z121_shield_hit/last = recent_shield_hits[length(recent_shield_hits)]
		if(last.at == hit.at)
			if(!last.absorbed || hit.absorbed)
				return
			recap_shield_absorbs--
			recent_shield_hits.Cut(length(recent_shield_hits))
	if(hit.absorbed)
		recap_shield_absorbs++
	else
		recap_shield_samples++
	recent_shield_hits += hit
	if(length(recent_shield_hits) > 4)
		recent_shield_hits.Cut(1, 2)

// 同一对同型双武器轮换时共享落点证据。每次筛选只核对一次手位和握法。
/datum/z121_ai_fight/proc/active_attack_source()
	var/obj/item/active = enemy.get_active_held_item()
	if(!active)
		return
	if(observed_pair?.same_kind && observed_pair.unchanged(enemy, fighter))
		return observed_pair
	return WEAKREF(active)

/datum/z121_ai_fight/proc/preferred_shield_zone(require_repeat = FALSE)
	var/obj/item/active = enemy.get_active_held_item()
	if(active && (!active.alpha || active.invisibility > fighter.see_invisible))
		return require_repeat ? null : BODY_ZONE_CHEST
	var/datum/source = active_attack_source()
	var/list/scores = list()
	var/list/counts = list()
	var/list/latest_damage = list()
	for(var/index in length(recent_shield_hits) to 1 step -1)
		var/datum/z121_shield_hit/hit = recent_shield_hits[index]
		var/weight = (12 SECONDS) - (world.time - hit.at)
		if(weight <= 0)
			break
		if(hit.attack_source != source)
			continue
		var/obj/item/bodypart/part = hit.part_ref.resolve()
		if(!part || part != fighter.get_bodypart(hit.zone))
			continue
		// 判甲取真实落点，举盾才按原生 check_zone 合并至大部位。头盔厚度不能代替咽喉防护。
		var/injury = clamp((part.brute_dam + part.burn_dam) / max(1, part.max_damage), 0, 1)
		var/protection = armor_rating(fighter, hit.landed_zone || hit.zone, hit.damage_type)
		scores[hit.zone] += weight * (hit.absorbed ? 0.3 : 1) * (1 + 0.35 * injury + 0.25 * hit.precise) / (1 + protection * 0.1)
		// 两次受击可以包含同区吸收，但仅有吸收不能取得护位优先权。
		if(!require_repeat || world.time < hit.at + 6 SECONDS)
			counts[hit.zone]++
		if(!hit.absorbed && isnull(latest_damage[hit.zone]))
			latest_damage[hit.zone] = hit.at
	var/best_zone
	var/best_score = 0
	for(var/zone in scores)
		var/recent_damage = !isnull(latest_damage[zone]) && world.time < latest_damage[zone] + 6 SECONDS
		if(require_repeat && (counts[zone] < 2 || !recent_damage))
			continue
		if(scores[zone] > best_score)
			best_zone = zone
			best_score = scores[zone]
	if(require_repeat)
		return best_zone
	return best_zone || BODY_ZONE_CHEST

// 一次来招只开一轮评估。预测的是下一次起手，不能把已开始的持械前摇算作补盾时间。
/datum/z121_ai_fight/proc/begin_shield_round()
	if((!isnull(shield_round_at) && shield_round_at == world.time) || is_searching() || !ishuman(enemy))
		return
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield))
		return
	note_shield_skill(shield)
	shield_round_at = world.time
	shield_round_reason = null
	shield_round_available = FALSE
	shield_round_used = !!prepared_guard

// 偶尔被甲挡下不打断对同部位的判断，但只挨过护甲吸收时仍让位给有把握的进攻战技。
/datum/z121_ai_fight/proc/sustained_shield_pressure(zone)
	var/datum/source = active_attack_source()
	var/same_zone = 0
	var/damage = 0
	for(var/datum/z121_shield_hit/hit as anything in recent_shield_hits)
		if(hit.zone != zone || hit.attack_source != source || world.time >= hit.at + 6 SECONDS || hit.part_ref.resolve() != fighter.get_bodypart(hit.zone))
			continue
		same_zone++
		if(!hit.absorbed)
			damage++
	return damage >= 2 || (damage && same_zone >= 3)

// 只在护位实际成立后写时间线。精确部位取最近一次实伤，不能当成玩家下次的瞄点。
/datum/z121_ai_fight/proc/shield_evidence_label(zone)
	var/datum/source = active_attack_source()
	for(var/i = length(recent_shield_hits), i >= 1, i--)
		var/datum/z121_shield_hit/hit = recent_shield_hits[i]
		if(hit.zone == zone && hit.attack_source == source && !hit.absorbed && world.time < hit.at + 6 SECONDS && hit.part_ref.resolve() == fighter.get_bodypart(zone))
			return "[parse_zone(hit.landed_zone || zone)]实伤，护住[parse_zone(zone)]"
	return parse_zone(zone)

// 近身时，腿甲挡伤且后招只能磨甲，先留出观察来招的机会。盾技不可用或对方已远离时不留。
/datum/z121_ai_fight/proc/save_shield_cooldown(obj/item/weapon, reserve)
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield) || weapon != fighter.get_active_held_item() || weapon?.wielded || shield.wielded || shield.obj_broken || !istype(shield.special, /datum/special_intent/limbguard))
		return FALSE
	var/hand = fighter.get_inactive_hand_index()
	if(!fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand) || isnull(ready_special_cost(shield.special, shield, reserve)))
		return FALSE
	if(!fighter.Adjacent(enemy) || !shield_threat(0) || stationary_unanswered())
		return FALSE
	if(saving_stamina())
		return !!rest_shield_contact(null, TRUE)
	return length(recent_attack_intents) < 2 || preferred_shield_zone(require_repeat = TRUE)

/datum/z121_ai_fight/proc/planned_shield_zone()
	var/zone = preferred_shield_zone(require_repeat = TRUE)
	if(zone && rest_shield_contact(zone, TRUE))
		return zone

// 原生护位只有持械攻击、撕咬可能返还耐力。预判只利用看得见的持械动作和同区实伤，
// 不读取对方是否有 mind，也不把可能返还的耐力预支给启动费用。
/datum/z121_ai_fight/proc/rest_shield_contact(zone, starting)
	if(!ishuman(enemy) || is_searching() || evading || warned_turfs[fighter.loc] || HAS_TRAIT(fighter, TRAIT_FROZEN_STAMINA) || !can_observe_enemy() || committed_threat())
		return
	if(starting && (attack_unresolved() || (saving_stamina() && rest_gain_near())))
		return
	// 盾护在 COMSIG_MOB_ITEM_BEING_ATTACKED 处拦截，先于原生前摇；已经挥出就来不及补盾。
	var/datum/intent/incoming = observed_charge_threat()
	var/at
	if(incoming)
		at = windup_seen_at + incoming.get_chargetime()
	else
		incoming = expected_enemy_strike()
		at = rhythm_expected_at
	if(!incoming?.masteritem || !melee_intent(incoming, incoming.masteritem) || incoming.masteritem != enemy.get_active_held_item() || !visible_melee_weapon(enemy, incoming.masteritem) || isnull(at))
		return
	var/datum/status_effect/buff/clash/limbguard/guard_type = /datum/status_effect/buff/clash/limbguard
	var/lead = at - world.time
	if(lead < (starting ? initial(guard_type.start_delay) + world.tick_lag : 0) || lead > (starting ? 1.2 SECONDS : 0.3 SECONDS))
		return
	var/repeated = preferred_shield_zone(require_repeat = TRUE)
	if(!repeated || (zone && repeated != zone) || !attack_lane_clear(enemy.loc, fighter.loc, incoming, enemy, fighter))
		return
	// 若同一来招允许在结算时直接交缠，保留共享战技冷却。这里只比较资格，不提前切瞄点。
	if(starting && !dummy_level && length(bind_contacts) >= 2 && expected_bind_zone(fighter.has_status_effect(/datum/status_effect/debuff/vulnerable)))
		var/impact = at + (has_swing_delay(incoming) ? incoming.swingdelay : 0)
		if(!bind_preparation_block(incoming, FALSE, impact))
			return
	return at + world.tick_lag

/datum/z121_ai_fight/proc/plan_rest_shield(datum/status_effect/buff/clash/limbguard/guard, deadline)
	guard.z121_rest_until = deadline
	rest_shield_choices++
	dummy_record?.event("盾护回气", "[parse_zone(guard.protected_zone)]，仅等本轮来招")

/datum/z121_ai_fight/proc/rest_shield_reserve()
	var/datum/intent/incoming
	if(!is_searching() && can_observe_enemy())
		incoming = observed_charge_threat() || expected_enemy_strike()
	return 2 * last_defense_budget(incoming) + 1

// 护位维持会持续推迟回气。原生允许收盾时，只为即将结算的一击短暂保留，走位照常进行。
/datum/z121_ai_fight/proc/review_rest_shield()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	if(QDELETED(guard) || world.time < fighter.toggle_timer)
		return
	var/remaining = (recovering_stamina && guard.z121_rest_until) ? rest_shield_reserve() : defense_reserve(0)
	if(!guard.is_active || evading || warned_turfs[fighter.loc] || !can_spend_stamina(1, remaining) || (guard.z121_rest_until && world.time > guard.z121_rest_until))
		lower_prepared_guard()
		return
	// 预计命中和本轮决策可能同拍，避免在原生结算前抢先解除护位。
	if(guard.z121_rest_until && world.time >= guard.z121_rest_until - world.tick_lag)
		return
	var/deadline = rest_shield_contact(guard.protected_zone, FALSE)
	if(!deadline)
		lower_prepared_guard()
	else if(!guard.z121_rest_until)
		plan_rest_shield(guard, deadline)

// 只用已见装备、朝向和攻击线。长兵能隔格出招，短兵可按已观察到的脚步预判进入距离。
/datum/z121_ai_fight/proc/shield_threat(delay)
	if(!enemy.cmode || enemy.incapacitated() || !(enemy.dir & get_dir(enemy, fighter)) || retreating_enemy())
		return FALSE
	var/turf/from = enemy.loc
	if(delay && can_follow_footsteps())
		var/turf/next = forecast_enemy_tile(delay)
		if(next && get_dist(next, fighter) < get_dist(from, fighter))
			from = next
	var/obj/item/weapon = enemy.get_active_held_item()
	if(!weapon)
		return from.Adjacent(fighter.loc, fighter, enemy)
	if(weapon.obj_broken || !weapon.alpha || weapon.invisibility > fighter.see_invisible || (weapon.altgripped && !weapon.can_see_altgrip_name(fighter, enemy)))
		return FALSE
	for(var/datum/intent/intent as anything in enemy.possible_a_intents)
		if(melee_intent(intent, weapon) && attack_lane_clear(from, fighter.loc, intent, enemy, fighter))
			return TRUE
	return FALSE

/datum/z121_ai_fight/proc/shield_blocker(obj/item/weapon, obj/item/rogueweapon/shield/shield, hand, reserve, opening)
	if(!weapon || istype(weapon, /obj/item/rogueweapon/shield) || weapon.wielded || weapon.obj_broken || shield.wielded || shield.obj_broken || !istype(shield.special, /datum/special_intent/limbguard))
		return "装备受限"
	var/other = hand == fighter.active_hand_index ? fighter.get_inactive_hand_index() : fighter.active_hand_index
	if(!fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand) || !usable_melee_index(other))
		return "手臂受限"
	if(pressed_intent || releasing || fighter.z121_attack_held() || fighter.is_swinging() || fighter.doing || fighter.pulledby || fighter.pulling || fighter.incapacitated() || fighter.restrained() || fighter.notransform || fighter.has_status_effect(/datum/status_effect/buff/clash))
		return "自身动作受限"
	var/cost = special_cost_or_reason(shield.special, shield, reserve, 0)
	if(!isnum(cost))
		return cost
	if(world.time < max(fighter.toggle_timer, counter_hand_ready_at(hand)))
		return "换手或点击冷却"
	if(evading || warned_turfs[fighter.loc])
		return "已有预警"
	if(enemy_hand_may_answer() || (enemy_attack_pending() && !observed_charge_threat()))
		return "对手已出手或副手可反击"
	if(pursuit_time_left() || guard_reply_available() || own_feint_active())
		return "优先追击破绽"
	var/datum/status_effect/buff/clash/limbguard/guard_type = /datum/status_effect/buff/clash/limbguard
	var/delay = initial(guard_type.start_delay) + world.tick_lag
	var/datum/intent/incoming = observed_charge_threat()
	if(incoming && windup_seen_at + incoming.get_chargetime() <= world.time + delay)
		return "蓄力来招将至"
	if(!shield_threat(delay))
		return "无近战威胁或对手后撤"
	if(expected_enemy_strike() ? rhythm_expected_at < world.time + delay : (opening && opening < delay))
		return "来不及生效"

// 预选不换手。主手能稳定造成实伤时先打，当前反击只能磨甲或够不到时仍可布防。
/datum/z121_ai_fight/proc/try_offhand_shield(opening, reserve, list/direct)
	if(isnull(shield_round_at) || shield_round_used || weapon_before_shield || prepared_guard || world.time >= shield_round_at + 12 SECONDS)
		return FALSE
	var/obj/item/weapon = fighter.get_active_held_item()
	var/obj/item/rogueweapon/shield/shield = fighter.get_inactive_held_item()
	if(!istype(shield))
		return shield_declined("装备受限")
	if(direct?["shin_chase"] && !direct["step"] && !direct["start_delay"])
		return shield_declined("优先胫部突刺限制后撤")
	var/hand = fighter.get_inactive_hand_index()
	var/reason = shield_blocker(weapon, shield, hand, reserve, opening)
	if(reason)
		return shield_declined(reason)
	var/zone = planned_shield_zone()
	if(!zone)
		return shield_declined("护位证据不足")
	if(!shield_round_available)
		shield_declined(null)
		note_shield_skill(shield)
		recap_shield_available++
		shield_round_available = TRUE
	var/hold_for_pressure = FALSE
	if(direct && !direct["feint"] && !direct["step"] && !direct["start_delay"])
		if(direct["special"])
			hold_for_pressure = sustained_shield_pressure(zone)
			if(!hold_for_pressure && valuable_art(direct))
				return shield_declined(direct["control_followup"] ? "优先控制战技接追击" : "优先实伤或多目标战技")
		else if(secure_strike(direct))
			return shield_declined("优先可靠实伤")
	var/evidence = shield_evidence_label(zone)
	stop_short_chase()
	if(!validate() || react_to_warnings())
		return TRUE
	if(fighter.get_active_held_item() != weapon || fighter.get_inactive_held_item() != shield || shield_blocker(weapon, shield, hand, reserve, opening_time_left()))
		return shield_declined("换手条件变化")
	hands_changed = TRUE
	weapon_before_shield = WEAKREF(weapon)
	raised_offhand_shield = WEAKREF(shield)
	var/revision = vision_revision
	if(!fighter.swap_hand(hand))
		weapon_before_shield = null
		raised_offhand_shield = null
		shield_round_used = TRUE
		return shield_declined("换手失败")
	if(!validate() || revision != vision_revision)
		return TRUE
	var/prior_mode = fighter.rmb_intent?.type
	if(fighter.get_active_held_item() == shield && fighter.get_inactive_held_item() == weapon && !shield_blocker(weapon, shield, hand, reserve, opening_time_left()) && zone == planned_shield_zone())
		var/list/plan = list("special" = shield.special, "weapon" = shield, "target" = enemy, "utility" = TRUE, "zone" = zone)
		try_weapon_special(reserve, opening, plan)
	if(QDELETED(src) || revision != vision_revision)
		return TRUE
	// 一轮来招至多尝试一次换手。原生拒绝发动时，下一拍仍能继续常规进攻。
	shield_round_used = TRUE
	if(prepared_guard?.shield_origin == shield)
		if(hold_for_pressure && direct?["stationary_special"])
			note_stationary_option("持续受伤，优先盾护")
		shield_declined(null)
		recap_shield_zones[parse_zone(prepared_guard.protected_zone)]++
		var/choice = hold_for_pressure ? "持续受伤，优先盾护" : (direct?["special"] ? "放弃低收益战技" : "同部位受击且预计再攻")
		recap_shield_choices[choice]++
		dummy_record?.event("举盾", "[evidence]·[choice]")
		interrupt_counter_setup("提前举盾")
	else
		shield_declined("原生发动未成功")
	restore_shield_hand()
	if(!QDELETED(src) && validate())
		if(prior_mode && istype(fighter.rmb_intent, /datum/rmb_intent/strong))
			apply_attack_mode(prior_mode)
		schedule_extra_turn(urgent = TRUE)
	return TRUE

// 普攻换回原武器不会解除部位防护。只还原本次临时换手，装备改变时不抢占新手位。
/datum/z121_ai_fight/proc/restore_shield_hand()
	if(!weapon_before_shield)
		return
	var/obj/item/weapon = weapon_before_shield.resolve()
	var/obj/item/shield = raised_offhand_shield?.resolve()
	weapon_before_shield = null
	raised_offhand_shield = null
	if(!weapon || !shield || !has_control() || fighter.get_active_held_item() != shield || fighter.get_inactive_held_item() != weapon || shield.wielded)
		return
	if(!fighter.swap_hand(fighter.get_inactive_hand_index()))
		needs_backup_hand = TRUE

// 护位与普攻、寻路并行。短暂转身不浪费盾势，持续脱离攻击线后按原生流程收盾。
/datum/z121_ai_fight/proc/handle_offhand_shield()
	if(length(recent_shield_hits))
		var/datum/source = active_attack_source()
		for(var/datum/z121_shield_hit/hit as anything in recent_shield_hits)
			if(hit.attack_source != source || world.time >= hit.at + 12 SECONDS || hit.part_ref.resolve() != fighter.get_bodypart(hit.zone))
				recent_shield_hits -= hit
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	if(!guard)
		return
	var/obj/item/shield = guard.shield_origin
	if(QDELETED(guard) || guard.owner != fighter || QDELETED(shield) || shield.obj_broken || !(shield in fighter.held_items) || !fighter.get_bodypart(guard.protected_zone))
		lower_prepared_guard()
		return
	note_shield_active(guard)
	var/hand = fighter.get_held_index_of_item(shield)
	if(!fighter.has_hand_for_held_index(hand, TRUE) || fighter.check_arm_grabbed(hand) || fighter.pulledby || fighter.incapacitated() || fighter.restrained())
		lower_prepared_guard()
		return
	if(recovering_stamina || guard.z121_rest_until)
		review_rest_shield()
		return
	if(shield_threat(0) || enemy_attack_pending())
		shield_quiet_since = null
	else if(isnull(shield_quiet_since))
		shield_quiet_since = world.time
	if(world.time >= fighter.toggle_timer && ((!isnull(shield_quiet_since) && world.time >= shield_quiet_since + 0.8 SECONDS) || !can_spend_stamina(0, defense_reserve(0) + fighter.max_stamina * 0.05)))
		lower_prepared_guard()

/datum/z121_ai_fight/proc/reset_shield_contact()
	reset_bind_evidence()
	bait_contacts.Cut()
	bait_round_hit = FALSE
	lower_prepared_guard()
	// 失联也可能在挥击校验信号内发生。原生换手可能挂起，不能在信号栈里等待。
	if(weapon_before_shield)
		INVOKE_ASYNC(src, PROC_REF(restore_shield_hand))
	recent_shield_hits.Cut()
	pending_shield_hit = null
	shield_hit_part = null
	shield_root = null
	shield_round_at = null
	shield_punch_at = null

/datum/z121_ai_fight/proc/lower_prepared_guard()
	var/datum/status_effect/buff/clash/limbguard/guard = prepared_guard
	if(!QDELETED(guard) && guard.owner == fighter && fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard) == guard)
		guard.remove_self()
	prepared_guard = null
	shield_quiet_since = null

// 只认本次会话建立的护位和原生拦截返回值。原生过程会在返回前移除盾势。
/datum/status_effect/buff/clash/limbguard/proc/z121_shield_observer(mob/living/defender, mob/attacker)
	var/datum/z121_ai_fight/session = defender?.z121_combat_ai
	if(session && owner == defender && session.prepared_guard == src && istype(shield_origin, /obj/item/rogueweapon/shield) && isliving(attacker))
		return session

/datum/status_effect/buff/clash/limbguard/process_attack(mob/living/parent, mob/living/target, mob/user, obj/item/I, zone_override)
	var/datum/z121_ai_fight/attacking = user?.z121_combat_ai
	var/entry = attacking?.match_guard_entry(target, I)
	var/datum/z121_ai_fight/session = z121_shield_observer(target, user)
	var/datum/z121_incoming_round/intercept = session?.intercept_snapshot(user, I)
	var/revision = session?.vision_revision
	var/atom/prior = session?.enemy == user && session?.can_observe_enemy() ? session.pursuit_marker(/datum/status_effect/debuff/exposed) : null
	var/mob/living/attacker = user
	var/datum/z121_dummy_safety/counter = istype(attacker) ? attacker.z121_dummy_safety?.enter_counter(target) : null
	var/spent_before = session?.fighter?.stamina
	. = ..()
	counter?.leave_counter()
	if((. & COMPONENT_NO_ATTACK) && !QDELETED(session))
		session.confirm_shield_intercept(revision, prior, attacker, spent_before, intercept)
	if((. & COMPONENT_NO_ATTACK) && entry && !QDELETED(attacking))
		attacking.confirm_enemy_shield(entry)

/datum/status_effect/buff/clash/limbguard/process_bite(mob/living/parent, mob/user)
	var/datum/z121_ai_fight/session = z121_shield_observer(parent, user)
	var/revision = session?.vision_revision
	var/atom/prior = session?.enemy == user && session?.can_observe_enemy() ? session.pursuit_marker(/datum/status_effect/debuff/exposed) : null
	var/mob/living/attacker = user
	var/datum/z121_dummy_safety/counter = istype(attacker) ? attacker.z121_dummy_safety?.enter_counter(parent) : null
	var/spent_before = session?.fighter?.stamina
	. = ..()
	counter?.leave_counter()
	if((. & COMPONENT_HAND_NO_ATTACK) && !QDELETED(session))
		session.confirm_shield_intercept(revision, prior, attacker, spent_before)

/datum/status_effect/buff/clash/limbguard/process_touch(mob/living/carbon/human/parent, mob/living/carbon/human/attacker, mob/living/carbon/human/defender)
	var/datum/z121_ai_fight/attacking = attacker?.z121_combat_ai
	var/entry = attacking?.match_guard_entry(defender, null)
	var/datum/z121_ai_fight/session = z121_shield_observer(defender, attacker)
	var/datum/z121_incoming_round/intercept = session?.intercept_snapshot(attacker)
	var/revision = session?.vision_revision
	var/atom/prior = session?.enemy == attacker && session?.can_observe_enemy() ? session.pursuit_marker(/datum/status_effect/debuff/exposed) : null
	var/datum/z121_dummy_safety/counter = attacker?.z121_dummy_safety?.enter_counter(defender)
	. = ..()
	counter?.leave_counter()
	if((. & COMPONENT_HAND_NO_ATTACK) && !QDELETED(session))
		session.confirm_shield_intercept(revision, prior, attacker, intercept = intercept)
	if((. & COMPONENT_HAND_NO_ATTACK) && entry && !QDELETED(attacking))
		attacking.confirm_enemy_shield(entry)

/datum/z121_ai_fight/proc/confirm_shield_intercept(revision, atom/prior, mob/living/attacker, spent_before, datum/z121_incoming_round/intercept)
	// 徒手接触也会返回拦截成功，却没有回耐。只核对原生持械、撕咬回执前后的实际差值。
	if(!isnull(spent_before) && !QDELETED(fighter) && spent_before > fighter.stamina)
		var/restored = spent_before - fighter.stamina
		rest_shield_refunds++
		rest_shield_restored += restored
		note_defense_refund(attacker, "盾护", restored)
	dummy_record?.guard_intercept()
	dummy_record?.defended("盾护")
	group_defended(attacker)
	if(intercept && revision == vision_revision)
		confirm_incoming_round(attacker, "盾护", intercept)
	if(revision != vision_revision || attacker != enemy || !has_control() || !can_observe_enemy())
		return
	recap_shield_blocks++
	finish_exchange("盾护")
	confirmed_enemy_attack()
	discard_enemy_opening()
	var/atom/exposed = pursuit_marker(/datum/status_effect/debuff/exposed)
	var/rooted = !isnull(new_root_attempt) && new_root_attempt == world.time && confirm_visible_root(world.time + 3 SECONDS, TRUE)
	if(rooted)
		shield_root = stable_marker
	if(exposed && exposed != prior)
		record_guard_opening(enemy)
		if(counter_window)
			counter_window.shield_reply = TRUE
	// 定身只保证距离。只在确实失去行动能力时使用硬控判断，不读取对方点击冷却。
	if(!(enemy.mobility_flags & MOBILITY_USE) && enemy.incapacitated(ignore_restraints = TRUE))
		control_until = world.time + 2 SECONDS
		control_seen_at = world.time
	if((exposed && exposed != prior) || rooted)
		recap_shield_reprisals++
	schedule_extra_turn(urgent = TRUE)

#include "ai_fight_shield_recap.dm"
