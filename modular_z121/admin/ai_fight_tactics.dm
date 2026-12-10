/datum/z121_ai_fight
	var/original_zone
	var/original_aimheight
	var/ai_zone
	var/previous_rmb
	var/next_special_check = 0
	var/special_recovery_until = 0
	var/recovering_stamina = FALSE
	var/last_attack_intent_type
	var/datum/special_intent/started_special
	var/datum/component/z121_highwayman_weapon/prepared_technique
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

/datum/z121_ai_fight/proc/attack_cost(datum/intent/intent, obj/item/weapon)
	var/cost = intent.releasedrain
	var/strong = istype(fighter.rmb_intent, /datum/rmb_intent/strong)
	var/swift = istype(fighter.rmb_intent, /datum/rmb_intent/swift)
	if(!weapon && (strong || swift))
		cost = ceil(cost * 6)
	else if(weapon && (strong || (swift && intent.clickcd > CLICK_CD_INTENTCAP)))
		cost += EXTRA_STAMDRAIN_SWIFSTRONG
	return cost + intent.misscost + intent.chargedrain

/datum/z121_ai_fight/proc/next_attack_cost(datum/intent/intent, obj/item/weapon)
	var/cost = attack_cost(intent, weapon)
	if(HAS_TRAIT(fighter, TRAIT_DUALWIELDER) && fighter.dualwield_attack_count >= 2 && world.time < fighter.dualwield_resets_in && fighter.o_intent)
		cost += 3 + attack_cost(fighter.o_intent, fighter.get_inactive_held_item())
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

/datum/z121_ai_fight/proc/can_afford_attack()
	var/datum/intent/intent = fighter.a_intent
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!usable_attack_intent(intent, weapon))
		return FALSE
	if(fighter.has_status_effect(/datum/status_effect/buff/clash) && !enemy.has_status_effect(/datum/status_effect/buff/clash))
		// 带架势主动砍击会触发 bad_guard，额外损失整条耐力的两成。
		return FALSE
	if(can_spend_stamina(next_attack_cost(intent, weapon), defense_reserve(opening_time_left())))
		return TRUE
	recovering_stamina = TRUE
	return FALSE

