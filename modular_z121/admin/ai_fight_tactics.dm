/datum/z121_ai_fight
	var/original_zone
	var/original_aimheight
	var/ai_zone
	var/attacker_standing_when_aimed
	var/target_standing_when_aimed
	var/previous_rmb
	var/next_special_check = 0
	var/observed_step_at
	var/observed_step_dir
	var/previous_step_dir
	var/observed_step_interval
	var/straight_steps = 0
	var/alternating_steps = FALSE
	var/special_recovery_until = 0
	var/recovering_stamina = FALSE
	var/list/recent_attack_intents = list()
	var/datum/special_intent/started_special
	var/datum/status_effect/buff/clash/limbguard/prepared_guard

// 留下四分之一耐力兜底，再按眼前可能用到的防御留出开销。
/datum/z121_ai_fight/proc/defense_reserve(opening)
	var/minimum = fighter.max_stamina * 0.25
	var/allowance = BASE_PARRY_STAMINA_DRAIN
	var/datum/intent/incoming = enemy.used_intent
	var/winding_up = enemy.atkswinging || enemy.is_swinging()
	if(opening && fighter.mob_can_parry && !fighter.pulledby && !fighter.pulling && !HAS_TRAIT(fighter, TRAIT_NODEF) && !HAS_TRAIT(fighter, TRAIT_CHUNKYFINGERS))
		for(var/obj/item/rogueweapon/shield/shield in fighter.held_items)
			if(!shield.obj_broken && shield.can_parry)
				return minimum
	if(!opening && winding_up && incoming && !incoming.tranged && !incoming.no_attack && get_dist(fighter, enemy) <= incoming.reach + 1)
		if(incoming.masteritem?.wbalance == WBALANCE_HEAVY || incoming.swingdelay >= 0.8 SECONDS || !incoming.parriable_intent)
			allowance += 8 // 原生闪避的基础耗费，实际消耗仍由 do_dodge 结算。
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		allowance = ceil(allowance * 1.5)
	return min(minimum + allowance, fighter.max_stamina * 0.5)

// stamina 记录已经花掉的耐力。不同的停手、复攻阈值防止在储备线上来回切换。
/datum/z121_ai_fight/proc/should_conserve_stamina(reserve)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return FALSE
	var/available = fighter.max_stamina - fighter.stamina
	// 持盾等到确定的空当时，可以提前结束回气；这次出手本身仍须付得起。
	var/resume_margin = reserve <= fighter.max_stamina * 0.25 ? 0.10 : 0.30
	if(available <= reserve + fighter.max_stamina * 0.05)
		recovering_stamina = TRUE
	else if(available >= reserve + fighter.max_stamina * resume_margin)
		recovering_stamina = FALSE
	if(recovering_stamina && prepared_guard)
		lower_prepared_guard()
	return recovering_stamina

/datum/z121_ai_fight/proc/can_spend_stamina(cost, reserve)
	if(HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		return TRUE
	// 过热时按原生额外耗费向上预留；体质减耗仍由 stamina_add 实际结算。
	if(fighter.bodytemperature > BODYTEMP_HEAT_LEVEL_ONE_MAX)
		cost = ceil(cost * 1.5)
	return fighter.max_stamina - fighter.stamina - cost >= reserve

/datum/z121_ai_fight/proc/attack_cost(datum/intent/intent, obj/item/weapon, mode)
	var/cost = intent.releasedrain
	mode = mode || fighter.rmb_intent?.type
	var/strong = ispath(mode, /datum/rmb_intent/strong)
	var/swift = ispath(mode, /datum/rmb_intent/swift)
	if(!weapon && (strong || swift))
		cost = ceil(cost * 6)
	else if(weapon && (strong || (swift && intent.clickcd > CLICK_CD_INTENTCAP)))
		cost += EXTRA_STAMDRAIN_SWIFSTRONG
	return cost + intent.misscost + intent.chargedrain

// 第三击通过原生换手直接跟出另一击；选招时按即将使用的那只手核对双持资格。
/datum/z121_ai_fight/proc/planned_paired_intent(obj/item/weapon, swapping, delay = 0)
	if(!HAS_TRAIT(fighter, TRAIT_DUALWIELDER) || fighter.dualwield_processing || fighter.dualwield_attack_count < 2 || world.time + delay >= fighter.dualwield_resets_in)
		return
	var/obj/item/other = swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item()
	if(weapon)
		if(!fighter.can_dualwield(weapon, other) || fighter.check_arm_grabbed(swapping ? fighter.active_hand_index : fighter.get_inactive_hand_index()))
			return
	else if(other)
		return
	return swapping ? fighter.a_intent : fighter.o_intent

/datum/z121_ai_fight/proc/next_attack_cost(datum/intent/intent, obj/item/weapon, swapping = FALSE, mode, delay = 0)
	var/cost = attack_cost(intent, weapon, mode)
	var/datum/intent/paired_intent = planned_paired_intent(weapon, swapping, delay)
	if(paired_intent)
		cost += 3 + attack_cost(paired_intent, swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item(), mode)
	return cost

/datum/z121_ai_fight/proc/attack_windup(datum/intent/intent)
	var/charge = intent.get_chargetime()
	return charge + (charge ? SSfastprocess.wait : 0) + (intent.swingdelay_type ? intent.swingdelay : 0)

/datum/z121_ai_fight/proc/usable_attack_intent(datum/intent/intent, obj/item/weapon, swapping = FALSE, check_cleave = TRUE)
	if(!melee_intent(intent, weapon))
		return FALSE
	if(!intent.allow_offhand && ((swapping ? fighter.get_active_held_item() : fighter.get_inactive_held_item()) || fighter.get_num_arms(FALSE) < 2))
		return FALSE
	if(check_cleave && intent.cleave && intent.cleave.count_cleave_targets(fighter, enemy, intent.cleave.get_cleave_turfs(fighter, get_turf(enemy))))
		return FALSE
	return TRUE

/datum/z121_ai_fight/proc/can_afford_attack(mode)
	var/datum/intent/intent = fighter.a_intent
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!usable_attack_intent(intent, weapon))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) && !enemy.has_status_effect(/datum/status_effect/buff/clash))
		// 带架势主动砍击会触发 bad_guard，额外损失整条耐力的两成。
		return FALSE
	if(can_spend_stamina(next_attack_cost(intent, weapon, mode = mode), defense_reserve(opening_time_left())))
		return TRUE
	recovering_stamina = TRUE
	return FALSE

