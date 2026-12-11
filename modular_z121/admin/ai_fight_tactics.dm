/datum/z121_ai_fight
	var/original_zone
	var/original_aimheight
	var/ai_zone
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
	if(recovering_stamina && !QDELETED(prepared_guard))
		prepared_guard.remove_self()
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

/datum/z121_ai_fight/proc/usable_attack_intent(datum/intent/intent, obj/item/weapon)
	if(!melee_intent(intent, weapon) || (!intent.allow_offhand && (fighter.get_inactive_held_item() || fighter.get_num_arms(FALSE) < 2)))
		return FALSE
	if(intent.cleave && intent.cleave.count_cleave_targets(fighter, enemy, intent.cleave.get_cleave_turfs(fighter, get_turf(enemy))))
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
	recent_attack_intents += attacker.used_intent.type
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
/datum/z121_ai_fight/proc/rank_attack_intents(list/intents, obj/item/weapon, distance, threatened, opening, reserve, list/attack_aim, other_hand_ready, list/armor_by_type, swapping = FALSE, start_after = 0)
	var/best_index = 0
	var/best_score = -INFINITY
	var/best_gap = INFINITY
	var/list/candidate_aim = list()
	var/list/modes = normal_attack_modes()
	var/adapt_to = repeated_result(last_result) ? last_result : null
	for(var/index in 1 to length(intents))
		var/datum/intent/candidate = intents[index]
		if(!usable_attack_intent(candidate, weapon))
			continue
		var/gap = max(0, distance - candidate.reach)
		if(opening && (gap || (distance && !attack_lane_clear(fighter.loc, enemy.loc, candidate))))
			continue
		if(gap > best_gap)
			continue
		var/windup = attack_windup(candidate)
		if(opening && windup >= opening)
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
		// 同一招在最近四次交手中用得越多，越倾向改用同样能赶上本次机会的另一招。
		for(var/recent_type in recent_attack_intents)
			if(candidate.type == recent_type)
				score *= 0.6
		if(gap < best_gap || score > best_score)
			best_score = score
			best_index = index
			best_gap = gap
			attack_aim["zone"] = candidate_aim["zone"]
			attack_aim["mode"] = candidate_aim["mode"]
			attack_aim["score"] = score
			attack_aim["windup"] = windup
	return best_index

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

// 返回招式在最佳部位的收益权重；瞄准结果暂存在 aim，实际出手时才改角色的瞄准。
/datum/z121_ai_fight/proc/best_aim_weight(datum/intent/intent, list/armor_by_type, penetration, windup, opening, list/aim, datum/special_intent/special, mode)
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
	for(var/zone in hit_values)
		// 精确命中失败后，原生结算落在对应大部位或胸部；分别计入这些部位的防护。
		var/chance = aim_hit_chance(zone, bonus, special ? null : intent, special)
		var/parent = check_zone(zone)
		var/parent_chance = 0
		if(!istype(special, /datum/special_intent/side_sweep) && (zone == parent || fighter.STAPER >= 11))
			parent_chance = (100 - chance) * clamp(chance + fighter.STAPER - 10, 0, 100) / 100
		var/score = chance * hit_values[zone] + parent_chance * hit_values[parent] + (100 - chance - parent_chance) * hit_values[BODY_ZONE_CHEST]
		if(score > best_score || (score == best_score && zone == BODY_ZONE_CHEST))
			best_score = score
			best_zone = zone
	aim["zone"] = best_zone
	return best_zone ? best_score / 100 : 1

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
		if(!next || !tile.Adjacent(next, null, enemy) || !tile.reachableTurftest(enemy, next, null))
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

