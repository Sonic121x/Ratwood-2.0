// 只保存在本轮评分缓存。不写入公开识别、目标记忆和复盘。
/datum/z121_ai_fight/proc/npc_matchup(list/cache)
	if(!can_profile_npc() || (!iscarbon(enemy) && !isanimal(enemy)))
		return
	var/mob/living/carbon/human/body = enemy
	if(istype(body) && (!body.dna?.species || !body.physiology || !length(body.bodyparts)))
		return
	var/datum/z121_npc_matchup/profile = cache?["npc_matchup"]
	if(!profile || profile.target != enemy)
		profile = new(enemy)
		if(cache)
			cache["npc_matchup"] = profile
	return profile

/datum/z121_npc_matchup
	var/mob/living/target
	var/immune
	var/silver_weak
	var/bleeds
	var/brittle
	var/head_priority
	var/resists_crit
	var/needs_threshold
	var/weak_guard
	var/ward_remaining = 0
	var/brute_scale
	var/burn_scale
	var/list/parts
	var/list/crit_armor

/datum/z121_npc_matchup/New(mob/living/opponent)
	target = opponent
	immune = (target.status_flags & GODMODE) || target.z121_has_spatial_barrier()
	silver_weak = HAS_TRAIT(target, TRAIT_SILVER_WEAK)
	if(!ishuman(target))
		if(iscarbon(target))
			brute_scale = CONFIG_GET(number/damage_multiplier)
			burn_scale = brute_scale
		return
	var/mob/living/carbon/human/body = target
	var/datum/species/race = body.dna?.species
	ward_remaining = body.z121_fulu_ward?.remaining || 0
	parts = list()
	crit_armor = list()
	for(var/obj/item/bodypart/part as anything in body.bodyparts)
		parts[part.body_zone] = part
		for(var/subzone in part.subtargets)
			parts[subzone] = part
	var/obj/item/bodypart/chest = parts[BODY_ZONE_CHEST]
	var/obj/item/bodypart/head = parts[BODY_ZONE_HEAD]
	if(istype(race, /datum/species/construct/metal/porcelain))
		head_priority = 1.2
	else if(istype(race, /datum/species/construct/metal))
		head_priority = 2
	else if((chest?.skeletonized && head?.skeletonized) || (body.mob_biotypes & MOB_UNDEAD))
		head_priority = 1.45
	brittle = HAS_TRAIT(body, TRAIT_SHATTER_WEAKNESS)
	bleeds = !(NOBLOOD in race?.species_traits) && !HAS_TRAIT(body, TRAIT_NO_BLEEDING) && !HAS_TRAIT(body, TRAIT_BLOODLOSS_IMMUNE) && !HAS_TRAIT(body, TRAIT_NO_BLOODLOSS_EFFECTS)
	// 系统心智也参与原生重创门槛，读取资格与结算条件分开。
	needs_threshold = !!body.mind || HAS_TRAIT(body, TRAIT_CRIT_THRESHOLD)
	if(HAS_TRAIT(body, TRAIT_CRITICAL_RESISTANCE))
		var/datum/status_effect/debuff/crit_resistance_cd/resistance = body.has_status_effect(/datum/status_effect/debuff/crit_resistance_cd)
		var/limit = body.mind ? CRIT_RESISTANCE_STACKS_PLAYER : CRIT_RESISTANCE_STACKS_NPC
		if((NOBLOOD in race?.species_traits) || istype(race, /datum/species/dullahan))
			limit = CRIT_RESISTANCE_STACKS_OP
		resists_crit = !resistance || (!body.stat && resistance.my_stack < limit)
	weak_guard = !HAS_TRAIT(body, TRAIT_INFINITE_STAMINA) && body.max_stamina > 0 && body.stamina >= body.max_stamina * 0.8
	var/scale = max(0, 1 - body.physiology.damage_resistance / 100) * CONFIG_GET(number/damage_multiplier)
	brute_scale = scale * race.brutemod * body.physiology.brute_mod
	burn_scale = scale * race.burnmod * body.physiology.burn_mod

// 重创检查按伤害标记查单件防护，不能复用钝击减伤的分层结果。各姿态、武器共用读数。
/datum/z121_npc_matchup/proc/blocks_crit(zone, kind)
	var/key = "[zone]|[kind]"
	if(isnull(crit_armor[key]))
		var/mob/living/carbon/human/body = target
		crit_armor[key] = !!body.get_best_worn_armor(zone, kind)
	return crit_armor[key]