// 只在原生武器或空手攻击流程开始时计数，反复寻路、预选或取消蓄力不会改变下一招。
/datum/z121_ai_fight/proc/record_attack_intent(mob/living/attacker, atom/victim, secondary_arg, obj/item/weapon)
	SIGNAL_HANDLER
	if(victim != enemy || !begin_attack_outcome(attacker.used_intent, weapon))
		return
	recap_intents[attacker.used_intent.name]++
	if(attacker.rmb_intent)
		recap_attack_modes[attacker.rmb_intent.name]++
	if(ishuman(victim))
		recap_aim[parse_zone(attacker.zone_selected)]++
	var/datum/z121_melee_attempt/attempt = new
	if(counter_window && world.time < counter_window.deadline && world.time >= feint_opening_until && opening_time_left())
		attempt.counter_window = counter_window
		if(!counter_window.attacked)
			counter_window.attacked = TRUE
			recap_counter_attacked++
	attempt.intent_type = attacker.used_intent.type
	attempt.weapon_ref = weapon ? WEAKREF(weapon) : null
	recent_attack_intents += attempt
	if(length(recent_attack_intents) > 4)
		recent_attack_intents.Cut(1, 2)

// 先比较够得着的招式。每一种用自己的伤害类型和穿甲估计最合适的部位。
/datum/z121_ai_fight/proc/select_attack_intent(distance, threatened, opening, reserve, list/attack_aim, other_hand_ready)
	var/index = rank_attack_intents(fighter.possible_a_intents, fighter.get_active_held_item(), distance, threatened, opening, reserve, attack_aim, other_hand_ready, list())
	if(!index)
		return FALSE
	var/datum/intent/selected = fighter.possible_a_intents[index]
	if(fighter.a_intent != selected || fighter.used_intent != selected)
		hands_changed = TRUE
		fighter.rog_intent_change(index)
	return fighter.a_intent == selected && fighter.used_intent == selected

// 预估主、副手时共用普攻的精度、距离、耐力和姿态评分，不临时换手或改变瞄准区。
/datum/z121_ai_fight/proc/rank_attack_intents(list/intents, obj/item/weapon, distance, threatened, opening, reserve, list/attack_aim, other_hand_ready, list/armor_by_type, swapping = FALSE, start_after = 0, require_contact = FALSE)
	var/best_index = 0
	var/best_score = -INFINITY
	var/best_gap = INFINITY
	var/list/candidate_aim = list()
	var/list/modes = normal_attack_modes()
	require_contact = require_contact || guard_reply_available()
	var/adapt_to = repeated_result(last_result) ? last_result : null
	for(var/index in 1 to length(intents))
		var/datum/intent/candidate = intents[index]
		if(!usable_attack_intent(candidate, weapon, swapping))
			continue
		var/gap = max(0, distance - candidate.reach)
		if(opening && (gap || (distance && !attack_lane_clear(fighter.loc, enemy.loc, candidate))))
			continue
		if(gap > best_gap)
			continue
		var/windup = attack_windup(candidate)
		if(opening && windup >= opening)
			continue
		if(require_contact && !strong_reply_reaches(candidate, start_after + windup))
			continue
		var/score = score_attack_modes(candidate, distance, windup, opening, reserve, modes, armor_by_type, candidate_aim, other_hand_ready, swapping, start_after)
		if(isnull(score))
			continue
		var/outside_effective_range = range_penalty(candidate, distance)
		if(outside_effective_range)
			score *= 0.5
		if(!opening && threatened)
			score /= 1 + windup
		if(adapt_to == "parry" && !candidate.parriable_intent)
			score *= 4
		if(adapt_to == "dodge")
			score *= (candidate.dodgeable_intent ? 1 : 4) / (1 + windup / CLICK_CD_FAST)
		if(adapt_to == "range")
			score *= (1 + clamp(candidate.reach - distance, 0, 2)) / (1 + windup / CLICK_CD_FAST)
		var/time_to_hit = windup + start_after
		if(!gap && time_to_hit && !isnull(observed_step_at))
			var/turf/expected = forecast_enemy_tile(time_to_hit)
			if(!expected || get_dist(fighter, expected) > candidate.reach)
				score /= 1 + time_to_hit
			else if(expected != enemy.loc)
				score /= 1 + time_to_hit / CLICK_CD_MELEE
		if(!candidate_aim["zone"])
			var/rating = isanimal(enemy) ? animal_armor_rating(weapon ? candidate.blade_class : candidate.item_d_type) : null
			score *= attack_repetition_weight(candidate, null, distance, rating)
		if(gap < best_gap || score > best_score)
			best_score = score
			best_index = index
			best_gap = gap
			attack_aim["zone"] = candidate_aim["zone"]
			attack_aim["mode"] = candidate_aim["mode"]
			attack_aim["strong_reply"] = candidate_aim["strong_reply"]
			attack_aim["score"] = score
			attack_aim["windup"] = windup
	return best_index