/datum/z121_ai_fight/proc/try_weapon_special(reserve, opening, normal_in_reach)
	if(world.time < next_special_check || HAS_TRAIT(fighter, TRAIT_PACIFISM) || !fighter.rmb_intent)
		return FALSE
	if(!(/datum/rmb_intent/strong in fighter.possible_rmb_intents) || fighter.has_status_effect(/datum/status_effect/debuff/specialcd) || fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard))
		return FALSE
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
	if(!special || (special.requires_wielding && !weapon?.wielded))
		return FALSE
	var/skill = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(skill && fighter.get_skill_level(skill) < SKILL_LEVEL_JOURNEYMAN)
		return FALSE
	var/cost = special.stamcost < 1 ? special.stamcost * fighter.max_stamina : special.stamcost
	if(!can_spend_stamina(cost, reserve + fighter.max_stamina * 0.15))
		return FALSE
	if(!special_fits(special, opening, normal_in_reach))
		return FALSE
	next_special_check = world.time + 1 SECONDS
	var/list/special_aim = list()
	if(ishuman(enemy))
		best_aim_weight(fighter.a_intent, list(), PEN_NONE, special.delay, opening, special_aim, special)
	aim_at_zone(special_aim["zone"])
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		previous_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/strong)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		return FALSE
	// 由玩家右键入口支付体力、部署招式并结算冷却。持续动作中仍可手动结束代打。
	stop_short_chase()
	started_special = special
	fighter.try_special_attack(enemy, list(RIGHT_CLICK = TRUE))
	if(QDELETED(src))
		return TRUE
	restore_rmb()
	prepared_guard = fighter.has_status_effect(/datum/status_effect/buff/clash/limbguard)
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

/datum/z121_ai_fight/proc/special_fits(datum/special_intent/special, opening, normal_in_reach)
	var/turf/target = get_turf(enemy)
	if(special.range && get_dist(fighter, enemy) > special.range)
		return FALSE
	var/backstep = istype(special, /datum/special_intent/polearm_backstep)
	if(backstep && (!fighter.Adjacent(enemy) || !can_step(get_step(fighter, turn(fighter.dir, 180)))))
		return FALSE
	var/list/offsets = special.z121_forecast_offsets(fighter)
	if(!length(offsets))
		var/self_buff = istype(special, /datum/special_intent/limbguard) || istype(special, /datum/special_intent/dagger_dash)
		return self_buff && fighter.Adjacent(enemy) && !(opening && normal_in_reach)
	var/turf/origin = special.use_clickloc ? target : get_step(fighter, fighter.dir)
	if(!origin)
		return FALSE
	// 预测最多延伸三格。远处接近期间先检查图形边界，省去逐格扫描旁人和视线。
	var/distance = get_dist(origin, target)
	if(distance > 3)
		var/within_pattern = FALSE
		for(var/list/offset as anything in offsets)
			if(distance <= max(abs(offset[1]), abs(offset[2])) + 3)
				within_pattern = TRUE
				break
		if(!within_pattern)
			return FALSE
	if(telegraph_path_blocked(get_turf(fighter), target))
		return FALSE
	var/first_delay = special.use_doafter ? special.delay * fighter.do_after_coefficent() : special.delay
	var/list/waves = alist()
	for(var/list/offset as anything in offsets)
		var/list/rotated = telegraph_rotate_offset(offset[1], offset[2], special.respect_dir ? fighter.dir : NORTH)
		var/turf/tile = locate(origin.x + rotated[1], origin.y + rotated[2], origin.z)
		if(!tile || tile.density)
			continue
		for(var/mob/living/bystander in tile)
			if(bystander != enemy && bystander != fighter && bystander.stat != DEAD)
				return FALSE
		var/impact = first_delay
		if(length(offset) >= 3 && offset[3])
			// do_after 的首波会阻塞 _manage_grid；随后各波再按偏移和基础 delay 计时。
			impact += offset[3] + (special.use_doafter ? special.delay : 0)
		if(!waves[impact])
			waves[impact] = list()
		var/list/tiles = waves[impact]
		tiles += tile
	for(var/impact in waves)
		if(opening && (impact >= opening || (normal_in_reach && opening <= 0.7 SECONDS && attack_windup(fighter.a_intent) < impact)))
			continue
		var/list/tiles = waves[impact]
		var/turf/predicted = forecast_enemy_tile(impact, tiles)
		if(predicted && (predicted in tiles))
			return TRUE
	return FALSE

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
	if(!QDELETED(prepared_guard))
		prepared_guard.remove_self()