// 先比较够得着的招式。每一种用自己的伤害类型和穿甲估计最合适的部位。
/datum/z121_ai_fight/proc/select_attack_intent(distance, threatened, opening, reserve, list/attack_aim)
	var/obj/item/weapon = fighter.get_active_held_item()
	var/best_index = 0
	var/best_score = -INFINITY
	var/best_gap = INFINITY
	var/list/armor_by_type = list()
	var/list/candidate_aim = list()
	for(var/index in 1 to length(fighter.possible_a_intents))
		var/datum/intent/candidate = fighter.possible_a_intents[index]
		if(!usable_attack_intent(candidate, weapon))
			continue
		var/gap = max(0, distance - candidate.reach)
		if(gap > best_gap)
			continue
		var/cost = next_attack_cost(candidate, weapon)
		if(!can_spend_stamina(cost, reserve))
			continue
		var/recovery = fighter.get_rmb_clickcd(candidate.clickcd) + candidate.recovery
		var/windup = attack_windup(candidate)
		if(opening && windup >= opening)
			continue
		var/score = candidate.damfactor * CLICK_CD_MELEE / max(1, recovery + windup)
		if(opening)
			// 长空当看单次伤害；短空当还要避免我方出完招反而更晚收势。
			score = candidate.damfactor
			if(opening <= 0.7 SECONDS)
				score /= 1 + (windup + max(0, recovery - opening) * 0.5) / opening
		var/outside_effective_range = range_penalty(candidate, distance)
		if(outside_effective_range)
			score *= 0.5
		if(!opening && threatened)
			score /= 1 + windup
		if(fighter.stamina > fighter.max_stamina * 0.45)
			score /= max(1, cost)
		if(candidate.type == last_attack_intent_type)
			score *= 0.8
		candidate_aim["zone"] = null
		if(!gap && ishuman(enemy))
			var/penetration = outside_effective_range ? PEN_NONE : candidate.penfactor
			score *= best_aim_weight(candidate, armor_by_type, penetration, windup, opening, candidate_aim)
		if(gap < best_gap || score > best_score)
			best_score = score
			best_index = index
			best_gap = gap
			attack_aim["zone"] = candidate_aim["zone"]
	if(best_index && fighter.a_intent != fighter.possible_a_intents[best_index])
		hands_changed = TRUE
		fighter.rog_intent_change(best_index)
	return !!best_index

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
/datum/z121_ai_fight/proc/aim_accuracy_bonus(skill_level, obj/item/weapon, datum/intent/intent, exposed)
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
	if(istype(fighter.rmb_intent, /datum/rmb_intent/aimed))
		bonus += ACC_AIMED_BONUS
	else if(istype(fighter.rmb_intent, /datum/rmb_intent/swift))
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
	var/chance = clamp(bonus + enemy.get_zone_melee_hit_bonus(zone), ACC_MIN, ACC_MAX)
	if(major_zone)
		// 原生第二次掷骰成功还能落在同一大部位；小部位只有第一次成功才算精确命中。
		chance += (100 - chance) * clamp(chance + fighter.STAPER - 10, 0, 100) / 100
	return chance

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
/datum/z121_ai_fight/proc/best_aim_weight(datum/intent/intent, list/armor_by_type, penetration, windup, opening, list/aim, datum/special_intent/special)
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
	var/bonus = aim_accuracy_bonus(skill_level, weapon, special ? null : intent, exposed)
	var/precision_value = max(0, skill_level - SKILL_LEVEL_APPRENTICE) * 0.15
	if(exposed || opening > max(0.7 SECONDS, windup))
		// 空当只影响 AI 愿意冒多大瞄准风险，实际命中率仍由原生战斗决定。
		precision_value += 0.65
	var/best_score = -1
	var/best_zone
	var/can_penetrate = !special && (damage_type in ARMOR_DBLOCK_TYPES) && !(weapon?.sharpness && weapon.max_blade_int && weapon.blade_int <= weapon.max_blade_int * SHARPNESS_TIER2_THRESHOLD)
	for(var/zone in ratings)
		var/rating = ratings[zone]
		var/score = aim_hit_chance(zone, bonus, special ? null : intent, special)
		if(rating)
			if(can_penetrate && penetration >= rating)
				if(damage_type == "piercing")
					score *= penetration == rating ? PEN_PASSTHROUGH_PROJ_EQUAL : PEN_PASSTHROUGH_PROJ_MORE
				else
					score *= PEN_PASSTHROUGH_MINIMUM + penetration * PEN_PASSTHROUGH_RATIO
			else
				// 无法穿透时仍可损耗护甲；同等命中机会下优先薄甲。
				score /= 1 + 2 * rating
		else if(precision_value)
			switch(zone)
				if(BODY_ZONE_PRECISE_L_EYE, BODY_ZONE_PRECISE_R_EYE)
					if(blade_class in GLOB.stab_bclasses)
						score *= 1 + precision_value
				if(BODY_ZONE_PRECISE_NECK)
					if(blade_class in GLOB.artery_bclasses)
						score *= 1 + precision_value
				if(BODY_ZONE_PRECISE_SKULL)
					if(blade_class in GLOB.fracture_bclasses)
						score *= 1 + precision_value
		if(score > best_score || (score == best_score && zone == BODY_ZONE_CHEST))
			best_score = score
			best_zone = zone
	aim["zone"] = best_zone
	return best_zone ? best_score / 100 : 1

/datum/z121_ai_fight/proc/aim_at_zone(zone)
	if(zone && zone != fighter.zone_selected)
		ai_zone = zone
		fighter.select_zone(zone)
		fighter.update_zone_selector_hud()