// 符盾在物种减伤后、肢体收伤前消耗。只估计消耗，不触发 absorb 或预支后续破盾。
/datum/z121_npc_matchup/proc/ward_weight(damage_type, power)
	if(immune || !ward_remaining || power <= 0)
		return 0
	var/scale = damage_type == BRUTE ? brute_scale : (damage_type == BURN ? burn_scale : 0)
	return 0.4 * min(ward_remaining, power * scale) / power

// receive_damage 分别截断蛮力伤和烧伤。两者之和只用于重创门槛。
/datum/z121_npc_matchup/proc/direct_damage(obj/item/bodypart/part, damage_type, power)
	if(immune || !part || power <= 0)
		return 0
	switch(damage_type)
		if(BRUTE)
			return clamp(round(power * brute_scale - ward_remaining, DAMAGE_PRECISION) - part.brute_reduction, 0, max(0, part.max_damage - part.brute_dam))
		if(BURN)
			return clamp(round(power * burn_scale - ward_remaining, DAMAGE_PRECISION) - part.burn_reduction, 0, max(0, part.max_damage - part.burn_dam))
	return 0

/datum/z121_npc_matchup/proc/direct_weight(zone, damage_type, power)
	var/damage = direct_damage(parts[zone], damage_type, power)
	if(!damage)
		return 0
	var/value = damage / max(1, power)
	if(head_priority && check_zone(zone) == BODY_ZONE_HEAD)
		value *= (zone == BODY_ZONE_HEAD || zone == BODY_ZONE_PRECISE_SKULL) ? head_priority : 1 + (head_priority - 1) * 0.4
	if(target.health > 0 && damage >= target.health)
		value *= 1.25
	return value

// 斩切在武器伤害之后独立掷骰。只估值合法机会，不能试调用会损耗护甲的断肢过程。
/datum/z121_npc_matchup/proc/cut_value(obj/item/bodypart/part, zone, blade, power, obj/item/weapon, projected, mode)
	if(!part.dismemberable || (blade != BCLASS_CHOP && blade != BCLASS_CUT) || !weapon?.get_sharpness() || HAS_TRAIT(target, TRAIT_NODISMEMBER))
		return 0
	var/neck = zone == BODY_ZONE_PRECISE_NECK
	if(part.body_zone == BODY_ZONE_HEAD)
		if(!neck || (target.mind && (target.mobility_flags & MOBILITY_STAND) && !target.buckled && !HAS_TRAIT(target, TRAIT_CRITICAL_WEAKNESS) && !HAS_TRAIT(target, TRAIT_EASYDISMEMBER)))
			return 0
	else if(zone != part.body_zone)
		return 0
	var/easy = part.rotted || part.skeletonized || HAS_TRAIT(part, TRAIT_EASYDISMEMBER) || HAS_TRAIT(target, TRAIT_EASYDISMEMBER)
	if(!easy && projected <= CRIT_DISMEMBER_DAMAGE_THRESHOLD)
		return 0
	if(weapon.max_blade_int && weapon.dismember_blade_int)
		var/edge = weapon.blade_int / weapon.dismember_blade_int
		if(edge <= 0.15 || (blade == BCLASS_CUT && edge < 0.95 && projected < 0.8))
			return 0
		power *= edge
	if(blade == BCLASS_CHOP)
		power *= 1.1
	if(ispath(mode, /datum/rmb_intent/strong))
		power *= 1.1
	if(power < 10)
		return 0
	var/chance = power * projected / 100
	if(neck && (HAS_TRAIT(part, TRAIT_EASYDECAPITATION) || HAS_TRAIT(target, TRAIT_EASYDECAPITATION)))
		chance *= 1.5
	else if(HAS_TRAIT(part, TRAIT_HARDDISMEMBER) || HAS_TRAIT(target, TRAIT_HARDDISMEMBER))
		chance = min(chance, 0.05)
	else if(easy)
		chance *= 1.5
	var/mob/living/carbon/human/body = target
	if(!neck && blocks_crit(zone, "slash"))
		return 0
	return min(1, chance) * (neck && !istype(body.dna?.species, /datum/species/dullahan) ? 3 : 0.8) * (resists_crit ? 0.25 : 1)