// 只记实际发动的近四击。遇到同一把武器的新失手、护甲变化或距离变化，旧成绩不再保护该招。
/datum/z121_melee_attempt
	var/intent_type
	var/datum/weakref/weapon_ref
	var/zone
	var/distance
	var/rating
	var/damage_confirmed_at
	var/damage_generation
	var/damage_type
	var/damage_before
	var/armor_key
	var/datum/weakref/part_ref

/datum/z121_ai_fight/proc/attack_repetition_weight(datum/intent/intent, zone, distance, rating)
	var/datum/weakref/weapon_ref = intent.masteritem ? WEAKREF(intent.masteritem) : null
	var/weight = 1
	var/matching_context = !isnull(rating)
	for(var/i = length(recent_attack_intents), i >= 1, i--)
		var/datum/z121_melee_attempt/attempt = recent_attack_intents[i]
		if(attempt.intent_type != intent.type || attempt.weapon_ref != weapon_ref)
			continue
		if(isnull(attempt.damage_confirmed_at) || world.time >= attempt.damage_confirmed_at + 8 SECONDS || attempt.zone != zone || attempt.distance != distance || attempt.rating != rating)
			matching_context = FALSE
		if(!matching_context)
			weight *= 0.6
	return weight

/datum/z121_ai_fight/proc/animal_armor_rating(damage_type)
	var/mob/living/simple_animal/opponent = enemy
	if(opponent.bbarding && !opponent.bbarding.obj_broken)
		return opponent.bbarding.armor.getRating(damage_type)
	return 0

// 与原生护甲结算取同一套覆盖层。只读取防护等级，避免试算时损耗护甲或消耗破绽。
/datum/z121_ai_fight/proc/armor_rating(mob/living/carbon/human/opponent, zone, damage_type)
	if(!(damage_type in ARMOR_DR_TYPES))
		var/obj/item/clothing/armor = opponent.get_best_worn_armor(zone, damage_type)
		return armor ? armor.armor.getRating(damage_type) : 0
	var/list/layers = (damage_type in ARMOR_DR_ABSORB_TYPES) ? opponent.get_ordered_coverage_layers(zone, damage_type) : opponent.get_best_worn_armor_layered(zone, damage_type)
	var/rating = 0
	for(var/obj/item/clothing/layer as anything in layers)
		rating = max(rating, layers[layer])
	if(length(layers) && (damage_type in ARMOR_DR_RESIST_TYPES))
		rating = max(1, rating)
	return rating

// 估计 resolve_aimed_zone 的命中机会。选点时不调用原生掷骰，避免提前产生随机结果或提示。
/datum/z121_ai_fight/proc/aim_accuracy_bonus(skill_level, obj/item/weapon, datum/intent/intent, exposed, mode)
	var/perception = fighter.STAPER - 10
	var/bonus = skill_level * ACC_SKILL_BONUS_PER_LEVEL
	bonus += perception > 0 ? min(perception * ACC_PER_BONUS_PER_POINT, ACC_PER_BONUS_CAP) : perception * ACC_PER_PENALTY_PER_POINT
	if(HAS_TRAIT(fighter, TRAIT_CURSE_RAVOX))
		bonus -= 40
	var/datum/status_effect/debuff/magical_blindness/blindness = fighter.has_status_effect(/datum/status_effect/debuff/magical_blindness)
	if(blindness)
		bonus -= blindness.effect_strength * 5
	if(enemy.pulledby || enemy.pulling)
		bonus += enemy.pulledby?.grab_state > GRAB_PASSIVE ? ACC_AGGRESSIVE_GRAB_BONUS : ACC_GRABBED_BONUS
	if(!(enemy.mobility_flags & MOBILITY_STAND))
		bonus += ACC_PRONE_TARGET_BONUS
	if(exposed)
		bonus += ACC_OPENED_TARGET_BONUS
	if(!intent)
		return bonus
	bonus += intent.accuracy_modifier
	switch(intent.blade_class)
		if(BCLASS_STAB)
			bonus += ACC_STAB_BONUS
		if(BCLASS_PICK)
			bonus += ACC_PICK_BONUS
		if(BCLASS_CUT)
			bonus += ACC_CUT_BONUS
	if(weapon ? weapon.wlength == WLENGTH_SHORT : intent.unarmed)
		bonus += ACC_SHORT_WEAPON_BONUS
	mode = mode || fighter.rmb_intent?.type
	if(ispath(mode, /datum/rmb_intent/aimed))
		bonus += ACC_AIMED_BONUS
	else if(ispath(mode, /datum/rmb_intent/swift))
		bonus -= ACC_SWIFT_PENALTY
	return bonus