/datum/z121_ai_fight/proc/try_weapon_special(reserve, opening)
	if(world.time < next_special_check || HAS_TRAIT(fighter, TRAIT_PACIFISM) || !fighter.rmb_intent)
		return FALSE
	next_special_check = world.time + 1 SECONDS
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
	if(opening && special.delay >= opening)
		return FALSE
	var/skill = special.custom_skill || (weapon ? weapon.associated_skill : /datum/skill/combat/unarmed)
	if(skill && fighter.get_skill_level(skill) < SKILL_LEVEL_JOURNEYMAN)
		return FALSE
	var/cost = special.stamcost < 1 ? special.stamcost * fighter.max_stamina : special.stamcost
	if(!can_spend_stamina(cost, reserve + fighter.max_stamina * 0.15))
		return FALSE
	if(!special_fits(special))
		return FALSE
	if(ishuman(enemy))
		var/list/special_aim = list()
		best_aim_weight(fighter.a_intent, list(), PEN_NONE, special.delay, opening, special_aim, special)
		aim_at_zone(special_aim["zone"])
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		previous_rmb = fighter.rmb_intent.type
		fighter.swap_rmb_intent(/datum/rmb_intent/strong)
	if(!istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		return FALSE
	// 由玩家右键入口支付体力、部署招式并结算冷却。持续动作中仍可手动结束代打。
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

/datum/z121_ai_fight/proc/special_fits(datum/special_intent/special)
	var/turf/target = get_turf(enemy)
	if(special.range && get_dist(fighter, enemy) > special.range)
		return FALSE
	var/backstep = istype(special, /datum/special_intent/polearm_backstep)
	if(backstep && (!fighter.Adjacent(enemy) || !can_step(get_step(fighter, turn(fighter.dir, 180)))))
		return FALSE
	if(!length(special.tile_coordinates))
		return fighter.Adjacent(enemy)
	var/turf/origin = special.use_clickloc ? target : get_step(fighter, fighter.dir)
	var/list/offsets = special.tile_coordinates
	if(istype(special, /datum/special_intent/side_sweep))
		var/side = fighter.used_hand == 1 ? -1 : 1
		offsets = list(list(0, 0), list(side, 0), list(side, -1))
	var/list/pattern = telegraph_resolve_turfs(origin, special.respect_dir ? fighter.dir : NORTH, offsets, FALSE)
	if(!(target in pattern) || telegraph_path_blocked(get_turf(fighter), target))
		return FALSE
	for(var/turf/tile as anything in pattern)
		for(var/mob/living/bystander in tile)
			if(bystander != enemy && bystander != fighter && bystander.stat != DEAD)
				return FALSE
	return TRUE

// 行动栏中的近战武技只使用角色已经学会的招式。枪械终结技与学习菜单不参与代打。
/datum/z121_ai_fight/proc/prepare_melee_technique()
	var/datum/component/z121_highwayman/training = fighter.z121_highwayman
	var/obj/item/weapon = fighter.get_active_held_item()
	if(!training?.selection_complete || !training.valid_melee_weapon(weapon) || weapon.z121_highwayman_weapon)
		return
	if(!fighter.used_intent || fighter.used_intent.tranged || fighter.used_intent.unarmed || fighter.used_intent.no_attack)
		return
	for(var/datum/action/z121_highwayman/technique as anything in training.techniques)
		if(istype(technique, /datum/action/z121_highwayman/duel) && !fighter.Adjacent(enemy))
			continue
		if(!technique.finisher && technique.owner == fighter && technique.IsAvailable() && technique.Trigger())
			prepared_technique = weapon.z121_highwayman_weapon
			return

/datum/z121_ai_fight/proc/restore_rmb()
	if(previous_rmb && istype(fighter.rmb_intent, /datum/rmb_intent/strong))
		fighter.swap_rmb_intent(previous_rmb)
	previous_rmb = null

/datum/z121_ai_fight/proc/restore_tactics()
	if(started_special?.howner == fighter)
		started_special.cancelled = TRUE
	started_special = null
	restore_rmb()
	if(ai_zone && fighter.zone_selected == ai_zone)
		fighter.select_zone(original_zone)
		fighter.aimheight = original_aimheight
		fighter.update_zone_selector_hud()
	ai_zone = null
	if(!QDELETED(prepared_technique))
		qdel(prepared_technique)
	if(!QDELETED(prepared_guard))
		prepared_guard.remove_self()