// 满伤部位仍可能重创，不能再算稳定实伤。临界和致命收益不等于预测结算成功。
/datum/z121_npc_matchup/proc/secondary_value(zone, blade, power, through, obj/item/weapon, mode, special, blessed, list/finisher_profile)
	var/obj/item/bodypart/part = parts[zone]
	// 原生完全吸收会在断肢判定前返回，旧伤不能让这一次被挡的攻击产生斩首收益。
	if(!through || immune || !part?.max_damage || !blade || power <= 0 || ispath(mode, /datum/rmb_intent/weak))
		return 0
	var/damage_type = special ? BRUTE : (weapon?.damtype || BRUTE)
	if(ward_remaining && power * through * (damage_type == BURN ? burn_scale : brute_scale) <= ward_remaining)
		return 0
	var/damage = direct_damage(part, damage_type, power * through)
	var/projected = (part.get_damage() + damage) / part.max_damage
	var/value = 0
	var/mob/living/carbon/human/body = target
	if(!special && (part.brute_dam || (damage && damage_type == BRUTE)))
		value = cut_value(part, zone, blade, power, weapon, projected, mode)
		if(value > 0 && finisher_profile && zone == BODY_ZONE_PRECISE_NECK && !istype(body.dna?.species, /datum/species/dullahan))
			finisher_profile["neck_cut"] = TRUE
	if(needs_threshold && projected <= CRIT_DISMEMBER_DAMAGE_THRESHOLD)
		return value
	var/armor_type
	switch(blade)
		if(BCLASS_BLUNT, BCLASS_SMASH, BCLASS_TWIST, BCLASS_PUNCH)
			armor_type = "blunt"
		if(BCLASS_CHOP, BCLASS_CUT, BCLASS_LASHING, BCLASS_PUNISH)
			armor_type = "slash"
		if(BCLASS_STAB, BCLASS_BITE)
			armor_type = "stab"
	if(armor_type && blocks_crit(zone, armor_type))
		return value
	var/head = part.body_zone == BODY_ZONE_HEAD
	var/chest = part.body_zone == BODY_ZONE_CHEST
	var/skull = zone == BODY_ZONE_HEAD || zone == BODY_ZONE_PRECISE_SKULL
	var/crit = 0
	if(!special && silver_weak && blessed)
		crit = (head || chest) && (!body.mind || body.sunder_stacks > 100) ? 2.5 : 0.55
	else if((blade in GLOB.fracture_bclasses) && !isooze(body))
		var/fracture
		if(skull)
			if(!body.stat && blade != BCLASS_CHOP && blade != BCLASS_PIERCE)
				crit = 0.35
			if(projected >= 0.9)
				fracture = zone == BODY_ZONE_HEAD ? /datum/wound/fracture/head : /datum/wound/fracture/head/brain
		else if(chest && zone != BODY_ZONE_PRECISE_STOMACH)
			fracture = zone == BODY_ZONE_PRECISE_GROIN && projected >= 0.7 ? /datum/wound/fracture/groin : /datum/wound/fracture/chest
		else if(zone == BODY_ZONE_PRECISE_NECK && projected >= 0.9)
			fracture = /datum/wound/fracture/neck
		else if(!head && !chest)
			fracture = /datum/wound/fracture
		if(fracture && !part.is_organic_limb())
			crit = part.has_wound(/datum/wound/jammed) ? 0 : 0.4
		else if(fracture && !part.has_wound(fracture, TRUE))
			crit += brittle && (skull || fracture == /datum/wound/fracture/chest) ? 3 : 0.65
	if((special || !blessed) && part.is_organic_limb() && (blade in GLOB.artery_bclasses))
		if(bleeds && !part.has_wound(/datum/wound/artery))
			crit += zone == BODY_ZONE_PRECISE_NECK ? 0.75 : 0.35
		if(skull && (blade in GLOB.stab_bclasses) && !part.has_wound(/datum/wound/fracture/head/brain) && !isooze(body))
			crit += brittle ? 2.5 : 0.45
	// 首次抵抗仍能消耗抗性层数，不能预支本次致命收益。
	var/bonus = (ispath(mode, /datum/rmb_intent/strong) && (blade in GLOB.fracture_bclasses)) || (bleeds && ispath(mode, /datum/rmb_intent/aimed) && (blade in GLOB.artery_bclasses))
	return value + crit * clamp((projected * 20 + power * through / 3 + (bonus ? 10 : 0)) / 100, 0, 1) * (resists_crit ? 0.25 : 1)