/datum/z121_ai_fight/proc/aim_hit_chance(zone, bonus, datum/intent/intent, datum/special_intent/special)
	if(zone == BODY_ZONE_CHEST)
		return 100
	var/major_zone = check_zone(zone) == zone
	if(istype(special, /datum/special_intent/side_sweep))
		return (major_zone && fighter.STAPER >= 11) ? 100 : 33
	if(major_zone)
		bonus += ACC_MAJOR_ZONE_BONUS
	else if(intent && (intent.blade_class == BCLASS_BLUNT || intent.blade_class == BCLASS_SMASH))
		bonus -= ACC_BLUNT_PRECISE_PENALTY
	if(check_face_subzone(zone) && enemy.mind)
		bonus -= ACC_FACE_SUBZONE_PENALTY
	if(HAS_TRAIT(fighter, TRAIT_CIVILIZEDBARBARIAN) && (zone == BODY_ZONE_L_LEG || zone == BODY_ZONE_R_LEG))
		bonus += ACC_PRONE_TARGET_BONUS
	if(!(fighter.mobility_flags & MOBILITY_STAND) && (check_zone(zone) in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
		bonus += ACC_PRONE_ATTACKER_LEG_BONUS
	return clamp(bonus + enemy.get_zone_melee_hit_bonus(zone), ACC_MIN, ACC_MAX)

/datum/z121_ai_fight/proc/zone_armor_ratings(damage_type)
	var/mob/living/carbon/human/opponent = enemy
	var/list/ratings = list()
	for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
		var/list/zones = list(part.body_zone) | part.subtargets
		for(var/zone in zones)
			// 兽形下身的左右腿已在 subtargets 中，直接瞄准下身会随机选腿。
			if(zone != BODY_ZONE_TAUR && isnull(ratings[zone]))
				ratings[zone] = armor_rating(opponent, zone, damage_type)
	return ratings

// 原生 lying_attack_check 直接读取当前选区，失败时会向玩家发消息。预选按同样规则只读比较。
/datum/z121_ai_fight/proc/posture_allows_zone(zone, obj/item/weapon)
	var/static/list/major_zones = list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
	var/static/list/standing_subzones = list(
		BODY_ZONE_PRECISE_GROIN, BODY_ZONE_PRECISE_STOMACH, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND,
		BODY_ZONE_PRECISE_NECK, BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE, BODY_ZONE_PRECISE_EARS,
		BODY_ZONE_PRECISE_SKULL, BODY_ZONE_PRECISE_NOSE, BODY_ZONE_PRECISE_MOUTH,
	)
	var/static/list/prone_short_zones = list(
		BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_L_HAND, BODY_ZONE_PRECISE_R_HAND,
		BODY_ZONE_PRECISE_GROIN, BODY_ZONE_PRECISE_STOMACH, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG,
		BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT,
	)
	if(!(enemy.mobility_flags & MOBILITY_STAND) || (weapon && weapon.wlength > WLENGTH_NORMAL))
		return check_zone(zone) in major_zones
	if(!(fighter.mobility_flags & MOBILITY_STAND))
		if(weapon)
			return zone in prone_short_zones
		return zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_L_FOOT, BODY_ZONE_PRECISE_R_FOOT)
	if(zone == BODY_ZONE_PRECISE_L_FOOT || zone == BODY_ZONE_PRECISE_R_FOOT)
		return !weapon && HAS_TRAIT(fighter, TRAIT_CIVILIZEDBARBARIAN)
	return (zone in major_zones) || (zone in standing_subzones)

// 返回招式在最佳部位的收益权重；瞄准结果暂存在 aim，实际出手时才改角色的瞄准。
/datum/z121_ai_fight/proc/best_aim_weight(datum/intent/intent, list/armor_by_type, penetration, windup, opening, list/aim, datum/special_intent/special, mode, datum/intent/paired)
	var/obj/item/weapon = intent.masteritem
	// 原生空手（含爪击）按钝击结算护甲，武器按所选意图 afterchange 后的类型结算。
	var/damage_type = weapon ? intent.item_d_type : "blunt"
	var/blade_class = intent.blade_class
	if(special)
		if(istype(special, /datum/special_intent/side_sweep))
			damage_type = weapon?.d_type || "blunt"
			blade_class = BCLASS_CUT
		else if(istype(special, /datum/special_intent/quarterstaff_sweep) || istype(special, /datum/special_intent/arcyne_descent))
			damage_type = "blunt"
			blade_class = BCLASS_BLUNT
		else
			// 其他攻击战技有固定打击部位，或直接命中所选大部位并无视护甲。
			return 1
	var/list/ratings = armor_by_type[damage_type]
	if(!ratings)
		ratings = zone_armor_ratings(damage_type)
		armor_by_type[damage_type] = ratings
	// 实际打穿的部位也参与本次瞄准比较；同一轮的快击、精瞄等姿态共用这组战果。
	var/list/repetition = armor_by_type[intent]
	if(!special && length(recent_attack_intents) && !repetition)
		repetition = list()
		var/distance = get_dist(fighter, enemy)
		for(var/zone in ratings)
			repetition[zone] = attack_repetition_weight(intent, zone, distance, ratings[zone])
		armor_by_type[intent] = repetition
	var/skill = special?.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	var/skill_level = skill ? fighter.get_skill_level(skill) : SKILL_LEVEL_NONE
	var/exposed = enemy.has_status_effect(/datum/status_effect/debuff/exposed) || enemy.has_status_effect(/datum/status_effect/debuff/vulnerable)
	var/bonus = aim_accuracy_bonus(skill_level, weapon, special ? null : intent, exposed, mode)
	var/precision_value = max(0, skill_level - SKILL_LEVEL_APPRENTICE) * 0.15
	if(exposed || opening > max(0.7 SECONDS, windup))
		// 空当只影响 AI 愿意冒多大瞄准风险，实际命中率仍由原生战斗决定。
		precision_value += 0.65
	var/list/hit_values = list()
	var/can_penetrate = !special && (damage_type in ARMOR_DBLOCK_TYPES) && !(weapon?.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
	for(var/zone in ratings)
		var/rating = ratings[zone]
		var/value = 1
		if(zone == BODY_ZONE_CHEST || zone == BODY_ZONE_HEAD)
			value = 1.15
		else if(zone2covered(zone, FEET))
			// 只有足部的护甲差距足够大时才值得瞄，打倒后追打足部的收益更低。
			value = (enemy.mobility_flags & MOBILITY_STAND) ? 0.65 : 0.45
		if(rating)
			if(can_penetrate && penetration >= rating)
				if(damage_type == "piercing")
					value *= penetration == rating ? PEN_PASSTHROUGH_PROJ_EQUAL : PEN_PASSTHROUGH_PROJ_MORE
				else
					value *= PEN_PASSTHROUGH_MINIMUM + penetration * PEN_PASSTHROUGH_RATIO
			else
				// 无法穿透时仍可损耗护甲；同等命中机会下优先薄甲。
				value /= 1 + 2 * rating
		else if(precision_value)
			switch(zone)
				if(BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE)
					if(blade_class in GLOB.stab_bclasses)
						value *= 1 + precision_value
				if(BODY_ZONE_PRECISE_NECK)
					if(blade_class in GLOB.artery_bclasses)
						value *= 1 + precision_value
				if(BODY_ZONE_PRECISE_SKULL)
					if(blade_class in GLOB.fracture_bclasses)
						value *= 1 + precision_value
		if(ai_zone && (check_zone(ai_zone) == check_zone(zone) || (zone2covered(ai_zone, FEET) && zone2covered(zone, FEET))))
			value *= 0.85
		if(!special)
			value *= armor_feedback_weight(intent, zone, penetration)
		hit_values[zone] = value

	var/best_score = -1
	var/best_zone
	var/guarded_zone = armor_by_type["visible_shield_zone"]
	if(isnull(guarded_zone))
		guarded_zone = visible_shield_zone() || FALSE
		armor_by_type["visible_shield_zone"] = guarded_zone
	var/paired_bonus
	var/avoid_chest = !special && guarded_zone == BODY_ZONE_CHEST
	if(avoid_chest && paired)
		var/obj/item/other = paired.masteritem
		var/other_skill = other ? other.associated_skill : /datum/skill/combat/unarmed
		paired_bonus = aim_accuracy_bonus(other_skill ? fighter.get_skill_level(other_skill) : SKILL_LEVEL_NONE, other, paired, exposed, mode)
	for(var/zone in hit_values)
		// 精确命中失败后，原生结算落在对应大部位或胸部；分别计入这些部位的防护。
		var/parent = check_zone(zone)
		if(parent == guarded_zone)
			continue
		// 原生先检查瞄准区是否够得着，精确命中失败后仍可能落在对应大部位或胸部。
		if(!special && (!posture_allows_zone(zone, weapon) || (paired && !posture_allows_zone(zone, paired.masteritem))))
			continue
		var/chance = aim_hit_chance(zone, bonus, special ? null : intent, special)
		var/parent_chance = 0
		if(!istype(special, /datum/special_intent/side_sweep) && (zone == parent || fighter.STAPER >= 11))
			parent_chance = (100 - chance) * clamp(chance + fighter.STAPER - 10, 0, 100) / 100
		// 盾护胸时，精确判定和大部位补判都失败会落胸。只考虑至少四分之三机会避开护位的部位。
		if(avoid_chest)
			if(chance + parent_chance < 75)
				continue
			if(paired)
				var/other_chance = aim_hit_chance(zone, paired_bonus, paired)
				if(zone == parent || fighter.STAPER >= 11)
					other_chance += (100 - other_chance) * clamp(other_chance + fighter.STAPER - 10, 0, 100) / 100
				if(other_chance < 75)
					continue
		var/score = chance * hit_values[zone] + parent_chance * hit_values[parent]
		if(!avoid_chest)
			score += (100 - chance - parent_chance) * hit_values[BODY_ZONE_CHEST]
		if(repetition && !special)
			score *= repetition[zone]
		if(score > best_score || (score == best_score && zone == BODY_ZONE_CHEST))
			best_score = score
			best_zone = zone
	aim["zone"] = best_zone
	return best_zone ? best_score / 100 : 0

// 主手、副手都在松键前复查；姿势改变时，即使旧部位还够得着，也重新比较刚刚开放的弱点。
/datum/z121_ai_fight/proc/review_attack_zone(zone, mode)
	if(!iscarbon(enemy))
		return BODY_ZONE_CHEST
	var/mob/living/carbon/opponent = enemy
	var/datum/intent/intent = fighter.a_intent
	var/obj/item/weapon = intent.masteritem
	var/datum/intent/paired = planned_paired_intent(weapon, FALSE)
	var/attacker_standing = fighter.mobility_flags & MOBILITY_STAND
	var/target_standing = enemy.mobility_flags & MOBILITY_STAND
	var/changed = pressed_intent && (attacker_standing_when_aimed != attacker_standing || target_standing_when_aimed != target_standing)
	attacker_standing_when_aimed = attacker_standing
	target_standing_when_aimed = target_standing
	var/guarded_zone = visible_shield_zone()
	zone = zone || BODY_ZONE_CHEST
	if(!changed && guarded_zone != BODY_ZONE_CHEST && check_zone(zone) != guarded_zone && opponent.get_bodypart(zone) && posture_allows_zone(zone, weapon) && (!paired || posture_allows_zone(zone, paired.masteritem)))
		return zone
	if(!ishuman(opponent))
		for(var/obj/item/bodypart/part as anything in opponent.bodyparts)
			for(var/candidate in (list(part.body_zone) | part.subtargets))
				if(posture_allows_zone(candidate, weapon) && (!paired || posture_allows_zone(candidate, paired.masteritem)))
					return candidate
		return null
	var/penetration = range_penalty(intent, get_dist(fighter, enemy)) ? PEN_NONE : intent.penfactor
	var/list/aim = list()
	best_aim_weight(intent, list("visible_shield_zone" = (guarded_zone || FALSE)), penetration, attack_windup(intent), opening_time_left(), aim, mode = mode || fighter.rmb_intent?.type, paired = paired)
	return aim["zone"]

/datum/z121_ai_fight/proc/aim_at_zone(zone)
	// 普通怪物没有可比较的人形部位，回到躯干，不沿用管理员接管前的精确瞄准。
	ai_zone = zone || BODY_ZONE_CHEST
	if(ai_zone != fighter.zone_selected)
		fighter.select_zone(ai_zone)
		fighter.update_zone_selector_hud()

// 只从连续可见、正常走过的格子估计移动节奏。传送、击退、断开视线都会清掉旧方向。
/datum/z121_ai_fight/proc/observe_enemy_step(mob/living/source, atom/old_loc, direction, forced)
	SIGNAL_HANDLER
	if(forced || !isturf(old_loc) || !isturf(source.loc) || old_loc.z != source.z || get_dist(old_loc, source) != 1 || !can_observe_enemy() || !group_mindlink_visible(fighter, old_loc))
		straight_steps = 0
		observed_step_at = null
		return
	var/step_dir = get_dir(old_loc, source)
	// 普通角色的斜向 Move 走一个正交步，外层有时会为同一次内层 step 再发 Moved。
	if(direction && (direction & (direction - 1)) && step_dir != direction)
		return
	var/interval = world.time - observed_step_at
	if(!isnull(observed_step_at) && interval > 0 && interval <= 2 SECONDS)
		observed_step_interval = (straight_steps >= 2 || alternating_steps) ? (observed_step_interval + interval) / 2 : interval
		alternating_steps = step_dir == previous_step_dir && (observed_step_dir == turn(step_dir, 90) || observed_step_dir == turn(step_dir, -90))
		previous_step_dir = observed_step_dir
		straight_steps = step_dir == observed_step_dir ? min(straight_steps + 1, 3) : 1
	else
		observed_step_interval = 0
		previous_step_dir = null
		alternating_steps = FALSE
		straight_steps = 1
	observed_step_at = world.time
	observed_step_dir = step_dir

/datum/z121_ai_fight/proc/forecast_enemy_tile(time_to_hit, list/wave_tiles)
	var/turf/tile = get_turf(enemy)
	if(!(enemy.mobility_flags & MOBILITY_MOVE) || isnull(observed_step_at))
		return tile
	var/since_step = world.time - observed_step_at
	if(since_step > max(0.5 SECONDS, observed_step_interval * 1.5))
		return tile
	var/steps = FLOOR((since_step + time_to_hit) / (observed_step_interval || SSfastprocess.wait), 1)
	if(!steps)
		return tile
	if(!observed_step_interval || (straight_steps < 2 && !alternating_steps))
		// 刚换向，只有附近可走的格子均在本波范围内才采用慢招。
		return exits_within_wave(tile, steps, wave_tiles) ? tile : null
	for(var/i in 1 to min(3, steps))
		var/direction = alternating_steps && (i % 2) ? previous_step_dir : observed_step_dir
		var/turf/next = get_step(tile, direction)
		if(next && !group_mindlink_visible(fighter, next))
			return null
		if(!next || !tile.Adjacent(next, null, enemy) || !tile.reachableTurftest(enemy, next, null) || next.is_blocked_turf(source_atom = enemy))
			return exits_within_wave(tile, steps - i + 1, wave_tiles) ? tile : null
		tile = next
	return steps <= 3 ? tile : null

// 正前方受阻时，玩家仍可转向。按剩余步数检查侧路、回头路和斜向出口。
/datum/z121_ai_fight/proc/exits_within_wave(turf/start, steps, list/wave_tiles)
	if(!wave_tiles || !(start in wave_tiles))
		return FALSE
	var/list/frontier = list(start)
	var/list/visited = list(start)
	for(var/i in 1 to min(3, steps))
		var/list/next_frontier = list()
		for(var/turf/tile as anything in frontier)
			for(var/direction in GLOB.alldirs)
				var/turf/next = get_step(tile, direction)
				if(!next || (next in visited))
					continue
				if(!group_mindlink_visible(fighter, next))
					return FALSE
				if(!tile.Adjacent(next, null, enemy) || !tile.reachableTurftest(enemy, next, null))
					continue
				if(!(next in wave_tiles))
					return FALSE
				visited += next
				next_frontier += next
		if(!length(next_frontier))
			return TRUE
		frontier = next_frontier
	return steps <= 3

/datum/z121_ai_fight/proc/ready_special_cost(datum/special_intent/special, obj/item/weapon, reserve)
	if(world.time < next_special_check || HAS_TRAIT(fighter, TRAIT_PACIFISM) || !fighter.rmb_intent)
		return null
	if(!(/datum/rmb_intent/strong in fighter.possible_rmb_intents) || fighter.has_status_effect(/datum/status_effect/debuff/specialcd) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return null
	if(!special || (special.requires_wielding && !weapon?.wielded))
		return null
	var/skill = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(skill && fighter.get_skill_level(skill) < SKILL_LEVEL_JOURNEYMAN)
		return null
	var/cost = special.stamcost < 1 ? special.stamcost * fighter.max_stamina : special.stamcost
	if(!can_spend_stamina(cost, reserve + fighter.max_stamina * 0.15))
		return null
	return cost

/datum/z121_ai_fight/proc/try_weapon_special(reserve, opening, list/normal_plan)
	var/obj/item/weapon = fighter.get_active_held_item()
	var/datum/special_intent/special
	if(istype(weapon, /obj/item/rogueweapon))
		var/obj/item/rogueweapon/melee_weapon = weapon
		special = melee_weapon.special
	else if(istype(weapon, /obj/item/gun/ballistic/revolver/rune))
		var/obj/item/gun/ballistic/revolver/rune/runelock = weapon
		special = runelock.special
	else if(!weapon)
		special = fighter.unarmed_special
	var/cost = ready_special_cost(special, weapon, reserve)
	if(isnull(cost))
		return FALSE
	var/list/special_aim = list()
	var/guarding = istype(special, /datum/special_intent/limbguard)
	var/aim_weight = (!guarding && ishuman(enemy)) ? best_aim_weight(fighter.a_intent, list(), PEN_NONE, special.delay, opening, special_aim, special) : 1
	if(aim_weight <= 0)
		return FALSE
	var/atom/click_target = choose_special_target(special, opening, normal_plan, cost, reserve, aim_weight)
	if(!click_target)
		return FALSE
	next_special_check = world.time + 1 SECONDS
	aim_at_zone(guarding ? preferred_shield_zone() : special_aim["zone"])
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		previous_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/strong)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		return FALSE
	// 由玩家右键入口支付体力、部署招式并结算冷却。持续动作中仍可手动结束代打。
	stop_short_chase()
	started_special = special
	fighter.try_special_attack(click_target, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	restore_rmb()
	prepared_guard = null
	if(guarding)
		var/datum/status_effect/buff/clash/limbguard/guard = fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard)
		if(guard?.shield_origin == weapon && guard?.owner == fighter)
			prepared_guard = guard
	if(!prepared_guard && !fighter.has_status_effect(/datum/status_effect/debuff/specialcd))
		started_special = null
		return FALSE
	special_recovery_until = world.time + special.delay
	counter_ready = FALSE
	return TRUE

// 面向及第三项的分波偏移与 _create_grid 一致。挥击的左右手版本在原生 process_attack 才选定。
/datum/special_intent/proc/z121_forecast_offsets(mob/living/user)
	return tile_coordinates

/datum/special_intent/side_sweep/z121_forecast_offsets(mob/living/user)
	var/side = user.used_hand == 1 ? -1 : 1
	return list(list(0, 0), list(side, 0), list(side, -1))

/datum/special_intent/axe_swing/z121_forecast_offsets(mob/living/user)
	var/side = user.used_hand == 1 ? -1 : 1
	return list(list(-side, 0), list(0, 0, 0.2 SECONDS), list(side, 0, 0.4 SECONDS))

/datum/z121_ai_fight/proc/choose_special_target(datum/special_intent/special, opening, list/normal_plan, cost, reserve, aim_weight)
	var/backstep = istype(special, /datum/special_intent/polearm_backstep)
	if(backstep && (!fighter.Adjacent(enemy) || !can_step(get_step(fighter, turn(fighter.dir, 180)))))
		return
	var/turf/target = get_turf(enemy)
	var/list/offsets = special.z121_forecast_offsets(fighter)
	if(!length(offsets))
		var/self_buff = istype(special, /datum/special_intent/limbguard) || istype(special, /datum/special_intent/dagger_dash)
		if(self_buff && fighter.Adjacent(enemy) && !(opening && normal_plan))
			return enemy
		return
	var/first_delay = special.use_doafter ? special.delay * fighter.do_after_coefficent() : special.delay
	// 每波先整理一次延迟和朝向。试瞄不同地格时沿用同一张图形。
	var/list/wave_offsets = alist()
	var/pattern_radius = 0
	var/turf/caster_tile = get_turf(fighter)
	var/list/candidates = special.use_clickloc ? list(target) : list(get_step(caster_tile, fighter.dir))
	for(var/list/offset as anything in offsets)
		pattern_radius = max(pattern_radius, abs(offset[1]), abs(offset[2]))
		var/impact = first_delay
		if(length(offset) >= 3 && offset[3])
			// do_after 的首波先阻塞 _manage_grid，随后各波再等待偏移与基础前摇。
			impact += offset[3] + (special.use_doafter ? special.delay : 0)
		if(!wave_offsets[impact])
			wave_offsets[impact] = list()
		var/list/wave = wave_offsets[impact]
		wave += list(telegraph_rotate_offset(offset[1], offset[2], special.respect_dir ? fighter.dir : NORTH))
	if(special.use_clickloc)
		// 将各波的图形对准预期落点。可以点在敌人前方，让范围边缘封住其去路。
		for(var/impact in wave_offsets)
			var/turf/predicted = forecast_enemy_tile(impact) || target
			for(var/list/offset as anything in wave_offsets[impact])
				var/turf/center = locate(predicted.x - offset[1], predicted.y - offset[2], predicted.z)
				if(center)
					candidates |= center
	var/obj/item/weapon = fighter.get_active_held_item()
	var/normal_cost = normal_plan ? next_attack_cost(fighter.a_intent, weapon, mode = normal_plan["mode"]) : 0
	var/available = max(1, fighter.max_stamina - fighter.stamina - reserve)
	var/value_multiplier = aim_weight
	if(!HAS_TRAIT(fighter, TRAIT_INFINITE_STAMINA))
		value_multiplier *= (available + normal_cost) / (available + cost)
	if(fighter.stamina > fighter.max_stamina * 0.45)
		value_multiplier /= max(1, cost)
	var/commit = special.z121_self_commit()
	// 扣除无法防守或走位这段时间的反击风险；同一战技只计一次，不能因波次多而重复扣。
	var/ordinary_power = max(1, weapon ? weapon.force_dynamic : fighter.get_punch_dmg())
	var/exposure_cost = ordinary_power * 0.25 * max(0, commit - opening) / CLICK_CD_MELEE
	var/best_value = normal_plan ? normal_plan["score"] : 0
	if(!weapon)
		best_value *= ordinary_power // 空手意图互相比招时只有伤害系数，和战技相比要带上拳力。
	var/list/visible = view(player.view, fighter)
	var/list/escape_exits = list()
	var/turf/best_origin
	for(var/turf/origin as anything in candidates)
		if(!origin || get_dist(origin, target) > pattern_radius + 3)
			continue
		var/turf/click_tile = special.use_clickloc ? origin : target
		if((special.range && get_dist(caster_tile, click_tile) > special.range) || telegraph_path_blocked(caster_tile, click_tile))
			continue
		if(special.use_clickloc && (click_tile.density || !group_mindlink_visible(fighter, click_tile)))
			continue
		var/waves_value = special_target_value(origin, wave_offsets, special, opening, normal_plan, commit, escape_exits, visible)
		var/value = (waves_value - exposure_cost) * value_multiplier
		if(value > best_value)
			best_value = value
			best_origin = origin
	if(best_origin)
		return special.use_clickloc ? best_origin : enemy

/datum/z121_ai_fight/proc/special_target_value(turf/origin, list/wave_offsets, datum/special_intent/special, opening, list/normal_plan, commit, list/escape_exits, list/visible)
	var/value = 0
	var/wave_number = 0
	var/obj/item/weapon = fighter.get_active_held_item()
	for(var/impact in wave_offsets)
		wave_number++
		var/list/tiles = list()
		for(var/list/offset as anything in wave_offsets[impact])
			var/turf/tile = locate(origin.x + offset[1], origin.y + offset[2], origin.z)
			if(!tile || tile.density)
				continue
			for(var/mob/living/bystander in tile)
				if(bystander != enemy && bystander != fighter && bystander.stat != DEAD)
					return FALSE
			tiles += tile
		// 后续落空的波次仍要检查旁人。已知的反击窗口只给能在窗口内落下的波次计收益。
		if(opening && (impact >= opening || (normal_plan && opening <= 0.7 SECONDS && normal_plan["windup"] < impact)))
			continue
		var/turf/predicted = forecast_enemy_tile(impact, tiles)
		if(predicted && (predicted in tiles))
			var/power = special.z121_wave_power(fighter, enemy, weapon, wave_number)
			var/recovery = max(SSfastprocess.wait, special.delay, commit - impact)
			value += attack_timing_value(power, impact, recovery, opening) * wave_coverage(predicted, tiles, impact, escape_exits, visible)
	return value

/datum/z121_ai_fight/proc/restore_rmb()
	if(previous_rmb && istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		fighter.swap_rmb_intent(previous_rmb)
	previous_rmb = null

/datum/z121_ai_fight/proc/restore_tactics()
	restore_feint_intent()
	if(started_special?.howner == fighter)
		started_special.cancelled = TRUE
	started_special = null
	restore_rmb()
	if(ai_zone && fighter.zone_selected == ai_zone)
		fighter.select_zone(original_zone)
		fighter.aimheight = original_aimheight
		fighter.update_zone_selector_hud()
	ai_zone = null
	lower_prepared_guard()