// 游魂等非人形碳基的持械命中按 check_zone 落在实际部位。没有人形精确重创及护甲分层。
// 徒手通常命中所选部位，也可能随机偏移。只估计主动瞄准能贡献的部分，不调用 ran_zone。
/datum/z121_ai_fight/proc/npc_carbon_aim(datum/intent/intent, datum/intent/paired, mode, list/aim, list/cache)
	var/datum/z121_npc_matchup/npc = npc_matchup(cache)
	if(!npc || ishuman(enemy) || !iscarbon(enemy))
		return 1
	var/mob/living/carbon/body = enemy
	var/channel = intent.masteritem?.damtype || BRUTE
	var/other_channel = paired?.masteritem?.damtype || BRUTE
	var/power = strike_power(intent, mode)
	var/second = paired ? strike_power(paired, mode) : 0
	var/best = -1
	var/finisher = targeting_disabled()
	for(var/obj/item/bodypart/part as anything in body.bodyparts)
		if(QDELETED(part) || !part.max_damage || part.owner != body)
			continue
		var/zone = part.body_zone
		if(zone == BODY_ZONE_TAUR || body.get_bodypart(zone) != part)
			continue
		if(!posture_allows_zone(zone, intent.masteritem) || (paired && !posture_allows_zone(zone, paired.masteritem)))
			continue
		var/direct = npc.direct_damage(part, channel, power)
		var/follow = npc.direct_damage(part, other_channel, second)
		if(follow && channel == other_channel)
			var/remaining = part.max_damage - (channel == BURN ? part.burn_dam : part.brute_dam)
			follow = min(follow, max(0, remaining - direct))
		var/value = direct + follow
		if(finisher)
			value = direct * finisher_penalty(intent.masteritem, intent.type, zone)
			if(follow)
				value += follow * finisher_penalty(paired.masteritem, paired.type, zone)
		if(value <= best)
			continue
		best = value
		aim["zone"] = zone
		aim["first_chance"] = direct ? (intent.masteritem ? 100 : 80) : 0
		aim["second_chance"] = follow ? 100 : 0
		aim["body_chance"] = max(aim["first_chance"], aim["second_chance"])
		aim["armor_stops"] = !best
	if(best < 0)
		return 1
	return best / max(1, power + second)

// 简单动物没有人形部位损伤池。attacked_by 先核对武器力值和体力伤害，再结算护具与本体。
/datum/z121_npc_matchup/proc/animal_can_hit(obj/item/weapon, force)
	var/mob/living/simple_animal/animal = target
	return !immune && (!weapon || (weapon.damtype != STAMINA && force && force >= animal.force_threshold))

/datum/z121_npc_matchup/proc/animal_factor(obj/item/weapon, force, ward)
	if(!animal_can_hit(weapon, force))
		return 0
	var/mob/living/simple_animal/animal = target
	var/coeff = animal.damage_coeff[weapon?.damtype || BRUTE]
	if(coeff <= 0)
		return 0
	if(ward)
		return weapon?.is_silver ? 2 : 1
	// 原生银器放大简化创伤判定，不直接倍增生命损失。
	if(weapon?.is_silver && silver_weak && weapon.damtype == BRUTE && HAS_TRAIT(animal, TRAIT_SIMPLE_WOUNDS))
		coeff *= 1.2
	return coeff

/datum/z121_ai_fight/proc/npc_plan_reason(list/plan)
	if(!plan || !can_profile_npc())
		return
	if(plan["npc_ward"])
		return "优先破除屏障"
	if(plan["npc_effect"])
		return "比较重创与断肢机会"
	if(plan["armor_stops"] && plan["wear_value"])
		return "集中突破护甲"
	if(plan["control_followup"] || plan["hobble_value"])
		return "控制衔接"
	if(isanimal(enemy))
		return "整体伤害与穿透"
	if(iscarbon(enemy) && plan["body_chance"])
		return "比较有效伤害"
